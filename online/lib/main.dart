import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/online/online_screen.dart';
import 'package:bopbop/features/online/online_services.dart';
import 'package:flutter/material.dart';

import 'firebase/firebase_backend.dart';

/// BopBop with online play. The Play Store app is `lib/main.dart` in the parent
/// folder, which has no Firebase code at all.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = FirebaseBackendConfig.fromEnvironment();
  Future<OnlineServices>? services;
  Future<OnlineServices> connect() => services ??= connectFirebase(config!)
      .onError((Object error, StackTrace stack) {
        services = null; // Allow another try.
        Error.throwWithStackTrace(error, stack);
      });
  runApp(
    BopBopApp(
      onlineScreen: config == null
          ? null
          : (_) => OnlineScope(loader: connect, child: const OnlineScreen()),
    ),
  );
}
