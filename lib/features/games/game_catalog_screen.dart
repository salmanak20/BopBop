import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../app/online_entry.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/main_navigation_bar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'game_art.dart';

class GameSummary {
  const GameSummary({
    required this.name,
    required this.description,
    required this.tagline,
    required this.icon,
    required this.art,
    required this.tile,
  });

  final String name;
  final String description;
  final String tagline;
  final IconData icon;

  /// The game's character, drawn by tools/branding/generate.py.
  final String art;
  final Color tile;
}

const bopBopGames = <GameSummary>[
  GameSummary(
    name: 'Judge-a-Lot',
    tagline: 'Ridiculous cases. Extremely unserious justice.',
    description:
        'Bring a silly everyday case and let the room deliver a playful verdict.',
    icon: Icons.gavel_rounded,
    art: 'assets/games/judge_a_lot.png',
    tile: AppColors.coralTile,
  ),
  GameSummary(
    name: 'Wrongos',
    tagline: 'Being wrong has never felt so right.',
    description:
        'Give the funniest deliberately wrong answer to an ordinary question.',
    icon: Icons.edit_note_rounded,
    art: 'assets/games/wrongos.png',
    tile: AppColors.mangoTile,
  ),
  GameSummary(
    name: 'Slang Clash',
    tagline: 'Two generations. Zero shared dictionary.',
    description:
        'Guess slang, idioms and expressions across eras and cultures.',
    icon: Icons.forum_rounded,
    art: 'assets/games/slang_clash.png',
    tile: AppColors.skyTile,
  ),
  GameSummary(
    name: 'Roast-a-Thing',
    tagline: 'Your stuff has opinions. Unfortunately.',
    description:
        'Write playful one-liners about fictional everyday objects and vote for a favorite.',
    icon: Icons.breakfast_dining_rounded,
    art: 'assets/games/roast_a_thing.png',
    tile: AppColors.mintTile,
  ),
];

class GameCatalogScreen extends StatelessWidget {
  const GameCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick a game')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.page(context),
          children: [
            Text(
              'Four ways to get the laughs going.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            if (OnlineEntry.available(context)) ...[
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
            GameArt(game: game, size: 76),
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
