import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/app_routes.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/games/game_play_screen.dart';
import 'package:bopbop/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements PreferenceStore {
  _Store({required this.returning});
  bool returning;
  @override
  Future<bool> onboardingComplete() async => returning;
  @override
  Future<void> setOnboardingComplete() async => returning = true;
  @override
  Future<ThemeMode> themeMode() async => ThemeMode.light;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

/// Two taps with no time for the screen to react in between, or only one frame.
Future<void> _doubleTap(
  WidgetTester tester,
  Finder finder, {
  required bool frame,
}) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final at = tester.getCenter(finder);
  await tester.tapAt(at);
  if (frame) await tester.pump(const Duration(milliseconds: 60));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  for (final frame in [false, true]) {
    final when = frame ? 'after a frame' : 'at once';

    testWidgets('a double tap ($when) opens one game, and Back returns home', (
      tester,
    ) async {
      await tester.pumpWidget(BopBopApp(preferences: _Store(returning: true)));
      await tester.pumpAndSettle();
      await _doubleTap(tester, find.text('Judge-a-Lot'), frame: frame);
      expect(find.byType(GamePlayScreen, skipOffstage: false), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('a double tap ($when) opens one game list', (tester) async {
      await tester.pumpWidget(BopBopApp(preferences: _Store(returning: true)));
      await tester.pumpAndSettle();
      await _doubleTap(tester, find.text('Explore games'), frame: frame);
      expect(
        find.byType(GameCatalogScreen, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('a double tap ($when) ends the introduction once', (
      tester,
    ) async {
      await tester.pumpWidget(BopBopApp(preferences: _Store(returning: false)));
      await tester.pumpAndSettle();
      await _doubleTap(tester, find.text('Let’s play'), frame: frame);
      expect(find.byType(HomeScreen, skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // Split screen, foldables and tablets: Android can give the app any of these.
  for (final (label, size) in [
    ('smallest split screen', const Size(320, 220)),
    ('phone on its side', const Size(780, 360)),
    ('folded', const Size(360, 780)),
    ('unfolded', const Size(840, 840)),
    ('tablet', const Size(1280, 800)),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('every page fits: $label, text x$scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        void fits(String where) =>
            expect(tester.takeException(), isNull, reason: where);

        await tester.pumpWidget(
          BopBopApp(preferences: _Store(returning: false)),
        );
        fits('splash');
        await tester.pumpAndSettle();
        fits('introduction');
        await tester.ensureVisible(find.text('Let’s play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Let’s play'));
        await tester.pumpAndSettle();
        fits('home');
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        for (final route in [
          AppRoutes.games,
          AppRoutes.profile,
          AppRoutes.settings,
          AppRoutes.privacy,
        ]) {
          navigator.pushNamed(route);
          await tester.pumpAndSettle();
          fits(route);
          navigator.pop();
          await tester.pumpAndSettle();
        }
        Future<void> tap(String text) async {
          await tester.pumpAndSettle(); // A field just typed in scrolls first.
          await tester.ensureVisible(find.text(text).last);
          await tester.pumpAndSettle();
          await tester.tap(find.text(text).last);
          await tester.pumpAndSettle();
          fits('after "$text"');
        }

        navigator.pushNamed(
          AppRoutes.gamePlaceholder,
          arguments: bopBopGames.first,
        );
        await tester.pumpAndSettle();
        await tap('Set up players');
        await tester.enterText(find.byType(TextField).at(0), 'W' * 20);
        await tester.enterText(find.byType(TextField).at(1), 'M' * 20);
        await tap('Start game');
        for (var round = 1; round <= 3; round++) {
          for (final answer in ['First answer', 'Second answer']) {
            await tester.enterText(find.byType(TextField), answer);
            await tap('Submit answer');
          }
          await tap('Second answer');
          await tap('First answer');
          await tap('${'W' * 20}: First answer'); // The judge breaks the tie.
          await tap(round == 3 ? 'See final results' : 'Next round');
        }
        await tap('Play again');
        expect(find.text('Who is playing?'), findsOneWidget);
      });
    }
  }
}
