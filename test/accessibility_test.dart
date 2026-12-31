import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/app_routes.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/online/online_screen.dart';
import 'package:bopbop/features/online/online_services.dart';
import 'package:bopbop/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'online/fake_online_backend.dart';

class _Store implements PreferenceStore {
  _Store(this.mode, {this.onboarded = true});
  final ThemeMode mode;
  final bool onboarded;
  @override
  Future<bool> onboardingComplete() async => onboarded;
  @override
  Future<void> setOnboardingComplete() async {}
  @override
  Future<ThemeMode> themeMode() async => mode;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

/// Flutter's own checks: 48 px targets, a label on every control, and text
/// contrast. They do not replace trying TalkBack on a phone.
Future<void> _check(WidgetTester tester, String where) async {
  for (final guideline in [
    androidTapTargetGuideline,
    labeledTapTargetGuideline,
    textContrastGuideline,
  ]) {
    await expectLater(tester, meetsGuideline(guideline), reason: where);
  }
}

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('main screens are accessible (${mode.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        BopBopApp(preferences: _Store(mode, onboarded: false)),
      );
      await tester.pumpAndSettle();
      await _check(tester, 'onboarding');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(BopBopApp(preferences: _Store(mode)));
      await tester.pumpAndSettle();
      await _check(tester, 'home');
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      for (final route in [
        AppRoutes.games,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.privacy,
      ]) {
        navigator.pushNamed(route);
        await tester.pumpAndSettle();
        await _check(tester, route);
        navigator.pop();
        await tester.pumpAndSettle();
      }
      for (final game in bopBopGames) {
        navigator.pushNamed(AppRoutes.gamePlaceholder, arguments: game);
        await tester.pumpAndSettle();
        await _check(tester, 'setup of ${game.name}');
        navigator.pop();
        await tester.pumpAndSettle();
      }
      semantics.dispose();
    });

    testWidgets('online screens are accessible (${mode.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final phase in [null, ...RoomPhase.values]) {
        if (phase == RoomPhase.closed) continue;
        final current = phase == null
            ? null
            : room(
                phase: phase,
                judge: 'me',
                notice: 'player_left',
                // Shows the host's option to skip an absent player.
                extraPlayers: ['Bo'],
                connected: {'amy': false},
              );
        final backend = FakeOnlineBackend()
          ..serverRoom = current
          ..identity = const AuthIdentity(
            userId: 'me',
            kind: AccountKind.guest,
          );
        await tester.pumpWidget(
          OnlineScope(
            loader: () async => backend.services,
            child: MaterialApp(
              theme: mode == ThemeMode.light ? AppTheme.light : AppTheme.dark,
              home: OnlineScreen(
                sessionStore: MemorySessionStore(current?.roomId),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _check(tester, 'online ${phase?.name ?? 'entry'}');
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });
  }
}
