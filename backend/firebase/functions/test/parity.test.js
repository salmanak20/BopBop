// UNIT: replays games recorded from the Dart engine against the server rules.
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const test = require('node:test');
const rules = require('../src/game_rules');
const { blockedTerms, rejectionReason } = require('../src/content_safety');
const { DISCONNECTED_AFTER_MS } = require('../src/room');
const prompts = require('../src/prompts.json');
const fixture = require('./fixtures/engine_parity.json');

test('prompts match the Dart catalog', () => assert.deepEqual(prompts, fixture.prompts));

test('blocked terms match the Dart source', () => {
  const dart = readFileSync(join(__dirname, '../../../../lib/features/games/content_safety.dart'), 'utf8');
  const block = dart.slice(dart.indexOf('_blockedTerms'), dart.indexOf('};'));
  assert.deepEqual(blockedTerms, [...block.matchAll(/'([^']+)'/g)].map((m) => m[1]));
});

test('the app and the server agree on when someone is disconnected', () => {
  const dart = readFileSync(join(__dirname, '../../../../online/lib/firebase/firebase_room_codec.dart'), 'utf8');
  const [, seconds] = dart.match(/timeout = const Duration\(seconds: (\d+)\)/);
  assert.equal(DISCONNECTED_AFTER_MS, Number(seconds) * 1000);
});

test('safety verdicts match the Dart service', () => {
  for (const { text, accepted } of fixture.safety) assert.equal(rejectionReason(text) === null, accepted, JSON.stringify(text));
});

test(`${fixture.games.length} recorded games replay identically`, () => {
  let accepted = 0; let rejected = 0; const phases = new Set();
  for (const [index, recorded] of fixture.games.entries()) {
    const uids = Array.from({ length: recorded.players }, (_, i) => `p${i}`);
    const game = rules.createGame(recorded.game, uids, 1);
    for (const [n, step] of recorded.steps.entries()) {
      const where = `game ${index} (${recorded.game}) step ${n} ${step.type}`;
      const uid = `p${step.actor}`;
      const entry = () => game.submissions[`p${step.value}`]?.entryId ?? 'missing';
      const run = {
        submitAnswer: () => rules.submitAnswer(game, uid, step.value, `entry-${uid}`),
        castVote: () => rules.castVote(game, uid, entry()),
        judgeDecision: () => rules.decideTie(game, uid, entry()),
        startRound: () => rules.advanceRound(game),
      }[step.type];
      let ok = true;
      try { run(); } catch { ok = false; }
      assert.equal(ok, step.ok, where);
      assert.equal(game.phase, step.phase, where);
      assert.deepEqual(uids.map((id) => game.scores[id]), step.scores, where);
      if (ok) accepted += 1; else rejected += 1;
      phases.add(game.phase);
    }
  }
  assert.ok(accepted > 500 && rejected > 100, 'the vectors must exercise both outcomes');
  assert.ok(phases.has('judgeDecision'), 'the vectors must include Judge-a-Lot ties');
});

test('Slang Clash cannot be started online', () => {
  assert.throws(() => rules.createGame('slangClash', ['a', 'b'], 1), /game_not_available_online/);
});
