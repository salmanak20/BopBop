import 'dart:math';

/// Provider-neutral client contracts for the online backend.
///
/// Implementations must treat the client as untrusted and rely on server
/// authorization for every room transition, report action, identity merge, and
/// score update. The Firebase implementation is in `firebase/`.

/// A random 128-bit key identifying one logical request across retries.
String newIdempotencyKey() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Why an online request did not succeed, independent of the provider.
enum BackendFailureKind {
  /// No confirmed answer from the server: the request may or may not have run.
  unreachable,

  /// The room moved on first. Refresh before deciding whether to try again.
  conflict,
  signedOut,
  forbidden,
  notFound,
  rateLimited,

  /// The server understood the request and refused it; see [BackendFailure.reason].
  rejected,
}

class BackendFailure implements Exception {
  const BackendFailure(this.kind, {this.reason = 'unknown'});
  final BackendFailureKind kind;

  /// Stable machine-readable code such as `self_vote`. Never shown as is.
  final String reason;
  @override
  String toString() => 'BackendFailure(${kind.name}, $reason)';
}

enum AccountKind { guest, registered }

class AuthIdentity {
  const AuthIdentity({required this.userId, required this.kind});

  /// Opaque backend identifier. Never use an email address as a public ID.
  final String userId;
  final AccountKind kind;
}

class RegistrationRequest {
  const RegistrationRequest({required this.email, required this.password});
  final String email;

  /// Ephemeral request data. Implementations must pass this to the identity
  /// provider over TLS and must never persist or log it in app storage/logs.
  final String password;
}

abstract interface class AuthenticationGateway {
  Stream<AuthIdentity?> get identityChanges;

  /// The identity kept by the provider since the last launch, if any. Never
  /// creates an account.
  Future<AuthIdentity?> restoreSession();
  Future<AuthIdentity> continueAsGuest();

  /// Creates an account. A signed-in guest is linked instead, keeping the same
  /// [AuthIdentity.userId]; if the email already belongs to another account
  /// this fails rather than merging silently.
  Future<AuthIdentity> register(RegistrationRequest request);
  Future<AuthIdentity> signIn(RegistrationRequest request);
  Future<void> requestRecovery(String email);
  Future<void> signOut();
  Future<void> deleteAccount();
}

class RoomCode {
  RoomCode(String value) : value = value.trim().toUpperCase() {
    if (!RegExp(r'^[A-HJ-NP-Z2-9]{6}$').hasMatch(this.value)) {
      throw ArgumentError.value(
        value,
        'value',
        'Room code must be six characters.',
      );
    }
  }
  final String value;
  @override
  String toString() => value;
  @override
  bool operator ==(Object other) => other is RoomCode && value == other.value;
  @override
  int get hashCode => value.hashCode;
}

enum RoomRole { host, player }

enum RoomStatus { lobby, playing, closed }

enum OnlineGame { judgeALot, wrongos, slangClash, roastAThing }

class RoomMember {
  const RoomMember({
    required this.userId,
    required this.alias,
    required this.role,
    required this.ready,
    required this.connected,
  });
  final String userId;
  final String alias;
  final RoomRole role;
  final bool ready;
  final bool connected;
}

enum RoomPhase {
  lobby,
  answer,
  vote,
  judgeDecision,
  roundResult,
  complete,
  closed,
}

class RoundEntry {
  const RoundEntry({required this.entryId, required this.text, this.authorId});
  final String entryId;
  final String text;

  /// Null while voting is open: answers are shown without names.
  final String? authorId;
}

class OnlineRound {
  OnlineRound({
    required this.roundId,
    required this.number,
    required this.count,
    required this.prompt,
    required Set<String> submittedIds,
    required Set<String> votedIds,
    required List<RoundEntry> entries,
    required Set<String> candidateEntryIds,
    required Set<String> winnerIds,
    Set<String> skippedIds = const {},
    this.judgeId,
  }) : submittedIds = Set.unmodifiable(submittedIds),
       votedIds = Set.unmodifiable(votedIds),
       entries = List.unmodifiable(entries),
       candidateEntryIds = Set.unmodifiable(candidateEntryIds),
       winnerIds = Set.unmodifiable(winnerIds),
       skippedIds = Set.unmodifiable(skippedIds);

  final String roundId;
  final int number;
  final int count;
  final String prompt;
  final Set<String> submittedIds;
  final Set<String> votedIds;
  final List<RoundEntry> entries;
  final Set<String> candidateEntryIds;
  final Set<String> winnerIds;

