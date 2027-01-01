import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/games/game_play_screen.dart';
import 'package:bopbop/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/in_order.dart';

void main() {
  testWidgets(
    'all game instruction screens render in both themes on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final theme in [AppTheme.light, AppTheme.dark]) {
        for (final game in bopBopGames) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: GamePlayScreen(game: game, random: const InOrder()),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(game.tagline), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  for (final game in bopBopGames) {
    testWidgets('${game.name} completes local rounds and shows results', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: GamePlayScreen(game: game, random: const InOrder()),
        ),
      );

      await tester.ensureVisible(find.text('Set up players'));
      await tester.tap(find.text('Set up players'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Alex');
      await tester.enterText(find.byType(TextField).at(1), 'Sam');
      await tester.ensureVisible(find.text('Start game'));
      await tester.tap(find.text('Start game'));
      await tester.pumpAndSettle();

      for (var round = 0; round < 3; round++) {
        if (game.name == 'Slang Clash') {
          final slangAnswers = [
            'Share the gossip',
            'A little unwell',
            'Make everyone more comfortable',
          ];
          await tester.tap(find.text(slangAnswers[round]));
          await tester.pumpAndSettle();
        } else {
          for (var player = 0; player < 2; player++) {
            await tester.enterText(
              find.byType(TextField).first,
              'Player $player round $round',
            );
            await tester.ensureVisible(find.text('Submit answer'));
            await tester.tap(find.text('Submit answer'));
            await tester.pumpAndSettle();
          }

          await tester.ensureVisible(find.text('Player 1 round $round'));
          await tester.tap(find.text('Player 1 round $round'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Player 0 round $round'));
          await tester.tap(find.text('Player 0 round $round'));
          await tester.pumpAndSettle();

          if (game.name == 'Judge-a-Lot') {
            await tester.tap(find.textContaining(': Player 0 round $round'));
            await tester.pumpAndSettle();
          }
        }

        if (round < 2) {
          await tester.ensureVisible(find.text('Next round'));
          await tester.tap(find.text('Next round'));
          await tester.pumpAndSettle();
        } else {
          await tester.ensureVisible(find.text('See final results'));
          await tester.tap(find.text('See final results'));
          await tester.pumpAndSettle();
        }
      }

      expect(
        find.text('Alex wins!').evaluate().isNotEmpty ||
            find.text('It is a tie!').evaluate().isNotEmpty,
        isTrue,
      );
      expect(find.text('Play again'), findsOneWidget);
      await tester.tap(find.text('Play again'));
      await tester.pumpAndSettle();
      expect(find.text('Who is playing?'), findsOneWidget);
      expect(find.text('Player 0 round 0'), findsNothing);
    });
  }

  final soloChoices = <String, List<String>>{
    'Judge-a-Lot': [
      'The slice thief: pizza promises are sacred.',
      'Yes. Fort law is fort law.',
      'Guilty of optimistic geography.',
    ],
    'Wrongos': [
      'A wheel of extremely aged cheese.',
      'A canoe for the sandwiches.',
      'A portable snowstorm.',
    ],
    'Slang Clash': [
      'Share the gossip',
      'A little unwell',
      'Make everyone more comfortable',
    ],
  };
  for (final game in bopBopGames) {
    testWidgets(
      '${game.name} solo interaction completes, scores, and replays',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: GamePlayScreen(game: game, random: const InOrder()),
          ),
        );
        await tester.tap(find.text('Play solo'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Solo');
        await tester.tap(find.text('Start game'));
        await tester.pumpAndSettle();
        for (var round = 0; round < 3; round++) {
          if (game.name == 'Roast-a-Thing') {
            await tester.enterText(
              find.byType(TextField).last,
              'This object has main-character energy.',
            );
            await tester.tap(
              find.widgetWithText(FilledButton, 'Submit answer'),
            );
          } else {
            await tester.tap(find.text(soloChoices[game.name]![round]));
          }
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(round == 2 ? 'See final results' : 'Next round'),
          );
          await tester.pumpAndSettle();
        }
        expect(find.text('Solo wins!'), findsOneWidget);
        expect(find.text('Play again'), findsOneWidget);
        await tester.tap(find.text('Play again'));
        await tester.pumpAndSettle();
        expect(find.text('Solo player'), findsOneWidget);
      },
    );
  }

  testWidgets('report category, hide, host dismiss and re-show works in UI', (
    tester,
  ) async {
    final game = bopBopGames.firstWhere((g) => g.name == 'Wrongos');
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayScreen(game: game, random: const InOrder()),
      ),
    );
    await tester.tap(find.text('Set up players'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Alex');
    await tester.enterText(find.byType(TextField).at(1), 'Sam');
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();
    for (final answer in ['Entry one', 'Entry two']) {
      await tester.enterText(find.byType(TextField).first, answer);
      await tester.tap(find.text('Submit answer'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Entry two'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Report entry').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Harassment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('reported and hidden'), findsOneWidget);
    expect(find.text('Reported entry from Alex'), findsOneWidget);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('Entry one'), findsOneWidget);
  });

  testWidgets(
    'removing reported entry exposes skip vote and completes safely',
    (tester) async {
      final game = bopBopGames.firstWhere((g) => g.name == 'Wrongos');
      await tester.pumpWidget(
        MaterialApp(
          home: GamePlayScreen(game: game, random: const InOrder()),
        ),
      );
      await tester.tap(find.text('Set up players'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Alex');
      await tester.enterText(find.byType(TextField).at(1), 'Sam');
      await tester.tap(find.text('Start game'));
      await tester.pumpAndSettle();
      for (final answer in ['Entry one', 'Entry two']) {
        await tester.enterText(find.byType(TextField).first, answer);
        await tester.tap(find.text('Submit answer'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Entry two'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Report entry').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entry two'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip this vote'));
      await tester.pumpAndSettle();
      expect(find.text('Next round'), findsOneWidget);
    },
  );
}
