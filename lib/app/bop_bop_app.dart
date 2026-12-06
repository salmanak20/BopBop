import 'package:flutter/material.dart';

import '../features/games/game_catalog_screen.dart';
import '../features/games/game_placeholder_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../theme/app_theme.dart';
import 'app_routes.dart';

class BopBopApp extends StatefulWidget {
  const BopBopApp({super.key});

  @override
  State<BopBopApp> createState() => _BopBopAppState();
}

class _BopBopAppState extends State<BopBopApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _setThemeMode(ThemeMode mode) => setState(() => _themeMode = mode);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BopBop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: const SplashScreen(),
      routes: {
        AppRoutes.splash: (_) => const SplashScreen(),
        AppRoutes.onboarding: (context) => OnboardingScreen(
          onContinue: () =>
              Navigator.of(context).pushReplacementNamed(AppRoutes.home),
        ),
        AppRoutes.home: (_) => const HomeScreen(),
        AppRoutes.games: (_) => const GameCatalogScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.settings: (_) => SettingsScreen(
          themeMode: _themeMode,
          onThemeChanged: _setThemeMode,
        ),
      },
      onGenerateRoute: (settings) {
        if (settings.name == AppRoutes.gamePlaceholder) {
          final argument = settings.arguments;
          if (argument is! GameSummary) {
            return MaterialPageRoute<void>(
              builder: (_) => const Scaffold(
                body: Center(
                  child: Text(
                    'This game could not be opened. Return to the game list and try again.',
                  ),
                ),
              ),
            );
          }
          return MaterialPageRoute<void>(
            builder: (_) => GamePlaceholderScreen(game: argument),
          );
        }
        return null;
      },
    );
  }
}
