import 'dart:async';

import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_failures.dart';
import 'firebase_room_codec.dart';

class FirebaseAuthenticationGateway implements AuthenticationGateway {
  FirebaseAuthenticationGateway(this._auth, this._functions);
  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  static AuthIdentity? _identity(User? user) => user == null
      ? null
      : AuthIdentity(
          userId: user.uid,
          kind: user.isAnonymous ? AccountKind.guest : AccountKind.registered,
        );

  @override
  Stream<AuthIdentity?> get identityChanges =>
      _auth.userChanges().map(_identity);

  @override
  Future<AuthIdentity?> restoreSession() => guardFirebase(
    // The first event arrives once the SDK has read its stored session.
    () async => _identity(await _auth.authStateChanges().first),
  );

  @override
  Future<AuthIdentity> continueAsGuest() => guardFirebase(() async {
    final existing = _auth.currentUser;
    if (existing != null) return _identity(existing)!;
    return _identity((await _auth.signInAnonymously()).user)!;
  });

  @override
  Future<AuthIdentity> register(RegistrationRequest request) =>
      guardFirebase(() async {
        final user = _auth.currentUser;
        if (user != null && !user.isAnonymous) {
          throw const BackendFailure(
            BackendFailureKind.rejected,
            reason: 'already_registered',
          );
        }
        if (user == null) {
          final created = await _auth.createUserWithEmailAndPassword(
            email: request.email,
            password: request.password,
          );
          return _identity(created.user)!;
        }
        final linked = await user.linkWithCredential(
          EmailAuthProvider.credential(
            email: request.email,
            password: request.password,
          ),
        );
        return _identity(linked.user)!;
      });

  @override
  Future<AuthIdentity> signIn(RegistrationRequest request) => guardFirebase(
    () async => _identity(
      (await _auth.signInWithEmailAndPassword(
        email: request.email,
        password: request.password,
      )).user,
    )!,
  );

