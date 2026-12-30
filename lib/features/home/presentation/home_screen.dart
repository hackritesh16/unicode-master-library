import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../shared/widgets/glass_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final secondaryText = colorScheme.onSurface.withValues(alpha: 0.7);

    final actions = <({
      String title,
      String subtitle,
      IconData icon,
      String route,
      bool push,
    })>[
      (
        title: strings.cardBlocksTitle,
        subtitle: strings.cardBlocksSubtitle,
        icon: Icons.grid_view_rounded,
        route: '/blocks',
        push: true,
      ),
      (
        title: strings.cardStudioTitle,
        subtitle: strings.cardStudioSubtitle,
        icon: Icons.auto_awesome_rounded,
        route: '/studio',
        push: false,
      ),
      (
        title: strings.cardPadTitle,
        subtitle: strings.cardPadSubtitle,
        icon: Icons.edit_rounded,
        route: '/composer',
        push: false,
      ),
      (
        title: strings.cardSymbolsTitle,
        subtitle: strings.cardSymbolsSubtitle,
        icon: Icons.emoji_emotions_outlined,
        route: '/symbols',
        push: true,
      ),
      (
        title: strings.cardMegaBrowserTitle,
        subtitle: strings.cardMegaBrowserSubtitle,
        icon: Icons.manage_search_rounded,
        route: '/mega-browser',
        push: true,
      ),
      (
        title: strings.cardCollectionsTitle,
        subtitle: strings.cardCollectionsSubtitle,
        icon: Icons.collections_bookmark_outlined,
        route: '/collections',
        push: true,
      ),
      (
        title: strings.cardCombiningTitle,
        subtitle: strings.cardCombiningSubtitle,
        icon: Icons.science_outlined,
        route: '/combining',
        push: true,
      ),
    ];

    return Scaffold(
      appBar: GlassAppBar(title: Text(strings.appTitle)),
      body: ListView(
        key: const PageStorageKey('home-list'),
        primary: false,
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        // Extra bottom padding keeps the last card clear of the floating
        // glass navigation bar.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          GlassSurface(
            padding: const EdgeInsets.all(20),
            radius: 24,
            blurEnabled: false,
            tint: AppColors.primary.withValues(alpha: isDark ? 0.38 : 0.85),
            borderColor: const Color(0x73FFFFFF),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.text_fields_rounded,
                  color: Colors.white,
                  size: 30,
                ),
                const SizedBox(height: 14),
                Text(
                  strings.heroTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.heroSubtitle,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            strings.quickAccess,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: secondaryText,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          ...actions.map(
            (action) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassSurface(
                padding: EdgeInsets.zero,
                blurEnabled: false,
                child: ListTile(
                  onTap: () => action.push
                      ? context.push(action.route)
                      : context.go(action.route),
                  leading: CircleAvatar(
                    backgroundColor: isDark
                        ? const Color(0x33FFFFFF)
                        : colorScheme.primary.withValues(alpha: 0.14),
                    child: Icon(
                      action.icon,
                      color: isDark ? Colors.white : colorScheme.primary,
                    ),
                  ),
                  title: Text(action.title),
                  subtitle: Text(
                    action.subtitle,
                    style: TextStyle(color: secondaryText),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
