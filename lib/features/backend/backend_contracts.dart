/// Provider-neutral client contracts for the future online backend.
///
/// No implementation in this app makes network calls. Implementations must
/// treat the client as untrusted and rely on server authorization for every
/// room transition, report action, identity merge, and score update.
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
  Future<AuthIdentity> continueAsGuest();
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

class RoomSnapshot {
  RoomSnapshot({
    required this.roomId,
    required this.code,
    required this.version,
    required this.status,
    required this.hostUserId,
    required List<RoomMember> members,
    this.game,
  }) : members = List.unmodifiable(members) {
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
  Future<RoomSnapshot> createRoom({required String alias});
  Future<RoomSnapshot> joinRoom({
    required RoomCode code,
    required String alias,
  });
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
