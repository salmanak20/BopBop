import 'package:flutter/material.dart';

import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_state_message.dart';
import '../../theme/app_spacing.dart';
import 'game_catalog_screen.dart';

class GamePlaceholderScreen extends StatelessWidget {
  const GamePlaceholderScreen({required this.game, super.key});

  final GameSummary game;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(game.name)),
      body: Column(
        children: [
          Expanded(
            child: AppStateMessage(
              icon: game.icon,
              title: '${game.name} is coming soon',
              message:
                  'This spot is ready for the game experience. Game play will arrive in a later phase.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SizedBox(
              width: double.infinity,
              child: AppButton(
                label: 'Back to games',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
