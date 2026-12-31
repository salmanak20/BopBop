// EMULATOR: authentication and room lifecycle.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';
import { Player, adminAuth, anonymousCaller, authCall, db, entryOf, lobby, service, started, submitAll } from './client.mjs';

test('guests get distinct identities; missing and invalid tokens are refused', async () => {
  const [a, b] = await Promise.all([Player.guest(), Player.guest()]);
  assert.notEqual(a.uid, b.uid);
  await anonymousCaller().refused('createRoom', { alias: 'X', idempotencyKey: randomUUID() }, 'authentication_required');
  const forged = new Player({ localId: a.uid, idToken: 'not.a.token' });
  assert.equal((await forged.tryCall('createRoom', { alias: 'X', idempotencyKey: randomUUID() })).code, 'UNAUTHENTICATED');
});

test('a guest who links an email account keeps the same identity and room', async () => {
  const guest = await Player.guest();
  const room = await guest.create();
  const email = `${randomUUID()}@example.test`;
  const password = randomUUID();
  const linked = await authCall('update', { idToken: guest.token, email, password });
  assert.equal(linked.localId, guest.uid);
  const back = new Player(await authCall('signInWithPassword', { email, password }));
  assert.equal((await back.snapshot(room.roomId)).hostUid, guest.uid);
});

test('room creation is idempotent and issues a code the app accepts', async () => {
  const host = await Player.guest();
  const key = randomUUID();
  const room = await host.create('Host', key);
  assert.match(room.code, /^[A-HJ-NP-Z2-9]{6}$/);
  assert.equal((await host.create('Host', key)).roomId, room.roomId);
  await host.refused('createRoom', { alias: 'Other', idempotencyKey: key }, 'idempotency_key_reused');
});

test('aliases must be short, distinct and pass the safety check', async () => {
  const host = await Player.guest();
  const room = await host.create('Sam');
  const guest = await Player.guest();
  const join = (alias) => ({ code: room.code, alias, idempotencyKey: randomUUID() });
  await guest.refused('joinRoom', join('Sam'), 'alias_taken');
  await guest.refused('joinRoom', join('s\u200BAM'), 'alias_taken');
  await guest.refused('joinRoom', join('x'.repeat(21)), 'invalid_alias');
  await guest.refused('joinRoom', join('a@example.com'), 'alias_not_allowed');
});

test('joining twice adds one member; bad codes look alike', async () => {
  const host = await Player.guest();
  const room = await host.create();
  const guest = await Player.guest();
  const first = await guest.join(room.code.toLowerCase(), 'Guest');
  const second = await guest.join(room.code, 'Guest');
  assert.equal(second.version, first.version);
  assert.equal(second.members.length, 2);
  for (const code of ['ZZZZZZ', 'nope', '', null]) await guest.refused('joinRoom', { code, alias: 'G', idempotencyKey: randomUUID() }, 'room_unavailable');
});

test('code guessing is rate limited, including failed attempts', async () => {
  const guesser = await Player.guest();
  const attempt = () => guesser.tryCall('joinRoom', { code: 'ZZZZZZ', alias: 'G', idempotencyKey: randomUUID() });
  for (let i = 0; i < 20; i += 1) assert.equal((await attempt()).reason, 'room_unavailable');
  assert.equal((await attempt()).reason, 'rate_limited');
});

test('a ninth player is refused', async () => {
  const { room } = await lobby(8);
  const ninth = await Player.guest();
  await ninth.refused('joinRoom', { code: room.code, alias: 'Nine', idempotencyKey: randomUUID() }, 'room_full');
});

test('simultaneous joins for the last seat admit exactly one', async () => {
  const { room, players } = await lobby(7);
  const rivals = await Promise.all([Player.guest(), Player.guest(), Player.guest()]);
  const results = await Promise.all(rivals.map((p, i) => p.tryCall('joinRoom', { code: room.code, alias: `Rival ${i}`, idempotencyKey: randomUUID() })));
  assert.equal(results.filter((r) => r.ok).length, 1, JSON.stringify(results));
  assert.equal((await players[0].snapshot(room.roomId)).members.length, 8);
});

test('host removes a member, who loses access and cannot rejoin', async () => {
  const { players: [host, guest], room } = await lobby(2);
  await guest.refuse(room, 'removeMember', host.uid, 'host_required');
  await host.refuse(room, 'removeMember', host.uid, 'cannot_remove_self');
  const after = await host.run(room, 'removeMember', guest.uid);
  assert.deepEqual(after.memberUids, [host.uid]);
  await guest.refused('getRoomSnapshot', { roomId: room.roomId }, 'not_a_member');
  await guest.refused('joinRoom', { code: room.code, alias: 'Back', idempotencyKey: randomUUID() }, 'room_unavailable');
});

