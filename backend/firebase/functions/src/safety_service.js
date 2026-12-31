/** Blocks, private reports, and restricted moderator operations. */
const { Timestamp } = require('firebase-admin/firestore');
const { fail } = require('./errors');
const store = require('./store');
const { persist } = require('./room_service');

const REASONS = ['harassment', 'hate', 'threat', 'sexual', 'personalInfo', 'other'];
const ACTIONS = ['dismiss', 'removeContent', 'suspendPlayer'];
const REPORT_LIMIT = { max: 20, windowMs: 24 * 60 * 60 * 1000 };
const BLOCK_LIMIT = { max: 60, windowMs: 60 * 60 * 1000 };
const MAX_SUSPENSION_HOURS = 30 * 24;
const REMOVED_TEXT = '[removed by moderation]';

async function blockPlayer(db, uid, data) {
  const target = store.idOf(data.targetUid);
  if (target === uid) fail('invalid-argument', 'cannot_block_self');
  await store.limitRate(db, uid, 'block', BLOCK_LIMIT);
  await store.paths(db).block(uid, target).set({ createdAt: Timestamp.now() });
  return { blocked: true };
}

async function unblockPlayer(db, uid, data) {
  await store.paths(db).block(uid, store.idOf(data.targetUid)).delete();
  return { blocked: false };
}

/** Finds the reported content server-side; the client's claim is never stored. */
async function resolveContent(tx, db, uid, roomId, roundId, contentId) {
  const at = store.paths(db);
  const [roomDoc, roundDoc] = await tx.getAll(at.room(roomId), at.round(roomId, roundId));
  const room = roomDoc.exists ? roomDoc.data() : null;
  if (room?.memberUids.includes(uid)) {
    const member = contentId.startsWith('member_') ? contentId.slice('member_'.length) : null;
    if (member && room.members[member]) return { targetUid: member, text: room.members[member].alias };
    const game = room.game;
    if (game && game.phase !== 'answer' && `g${game.gameNumber}-r${game.roundIndex + 1}` === roundId) {
      const live = Object.entries(game.submissions).find(([, entry]) => entry.entryId === contentId);
      if (live) return { targetUid: live[0], text: live[1].text };
    }
  }
  if (roundDoc.exists && roundDoc.data().playerUids.includes(uid)) {
    const past = Object.entries(roundDoc.data().submissions).find(([, entry]) => entry.entryId === contentId);
    if (past) return { targetUid: past[0], text: past[1].text };
  }
  return fail('not-found', 'content_not_found');
}

async function submitReport(db, uid, data) {
  const roomId = store.idOf(data.roomId);
  const roundId = store.idOf(data.roundId);
  const contentId = store.idOf(data.contentId);
  if (!REASONS.includes(data.reason)) fail('invalid-argument', 'invalid_reason');
  await store.limitRate(db, uid, 'report', REPORT_LIMIT);
  // One report per person per item: the ID itself makes duplicates impossible.
  const reportId = store.digest(JSON.stringify([uid, roomId, roundId, contentId])).slice(0, 40);
  const ref = store.paths(db).report(reportId);
  return db.runTransaction(async (tx) => {
    if ((await tx.get(ref)).exists) return { reportId, duplicate: true };
    const content = await resolveContent(tx, db, uid, roomId, roundId, contentId);
    if (content.targetUid === uid) fail('invalid-argument', 'cannot_report_self');
    tx.create(ref, {
      reporterUid: uid, targetUid: content.targetUid, evidenceText: content.text, roomId, roundId, contentId,
      reason: data.reason, status: 'open', createdAt: Timestamp.now(),
    });
    return { reportId, duplicate: false };
  });
}

/**
 * Moderator status comes only from a custom claim set with the Admin SDK. It is
 * never read from a document, and production also needs a second factor.
 */
function requireModerator(auth, { requireMfa }) {
  const { token } = auth;
  if (token.moderator !== true || token.firebase?.sign_in_provider === 'anonymous') fail('permission-denied', 'moderator_required');
  if (requireMfa && !token.firebase?.sign_in_second_factor) fail('permission-denied', 'moderator_mfa_required');
  return auth.uid;
}

