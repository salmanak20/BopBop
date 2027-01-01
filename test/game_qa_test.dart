import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/games/game_play_screen.dart';
import 'package:bopbop/features/home/home_screen.dart';
import 'package:bopbop/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/in_order.dart';

class _Returning implements PreferenceStore {
  @override
  Future<bool> onboardingComplete() async => true;
  @override
  Future<void> setOnboardingComplete() async {}
  @override
  Future<ThemeMode> themeMode() async => ThemeMode.light;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

GameSummary _game(String name) =>
    bopBopGames.firstWhere((game) => game.name == name);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _setUp(
  WidgetTester tester,
  String game,
  List<String> names, {
  ThemeData? theme,
  double textScale = 1,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: GamePlayScreen(game: _game(game), random: const InOrder()),
    ),
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Set up players'));
  for (var i = 2; i < names.length; i++) {
    await _tap(tester, find.text('Add player'));
  }
  for (var i = 0; i < names.length; i++) {
    await tester.enterText(find.byType(TextField).at(i), names[i]);
  }
  await _tap(tester, find.text('Start game'));
}

Future<void> _answer(WidgetTester tester, List<String> answers) async {
  for (final answer in answers) {
    await tester.enterText(find.byType(TextField), answer);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Submit answer'));
  }
}

void _smallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Judge-a-Lot explains the rules it really uses', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: GamePlayScreen(game: _game('Judge-a-Lot'))),
    );
    // Everyone argues and votes; the judge only breaks ties.
    expect(find.textContaining('the judge picks the winning'), findsNothing);
    expect(find.textContaining('breaks ties'), findsOneWidget);
  });

  testWidgets('a tied round names everyone who scored', (tester) async {
    await _setUp(tester, 'Wrongos', ['Alex', 'Sam']);
    await _answer(tester, ['First', 'Second']);
    await _tap(tester, find.text('Second'));
    await _tap(tester, find.text('First'));
    expect(find.text('Alex and Sam tie this round!'), findsOneWidget);
    expect(find.textContaining('Alex: 1 · Sam: 1'), findsOneWidget);
  });

  testWidgets('leaving a game in progress asks first', (tester) async {
    await tester.pumpWidget(BopBopApp(preferences: _Returning()));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Judge-a-Lot'));
    // Nothing to lose yet, so no question.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await _tap(tester, find.text('Judge-a-Lot'));
    await _tap(tester, find.text('Set up players'));
    await tester.enterText(find.byType(TextField).at(0), 'Alex');
    await tester.enterText(find.byType(TextField).at(1), 'Sam');
    await _tap(tester, find.text('Start game'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave this game?'), findsOneWidget);
    await tester.tap(find.text('Keep playing'));
    await tester.pumpAndSettle();
    expect(find.text('Round 1 of 3'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('text the fields accept is never refused as too long', (
    tester,
  ) async {
    await _setUp(tester, 'Wrongos', ['😀' * 20, 'Sam']);
    expect(find.text('Round 1 of 3'), findsOneWidget);
    await _answer(tester, ['😂' * 140]);
    expect(find.textContaining('140 characters or fewer'), findsNothing);
    expect(find.textContaining('1 of 2 answers submitted'), findsOneWidget);
  });

  testWidgets('a quick double tap does not vote for the next player', (
    tester,
  ) async {
    await _setUp(tester, 'Wrongos', ['Alex', 'Sam', 'Kim']);
    await _answer(tester, ['One', 'Two', 'Three']);
    final place = tester.getCenter(find.text('Three'));
    await tester.tapAt(place);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    expect(find.text('Sam, pick your favorite'), findsOneWidget);
  });

  testWidgets('each new turn starts at the top of the screen', (tester) async {
    _smallPhone(tester);
    await _setUp(tester, 'Judge-a-Lot', ['Alex', 'Sam'], textScale: 1.5);
    await _answer(tester, ['First']);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.pixels, 0);
  });

  testWidgets('report reasons are readable and the dialog can be cancelled', (
    tester,
  ) async {
    await _setUp(tester, 'Wrongos', ['Alex', 'Sam']);
    await _answer(tester, ['First', 'Second']);
    await tester.tap(find.byTooltip('Report entry'));
    await tester.pumpAndSettle();
    expect(find.text('personalInfo'), findsNothing);
    expect(find.text('Personal information'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('the judge does not see the text of a reported entry', (
    tester,
  ) async {
    await _setUp(tester, 'Judge-a-Lot', ['Alex', 'Sam', 'Kim']);
    await _answer(tester, ['One', 'Two', 'Three']);
    await _tap(tester, find.text('Two')); // Alex
    await _tap(tester, find.text('Three')); // Sam
    // Kim reports Sam's entry, then votes for Alex. All three are tied.
    await tester.tap(find.byTooltip('Report entry').last);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Other'));
    expect(find.text('Reported entry from Sam'), findsOneWidget);
    await _tap(tester, find.text('One'));
    expect(find.text('Alex, break the vote tie:'), findsOneWidget);
    expect(find.textContaining('Two'), findsNothing);
    expect(find.text('Sam: reported entry, hidden'), findsOneWidget);
  });

  testWidgets('empty, duplicate and missing input explains itself', (
    tester,
  ) async {
    await _setUp(tester, 'Roast-a-Thing', ['', '']);
    expect(find.textContaining('between 1 and 20 characters'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Sam');
    await tester.enterText(find.byType(TextField).at(1), ' Sam ');
    await _tap(tester, find.text('Start game'));
    expect(find.textContaining('distinct name'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'Kim');
    await _tap(tester, find.text('Start game'));
    expect(find.textContaining('distinct name'), findsNothing);
    await _answer(tester, ['   ']);
    expect(find.text('Please enter a short response.'), findsOneWidget);
    await _answer(tester, ['Fine, a real answer.']);
    expect(find.text('Please enter a short response.'), findsNothing);
    expect(find.text('Kim · Your turn'), findsOneWidget);
  });

  testWidgets('eight players fit, and a ninth cannot be added', (tester) async {
    _smallPhone(tester);
    final names = [for (var i = 1; i <= 8; i++) 'P$i'];
    await _setUp(tester, 'Wrongos', names);
    await _answer(tester, [for (final name in names) 'Answer of $name']);
    expect(find.text('P1, pick your favorite'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(home: GamePlayScreen(game: _game('Wrongos'))),
    );
    await _tap(tester, find.text('Set up players'));
    for (var i = 2; i < 8; i++) {
      await _tap(tester, find.text('Add player'));
    }
    expect(find.byType(TextField), findsNWidgets(8));
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(
              of: find.text('Add player'),
              matching: find.bySubtype<OutlinedButton>(),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('accents, emoji, other scripts and symbols are kept exactly', (
    tester,
  ) async {
    const answers = [
      '¿Qué? “Zoë’s” naïve 🧀👨‍👩‍👧 <b>&amp;</b> \\n %s \$1',
      'مرحبا بالعالم — 你好，世界 — नमस्ते',
    ];
    await _setUp(tester, 'Wrongos', ['Zoë 🎉', 'محمد']);
    await _answer(tester, answers);
    expect(find.text(answers[1]), findsOneWidget);
    await _tap(tester, find.text(answers[1]));
    await _tap(tester, find.text(answers[0]));
    expect(find.text('Zoë 🎉 and محمد tie this round!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a game survives rotation, resizing and the background', (
    tester,
  ) async {
    _smallPhone(tester);
    await _setUp(tester, 'Roast-a-Thing', ['Alex', 'Sam']);
    await _answer(tester, ['First']);
    await tester.enterText(find.byType(TextField), 'Half typed');
    for (final size in [
      const Size(568, 320),
      const Size(1280, 800),
      const Size(320, 568),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Half typed'), findsOneWidget);
    }
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Half typed'), findsOneWidget);
    expect(find.text('Sam · Your turn'), findsOneWidget);
  });

  testWidgets('switching tabs does not pile up screens behind Back', (
    tester,
  ) async {
    await tester.pumpWidget(BopBopApp(preferences: _Returning()));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    for (final tab in ['Games', 'Profile', 'Games', 'Home']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(navigator.canPop(), isFalse);
  });

  for (final (label, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'every stage is accessible on a small phone ($label, text x$scale)',
        (tester) async {
          _smallPhone(tester);
          final semantics = tester.ensureSemantics();
          Future<void> check(String where, {String? heading}) async {
            expect(tester.takeException(), isNull, reason: where);
            for (final guideline in [
              androidTapTargetGuideline,
              labeledTapTargetGuideline,
              textContrastGuideline,
            ]) {
              await expectLater(
                tester,
                meetsGuideline(guideline),
                reason: where,
              );
            }
            if (heading == null) return;
            // Spoken when it appears, and reachable with heading navigation.
            final flags = tester
                .getSemantics(find.text(heading))
                .flagsCollection;
            expect(flags.isLiveRegion, isTrue, reason: '$where is announced');
            expect(flags.isHeader, isTrue, reason: '$where is a heading');
          }

          final long = 'A very long answer about cheese and rain. ' * 3;
          await _setUp(
            tester,
            'Judge-a-Lot',
            ['Maximiliana Alexan', 'Bartholomew Longname'],
            theme: theme,
            textScale: scale,
          );
          await check('answer', heading: 'Maximiliana Alexan · Judge');
          await _answer(tester, ['']);
          await check('error');
          await _answer(tester, ['${long}1', '${long}2']);
          await check(
            'vote',
            heading: 'Maximiliana Alexan, pick your favorite',
          );
          await _tap(tester, find.byTooltip('Report entry'));
          await check('report dialog');
          await _tap(tester, find.text('Other'));
          await check('host review');
          await _tap(tester, find.text('Dismiss'));
          await _tap(tester, find.text('${long}2'));
          await _tap(tester, find.text('${long}1'));
          await check(
            'tie break',
            heading: 'Maximiliana Alexan, break the vote tie:',
          );
          await _tap(tester, find.textContaining('${long}1'));
          await check(
            'round result',
            heading: 'Maximiliana Alexan wins this round!',
          );
          await _tap(tester, find.text('Next round'));
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await check('leave dialog');

          await _setUp(
            tester,
            'Slang Clash',
            ['Alex', 'Sam'],
            theme: theme,
            textScale: scale,
          );
          for (final answer in [
            'Share the gossip',
            'Excited to travel',
            'Start a snowball fight',
          ]) {
            await check('quiz');
            await _tap(tester, find.text(answer));
            await check('quiz result');
            await _tap(
              tester,
              find.byWidgetPredicate(
                (widget) =>
                    widget is Text &&
                    ['Next round', 'See final results'].contains(widget.data),
              ),
            );
          }
          await check('results', heading: 'Alex wins!');
          expect(find.text('1 point'), findsOneWidget);
          semantics.dispose();
        },
      );
    }
  }
}
