import 'dart:convert';
import 'dart:io';

import 'package:bopbop/features/backend/authoritative_game_engine.dart';
import 'package:bopbop/features/games/content_safety.dart';
import 'package:bopbop/features/games/game_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps the server's JavaScript rules equal to the Dart engine.
///
/// This test records games played on [AuthoritativeGameEngine] and compares
/// them with the committed fixture; `functions/test/parity.test.js` replays the
/// same fixture against the server. After an intended rule change, refresh it:
/// `flutter test test/backend_parity_test.dart --dart-define=UPDATE_PARITY=true`
const _fixture = 'backend/firebase/functions/test/fixtures/engine_parity.json';
const _update = bool.fromEnvironment('UPDATE_PARITY');

const _online = [GameKind.judgeALot, GameKind.wrongos, GameKind.roastAThing];

const _texts = [
  'Moon cheese',
  '  padded answer  ',
  '',
  '   ',
  'kill them',
  'I will hurt you',
  'you are an idiot',
  'your sock is stupid',
  'write to me@example.com',
  'call 0300 1234567 now',
  '12 Long Garden Street',
  'connect to 192.168.0.1',
  'sh1t happens',
  'f u c k',
  'grape juice',
  'Scunthorpe United',
  'spicy noodles',
  'a rapid drape',
  'this picture of my therapist',
  'it was a bit chilly at the picnic',
  'this rap is terrible',
  'the trap is the sandwich',
  'the rapist',
  'b i t c h',
  'son of a b1tch',
  'finish it or push it',
  'hop or not, candy ketchup',
  'that is suspicious',
  's h i t',
  'bullsh it',
  'r a p e',
  'fu cker',
  'skill him up',
  'a penguin with a canoe 🐧',
  'ein süßer Käse',
];

void main() {
  test('server parity fixture matches the Dart engine', () {
    final recorded = {
      'prompts': {for (final game in _online) game.name: _prompts(game)},
      'safety': [
        for (final text in [..._texts, 'x' * 140, 'x' * 141])
          {
            'text': text,
            'accepted': ContentSafetyService.validate(text).accepted,
          },
      ],
      'games': [
        for (final game in _online)
          for (var seed = 1; seed <= 14; seed++) _play(game, seed),
      ],
    };
    final file = File(_fixture);
    if (_update) {
      file.writeAsStringSync('${jsonEncode(recorded)}\n');
    }
    expect(
      jsonDecode(file.readAsStringSync()),
      jsonDecode(jsonEncode(recorded)),
    );
  });
}

List<String> _prompts(GameKind kind) {
  final session = GameSession.create(kind, ['A', 'B']);
  final prompts = <String>[];
  for (var round = 0; round < session.roundCount; round++) {
    session.roundIndex = round;
    prompts.add(session.prompt.text);
  }
  return prompts;
}

Map<String, Object?> _play(GameKind game, int seed) {
  var state = seed * 7919 + game.index * 104729;
  int next(int bound) {
    state = (state * 48271) % 2147483647;
    return state % bound;
  }

  final count = 2 + (seed - 1) % 7;
  final engine = AuthoritativeGameEngine.create(
    game: game,
    players: [
      for (var i = 0; i < count; i++)
        AuthoritativePlayer(userId: 'p$i', alias: 'Player $i'),
    ],
    hostUserId: 'p0',
  );
  final steps = <Map<String, Object?>>[];
  var key = 0;

  void attempt(String type, int actor, [Object? value]) {
    final before = engine.snapshot;
    var ok = true;
    try {
      final id = 'k${key++}';
      final v = before.version;
      final uid = 'p$actor';
      switch (type) {
        case 'submitAnswer':
          engine.submit(
            actorUserId: uid,
            expectedVersion: v,
            idempotencyKey: id,
            text: value! as String,
          );
        case 'castVote':
          engine.vote(
            actorUserId: uid,
            expectedVersion: v,
            idempotencyKey: id,
            targetUserId: 'p$value',
          );
        case 'judgeDecision':
          engine.chooseJudgeWinner(
            actorUserId: uid,
            expectedVersion: v,
            idempotencyKey: id,
            targetUserId: 'p$value',
          );
        case 'startRound':
          engine.endRound(
            actorUserId: uid,
            expectedVersion: v,
            idempotencyKey: id,
          );
      }
    } on Object {
      ok = false;
    }
    steps.add({
      'type': type,
      'actor': actor,
      'value': value,
      'ok': ok,
      'phase': engine.snapshot.stage.name,
      'scores': engine.snapshot.scores,
    });
  }

  List<int> order() {
    final list = List<int>.generate(count, (i) => i);
    for (var i = list.length - 1; i > 0; i--) {
      final j = next(i + 1);
      final swap = list[i];
      list[i] = list[j];
      list[j] = swap;
    }
    return list;
  }

  while (engine.snapshot.stage != GameStage.complete) {
    final submitters = order();
    attempt('castVote', submitters.first, submitters.last); // Too early.
    for (final actor in submitters) {
      attempt('submitAnswer', actor, 'answer $actor');
      if (next(4) == 0) attempt('submitAnswer', actor, 'again');
    }
    for (final actor in order()) {
      if (next(3) == 0) attempt('castVote', actor, actor); // Self-vote.
      attempt('castVote', actor, (actor + 1 + next(count - 1)) % count);
      if (next(4) == 0) attempt('castVote', actor, (actor + 1) % count);
    }
    if (engine.snapshot.stage == GameStage.judgeDecision) {
      final judge = (engine.snapshot.roundNumber - 1) % count;
      attempt('judgeDecision', (judge + 1) % count, 0); // Not the judge.
      for (final candidate in order()) {
        if (engine.snapshot.stage != GameStage.judgeDecision) break;
        attempt('judgeDecision', judge, candidate);
      }
    }
    attempt('startRound', 0);
  }
  return {'game': game.name, 'players': count, 'steps': steps};
}
