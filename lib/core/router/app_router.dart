import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/classic_pad/presentation/classic_pad_screen.dart';
import '../../features/combining/presentation/combining_lab_screen.dart';
import '../../features/explorer/presentation/block_characters_screen.dart';
import '../../features/explorer/presentation/blocks_screen.dart';
import '../../features/favorites/presentation/library_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/name_studio/presentation/name_studio_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/symbols/presentation/custom_collections_screen.dart';
import '../../features/symbols/presentation/mega_decorative_browser_screen.dart';
import '../../features/symbols/presentation/symbol_library_screen.dart';
import '../../features/symbols/presentation/style_palette_screen.dart';
import '../../shared/widgets/app_shell.dart';

StatefulShellBranch _branch(String path, Widget screen) {
  return StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (context, state) => screen),
    ],
  );
}

/// Creates the app router. Branch order must match [AppShell] destinations.
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/combining',
        builder: (context, state) => const CombiningLabScreen(),
      ),
      GoRoute(
        path: '/blocks',
        builder: (context, state) => const BlocksScreen(),
      ),
      GoRoute(
        path: '/block',
        builder: (context, state) => BlockCharactersScreen(
          blockName: state.uri.queryParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/symbols',
        builder: (context, state) => const SymbolLibraryScreen(),
      ),
      GoRoute(
        path: '/style-palette',
        builder: (context, state) => const StylePaletteScreen(),
      ),
      GoRoute(
        path: '/mega-browser',
        builder: (context, state) => MegaDecorativeBrowserScreen(
          initialQuery: state.uri.queryParameters['q'] ?? '',
          initialCategory: state.uri.queryParameters['cat'] ?? 'All',
        ),
      ),
      GoRoute(
        path: '/collections',
        builder: (context, state) => const CustomCollectionsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          _branch('/home', const HomeScreen()),
          _branch('/studio', const NameStudioScreen()),
          _branch('/composer', const ClassicPadScreen()),
          _branch('/library', const LibraryScreen()),
          _branch('/settings', const SettingsScreen()),
        ],
      ),
    ],
  );
}
