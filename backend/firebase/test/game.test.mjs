// EMULATOR: trusted game commands, concurrency and idempotency.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';
import { db, entryOf, started, submitAll, voteAll } from './client.mjs';

test('Wrongos: three rounds, shared top-vote ties, final results', async () => {
  const { players, room: first } = await started(3, 'wrongos');
  let room = first;
  for (let round = 1; round <= 3; round += 1) {
    assert.equal(room.round.roundNumber, round);
    room = await submitAll(players, room);
    ({ room } = await voteAll(players, room, [1, 0, 0])); // Player 0 wins 2:1.
    assert.equal(room.phase, 'roundResult');
    assert.deepEqual(room.round.winnerUids, [players[0].uid]);
    room = await players[0].run(room, 'startRound');
  }
  assert.equal(room.phase, 'complete');
  assert.equal(room.scores[players[0].uid], 3);
  assert.deepEqual(room.finalWinnerUids, [players[0].uid]);
  const stored = await db.doc(`rounds/${room.roomId}_g1-r3`).get();
  assert.equal(Object.keys(stored.data().votes).length, 3);
  // The same room can play again, with fresh scores.
  room = await players[0].run(room, 'selectGame', 'roastAThing');
  assert.equal(room.phase, 'lobby');
  assert.deepEqual(room.scores, {});
});

test('Roast-a-Thing: every tied author gets a point', async () => {
  const { players, room } = await started(2, 'roastAThing');
  const { room: result } = await voteAll(players, await submitAll(players, room), [1, 0]);
  assert.deepEqual(Object.values(result.scores), [1, 1]);
});

test('Judge-a-Lot: only the rotating judge breaks a tie, for one point', async () => {
  const { players, room } = await started(4, 'judgeALot');
  const { room: tied, entries } = await voteAll(players, await submitAll(players, room), [1, 0, 0, 1]);
  assert.equal(tied.phase, 'judgeDecision');
  assert.equal(tied.round.judgeUid, players[0].uid);
  await players[1].refuse(tied, 'judgeDecision', entries[1], 'rotating_judge_required');
  await players[0].refuse(tied, 'judgeDecision', entries[3], 'not_a_tied_entry');
  const result = await players[0].run(tied, 'judgeDecision', entries[1]);
  assert.equal(result.scores[players[1].uid], 1);
  assert.equal(Object.values(result.scores).reduce((a, b) => a + b), 1);
  const next = await players[0].run(result, 'startRound');
  assert.equal(next.round.judgeUid, players[1].uid);
});

test('invalid, duplicate and out-of-phase actions are refused', async () => {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  await host.refuse(room, 'castVote', 'whatever', 'wrong_phase');
  await host.refuse(room, 'submitAnswer', '   ', 'empty_text');
  await host.refuse(room, 'submitAnswer', 'x'.repeat(141), 'text_too_long');
  await host.refuse(room, 'submitAnswer', 'mail me@example.com', 'personal_info');
  await host.refuse(room, 'submitAnswer', null, 'invalid_text');
  let now = await host.run(room, 'submitAnswer', 'one');
  assert.deepEqual(now.round.entries, [], 'answers are hidden until all are in');
  await host.refuse(now, 'submitAnswer', 'two', 'duplicate_submission');
  now = await guest.run(now, 'submitAnswer', 'three');
  await host.refuse(now, 'castVote', await entryOf(host, room.roomId), 'self_vote');
  await host.refuse(now, 'castVote', 'missing', 'unknown_entry');
  now = await host.run(now, 'castVote', await entryOf(guest, room.roomId));
  await host.refuse(now, 'castVote', await entryOf(guest, room.roomId), 'duplicate_vote');
  await host.refuse(now, 'skipVote', null, 'rule_unresolved');
  await guest.refuse(now, 'startRound', null, 'host_required');
  await guest.refuse(now, 'endGame', null, 'host_required');
});

