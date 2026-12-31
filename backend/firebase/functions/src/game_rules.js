/**
 * Pure multiplayer rules: the server-side equivalent of the Phase 3F
 * AuthoritativeGameEngine (Dart). test/parity.test.js replays games recorded
 * from the Dart engine, so a rule change on either side fails until both agree.
 * Functions mutate the `game` they receive; callers own persistence.
 */
const prompts = require('./prompts.json');
const { fail } = require('./errors');
const { cleanText, onlineRejectionReason } = require('./content_safety');

const ROUND_COUNT = 3;
const MIN_PLAYERS = 2;
const MAX_PLAYERS = 8;
/** Slang Clash is absent on purpose: it has no approved shared rules. */
const ONLINE_GAMES = Object.keys(prompts);

/** @param {string[]} playerUids active players in join order; drives judge rotation. */
function createGame(gameId, playerUids, gameNumber) {
  if (!ONLINE_GAMES.includes(gameId)) fail('failed-precondition', 'game_not_available_online');
  if (playerUids.length < MIN_PLAYERS || playerUids.length > MAX_PLAYERS) fail('failed-precondition', 'not_enough_players');
  return {
    gameId, gameNumber, playerUids: [...playerUids], roundIndex: 0, roundCount: ROUND_COUNT,
    judgeUid: playerUids[0], phase: 'answer', ...emptyRound(),
    scores: Object.fromEntries(playerUids.map((uid) => [uid, 0])),
  };
}

/**
 * withdrawn: revealed answers of players who left this round, kept only as evidence.
 * skippedUids: absent players the host skipped; they are back in the next round.
 */
const emptyRound = () => ({ submissions: {}, votes: {}, candidateUids: [], winnerUids: [], withdrawn: {}, skippedUids: [] });

/** Players this round still waits for, or has already heard from. */
const activeUids = (game) => game.playerUids.filter((uid) => !game.skippedUids.includes(uid));

const roundId = (game) => `g${game.gameNumber}-r${game.roundIndex + 1}`;
const promptIndex = (game) => game.roundIndex % prompts[game.gameId].length;
const promptText = (game) => prompts[game.gameId][promptIndex(game)];

function requirePhase(game, phase) {
  if (!game || game.phase !== phase) fail('failed-precondition', 'wrong_phase');
}
function requirePlayer(game, uid) {
  if (!game.playerUids.includes(uid)) fail('permission-denied', 'not_a_player');
}
function requireNotSkipped(game, uid) {
  if (game.skippedUids.includes(uid)) fail('failed-precondition', 'skipped_this_round');
}
function authorOf(game, entryId) {
  const found = Object.entries(game.submissions).find(([, entry]) => entry.entryId === entryId);
  if (!found) fail('invalid-argument', 'unknown_entry');
  return found[0];
}

function submitAnswer(game, uid, input, entryId) {
  requirePhase(game, 'answer');
  requirePlayer(game, uid);
  requireNotSkipped(game, uid);
  if (typeof input !== 'string') fail('invalid-argument', 'invalid_text');
  const text = cleanText(input);
  const reason = onlineRejectionReason(text);
  if (reason) fail('invalid-argument', reason);
  if (game.submissions[uid]) fail('already-exists', 'duplicate_submission');
  game.submissions[uid] = { entryId, text };
  openVotingIfReady(game);
}

function openVotingIfReady(game) {
  if (activeUids(game).every((uid) => game.submissions[uid])) game.phase = 'vote';
}

function castVote(game, uid, entryId) {
  requirePhase(game, 'vote');
  requirePlayer(game, uid);
  requireNotSkipped(game, uid);
  const author = authorOf(game, entryId);
  if (author === uid) fail('failed-precondition', 'self_vote');
  if (game.votes[uid]) fail('already-exists', 'duplicate_vote');
  game.votes[uid] = author;
  finalizeVotesIfReady(game);
}

function finalizeVotesIfReady(game) {
  if (!activeUids(game).every((uid) => game.votes[uid])) return;
  const tally = {};
  for (const author of Object.values(game.votes)) tally[author] = (tally[author] || 0) + 1;
  const best = Math.max(...Object.values(tally));
  const top = game.playerUids.filter((uid) => tally[uid] === best);
  if (game.gameId === 'judgeALot' && top.length > 1) {
    game.candidateUids = top;
    game.phase = 'judgeDecision';
    return;
  }
  award(game, top);
}

function decideTie(game, uid, entryId) {
  requirePhase(game, 'judgeDecision');
  if (uid !== game.judgeUid) fail('permission-denied', 'rotating_judge_required');
  const author = authorOf(game, entryId);
  if (!game.candidateUids.includes(author)) fail('invalid-argument', 'not_a_tied_entry');
  game.candidateUids = [];
  award(game, [author]);
}

