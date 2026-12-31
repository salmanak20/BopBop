import 'package:flutter/material.dart';

import 'app/bop_bop_app.dart';

/// The offline app. Online play lives in the separate `online/` project, so
/// this build contains no Firebase code and asks for no network access.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BopBopApp());
}
