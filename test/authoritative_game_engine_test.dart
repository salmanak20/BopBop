import 'package:flutter_test/flutter_test.dart';
import 'package:bopbop/features/backend/authoritative_game_engine.dart';
import 'package:bopbop/features/games/game_session.dart';

void main() {
  AuthoritativeGameEngine start(GameKind game) =>
      AuthoritativeGameEngine.create(
        game: game,
        players: const [
          AuthoritativePlayer(userId: 'host', alias: 'Host'),
          AuthoritativePlayer(userId: 'p2', alias: 'P2'),
          AuthoritativePlayer(userId: 'p3', alias: 'P3'),
        ],
        hostUserId: 'host',
        rounds: 1,
      );

  test('Wrongos validates actors, duplicate actions, votes and scores', () {
    final engine = start(GameKind.wrongos);
    var state = engine.submit(
      actorUserId: 'host', expectedVersion: 0, idempotencyKey: 's1', text: 'Moon cheese',
    );
    final replay = engine.submit(
      actorUserId: 'host', expectedVersion: 0, idempotencyKey: 's1', text: 'Moon cheese',
    );
    expect(replay.version, state.version);
    expect(() => engine.submit(
      actorUserId: 'outsider', expectedVersion: 1, idempotencyKey: 'bad', text: 'hello',
    ), throwsStateError);
    state = engine.submit(actorUserId: 'p2', expectedVersion: 1, idempotencyKey: 's2', text: 'Tiny sub');
    state = engine.submit(actorUserId: 'p3', expectedVersion: 2, idempotencyKey: 's3', text: 'Sandwich');
    state = engine.vote(actorUserId: 'host', expectedVersion: 3, idempotencyKey: 'v1', targetUserId: 'p2');
    expect(() => engine.vote(actorUserId: 'host', expectedVersion: 4, idempotencyKey: 'v2', targetUserId: 'p2'), throwsStateError);
    state = engine.vote(actorUserId: 'p2', expectedVersion: 4, idempotencyKey: 'v3', targetUserId: 'host');
    state = engine.vote(actorUserId: 'p3', expectedVersion: 5, idempotencyKey: 'v4', targetUserId: 'p2');
    expect(state.stage, GameStage.roundResult);
    expect(state.scores, [0, 1, 0]);
    expect(() => engine.endRound(actorUserId: 'p2', expectedVersion: 6, idempotencyKey: 'end'), throwsStateError);
    state = engine.endRound(actorUserId: 'host', expectedVersion: 6, idempotencyKey: 'end-host');
    expect(state.stage, GameStage.complete);
  });

  test('Judge-a-Lot tie uses the rotating judge and awards one point', () {
    final engine = AuthoritativeGameEngine.create(
      game: GameKind.judgeALot,
      players: const [
        AuthoritativePlayer(userId: 'host', alias: 'Host'),
        AuthoritativePlayer(userId: 'p2', alias: 'P2'),
        AuthoritativePlayer(userId: 'p3', alias: 'P3'),
        AuthoritativePlayer(userId: 'p4', alias: 'P4'),
      ],
      hostUserId: 'host',
      rounds: 1,
    );
    var state = engine.submit(actorUserId: 'host', expectedVersion: 0, idempotencyKey: 'a', text: 'argument a');
    state = engine.submit(actorUserId: 'p2', expectedVersion: 1, idempotencyKey: 'b', text: 'argument b');
    state = engine.submit(actorUserId: 'p3', expectedVersion: 2, idempotencyKey: 'c', text: 'argument c');
    state = engine.submit(actorUserId: 'p4', expectedVersion: 3, idempotencyKey: 'd', text: 'argument d');
    state = engine.vote(actorUserId: 'host', expectedVersion: 4, idempotencyKey: 'e', targetUserId: 'p2');
    state = engine.vote(actorUserId: 'p2', expectedVersion: 5, idempotencyKey: 'f', targetUserId: 'host');
    state = engine.vote(actorUserId: 'p3', expectedVersion: 6, idempotencyKey: 'g', targetUserId: 'host');
    state = engine.vote(actorUserId: 'p4', expectedVersion: 7, idempotencyKey: 'h', targetUserId: 'p2');
    expect(state.stage, GameStage.judgeDecision);
    expect(() => engine.chooseJudgeWinner(actorUserId: 'p2', expectedVersion: 8, idempotencyKey: 'i', targetUserId: 'host'), throwsStateError);
    state = engine.chooseJudgeWinner(actorUserId: 'host', expectedVersion: 8, idempotencyKey: 'j', targetUserId: 'p2');
    expect(state.scores, [0, 1, 0, 0]);
  });

  test('Slang solo quiz awards only authored correct answers', () {
    final engine = AuthoritativeGameEngine.create(
      game: GameKind.slangClash,
      players: const [AuthoritativePlayer(userId: 'host', alias: 'Host')],
      hostUserId: 'host',
      rounds: 1,
    );
    final result = engine.answerSlang(
      actorUserId: 'host', expectedVersion: 0, idempotencyKey: 'answer', choiceIndex: 0,
    );
    expect(result.scores, [1]);
    expect(() => AuthoritativeGameEngine.create(
      game: GameKind.slangClash,
      players: const [
        AuthoritativePlayer(userId: 'host', alias: 'Host'),
        AuthoritativePlayer(userId: 'p2', alias: 'P2'),
      ],
      hostUserId: 'host',
    ), throwsUnsupportedError);
  });
}
