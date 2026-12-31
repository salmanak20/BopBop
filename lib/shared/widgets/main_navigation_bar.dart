import 'package:flutter/material.dart';

import '../../app/app_routes.dart';

class MainNavigationBar extends StatelessWidget {
  const MainNavigationBar({required this.selectedIndex, super.key});

  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        final route = switch (index) {
          0 => AppRoutes.home,
          1 => AppRoutes.games,
          _ => AppRoutes.profile,
        };
        if (index == selectedIndex) return;
        // Home is always the first screen. Going back to it, instead of opening
        // another, keeps the system Back button from walking through old tabs.
        final navigator = Navigator.of(context);
        if (route == AppRoutes.home) {
          navigator.popUntil((route) => route.isFirst);
        } else {
          navigator.pushNamedAndRemoveUntil(route, (route) => route.isFirst);
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.sports_esports_outlined),
          selectedIcon: Icon(Icons.sports_esports_rounded),
          label: 'Games',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}
