// EMULATOR: reports, blocks and restricted moderation.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';
import { Player, adminAuth, authCall, db, entryOf, started, submitAll } from './client.mjs';

async function moderator() {
  const email = `${randomUUID()}@example.test`;
  const password = randomUUID();
  const { localId } = await authCall('signUp', { email, password });
  await adminAuth.setCustomUserClaims(localId, { moderator: true });
  return new Player(await authCall('signInWithPassword', { email, password }));
}
async function reported() {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  const voting = await submitAll([host, guest], room);
  const request = { roomId: room.roomId, roundId: voting.round.roundId, contentId: await entryOf(guest, room.roomId), reason: 'harassment' };
  return { host, guest, room, voting, request };
}

test('a report is stored once, with server-side evidence, and reveals nothing', async () => {
  const { host, guest, request } = await reported();
  const first = await host.call('submitReport', { ...request, targetUid: 'forged', evidenceText: 'forged' });
  assert.deepEqual(Object.keys(first).sort(), ['duplicate', 'reportId']);
  assert.equal((await host.call('submitReport', request)).duplicate, true);
  const [a, b] = await Promise.all([host.call('submitReport', request), host.call('submitReport', { ...request, reason: 'hate' })]);
  assert.ok(a.duplicate && b.duplicate);
  const stored = (await db.doc(`reports/${first.reportId}`).get()).data();
  assert.equal(stored.targetUid, guest.uid);
  assert.equal(stored.evidenceText, 'answer 1');
  for (const who of [host, guest]) assert.equal(await who.database(`reports/${first.reportId}`), 403);
});

test('reports need membership, real content and someone else as the author', async () => {
  const { host, guest, request } = await reported();
  const outsider = await Player.guest();
  await outsider.refused('submitReport', request, 'content_not_found');
  await guest.refused('submitReport', request, 'cannot_report_self');
  await host.refused('submitReport', { ...request, contentId: 'made-up' }, 'content_not_found');
  await host.refused('submitReport', { ...request, reason: 'boring' }, 'invalid_reason');
  assert.equal((await host.call('submitReport', { ...request, contentId: `member_${guest.uid}` })).duplicate, false);
});

test('leaving mid-round does not destroy reportable evidence', async () => {
  const { host, guest, voting, request } = await reported();
  await guest.run(voting, 'leave');
  assert.equal((await host.call('submitReport', request)).duplicate, false);
});

test('report flooding is limited', async () => {
  const { host, request } = await reported();
  for (let i = 0; i < 20; i += 1) await host.tryCall('submitReport', { ...request, contentId: `fake-${i}` });
  await host.refused('submitReport', request, 'rate_limited');
});

test('a block keeps both players out of each other’s rooms without saying why', async () => {
  const [a, b] = await Promise.all([Player.guest(), Player.guest()]);
  await a.call('blockPlayer', { targetUid: b.uid });
  const [roomA, roomB] = [await a.create(), await b.create()];
  const join = (code) => ({ code, alias: 'Joiner', idempotencyKey: randomUUID() });
  await b.refused('joinRoom', join(roomA.code), 'room_unavailable');
  await a.refused('joinRoom', join(roomB.code), 'room_unavailable');
  assert.equal(await b.database(`players/${a.uid}/blocks/${b.uid}`), 403);
  await a.call('unblockPlayer', { targetUid: b.uid });
  await b.join(roomA.code, 'Joiner');
  await a.refused('blockPlayer', { targetUid: a.uid }, 'cannot_block_self');
});

test('moderator tools refuse guests, players and self-made roles', async () => {
  const { host, request } = await reported();
  const { reportId } = await host.call('submitReport', request);
  await host.refused('listReports', {}, 'moderator_required');
  await host.refused('moderateReport', { reportId, action: 'dismiss', reasonCode: 'other', moderator: true }, 'moderator_required');
  await db.doc(`players/${host.uid}`).set({ moderator: true, role: 'moderator' }, { merge: true });
  await host.refused('listReports', {}, 'moderator_required');
  await adminAuth.setCustomUserClaims(host.uid, { moderator: true });
  await host.refresh(); // Even a real claim must not work on a guest account.
  await host.refused('listReports', {}, 'moderator_required');
});