test('a guest can leave and rejoin; the host leaving closes the room', async () => {
  const { players: [host, guest], room } = await lobby(2);
  assert.equal((await guest.run(room, 'leave')).left, true);
  const again = await guest.join(room.code, 'Guest');
  await host.run(again, 'leave');
  const closed = await guest.snapshot(room.roomId);
  assert.equal(closed.status, 'closed');
  await guest.refuse(closed, 'setReady', 'true', 'room_closed');
});

test('starting needs a host, a supported game, two players and readiness', async () => {
  const host = await Player.guest();
  let room = await host.create();
  await host.refuse(room, 'start', null, 'game_not_selected');
  await host.refuse(room, 'selectGame', 'slangClash', 'game_not_available_online');
  room = await host.run(room, 'selectGame', 'wrongos');
  await host.refuse(room, 'start', null, 'not_enough_players');
  const guest = await Player.guest();
  room = await guest.join(room.code, 'Guest');
  await guest.refuse(room, 'start', null, 'host_required');
  await host.refuse(room, 'start', null, 'players_not_ready');
});

test('expired rooms stop working and are purged with their code', async () => {
  const { players: [host], room } = await lobby(2);
  const { Timestamp } = service('../node_modules/firebase-admin/lib/firestore');
  await db.doc(`rooms/${room.roomId}`).update({ expiresAt: Timestamp.fromMillis(1) });
  await host.refuse(room, 'setReady', 'true', 'room_closed');
  await host.refused('getRoomSnapshot', { roomId: room.roomId }, 'not_a_member');
  await service('account_service').purgeExpired(db);
  const left = await Promise.all(['rooms', 'roomViews'].map((c) => db.doc(`${c}/${room.roomId}`).get()));
  assert.ok(left.every((doc) => !doc.exists));
  assert.equal((await db.doc(`roomCodes/${room.code}`).get()).exists, false);
});

test('leaving an expired room neither revives it nor takes back its code', async () => {
  const { players: [host, guest], room } = await lobby(2);
  const { Timestamp } = service('../node_modules/firebase-admin/lib/firestore');
  await db.doc(`rooms/${room.roomId}`).update({ expiresAt: Timestamp.fromMillis(1) });
  // The code has since been handed to a new room.
  await db.doc(`roomCodes/${room.code}`).set({ roomId: 'newer-room', expiresAt: Timestamp.fromMillis(Date.now() + 60000) });
  assert.equal((await guest.run(room, 'leave')).left, true);
  assert.equal((await db.doc(`roomCodes/${room.code}`).get()).data().roomId, 'newer-room');
  assert.equal((await db.doc(`rooms/${room.roomId}`).get()).data().expiresAt.toMillis(), 1);
  await host.refused('getRoomSnapshot', { roomId: room.roomId }, 'not_a_member');
});

test('a deleted or disabled account cannot start anything with its old token', async () => {
  const [gone, disabled] = await Promise.all([Player.guest(), Player.guest()]);
  await gone.call('deleteAccount', {});
  await adminAuth.updateUser(disabled.uid, { disabled: true });
  for (const player of [gone, disabled]) {
    const refused = await player.refused('createRoom', { alias: 'Ghost', idempotencyKey: randomUUID() }, 'account_missing');
    assert.equal(refused.code, 'UNAUTHENTICATED');
  }
  assert.equal((await db.doc(`players/${gone.uid}`).get()).exists, false);
});

test('account deletion erases answers left in games that carried on', async () => {
  const { players: [host, amy, bob], room } = await started(3, 'wrongos');
  const voting = await submitAll([host, amy, bob], room);
  await bob.run(voting, 'leave'); // Left earlier, so no longer a member...
  assert.ok(JSON.stringify((await db.doc(`rooms/${room.roomId}`).get()).data()).includes('answer 2'));
  await bob.call('deleteAccount', {});
  let now = await host.snapshot(room.roomId);
  now = await host.run(now, 'castVote', await entryOf(amy, room.roomId));
  now = await amy.run(now, 'castVote', await entryOf(host, room.roomId));
  const stored = async () => JSON.stringify([(await db.doc(`rooms/${room.roomId}`).get()).data(), (await db.doc(`rounds/${room.roomId}_g1-r1`).get()).data()]);
  assert.ok(!(await stored()).includes('answer 2') && !(await stored()).includes(bob.uid));
  assert.equal(now.phase, 'roundResult');
});

test('account deletion closes hosted rooms and erases player data', async () => {
  const { players: [host, guest], room } = await lobby(2);
  await host.call('blockPlayer', { targetUid: 'someone' });
  assert.equal((await host.call('deleteAccount', {})).deleted, true);
  const view = await guest.snapshot(room.roomId);
  assert.equal(view.status, 'closed');
  assert.ok(!JSON.stringify(view).includes('"Host"'), 'alias is erased');
  await assert.rejects(adminAuth.getUser(host.uid), /no user record/);
  assert.equal((await db.doc(`players/${host.uid}/blocks/someone`).get()).exists, false);
  assert.equal((await db.collection('commandReceipts').where('uid', '==', host.uid).get()).size, 0);
});
