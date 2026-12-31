import 'package:flutter/widgets.dart';

/// Bop, the BopBop mascot. Decorative, so screen readers skip it.
class BopMascot extends StatelessWidget {
  const BopMascot({required this.size, super.key});

  static const image = AssetImage('assets/branding/bop.png');

  final double size;

  @override
  Widget build(BuildContext context) => Image(
    image: image,
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}
