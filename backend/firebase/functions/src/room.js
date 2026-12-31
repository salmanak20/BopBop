/** Pure room-lifecycle transitions and the sanitized projection sent to clients. */
const rules = require('./game_rules');
const { fail } = require('./errors');
const { aliasKey } = require('./store');

const ROOM_TTL_MS = 2 * 60 * 60 * 1000;
/** The app shows Disconnected after the same silence: connectedPlayers in firebase_room_codec.dart. */
const DISCONNECTED_AFTER_MS = 75 * 1000;

function newRoom({ roomId, code, uid, alias }) {
  return {
    roomId, code, hostUid: uid, status: 'lobby', version: 0, memberUids: [uid], removedUids: [],
    members: { [uid]: { alias, role: 'host', ready: true } },
    gameId: null, gameNumber: 0, game: null, notice: null,
  };
}

const requireMember = (room, uid) => {
  // Same answer for "no such room" and "not yours", so IDs cannot be probed.
  if (!room || !room.memberUids.includes(uid)) fail('permission-denied', 'not_a_member');
};
const requireHost = (room, uid) => { if (room.hostUid !== uid) fail('permission-denied', 'host_required'); };
const inLiveRound = (room) => Boolean(room.game) && room.game.phase !== 'complete';

function addMember(room, uid, alias) {
  if (room.status !== 'lobby') fail('not-found', 'room_unavailable');
  if (room.removedUids.includes(uid)) fail('not-found', 'room_unavailable');
  if (room.memberUids.length >= rules.MAX_PLAYERS) fail('resource-exhausted', 'room_full');
  if (Object.values(room.members).some((member) => aliasKey(member.alias) === aliasKey(alias))) fail('already-exists', 'alias_taken');
  room.members[uid] = { alias, role: 'player', ready: false };
  room.memberUids.push(uid);
  room.notice = null;
}

/**
 * A live game carries on without someone who leaves (owner decision, 2026-12-31;
 * docs/games/MULTIPLAYER_RULES.md). Voting needs two players taking part, so
 * with fewer the game is cancelled and the unfinished round is not scored.
 */
function dropMember(room, uid) {
  if (uid === room.hostUid) { closeRoom(room, 'host_left'); return; }
  room.memberUids = room.memberUids.filter((id) => id !== uid);
  delete room.members[uid];
  room.notice = null;
  if (!inLiveRound(room)) return;
  if (!rules.canGoOnWithout(room.game, uid)) {
    returnToLobby(room);
    room.notice = 'game_cancelled_player_left';
    return;
  }
  const votesFor = Object.entries(room.game.votes).some(([voter, author]) => author === uid && voter !== uid);
  const revote = room.game.phase === 'vote' && votesFor;
  rules.removePlayer(room.game, uid);
  room.notice = revote ? 'player_left_vote_again' : 'player_left';
}

function closeRoom(room, notice) {
  room.status = 'closed';
  room.game = null;
  room.notice = notice;
}

function returnToLobby(room) {
  room.status = 'lobby';
  room.game = null;
  for (const [uid, member] of Object.entries(room.members)) member.ready = uid === room.hostUid;
}

/**
 * Applies one validated command. Returns facts the caller must persist.
 * `absent`: for skipPlayer, whether the server has stopped hearing from that player.
 */
function applyCommand(room, uid, type, value, newId, { absent = false } = {}) {
  const before = room.game && structuredClone(room.game);
  let audit = null;
  if (type !== 'leave') room.notice = null;
  switch (type) {
    case 'setReady':
      if (room.status !== 'lobby') fail('failed-precondition', 'wrong_phase');
      if (value !== 'true' && value !== 'false') fail('invalid-argument', 'invalid_ready');
      room.members[uid].ready = value === 'true';
      break;
    case 'selectGame':
      requireHost(room, uid);
      if (inLiveRound(room)) fail('failed-precondition', 'wrong_phase');
      if (!rules.ONLINE_GAMES.includes(value)) fail('failed-precondition', 'game_not_available_online');
      if (room.game) returnToLobby(room);
      room.gameId = value;
      break;
    case 'start':
      requireHost(room, uid);
      if (room.status !== 'lobby') fail('failed-precondition', 'wrong_phase');
      if (!room.gameId) fail('failed-precondition', 'game_not_selected');
      if (room.memberUids.length < rules.MIN_PLAYERS) fail('failed-precondition', 'not_enough_players');
      if (room.memberUids.some((id) => !room.members[id].ready)) fail('failed-precondition', 'players_not_ready');
      room.gameNumber += 1;
      room.game = rules.createGame(room.gameId, room.memberUids, room.gameNumber);
      room.status = 'playing';
      audit = 'game_started';
      break;
    case 'submitAnswer': rules.submitAnswer(requireGame(room), uid, value, newId()); break;
    case 'castVote': rules.castVote(requireGame(room), uid, value); break;
    case 'judgeDecision': rules.decideTie(requireGame(room), uid, value); break;
    case 'startRound': requireHost(room, uid); rules.advanceRound(requireGame(room)); break;
    case 'skipPlayer':
      requireHost(room, uid);
      if (value === uid) fail('invalid-argument', 'cannot_skip_self');
      if (!room.memberUids.includes(value)) fail('not-found', 'member_not_found');
      if (!absent) fail('failed-precondition', 'player_connected');
      rules.skipPlayer(requireGame(room), value);
      room.notice = 'player_skipped';
      audit = 'player_skipped';
      break;
    case 'endGame': requireHost(room, uid); rules.endGame(requireGame(room)); audit = 'game_ended'; break;
    case 'removeMember':
      requireHost(room, uid);
      if (value === uid) fail('invalid-argument', 'cannot_remove_self');
      if (!room.memberUids.includes(value)) fail('not-found', 'member_not_found');
      dropMember(room, value);
      room.removedUids.push(value);
      audit = 'member_removed';
      break;
    case 'leave': dropMember(room, uid); audit = 'member_left'; break;
    case 'closeRoom': requireHost(room, uid); closeRoom(room, 'closed_by_host'); audit = 'room_closed'; break;
    case 'skipVote': fail('failed-precondition', 'rule_unresolved'); break;
    case 'finalizeScores': fail('permission-denied', 'server_only_operation'); break;
    default: fail('invalid-argument', 'unsupported_command');
  }
  const finalized = room.game?.phase === 'roundResult' && before.phase !== 'roundResult';
  // Answers were already revealed, so keep them reportable even though nobody
  // scored: leaving mid-round must not destroy evidence of abuse.
  // A leaver's answer is recorded at once, then again with the final result.
  const revealed = ['vote', 'judgeDecision'].includes(before?.phase);
  const voided = revealed && (!room.game || room.game.phase === 'complete');
  const departed = revealed && ['leave', 'removeMember'].includes(type);
  const round = finalized ? roundRecord(room, room.game, 'scored')
    : voided ? roundRecord(room, before, 'void')
      : departed ? roundRecord(room, room.game, 'open') : null;
  return { audit, round };
}

