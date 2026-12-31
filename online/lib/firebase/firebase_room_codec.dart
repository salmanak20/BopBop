import 'package:bopbop/features/backend/backend_contracts.dart';

/// Decodes the server's room view (`publicView` in functions/src/room.js).
/// [connected] is null when presence is not known yet.
RoomSnapshot decodeRoom(
  Map<Object?, Object?> data, {
  Set<String>? connected,
  bool isStale = false,
}) {
  final hostId = data['hostUid']! as String;
  final round = data['round'] as Map<Object?, Object?>?;
  return RoomSnapshot(
    roomId: data['roomId']! as String,
    code: RoomCode(data['code']! as String),
    version: (data['version']! as num).toInt(),
    status: RoomStatus.values.byName(data['status']! as String),
    phase: RoomPhase.values.byName(data['phase']! as String),
    hostUserId: hostId,
    game: switch (data['gameId']) {
      final String id => OnlineGame.values.byName(id),
      _ => null,
    },
    members: [
      for (final member
          in (data['members']! as List).cast<Map<Object?, Object?>>())
        RoomMember(
          userId: member['uid']! as String,
          alias: member['alias']! as String,
          role: member['uid'] == hostId ? RoomRole.host : RoomRole.player,
          ready: member['ready'] == true,
          connected: connected?.contains(member['uid']) ?? true,
        ),
    ],
    round: round == null ? null : _decodeRound(round),
    scores: {
      for (final entry in (data['scores']! as Map).entries)
        entry.key as String: (entry.value as num).toInt(),
    },
    finalWinnerIds: _ids(data['finalWinnerUids']),
    notice: data['notice'] as String?,
    viewerEntryId: data['viewerEntryId'] as String?,
    isStale: isStale,
  );
}

OnlineRound _decodeRound(Map<Object?, Object?> data) => OnlineRound(
  roundId: data['roundId']! as String,
  number: (data['roundNumber']! as num).toInt(),
  count: (data['roundCount']! as num).toInt(),
  prompt: data['prompt']! as String,
  submittedIds: _ids(data['submittedUids']),
  votedIds: _ids(data['votedUids']),
  entries: [
    for (final entry
        in (data['entries']! as List).cast<Map<Object?, Object?>>())
      RoundEntry(
        entryId: entry['entryId']! as String,
        text: entry['text']! as String,
        authorId: entry['authorUid'] as String?,
      ),
  ],
  candidateEntryIds: _ids(data['candidateEntryIds']),
  winnerIds: _ids(data['winnerUids']),
  skippedIds: _ids(data['skippedUids']),
  judgeId: data['judgeUid'] as String?,
);

Set<String> _ids(Object? value) => (value! as List).cast<String>().toSet();

/// Who has sent a heartbeat recently. Times are compared with the newest
/// heartbeat in the room, not this device's clock, which may be wrong. The
/// server uses the same [timeout] before letting the host skip someone.
Set<String> connectedPlayers(
  Map<String, DateTime?> lastSeen, {
  Duration timeout = const Duration(seconds: 75),
}) {
  final times = lastSeen.values.whereType<DateTime>();
  if (times.isEmpty) return lastSeen.keys.toSet();
  final newest = times.reduce((a, b) => a.isAfter(b) ? a : b);
  return {
    for (final MapEntry(:key, :value) in lastSeen.entries)
      // A null time is a heartbeat this device just sent.
      if (value == null || newest.difference(value) < timeout) key,
  };
}
