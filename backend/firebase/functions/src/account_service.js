/** Account deletion and expiry of short-lived game data. */
const { Timestamp } = require('firebase-admin/firestore');
const { fail } = require('./errors');
const rooms = require('./room');
const store = require('./store');
const { persist } = require('./room_service');

const RECENT_LOGIN_SECONDS = 10 * 60;

async function deleteWhere(db, collection, field, op, value) {
  for (;;) {
    const found = await db.collection(collection).where(field, op, value).limit(200).get();
    if (found.empty) return;
    const batch = db.batch();
    found.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
  }
}

/**
 * An ID token stays valid for up to an hour after its account is deleted or
 * disabled, so starting something new also checks that the account exists.
 */
async function requireLiveAccount(authAdmin, uid) {
  const user = await authAdmin.getUser(uid).catch((error) => { if (error.code === 'auth/user-not-found') return null; throw error; });
  if (!user || user.disabled) fail('unauthenticated', 'account_missing');
}

/** Safe to repeat: every step tolerates having already run. */
async function deleteAccount(db, authAdmin, auth) {
  const { uid, token } = auth;
  const guest = token.firebase?.sign_in_provider === 'anonymous';
  if (!guest && Date.now() / 1000 - token.auth_time > RECENT_LOGIN_SECONDS) fail('failed-precondition', 'recent_login_required');
  const at = store.paths(db);
  // Rounds lead to games they already left, which may still hold their answer.
  const [mine, played] = await Promise.all(['rooms', 'rounds'].map((name) => db.collection(name)
    .where(name === 'rooms' ? 'memberUids' : 'playerUids', 'array-contains', uid).get()));
  const roomIds = new Set([...mine.docs.map((doc) => doc.id), ...played.docs.map((doc) => doc.data().roomId)]);
  for (const roomId of roomIds) {
    await db.runTransaction(async (tx) => {
      const doc = await tx.get(at.room(roomId));
      if (!doc.exists) return;
      const { expiresAt, ...room } = doc.data();
      const previousUids = [...room.memberUids];
      const member = previousUids.includes(uid);
      const now = Date.now();
      let round = null;
      if (member && room.status !== 'closed') ({ round } = rooms.applyCommand(room, uid, 'leave', null, store.newEntryId));
      const erased = rooms.eraseAnswers(room.game, uid);
      if (!member && !erased) return;
      // A closed room keeps its host slot until it expires, but not the name.
      if (room.members[uid]) room.members[uid].alias = 'Deleted player';
      room.version += 1;
      persist(tx, db, now, room, previousUids, expiresAt);
      if (round) tx.set(at.round(roomId, round.roundId), { ...rooms.withoutPlayer(round, uid), expiresAt });
    });
  }
  await deleteWhere(db, 'rounds', 'playerUids', 'array-contains', uid);
  await deleteWhere(db, 'commandReceipts', 'uid', '==', uid);
  await deleteWhere(db, 'rateLimits', 'uid', '==', uid);
  // Safety records survive without naming the reporter. Retention is a pending
  // legal decision: see docs/security/ONLINE_LAUNCH_READINESS.md.
  const filed = await db.collection('reports').where('reporterUid', '==', uid).get();
  await Promise.all(filed.docs.map((doc) => doc.ref.update({ reporterUid: null })));
  await db.recursiveDelete(at.player(uid));
  await authAdmin.deleteUser(uid).catch((error) => { if (error.code !== 'auth/user-not-found') throw error; });
  return { deleted: true };
}

const PURGE_PAGES = 10;
/** Deletes expired rooms (with views and codes), rounds, receipts and counters. */
async function purgeExpired(db, now = Date.now()) {
  const at = store.paths(db);
  const cutoff = Timestamp.fromMillis(now);
  let count = 0;
  for (let page = 0; page < PURGE_PAGES; page += 1) {
    const dead = await db.collection('rooms').where('expiresAt', '<=', cutoff).limit(200).get();
    if (dead.empty) break;
    for (const doc of dead.docs) {
      // One transaction: a new room may be claiming the expired code right now.
      await db.runTransaction(async (tx) => {
        const codeRef = at.code(doc.data().code);
        const codeDoc = await tx.get(codeRef);
        if (codeDoc.exists && codeDoc.data().roomId === doc.id) tx.delete(codeRef);
      });
      await db.recursiveDelete(at.view(doc.id));
      await doc.ref.delete();
      count += 1;
    }
  }
  for (const name of ['rounds', 'commandReceipts', 'rateLimits']) await deleteWhere(db, name, 'expiresAt', '<=', cutoff);
  return { rooms: count };
}

module.exports = { deleteAccount, purgeExpired, requireLiveAccount };