test('same-version commands race: one commits, the rest conflict', async () => {
  const { players, room } = await started(5, 'wrongos');
  const results = await Promise.all(players.map((p, i) => p.tryCall('applyRoomCommand', p.command(room, 'submitAnswer', `answer ${i}`))));
  assert.equal(results.filter((r) => r.ok).length, 1);
  assert.ok(results.filter((r) => !r.ok).every((r) => r.reason === 'version_conflict' && r.details.currentVersion === room.version + 1));
  assert.equal((await players[0].snapshot(room.roomId)).version, room.version + 1);
});

test('five players voting at once: retries settle and every vote counts once', async () => {
  const { players, room } = await started(5, 'wrongos');
  await submitAll(players, room);
  const target = await entryOf(players[0], room.roomId);
  const second = await entryOf(players[1], room.roomId);
  await Promise.all(players.map(async (player, i) => {
    for (let attempt = 0; attempt < 12; attempt += 1) {
      const current = await player.snapshot(room.roomId);
      const result = await player.tryCall('applyRoomCommand', player.command(current, 'castVote', i === 0 ? second : target));
      if (result.ok) return;
      assert.equal(result.reason, 'version_conflict');
    }
    assert.fail('vote never settled');
  }));
  const done = await players[0].snapshot(room.roomId);
  assert.equal(done.phase, 'roundResult');
  assert.equal(done.scores[players[0].uid], 1, 'the round is scored exactly once');
});

test('a retried command runs once; its key cannot carry another payload', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  const command = host.command(room, 'submitAnswer', 'only once');
  // Same key in flight twice at the same moment, as after a client timeout.
  const [a, b] = await Promise.all([host.call('applyRoomCommand', command), host.call('applyRoomCommand', command)]);
  assert.equal(a.version, room.version + 1);
  assert.equal(b.version, room.version + 1);
  await host.refused('applyRoomCommand', { ...command, value: 'changed' }, 'idempotency_key_reused');
  assert.equal((await host.call('getCommandStatus', { idempotencyKey: command.idempotencyKey })).committed, true);
  assert.equal((await host.call('getCommandStatus', { idempotencyKey: randomUUID() })).committed, false);
});

test('a stale version changes nothing', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  const stale = { ...host.command(room, 'submitAnswer', 'late'), expectedVersion: 0 };
  await host.refused('applyRoomCommand', stale, 'version_conflict');
  assert.equal((await host.snapshot(room.roomId)).version, room.version);
  assert.equal((await host.call('getCommandStatus', { idempotencyKey: stale.idempotencyKey })).committed, false);
});

test('the game goes on without a player who leaves mid-vote', async () => {
  const { players: [host, amy, bob], room } = await started(3, 'wrongos');
  let now = await submitAll([host, amy, bob], room);
  const [hosts, amys, bobs] = await Promise.all([host, amy, bob].map((p) => entryOf(p, room.roomId)));
  now = await host.run(now, 'castVote', bobs);
  await bob.run(now, 'leave');
  now = await host.snapshot(room.roomId);
  assert.equal(now.phase, 'vote');
  assert.equal(now.notice, 'player_left_vote_again');
  assert.deepEqual(now.round.votedUids, []);
  await bob.refuse(now, 'castVote', amys, 'not_a_member');
  await host.refuse(now, 'castVote', bobs, 'unknown_entry');
  now = await amy.run(await host.run(now, 'castVote', amys), 'castVote', hosts);
  assert.equal(now.phase, 'roundResult');
  assert.deepEqual(now.scores, { [host.uid]: 1, [amy.uid]: 1 });
  // What was shown stays reportable, by and about the player who left.
  const report = { roomId: room.roomId, roundId: now.round.roundId, reason: 'other' };
  await host.call('submitReport', { ...report, contentId: bobs });
  await bob.call('submitReport', { ...report, contentId: hosts });
});

