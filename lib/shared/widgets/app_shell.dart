import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_settings_provider.dart';
import 'glass_widgets.dart';

/// Compact floating glass bottom navigation bar with a finger-draggable liquid
/// glass sliding pill indicator.
///
/// Wrapping in [PopScope] prevents Android's Back button from exiting the app
/// directly while viewing a non-Home tab — Back navigates to Home first.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final items = <GlassNavItem>[
      GlassNavItem(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: strings.navHome,
      ),
      GlassNavItem(
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome_rounded,
        label: strings.navStudio,
      ),
      GlassNavItem(
        icon: Icons.edit_outlined,
        selectedIcon: Icons.edit_rounded,
        label: strings.navPad,
      ),
      GlassNavItem(
        icon: Icons.bookmarks_outlined,
        selectedIcon: Icons.bookmarks_rounded,
        label: strings.navLibrary,
      ),
      GlassNavItem(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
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
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: GlassSlideNavBar(
              key: const Key('glass-nav-bar'),
              selectedIndex: navigationShell.currentIndex,
              items: items,
              onSelected: (index) => navigationShell.goBranch(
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

class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Sleek 54px frosted glass bottom navigation bar supporting both tap and
/// horizontal finger-slide gestures to glide the glass selection pill.
class GlassSlideNavBar extends StatefulWidget {
  const GlassSlideNavBar({
    required this.selectedIndex,
    required this.items,
    required this.onSelected,
    super.key,
  });

  final int selectedIndex;
  final List<GlassNavItem> items;
  final ValueChanged<int> onSelected;

  @override
  State<GlassSlideNavBar> createState() => _GlassSlideNavBarState();
}

class _GlassSlideNavBarState extends State<GlassSlideNavBar> {
  double? _dragPos;
  int? _lastHapticIndex;

  int get _count => widget.items.length;

  void _handleDrag(Offset localPosition, double width) {
    if (_count == 0 || width <= 0) return;
    final slotWidth = width / _count;
    final raw = (localPosition.dx / slotWidth) - 0.5;
    final clamped = raw.clamp(0.0, (_count - 1).toDouble());
    final hovered = clamped.round().clamp(0, _count - 1);
    if (hovered != _lastHapticIndex) {
      _lastHapticIndex = hovered;
      HapticFeedback.selectionClick();
    }
    setState(() => _dragPos = clamped);
  }

  void _finishDrag() {
    final pos = _dragPos;
    _lastHapticIndex = null;
    if (pos == null) return;
    final target = pos.round().clamp(0, _count - 1);
    setState(() => _dragPos = null);
    if (target != widget.selectedIndex) {
      widget.onSelected(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeIndex =
        (_dragPos?.round() ?? widget.selectedIndex).clamp(0, _count - 1);
    final pos = _dragPos ?? widget.selectedIndex.toDouble();
    final isDragging = _dragPos != null;
    final activeColor =
        isDark ? Colors.white : Theme.of(context).colorScheme.primary;
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.65)
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: GlassSurface(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        radius: 27,
        blurSigma: 16,
        tint: isDark ? const Color(0xC20E101E) : const Color(0xEEF8FAFC),
        borderColor:
            isDark ? const Color(0x2EFFFFFF) : const Color(0xB8CBD5E1),
        child: SizedBox(
        height: 46,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            final slotWidth = totalWidth / _count;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) =>
                  _handleDrag(d.localPosition, totalWidth),
              onHorizontalDragUpdate: (d) =>
                  _handleDrag(d.localPosition, totalWidth),
              onHorizontalDragEnd: (_) => _finishDrag(),
              onHorizontalDragCancel: () => setState(() {
                _dragPos = null;
                _lastHapticIndex = null;
              }),
              child: Stack(
                children: [
                  // Animated liquid-glass sliding pill indicator.
                  AnimatedPositioned(
                    key: const Key('nav-sliding-pill'),
                    duration: isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    left: pos * slotWidth + 2,
                    top: 1,
                    bottom: 1,
                    width: (slotWidth - 4).clamp(24.0, totalWidth),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? const [Color(0x998B5CF6), Color(0x664F46E5)]
                              : const [Color(0x447C3AED), Color(0x283B82F6)],
                        ),
                        border: Border.all(
                          color: isDark
                              ? const Color(0x88FFFFFF)
                              : const Color(0xBBFFFFFF),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? const Color(0x558B5CF6)
                                : const Color(0x267C3AED),
                            blurRadius: isDragging ? 14 : 8,
                            spreadRadius: isDragging ? 1 : 0,
                          ),
                        ],
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                            colors: [Color(0x44FFFFFF), Color(0x00FFFFFF)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < _count; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == activeIndex,
                            label: widget.items[i].label,
                            child: GestureDetector(
                              key: Key('nav-item-$i'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (i != widget.selectedIndex) {
                                  HapticFeedback.selectionClick();
                                }
                                widget.onSelected(i);
                              },
                              child: Center(
                                child: AnimatedScale(
                                  duration: const Duration(milliseconds: 160),
                                  scale: i == activeIndex ? 1.04 : 0.96,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        i == activeIndex
                                            ? widget.items[i].selectedIcon
                                            : widget.items[i].icon,
                                        size: 19,
                                        color: i == activeIndex
                                            ? activeColor
                                            : inactiveColor,
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        widget.items[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          height: 1.05,
                                          fontWeight: i == activeIndex
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: i == activeIndex
                                              ? activeColor
                                              : inactiveColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    );
  }
}
