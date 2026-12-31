// UNIT: room lifecycle and what the shared view may reveal.
const assert = require('node:assert/strict');
const test = require('node:test');
const rooms = require('../src/room');

let n = 0;
const id = () => `entry${(n += 1)}`;
function playing(game = 'wrongos', guests = ['amy', 'bob']) {
  const room = rooms.newRoom({ roomId: 'r', code: 'ABC234', uid: 'zed', alias: 'Zed' });
  const run = (uid, type, value = null) => rooms.applyCommand(room, uid, type, value, id);
  for (const uid of guests) { rooms.addMember(room, uid, uid); run(uid, 'setReady', 'true'); }
  run('zed', 'selectGame', game); run('zed', 'start');
  const entry = (uid) => room.game.submissions[uid].entryId;
  const submitAll = () => { for (const uid of room.memberUids) run(uid, 'submitAnswer', `by ${uid}`); };
  const vote = (votes) => { let last; for (const [voter, author] of Object.entries(votes)) last = run(voter, 'castVote', entry(author)); return last; };
  return { room, run, entry, submitAll, vote };
}

test('answers stay hidden while writing, then appear without authors', () => {
  const { room, run } = playing();
  run('zed', 'submitAnswer', 'secret one');
  assert.ok(!JSON.stringify(rooms.publicView(room)).includes('secret one'));
  assert.deepEqual(rooms.publicView(room).round.submittedUids, ['zed']);
  run('amy', 'submitAnswer', 'two'); run('bob', 'submitAnswer', 'three');
  const { round } = rooms.publicView(room);
  assert.equal(round.entries.length, 3);
  assert.ok(round.entries.every((entry) => !('authorUid' in entry)));
  assert.ok(rooms.viewFor(room, 'amy').viewerEntryId);
});

test('judge rotation follows join order, not UID order', () => {
  const { room } = playing('judgeALot');
  assert.equal(rooms.publicView(room).round.judgeUid, 'zed');
});

test('leaving while writing: the rest go on, and voting opens if they were last', () => {
  const { room, run } = playing();
  run('zed', 'submitAnswer', 'a'); run('amy', 'submitAnswer', 'b');
  const { round } = run('bob', 'leave');
  assert.equal(round, null, 'nothing was revealed yet, so nothing is recorded');
  assert.equal(room.game.phase, 'vote');
  assert.equal(room.notice, 'player_left');
  assert.deepEqual(Object.keys(rooms.publicView(room).scores), ['zed', 'amy']);
});

test('leaving after submitting takes the unrevealed answer away', () => {
  const { room, run } = playing();
  run('bob', 'submitAnswer', 'never shown'); run('bob', 'leave');
  assert.equal(room.game.phase, 'answer');
  assert.ok(!JSON.stringify(room.game).includes('never shown'));
});

test('leaving during voting drops their answer and votes; their voters choose again', () => {
  const { room, run, entry, submitAll, vote } = playing('wrongos', ['amy', 'bob', 'cat']);
  submitAll();
  vote({ zed: 'bob', bob: 'amy', amy: 'cat' });
  const bobs = entry('bob');
  const { round } = run('bob', 'leave');
  assert.equal(room.notice, 'player_left_vote_again');
  assert.deepEqual(rooms.publicView(room).round.votedUids, ['amy']);
  assert.ok(!JSON.stringify(rooms.publicView(room)).includes('by bob'));
  assert.equal(round.outcome, 'open');
  assert.ok(round.playerUids.includes('bob') && round.submissions.bob.entryId === bobs, 'still reportable');
  assert.throws(() => run('zed', 'castVote', bobs), /unknown_entry/);
  const done = vote({ zed: 'cat', cat: 'zed' });
  assert.deepEqual(room.game.scores, { zed: 0, amy: 0, cat: 1 });
  assert.equal(done.round.outcome, 'scored');
  assert.equal(done.round.submissions.bob.text, 'by bob', 'the final record keeps the evidence');
  run('zed', 'startRound');
  assert.deepEqual(room.game.withdrawn, {});
});

test('leaving as the last voter scores the round for the rest', () => {
  const { room, run, submitAll, vote } = playing();
  submitAll();
  vote({ zed: 'amy', amy: 'zed' });
  assert.equal(run('zed', 'removeMember', 'bob').round.outcome, 'scored');
  assert.equal(room.game.phase, 'roundResult');
  assert.deepEqual(room.game.scores, { zed: 1, amy: 1 });
});

test('fewer than two players left cancels the game and keeps evidence', () => {
  const { room, run, submitAll } = playing('wrongos', ['amy']);
  submitAll();
  const { round } = run('amy', 'leave');
  assert.equal(round.outcome, 'void');
  assert.ok(round.playerUids.includes('amy'));
  assert.equal(room.status, 'lobby');
  assert.equal(room.notice, 'game_cancelled_player_left');
  assert.deepEqual(rooms.publicView(room).scores, {});
});

