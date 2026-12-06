import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PreferenceStore {
  Future<bool> onboardingComplete();
  Future<void> setOnboardingComplete();
  Future<ThemeMode> themeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}

class AppPreferences implements PreferenceStore {
  AppPreferences({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _onboardingKey = 'onboarding_complete_v1';
  static const _themeKey = 'theme_mode_v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> onboardingComplete() async {
    try {
      return await _preferences.getBool(_onboardingKey) ?? false;
    } on Object {
      await _removeQuietly(_onboardingKey);
      return false;
    }
  }

  @override
  Future<void> setOnboardingComplete() =>
      _preferences.setBool(_onboardingKey, true);

  @override
  Future<ThemeMode> themeMode() async {
    try {
      final value = await _preferences.getString(_themeKey);
      if (value == null) return ThemeMode.system;
      for (final mode in ThemeMode.values) {
        if (mode.name == value) return mode;
      }
      await _removeQuietly(_themeKey);
      return ThemeMode.system;
    } on Object {
      await _removeQuietly(_themeKey);
      return ThemeMode.system;
    }
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _preferences.setString(_themeKey, mode.name);

  Future<void> _removeQuietly(String key) async {
    try {
      await _preferences.remove(key);
    } on Object {
      // Keep the safe default for this session if the platform store is broken.
    }
  }
}
