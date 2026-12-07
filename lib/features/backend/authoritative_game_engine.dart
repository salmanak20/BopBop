import '../games/game_session.dart';

/// Pure Dart command boundary intended to run on a trusted server.
///
/// It models only rules already present in the Phase 2 domain session. It is
/// not a network service and must never be exposed as a client-side authority.
class AuthoritativeGameEngine {
  AuthoritativeGameEngine._(this._session, this._playerIndexes, this.hostUserId);

  final GameSession _session;
  final Map<String, int> _playerIndexes;
  final String hostUserId;
  final Map<String, _Receipt> _receipts = {};
  int _version = 0;

  factory AuthoritativeGameEngine.create({
    required GameKind game,
    required List<AuthoritativePlayer> players,
    required String hostUserId,
    int rounds = 3,
  }) {
    if (players.isEmpty || players.length > 8 || hostUserId.isEmpty) {
      throw ArgumentError('Invalid players or host.');
    }
    final ids = players.map((p) => p.userId).toSet();
    if (ids.length != players.length || !ids.contains(hostUserId)) {
      throw ArgumentError('Player IDs must be unique and include the host.');
    }
    // Slang Clash currently specifies a quiz, but no shared multiplayer
    // round protocol. Keep this engine to its confirmed solo quiz behavior.
    if (game == GameKind.slangClash && players.length != 1) {
      throw UnsupportedError('Slang Clash multiplayer rules are unresolved.');
    }
    final session = GameSession.create(
      game,
      players.map((p) => p.alias).toList(),
      rounds: rounds,
      solo: game == GameKind.slangClash,
    );
    return AuthoritativeGameEngine._(
      session,
      {for (var i = 0; i < players.length; i++) players[i].userId: i},
      hostUserId,
    );
  }

  AuthoritativeGameSnapshot get snapshot => AuthoritativeGameSnapshot(
    version: _version,
    game: _session.kind,
    stage: _session.stage,
    roundNumber: _session.roundNumber,
    scores: List.unmodifiable(_session.scores),
    submissions: Map.unmodifiable(_session.submissions),
    votes: Map.unmodifiable(_session.votes),
    winner: _session.roundWinner,
  );

  AuthoritativeGameSnapshot submit({
    required String actorUserId,
    required int expectedVersion,
    required String idempotencyKey,
    required String text,
  }) => _apply(actorUserId, expectedVersion, idempotencyKey, 'submit:$text', () {
    _session.submit(_player(actorUserId), text);
  });

  AuthoritativeGameSnapshot vote({
    required String actorUserId,
    required int expectedVersion,
    required String idempotencyKey,
    required String targetUserId,
  }) => _apply(actorUserId, expectedVersion, idempotencyKey, 'vote:$targetUserId', () {
    _session.castVote(_player(actorUserId), _player(targetUserId));
  });

  AuthoritativeGameSnapshot skipVote({
    required String actorUserId,
    required int expectedVersion,
    required String idempotencyKey,
  }) => _apply(actorUserId, expectedVersion, idempotencyKey, 'skip', () {
    _session.skipVote(_player(actorUserId));
  });

  AuthoritativeGameSnapshot chooseJudgeWinner({
    required String actorUserId,
    required int expectedVersion,
    required String idempotencyKey,
    required String targetUserId,
  }) => _apply(actorUserId, expectedVersion, idempotencyKey, 'judge:$targetUserId', () {
    if (_player(actorUserId) != _session.judgeIndex) {
      throw StateError('rotating_judge_required');
    }
    _session.chooseJudgeWinner(_player(targetUserId));
  });

  AuthoritativeGameSnapshot answerSlang({
    required String actorUserId,
    required int expectedVersion,
    required String idempotencyKey,
    required int choiceIndex,
  }) => _apply(actorUserId, expectedVersion, idempotencyKey, 'slang:$choiceIndex', () {
    _session.answerSlang(_player(actorUserId), choiceIndex);
  });

  AuthoritativeGameSnapshot endRound({
    required String actorUserId,
    required int expectedVersion,
    required String idempotencyKey,
  }) => _apply(actorUserId, expectedVersion, idempotencyKey, 'endRound', () {
    _requireHost(actorUserId);
    _session.nextRound();
  });

  AuthoritativeGameSnapshot _apply(
    String actor,
    int expectedVersion,
    String key,
    String fingerprint,
    void Function() action,
  ) {
    _player(actor); // Authenticated identity must map to an eligible player.
    if (key.trim().isEmpty) throw ArgumentError('Idempotency key required.');
    final receipt = _receipts['$actor:$key'];
    if (receipt != null) {
      if (receipt.fingerprint != fingerprint) {
        throw StateError('idempotency_key_reused');
      }
      return receipt.snapshot;
    }
    if (expectedVersion != _version) {
      throw StateError('version_conflict:$_version');
    }
    action();
    _version++;
    final result = snapshot;
    _receipts['$actor:$key'] = _Receipt(fingerprint, result);
    return result;
  }

  int _player(String userId) => _playerIndexes[userId] ??
      (throw StateError('not_a_player'));

  void _requireHost(String userId) {
    if (userId != hostUserId) throw StateError('host_required');
  }

}

class AuthoritativePlayer {
  const AuthoritativePlayer({required this.userId, required this.alias});
  final String userId;
  final String alias;
}

class AuthoritativeGameSnapshot {
  AuthoritativeGameSnapshot({
    required this.version,
    required this.game,
    required this.stage,
    required this.roundNumber,
    required List<int> scores,
    required Map<int, String> submissions,
    required Map<int, int> votes,
    required this.winner,
  }) : scores = List.unmodifiable(scores),
       submissions = Map.unmodifiable(submissions),
       votes = Map.unmodifiable(votes);

  final int version;
  final GameKind game;
  final GameStage stage;
  final int roundNumber;
  final List<int> scores;
  final Map<int, String> submissions;
  final Map<int, int> votes;
  final int? winner;
}

class _Receipt {
  const _Receipt(this.fingerprint, this.snapshot);
  final String fingerprint;
  final AuthoritativeGameSnapshot snapshot;
}
