import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/main_navigation_bar.dart';
import '../../theme/app_spacing.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.themeMode,
    required this.onThemeChanged,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ThemeMode>(
                value: themeMode,
                isExpanded: true,
                borderRadius: BorderRadius.circular(16),
                onChanged: (value) {
                  if (value != null) onThemeChanged(value);
                },
                items: const [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('Use device setting'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('Light'),
                  ),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Sound & motion',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sound effects'),
            subtitle: const Text('Sound is off in this foundation build.'),
            value: false,
            onChanged: null,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reduced motion'),
            subtitle: const Text(
              'BopBop respects your device motion preference.',
            ),
            value: MediaQuery.disableAnimationsOf(context),
            onChanged: null,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Privacy & support',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.pushNamed(context, AppRoutes.privacy),
          ),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.support_agent_rounded),
            title: Text('Support'),
            subtitle: Text('Support contact will be published before release.'),
          ),
        ],
      ),
      bottomNavigationBar: const MainNavigationBar(selectedIndex: 0),
    );
  }
}
