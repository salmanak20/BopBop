import 'dart:io';

import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/privacy/privacy_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// The published text without Markdown, one line per paragraph.
List<String> _published() => [
  for (final line
      in File('docs/releases/PRIVACY_POLICY_DRAFT.md')
          .readAsStringSync()
          .replaceAll('\r\n', '\n')
          .split('\n---\n')[1]
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty))
    line
        .replaceFirst(RegExp(r'^#+ '), '')
        .replaceFirst(RegExp('^- '), '• ')
        .replaceAll('**', '')
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\(https://([^)]+)\)'),
          (link) => '${link[1]} (${link[2]})',
        )
        .replaceAll("'", '’')
        .replaceAll('"we"', '“we”'),
];

void main() {
  Future<void> open(
    WidgetTester tester,
    Finder entry, {
    WidgetBuilder? online,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      BopBopApp(preferences: _Returning(), onlineScreen: online),
    );
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Privacy policy'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
  }

  test('the app and the published policy say the same', () {
    expect([
      'BopBop Privacy Policy',
      privacyPolicyDate,
      for (final section in privacyPolicy) ...[
        ?section.title,
        ...section.paragraphs,
      ],
    ], _published());
  });

  testWidgets('the whole policy opens offline, and says it is a draft', (
    tester,
  ) async {
    await open(tester, find.byIcon(Icons.settings_outlined));
    expect(find.text('BopBop Privacy Policy'), findsOne);
    await open(tester, find.text('Profile'));
    expect(
      find.textContaining('Draft:'),
      privacyPolicyIsDraft ? findsOneWidget : findsNothing,
    );
    for (final section in privacyPolicy) {
      for (final paragraph in section.paragraphs.toSet()) {
        await tester.scrollUntilVisible(find.text(paragraph), 200);
        await tester.pump(); // Lay out the new position before searching on.
      }
    }
  });

  testWidgets('the online version never claims that nothing is sent', (
    tester,
  ) async {
    await open(tester, find.text('Profile'), online: (_) => const SizedBox());
    expect(find.textContaining('sends your nickname, answers'), findsOne);
    expect(find.textContaining('works offline'), findsNothing);
  });
}