test('the host can skip a player only once the server stops hearing from them', async () => {
  const { players: [host, amy, bob], room } = await started(3, 'wrongos');
  let now = await host.run(room, 'submitAnswer', 'a');
  now = await amy.run(now, 'submitAnswer', 'b');
  await host.refuse(now, 'skipPlayer', bob.uid, 'player_connected');
  await db.doc(`roomViews/${room.roomId}/presence/${bob.uid}`).set({ lastSeen: new Date(Date.now() - 80_000) });
  await amy.refuse(now, 'skipPlayer', bob.uid, 'host_required');
  await bob.refuse(now, 'skipPlayer', amy.uid, 'host_required');
  await host.refuse(now, 'skipPlayer', { uid: bob.uid }, 'invalid_value');

  const key = randomUUID();
  const command = host.command(now, 'skipPlayer', bob.uid, key);
  now = await host.call('applyRoomCommand', command);
  assert.equal(now.phase, 'vote');
  assert.equal(now.notice, 'player_skipped');
  assert.deepEqual(now.round.skippedUids, [bob.uid]);
  assert.equal((await host.call('applyRoomCommand', command)).version, now.version, 'a repeat changes nothing');

  // Back online: they see the round, wait it out, and play the next one.
  assert.equal(await bob.beat(room.roomId), 200);
  now = await bob.snapshot(room.roomId);
  const [hosts, amys] = await Promise.all([host, amy].map((p) => entryOf(p, room.roomId)));
  await bob.refuse(now, 'castVote', hosts, 'skipped_this_round');
  now = await amy.run(await host.run(now, 'castVote', amys), 'castVote', hosts);
  assert.equal(now.phase, 'roundResult');
  assert.deepEqual(now.scores, { [host.uid]: 1, [amy.uid]: 1, [bob.uid]: 0 });
  now = await host.run(now, 'startRound');
  now = await bob.run(now, 'submitAnswer', 'here again');
  assert.deepEqual(now.round.submittedUids, [bob.uid]);

  const audits = await db.collection('auditEvents').where('roomId', '==', room.roomId).where('type', '==', 'player_skipped').get();
  assert.deepEqual(audits.docs.map((doc) => [doc.data().actorUid, doc.data().targetUid]), [[host.uid, bob.uid]]);
});

test('a reconnecting player and a skip at the same moment cannot both win', async () => {
  const { players: [host, amy, bob], room } = await started(3, 'wrongos');
  let now = await host.run(room, 'submitAnswer', 'a');
  now = await amy.run(now, 'submitAnswer', 'b');
  await db.doc(`roomViews/${room.roomId}/presence/${bob.uid}`).set({ lastSeen: new Date(Date.now() - 80_000) });
  const [skip, answer] = await Promise.all([
    host.tryCall('applyRoomCommand', host.command(now, 'skipPlayer', bob.uid)),
    bob.tryCall('applyRoomCommand', bob.command(now, 'submitAnswer', 'just in time')),
  ]);
  assert.equal([skip, answer].filter((r) => r.ok).length, 1, JSON.stringify([skip, answer]));
  assert.equal([skip, answer].find((r) => !r.ok).reason, 'version_conflict');
  now = await host.snapshot(room.roomId);
  assert.equal(now.phase, 'vote');
  assert.equal(now.round.entries.length, answer.ok ? 3 : 2);
});

test('a game with one player left is cancelled', async () => {
  const { players: [host, guest], room } = await started(2, 'wrongos');
  await guest.run(await submitAll([host, guest], room), 'leave');
  const after = await host.snapshot(room.roomId);
  assert.equal(after.status, 'lobby');
  assert.equal(after.notice, 'game_cancelled_player_left');
});

test('the host can end early; the unfinished round scores nothing', async () => {
  const { players, room } = await started(2, 'wrongos');
  const ended = await players[0].run(await submitAll(players, room), 'endGame');
  assert.equal(ended.phase, 'complete');
  assert.deepEqual(Object.values(ended.scores), [0, 0]);
});