function award(game, winners) {
  for (const uid of winners) game.scores[uid] += 1;
  game.winnerUids = winners;
  game.phase = 'roundResult';
}

/** Moves past a finished round: into the next one, or to the final results. */
function advanceRound(game) {
  requirePhase(game, 'roundResult');
  if (game.roundIndex + 1 === game.roundCount) { game.phase = 'complete'; return; }
  const judge = game.playerUids.indexOf(game.judgeUid);
  Object.assign(game, { roundIndex: game.roundIndex + 1, judgeUid: game.playerUids[(judge + 1) % game.playerUids.length], phase: 'answer', ...emptyRound() });
}

/** Whether the round cannot move on until this player acts. */
function isWaitingFor(game, uid) {
  if (!activeUids(game).includes(uid)) return false;
  if (game.phase === 'answer') return !game.submissions[uid];
  if (game.phase === 'vote') return !game.votes[uid];
  return game.phase === 'judgeDecision' && game.judgeUid === uid;
}

/** The next player in join order after a judge who left or was skipped, so rotation goes on from there. */
function passJudging(game, order) {
  const seat = order.indexOf(game.judgeUid);
  const next = [...order.slice(seat + 1), ...order.slice(0, seat)];
  const active = activeUids(game);
  game.judgeUid = next.find((uid) => active.includes(uid)) ?? next[0];
}

/**
 * The round goes on without waiting for an absent player (owner decision,
 * 2026-12-31). They cannot answer, vote or judge until the next round. An answer
 * they already sent stays and can still win. Callers check that they are absent.
 */
function skipPlayer(game, uid) {
  if (!game.playerUids.includes(uid)) fail('not-found', 'member_not_found');
  if (!isWaitingFor(game, uid)) fail('failed-precondition', 'not_waiting_for_player');
  if (activeUids(game).length <= MIN_PLAYERS) fail('failed-precondition', 'too_few_to_skip');
  game.skippedUids.push(uid);
  if (game.judgeUid === uid) passJudging(game, game.playerUids);
  if (game.phase === 'answer') openVotingIfReady(game);
  else if (game.phase === 'vote') finalizeVotesIfReady(game);
}

/** Voting needs two players taking part. Skipped players do not count until the next round. */
function canGoOnWithout(game, uid) {
  if (game.playerUids.length - 1 < MIN_PLAYERS) return false;
  if (!['answer', 'vote'].includes(game.phase)) return true;
  return activeUids(game).filter((id) => id !== uid).length >= MIN_PLAYERS;
}

/**
 * The others play on without someone who left or was removed. During voting this
 * follows GameSession.reviewReport: their answer goes, with every vote by or for
 * them, so those voters choose again. Once voting has closed, votes stand.
 * Callers cancel instead unless canGoOnWithout.
 */
function removePlayer(game, uid) {
  requirePlayer(game, uid);
  const order = game.playerUids;
  game.playerUids = order.filter((id) => id !== uid);
  game.skippedUids = game.skippedUids.filter((id) => id !== uid);
  delete game.scores[uid];
  if (game.judgeUid === uid) passJudging(game, order);
  if (game.phase === 'roundResult') return; // Already scored: the result stands.
  if (game.phase !== 'answer' && game.submissions[uid]) game.withdrawn[uid] = game.submissions[uid];
  delete game.submissions[uid];
  if (game.phase === 'answer') openVotingIfReady(game);
  else if (game.phase === 'vote') {
    for (const [voter, author] of Object.entries(game.votes)) if (voter === uid || author === uid) delete game.votes[voter];
    finalizeVotesIfReady(game);
  } else if (game.phase === 'judgeDecision') {
    game.candidateUids = game.candidateUids.filter((id) => id !== uid);
    if (game.candidateUids.length > 1) return;
    const winners = game.candidateUids;
    game.candidateUids = [];
    award(game, winners);
  }
}

/** Ends early. An unfinished round scores nothing; finished rounds keep their points. */
function endGame(game) {
  if (!game || game.phase === 'complete') fail('failed-precondition', 'wrong_phase');
  if (game.phase !== 'roundResult') Object.assign(game, emptyRound());
  game.phase = 'complete';
}

function overallWinners(game) {
  const best = Math.max(...Object.values(game.scores));
  return game.playerUids.filter((uid) => game.scores[uid] === best);
}

module.exports = {
  MAX_PLAYERS, MIN_PLAYERS, ONLINE_GAMES, advanceRound, canGoOnWithout, castVote, createGame, decideTie, endGame,
  overallWinners, promptIndex, promptText, removePlayer, roundId, skipPlayer, submitAnswer,
};
