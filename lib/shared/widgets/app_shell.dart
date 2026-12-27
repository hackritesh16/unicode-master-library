import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_settings_provider.dart';
import 'glass_widgets.dart';

/// Scaffold with the bottom navigation bar shared by the six main sections.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final destinations = <NavigationDestination>[
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: strings.navHome,
      ),
      NavigationDestination(
        icon: const Icon(Icons.explore_outlined),
        selectedIcon: const Icon(Icons.explore_rounded),
        label: strings.navExplorer,
      ),
      NavigationDestination(
        icon: const Icon(Icons.auto_awesome_outlined),
        selectedIcon: const Icon(Icons.auto_awesome_rounded),
        label: strings.navStudio,
      ),
      NavigationDestination(
        icon: const Icon(Icons.edit_outlined),
        selectedIcon: const Icon(Icons.edit_rounded),
        label: strings.navPad,
      ),
      NavigationDestination(
        icon: const Icon(Icons.bookmarks_outlined),
        selectedIcon: const Icon(Icons.bookmarks_rounded),
        label: strings.navLibrary,
      ),
      NavigationDestination(
        icon: const Icon(Icons.settings_outlined),
        selectedIcon: const Icon(Icons.settings_rounded),
        label: strings.navSettings,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: GlassSurface(
          padding: EdgeInsets.zero,
          radius: 26,
          blurSigma: 28,
          tint: isDark ? const Color(0x6614141F) : const Color(0xCCF8FAFC),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            destinations: destinations,
            onDestinationSelected: (index) => navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            ),
          ),
        ),
      ),
    );
  }
}
