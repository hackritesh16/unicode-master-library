import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// App-wide ambient background: a refined obsidian-indigo (dark) or crisp
/// alabaster-slate (light) canvas with soft atmospheric light blooms. Static
/// and isolated in a [RepaintBoundary] so scrolling stays silky-smooth.
class GlassBackground extends StatelessWidget {
  const GlassBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: _AmbientBackdrop(isDark: isDark)),
        child,
      ],
    );
  }
}

class _AmbientBackdrop extends StatelessWidget {
  const _AmbientBackdrop({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final gradientColors = isDark
        ? const [Color(0xFF0C0D1A), Color(0xFF07070D), Color(0xFF090A14)]
        : const [Color(0xFFF3F6FF), Color(0xFFF6F8FC), Color(0xFFEDF2FA)];
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
          ),
        ),
        _GlowOrb(
          alignment: const Alignment(-1.15, -0.9),
          size: 460,
          color: const Color(0xFF7C3AED),
          opacity: isDark ? 0.28 : 0.10,
        ),
        _GlowOrb(
          alignment: const Alignment(1.2, -0.25),
          size: 420,
          color: const Color(0xFF0EA5E9),
          opacity: isDark ? 0.18 : 0.08,
        ),
        _GlowOrb(
          alignment: const Alignment(-0.4, 1.15),
          size: 480,
          color: const Color(0xFF4F46E5),
          opacity: isDark ? 0.16 : 0.07,
        ),
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.alignment,
    required this.size,
    required this.color,
    required this.opacity,
  });

  final Alignment alignment;
  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: opacity),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted-glass surface that adapts cleanly to dark and light studio themes.
///
/// Uses a restrained translucent fill, subtle top specular sheen, and a crisp
/// 1px gradient rim so surfaces separate cleanly without harsh white boxes.
/// Set [blurEnabled] to false inside scrolling lists for 60fps performance.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(12),
    this.radius = AppSpacing.radiusCard,
    this.blurEnabled = true,
    this.blurSigma = 14,
    this.tint,
    this.gradient,
    this.borderColor,
    this.shadows,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool blurEnabled;
  final double blurSigma;
  final Color? tint;
  final Gradient? gradient;
  final Color? borderColor;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedTint = tint ??
        (isDark ? const Color(0xB8141626) : const Color(0xEBFFFFFF));
    final resolvedBorder = borderColor ??
        (isDark ? const Color(0x2BFFFFFF) : const Color(0xB8CBD5E1));
    final highlightOverlay =
        isDark ? const Color(0x14FFFFFF) : const Color(0x55FFFFFF);
    final sheenTop =
        isDark ? const Color(0x12FFFFFF) : const Color(0x40FFFFFF);
    final shape = BorderRadius.circular(radius);

    Widget glass = DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(highlightOverlay, resolvedTint),
                resolvedTint,
              ],
            ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [sheenTop, const Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );

    if (blurEnabled) {
      glass = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: glass,
      );
    }

    final clipped = ClipRRect(
      borderRadius: shape,
      child: CustomPaint(
        foregroundPainter:
            _GlassRimPainter(radius: radius, color: resolvedBorder),
        child: glass,
      ),
    );

    if (shadows == null || shadows!.isEmpty) {
      return clipped;
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadows,
      ),
      child: clipped,
    );
  }
}

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = (Offset.zero & size).deflate(0.5);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.max(radius - 0.5, 0)),
    );
    final bright = color.withValues(alpha: math.min(1.0, color.a * 1.8));
    final faint = color.withValues(alpha: color.a * 0.35);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bright, faint, faint, color],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
}

/// Consistent frosted app bar with a crisp bottom hairline.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    required this.title,
    super.key,
    this.actions,
    this.leading,
    this.blurEnabled = true,
  });

  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool blurEnabled;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0x1FFFFFFF) : const Color(0x99D6DCEB),
            width: 0.7,
          ),
        ),
      ),
      child: GlassSurface(
        padding: EdgeInsets.zero,
        radius: 0,
        blurEnabled: blurEnabled,
        blurSigma: 14,
        tint: isDark ? const Color(0xA6090A14) : const Color(0xE8F8FAFC),
        borderColor: Colors.transparent,
        child: AppBar(
          title: title,
          actions: actions,
          leading: leading,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
    );
  }
}

/// Crisp primary/secondary action button matching the studio glass language.
class GlassButton extends StatelessWidget {
  const GlassButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;
    final scheme = Theme.of(context).colorScheme;
    final foreground = filled
        ? Colors.white
        : (isDark ? AppColors.textPrimary : AppLightColors.textPrimary);
    final border = filled
        ? const Color(0x55FFFFFF)
        : (isDark ? const Color(0x33FFFFFF) : const Color(0x99CBD5E1));

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GlassSurface(
        padding: EdgeInsets.zero,
        radius: AppSpacing.radiusInput,
        blurEnabled: false,
        gradient: filled
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [scheme.primary, AppColors.accent],
              )
            : null,
        tint: filled
            ? null
            : (isDark ? const Color(0x4D1E2136) : const Color(0xE6FFFFFF)),
        borderColor: border,
        shadows: filled && enabled
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: foreground),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Consistent uppercase section heading with an optional accent indicator and
/// trailing widget (e.g. count or action link).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    super.key,
    this.trailing,
    this.accentColor,
  });

  final String title;
  final Widget? trailing;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = scheme.onSurfaceVariant;
    return Row(
      children: [
        if (accentColor != null) ...[
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: secondary,
                  letterSpacing: 1.15,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Compact rounded badge housing a vector icon with a soft tinted backing.
class IconBadge extends StatelessWidget {
  const IconBadge({
    required this.icon,
    required this.color,
    super.key,
    this.size = 40,
    this.iconSize = 20,
    this.radius = 12,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.34 : 0.24),
          width: 0.9,
        ),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: isDark ? Color.lerp(color, Colors.white, 0.22)! : color,
      ),
    );
  }
}

/// Small semantic pill badge for status, slot limits, or counts.
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.color,
    super.key,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? Color.lerp(color, Colors.white, 0.25)! : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.38 : 0.26),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}
