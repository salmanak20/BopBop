import 'package:bopbop/features/online/online_services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_gateways.dart';

/// Build-time configuration, supplied with `--dart-define`.
///
/// Without it the app has no online features and never contacts Firebase.
/// These values identify a project; they are not secrets. Access is decided by
/// App Check, sign-in, security rules and the trusted Functions.
class FirebaseBackendConfig {
  const FirebaseBackendConfig._({
    required this.options,
    required this.region,
    this.emulatorHost,
  });

  final FirebaseOptions options;
  final String region;
  final String? emulatorHost;

  static const _mode = String.fromEnvironment('BOPBOP_BACKEND');
  static const _emulatorHost = String.fromEnvironment('BOPBOP_EMULATOR_HOST');
  static const _projectId = String.fromEnvironment('BOPBOP_FIREBASE_PROJECT');
  static const _apiKey = String.fromEnvironment('BOPBOP_FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('BOPBOP_FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('BOPBOP_FIREBASE_SENDER_ID');
  static const _region = String.fromEnvironment('BOPBOP_FIREBASE_REGION');

  static FirebaseBackendConfig? fromEnvironment() {
    // Release builds can never point at an emulator.
    if (_mode == 'emulator' && !kReleaseMode) {
      return FirebaseBackendConfig._(
        options: const FirebaseOptions(
          apiKey: 'emulator-only',
          appId: '1:1:android:1',
          messagingSenderId: '1',
          projectId: 'demo-bopbop',
        ),
        region: 'us-central1',
        emulatorHost: _emulatorHost.isNotEmpty
            ? _emulatorHost
            : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? '10.0.2.2'
            : '127.0.0.1',
      );
    }
    if (_mode == 'firebase' &&
        [
          _projectId,
          _apiKey,
          _appId,
          _senderId,
          _region,
        ].every((value) => value.isNotEmpty)) {
      return const FirebaseBackendConfig._(
        options: FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _senderId,
          projectId: _projectId,
        ),
        region: _region,
      );
    }
    return null;
  }
}

/// Starts Firebase on first use of online play, not at app launch.
Future<OnlineServices> connectFirebase(
  FirebaseBackendConfig config, {
  String? appName,
}) async {
  final app = await Firebase.initializeApp(
    name: appName,
    options: config.options,
  );
  final auth = FirebaseAuth.instanceFor(app: app);
  final firestore = FirebaseFirestore.instanceFor(app: app);
  final functions = FirebaseFunctions.instanceFor(
    app: app,
    region: config.region,
  );
  final host = config.emulatorHost;
  // Keep other players' answers out of on-device storage.
  firestore.settings = const Settings(persistenceEnabled: false);
  if (host == null) {
    await FirebaseAppCheck.instanceFor(app: app).activate();
  } else {
    await auth.useAuthEmulator(host, 9198);
    firestore.useFirestoreEmulator(host, 8188);
    functions.useFunctionsEmulator(host, 5001);
  }
  return OnlineServices(
    auth: FirebaseAuthenticationGateway(auth, functions),
    rooms: FirebaseMultiplayerGateway(auth, firestore, functions),
    safety: FirebaseUserSafetyGateway(functions),
  );
}
