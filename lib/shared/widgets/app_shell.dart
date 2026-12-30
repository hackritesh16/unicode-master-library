import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_settings_provider.dart';
import 'glass_widgets.dart';

/// Scaffold with the bottom navigation bar shared by the five main sections.
///
/// Wrapping in [PopScope] prevents Android's Back button from exiting the app
/// directly while viewing a non-Home tab — Back navigates to Home first.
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

    return PopScope(
      key: const Key('app-shell-pop-scope'),
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        // Isolate PrimaryScrollController so scrolling or returning inside one
        // tab branch can never reset or hijack another branch's scroll offset.
        body: PrimaryScrollController.none(child: navigationShell),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: GlassSurface(
            padding: EdgeInsets.zero,
            radius: 26,
            blurSigma: 14,
            tint: isDark ? const Color(0x8814141F) : const Color(0xDCF8FAFC),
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
      ),
    );
  }
}
