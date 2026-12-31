import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop/features/online/online_room_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_online_backend.dart';

// SIMULATED: client behavior against scripted gateways.
void main() {
  late FakeOnlineBackend backend;
  late MemorySessionStore store;
  late OnlineRoomController controller;
  var keys = 0;

  setUp(() {
    keys = 0;
    backend = FakeOnlineBackend()..serverRoom = room();
    store = MemorySessionStore();
    controller = OnlineRoomController(
      services: backend.services,
      sessionStore: store,
      newKey: () => 'key-${++keys}',
      retryDelay: const Duration(milliseconds: 4),
    );
  });
  tearDown(() => controller.dispose());

  Future<void> settle([int ms = 40]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  /// Waits for real timers, however busy the computer is.
  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 500 && !done(); i++) {
      await settle(4);
    }
    expect(done(), isTrue, reason: 'did not happen within two seconds');
  }

  Future<void> answering() async {
    backend.serverRoom = room(phase: RoomPhase.answer);
    await controller.create('Sam');
  }

  test('creating signs in as a guest and remembers the room', () async {
    await controller.create('Sam');
    expect(controller.userId, 'me');
    expect(controller.isHost, isTrue);
    expect(store.roomId, 'room-1');
  });

  test('a lost create response is retried with the same key', () async {
    backend.enterErrors.add(unreachable);
    await controller.create('Sam');
    expect(controller.room, isNull);
    await controller.create('Sam');
    expect(controller.room, isNotNull);
    expect(backend.entryKeys, ['key-1', 'key-1']);
  });

  test('a refused create uses a new key next time', () async {
    backend.enterErrors.add(
      const BackendFailure(BackendFailureKind.rejected, reason: 'alias_taken'),
    );
    await controller.create('Sam');
    await controller.create('Sam');
    expect(backend.entryKeys, ['key-1', 'key-2']);
  });

  test('a guest deleted on the server starts over, but only once', () async {
    const missing = BackendFailure(
      BackendFailureKind.signedOut,
      reason: 'account_missing',
    );
    backend.identity = const AuthIdentity(
      userId: 'deleted',
      kind: AccountKind.guest,
    );
    backend.enterErrors.add(missing);
    await controller.create('Sam');
    expect(controller.userId, 'me');
    expect(controller.room, isNotNull);

    final other = OnlineRoomController(
      services: backend.services,
      sessionStore: MemorySessionStore(),
    );
    addTearDown(other.dispose);
    backend.enterErrors.addAll([missing, missing]);
    await other.create('Sam');
    expect(other.room, isNull);
    expect(other.failure?.reason, 'account_missing');
  });

  test('older snapshots never replace newer ones', () async {
    await controller.create('Sam');
    backend.stream.add(room(version: 5));
    backend.stream.add(room(version: 3));
    await settle(5);
    expect(controller.room!.version, 5);
  });

  test('a shared update keeps knowing which entry is mine', () async {
    backend.serverRoom = room(phase: RoomPhase.vote, viewerEntryId: 'e-me');
    await controller.create('Sam');
    backend.stream.add(room(version: 2, phase: RoomPhase.vote, voted: {'amy'}));
    await settle(5);
    expect(controller.room!.viewerEntryId, 'e-me');
    backend.stream.add(
      room(version: 3, phase: RoomPhase.answer, roundId: 'g1-r2'),
    );
    await settle(5);
    expect(controller.room!.viewerEntryId, isNull);
  });

  test(
    'conflict: resends with a new key while the round is the same',
    () async {
      await answering();
      backend.commandErrors.addAll([conflict, null]);
      backend.serverRoom = room(
        version: 2,
        phase: RoomPhase.answer,
        submitted: {'amy'},
      );
      backend.onCommand = (_) => room(version: 3, phase: RoomPhase.vote);
      final ok = await controller.send(
        RoomCommandType.submitAnswer,
        value: 'hi',
      );
      expect(ok, isTrue);
      expect(backend.sent.map((c) => c.expectedVersion), [1, 2]);
      expect(backend.sent.map((c) => c.idempotencyKey).toSet(), hasLength(2));
    },
  );

  test('conflict: stops when the moment has passed', () async {
    backend.serverRoom = room(phase: RoomPhase.roundResult);
    await controller.create('Sam');
    backend.commandErrors.add(conflict);
    backend.serverRoom = room(
      version: 2,
      phase: RoomPhase.answer,
      roundId: 'g1-r2',
    );
    // Otherwise a double tap on "Next round" could skip one.
    expect(await controller.send(RoomCommandType.startRound), isFalse);
    expect(backend.sent, hasLength(1));
    expect(controller.failure!.kind, BackendFailureKind.conflict);
  });

  test('lost response, command had committed: adopts it, no resend', () async {
    await answering();
    backend.commandErrors.add(unreachable);
    final sending = controller.send(RoomCommandType.submitAnswer, value: 'hi');
    backend.committed.add('key-2');
    backend.serverRoom = room(
      version: 2,
      phase: RoomPhase.answer,
      submitted: {'me'},
    );
    expect(await sending, isFalse);
    expect(controller.reconnecting, isTrue);
    expect(controller.canAct, isFalse);
    await settle();
    expect(controller.reconnecting, isFalse);
    expect(controller.failure, isNull);
    expect(controller.room!.round!.submittedIds, {'me'});
    expect(backend.sent, hasLength(1));
  });

  test('lost response, never committed: says so and does not resend', () async {
    await answering();
    backend.commandErrors.add(unreachable);
    await controller.send(RoomCommandType.submitAnswer, value: 'hi');
    await settle();
    expect(controller.failure!.reason, 'not_sent');
    expect(controller.canAct, isTrue);
    expect(backend.sent, hasLength(1));
  });

  test('disconnect: keeps retrying, then recovers missed changes', () async {
    await answering();
    backend.fetchErrors.addAll([unreachable, unreachable]);
    backend.serverRoom = room(version: 9, phase: RoomPhase.vote);
    backend.stream.add(room(phase: RoomPhase.answer, stale: true));
    await until(() => controller.reconnecting);
    await until(() => controller.room!.version == 9);
    // The server is reachable but live updates are still down: keep polling.
    expect(controller.room!.version, 9);
    expect(controller.reconnecting, isTrue);
    backend.stream.add(room(version: 9, phase: RoomPhase.vote));
    await settle();
    expect(controller.reconnecting, isFalse);
    expect(backend.watches, 1, reason: 'the live listener is reused');
  });

  test('a brief cached update is not treated as a disconnect', () async {
    await controller.create('Sam');
    backend.stream.add(room(stale: true));
    backend.stream.add(room(version: 2));
    await settle();
    expect(controller.reconnecting, isFalse);
    expect(backend.fetches, 0);
  });

  test('a listener that never delivers anything counts as down', () async {
    backend.silentListener = true;
    await controller.create('Sam');
    expect(controller.reconnecting, isFalse, reason: 'it may only be slow');
    backend.serverRoom = room(version: 5, notice: 'player_left');
    await until(() => controller.reconnecting);
    await until(() => controller.room!.version == 5);
    // Still silent, so it keeps asking until live updates work again.
    backend.serverRoom = room(version: 6);
    await until(() => controller.room!.version == 6);
    expect(controller.reconnecting, isTrue);
    backend.stream.add(room(version: 7));
    await until(() => !controller.reconnecting);
    expect(controller.room!.version, 7);
  });

  test('a failed listener is replaced; losing access ends the room', () async {
    await controller.create('Sam');
    backend.stream.addError(removed);
    await settle();
    expect(backend.watches, 2);
    expect(controller.room, isNotNull);
    backend.fetchErrors.add(removed);
    backend.stream.addError(removed);
    await settle();
    expect(controller.room, isNull);
    expect(controller.endedReason, 'not_a_member');
    expect(store.roomId, isNull);
  });

  group('resume', () {
    setUp(() {
      store.roomId = 'room-1';
      backend.identity = const AuthIdentity(
        userId: 'me',
        kind: AccountKind.guest,
      );
    });
    test('returns to the last room', () async {
      await controller.resume();
      expect(controller.room!.roomId, 'room-1');
    });
    test('forgets a room that is gone', () async {
      backend.fetchErrors.add(removed);
      await controller.resume();
      expect(controller.room, isNull);
      expect(store.roomId, isNull);
      expect(controller.failure, isNull);
    });
    test('keeps the room when offline, to try again', () async {
      backend.fetchErrors.add(unreachable);
      await controller.resume();
      expect(controller.canResume, isTrue);
      expect(store.roomId, 'room-1');
      await controller.resume();
      expect(controller.room, isNotNull);
    });
    test('never creates an account by itself', () async {
      backend.identity = null;
      await controller.resume();
      expect(backend.identity, isNull);
    });
  });

  test('reporting hides the entry on this device only', () async {
    backend.serverRoom = room(phase: RoomPhase.vote);
    await controller.create('Sam');
    final entry = controller.room!.round!.entries.last;
    await controller.reportEntry(entry, ReportReason.hate);
    expect(backend.reports.single.roundId, 'g1-r1');
    expect(controller.isHidden(entry.entryId), isTrue);
    controller.showHidden(entry.entryId);
    expect(controller.isHidden(entry.entryId), isFalse);
  });

  test('deleting online data clears identity and room', () async {
    await controller.create('Sam');
    expect(await controller.deleteOnlineData(), isTrue);
    expect(backend.identity, isNull);
    expect(store.roomId, isNull);
  });
}
