import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ChatGPT-style fast scroll navigation overlay for any long list, grid, or
/// custom scroll view.
///
/// Renders:
/// - A sleek right-edge vertical slider rail with instant Top (▲) and
///   Bottom (▼) buttons plus a draggable pill thumb for 1:1 scrubbing.
/// - A floating circular down-arrow button that smoothly glides to the bottom
///   whenever the user is away from the end of the scrollable content.
///
/// Scroll metrics are stored in a [ValueNotifier] so scrolling never triggers
/// parent widget rebuilds.
class FastScrollOverlay extends StatefulWidget {
  const FastScrollOverlay({
    required this.controller,
    required this.child,
    this.topInset = 8,
    this.bottomInset = 16,
    this.railRight = 4,
    this.alwaysShowRail = false,
    this.showFloatingDownButton = true,
    this.scrollableThreshold = 100,
    this.nearBottomThreshold = 28,
    this.floatingDownRight = 38,
    this.topButtonKey,
    this.bottomButtonKey,
    this.sliderKey,
    this.floatingDownKey,
    super.key,
  });

  final ScrollController controller;
  final Widget child;
  final double topInset;
  final double bottomInset;
  final double railRight;
  final bool alwaysShowRail;
  final bool showFloatingDownButton;
  final double scrollableThreshold;
  final double nearBottomThreshold;
  final double floatingDownRight;
  final Key? topButtonKey;
  final Key? bottomButtonKey;
  final Key? sliderKey;
  final Key? floatingDownKey;

  @override
  State<FastScrollOverlay> createState() => _FastScrollOverlayState();
}

@immutable
class _FastScrollMetrics {
  const _FastScrollMetrics({
    required this.fraction,
    required this.scrollable,
    required this.nearBottom,
  });

  static const initial = _FastScrollMetrics(
    fraction: 0.0,
    scrollable: false,
    nearBottom: true,
  );

  final double fraction;
  final bool scrollable;
  final bool nearBottom;

  @override
  bool operator ==(Object other) =>
      other is _FastScrollMetrics &&
      (other.fraction - fraction).abs() < 0.001 &&
      other.scrollable == scrollable &&
      other.nearBottom == nearBottom;

  @override
  int get hashCode => Object.hash(
        (fraction * 1000).round(),
        scrollable,
        nearBottom,
      );
}

class _FastScrollOverlayState extends State<FastScrollOverlay> {
  final ValueNotifier<_FastScrollMetrics> _metrics =
      ValueNotifier<_FastScrollMetrics>(_FastScrollMetrics.initial);
  bool _dragging = false;
  bool? _lastBoundaryHit;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(covariant FastScrollOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    _metrics.dispose();
    super.dispose();
  }

  void _sync() {
    if (!mounted || !widget.controller.hasClients) return;
    final pos = widget.controller.position;
    if (!pos.hasContentDimensions) return;
    final max = pos.maxScrollExtent;
    final pixels = pos.pixels;
    final scrollable = max > widget.scrollableThreshold;
    final fraction = max <= 0 ? 0.0 : (pixels / max).clamp(0.0, 1.0);
    final nearBottom = max - pixels <= widget.nearBottomThreshold;
    _metrics.value = _FastScrollMetrics(
      fraction: fraction,
      scrollable: scrollable,
      nearBottom: nearBottom,
    );
  }

  void _jumpToFraction(double rawFraction) {
    if (!widget.controller.hasClients) return;
    final pos = widget.controller.position;
    if (!pos.hasContentDimensions || pos.maxScrollExtent <= 0) return;
    final f = rawFraction.clamp(0.0, 1.0);
    final target = f * pos.maxScrollExtent;
    widget.controller.jumpTo(target);
    _metrics.value = _FastScrollMetrics(
      fraction: f,
      scrollable: pos.maxScrollExtent > widget.scrollableThreshold,
      nearBottom:
          pos.maxScrollExtent - target <= widget.nearBottomThreshold,
    );

    final hitBoundary = f == 0.0 || f == 1.0;
    if (hitBoundary && _lastBoundaryHit != true) {
      HapticFeedback.selectionClick();
    }
    _lastBoundaryHit = hitBoundary;
  }

  void _jumpTop() {
    if (!widget.controller.hasClients) return;
    final pos = widget.controller.position;
    if (!pos.hasContentDimensions) return;
    HapticFeedback.selectionClick();
    widget.controller.jumpTo(0);
    _sync();
  }

