const crypto = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');

initializeApp();
const db = getFirestore();
const games = ['judgeALot', 'wrongos', 'roastAThing'];
const phases = ['lobby', 'answer', 'vote', 'judgeDecision', 'roundResult', 'complete', 'closed'];
const digest = (value) => crypto.createHash('sha256').update(value).digest('hex');
const fail = (code, message = code) => { throw new HttpsError(code, message); };
function auth(context) {
  if (!context.auth || !context.auth.uid) fail('unauthenticated');
  return context.auth.uid;
}
function object(data) {
  if (!data || typeof data !== 'object' || Array.isArray(data)) fail('invalid-argument');
  return data;
}
function keyOf(uid, key) {
  if (typeof key !== 'string' || key.length < 8 || key.length > 128) fail('invalid-argument', 'invalid_idempotency_key');
  return `${uid}_${digest(key)}`;
}
function alias(value) {
  if (typeof value !== 'string' || [...value.trim()].length < 1 || [...value.trim()].length > 20) fail('invalid-argument', 'invalid_alias');
  return value.trim();
}
function member(room, uid) {
  if (!room.members || !room.members[uid] || room.members[uid].leftAt) fail('permission-denied', 'not_a_member');
  return room.members[uid];
}
function host(room, uid) {
  if (room.hostUid !== uid) fail('permission-denied', 'host_required');
}
function version(room, expected) {
  if (!Number.isInteger(expected) || room.version !== expected) fail('aborted', `version_conflict:${room.version}`);
}
function snapshot(room) {
  return { roomId: room.roomId, hostUid: room.hostUid, code: room.code,
    gameId: room.gameId || null, phase: room.phase, status: room.status,
    roundIndex: room.roundIndex, roundCount: room.roundCount, version: room.version,
    members: Object.entries(room.members).filter(([, m]) => !m.leftAt).map(([uid, m]) => ({ uid, alias: m.alias, role: m.role, ready: m.ready })),
    submissions: room.phase === 'answer' ? {} : (room.submissions || {}),
    votesSubmitted: Object.keys(room.votes || {}).length, scores: room.scores || {} };
}
function finishVotes(room) {
  const tally = {};
  for (const target of Object.values(room.votes)) if (target) tally[target] = (tally[target] || 0) + 1;
  const high = Math.max(0, ...Object.values(tally));
  const winners = Object.keys(tally).filter((uid) => tally[uid] === high);
  if (!winners.length) { room.phase = 'roundResult'; room.winnerUids = []; return; }
  if (room.gameId === 'judgeALot' && winners.length > 1) {
    const active = Object.keys(room.members).filter((uid) => !room.members[uid].leftAt);
    room.judgeUid = active[room.roundIndex % active.length];
    room.decisionCandidates = winners;
    room.phase = 'judgeDecision';
    return;
  }
  for (const uid of winners) room.scores[uid] = (room.scores[uid] || 0) + 1;
  room.winnerUids = winners;
  room.phase = 'roundResult';
}

exports.createRoom = onCall(async (request) => {
  const uid = auth(request); const data = object(request.data); const idKey = keyOf(uid, data.idempotencyKey);
  const receiptRef = db.collection('commandReceipts').doc(idKey);
  const roomRef = db.collection('rooms').doc();
  const fingerprint = digest(JSON.stringify(data));
  return db.runTransaction(async (tx) => {
    const prior = await tx.get(receiptRef);
    if (prior.exists) { if (prior.data().fingerprint !== fingerprint) fail('already-exists', 'idempotency_key_reused'); return prior.data().response; }
    const code = crypto.randomBytes(5).toString('hex').toUpperCase();
    const room = { roomId: roomRef.id, code, hostUid: uid, memberUids: [uid], members: { [uid]: { alias: alias(data.alias), role: 'host', ready: true } },
      version: 0, phase: 'lobby', status: 'lobby', gameId: null, roundIndex: 0, roundCount: 3, scores: {}, submissions: {}, votes: {} };
    const response = snapshot(room);
    tx.create(roomRef, room); tx.create(receiptRef, { uid, fingerprint, response, createdAt: FieldValue.serverTimestamp() });
    return response;
  });
});

exports.joinRoom = onCall(async (request) => {
  const uid = auth(request); const data = object(request.data); const idKey = keyOf(uid, data.idempotencyKey);
  const receiptRef = db.collection('commandReceipts').doc(idKey);
  const fingerprint = digest(JSON.stringify(data));
  const found = await db.collection('rooms').where('code', '==', String(data.code || '').trim().toUpperCase()).limit(1).get();
  if (found.empty) fail('not-found', 'room_unavailable');
  const roomRef = found.docs[0].ref;
  return db.runTransaction(async (tx) => {
    const prior = await tx.get(receiptRef); if (prior.exists) { if (prior.data().fingerprint !== fingerprint) fail('already-exists', 'idempotency_key_reused'); return prior.data().response; }
    const roomDoc = await tx.get(roomRef); if (!roomDoc.exists) fail('not-found'); const room = roomDoc.data();
    if (room.phase !== 'lobby' || room.status !== 'lobby') fail('failed-precondition', 'room_unavailable');
    if (room.members[uid] && room.members[uid].leftAt) fail('failed-precondition', 'former_member_cannot_rejoin');
    if (!room.members[uid] && Object.keys(room.members).filter((id) => !room.members[id].leftAt).length >= 8) fail('resource-exhausted', 'room_full');
    const isNewMember = !room.members[uid];
    room.members[uid] ||= { alias: alias(data.alias), role: 'player', ready: false };
    room.memberUids = Object.keys(room.members).filter((id) => !room.members[id].leftAt);
    if (isNewMember) room.version++;
    const response = snapshot(room); tx.set(roomRef, room); tx.create(receiptRef, { uid, fingerprint, response, createdAt: FieldValue.serverTimestamp() }); return response;
  });
});

