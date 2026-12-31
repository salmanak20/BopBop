import 'dart:async';

import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop/features/online/online_services.dart';

/// Scripted gateways for controller and widget tests. SIMULATED ONLY: they
/// enforce no rules. Rules are tested against the emulator suites.
class FakeOnlineBackend
    implements AuthenticationGateway, MultiplayerGateway, UserSafetyGateway {
  RoomSnapshot? serverRoom;
  AuthIdentity? identity;
  final sent = <RoomCommand>[];
  final entryKeys = <String?>[];
  final committed = <String>{};
  final reports = <ContentReportRequest>[];
  final blocked = <String>[];
  int watches = 0;

  /// A connection that opens but never delivers.
  bool silentListener = false;
  int fetches = 0;
  StreamController<RoomSnapshot> stream = StreamController.broadcast();

  /// Errors to throw from the next calls, in order; null means succeed.
  final enterErrors = <BackendFailure?>[];
  final commandErrors = <BackendFailure?>[];
  final fetchErrors = <BackendFailure?>[];

  /// Applied when a command succeeds.
  RoomSnapshot Function(RoomCommand command)? onCommand;

  OnlineServices get services =>
      OnlineServices(auth: this, rooms: this, safety: this);

  static void _throwNext(List<BackendFailure?> errors) {
    if (errors.isEmpty) return;
    final error = errors.removeAt(0);
    if (error != null) throw error;
  }

  @override
  Stream<AuthIdentity?> get identityChanges => Stream.value(identity);
  @override
  Future<AuthIdentity?> restoreSession() async => identity;
  @override
  Future<AuthIdentity> continueAsGuest() async =>
      identity ??= const AuthIdentity(userId: 'me', kind: AccountKind.guest);
  @override
  Future<AuthIdentity> register(RegistrationRequest request) =>
      throw UnimplementedError();
  @override
  Future<AuthIdentity> signIn(RegistrationRequest request) =>
      throw UnimplementedError();
  @override
  Future<void> requestRecovery(String email) async {}
  @override
  Future<void> signOut() async => identity = null;
  @override
  Future<void> deleteAccount() async => identity = null;

  @override
  Future<RoomSnapshot> createRoom({
    required String alias,
    String? idempotencyKey,
  }) async {
    entryKeys.add(idempotencyKey);
    _throwNext(enterErrors);
    return serverRoom!;
  }

  @override
  Future<RoomSnapshot> joinRoom({
    required RoomCode code,
    required String alias,
    String? idempotencyKey,
  }) => createRoom(alias: alias, idempotencyKey: idempotencyKey);

  @override
  Future<RoomSnapshot> fetchRoom(String roomId) async {
    fetches++;
    _throwNext(fetchErrors);
    return serverRoom!;
  }

  @override
  Future<bool> commandCommitted(String idempotencyKey) async {
    _throwNext(fetchErrors);
    return committed.contains(idempotencyKey);
  }

  @override
  Stream<RoomSnapshot> watchRoom(String roomId) {
    watches++;
    // Like the real listener, starts by delivering the current state.
    final first = silentListener ? null : serverRoom;
    return Stream.multi((listener) {
      if (first != null) listener.add(first);
      final updates = stream.stream.listen(
        listener.add,
        onError: listener.addError,
        onDone: listener.close,
      );
      listener.onCancel = updates.cancel;
    });
  }

  @override
  Future<RoomSnapshot> sendCommand(String roomId, RoomCommand command) async {
    sent.add(command);
    _throwNext(commandErrors);
    return serverRoom = onCommand!(command);
  }

  @override
  Future<void> leaveRoom(String roomId) async => _throwNext(commandErrors);

  @override
  Future<String> reportContent(ContentReportRequest request) async {
    reports.add(request);
    return 'report';
  }

  @override
  Future<void> blockUser(String userId) async => blocked.add(userId);
  @override
  Future<void> unblockUser(String userId) async => blocked.remove(userId);
}

class MemorySessionStore implements OnlineSessionStore {
  MemorySessionStore([this.roomId]);
  String? roomId;
  @override
  Future<String?> lastRoomId() async => roomId;
  @override
  Future<void> setLastRoomId(String? roomId) async => this.roomId = roomId;
}

const unreachable = BackendFailure(
  BackendFailureKind.unreachable,
  reason: 'unreachable',
);
const conflict = BackendFailure(
  BackendFailureKind.conflict,
  reason: 'version_conflict',
);
const removed = BackendFailure(
  BackendFailureKind.forbidden,
  reason: 'not_a_member',
);

RoomSnapshot room({
  int version = 1,
  RoomPhase phase = RoomPhase.lobby,
  String host = 'me',
  bool ready = true,
  bool stale = false,
  String roundId = 'g1-r1',
  int roundNumber = 1,
  Set<String> submitted = const {},
  Set<String> voted = const {},
  Set<String> skipped = const {},
  String? viewerEntryId,
  String? notice,
  OnlineGame? game = OnlineGame.wrongos,
  String? judge,
  Map<String, bool> connected = const {},
  List<String> extraPlayers = const [],
  String amyAnswer = 'Tiny submarines',
}) {
  final named = [
    RoomPhase.judgeDecision,
    RoomPhase.roundResult,
  ].contains(phase);
  final inRound = ![
    RoomPhase.lobby,
    RoomPhase.complete,
    RoomPhase.closed,
  ].contains(phase);
  return RoomSnapshot(
    roomId: 'room-1',
    code: RoomCode('ABC234'),
    version: version,
    status: switch (phase) {
      RoomPhase.lobby => RoomStatus.lobby,
      RoomPhase.closed => RoomStatus.closed,
      _ => RoomStatus.playing,
    },
    phase: phase,
    hostUserId: host,
    game: game,
    notice: notice,
    isStale: stale,
    viewerEntryId: viewerEntryId,
    scores: phase == RoomPhase.lobby ? {} : {'me': 2, 'amy': 1},
    finalWinnerIds: phase == RoomPhase.complete ? {'me'} : {},
    members: [
      for (final (id, alias) in [
        ('me', 'Sam'),
        ('amy', 'Amy'),
        for (final name in extraPlayers) (name.toLowerCase(), name),
      ])
        RoomMember(
          userId: id,
          alias: alias,
          role: id == host ? RoomRole.host : RoomRole.player,
          ready: ready || id == host,
          connected: connected[id] ?? true,
        ),
    ],
    round: !inRound
        ? null
        : OnlineRound(
            roundId: roundId,
            number: roundNumber,
            count: 3,
            prompt: 'What is the moon made of?',
            submittedIds: submitted,
            votedIds: voted,
            skippedIds: skipped,
            entries: phase == RoomPhase.answer
                ? []
                : [
                    RoundEntry(
                      entryId: 'e-me',
                      text: 'Old cheese',
                      authorId: named ? 'me' : null,
                    ),
                    RoundEntry(
                      entryId: 'e-amy',
                      text: amyAnswer,
                      authorId: named ? 'amy' : null,
                    ),
                  ],
            candidateEntryIds: phase == RoomPhase.judgeDecision
                ? {'e-me', 'e-amy'}
                : {},
            winnerIds: phase == RoomPhase.roundResult ? {'me', 'amy'} : {},
            judgeId: judge,
          ),
  );
}