async function listReports(db, data) {
  const status = data.status ?? 'open';
  if (!['open', 'actioned', 'dismissed'].includes(status)) fail('invalid-argument', 'invalid_status');
  const found = await db.collection('reports').where('status', '==', status).orderBy('createdAt').limit(50).get();
  // The reporter stays hidden even from moderators; decisions do not need it.
  return { reports: found.docs.map((doc) => {
    const r = doc.data();
    return { reportId: doc.id, reason: r.reason, status: r.status, targetUid: r.targetUid, evidenceText: r.evidenceText, roomId: r.roomId, roundId: r.roundId, createdAt: r.createdAt.toMillis() };
  }) };
}

async function moderateReport(db, moderatorUid, data) {
  const reportId = store.idOf(data.reportId);
  const { action } = data;
  if (!ACTIONS.includes(action)) fail('invalid-argument', 'invalid_action');
  if (!REASONS.includes(data.reasonCode)) fail('invalid-argument', 'invalid_reason');
  const hours = action === 'suspendPlayer' ? data.durationHours : null;
  if (action === 'suspendPlayer' && (!Number.isInteger(hours) || hours < 1 || hours > MAX_SUSPENSION_HOURS)) fail('invalid-argument', 'invalid_duration');
  const at = store.paths(db);
  return db.runTransaction(async (tx) => {
    const now = Date.now();
    const doc = await tx.get(at.report(reportId));
    if (!doc.exists) fail('not-found', 'report_not_found');
    const report = doc.data();
    if (report.status !== 'open') fail('failed-precondition', 'report_already_decided');
    if ([report.targetUid, report.reporterUid].includes(moderatorUid)) fail('permission-denied', 'conflict_of_interest');
    if (action === 'removeContent') {
      await (report.contentId.startsWith('member_') ? resetAlias : redact)(tx, db, now, report);
    }
    if (action === 'suspendPlayer') tx.set(at.player(report.targetUid), { suspendedUntil: store.after(now, hours * 3600000) }, { merge: true });
    const status = action === 'dismiss' ? 'dismissed' : 'actioned';
    tx.update(at.report(reportId), { status, reviewedAt: Timestamp.fromMillis(now) });
    // create(), never set(): decisions are append-only.
    tx.create(db.collection('moderationActions').doc(), { reportId, moderatorUid, targetUid: report.targetUid, action, reasonCode: data.reasonCode, durationHours: hours, at: Timestamp.fromMillis(now) });
    return { reportId, status };
  });
}

/** Replaces a reported nickname with a neutral one, if it is still in use there. */
async function resetAlias(tx, db, now, report) {
  const doc = await tx.get(store.paths(db).room(report.roomId));
  const member = doc.exists ? doc.data().members[report.targetUid] : null;
  if (member?.alias !== report.evidenceText) return;
  const { expiresAt, ...room } = doc.data();
  const taken = Object.values(room.members).map((other) => other.alias);
  let number = 1;
  while (taken.includes(`Player ${number}`)) number += 1;
  room.members[report.targetUid].alias = `Player ${number}`;
  room.version += 1;
  persist(tx, db, now, room, room.memberUids, expiresAt);
}

/** Hides the text everywhere it is still shown. Votes and scores stay as cast. */
async function redact(tx, db, now, report) {
  const at = store.paths(db);
  const [roomDoc, roundDoc] = await tx.getAll(at.room(report.roomId), at.round(report.roomId, report.roundId));
  const matches = (submissions) => submissions?.[report.targetUid]?.entryId === report.contentId;
  const game = roomDoc.exists ? roomDoc.data().game : null;
  // A leaver's answer sits in `withdrawn` until the round's final record is written.
  const held = ['submissions', 'withdrawn'].find((name) => matches(game?.[name]));
  if (held) {
    const { expiresAt, ...room } = roomDoc.data();
    room.game[held][report.targetUid].text = REMOVED_TEXT;
    room.version += 1;
    persist(tx, db, now, room, room.memberUids, expiresAt);
  }
  if (roundDoc.exists && matches(roundDoc.data().submissions)) {
    const { submissions } = roundDoc.data();
    submissions[report.targetUid].text = REMOVED_TEXT;
    tx.update(roundDoc.ref, { submissions });
  }
}

module.exports = { blockPlayer, listReports, moderateReport, requireModerator, submitReport, unblockPlayer };
