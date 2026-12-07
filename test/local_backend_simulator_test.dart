import 'package:flutter_test/flutter_test.dart';
import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop/features/backend/testing/local_backend_simulator.dart';

void main() {
  late LocalBackendSimulator backend;

  setUp(() => backend = LocalBackendSimulator());
  tearDown(() => backend.dispose());

  test(
    'auth state covers guest, linked registration, logout and recovery',
    () async {
      final observed = <AuthIdentity?>[];
      final authSubscription = backend.identityChanges.listen(observed.add);
      await Future<void>.delayed(Duration.zero);
      final guest = await backend.continueAsGuest();
      expect(guest.kind, AccountKind.guest);
      final linked = await backend.register(
        const RegistrationRequest(
          email: 'user@example.test',
          password: 'not-a-real-secret',
        ),
      );
      expect(linked.kind, AccountKind.registered);
      expect(linked.userId, guest.userId);
      await backend.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(
        observed.map((identity) => identity?.kind),
        containsAll([null, AccountKind.guest, AccountKind.registered, null]),
      );
      await authSubscription.cancel();
      expect(() => backend.createRoom(alias: 'Host'), throwsStateError);
      await backend.requestRecovery('missing@example.test');
    },
  );

  test(
    'creates a room and joins with a valid code; rejects invalid codes',
    () async {
      await backend.continueAsGuest();
      final room = await backend.createRoom(alias: 'Host');
      expect(room.members, hasLength(1));
      expect(room.code.value, hasLength(6));
      await backend.signOut();
      await backend.continueAsGuest();
      final joined = await backend.joinRoom(code: room.code, alias: 'Guest');
      expect(joined.members, hasLength(2));
      expect(
        () => backend.joinRoom(code: RoomCode('ZZZZZZ'), alias: 'Other'),
        throwsStateError,
      );
      expect(() => RoomCode('bad!'), throwsArgumentError);
    },
  );

  test(
    'rejects nonmember read, host-only actions and stale room versions',
    () async {
      await backend.continueAsGuest();
      final room = await backend.createRoom(alias: 'Host');
      await backend.continueAsGuest();
      expect(() => backend.watchRoom(room.roomId).first, throwsStateError);
      final guestRoom = await backend.joinRoom(code: room.code, alias: 'Guest');
      await expectLater(
        backend.sendCommand(
          room.roomId,
          RoomCommand(
            idempotencyKey: 'select-as-player',
            expectedVersion: guestRoom.version,
            type: RoomCommandType.selectGame,
            value: OnlineGame.wrongos.name,
          ),
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'host_required',
          ),
        ),
      );
      await expectLater(
        backend.sendCommand(
          room.roomId,
          RoomCommand(
            idempotencyKey: 'stale',
            expectedVersion: guestRoom.version - 1,
            type: RoomCommandType.setReady,
            value: 'true',
          ),
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            startsWith('version_conflict'),
          ),
        ),
      );
    },
  );

  test(
    'room events synchronize and reconnect returns fresh membership snapshot',
    () async {
      await backend.continueAsGuest();
      final room = await backend.createRoom(alias: 'Host');
      final versions = <int>[];
      final subscription = backend
          .watchRoom(room.roomId)
          .listen((snapshot) => versions.add(snapshot.version));
      await Future<void>.delayed(Duration.zero);
      final disconnected = await backend.simulateConnection(room.roomId, false);
      expect(disconnected.members.single.connected, isFalse);
      final reconnected = await backend.simulateConnection(room.roomId, true);
      expect(reconnected.members.single.connected, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(versions, containsAll([0, 1, 2]));
      expect(
        (await backend.watchRoom(room.roomId).first).members.single.connected,
        isTrue,
      );
      await subscription.cancel();
    },
  );

  test('commands are idempotent and reports require room membership', () async {
    await backend.continueAsGuest();
    final room = await backend.createRoom(alias: 'Host');
    final command = RoomCommand(
      idempotencyKey: 'ready-once',
      expectedVersion: room.version,
      type: RoomCommandType.setReady,
      value: 'true',
    );
    final first = await backend.sendCommand(room.roomId, command);
    final duplicate = await backend.sendCommand(room.roomId, command);
    expect(first.version, duplicate.version);
    await expectLater(
      backend.sendCommand(
        room.roomId,
        const RoomCommand(
          idempotencyKey: 'ready-once',
          expectedVersion: 0,
          type: RoomCommandType.selectGame,
          value: 'wrongos',
        ),
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'idempotency_key_reused',
        ),
      ),
    );
    final reportId = await backend.reportContent(
      ContentReportRequest(
        roomId: room.roomId,
        roundId: 'round-1',
        contentId: 'entry-1',
        reason: ReportReason.other,
      ),
    );
    expect(reportId, 'local-report-1');
    await backend.signOut();
    expect(
      () => backend.reportContent(
        ContentReportRequest(
          roomId: room.roomId,
          roundId: 'round-1',
          contentId: 'entry-2',
          reason: ReportReason.hate,
        ),
      ),
      throwsStateError,
    );
  });

  test(
    'concurrent commands against the same version cannot both commit',
    () async {
      await backend.continueAsGuest();
      final room = await backend.createRoom(alias: 'Host');
      Future<Object> capture(Future<RoomSnapshot> future) async {
        try {
          return await future;
        } on Object catch (error) {
          return error;
        }
      }

      final results = await Future.wait<Object>([
        capture(
          backend.sendCommand(
            room.roomId,
            RoomCommand(
              idempotencyKey: 'race-ready',
              expectedVersion: room.version,
              type: RoomCommandType.setReady,
              value: 'true',
            ),
          ),
        ),
        capture(
          backend.sendCommand(
            room.roomId,
            RoomCommand(
              idempotencyKey: 'race-game',
              expectedVersion: room.version,
              type: RoomCommandType.selectGame,
              value: OnlineGame.wrongos.name,
            ),
          ),
        ),
      ]);
      expect(results.whereType<RoomSnapshot>(), hasLength(1));
      expect(results.whereType<StateError>(), hasLength(1));
      expect((await backend.watchRoom(room.roomId).first).version, 1);
    },
  );

  test(
    'host leaving closes the room and preserves a valid final snapshot',
    () async {
      await backend.continueAsGuest();
      final room = await backend.createRoom(alias: 'Host');
      await backend.leaveRoom(room.roomId);
      expect(
        (await backend.watchRoom(room.roomId).first).status,
        RoomStatus.closed,
      );
    },
  );

  test('validates ready payloads and host-only room closure', () async {
    await backend.continueAsGuest();
    final room = await backend.createRoom(alias: 'Host');
    final host = room.members.single.userId;
    await backend.continueAsGuest();
    final member = await backend.joinRoom(code: room.code, alias: 'Member');
    await expectLater(
      backend.sendCommand(
        room.roomId,
        RoomCommand(
          idempotencyKey: 'bad-ready',
          expectedVersion: member.version,
          type: RoomCommandType.setReady,
          value: 'yes',
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      backend.sendCommand(
        room.roomId,
        RoomCommand(
          idempotencyKey: 'member-close',
          expectedVersion: member.version,
          type: RoomCommandType.closeRoom,
        ),
      ),
      throwsA(isA<StateError>()),
    );
    await backend.signOut();
    await backend.continueAsGuest();
    final hostRoom = await backend.joinRoom(code: room.code, alias: 'Other');
    // This is a different simulated identity; host authority remains bound to
    // the original identity and cannot be recovered by claiming its alias.
    expect(hostRoom.members.firstWhere((m) => m.role == RoomRole.host).userId, host);
  });
}
