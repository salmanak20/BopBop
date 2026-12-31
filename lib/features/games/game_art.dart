import 'package:flutter/material.dart';

import 'game_catalog_screen.dart';

/// A game's character on its coloured tile. Decorative: the name is always
/// written next to it, so screen readers skip the picture.
class GameArt extends StatelessWidget {
  const GameArt({required this.game, required this.size, super.key});

  final GameSummary game;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.08),
    decoration: BoxDecoration(
      color: game.tile,
      borderRadius: BorderRadius.circular(size * 0.25),
    ),
    child: Image.asset(game.art, excludeFromSemantics: true),
  );
}
