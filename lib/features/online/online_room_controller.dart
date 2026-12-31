import 'dart:async';
import 'dart:math' show Random, min;

import 'package:flutter/foundation.dart';

import '../backend/backend_contracts.dart';
import 'online_services.dart';

/// Client-side state for one online room.
///
/// It never predicts results: [room] only ever holds state the server sent.
/// A command whose response was lost is not repeated. After reconnecting, the
/// controller asks the server whether it ran, and otherwise leaves the choice
/// to try again with the player.
class OnlineRoomController extends ChangeNotifier {
  OnlineRoomController({
    required this.services,
    required this.sessionStore,
    String Function()? newKey,
    this.retryDelay = const Duration(seconds: 1),
  }) : _newKey = newKey ?? newIdempotencyKey;

  final OnlineServices services;
  final OnlineSessionStore sessionStore;
  final Duration retryDelay;
  final String Function() _newKey;

  static const _maxConflictRetries = 8;

  String? _userId;
  RoomSnapshot? _room;
  bool _busy = false;
  bool _reconnecting = false;
  BackendFailure? _failure;
  String? _endedReason;
  bool _canResume = false;
  final Set<String> _hiddenEntries = {};

  StreamSubscription<RoomSnapshot>? _subscription;
  Timer? _recoveryTimer;
  Timer? _staleTimer;

  /// Whether realtime updates are arriving. Null until the first one.
  bool? _streamLive;
  Timer? _retryPause;
  int _recoveryAttempt = 0;
  bool _recovering = false;
  String? _unconfirmedKey;
  ({String request, String key})? _entryAttempt;
  bool _disposed = false;

  String? get userId => _userId;
  RoomSnapshot? get room => _room;
  bool get busy => _busy;

  /// The connection dropped; [room] may be out of date.
  bool get reconnecting => _reconnecting;
  BackendFailure? get failure => _failure;

  /// Set when the player is no longer in a room, e.g. `not_a_member`.
  String? get endedReason => _endedReason;

  /// A previous room could not be reached yet; [resume] may be tried again.
  bool get canResume => _canResume && _room == null;

  /// Whether game actions may be sent right now.
  bool get canAct => _room != null && !_busy && !_reconnecting;
  bool get isHost => _room != null && _room!.hostUserId == _userId;
  bool isHidden(String entryId) => _hiddenEntries.contains(entryId);

  void clearFailure() {
    _failure = null;
    _notify();
  }

  /// Returns to the room from the last session, if it still exists.
  Future<void> resume() => _exclusive(() async {
    _canResume = false;
    final roomId = await sessionStore.lastRoomId();
    if (roomId == null) return;
    final identity = await services.auth.restoreSession();
    if (identity == null) {
      await sessionStore.setLastRoomId(null);
      return;
    }
    try {
      final room = await services.rooms.fetchRoom(roomId);
      _userId = identity.userId;
      if (room.status == RoomStatus.closed) {
        await sessionStore.setLastRoomId(null);
      } else {
        await _enter(room);
      }
    } on BackendFailure catch (failure) {
      if (failure.kind == BackendFailureKind.unreachable) {
        _canResume = true;
        rethrow;
      }
      await sessionStore.setLastRoomId(null);
    }
  });

  Future<void> create(String alias) => _enterWith(
    'create|$alias',
    (key) => services.rooms.createRoom(alias: alias, idempotencyKey: key),
  );

  Future<void> join(RoomCode code, String alias) => _enterWith(
    'join|$code|$alias',
    (key) =>
        services.rooms.joinRoom(code: code, alias: alias, idempotencyKey: key),
  );

  Future<void> _enterWith(
    String request,
    Future<RoomSnapshot> Function(String key) enter,
  ) => _exclusive(() async {
    // Repeating the same request after a lost response reuses its key, so the
    // server returns the first room instead of making another.
    final previous = _entryAttempt;
    final key = previous?.request == request ? previous!.key : _newKey();
    _entryAttempt = (request: request, key: key);
    _userId = (await services.auth.continueAsGuest()).userId;
    try {
      late final RoomSnapshot room;
      try {
        room = await enter(key);
      } on BackendFailure catch (failure) {
        if (failure.reason != 'account_missing') rethrow;
        // The stored guest was deleted on the server, so it can never work
        // again. Start over as a new guest, once.
        await services.auth.signOut();
        _userId = (await services.auth.continueAsGuest()).userId;
        room = await enter(key);
      }
      _entryAttempt = null;
      await _enter(room);
    } on BackendFailure catch (failure) {
      if (failure.kind != BackendFailureKind.unreachable) _entryAttempt = null;
      rethrow;
    }
  });

