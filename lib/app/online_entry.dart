import 'package:flutter/widgets.dart';

/// Where a separate build plugs in online play. The Play Store app passes
/// nothing, so no online code is reachable from it: a test follows its imports.
class OnlineEntry extends InheritedWidget {
  const OnlineEntry({required this.screen, required super.child, super.key});

  /// Null when this build has no online play; screens must then not offer it.
  final WidgetBuilder? screen;

  static bool available(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnlineEntry>()?.screen != null;

  @override
  bool updateShouldNotify(OnlineEntry oldWidget) =>
      (screen == null) != (oldWidget.screen == null);
}
