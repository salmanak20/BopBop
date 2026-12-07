import 'package:bopbop/app/app_routes.dart';
import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/games/game_catalog_screen.dart';
import 'package:bopbop/features/home/home_screen.dart';
import 'package:bopbop/shared/widgets/app_button.dart';
import 'package:bopbop/shared/widgets/app_card.dart';
import 'package:bopbop/shared/widgets/app_text_field.dart';
import 'package:bopbop/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openHome(
    WidgetTester tester, [
    FakePreferences? preferences,
  ]) async {
    await tester.pumpWidget(
      BopBopApp(preferences: preferences ?? FakePreferences()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome to BopBop'), findsOneWidget);
    await tester.tap(find.text('Let’s play'));
    await tester.pumpAndSettle();
  }

  testWidgets('startup shows splash then onboarding and opens home', (
    tester,
  ) async {
    final preferences = FakePreferences();
    await tester.pumpWidget(BopBopApp(preferences: preferences));
    expect(find.text('BopBop'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Welcome to BopBop'), findsOneWidget);
    await tester.tap(find.text('Let’s play'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(preferences.isOnboardingComplete, isTrue);
  });

  testWidgets('returning user skips onboarding after app restart', (
    tester,
  ) async {
    final preferences = FakePreferences();
    await openHome(tester, preferences);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(BopBopApp(preferences: preferences));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Welcome to BopBop'), findsNothing);
  });

  test('light and dark themes are configured', () {
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(AppTheme.light.useMaterial3, isTrue);
  });

  testWidgets('home navigates to the complete game catalog', (tester) async {
    await openHome(tester);
    await tester.tap(find.text('Explore games'));
    await tester.pumpAndSettle();
    expect(find.byType(GameCatalogScreen), findsOneWidget);
    for (final game in bopBopGames) {
      await tester.scrollUntilVisible(
        find.text(game.name),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(game.name), findsOneWidget);
    }
  });

  testWidgets('game cards open instructions and player setup', (tester) async {
    await openHome(tester);
    await tester.tap(find.text('Explore games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Judge-a-Lot'));
    await tester.pumpAndSettle();
    expect(
      find.text('Local pass-and-play · No account or internet required'),
      findsOneWidget,
    );
    await tester.tap(find.text('Set up players'));
    await tester.pumpAndSettle();
    expect(find.text('Who is playing?'), findsOneWidget);
    expect(find.text('Start game'), findsOneWidget);
  });

  testWidgets('settings switches between light and dark themes', (
    tester,
  ) async {
    final preferences = FakePreferences();
    await openHome(tester, preferences);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use device setting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(BopBopApp(preferences: preferences));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets(
    'reusable button, card, and input render with accessible labels',
    (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: [
                AppButton(label: 'Continue', onPressed: () {}),
                const AppCard(child: Text('Card content')),
                AppTextField(controller: controller, label: 'Player name'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Card content'), findsOneWidget);
      expect(find.bySemanticsLabel('Player name'), findsOneWidget);
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(48),
      );
      controller.dispose();
    },
  );

  testWidgets('profile and settings are reachable through app navigation', (
    tester,
  ) async {
    await openHome(tester);
    await tester.tap(find.byTooltip('Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('Guest player'), findsOneWidget);
    expect(find.text('Privacy information'), findsOneWidget);
  });

  test('route definitions are centralized and distinct', () {
    final routes = [
      AppRoutes.home,
      AppRoutes.games,
      AppRoutes.profile,
      AppRoutes.settings,
      AppRoutes.gamePlaceholder,
    ];
    expect(routes.toSet(), hasLength(routes.length));
  });
}

class FakePreferences implements PreferenceStore {
  bool isOnboardingComplete;
  ThemeMode selectedTheme;

  FakePreferences({
    this.isOnboardingComplete = false,
    this.selectedTheme = ThemeMode.system,
  });

  @override
  Future<bool> onboardingComplete() async => isOnboardingComplete;

  @override
  Future<void> setOnboardingComplete() async {
    isOnboardingComplete = true;
  }

  @override
  Future<ThemeMode> themeMode() async => selectedTheme;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    selectedTheme = mode;
  }
}