test('a tie is settled when candidates or the judge leave', () => {
  const tied = () => {
    const game = playing('judgeALot', ['amy', 'bob', 'cat']);
    game.submitAll(); game.vote({ zed: 'amy', amy: 'zed', bob: 'zed', cat: 'amy' });
    game.run('zed', 'judgeDecision', game.entry('amy')); game.run('zed', 'startRound');
    game.submitAll(); game.vote({ zed: 'amy', amy: 'bob', bob: 'amy', cat: 'bob' });
    assert.equal(game.room.game.phase, 'judgeDecision');
    assert.equal(game.room.game.judgeUid, 'amy');
    return game;
  };
  const one = tied(); // One tied answer left: it wins the vote that already closed.
  one.run('bob', 'leave');
  assert.equal(one.room.game.phase, 'roundResult');
  assert.deepEqual(one.room.game.scores, { zed: 0, amy: 2, cat: 0 });
  const judge = tied(); // The judge was also tied, so the other answer wins.
  judge.run('amy', 'leave');
  assert.deepEqual(judge.room.game.scores, { zed: 0, bob: 1, cat: 0 });
  const bystander = tied(); // Votes that closed stand; the tie is still open.
  bystander.run('cat', 'leave');
  assert.equal(bystander.room.game.phase, 'judgeDecision');
});

test('the next player in join order takes over from a judge who leaves', () => {
  const { room, run, submitAll, vote } = playing('judgeALot', ['amy', 'bob', 'cat', 'dan']);
  submitAll(); vote({ zed: 'amy', amy: 'bob', bob: 'amy', cat: 'amy', dan: 'amy' });
  run('zed', 'startRound');
  submitAll(); vote({ zed: 'bob', amy: 'cat', bob: 'cat', cat: 'bob', dan: 'amy' });
  run('amy', 'leave');
  assert.equal(room.game.phase, 'judgeDecision');
  assert.equal(room.game.judgeUid, 'bob');
  run('zed', 'removeMember', 'dan');
  assert.equal(room.game.judgeUid, 'bob', 'someone else leaving does not change the judge');
  run('bob', 'judgeDecision', room.game.submissions.cat.entryId);
  run('zed', 'startRound');
  assert.equal(room.game.judgeUid, 'cat', 'rotation continues without repeating anyone');
});

test('a finished round stands, but someone who left cannot win the game', () => {
  const { room, run, submitAll, vote } = playing();
  submitAll(); vote({ zed: 'bob', amy: 'bob', bob: 'amy' });
  assert.equal(run('bob', 'leave').round, null);
  assert.deepEqual(rooms.publicView(room).round.winnerUids, ['bob']);
  run('zed', 'endGame');
  assert.deepEqual(rooms.publicView(room).scores, { zed: 0, amy: 0 });
  assert.deepEqual(rooms.publicView(room).finalWinnerUids, ['zed', 'amy']);
});

test('host leaving closes the room; a removed member cannot return', () => {
  const { room, run } = playing();
  run('zed', 'removeMember', 'bob');
  assert.throws(() => rooms.addMember(room, 'bob', 'Bob'), /room_unavailable/);
  run('zed', 'leave');
  assert.equal(room.status, 'closed');
});

test('unresolved and server-only operations are refused', () => {
  const { run } = playing();
  assert.throws(() => run('zed', 'skipVote'), /rule_unresolved/);
  assert.throws(() => run('zed', 'finalizeScores'), /server_only_operation/);
  assert.throws(() => run('zed', 'setScore', '99'), /unsupported_command/);
});

test('ending early keeps finished rounds and drops the unfinished one', () => {
  const { room, run } = playing();
  for (const uid of ['zed', 'amy', 'bob']) run(uid, 'submitAnswer', uid);
  const entry = (uid) => room.game.submissions[uid].entryId;
  run('zed', 'castVote', entry('amy')); run('bob', 'castVote', entry('amy')); run('amy', 'castVote', entry('bob'));
  run('zed', 'startRound'); run('zed', 'submitAnswer', 'later'); run('zed', 'endGame');
  const view = rooms.publicView(room);
  assert.equal(view.phase, 'complete');
  assert.deepEqual(view.scores, { zed: 0, amy: 1, bob: 0 });
  assert.deepEqual(view.finalWinnerUids, ['amy']);
});

const absent = { absent: true };
function skippable(game, guests) {
  const table = playing(game, guests);
  const refuses = (fn, reason) => assert.throws(fn, (error) => error.details?.reason === reason, reason);
  return { ...table, refuses, skip: (uid, facts = absent, by = 'zed') => rooms.applyCommand(table.room, by, 'skipPlayer', uid, id, facts) };
}

