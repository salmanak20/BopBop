import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop_online/firebase/firebase_backend.dart';
import 'package:bopbop_online/firebase/firebase_failures.dart';
import 'package:bopbop_online/firebase/firebase_room_codec.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

// UNIT: pure parts of the Firebase adapters. The real SDK is exercised by the
// emulator check in tools/online_check.
void main() {
  BackendFailure mapped(String code, [Object? details]) => failureFrom(
    FirebaseFunctionsException(message: code, code: code, details: details),
  );

  test('server refusals keep their reason', () {
    final failure = mapped('failed-precondition', {'reason': 'self_vote'});
    expect(failure.kind, BackendFailureKind.rejected);
    expect(failure.reason, 'self_vote');
    expect(
      mapped('aborted', {'reason': 'version_conflict'}).kind,
      BackendFailureKind.conflict,
    );
    expect(
      mapped('resource-exhausted', {'reason': 'room_full'}).kind,
      BackendFailureKind.rejected,
    );
    expect(
      mapped('resource-exhausted', {'reason': 'rate_limited'}).kind,
      BackendFailureKind.rateLimited,
    );
  });

  test('anything the service did not explain has an unknown outcome', () {
    for (final failure in [
      mapped('internal'),
      mapped('unavailable'),
      mapped('deadline-exceeded'),
      mapped('internal', {'reason': 'internal'}),
      failureFrom(StateError('socket closed')),
    ]) {
      expect(failure.kind, BackendFailureKind.unreachable);
    }
  });

  test('losing read access is reported as not being a member', () {
    final failure = failureFrom(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    expect(failure.reason, 'not_a_member');
  });

  test('presence ignores wrong device clocks', () {
    final server = DateTime.utc(2030);
    expect(
      connectedPlayers({
        'me': null,
        'fresh': server,
        'recent': server.subtract(const Duration(seconds: 60)),
        'gone': server.subtract(const Duration(minutes: 5)),
      }),
      {'me', 'fresh', 'recent'},
    );
  });

  test('decodes a room, treating absent players as disconnected', () {
    final decoded = decodeRoom(
      {
        'roomId': 'r',
        'code': 'ABC234',
        'version': 4,
        'status': 'playing',
        'phase': 'answer',
        'hostUid': 'a',
        'gameId': 'judgeALot',
        'notice': null,
        'members': [
          {'uid': 'a', 'alias': 'A', 'role': 'host', 'ready': true},
          {'uid': 'b', 'alias': 'B', 'role': 'player', 'ready': true},
        ],
        'scores': {'a': 0, 'b': 1},
        'finalWinnerUids': <Object?>[],
        'round': {
          'roundId': 'g1-r2',
          'roundNumber': 2,
          'roundCount': 3,
          'prompt': 'p',
          'submittedUids': ['a'],
          'votedUids': <Object?>[],
          'skippedUids': <Object?>[],
          'entries': <Object?>[],
          'judgeUid': 'b',
          'candidateEntryIds': <Object?>[],
          'winnerUids': <Object?>[],
        },
      },
      connected: {'a'},
    );
    expect(decoded.phase, RoomPhase.answer);
    expect(decoded.members.last.connected, isFalse);
    expect(decoded.round!.judgeId, 'b');
    expect(decoded.scores['b'], 1);
  });

  test('without build configuration there is no backend', () {
    expect(FirebaseBackendConfig.fromEnvironment(), isNull);
  });
}
