import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every project file reachable from [entry] by following imports and exports.
Set<String> _reachable(String entry) {
  final seen = <String>{};
  final queue = [Uri.parse(entry)];
  while (queue.isNotEmpty) {
    final file = queue.removeLast();
    if (!seen.add(file.path)) continue;
    final source = File(file.path).readAsStringSync();
    for (final match in RegExp(
      r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    ).allMatches(source)) {
      final target = match[1]!;
      if (target.startsWith('package:bopbop/')) {
        queue.add(Uri.parse(target.replaceFirst('package:bopbop/', 'lib/')));
      } else if (!target.contains(':')) {
        queue.add(file.resolve(target));
      }
    }
  }
  return seen;
}

// The Play Store app is for all ages, so it must stay free of Firebase and of
// network access. Online play belongs in the separate `online/` project.
void main() {
  test('the offline app contains no online backend packages', () {
    final lock = File('pubspec.lock').readAsStringSync();
    for (final name in [
      'firebase',
      'cloud_firestore',
      'cloud_functions',
      'supabase',
      'google_sign_in',
      'http:',
      'dio:',
      'web_socket',
    ]) {
      // Packages are indented by two spaces in the lock file.
      expect(lock, isNot(matches(RegExp('^  \\w*$name', multiLine: true))));
    }
  });

  test('the only runtime dependency besides Flutter is shared_preferences', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final section = RegExp(
      r'^dependencies:\r?\n((?:  .*\r?\n)+)',
      multiLine: true,
    ).firstMatch(pubspec)![1]!;
    expect(
      RegExp(
        r'^  (\w+):',
        multiLine: true,
      ).allMatches(section).map((m) => m[1]),
      ['flutter', 'shared_preferences'],
    );
  });

  test('no online code is reachable from the offline app', () {
    final files = _reachable('lib/main.dart');
    expect(files, contains('lib/features/games/game_play_screen.dart'));
    expect(
      files.where(
        (file) =>
            file.contains('/features/online/') ||
            file.contains('/features/backend/'),
      ),
      isEmpty,
    );
  });

  test('the offline app does not ask for network access', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, isNot(contains('uses-permission')));
    for (final build in ['main', 'debug', 'profile']) {
      expect(
        File('android/app/src/$build/AndroidManifest.xml').readAsStringSync(),
        isNot(contains('usesCleartextTraffic="true"')),
      );
    }
  });

  test('release builds never use the debug key, and backups are off', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, isNot(contains('getByName("debug")')));
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:allowBackup="false"'),
    );
  });
}
