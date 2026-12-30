import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../shared/widgets/glass_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final secondaryText = scheme.onSurfaceVariant;

    final primaryTools = <({
      String title,
      String subtitle,
      IconData icon,
      Color accent,
      String route,
      bool push,
    })>[
      (
        title: strings.cardStudioTitle,
        subtitle: strings.cardStudioSubtitle,
        icon: Icons.auto_awesome_rounded,
        accent: AppAccents.violet,
        route: '/studio',
        push: false,
      ),
      (
        title: strings.cardPadTitle,
        subtitle: strings.cardPadSubtitle,
        icon: Icons.edit_rounded,
        accent: AppAccents.cyan,
        route: '/composer',
        push: false,
      ),
      (
        title: strings.cardBlocksTitle,
        subtitle: strings.cardBlocksSubtitle,
        icon: Icons.grid_view_rounded,
        accent: AppAccents.indigo,
        route: '/blocks',
        push: true,
      ),
      (
        title: strings.cardSymbolsTitle,
        subtitle: strings.cardSymbolsSubtitle,
        icon: Icons.interests_rounded,
        accent: AppAccents.rose,
        route: '/symbols',
        push: true,
      ),
      (
        title: strings.cardCollectionsTitle,
        subtitle: strings.cardCollectionsSubtitle,
        icon: Icons.collections_bookmark_rounded,
        accent: AppAccents.emerald,
        route: '/collections',
        push: true,
      ),
      (
        title: strings.cardCombiningTitle,
        subtitle: strings.cardCombiningSubtitle,
        icon: Icons.science_rounded,
        accent: AppAccents.amber,
        route: '/combining',
        push: true,
      ),
    ];

    return Scaffold(
      appBar: GlassAppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.text_fields_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                strings.appTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: strings.cardMegaBrowserTitle,
            onPressed: () => context.push('/mega-browser'),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: ListView(
        key: const PageStorageKey('home-list'),
        primary: false,
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.navClearance,
        ),
        children: [
          // Editorial Hero Card
          GlassSurface(
            padding: EdgeInsets.zero,
            radius: AppSpacing.radiusHero,
            blurEnabled: false,
            gradient: isDark
                ? AppColors.heroDarkGradient
                : AppLightColors.heroLightGradient,
            borderColor: const Color(0x4DFFFFFF),
            shadows: [
              BoxShadow(
                color: const Color(0xFF4F46E5)
                    .withValues(alpha: isDark ? 0.34 : 0.22),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
            child: Stack(
              children: [
                // Subtle decorative glyph watermark in top-right corner
                Positioned(
                  right: -6,
                  top: -8,
                  child: IgnorePointer(
                    child: Text(
                      '亗',
                      style: unicodeTextStyle(
                        fontSize: 108,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          StatusPill(
                            label: 'OFFLINE STUDIO',
                            color: Colors.white,
                            icon: Icons.bolt_rounded,
                          ),
                          SizedBox(width: 8),
                          StatusPill(
                            label: '3,890+ SYMBOLS',
                            color: Color(0xFF38BDF8),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        strings.heroTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.heroSubtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.84),
                          fontSize: 13.5,
                          height: 1.42,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _HeroActionButton(
                              label: strings.cardStudioTitle,
                              icon: Icons.auto_awesome_rounded,
                              primary: true,
                              onTap: () => context.go('/studio'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HeroActionButton(
                              label: strings.cardPadTitle,
                              icon: Icons.edit_rounded,
                              primary: false,
                              onTap: () => context.go('/composer'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Featured Banner — Mega Decorative Browser
          GlassSurface(
            padding: EdgeInsets.zero,
            radius: AppSpacing.radiusCard,
            blurEnabled: false,
            borderColor: AppAccents.cyan.withValues(alpha: isDark ? 0.36 : 0.3),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              onTap: () => context.push('/mega-browser'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const IconBadge(
                      icon: Icons.manage_search_rounded,
                      color: AppAccents.cyan,
                      size: 46,
                      iconSize: 23,
                      radius: 14,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  strings.cardMegaBrowserTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const StatusPill(
                                label: 'PRO',
                                color: AppAccents.cyan,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            strings.cardMegaBrowserSubtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: secondaryText,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: strings.quickAccess,
            accentColor: scheme.primary,
          ),
          const SizedBox(height: AppSpacing.ms),

          // 2-Column Bento Workspace Grid
          GridView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: primaryTools.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.ms,
              mainAxisSpacing: AppSpacing.ms,
              childAspectRatio: 1.24,
            ),
            itemBuilder: (context, index) {
              final tool = primaryTools[index];
              return _BentoToolCard(
                title: tool.title,
                subtitle: tool.subtitle,
                icon: tool.icon,
                accent: tool.accent,
                onTap: () => tool.push
                    ? context.push(tool.route)
                    : context.go(tool.route),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.label,
    required this.icon,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = primary ? Colors.white : Colors.white.withValues(alpha: 0.16);
    final fg = primary ? const Color(0xFF312E81) : Colors.white;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: primary
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.34),
                    width: 0.9,
                  ),
                ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoToolCard extends StatelessWidget {
  const _BentoToolCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondaryText = scheme.onSurfaceVariant;
    return GlassSurface(
      padding: EdgeInsets.zero,
      radius: AppSpacing.radiusCard,
      blurEnabled: false,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(
                    icon: icon,
                    color: accent,
                    size: 38,
                    iconSize: 19,
                    radius: 11,
                  ),
                  Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: secondaryText.withValues(alpha: 0.7),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.3,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
