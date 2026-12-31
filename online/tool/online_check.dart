// EMULATOR: end-to-end check of the Flutter adapters using the real Firebase
// SDK, several independent clients and the real room controller. Started by
// run.mjs; it reports through the browser console.
import 'dart:async';
import 'dart:math';

import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop_online/firebase/firebase_backend.dart';
import 'package:bopbop/features/online/online_room_controller.dart';
import 'package:bopbop/features/online/online_services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _config = FirebaseBackendConfig.fromEnvironment()!;

class _Memory implements OnlineSessionStore {
  String? _id;
  @override
  Future<String?> lastRoomId() async => _id;
  @override
  Future<void> setLastRoomId(String? roomId) async => _id = roomId;
}

/// Performs commands for real, then can lose the response, as a dropped
/// connection does.
class _LossyRooms implements MultiplayerGateway {
  _LossyRooms(this._inner);
  final MultiplayerGateway _inner;
  bool loseNextResponse = false;
  bool loseNextRequest = false;
  int sent = 0;

  @override
  Future<RoomSnapshot> sendCommand(String roomId, RoomCommand command) async {
    sent++;
    const lost = BackendFailure(BackendFailureKind.unreachable);
    if (loseNextRequest) {
      loseNextRequest = false;
      throw lost;
    }
    final result = await _inner.sendCommand(roomId, command);
    if (loseNextResponse) {
      loseNextResponse = false;
      throw lost;
    }
    return result;
  }

  @override
  Future<RoomSnapshot> createRoom({
    required String alias,
    String? idempotencyKey,
  }) => _inner.createRoom(alias: alias, idempotencyKey: idempotencyKey);
  @override
  Future<RoomSnapshot> joinRoom({
    required RoomCode code,
    required String alias,
    String? idempotencyKey,
  }) =>
      _inner.joinRoom(code: code, alias: alias, idempotencyKey: idempotencyKey);
  @override
  Future<RoomSnapshot> fetchRoom(String roomId) => _inner.fetchRoom(roomId);
  @override
  Future<bool> commandCommitted(String key) => _inner.commandCommitted(key);
  @override
  Stream<RoomSnapshot> watchRoom(String roomId) => _inner.watchRoom(roomId);
  @override
  Future<void> leaveRoom(String roomId) => _inner.leaveRoom(roomId);
}

class _Client {
  _Client(this.name, this.services, this.rooms)
    : controller = OnlineRoomController(
        services: services,
        sessionStore: _Memory(),
        retryDelay: const Duration(milliseconds: 300),
      );
  final String name;
  final OnlineServices services;
  final _LossyRooms rooms;
  final OnlineRoomController controller;

  static Future<_Client> start(String name) async {
    final real = await connectFirebase(_config, appName: name);
    final lossy = _LossyRooms(real.rooms);
    return _Client(
      name,
      OnlineServices(auth: real.auth, rooms: lossy, safety: real.safety),
      lossy,
    );
  }

  FirebaseFirestore get firestore =>
      FirebaseFirestore.instanceFor(app: Firebase.app(name));
  RoomSnapshot get room => controller.room!;

  Future<void> must(RoomCommandType type, [String? value]) async {
    final ok = await controller.send(type, value: value);
    expect(ok, '$name ${type.name}: ${controller.failure}');
  }

