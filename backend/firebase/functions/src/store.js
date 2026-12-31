/** Firestore paths, input validation and small persistence helpers. */
const crypto = require('node:crypto');
const { Timestamp } = require('firebase-admin/firestore');
const { fail } = require('./errors');
const { canonical, cleanText, onlineRejectionReason } = require('./content_safety');

const digest = (value) => crypto.createHash('sha256').update(value).digest('hex');
const after = (now, ms) => Timestamp.fromMillis(now + ms);
const expired = (doc, now) => doc.expiresAt.toMillis() <= now;
const newEntryId = () => crypto.randomBytes(9).toString('base64url');
const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Matches RoomCode in Dart.
const newCode = () => Array.from({ length: 6 }, () => CODE_ALPHABET[crypto.randomInt(CODE_ALPHABET.length)]).join('');

const paths = (db) => ({
  room: (id) => db.collection('rooms').doc(id),
  view: (id) => db.collection('roomViews').doc(id),
  presence: (roomId, uid) => db.collection('roomViews').doc(roomId).collection('presence').doc(uid),
  code: (code) => db.collection('roomCodes').doc(code),
  round: (roomId, roundId) => db.collection('rounds').doc(`${roomId}_${roundId}`),
  receipt: (uid, key) => db.collection('commandReceipts').doc(`${uid}_${digest(key)}`),
  player: (uid) => db.collection('players').doc(uid),
  block: (blocker, blocked) => db.collection('players').doc(blocker).collection('blocks').doc(blocked),
  report: (id) => db.collection('reports').doc(id),
  rate: (uid, action) => db.collection('rateLimits').doc(`${uid}_${action}`),
});

const ID = /^[A-Za-z0-9_-]{1,128}$/;
function idOf(value, reason = 'invalid_id') {
  if (typeof value !== 'string' || !ID.test(value)) fail('invalid-argument', reason);
  return value;
}
function keyOf(value) {
  if (typeof value !== 'string' || value.length < 8 || value.length > 128) fail('invalid-argument', 'invalid_idempotency_key');
  return value;
}
/** Two aliases with the same key look the same to a player. */
const aliasKey = (alias) => canonical(alias).replace(/[^\p{L}\p{N}\p{S}]/gu, '');
/** Names that could pass for the people who run BopBop. */
const staffNames = /moderator|administrator|bopbop|^(?:admin|mod|support|staff|system|deletedplayer)$/;
function aliasOf(value) {
  if (typeof value !== 'string' || value.length > 100) fail('invalid-argument', 'invalid_alias');
  const alias = cleanText(value);
  if (alias.length > 20 || /[\u0000-\u001F]/.test(alias) || !aliasKey(alias)) fail('invalid-argument', 'invalid_alias');
  if (onlineRejectionReason(alias) || staffNames.test(aliasKey(alias))) fail('invalid-argument', 'alias_not_allowed');
  return alias;
}

/** Records only the opaque UID and activity time; refuses suspended players. */
function requireActivePlayer(playerDoc, now) {
  const suspendedUntil = playerDoc.exists ? playerDoc.data().suspendedUntil : null;
  if (suspendedUntil && suspendedUntil.toMillis() > now) fail('permission-denied', 'player_suspended');
}
const touchPlayer = (tx, ref, now) => tx.set(ref, { lastActiveAt: Timestamp.fromMillis(now) }, { merge: true });

/**
 * Counts an attempt in its own transaction, so failed attempts (such as
 * guessing room codes) are counted too.
 */
async function limitRate(db, uid, action, { max, windowMs }) {
  const ref = paths(db).rate(uid, action);
  const now = Date.now();
  await db.runTransaction(async (tx) => {
    const doc = await tx.get(ref);
    const live = doc.exists && !expired(doc.data(), now) ? doc.data() : { uid, count: 0, expiresAt: after(now, windowMs) };
    if (live.count >= max) fail('resource-exhausted', 'rate_limited', { retryAfterMs: live.expiresAt.toMillis() - now });
    tx.set(ref, { ...live, count: live.count + 1 });
  });
}

function audit(tx, db, now, event) {
  tx.create(db.collection('auditEvents').doc(), { ...event, at: Timestamp.fromMillis(now) });
}

module.exports = { after, aliasKey, aliasOf, audit, digest, expired, idOf, keyOf, limitRate, newCode, newEntryId, paths, requireActivePlayer, touchPlayer };