exports.applyRoomCommand = onCall(async (request) => {
  const uid = auth(request); const data = object(request.data); const idKey = keyOf(uid, data.idempotencyKey);
  if (typeof data.roomId !== 'string' || !data.roomId) fail('invalid-argument');
  const roomRef = db.collection('rooms').doc(data.roomId); const receiptRef = db.collection('commandReceipts').doc(idKey);
  const fingerprint = digest(JSON.stringify({ roomId: data.roomId, expectedVersion: data.expectedVersion, type: data.type, payload: data.payload || {} }));
  return db.runTransaction(async (tx) => {
    const [prior, roomDoc] = await Promise.all([tx.get(receiptRef), tx.get(roomRef)]);
    if (prior.exists) { if (prior.data().fingerprint !== fingerprint) fail('already-exists', 'idempotency_key_reused'); return prior.data().response; }
    if (!roomDoc.exists) fail('not-found', 'room_not_found'); const room = roomDoc.data();
    const actor = member(room, uid); version(room, data.expectedVersion); const payload = object(data.payload || {});
    switch (data.type) {
      case 'leave':
        if (actor.role === 'host') { room.status = 'closed'; room.phase = 'closed'; }
        else { room.members[uid].leftAt = Date.now(); }
        room.memberUids = Object.keys(room.members).filter((id) => !room.members[id].leftAt);
        break;
      case 'closeRoom': host(room, uid); room.status = 'closed'; room.phase = 'closed'; break;
      case 'selectGame':
        host(room, uid); if (room.phase !== 'lobby' || !games.includes(payload.gameId)) fail('failed-precondition', 'invalid_game_or_phase');
        room.gameId = payload.gameId; break;
      case 'start':
        host(room, uid); if (room.phase !== 'lobby' || !room.gameId) fail('failed-precondition', 'game_not_selected');
        if (Object.keys(room.members).filter((id) => !room.members[id].leftAt).length < 2) fail('failed-precondition', 'not_enough_players');
        if (Object.values(room.members).some((m) => !m.leftAt && !m.ready)) fail('failed-precondition', 'players_not_ready');
        room.status = 'playing'; room.phase = 'answer'; break;
      case 'setReady':
        if (room.phase !== 'lobby' || typeof payload.ready !== 'boolean') fail('failed-precondition', 'invalid_ready');
        room.members[uid].ready = payload.ready; break;
      case 'submit': {
        if (room.phase !== 'answer' || typeof payload.text !== 'string' || [...payload.text.trim()].length < 1 || [...payload.text.trim()].length > 140 || /[\u0000-\u0008\u000B\u000C\u000E-\u001F]/u.test(payload.text)) fail('failed-precondition', 'invalid_submission');
        if (room.submissions[uid]) fail('already-exists', 'duplicate_submission');
        room.submissions[uid] = payload.text.trim();
        const active = Object.keys(room.members).filter((id) => !room.members[id].leftAt);
        if (active.every((id) => room.submissions[id])) room.phase = 'vote';
        break;
      }
      case 'vote':
        if (room.phase !== 'vote') fail('failed-precondition', 'wrong_phase');
        if (payload.targetUid !== null && (typeof payload.targetUid !== 'string' || payload.targetUid === uid || !room.submissions[payload.targetUid])) fail('invalid-argument', 'invalid_vote_target');
        if (Object.hasOwn(room.votes, uid)) fail('already-exists', 'duplicate_vote');
        room.votes[uid] = payload.targetUid;
        if (Object.keys(room.votes).length === Object.keys(room.members).filter((id) => !room.members[id].leftAt).length) finishVotes(room);
        break;
      case 'judgeDecision':
        if (room.phase !== 'judgeDecision' || uid !== room.judgeUid || !room.decisionCandidates.includes(payload.targetUid)) fail('permission-denied', 'invalid_judge_decision');
        room.scores[payload.targetUid] = (room.scores[payload.targetUid] || 0) + 1; room.winnerUids = [payload.targetUid]; room.phase = 'roundResult'; break;
      case 'nextRound':
        host(room, uid); if (room.phase !== 'roundResult') fail('failed-precondition', 'wrong_phase');
        room.roundIndex++; if (room.roundIndex >= room.roundCount) { room.phase = 'complete'; room.status = 'closed'; }
        else { room.phase = 'answer'; room.submissions = {}; room.votes = {}; room.winnerUids = []; }
        break;
      default: fail('invalid-argument', 'unsupported_command');
    }
    if (!phases.includes(room.phase)) fail('internal');
    room.version++;
    const response = snapshot(room); tx.set(roomRef, room); tx.create(receiptRef, { uid, fingerprint, response, createdAt: FieldValue.serverTimestamp() }); return response;
  });
});

exports.getRoomSnapshot = onCall(async (request) => {
  const uid = auth(request); const roomId = request.data && request.data.roomId;
  if (typeof roomId !== 'string') fail('invalid-argument');
  const doc = await db.collection('rooms').doc(roomId).get(); if (!doc.exists) fail('not-found');
  const room = doc.data(); member(room, uid); return snapshot(room);
});
