import assert from 'node:assert/strict';

const projectId = 'demo-bopbop';
const authBase = 'http://127.0.0.1:9198/identitytoolkit.googleapis.com/v1';
const firestoreBase = `http://127.0.0.1:8188/v1/projects/${projectId}/databases/(default)/documents`;
const functionsBase = `http://127.0.0.1:5001/${projectId}/us-central1`;

async function request(url, { method = 'GET', token, body } = {}) {
  return fetch(url, { method, headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(body ? { 'Content-Type': 'application/json' } : {}) }, ...(body ? { body: JSON.stringify(body) } : {}) });
}
async function guest() {
  const response = await request(`${authBase}/accounts:signUp?key=emulator-only`, { method: 'POST', body: { returnSecureToken: true } });
  const text = await response.text(); assert.equal(response.status, 200, text); return JSON.parse(text);
}
async function call(name, token, data) {
  const response = await request(`${functionsBase}/${name}`, { method: 'POST', token, body: { data } });
  const body = await response.json(); assert.equal(response.status, 200, `${name}: ${JSON.stringify(body)}`); return body.result;
}
async function callError(name, token, data, status) {
  const response = await request(`${functionsBase}/${name}`, { method: 'POST', token, body: { data } });
  const body = await response.json(); assert.equal(response.status, status, `${name} unexpected result: ${JSON.stringify(body)}`); return body.error;
}

const host = await guest(); const player = await guest();
assert.notEqual(host.localId, player.localId);
const anonymousCreate = await request(`${functionsBase}/createRoom`, { method: 'POST', body: { data: { alias: 'Anon', idempotencyKey: 'anonymous-create-test' } } });
assert.equal(anonymousCreate.status, 401, 'callable rejects anonymous requests');
const directCreate = await request(`${firestoreBase}/rooms/direct-create`, { method: 'PATCH', token: host.idToken, body: { fields: { hostUid: { stringValue: host.localId }, memberUids: { arrayValue: { values: [{ stringValue: host.localId }] } }, version: { integerValue: '0' }, phase: { stringValue: 'lobby' }, gameId: { nullValue: null }, status: { stringValue: 'lobby' } } } });
assert.equal(directCreate.status, 403, 'clients cannot create rooms directly');

let room = await call('createRoom', host.idToken, { alias: 'Host', idempotencyKey: 'create-room-test' });
const createReplay = await call('createRoom', host.idToken, { alias: 'Host', idempotencyKey: 'create-room-test' });
assert.equal(createReplay.roomId, room.roomId, 'room creation is idempotent');
const reusedCreateKey = await callError('createRoom', host.idToken, { alias: 'Different', idempotencyKey: 'create-room-test' }, 409);
assert.equal(reusedCreateKey.status, 'ALREADY_EXISTS');
let roomUrl = `${firestoreBase}/rooms/${room.roomId}`;
assert.equal((await request(roomUrl, { token: host.idToken })).status, 403, 'clients cannot read raw private room document');
assert.equal((await request(roomUrl, { token: player.idToken })).status, 403, 'outsider cannot read room');
assert.equal((await request(roomUrl)).status, 403, 'anonymous cannot read room');
const memberSnapshot = await call('getRoomSnapshot', host.idToken, { roomId: room.roomId });
assert.equal(memberSnapshot.roomId, room.roomId, 'member can request a sanitized snapshot');
await callError('getRoomSnapshot', player.idToken, { roomId: room.roomId }, 403);
for (const field of ['phase', 'gameId', 'version']) {
  const value = field === 'version' ? { integerValue: '99' } : { stringValue: 'forged' };
  const res = await request(`${roomUrl}?updateMask.fieldPaths=${field}`, { method: 'PATCH', token: host.idToken, body: { fields: { [field]: value } } });
  assert.equal(res.status, 403, `host cannot directly change ${field}`);
}
const scoreWrite = await request(`${roomUrl}/scores/${host.localId}`, { method: 'PATCH', token: host.idToken, body: { fields: { points: { integerValue: '999' } } } });
assert.equal(scoreWrite.status, 403, 'client cannot write scores');