test('a moderator removes content once; the decision is recorded', async () => {
  const { host, room, request } = await reported();
  const { reportId } = await host.call('submitReport', request);
  const mod = await moderator();
  const listed = (await mod.call('listReports')).reports.find((r) => r.reportId === reportId);
  assert.equal(listed.evidenceText, 'answer 1');
  assert.ok(!JSON.stringify(listed).includes(host.uid), 'the reporter stays private');
  const decision = { reportId, action: 'removeContent', reasonCode: 'harassment' };
  // Two moderators' clicks at the same moment must not both be recorded.
  const both = await Promise.all([mod.tryCall('moderateReport', decision), mod.tryCall('moderateReport', decision)]);
  assert.equal(both.filter((r) => r.ok).length, 1);
  assert.equal(both.find((r) => !r.ok).reason, 'report_already_decided');
  const view = await host.snapshot(room.roomId);
  assert.ok(view.round.entries.some((e) => e.text === '[removed by moderation]'));
  assert.ok(!view.round.entries.some((e) => e.text === 'answer 1'));
  const actions = await db.collection('moderationActions').where('reportId', '==', reportId).get();
  assert.equal(actions.size, 1);
  assert.equal(actions.docs[0].data().moderatorUid, mod.uid);
});

test('a moderator can replace a reported nickname', async () => {
  const { host, guest, room, request } = await reported();
  const { reportId } = await host.call('submitReport', { ...request, contentId: `member_${guest.uid}` });
  await (await moderator()).call('moderateReport', { reportId, action: 'removeContent', reasonCode: 'hate' });
  const { members } = await host.snapshot(room.roomId);
  assert.equal(members.find((m) => m.uid === guest.uid).alias, 'Player 2', '"Player 1" was the reported name');
});

test('a suspended player cannot play, but can still leave', async () => {
  const { host, guest, voting, request } = await reported();
  const { reportId } = await host.call('submitReport', request);
  const mod = await moderator();
  await mod.refused('moderateReport', { reportId, action: 'suspendPlayer', reasonCode: 'threat', durationHours: 9999 }, 'invalid_duration');
  await mod.call('moderateReport', { reportId, action: 'suspendPlayer', reasonCode: 'threat', durationHours: 24 });
  await guest.refuse(voting, 'castVote', await entryOf(host, request.roomId), 'player_suspended');
  await guest.refused('createRoom', { alias: 'Again', idempotencyKey: randomUUID() }, 'player_suspended');
  assert.equal((await guest.run(voting, 'leave')).left, true);
});

test('after deletion: filed reports lose their author, and old blocks do no harm', async () => {
  const { host, guest, request } = await reported();
  const { reportId } = await host.call('submitReport', request);
  await guest.call('blockPlayer', { targetUid: host.uid });
  await host.call('deleteAccount', {});
  const kept = (await db.doc(`reports/${reportId}`).get()).data();
  assert.equal(kept.reporterUid, null);
  assert.equal(kept.evidenceText, 'answer 1', 'the safety record itself survives');
  await (await moderator()).call('moderateReport', { reportId, action: 'dismiss', reasonCode: 'other' });
  const room = await guest.create();
  await (await Player.guest()).join(room.code, 'Newcomer');
});

// A known limit, kept visible: anonymous identities are free to replace.
test('suspension follows the guest identity, not the person', async () => {
  const { host, guest, request } = await reported();
  const { reportId } = await host.call('submitReport', request);
  await (await moderator()).call('moderateReport', { reportId, action: 'suspendPlayer', reasonCode: 'threat', durationHours: 24 });
  await guest.refused('createRoom', { alias: 'Again', idempotencyKey: randomUUID() }, 'player_suspended');
  assert.ok((await (await Player.guest()).create('Again')).roomId);
});

test('moderators cannot decide reports they are involved in', async () => {
  const { host, request } = await reported();
  const { reportId } = await host.call('submitReport', request);
  const mod = await moderator();
  await db.doc(`reports/${reportId}`).update({ targetUid: mod.uid });
  await mod.refused('moderateReport', { reportId, action: 'dismiss', reasonCode: 'other' }, 'conflict_of_interest');
});

test('in production moderators must also have a second factor', async () => {
  const { service } = await import('./client.mjs');
  const { requireModerator } = service('safety_service');
  const token = { moderator: true, firebase: { sign_in_provider: 'password' } };
  assert.throws(() => requireModerator({ uid: 'm', token }, { requireMfa: true }), /moderator_mfa_required/);
  token.firebase.sign_in_second_factor = 'totp';
  assert.equal(requireModerator({ uid: 'm', token }, { requireMfa: true }), 'm');
});