  Future<void> _enter(RoomSnapshot room) async {
    _endedReason = null;
    _hiddenEntries.clear();
    _room = null;
    _accept(room);
    _listen();
    try {
      await sessionStore.setLastRoomId(room.roomId);
    } on Object {
      // Only convenience is lost: the room will not reopen after a restart.
    }
  }

  /// Sends a command. Returns true once the server confirmed it.
  Future<bool> send(RoomCommandType type, {String? value}) async {
    if (!canAct) return false;
    var confirmed = false;
    await _exclusive(() async {
      final intended = _room!;
      for (var attempt = 0; ; attempt++) {
        final key = _newKey();
        try {
          _accept(
            await services.rooms.sendCommand(
              intended.roomId,
              RoomCommand(
                idempotencyKey: key,
                expectedVersion: _room!.version,
                type: type,
                value: value,
              ),
            ),
          );
          confirmed = true;
          return;
        } on BackendFailure catch (failure) {
          if (failure.kind == BackendFailureKind.unreachable) {
            _unconfirmedKey = key;
            rethrow;
          }
          if (failure.kind == BackendFailureKind.forbidden &&
              failure.reason == 'not_a_member') {
            await _end('not_a_member');
            return;
          }
          if (failure.kind != BackendFailureKind.conflict) rethrow;
          // The server refused this version, so nothing ran. Someone else
          // acting first (two players answering together) is normal: carry on
          // if the player's intention still means the same thing.
          _accept(await services.rooms.fetchRoom(intended.roomId));
          if (!_sameMoment(type, intended, _room!) ||
              attempt == _maxConflictRetries) {
            rethrow;
          }
          await _pause(attempt);
          if (_disposed || _room == null) return;
        }
      }
    });
    return confirmed;
  }

  static bool _sameMoment(
    RoomCommandType type,
    RoomSnapshot before,
    RoomSnapshot now,
  ) {
    if (before.phase != now.phase ||
        before.round?.roundId != now.round?.roundId) {
      return false;
    }
    // Starting is a decision about who is here and what they will play.
    return type != RoomCommandType.start ||
        (before.game == now.game &&
            setEquals(
              before.members.map((m) => m.userId).toSet(),
              now.members.map((m) => m.userId).toSet(),
            ));
  }

  /// Leaves the room. Works from any state, including after it closed.
  Future<void> leave() => _exclusive(() async {
    final roomId = _room?.roomId;
    if (roomId != null) await services.rooms.leaveRoom(roomId);
    await _end(null);
  });

  /// Stops showing a finished room without contacting the server.
  Future<void> dismissEndedRoom() => _end(null);

  Future<bool> reportEntry(RoundEntry entry, ReportReason reason) async {
    final sent = await _report(entry.entryId, reason);
    if (sent) {
      _hiddenEntries.add(entry.entryId);
      _notify();
    }
    return sent;
  }

  Future<bool> reportMemberName(RoomMember member, ReportReason reason) =>
      _report('member_${member.userId}', reason);

  Future<bool> _report(String contentId, ReportReason reason) =>
      _safely(() async {
        final room = _room!;
        await services.safety.reportContent(
          ContentReportRequest(
            roomId: room.roomId,
            roundId: room.round?.roundId ?? 'lobby',
            contentId: contentId,
            reason: reason,
          ),
        );
      });

  void showHidden(String entryId) {
    _hiddenEntries.remove(entryId);
    _notify();
  }

  Future<bool> block(String userId) =>
      _safely(() => services.safety.blockUser(userId));

  /// Deletes the guest account and its online data.
  Future<bool> deleteOnlineData() => _safely(() async {
    await services.auth.deleteAccount();
    _userId = null;
    await _end(null);
  });

  Future<bool> _safely(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on BackendFailure catch (failure) {
      _failure = failure;
      if (failure.kind == BackendFailureKind.unreachable) _startRecovery();
      _notify();
      return false;
    }
  }

