import 'package:flutter_test/flutter_test.dart';
import 'package:bopbop/features/backend/backend_contracts.dart';

void main() {
  group('backend contract models (local validation only)', () {
    test('normalizes valid room codes and rejects ambiguous/invalid codes', () {
      expect(RoomCode(' abcd23 ').value, 'ABCD23');
      expect(() => RoomCode('ABC123'), throwsArgumentError); // excludes 1
      expect(() => RoomCode('short'), throwsArgumentError);
      expect(RoomCode('ABCDEF'), equals(RoomCode('abcdef')));
    });

    test(
      'room snapshot requires a unique bounded roster and a host member',
      () {
        final members = [
          const RoomMember(
            userId: 'host',
            alias: 'Host',
            role: RoomRole.host,
            ready: true,
            connected: true,
          ),
          const RoomMember(
            userId: 'guest',
            alias: 'Guest',
            role: RoomRole.player,
            ready: false,
            connected: true,
          ),
        ];
        final room = RoomSnapshot(
          roomId: 'room-1',
          code: RoomCode('ABC234'),
          version: 0,
          status: RoomStatus.lobby,
          hostUserId: 'host',
          members: members,
        );
        expect(room.members, hasLength(2));
        expect(() => room.members.add(members.first), throwsUnsupportedError);
        expect(
          () => RoomSnapshot(
            roomId: 'room-2',
            code: RoomCode('DEF234'),
            version: 0,
            status: RoomStatus.lobby,
            hostUserId: 'missing',
            members: members,
          ),
          throwsArgumentError,
        );
        expect(
          () => RoomSnapshot(
            roomId: 'room-2',
            code: RoomCode('DEF234'),
            version: 0,
            status: RoomStatus.lobby,
            hostUserId: 'host',
            members: [members.first, members.first],
          ),
          throwsArgumentError,
        );
      },
    );

    test('room command carries idempotency key and optimistic version', () {
      const command = RoomCommand(
        idempotencyKey: 'request-unique-1',
        expectedVersion: 12,
        type: RoomCommandType.vote,
        value: 'submission-opaque',
      );
      expect(command.expectedVersion, 12);
      expect(command.type, RoomCommandType.vote);
    });
  });
}
