import 'package:flutter/material.dart';

/// Three-layer design tokens for Unicode Master Library.
///
/// Layer 1: curated dark/light palette tokens.
/// Layer 2: semantic theme accessors (prefer `Theme.of(context).colorScheme`
///          inside widgets so dark and light modes always stay in sync).
/// Layer 3: spacing, radius, elevation, and motion scales.
abstract final class AppColors {
  // Obsidian-indigo studio dark palette (refined low-glare contrast).
  static const background = Color(0xFF07070D);
  static const backgroundElevated = Color(0xFF0C0D17);
  static const surface = Color(0xFF121320);
  static const surfaceHigh = Color(0xFF1B1D2E);
  static const surfaceHighest = Color(0xFF24273D);
  static const outline = Color(0xFF2B2F48);
  static const outlineSubtle = Color(0x1FFFFFFF);

  static const primary = Color(0xFF8B5CF6); // electric violet
  static const primarySoft = Color(0xFFA78BFA);
  static const secondary = Color(0xFF38BDF8); // crisp sky cyan
  static const accent = Color(0xFF6366F1); // studio indigo

  static const textPrimary = Color(0xFFF4F5FA);
  static const textSecondary = Color(0xFFA6ABC2);
  static const textTertiary = Color(0xFF777E99);

  static const error = Color(0xFFF87171);
  static const success = Color(0xFF34D399);
  static const warning = Color(0xFFFBBF24);

  static const accentGradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF4F46E5), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const heroDarkGradient = LinearGradient(
    colors: [Color(0xFF3B1D8E), Color(0xFF272270), Color(0xFF12345E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Design tokens for the crisp light Material 3 studio theme.
abstract final class AppLightColors {
  static const background = Color(0xFFF4F6FB);
  static const backgroundElevated = Color(0xFFECEFF8);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHigh = Color(0xFFF0F3FA);
  static const surfaceHighest = Color(0xFFE4E9F5);
  static const outline = Color(0xFFD6DCEB);
  static const outlineSubtle = Color(0x140F172A);

  static const primary = Color(0xFF6D28D9); // refined violet
  static const primarySoft = Color(0xFF7C3AED);
  static const secondary = Color(0xFF0284C7); // crisp ocean blue
  static const accent = Color(0xFF4F46E5);

  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const textTertiary = Color(0xFF64748B);

  static const error = Color(0xFFDC2626);
  static const success = Color(0xFF059669);
  static const warning = Color(0xFFD97706);

  static const heroLightGradient = LinearGradient(
    colors: [Color(0xFF5B21B6), Color(0xFF4338CA), Color(0xFF0369A1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Curated tool accents used consistently on Home Bento tiles and section
/// icon badges to make scanning effortless.
abstract final class AppAccents {
  static const violet = Color(0xFF8B5CF6);
  static const cyan = Color(0xFF06B6D4);
  static const indigo = Color(0xFF6366F1);
  static const emerald = Color(0xFF10B981);
  static const amber = Color(0xFFF59E0B);
  static const rose = Color(0xFFF43F5E);
  static const blue = Color(0xFF3B82F6);
}

/// 4/8dp spacing rhythm and component corner radii.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double ms = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const double radiusSm = 10;
  static const double radiusChip = 12;
  static const double radiusInput = 14;
  static const double radiusCard = 18;
  static const double radiusHero = 24;
  static const double radiusSheet = 26;

  /// Extra bottom inset so scroll content clears the floating glass nav bar.
  static const double navClearance = 104;
}

/// Shared motion tokens so micro-interactions feel cohesive app-wide.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration smooth = Duration(milliseconds: 300);
  static const Curve easeOut = Curves.easeOutCubic;
}
