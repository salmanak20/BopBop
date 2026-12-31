// EMULATOR: attacks an untrusted, modified client could attempt.
import assert from 'node:assert/strict';
import test from 'node:test';
import { Player, anonymousCaller, db, service, started, submitAll } from './client.mjs';

const int = (value) => ({ integerValue: String(value) });
const text = (value) => ({ stringValue: value });

test('clients cannot write any game, score or safety document directly', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  const targets = [
    `rooms/${room.roomId}`, `roomViews/${room.roomId}`, `roomCodes/${room.code}`, `rounds/${room.roomId}_g1-r1`,
    `commandReceipts/${host.uid}_x`, `players/${host.uid}`, `players/${host.uid}/blocks/x`, `rateLimits/${host.uid}_join`,
    'reports/x', 'moderationActions/x', 'auditEvents/x', 'anything/else',
  ];
  for (const path of targets) {
    assert.equal(await host.database(path, { method: 'PATCH', fields: { version: int(99), hostUid: text(host.uid) } }), 403, `write ${path}`);
    assert.equal(await host.database(path, { method: 'DELETE' }), 403, `delete ${path}`);
  }
  assert.equal((await host.snapshot(room.roomId)).version, room.version);
});

test('members read only the sanitized view; private state is unreadable', async () => {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  const outsider = await Player.guest();
  assert.equal(await host.database(`roomViews/${room.roomId}`), 200);
  assert.equal(await guest.database(`roomViews/${room.roomId}`), 200);
  for (const [who, path] of [
    [outsider, `roomViews/${room.roomId}`], [anonymousCaller(), `roomViews/${room.roomId}`], [host, 'roomViews'],
    [host, `rooms/${room.roomId}`], [host, `roomCodes/${room.code}`], [host, 'reports'], [host, 'moderationActions'],
    [host, 'auditEvents'], [host, `players/${guest.uid}/blocks/x`], [outsider, `roomViews/${room.roomId}/presence/${host.uid}`],
  ]) assert.equal(await who.database(path), 403, `read ${path}`);
});

test('the live view never leaks unrevealed answers, authors or votes', async () => {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  const one = await host.run(room, 'submitAnswer', 'top secret');
  const view = async () => JSON.stringify((await db.doc(`roomViews/${room.roomId}`).get()).data());
  assert.ok(!(await view()).includes('top secret'));
  const two = await guest.run(one, 'submitAnswer', 'other');
  assert.ok(!(await view()).includes('authorUid'));
  await host.run(two, 'castVote', (await guest.snapshot(room.roomId)).viewerEntryId);
  const live = (await db.doc(`roomViews/${room.roomId}`).get()).data();
  assert.deepEqual(live.round.votedUids, [host.uid]);
  assert.ok(!('votes' in live.round) && !('viewerEntryId' in live));
});

test('forged identity, host flags and scores in the payload are ignored', async () => {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  const forged = { ...guest.command(room, 'endGame'), uid: host.uid, hostUid: guest.uid, role: 'host' };
  await guest.refused('applyRoomCommand', forged, 'host_required');
  const done = await guest.call('applyRoomCommand', { ...guest.command(room, 'submitAnswer', 'fair'), scores: { [guest.uid]: 999 }, phase: 'complete' });
  assert.equal(done.scores[guest.uid], 0);
  assert.equal(done.phase, 'answer');
  await host.refuse(done, 'finalizeScores', null, 'server_only_operation');
  await host.refuse(done, 'setScore', '999', 'unsupported_command');
});

test('outsiders cannot command, probe or vote in a room', async () => {
  const { players, room } = await started(2, 'wrongos');
  const voting = await submitAll(players, room);
  const outsider = await Player.guest();
  await outsider.refuse(voting, 'castVote', voting.round.entries[0].entryId, 'not_a_member');
  await outsider.refused('getRoomSnapshot', { roomId: room.roomId }, 'not_a_member');
  await outsider.refused('getRoomSnapshot', { roomId: 'does-not-exist' }, 'not_a_member');
  await outsider.refused('getRoomSnapshot', { roomId: '../rooms/x' }, 'invalid_room_id');
});

test('malformed envelopes are refused', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  const good = host.command(room, 'submitAnswer', 'x');
  await host.refused('applyRoomCommand', { ...good, idempotencyKey: 'short' }, 'invalid_idempotency_key');
  await host.refused('applyRoomCommand', { ...good, idempotencyKey: undefined }, 'invalid_idempotency_key');
  await host.refused('applyRoomCommand', { ...good, expectedVersion: '1' }, 'invalid_expected_version');
  await host.refused('applyRoomCommand', { ...good, value: { $gt: '' } }, 'invalid_value');
  await host.refused('applyRoomCommand', { ...good, type: '__proto__' }, 'unsupported_command');
  assert.equal((await host.tryCall('applyRoomCommand', [])).reason, 'invalid_payload');
});

test('presence exists only for members and cannot be created or faked', async () => {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  const path = (uid) => `roomViews/${room.roomId}/presence/${uid}`;
  assert.equal(await guest.database(path(host.uid), { method: 'PATCH', fields: { lastSeen: { timestampValue: new Date().toISOString() } } }), 403);
  assert.equal(await host.database(path(host.uid), { method: 'PATCH', fields: { lastSeen: { timestampValue: '2099-01-01T00:00:00Z' } } }), 403);
  const members = async () => (await db.collection(`roomViews/${room.roomId}/presence`).get()).docs.map((doc) => doc.id).sort();
  assert.deepEqual(await members(), [host.uid, guest.uid].sort());
  await guest.run(room, 'leave');
  assert.deepEqual(await members(), [host.uid]);
  // A former member can no longer send any heartbeat, even a well-formed one.
  assert.equal(await guest.beat(room.roomId), 403);
  assert.equal(await host.beat(room.roomId), 403, 'just seen: another write so soon is refused');
  const { Timestamp } = service('../node_modules/firebase-admin/lib/firestore');
  await db.doc(path(host.uid)).update({ lastSeen: Timestamp.fromMillis(Date.now() - 11000) });
  assert.equal(await host.beat(room.roomId), 200);
  assert.equal(await host.beat(room.roomId), 403);
});

test('oversized and disguised text is refused by the server', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  await host.refuse(room, 'submitAnswer', 'x'.repeat(1001), 'invalid_value');
  await host.refuse(room, 'submitAnswer', 'x'.repeat(500000), 'invalid_value');
  await host.refuse(room, 'submitAnswer', 'see discord.gg/abc', 'link_not_allowed');
  await host.refuse(room, 'submitAnswer', '\u200B\u200B', 'empty_text');
  await host.refused('createRoom', { alias: 'x'.repeat(500000), idempotencyKey: 'long-enough' }, 'invalid_alias');
  await host.refused('createRoom', { alias: 'BopBop Moderator', idempotencyKey: 'long-enough' }, 'alias_not_allowed');
  assert.equal((await host.snapshot(room.roomId)).version, room.version);
});