test('skipping an absent player opens voting, and they are back next round', () => {
  const { room, run, vote, skip, refuses } = skippable();
  run('zed', 'submitAnswer', 'a'); run('amy', 'submitAnswer', 'b');
  skip('bob');
  assert.equal(room.game.phase, 'vote');
  assert.equal(room.notice, 'player_skipped');
  assert.deepEqual(rooms.publicView(room).round.skippedUids, ['bob']);
  refuses(() => run('bob', 'castVote', room.game.submissions.amy.entryId), 'skipped_this_round');
  const { round } = vote({ zed: 'amy', amy: 'zed' });
  assert.equal(round.outcome, 'scored');
  assert.deepEqual(room.game.scores, { zed: 1, amy: 1, bob: 0 });
  run('zed', 'startRound');
  assert.deepEqual(rooms.publicView(room).round.skippedUids, []);
  run('bob', 'submitAnswer', 'back again');
  assert.equal(room.game.phase, 'answer', 'the new round waits for everyone');
});

test('someone skipped while writing cannot answer late', () => {
  const { room, run, skip, refuses } = skippable();
  skip('bob');
  assert.equal(room.game.phase, 'answer');
  refuses(() => run('bob', 'submitAnswer', 'late'), 'skipped_this_round');
});

test('skipping a missing voter scores the round; their answer can still win', () => {
  const { room, submitAll, vote, skip } = skippable();
  submitAll();
  vote({ zed: 'bob', amy: 'bob' });
  const { round } = skip('bob');
  assert.equal(room.game.phase, 'roundResult');
  assert.equal(round.outcome, 'scored');
  assert.deepEqual(room.game.scores, { zed: 0, amy: 0, bob: 1 });
});

test('only the host may skip, and only an absent player the round is waiting for', () => {
  const { room, run, submitAll, vote, skip, refuses } = skippable();
  refuses(() => skip('bob', absent, 'amy'), 'host_required');
  refuses(() => skip('bob', { absent: false }), 'player_connected');
  refuses(() => run('zed', 'skipPlayer', 'bob'), 'player_connected');
  refuses(() => skip('zed'), 'cannot_skip_self');
  refuses(() => skip('stranger'), 'member_not_found');
  run('bob', 'submitAnswer', 'done');
  refuses(() => skip('bob'), 'not_waiting_for_player');
  run('zed', 'submitAnswer', 'a'); run('amy', 'submitAnswer', 'b');
  vote({ zed: 'amy', amy: 'zed', bob: 'amy' });
  refuses(() => skip('bob'), 'not_waiting_for_player');
});

test('two players must be left in the round', () => {
  const pair = skippable('wrongos', ['amy']);
  pair.refuses(() => pair.skip('amy'), 'too_few_to_skip');
  const three = skippable();
  three.skip('bob');
  three.refuses(() => three.skip('amy'), 'too_few_to_skip');
});

test('the next player judges for a skipped judge, and rotation goes on from there', () => {
  const { room, run, entry, submitAll, vote, skip } = skippable('judgeALot', ['amy', 'bob', 'cat']);
  submitAll();
  vote({ zed: 'amy', amy: 'zed', bob: 'amy', cat: 'zed' });
  run('zed', 'judgeDecision', entry('amy')); run('zed', 'startRound');
  assert.equal(room.game.judgeUid, 'amy');
  submitAll();
  vote({ zed: 'amy', amy: 'zed', bob: 'amy', cat: 'zed' });
  assert.equal(room.game.phase, 'judgeDecision');
  skip('amy');
  assert.equal(room.game.judgeUid, 'bob');
  run('bob', 'judgeDecision', entry('zed')); run('zed', 'startRound');
  assert.equal(room.game.judgeUid, 'cat');
});

test('judging passes over players who are skipped too', () => {
  const { room, run, entry, submitAll, vote, skip } = skippable('judgeALot', ['amy', 'bob', 'cat']);
  submitAll();
  vote({ zed: 'amy', amy: 'zed', bob: 'amy', cat: 'zed' });
  run('zed', 'judgeDecision', entry('amy')); run('zed', 'startRound');
  skip('bob'); skip('amy');
  assert.equal(room.game.judgeUid, 'cat');
});

test('leaving after a skip never leaves someone with nothing to vote for', () => {
  const { room, run, skip } = skippable('wrongos', ['amy', 'bob']);
  run('zed', 'submitAnswer', 'a'); skip('bob');
  run('amy', 'leave');
  assert.equal(room.status, 'lobby');
  assert.equal(room.notice, 'game_cancelled_player_left');
});

test('a skipped player without an answer can leave during voting', () => {
  const { room, run, vote, skip } = skippable('wrongos', ['amy', 'bob']);
  run('zed', 'submitAnswer', 'a'); run('amy', 'submitAnswer', 'b'); skip('bob');
  run('bob', 'leave');
  assert.equal(room.game.phase, 'vote');
  assert.deepEqual(room.game.withdrawn, {}, 'nothing undefined may reach the database');
  assert.equal(vote({ zed: 'amy', amy: 'zed' }).round.outcome, 'scored');
});