  Future<void> until(
    String what,
    bool Function(OnlineRoomController c) test, [
    int seconds = 12,
  ]) async {
    final deadline = DateTime.now().add(Duration(seconds: seconds));
    while (!test(controller)) {
      if (DateTime.now().isAfter(deadline)) {
        final now = controller.room;
        throw StateError(
          '$name never saw: $what; v${now?.version} ${now?.phase.name} '
          'reconnecting=${controller.reconnecting} '
          '${now?.members.map((m) => '${m.alias} ready=${m.ready} connected=${m.connected}')}',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  }
}

void expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}

var _failed = 0;
Future<void> check(String name, Future<void> Function() body) async {
  final watch = Stopwatch()..start();
  try {
    await body().timeout(const Duration(seconds: 30));
    debugPrint('CHECK PASS $name (${watch.elapsedMilliseconds} ms)');
  } on Object catch (error) {
    _failed++;
    debugPrint('CHECK FAIL $name: $error');
  }
}

Future<List<_Client>> _lobby(List<_Client> clients) async {
  await clients.first.controller.create(clients.first.name);
  final code = clients.first.room.code;
  await Future.wait([
    for (final client in clients.skip(1))
      client.controller.join(code, client.name),
  ]);
  // All at once: conflicts are expected and must settle.
  await Future.wait([
    for (final client in clients.skip(1))
      client.must(RoomCommandType.setReady, 'true'),
  ]);
  return clients;
}

Future<void> _everyone(
  List<_Client> clients,
  String what,
  bool Function(OnlineRoomController c) test,
) => Future.wait([for (final c in clients) c.until(what, test)]);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final preferences = SharedPreferencesAsync();
  final store = PreferencesOnlineSessionStore(preferences: preferences);
  final expected = await preferences.getString('expected_user');

  if (expected != null) {
    // Second page load: only what the SDK and the app stored is left.
    await check(
      'restart restores the session and returns to the room',
      () async {
        final services = await connectFirebase(_config, appName: 'restart');
        final controller = OnlineRoomController(
          services: services,
          sessionStore: store,
        );
        await controller.resume();
        expect(controller.userId == expected, 'identity changed');
        expect(
          controller.room?.status == RoomStatus.lobby,
          'room not restored',
        );
        await controller.leave();
        expect(await store.lastRoomId() == null, 'left room still remembered');
      },
    );
    debugPrint('CHECK DONE $_failed');
    return;
  }

  final clients = await Future.wait([
    for (final name in ['Ann', 'Ben', 'Cat']) _Client.start(name),
  ]);
  final [ann, ben, cat] = clients;

  await check('three guests join and see each other live', () async {
    await _lobby(clients);
    await _everyone(
      clients,
      '3 ready, connected members',
      (c) =>
          c.room!.members.length == 3 &&
          c.room!.members.every((m) => m.ready && m.connected),
    );
    expect(clients.map((c) => c.controller.userId).toSet().length == 3, 'ids');
  });

  await check('full game with simultaneous answers and votes', () async {
    await ann.must(RoomCommandType.selectGame, 'wrongos');
    await ann.must(RoomCommandType.start);
    for (var round = 1; round <= 3; round++) {
      await _everyone(
        clients,
        'round $round',
        (c) =>
            c.room!.round?.number == round && c.room!.phase == RoomPhase.answer,
      );
      await Future.wait([
        for (final c in clients)
          c.must(RoomCommandType.submitAnswer, '${c.name} $round'),
      ]);
      await _everyone(
        clients,
        'voting',
        (c) => c.room!.phase == RoomPhase.vote,
      );
      for (final c in clients) {
        // The realtime view has no owner; the controller must know its own.
        final mine = (await c.rooms.fetchRoom(c.room.roomId)).viewerEntryId;
        expect(mine != null, 'own entry unknown');
      }
      final entries = ann.room.round!.entries;
      expect(entries.every((e) => e.authorId == null), 'authors leaked');
      String of(_Client c) =>
          entries.firstWhere((e) => e.text == '${c.name} $round').entryId;
      await Future.wait([
        ann.must(RoomCommandType.castVote, of(ben)),
        ben.must(RoomCommandType.castVote, of(ann)),
        cat.must(RoomCommandType.castVote, of(ben)),
      ]);
      await _everyone(
        clients,
        'result',
        (c) => c.room!.phase == RoomPhase.roundResult,
      );
      await ann.must(RoomCommandType.startRound);
    }
    await _everyone(
      clients,
      'final results',
      (c) => c.room!.phase == RoomPhase.complete,
    );
    for (final c in clients) {
      expect(c.room.scores[ben.controller.userId] == 3, 'scores differ');
      expect(c.room.finalWinnerIds.single == ben.controller.userId, 'winner');
    }
  });

  await check('disconnected client recovers the changes it missed', () async {
    await ben.firestore.disableNetwork();
    await ben.until('reconnecting', (c) => c.reconnecting);
    await ann.must(RoomCommandType.selectGame, 'roastAThing');
    final version = ann.room.version;
    await ben.firestore.enableNetwork();
    await ben.until(
      'missed version',
      (c) => !c.reconnecting && c.room!.version >= version,
    );
    expect(ben.room.game == OnlineGame.roastAThing, 'missed game change');
    expect(ben.room.version == ann.room.version, 'versions differ');
  });

  await check(
    'lost response: the answer counts once and is not resent',
    () async {
      await Future.wait([
        ben.must(RoomCommandType.setReady, 'true'),
        cat.must(RoomCommandType.setReady, 'true'),
      ]);
      await ann.until('ready', (c) => c.room!.members.every((m) => m.ready));
      await ann.must(RoomCommandType.start);
      await cat.until('answering', (c) => c.room!.phase == RoomPhase.answer);
      cat.rooms
        ..sent = 0
        ..loseNextResponse = true;
      final confirmed = await cat.controller.send(
        RoomCommandType.submitAnswer,
        value: 'only once',
      );
      expect(!confirmed, 'must not claim success');
      await cat.until('recovered', (c) => !c.reconnecting);
      expect(cat.controller.failure == null, '${cat.controller.failure}');
      expect(
        cat.room.round!.submittedIds.contains(cat.controller.userId),
        'answer missing',
      );
      expect(cat.rooms.sent == 1, 'sent ${cat.rooms.sent} times');
    },
  );

  await check('lost request: the player is told and can try again', () async {
    ben.rooms.loseNextRequest = true;
    await ben.controller.send(RoomCommandType.submitAnswer, value: 'draft');
    await ben.until('recovered', (c) => !c.reconnecting);
    expect(ben.controller.failure?.reason == 'not_sent', 'not told');
    await ben.must(RoomCommandType.submitAnswer, 'draft');
  });

  await check('reports and blocks go through the adapters', () async {
    await ann.must(RoomCommandType.submitAnswer, 'third');
    await ann.until('voting', (c) => c.room!.phase == RoomPhase.vote);
    final entry = ann.room.round!.entries.firstWhere((e) => e.text == 'draft');
    expect(
      await ann.controller.reportEntry(entry, ReportReason.other),
      'report',
    );
    expect(ann.controller.isHidden(entry.entryId), 'not hidden');
    expect(await ann.controller.block(cat.controller.userId!), 'block');
  });

  await check('a removed player is told and loses access', () async {
    await ann.must(RoomCommandType.removeMember, cat.controller.userId);
    await cat.until('removed', (c) => c.room == null);
    expect(cat.controller.endedReason == 'not_a_member', 'reason');
    await ben.until('game goes on', (c) => c.room!.members.length == 2);
    expect(ben.room.phase == RoomPhase.vote, 'the game must go on');
    expect(ben.room.notice == 'player_left', 'notice');
  });

  await check('linking an email keeps the identity; collisions fail', () async {
    final guestId = cat.controller.userId!;
    final random = Random();
    final account = RegistrationRequest(
      email: 'p${random.nextInt(1 << 31)}@example.test',
      password: 'emulator-${random.nextInt(1 << 31)}',
    );
    final linked = await cat.services.auth.register(account);
    expect(linked.userId == guestId, 'linking changed the identity');
    expect(linked.kind == AccountKind.registered, 'still a guest');
    try {
      await ben.services.auth.register(account);
      throw StateError('collision was accepted');
    } on BackendFailure catch (failure) {
      expect(failure.kind == BackendFailureKind.rejected, '$failure');
    }
    final benNow = await ben.services.auth.restoreSession();
    expect(benNow!.userId == ben.controller.userId, 'collision lost the guest');
    await cat.services.auth.signOut();
    expect(await cat.services.auth.restoreSession() == null, 'still signed in');
    final back = await cat.services.auth.signIn(account);
    expect(back.userId == guestId, 'recovered another identity');
  });

  await check('deleting the host account closes the room live', () async {
    expect(
      await ann.controller.deleteOnlineData(),
      '${ann.controller.failure}',
    );
    await ben.until('closed', (c) => c.room?.status == RoomStatus.closed);
    expect(await ann.services.auth.restoreSession() == null, 'still signed in');
  });

  await check('prepare restart', () async {
    final services = await connectFirebase(_config, appName: 'restart');
    final controller = OnlineRoomController(
      services: services,
      sessionStore: store,
    );
    await controller.create('Returner');
    await preferences.setString('expected_user', controller.userId!);
  });
  debugPrint('CHECK RELOAD $_failed');
}
