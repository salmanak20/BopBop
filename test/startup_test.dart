import 'package:bopbop/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the first frame waits for the mascot, then is shown', (
    tester,
  ) async {
    await tester.runAsync(() async {
      app.main();
      expect(tester.binding.sendFramesToEngine, isFalse);
      for (var i = 0; i < 100 && !tester.binding.sendFramesToEngine; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    expect(tester.binding.sendFramesToEngine, isTrue);
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Welcome to BopBop'), findsOneWidget);
  });
}
