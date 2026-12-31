import 'package:flutter/material.dart';

/// Fades in each new turn, and ignores taps until it has arrived. Without that,
/// a quick double tap would also answer or vote for the next player.
/// Give every turn its own key.
class GameTurn extends StatefulWidget {
  const GameTurn({required this.child, super.key});
  final Widget child;

  @override
  State<GameTurn> createState() => _GameTurnState();
}

class _GameTurnState extends State<GameTurn>
    with SingleTickerProviderStateMixin {
  // Keeps its length with reduced motion too: the pause is what protects the turn.
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => IgnorePointer(
        ignoring: !_controller.isCompleted,
        child: Opacity(
          opacity: still ? 1 : 0.3 + 0.7 * _controller.value,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
