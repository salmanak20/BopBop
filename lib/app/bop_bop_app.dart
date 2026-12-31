import 'dart:async';

import 'package:flutter/material.dart';

import 'app_preferences.dart';
import '../features/games/game_catalog_screen.dart';
import '../features/games/game_play_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/online/online_screen.dart';
import '../features/online/online_services.dart';
import '../features/privacy/privacy_policy_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../theme/app_theme.dart';
import 'app_routes.dart';

class BopBopApp extends StatefulWidget {
  const BopBopApp({super.key, this.preferences, this.onlineServices});

  final PreferenceStore? preferences;

  /// Null when this build has no backend; online play is then not offered.
  final OnlineServicesLoader? onlineServices;

  @override
  State<BopBopApp> createState() => _BopBopAppState();
}

class _BopBopAppState extends State<BopBopApp> {
  ThemeMode _themeMode = ThemeMode.system;
  late final PreferenceStore _preferences =
      widget.preferences ?? AppPreferences();
  late final Future<bool> _startup = _restoreStartup();

  Future<bool> _restoreStartup() async {
    var onboardingComplete = false;
    var restoredTheme = ThemeMode.system;
    try {
      onboardingComplete = await _preferences.onboardingComplete();
      restoredTheme = await _preferences.themeMode();
    } on Object {
      // A missing or unavailable preference store uses first-run defaults.
    }
    if (mounted) setState(() => _themeMode = restoredTheme);
    return onboardingComplete;
  }

  Future<void> _completeOnboarding(BuildContext context) async {
    try {
      await _preferences.setOnboardingComplete();
    } on Object {
      // Continue for this session; onboarding will appear again next launch.
    }
    if (context.mounted) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    unawaited(_persistThemeMode(mode));
  }

  Future<void> _persistThemeMode(ThemeMode mode) async {
    try {
      await _preferences.saveThemeMode(mode);
    } on Object {
      // The selected theme remains active until the app closes.
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnlineScope(
      loader: widget.onlineServices,
      child: MaterialApp(
        title: 'BopBop',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeMode,
        home: FutureBuilder<bool>(
          future: _startup,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SplashScreen();
            }
            if (snapshot.data == true) return const HomeScreen();
            return OnboardingScreen(
              onContinue: () => _completeOnboarding(context),
            );
          },
        ),
        routes: {
          AppRoutes.home: (_) => const HomeScreen(),
          AppRoutes.games: (_) => const GameCatalogScreen(),
          if (widget.onlineServices != null)
            AppRoutes.online: (_) => const OnlineScreen(),
          AppRoutes.privacy: (_) => const PrivacyPolicyScreen(),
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
              builder: (_) => GamePlayScreen(game: argument),
            );
          }
          return null;
        },
      ),
    );
  }
}
