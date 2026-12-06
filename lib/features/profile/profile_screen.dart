import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/main_navigation_bar.dart';
import '../../theme/app_spacing.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Player profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primaryContainer,
                  child: Icon(
                    Icons.person_rounded,
                    size: 36,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Guest player',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Profile details and progress are not stored yet in this foundation build.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('About BopBop'),
            subtitle: const Text('Play. Laugh. Repeat.'),
            onTap: () => _showInfo(
              context,
              'About BopBop',
              'BopBop is a comedy game arcade. Game destinations in this build are placeholders.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy information'),
            subtitle: const Text(
              'The production privacy policy will be published before launch.',
            ),
            onTap: () => _showInfo(
              context,
              'Privacy information',
              'This foundation build does not connect to a backend or collect analytics. A public privacy policy is a release prerequisite.',
            ),
          ),
        ],
      ),
      bottomNavigationBar: const MainNavigationBar(selectedIndex: 2),
    );
  }

  void _showInfo(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