  void _jumpBottomInstant() {
    if (!widget.controller.hasClients) return;
    final pos = widget.controller.position;
    if (!pos.hasContentDimensions) return;
    HapticFeedback.selectionClick();
    widget.controller.jumpTo(pos.maxScrollExtent);
    _sync();
  }

  void _smoothJumpBottom() {
    if (!widget.controller.hasClients) return;
    final pos = widget.controller.position;
    if (!pos.hasContentDimensions) return;
    HapticFeedback.lightImpact();
    widget.controller.animateTo(
      pos.maxScrollExtent,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final railBg = isDark ? const Color(0x99141422) : const Color(0xD9F8FAFC);
    final railBorder =
        isDark ? const Color(0x40FFFFFF) : const Color(0x88CBD5E1);
    final iconColor = isDark ? Colors.white : primary;
    final fabBg = isDark ? const Color(0xE61E1E32) : const Color(0xF5FFFFFF);

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _sync();
        return false;
      },
      child: Stack(
        children: [
          widget.child,
          if (widget.showFloatingDownButton)
            Positioned(
              right: widget.floatingDownRight,
              bottom: widget.bottomInset + 4,
              child: ValueListenableBuilder<_FastScrollMetrics>(
                valueListenable: _metrics,
                builder: (context, m, _) {
                  final show = m.scrollable && !m.nearBottom;
                  return IgnorePointer(
                    ignoring: !show,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      opacity: show ? 1.0 : 0.0,
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        scale: show ? 1.0 : 0.72,
                        child: Semantics(
                          button: true,
                          label: 'Scroll to bottom',
                          child: Material(
                            color: fabBg,
                            elevation: isDark ? 6 : 4,
                            shadowColor: Colors.black.withValues(alpha: 0.35),
                            shape: CircleBorder(
                              side: BorderSide(color: railBorder, width: 1),
                            ),
                            child: InkWell(
                              key: widget.floatingDownKey,
                              customBorder: const CircleBorder(),
                              onTap: _smoothJumpBottom,
                              child: SizedBox(
                                width: 38,
                                height: 38,
                                child: Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 20,
                                  color: iconColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          Positioned(
            right: widget.railRight,
            top: widget.topInset,
            bottom: widget.bottomInset,
            child: ValueListenableBuilder<_FastScrollMetrics>(
              valueListenable: _metrics,
              builder: (context, m, child) {
                final showRail = widget.alwaysShowRail || m.scrollable;
                return IgnorePointer(
                  ignoring: !showRail,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: showRail ? 1.0 : 0.0,
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 24,
                decoration: BoxDecoration(
                  color: railBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: railBorder, width: 0.8),
                ),
                child: Column(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Jump to top',
                      child: InkWell(
                        key: widget.topButtonKey,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                        onTap: _jumpTop,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Icon(
                            Icons.keyboard_arrow_up_rounded,
                            size: 18,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const thumbHeight = 36.0;
                          final trackHeight = constraints.maxHeight;
                          final travel = (trackHeight - thumbHeight)
                              .clamp(0.0, trackHeight);

                          void handlePointer(double localY) {
                            if (travel <= 0) return;
                            final f = ((localY - thumbHeight / 2) / travel)
                                .clamp(0.0, 1.0);
                            _jumpToFraction(f);
                          }

                          return GestureDetector(
                            key: widget.sliderKey,
                            behavior: HitTestBehavior.opaque,
                            onTapDown: (d) => handlePointer(d.localPosition.dy),
                            onVerticalDragStart: (_) {
                              _lastBoundaryHit = false;
                              setState(() => _dragging = true);
                            },
                            onVerticalDragUpdate: (d) =>
                                handlePointer(d.localPosition.dy),
                            onVerticalDragEnd: (_) {
                              _lastBoundaryHit = null;
                              setState(() => _dragging = false);
                            },
                            onVerticalDragCancel: () {
                              _lastBoundaryHit = null;
                              setState(() => _dragging = false);
                            },
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 3,
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0x33FFFFFF)
                                        : const Color(0x28000000),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                ValueListenableBuilder<_FastScrollMetrics>(
                                  valueListenable: _metrics,
                                  builder: (context, m, _) {
                                    final top = m.fraction * travel;
                                    return Positioned(
                                      top: top,
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 100),
                                        width: _dragging ? 10 : 7,
                                        height: thumbHeight,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              primary,
                                              Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: primary.withValues(
                                                alpha: _dragging ? 0.65 : 0.4,
                                              ),
                                              blurRadius: _dragging ? 8 : 5,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Jump to bottom',
                      child: InkWell(
                        key: widget.bottomButtonKey,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(14),
                        ),
                        onTap: _jumpBottomInstant,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
