/** Transactional room commands. Every write to a room and its view happens here. */
const { Timestamp } = require('firebase-admin/firestore');
const { fail } = require('./errors');
const rooms = require('./room');
const store = require('./store');

const RECEIPT_TTL_MS = 24 * 60 * 60 * 1000;
const LIMITS = {
  create: { max: 10, windowMs: 60 * 60 * 1000 },
  join: { max: 20, windowMs: 10 * 60 * 1000 },
};
const COMMAND_LIMIT = { max: 90, windowMs: 60 * 1000 };

/**
 * Writes a room and its view. Pass the earlier roster if it may have changed.
 * Play extends the room's life; clean-up work passes the existing `expiresAt`.
 */
function persist(tx, db, now, room, previousUids, expiresAt = store.after(now, rooms.ROOM_TTL_MS)) {
  const at = store.paths(db);
  tx.set(at.room(room.roomId), { ...room, expiresAt });
  tx.set(at.view(room.roomId), { ...rooms.publicView(room), expiresAt });
  // An expired room's code may already belong to a new room.
  if (expiresAt.toMillis() > now) tx.set(at.code(room.code), { roomId: room.roomId, expiresAt });
  // A presence document exists exactly while its player is a member.
  for (const uid of room.memberUids) if (!previousUids.includes(uid)) tx.set(at.presence(room.roomId, uid), { lastSeen: Timestamp.fromMillis(now) });
  for (const uid of previousUids) if (!room.memberUids.includes(uid)) tx.delete(at.presence(room.roomId, uid));
}

function writeReceipt(tx, ref, now, { uid, fingerprint, room }) {
  tx.create(ref, { uid, fingerprint, roomId: room.roomId, committedVersion: room.version, expiresAt: store.after(now, RECEIPT_TTL_MS) });
}

/** The state after an earlier identical request: current truth, not a stale copy. */
async function replay(tx, db, receipt, fingerprint, uid) {
  if (receipt.fingerprint !== fingerprint) fail('already-exists', 'idempotency_key_reused');
  const doc = await tx.get(store.paths(db).room(receipt.roomId));
  if (!doc.exists || !doc.data().memberUids.includes(uid)) return { roomId: receipt.roomId, left: true };
  return rooms.viewFor(doc.data(), uid);
}

async function createRoom(db, uid, data) {
  const key = store.keyOf(data.idempotencyKey);
  const alias = store.aliasOf(data.alias);
  const at = store.paths(db);
  const receiptRef = at.receipt(uid, key);
  const fingerprint = store.digest(JSON.stringify(['createRoom', alias]));
  await store.limitRate(db, uid, 'create', LIMITS.create);
  return db.runTransaction(async (tx) => {
    const now = Date.now();
    const [receipt, player] = await tx.getAll(receiptRef, at.player(uid));
    if (receipt.exists) return replay(tx, db, receipt.data(), fingerprint, uid);
    store.requireActivePlayer(player, now);
    let code = null;
    for (let attempt = 0; attempt < 5 && !code; attempt += 1) {
      const candidate = store.newCode();
      const taken = await tx.get(at.code(candidate));
      if (!taken.exists || store.expired(taken.data(), now)) code = candidate;
    }
    if (!code) fail('unavailable', 'room_code_unavailable');
    const room = rooms.newRoom({ roomId: db.collection('rooms').doc().id, code, uid, alias });
    persist(tx, db, now, room, []);
    writeReceipt(tx, receiptRef, now, { uid, fingerprint, room });
    store.touchPlayer(tx, at.player(uid), now);
    store.audit(tx, db, now, { type: 'room_created', roomId: room.roomId, actorUid: uid });
    return rooms.viewFor(room, uid);
  });
}

async function joinRoom(db, uid, data) {
  const key = store.keyOf(data.idempotencyKey);
  const alias = store.aliasOf(data.alias);
  const code = typeof data.code === 'string' ? data.code.trim().toUpperCase() : '';
  const at = store.paths(db);
  const receiptRef = at.receipt(uid, key);
  const fingerprint = store.digest(JSON.stringify(['joinRoom', code, alias]));
  await store.limitRate(db, uid, 'join', LIMITS.join);
  if (!/^[A-HJ-NP-Z2-9]{6}$/.test(code)) fail('not-found', 'room_unavailable');
  return db.runTransaction(async (tx) => {
    const now = Date.now();
    const [receipt, player, codeDoc] = await tx.getAll(receiptRef, at.player(uid), at.code(code));
    if (receipt.exists) return replay(tx, db, receipt.data(), fingerprint, uid);
    store.requireActivePlayer(player, now);
    if (!codeDoc.exists || store.expired(codeDoc.data(), now)) fail('not-found', 'room_unavailable');
    const roomDoc = await tx.get(at.room(codeDoc.data().roomId));
    if (!roomDoc.exists || store.expired(roomDoc.data(), now)) fail('not-found', 'room_unavailable');
    const { expiresAt, ...room } = roomDoc.data();
    if (!room.memberUids.includes(uid)) {
      // Blocks apply in both directions and look like a bad code, so neither
      // side learns that a block exists.
      const blocks = await tx.getAll(...room.memberUids.flatMap((id) => [at.block(id, uid), at.block(uid, id)]));
      if (blocks.some((doc) => doc.exists)) fail('not-found', 'room_unavailable');
      const previousUids = [...room.memberUids];
      rooms.addMember(room, uid, alias);
      room.version += 1;
      persist(tx, db, now, room, previousUids);
    }
    writeReceipt(tx, receiptRef, now, { uid, fingerprint, room });
    store.touchPlayer(tx, at.player(uid), now);
    return rooms.viewFor(room, uid);
  });
}

