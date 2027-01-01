import 'dart:math';

import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/games/game_play_screen.dart';
import 'package:bopbop/features/games/game_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/in_order.dart';

/// Plays a solo game to the end and returns the question of every round.
List<GamePrompt> _questions(GameKind kind, {Random? random}) {
  final session = GameSession.create(kind, ['A'], solo: true, random: random);
  final asked = <GamePrompt>[];
  while (session.stage != GameStage.complete) {
    asked.add(session.prompt);
    if (session.isSlang) {
      session.answerSlang(0, session.prompt.answerIndex!);
    } else if (kind == GameKind.roastAThing) {
      session.submitSoloRoast('A fine object');
    } else {
      session.answerSolo(session.prompt.answerIndex!);
    }
    session.nextRound();
  }
  // Picking the marked choice every round scores every round.
  expect(session.scores.single, 3);
  return asked;
}

String _correct(GamePrompt prompt) => prompt.choices[prompt.answerIndex!];

void main() {
  /// The right answer of every question, as written in the app.
  const answers = {
    'Share the gossip',
    'A little unwell',
    'Make everyone more comfortable',
    'It is not decided yet',
    'It is easy',
  };

  for (final kind in [
    GameKind.judgeALot,
    GameKind.wrongos,
    GameKind.slangClash,
  ]) {
    test('${kind.name}: the right answer is not tied to one position', () {
      final positions = <int>{};
      final right = <String, String>{};
      for (var seed = 0; seed < 100; seed++) {
        for (final prompt in _questions(kind, random: Random(seed))) {
          positions.add(prompt.answerIndex!);
          // The same text stays correct wherever it moves.
          expect(
            right.putIfAbsent(prompt.text, () => _correct(prompt)),
            _correct(prompt),
          );
        }
      }
      expect(positions, kind == GameKind.slangClash ? {0, 1, 2} : {0, 1});
    });
  }

  test('Slang Clash draws three different questions from all five', () {
    final seen = <String>{};
    for (var seed = 0; seed < 100; seed++) {
      final asked = _questions(GameKind.slangClash, random: Random(seed));
      expect({for (final prompt in asked) prompt.text}, hasLength(3));
      for (final prompt in asked) {
        expect(answers, contains(_correct(prompt)));
        seen.add(prompt.text);
      }
    }
    expect(seen, hasLength(5));
  });

  test('every game asks each of its three questions once, in any order', () {
    for (final kind in [
      GameKind.judgeALot,
      GameKind.wrongos,
      GameKind.roastAThing,
    ]) {
      final first = <String>{};
      for (var seed = 0; seed < 100; seed++) {
        final asked = _questions(kind, random: Random(seed));
        expect({for (final prompt in asked) prompt.text}, hasLength(3));
        first.add(asked.first.text);
      }
      expect(first, hasLength(3), reason: kind.name);
    }
  });

  test('without a random source everything stays as written', () {
    for (final kind in GameKind.values) {
      expect(
        [for (final prompt in _questions(kind)) prompt.text],
        [
          for (final prompt in _questions(kind, random: const InOrder()))
            prompt.text,
        ],
      );
    }
    expect([
      for (final prompt in _questions(GameKind.slangClash)) prompt.answerIndex,
    ], everyElement(0));
  });

  testWidgets('the game screen shows the order its random source gives', (
    tester,
  ) async {
    final game = bopBopGames.firstWhere((g) => g.name == 'Slang Clash');
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayScreen(game: game, random: Random(1)),
      ),
    );
    await tester.tap(find.text('Play solo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Alex');
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();

    final expected = GameSession.create(GameKind.slangClash, [
      'Alex',
    ], random: Random(1)).prompt;
    expect(find.text(expected.text), findsOneWidget);
    final top = [
      for (final choice in expected.choices)
        tester.getTopLeft(find.text(choice)).dy,
    ];
    expect(top, [...top]..sort());
    await tester.tap(find.text(_correct(expected)));
    await tester.pumpAndSettle();
    expect(find.text('That is right!'), findsOneWidget);
    expect(find.textContaining(_correct(expected)), findsOneWidget);
  });
}
