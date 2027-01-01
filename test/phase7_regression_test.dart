import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/app_routes.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/games/game_play_screen.dart';
import 'package:bopbop/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/in_order.dart';

class _Store implements PreferenceStore {
  @override
  Future<bool> onboardingComplete() async => true;
  @override
  Future<void> setOnboardingComplete() async {}
  @override
  Future<ThemeMode> themeMode() async => ThemeMode.light;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

Future<void> _open(WidgetTester tester, String game) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: GamePlayScreen(
        game: bopBopGames.firstWhere((summary) => summary.name == game),
        random: const InOrder(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _phone(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('solo Slang Clash does not offer to remove the only player', (
    tester,
  ) async {
    await _open(tester, 'Slang Clash');
    await _tap(tester, find.text('Play solo'));
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Remove player 1'), findsNothing);
  });

  testWidgets('a mistake in the names is shown, however long the list', (
    tester,
  ) async {
    _phone(tester, const Size(320, 568));
    await _open(tester, 'Wrongos');
    await _tap(tester, find.text('Set up players'));
    for (var i = 2; i < 8; i++) {
      await _tap(tester, find.text('Add player'));
    }
    await _tap(tester, find.text('Start game'));
    final error = find.textContaining('between 1 and 20 characters');
    expect(error.hitTestable(), findsOneWidget);
  });

  testWidgets('the first turn and a replay start at the top', (tester) async {
    _phone(tester, const Size(320, 300));
    await _open(tester, 'Slang Clash');
    double offset() => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    await _tap(tester, find.text('Play solo'));
    expect(offset(), 0);
    await tester.enterText(find.byType(TextField), 'Alex');
    await _tap(tester, find.text('Start game'));
    expect(offset(), 0);
    for (final (answer, next) in [
      ('Share the gossip', 'Next round'),
      ('A little unwell', 'Next round'),
      ('Make everyone more comfortable', 'See final results'),
    ]) {
      await _tap(tester, find.text(answer));
      await _tap(tester, find.text(next));
    }
    await _tap(tester, find.text('Play again'));
    expect(offset(), 0);
  });

  testWidgets('the end of a page is not covered by the system buttons', (
    tester,
  ) async {
    _phone(tester, const Size(360, 640));
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 48);
    await tester.pumpWidget(BopBopApp(preferences: _Store()));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    for (final (route, last) in [
      (AppRoutes.privacy, '[POSTAL ADDRESS]'),
      (AppRoutes.settings, 'Support'),
    ]) {
      navigator.pushNamed(route);
      await tester.pumpAndSettle();
      final page = find.byType(Scrollable).last;
      for (var i = 0; i < 60; i++) {
        await tester.drag(page, const Offset(0, -500));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text(last).last).dy,
        lessThanOrEqualTo(640 - 48),
        reason: route,
      );
      navigator.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('pages keep clear of a camera cutout at the side', (
    tester,
  ) async {
    _phone(tester, const Size(640, 360));
    tester.view.padding = const FakeViewPadding(left: 48);
    tester.view.viewPadding = const FakeViewPadding(left: 48);
    await tester.pumpWidget(BopBopApp(preferences: _Store()));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    for (final (route, text) in [
      (AppRoutes.games, 'Four ways to get the laughs going.'),
      (AppRoutes.settings, 'Appearance'),
      (AppRoutes.privacy, 'BopBop Privacy Policy'),
    ]) {
      navigator.pushNamed(route);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text(text)).dx,
        greaterThanOrEqualTo(48),
        reason: route,
      );
      navigator.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a screen reader hears the round, not a bare number', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, 'Slang Clash');
    await _tap(tester, find.text('Play solo'));
    await tester.enterText(find.byType(TextField), 'Alex');
    await _tap(tester, find.text('Start game'));
    expect(find.bySemanticsLabel('Round 1 of 3'), findsOneWidget);
    expect(find.semantics.byValue(RegExp(r'^\d+%?$')), findsNothing);
    semantics.dispose();
  });

  testWidgets('names and answers are kept from the autofill service', (
    tester,
  ) async {
    await _open(tester, 'Wrongos');
    await _tap(tester, find.text('Set up players'));
    void check() {
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.autofillHints, isNull);
        expect(field.enableIMEPersonalizedLearning, isFalse);
      }
    }

    check();
    await tester.enterText(find.byType(TextField).at(0), 'Alex');
    await tester.enterText(find.byType(TextField).at(1), 'Sam');
    await _tap(tester, find.text('Start game'));
    check();
  });
}