/** Erases one player's answers and votes from a game or round record. True if an answer was there. */
function eraseAnswers(target, uid) {
  if (!target) return false;
  const found = uid in target.submissions || uid in (target.withdrawn ?? {});
  delete target.submissions[uid];
  if (target.withdrawn) delete target.withdrawn[uid];
  for (const [voter, author] of Object.entries(target.votes)) if (voter === uid || author === uid) delete target.votes[voter];
  return found;
}

/** A round record with one player taken out, so the others' answers stay reportable. */
function withoutPlayer(round, uid) {
  eraseAnswers(round, uid);
  const { [uid]: _, ...scores } = round.scores;
  const others = (uids) => uids.filter((id) => id !== uid);
  return { ...round, scores, playerUids: others(round.playerUids), winnerUids: others(round.winnerUids) };
}

function requireGame(room) {
  if (!room.game) fail('failed-precondition', 'wrong_phase');
  return room.game;
}

function roundRecord(room, game, outcome) {
  return {
    outcome,
    roomId: room.roomId, roundId: rules.roundId(game), gameId: game.gameId, roundNumber: game.roundIndex + 1,
    promptIndex: rules.promptIndex(game), playerUids: [...game.playerUids, ...Object.keys(game.withdrawn)],
    submissions: { ...game.submissions, ...game.withdrawn },
    votes: game.votes, winnerUids: game.winnerUids, scores: { ...game.scores },
  };
}

/**
 * What every member may see. Answers appear only after submissions close, and
 * without authors while voting is open, matching pass-and-play.
 */
function publicView(room) {
  const { game } = room;
  const named = Boolean(game) && ['judgeDecision', 'roundResult'].includes(game.phase);
  return {
    roomId: room.roomId, code: room.code, version: room.version, status: room.status,
    phase: game ? game.phase : room.status, hostUid: room.hostUid, gameId: room.gameId, notice: room.notice,
    memberUids: room.memberUids,
    members: room.memberUids.map((uid) => {
      const { alias, role, ready } = room.members[uid];
      return { uid, alias, role, ready };
    }),
    scores: game ? game.scores : {},
    finalWinnerUids: game && game.phase === 'complete' ? rules.overallWinners(game) : [],
    round: game && game.phase !== 'complete' ? {
      roundId: rules.roundId(game), roundNumber: game.roundIndex + 1, roundCount: game.roundCount,
      prompt: rules.promptText(game),
      submittedUids: game.playerUids.filter((uid) => game.submissions[uid]),
      votedUids: game.playerUids.filter((uid) => game.votes[uid]),
      skippedUids: game.skippedUids,
      entries: game.phase === 'answer' ? [] : Object.entries(game.submissions)
        .map(([uid, entry]) => ({ entryId: entry.entryId, text: entry.text, ...(named ? { authorUid: uid } : {}) }))
        .sort((a, b) => (a.entryId < b.entryId ? -1 : 1)), // Random IDs: order reveals nothing.
      judgeUid: game.gameId === 'judgeALot' ? game.judgeUid : null,
      candidateEntryIds: game.candidateUids.map((uid) => game.submissions[uid].entryId).sort(),
      winnerUids: game.winnerUids,
    } : null,
  };
}

/** The shared view plus the one private fact a caller needs: which entry is theirs. */
const viewFor = (room, uid) => ({ ...publicView(room), viewerEntryId: room.game?.submissions[uid]?.entryId ?? null });

module.exports = { DISCONNECTED_AFTER_MS, ROOM_TTL_MS, addMember, applyCommand, closeRoom, dropMember, eraseAnswers, newRoom, publicView, requireMember, viewFor, withoutPlayer };