  /// Absent players the host skipped. They are back in the next round.
  final Set<String> skippedIds;
  final String? judgeId;
}

class RoomSnapshot {
  RoomSnapshot({
    required this.roomId,
    required this.code,
    required this.version,
    required this.status,
    required this.hostUserId,
    required List<RoomMember> members,
    this.game,
    RoomPhase? phase,
    this.round,
    Map<String, int> scores = const {},
    Set<String> finalWinnerIds = const {},
    this.notice,
    this.viewerEntryId,
    this.isStale = false,
  }) : members = List.unmodifiable(members),
       scores = Map.unmodifiable(scores),
       finalWinnerIds = Set.unmodifiable(finalWinnerIds),
       phase =
           phase ??
           (status == RoomStatus.closed ? RoomPhase.closed : RoomPhase.lobby) {
    if (roomId.isEmpty || version < 0)
      throw ArgumentError('Invalid room identity/version.');
    if (this.members.isEmpty || this.members.length > 8)
      throw ArgumentError('Room must contain 1–8 players.');
    if (this.members.map((member) => member.userId).toSet().length !=
        this.members.length) {
      throw ArgumentError('Room member IDs must be unique.');
    }
    if (!this.members.any(
      (member) => member.userId == hostUserId && member.role == RoomRole.host,
    )) {
      throw ArgumentError('Host must be a room member with host role.');
    }
  }

  final String roomId;
  final RoomCode code;
  final int version;
  final RoomStatus status;
  final String hostUserId;
  final List<RoomMember> members;
  final OnlineGame? game;
  final RoomPhase phase;
  final OnlineRound? round;

  /// Server-calculated points by user ID.
  final Map<String, int> scores;
  final Set<String> finalWinnerIds;

  /// Why the room last changed unexpectedly, e.g. `host_left`.
  final String? notice;

  /// Which entry belongs to the signed-in player. Only direct responses carry
  /// it; shared realtime updates do not.
  final String? viewerEntryId;

  /// True when this came from the local cache while disconnected.
  final bool isStale;

  RoomSnapshot copyWith({String? viewerEntryId}) => RoomSnapshot(
    roomId: roomId,
    code: code,
    version: version,
    status: status,
    hostUserId: hostUserId,
    members: members,
    game: game,
    phase: phase,
    round: round,
    scores: scores,
    finalWinnerIds: finalWinnerIds,
    notice: notice,
    viewerEntryId: viewerEntryId ?? this.viewerEntryId,
    isStale: isStale,
  );
}

class RoomCommand {
  const RoomCommand({
    required this.idempotencyKey,
    required this.expectedVersion,
    required this.type,
    this.value,
  });
  final String idempotencyKey;
  final int expectedVersion;
  final RoomCommandType type;
  final String? value;
}

enum RoomCommandType {
  setReady,
  selectGame,
  start,
  startRound,
  submitAnswer,
  castVote,
  judgeDecision,
  removeMember,
  skipPlayer,
  endGame,
  // Retained for compatibility with the existing Phase 3 contract tests.
  submit,
  vote,
  finalizeScores,
  endRound,
  leave,
  closeRoom,
}

/// The backend, not this client enum or the caller, decides who is host and
/// whether each command is valid in the current room/round state.
abstract interface class MultiplayerGateway {
  /// Reuse [idempotencyKey] when retrying a request whose outcome is unknown.
  Future<RoomSnapshot> createRoom({
    required String alias,
    String? idempotencyKey,
  });
  Future<RoomSnapshot> joinRoom({
    required RoomCode code,
    required String alias,
    String? idempotencyKey,
  });

  /// The current authoritative state, read from the server and never a cache.
  Future<RoomSnapshot> fetchRoom(String roomId);

  /// Whether an earlier command took effect, for when its response was lost.
  Future<bool> commandCommitted(String idempotencyKey);
  Stream<RoomSnapshot> watchRoom(String roomId);
  Future<RoomSnapshot> sendCommand(String roomId, RoomCommand command);
  Future<void> leaveRoom(String roomId);
}

enum ReportReason { harassment, hate, threat, sexual, personalInfo, other }

class ContentReportRequest {
  const ContentReportRequest({
    required this.roomId,
    required this.roundId,
    required this.contentId,
    required this.reason,
  });
  final String roomId;
  final String roundId;
  final String contentId;
  final ReportReason reason;
}

abstract interface class UserSafetyGateway {
  Future<String> reportContent(ContentReportRequest request);
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
}
