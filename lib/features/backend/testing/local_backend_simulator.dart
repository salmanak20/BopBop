import 'dart:async';

import '../backend_contracts.dart';

/// Deterministic in-memory simulator for contract and UI integration tests.
///
/// This is not a provider emulator, identity system, secure database, or
/// production implementation. It has no persistence or network access.
class LocalBackendSimulator
    implements AuthenticationGateway, MultiplayerGateway, UserSafetyGateway {
  final StreamController<AuthIdentity?> _authEvents =
      StreamController<AuthIdentity?>.broadcast();
  final Map<String, _SimRoom> _rooms = {};
  final Map<String, String> _emails = {};
  final Set<(String, String)> _blocks = {};
  final List<ContentReportRequest> reports = [];
  AuthIdentity? _identity;
  int _userSequence = 0;
  int _roomSequence = 0;

  @override
  Stream<AuthIdentity?> get identityChanges async* {
    yield _identity;
    yield* _authEvents.stream;
  }

  @override
  Future<AuthIdentity?> restoreSession() async => _identity;

  @override
  Future<AuthIdentity> continueAsGuest() async {
    final identity = AuthIdentity(
      userId: 'local-user-${++_userSequence}',
      kind: AccountKind.guest,
    );
    _setIdentity(identity);
    return identity;
  }

  @override
  Future<AuthIdentity> register(RegistrationRequest request) async {
    if (request.email.trim().isEmpty || request.password.length < 8) {
      throw ArgumentError(
        'Simulation requires an email and an 8-character password.',
      );
    }
    if (_emails.containsKey(request.email.toLowerCase())) {
      throw StateError('Account already exists in this simulation.');
    }
    // Deliberately retain only the opaque identity mapping; never store password.
    final id = _identity?.userId ?? 'local-user-${++_userSequence}';
    _emails[request.email.toLowerCase()] = id;
    final identity = AuthIdentity(userId: id, kind: AccountKind.registered);
    _setIdentity(identity);
    return identity;
  }

  @override
  Future<AuthIdentity> signIn(RegistrationRequest request) async {
    final id = _emails[request.email.toLowerCase()];
    if (id == null || request.password.length < 8) {
      throw StateError('Invalid simulated credentials.');
    }
    final identity = AuthIdentity(userId: id, kind: AccountKind.registered);
    _setIdentity(identity);
    return identity;
  }

  @override
  Future<void> requestRecovery(String email) async {
    // Always completes identically so account existence cannot be enumerated.
  }

  @override
  Future<void> signOut() async => _setIdentity(null);

  @override
  Future<void> deleteAccount() async {
    final id = _identity?.userId;
    if (id != null) {
      _emails.removeWhere((_, userId) => userId == id);
      _rooms.values.forEach((room) => room.members.remove(id));
      _blocks.removeWhere((pair) => pair.$1 == id || pair.$2 == id);
    }
    _setIdentity(null);
  }

  @override
  Future<RoomSnapshot> createRoom({
    required String alias,
    String? idempotencyKey,
  }) async {
    final identity = _requireIdentity();
    _validateAlias(alias);
    final code = RoomCode(_roomCode(++_roomSequence));
    final room = _SimRoom(
      id: 'local-room-$_roomSequence',
      code: code,
      hostId: identity.userId,
    );
    room.members[identity.userId] = RoomMember(
      userId: identity.userId,
      alias: alias.trim(),
      role: RoomRole.host,
      ready: true,
      connected: true,
    );
    _rooms[code.value] = room;
    return room.snapshot;
  }

  @override
  Future<RoomSnapshot> joinRoom({
    required RoomCode code,
    required String alias,
    String? idempotencyKey,
  }) async {
    final identity = _requireIdentity();
    _validateAlias(alias);
    final room = _rooms[code.value];
    if (room == null || room.status != RoomStatus.lobby) {
      throw StateError('Room code is invalid, expired, or not joinable.');
    }
    if (room.members.containsKey(identity.userId)) return room.snapshot;
    if (room.members.length >= 8) throw StateError('Room is full.');
    if (_blocks.contains((identity.userId, room.hostId)) ||
        _blocks.contains((room.hostId, identity.userId))) {
      throw StateError('Room membership is blocked.');
    }
    room.members[identity.userId] = RoomMember(
      userId: identity.userId,
      alias: alias.trim(),
      role: RoomRole.player,
      ready: false,
      connected: true,
    );
    return room.publish();
  }

  @override
  Future<RoomSnapshot> fetchRoom(String roomId) async =>
      _roomForMember(roomId).snapshot;

  @override
  Future<bool> commandCommitted(String idempotencyKey) async {
    final receiptKey = '${_requireIdentity().userId}:$idempotencyKey';
    return _rooms.values.any((room) => room.receipts.containsKey(receiptKey));
  }

  @override
  Stream<RoomSnapshot> watchRoom(String roomId) {
    final room = _roomForMember(roomId);
    return Stream<RoomSnapshot>.multi((controller) {
      controller.add(room.snapshot);
      final subscription = room.events.stream.listen(controller.add);
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<RoomSnapshot> sendCommand(String roomId, RoomCommand command) async {
    final identity = _requireIdentity();
    final room = _roomForMember(roomId);
    if (command.idempotencyKey.trim().isEmpty) {
      throw ArgumentError('Idempotency key is required.');
    }
    final receiptKey = '${identity.userId}:${command.idempotencyKey}';
    final existing = room.receipts[receiptKey];
    if (existing != null) {
      if (!_sameCommand(existing.command, command)) {
        throw StateError('idempotency_key_reused');
      }
      return existing.snapshot;
    }
    if (command.expectedVersion != room.version) {
      throw StateError('version_conflict:${room.version}');
    }
    final member = room.members[identity.userId]!;
    switch (command.type) {
      case RoomCommandType.setReady:
        if (room.status != RoomStatus.lobby) throw StateError('wrong_phase');
        if (command.value != 'true' && command.value != 'false') {
          throw ArgumentError('ready must be true or false.');
        }
        room.members[identity.userId] = RoomMember(
          userId: member.userId,
          alias: member.alias,
          role: member.role,
          ready: command.value == 'true',
          connected: member.connected,
        );
      case RoomCommandType.selectGame:
        _requireHost(room, identity.userId);
        if (room.status != RoomStatus.lobby) throw StateError('wrong_phase');
        room.game = OnlineGame.values.firstWhere(
          (game) => game.name == command.value,
          orElse: () => throw ArgumentError('Unknown game.'),
        );
      case RoomCommandType.start:
        _requireHost(room, identity.userId);
        if (room.status != RoomStatus.lobby || room.game == null) {
          throw StateError('wrong_phase_or_missing_game');
        }
        if (room.members.values.any((player) => !player.ready)) {
          throw StateError('players_not_ready');
        }
        room.status = RoomStatus.playing;
      case RoomCommandType.startRound:
      case RoomCommandType.submitAnswer:
      case RoomCommandType.castVote:
      case RoomCommandType.judgeDecision:
      case RoomCommandType.removeMember:
      case RoomCommandType.skipPlayer:
      case RoomCommandType.endGame:
      case RoomCommandType.submit:
      case RoomCommandType.vote:
      case RoomCommandType.finalizeScores:
      case RoomCommandType.endRound:
        throw UnsupportedError(
          'Authoritative round rules are not specified for this game.',
        );
      case RoomCommandType.closeRoom:
        _requireHost(room, identity.userId);
        if (room.status == RoomStatus.closed) throw StateError('room_closed');
        room.status = RoomStatus.closed;
      case RoomCommandType.leave:
        if (room.hostId == identity.userId) {
          room.status = RoomStatus.closed;
          room.members[identity.userId] = RoomMember(
            userId: member.userId,
            alias: member.alias,
            role: member.role,
            ready: member.ready,
            connected: false,
          );
        } else {
          room.members.remove(identity.userId);
        }
    }
    room.version++;
    final snapshot = room.snapshot;
    room.receipts[receiptKey] = _SimReceipt(command, snapshot);
    room.events.add(snapshot);
    return snapshot;
  }

  @override
  Future<void> leaveRoom(String roomId) async {
    final identity = _requireIdentity();
    final room = _roomForMember(roomId);
    final member = room.members[identity.userId]!;
    if (room.hostId == identity.userId) {
      room.status = RoomStatus.closed;
      room.members[identity.userId] = RoomMember(
        userId: member.userId,
        alias: member.alias,
        role: member.role,
        ready: member.ready,
        connected: false,
      );
    } else {
      room.members.remove(identity.userId);
    }
    room.publish();
  }

  /// Test hook simulating a transient disconnect without deleting membership.
  Future<RoomSnapshot> simulateConnection(String roomId, bool connected) async {
    final identity = _requireIdentity();
    final room = _roomForMember(roomId);
    final member = room.members[identity.userId]!;
    room.members[identity.userId] = RoomMember(
      userId: member.userId,
      alias: member.alias,
      role: member.role,
      ready: member.ready,
      connected: connected,
    );
    return room.publish();
  }

  @override
  Future<String> reportContent(ContentReportRequest request) async {
    final identity = _requireIdentity();
    final room = _roomForMember(request.roomId);
    if (!room.members.containsKey(identity.userId) ||
        request.contentId.isEmpty) {
      throw StateError('not_authorized');
    }
    reports.add(request);
    return 'local-report-${reports.length}';
  }

  @override
  Future<void> blockUser(String userId) async {
    final identity = _requireIdentity();
    if (identity.userId == userId)
      throw ArgumentError('Cannot block yourself.');
    _blocks.add((identity.userId, userId));
  }

  @override
  Future<void> unblockUser(String userId) async {
    final identity = _requireIdentity();
    _blocks.remove((identity.userId, userId));
  }

  Future<void> dispose() => _authEvents.close();

  void _setIdentity(AuthIdentity? identity) {
    _identity = identity;
    _authEvents.add(identity);
  }

  AuthIdentity _requireIdentity() =>
      _identity ?? (throw StateError('authentication_required'));

  _SimRoom _roomForMember(String roomId) {
    final room = _rooms.values.cast<_SimRoom?>().firstWhere(
      (candidate) => candidate?.id == roomId,
      orElse: () => null,
    );
    if (room == null) throw StateError('room_not_found');
    if (!room.members.containsKey(_requireIdentity().userId)) {
      throw StateError('not_a_member');
    }
    return room;
  }

  void _requireHost(_SimRoom room, String userId) {
    if (room.hostId != userId) throw StateError('host_required');
  }

  bool _sameCommand(RoomCommand a, RoomCommand b) =>
      a.idempotencyKey == b.idempotencyKey &&
      a.expectedVersion == b.expectedVersion &&
      a.type == b.type &&
      a.value == b.value;

  void _validateAlias(String alias) {
    if (alias.trim().isEmpty || alias.trim().length > 20) {
      throw ArgumentError('Alias must be 1–20 characters.');
    }
  }

  String _roomCode(int number) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var value = number;
    final chars = List<String>.filled(6, alphabet[0]);
    for (var i = chars.length - 1; i >= 0; i--) {
      chars[i] = alphabet[value % alphabet.length];
      value ~/= alphabet.length;
    }
    return chars.join();
  }
}

class _SimRoom {
  _SimRoom({required this.id, required this.code, required this.hostId});
  final String id;
  final RoomCode code;
  final String hostId;
  final Map<String, RoomMember> members = {};
  final Map<String, _SimReceipt> receipts = {};
  final StreamController<RoomSnapshot> events =
      StreamController<RoomSnapshot>.broadcast();
  int version = 0;
  RoomStatus status = RoomStatus.lobby;
  OnlineGame? game;

  RoomSnapshot get snapshot => RoomSnapshot(
    roomId: id,
    code: code,
    version: version,
    status: status,
    hostUserId: hostId,
    members: members.values.toList(),
    game: game,
  );

  RoomSnapshot publish() {
    version++;
    final current = snapshot;
    events.add(current);
    return current;
  }
}

class _SimReceipt {
  const _SimReceipt(this.command, this.snapshot);
  final RoomCommand command;
  final RoomSnapshot snapshot;
}