  Future<void> _exclusive(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    _failure = null;
    _notify();
    await _safely(action);
    _busy = false;
    _notify();
  }

  void _accept(RoomSnapshot next) {
    final current = _room;
    if (current != null && current.roomId == next.roomId) {
      // Responses and realtime updates can arrive out of order.
      if (next.version < current.version) return;
      if (next.viewerEntryId == null &&
          next.round?.roundId == current.round?.roundId) {
        next = next.copyWith(viewerEntryId: current.viewerEntryId);
      }
    }
    _room = next;
    _notify();
  }

  void _listen() {
    unawaited(_subscription?.cancel());
    _streamLive = null;
    // A listener that opens but never delivers would otherwise go unnoticed.
    _staleTimer?.cancel();
    _staleTimer = Timer(retryDelay * 2, _missingUpdates);
    _subscription = services.rooms
        .watchRoom(_room!.roomId)
        .listen(
          (snapshot) {
            if (snapshot.isStale) {
              // Cached data: the connection may only be starting up, so give it a
              // moment. The provider restores this same listener by itself.
              _streamLive = false;
              _staleTimer ??= Timer(retryDelay * 2, _missingUpdates);
              return;
            }
            _streamLive = true;
            _staleTimer?.cancel();
            _staleTimer = null;
            _accept(snapshot);
            retryNow();
          },
          onError: (Object _) {
            _subscription = null;
            _startRecovery();
          },
          cancelOnError: true,
        );
  }

  void _missingUpdates() {
    _streamLive = false;
    _startRecovery();
  }

  void _startRecovery() {
    if (_room == null || _reconnecting || _disposed) return;
    _reconnecting = true;
    _recoveryAttempt = 0;
    _notify();
    _scheduleRecovery(Duration.zero);
  }

  void _scheduleRecovery(Duration delay) {
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer(delay, _recover);
  }

  /// Tries to reconnect immediately, e.g. when the app returns to foreground.
  void retryNow() {
    if (_reconnecting) _scheduleRecovery(Duration.zero);
  }

  Future<void> _recover() async {
    final roomId = _room?.roomId;
    if (roomId == null || _recovering || _disposed) return;
    _recovering = true;
    try {
      final key = _unconfirmedKey;
      final committed =
          key == null || await services.rooms.commandCommitted(key);
      final room = await services.rooms.fetchRoom(roomId);
      if (_disposed || _room == null) return;
      _unconfirmedKey = null;
      if (key != null || _failure?.kind == BackendFailureKind.unreachable) {
        _failure = committed
            ? null
            : const BackendFailure(
                BackendFailureKind.rejected,
                reason: 'not_sent',
              );
      }
      if (_subscription == null) _listen();
      // Commands work but live updates do not: poll until they return.
      _reconnecting = _streamLive == false;
      if (_reconnecting) _scheduleRecovery(retryDelay * 4);
      _accept(room);
    } on BackendFailure catch (failure) {
      if (_disposed || _room == null) return;
      if (failure.kind == BackendFailureKind.unreachable ||
          failure.kind == BackendFailureKind.rateLimited) {
        final seconds = min(16, 1 << min(_recoveryAttempt++, 4));
        _scheduleRecovery(retryDelay * seconds);
      } else {
        await _end(failure.reason);
      }
    } finally {
      _recovering = false;
    }
  }

  Future<void> _end(String? reason) async {
    _recoveryTimer?.cancel();
    _staleTimer?.cancel();
    _staleTimer = null;
    final subscription = _subscription;
    _subscription = null;
    _room = null;
    _reconnecting = false;
    _unconfirmedKey = null;
    _endedReason = reason;
    _hiddenEntries.clear();
    _notify();
    unawaited(subscription?.cancel());
    try {
      await sessionStore.setLastRoomId(null);
    } on Object {
      // A leftover ID is harmless: the server refuses it on resume.
    }
  }

  /// Random and growing, so players who collided do not collide again.
  Future<void> _pause(int attempt) {
    final done = Completer<void>();
    final limit = retryDelay.inMilliseconds * (attempt + 1) ~/ 4;
    _retryPause = Timer(
      Duration(milliseconds: Random().nextInt(limit + 1)),
      done.complete,
    );
    return done.future;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _recoveryTimer?.cancel();
    _staleTimer?.cancel();
    _retryPause?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
