import 'package:flutter/material.dart';

import 'app/bop_bop_app.dart';
import 'shared/widgets/bop_mascot.dart';

/// The offline app. Online play lives in the separate `online/` project, so
/// this build contains no online code and asks for no network access.
void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Android's splash screen stays until the mascot is ready to take its place.
  // Otherwise it vanishes for a moment and comes back.
  binding.deferFirstFrame();
  final mascot = BopMascot.image.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  void ready() {
    mascot.removeListener(listener);
    binding.allowFirstFrame();
  }

  listener = ImageStreamListener((_, _) => ready(), onError: (_, _) => ready());
  mascot.addListener(listener);
  runApp(const BopBopApp());
}