const queues = new Map();
/**
 * Runs commands for one room one at a time within this server instance. Players
 * often act together, and competing transactions back off for about a second.
 * This only avoids that wait: correctness across instances comes from the
 * transaction and the version check.
 */
function inRoomOrder(roomId, run) {
  const turn = (queues.get(roomId) ?? Promise.resolve()).then(run, run);
  queues.set(roomId, turn);
  const done = () => { if (queues.get(roomId) === turn) queues.delete(roomId); };
  turn.then(done, done);
  return turn;
}

function limitCommands(room, uid, now) {
  const window = room.members[uid].window;
  const live = window && window.until > now ? window : { until: now + COMMAND_LIMIT.windowMs, count: 0 };
  if (live.count >= COMMAND_LIMIT.max) fail('resource-exhausted', 'rate_limited', { retryAfterMs: live.until - now });
  room.members[uid].window = { until: live.until, count: live.count + 1 };
}

/** Heartbeats carry server time, so neither the host nor the player can fake silence. */
async function isAbsent(tx, db, room, uid, now) {
  if (typeof uid !== 'string' || !room.memberUids.includes(uid)) return false;
  const seen = await tx.get(store.paths(db).presence(room.roomId, uid));
  return !seen.exists || now - seen.data().lastSeen.toMillis() >= rooms.DISCONNECTED_AFTER_MS;
}

async function applyRoomCommand(db, uid, data) {
  const key = store.keyOf(data.idempotencyKey);
  const roomId = store.idOf(data.roomId, 'invalid_room_id');
  const { type, expectedVersion } = data;
  const value = data.value ?? null;
  if (typeof type !== 'string') fail('invalid-argument', 'unsupported_command');
  if (!Number.isInteger(expectedVersion) || expectedVersion < 0) fail('invalid-argument', 'invalid_expected_version');
  if (value !== null && (typeof value !== 'string' || value.length > 1000)) fail('invalid-argument', 'invalid_value');
  const at = store.paths(db);
  const receiptRef = at.receipt(uid, key);
  const fingerprint = store.digest(JSON.stringify([roomId, expectedVersion, type, value]));
  return inRoomOrder(roomId, () => db.runTransaction(async (tx) => {
    const now = Date.now();
    const [receipt, player, roomDoc] = await tx.getAll(receiptRef, at.player(uid), at.room(roomId));
    if (receipt.exists) return replay(tx, db, receipt.data(), fingerprint, uid);
    const { expiresAt, ...room } = roomDoc.exists ? roomDoc.data() : {};
    rooms.requireMember(roomDoc.exists ? room : null, uid);
    // Leaving stays possible while suspended or after the room has ended.
    const ended = room.status === 'closed' || expiresAt.toMillis() <= now;
    if (type !== 'leave') {
      store.requireActivePlayer(player, now);
      if (ended) fail('failed-precondition', 'room_closed');
    }
    if (room.version !== expectedVersion) fail('aborted', 'version_conflict', { currentVersion: room.version });
    limitCommands(room, uid, now);
    const previousUids = [...room.memberUids];
    const absent = type === 'skipPlayer' && await isAbsent(tx, db, room, value, now);
    const { audit, round } = rooms.applyCommand(room, uid, type, value, store.newEntryId, { absent });
    room.version += 1;
    persist(tx, db, now, room, previousUids, ended ? expiresAt : undefined);
    if (round) tx.set(at.round(roomId, round.roundId), { ...round, expiresAt: store.after(now, rooms.ROOM_TTL_MS) });
    writeReceipt(tx, receiptRef, now, { uid, fingerprint, room });
    if (audit) store.audit(tx, db, now, { type: audit, roomId, actorUid: uid, ...(['removeMember', 'skipPlayer'].includes(type) ? { targetUid: value } : {}) });
    return room.memberUids.includes(uid) ? rooms.viewFor(room, uid) : { roomId, left: true };
  }));
}

async function getRoomSnapshot(db, uid, data) {
  const doc = await store.paths(db).room(store.idOf(data.roomId, 'invalid_room_id')).get();
  rooms.requireMember(doc.exists && !store.expired(doc.data(), Date.now()) ? doc.data() : null, uid);
  return rooms.viewFor(doc.data(), uid);
}

/** Lets a client that lost a response learn whether its command committed. */
async function getCommandStatus(db, uid, data) {
  const doc = await store.paths(db).receipt(uid, store.keyOf(data.idempotencyKey)).get();
  return doc.exists ? { committed: true, committedVersion: doc.data().committedVersion } : { committed: false };
}

module.exports = { applyRoomCommand, createRoom, getCommandStatus, getRoomSnapshot, joinRoom, persist };