room = await call('joinRoom', player.idToken, { code: room.code, alias: 'Player', idempotencyKey: 'join-player-test' });
const joinReplay = await call('joinRoom', player.idToken, { code: room.code, alias: 'Player', idempotencyKey: 'join-player-test' });
assert.equal(joinReplay.version, room.version, 'room join is idempotent');
const outsiderHostAttempt = await callError('applyRoomCommand', player.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'outsider-host-test', type: 'selectGame', payload: { gameId: 'wrongos' } }, 403);
assert.equal(outsiderHostAttempt.status, 'PERMISSION_DENIED');
const raceVersion = room.version;
const races = await Promise.all([
  request(`${functionsBase}/applyRoomCommand`, { method: 'POST', token: host.idToken, body: { data: { roomId: room.roomId, expectedVersion: raceVersion, idempotencyKey: 'race-host-test', type: 'setReady', payload: { ready: true } } } }),
  request(`${functionsBase}/applyRoomCommand`, { method: 'POST', token: player.idToken, body: { data: { roomId: room.roomId, expectedVersion: raceVersion, idempotencyKey: 'race-player-test', type: 'setReady', payload: { ready: true } } } }),
]);
const raceBodies = await Promise.all(races.map((r) => r.json()));
assert.equal(races.filter((r) => r.status === 200).length, 1, 'exactly one same-version transaction commits');
assert.equal(races.filter((r) => r.status !== 200).length, 1, 'concurrent stale transaction conflicts');
room = raceBodies.find((b) => b.result)?.result;
const winner = raceBodies.find((b) => b.result);
const missingReadyUid = winner.result.members.find((m) => !m.ready)?.uid;
if (missingReadyUid) {
  room = await call('applyRoomCommand', missingReadyUid === host.localId ? host.idToken : player.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'ready-after-race-test', type: 'setReady', payload: { ready: true } });
}
const stale = await callError('applyRoomCommand', host.idToken, { roomId: room.roomId, expectedVersion: 0, idempotencyKey: 'stale-version-test', type: 'setReady', payload: { ready: true } }, 409);
assert.equal(stale.status, 'ABORTED');
room = await call('applyRoomCommand', host.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'select-game-test', type: 'selectGame', payload: { gameId: 'wrongos' } });
room = await call('applyRoomCommand', host.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'start-test', type: 'start', payload: {} });
room = await call('applyRoomCommand', host.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'submit-host-test', type: 'submit', payload: { text: 'Moon cheese' } });
assert.deepEqual(room.submissions, {}, 'answers remain hidden until submissions close');
room = await call('applyRoomCommand', player.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'submit-player-test', type: 'submit', payload: { text: 'Tiny submarine' } });
assert.equal(Object.keys(room.submissions).length, 2, 'answers are revealed when voting begins');
room = await call('applyRoomCommand', host.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'vote-host-test', type: 'vote', payload: { targetUid: player.localId } });
const duplicateVote = await callError('applyRoomCommand', host.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'vote-host-second', type: 'vote', payload: { targetUid: player.localId } }, 409);
assert.equal(duplicateVote.status, 'ALREADY_EXISTS');
const playerVoteExpectedVersion = room.version;
room = await call('applyRoomCommand', player.idToken, { roomId: room.roomId, expectedVersion: room.version, idempotencyKey: 'vote-player-test', type: 'vote', payload: { targetUid: host.localId } });
assert.equal(room.phase, 'roundResult'); assert.equal(room.scores[host.localId], 1); assert.equal(room.scores[player.localId], 1, 'server awards tied top vote');
const replay = await call('applyRoomCommand', player.idToken, { roomId: room.roomId, expectedVersion: playerVoteExpectedVersion, idempotencyKey: 'vote-player-test', type: 'vote', payload: { targetUid: host.localId } });
assert.equal(replay.version, room.version, 'duplicate command returns the stored result');
console.log('Firebase Auth/Firestore/Functions emulator checks passed: trusted create/join, member privacy, direct-write denial, host/member authorization, conflicting concurrent commands, stale version, duplicate vote, authoritative tie scoring and idempotency replay.');