  @override
  Future<void> requestRecovery(String email) => guardFirebase(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      // Do not reveal whether an account exists.
      if (error.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> signOut() => guardFirebase(_auth.signOut);

  @override
  Future<void> deleteAccount() => guardFirebase(() async {
    await _functions.httpsCallable('deleteAccount').call<Object?>({});
    await _auth.signOut();
  });
}

class FirebaseMultiplayerGateway implements MultiplayerGateway {
  FirebaseMultiplayerGateway(
    this._auth,
    this._firestore,
    this._functions, {
    this.heartbeat = const Duration(seconds: 30),
  });
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final Duration heartbeat;
  static const _presenceRetry = Duration(seconds: 1);

  /// The server refuses beats closer than 10 seconds to the last one.
  static const _beatRetry = Duration(seconds: 5);

  Future<Map<Object?, Object?>> _call(String name, Map<String, Object?> data) =>
      guardFirebase(() async {
        final callable = _functions.httpsCallable(
          name,
          options: HttpsCallableOptions(timeout: const Duration(seconds: 15)),
        );
        return (await callable.call<Object?>(data)).data!
            as Map<Object?, Object?>;
      });

  RoomSnapshot _room(Map<Object?, Object?> data) {
    if (data['left'] == true) {
      throw const BackendFailure(
        BackendFailureKind.forbidden,
        reason: 'not_a_member',
      );
    }
    return decodeRoom(data);
  }

  @override
  Future<RoomSnapshot> createRoom({
    required String alias,
    String? idempotencyKey,
  }) async => _room(
    await _call('createRoom', {
      'alias': alias,
      'idempotencyKey': idempotencyKey ?? newIdempotencyKey(),
    }),
  );

  @override
  Future<RoomSnapshot> joinRoom({
    required RoomCode code,
    required String alias,
    String? idempotencyKey,
  }) async => _room(
    await _call('joinRoom', {
      'code': code.value,
      'alias': alias,
      'idempotencyKey': idempotencyKey ?? newIdempotencyKey(),
    }),
  );

  @override
  Future<RoomSnapshot> fetchRoom(String roomId) async =>
      _room(await _call('getRoomSnapshot', {'roomId': roomId}));

  @override
  Future<bool> commandCommitted(String idempotencyKey) async =>
      (await _call('getCommandStatus', {
        'idempotencyKey': idempotencyKey,
      }))['committed'] ==
      true;

  Future<Map<Object?, Object?>> _send(String roomId, RoomCommand command) =>
      _call('applyRoomCommand', {
        'roomId': roomId,
        'idempotencyKey': command.idempotencyKey,
        'expectedVersion': command.expectedVersion,
        'type': switch (command.type) {
          RoomCommandType.submit => RoomCommandType.submitAnswer.name,
          RoomCommandType.vote => RoomCommandType.castVote.name,
          RoomCommandType.endRound => RoomCommandType.startRound.name,
          final type => type.name,
        },
        'value': command.value,
      });

  @override
  Future<RoomSnapshot> sendCommand(String roomId, RoomCommand command) async =>
      _room(await _send(roomId, command));

  @override
  Future<void> leaveRoom(String roomId) async {
    // Leaving is always valid, so a version conflict only means trying again.
    for (var attempt = 0; ; attempt++) {
      try {
        final room = await fetchRoom(roomId);
        await _send(
          roomId,
          RoomCommand(
            idempotencyKey: newIdempotencyKey(),
            expectedVersion: room.version,
            type: RoomCommandType.leave,
          ),
        );
        return;
      } on BackendFailure catch (failure) {
        if (failure.kind == BackendFailureKind.forbidden)
          return; // Already out.
        if (failure.kind != BackendFailureKind.conflict || attempt == 7) {
          rethrow;
        }
      }
    }
  }

  @override
  Stream<RoomSnapshot> watchRoom(String roomId) {
    late final StreamController<RoomSnapshot> controller;
    final view = _firestore.collection('roomViews').doc(roomId);
    final presence = view.collection('presence');
    StreamSubscription<Object?>? viewSubscription;
    StreamSubscription<Object?>? presenceSubscription;
    Timer? beatTimer;
    Timer? listenTimer;
    var closed = false;
    DocumentSnapshot<Map<String, dynamic>>? latest;
    Set<String>? connected;

    void emit() {
      final data = latest?.data();
      if (data == null || closed) return;
      controller.add(
        decodeRoom(
          data,
          connected: connected,
          isStale: latest!.metadata.isFromCache,
        ),
      );
    }

    // Presence is only a hint, so its errors are retried rather than reported.
    Future<void> beat() async {
      var next = heartbeat;
      try {
        await presence.doc(_auth.currentUser?.uid).set({
          'lastSeen': FieldValue.serverTimestamp(),
        });
      } on Object {
        next = _beatRetry;
      }
      if (!closed) beatTimer = Timer(next, beat);
    }

    void listenToPresence() {
      presenceSubscription = presence.snapshots().listen(
        (snapshot) {
          connected = connectedPlayers({
            for (final doc in snapshot.docs)
              doc.id: (doc.data()['lastSeen'] as Timestamp?)?.toDate(),
          });
          emit();
        },
        onError: (Object _) {
          if (!closed) listenTimer = Timer(_presenceRetry, listenToPresence);
        },
        cancelOnError: true,
      );
    }

    controller = StreamController<RoomSnapshot>(
      onListen: () {
        viewSubscription = view
            .snapshots(includeMetadataChanges: true)
            .listen(
              (snapshot) {
                latest = snapshot;
                emit();
              },
              onError: (Object error) {
                if (!closed) controller.addError(failureFrom(error));
              },
            );
        listenToPresence();
        unawaited(beat());
      },
      onCancel: () async {
        closed = true;
        beatTimer?.cancel();
        listenTimer?.cancel();
        await viewSubscription?.cancel();
        await presenceSubscription?.cancel();
      },
    );
    return controller.stream;
  }
}

class FirebaseUserSafetyGateway implements UserSafetyGateway {
  FirebaseUserSafetyGateway(this._functions);
  final FirebaseFunctions _functions;

  Future<Object?> _call(String name, Map<String, Object?> data) =>
      guardFirebase(
        () async =>
            (await _functions.httpsCallable(name).call<Object?>(data)).data,
      );

  @override
  Future<String> reportContent(ContentReportRequest request) async {
    final result = await _call('submitReport', {
      'roomId': request.roomId,
      'roundId': request.roundId,
      'contentId': request.contentId,
      'reason': request.reason.name,
    });
    return (result! as Map)['reportId'] as String;
  }

  @override
  Future<void> blockUser(String userId) =>
      _call('blockPlayer', {'targetUid': userId});

  @override
  Future<void> unblockUser(String userId) =>
      _call('unblockPlayer', {'targetUid': userId});
}
