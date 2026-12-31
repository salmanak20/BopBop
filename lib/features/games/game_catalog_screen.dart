import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/main_navigation_bar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../online/online_services.dart';

class GameSummary {
  const GameSummary({
    required this.name,
    required this.description,
    required this.tagline,
    required this.icon,
    required this.accent,
  });

  final String name;
  final String description;
  final String tagline;
  final IconData icon;
  final Color accent;
}

const bopBopGames = <GameSummary>[
  GameSummary(
    name: 'Judge-a-Lot',
    tagline: 'Ridiculous cases. Extremely unserious justice.',
    description:
        'Bring a silly everyday case and let the room deliver a playful verdict.',
    icon: Icons.gavel_rounded,
    accent: AppColors.coral,
  ),
  GameSummary(
    name: 'Wrongos',
    tagline: 'Being wrong has never felt so right.',
    description:
        'Give the funniest deliberately wrong answer to an ordinary question.',
    icon: Icons.edit_note_rounded,
    accent: AppColors.mango,
  ),
  GameSummary(
    name: 'Slang Clash',
    tagline: 'Two generations. Zero shared dictionary.',
    description:
        'Guess slang, idioms and expressions across eras and cultures.',
    icon: Icons.forum_rounded,
    accent: AppColors.sky,
  ),
  GameSummary(
    name: 'Roast-a-Thing',
    tagline: 'Your stuff has opinions. Unfortunately.',
    description:
        'Write playful one-liners about fictional everyday objects and vote for a favorite.',
    icon: Icons.breakfast_dining_rounded,
    accent: AppColors.mint,
  ),
];

class GameCatalogScreen extends StatelessWidget {
  const GameCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick a game')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Four ways to get the laughs going.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          if (OnlineScope.of(context) != null) ...[
            AppCard(
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.online),
              child: const Row(
                children: [
                  Icon(Icons.wifi_rounded),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('Play online with friends')),
                  Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          for (final game in bopBopGames) ...[
            _GameCard(game: game),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
      bottomNavigationBar: const MainNavigationBar(selectedIndex: 1),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game});

  final GameSummary game;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.of(
        context,
      ).pushNamed(AppRoutes.gamePlaceholder, arguments: game),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: game.accent.withValues(alpha: 0.14),
              child: Icon(game.icon, color: game.accent, size: 28),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    game.tagline,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    game.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 17,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
