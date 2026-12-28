import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'unicode_fonts.dart';

/// Builds the app-wide dark Material 3 theme.
///
/// Scaffolds are transparent on purpose: `GlassBackground` (installed through
/// `MaterialApp.builder`) paints the ambient backdrop behind every screen so
/// glass surfaces have something to blur.
ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.secondary,
    onSecondary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    outline: AppColors.outline,
    error: AppColors.error,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
      fontFamilyFallback: unicodeFontFallback,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Color(0x598B5CF6),
      height: 68,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: TextStyle(color: AppColors.textPrimary),
    ),
    dividerColor: AppColors.outline,
  );
}

/// Builds the app-wide light Material 3 theme paired with the light glass
/// ambient backdrop in `GlassBackground`.
ThemeData buildLightTheme() {
  const scheme = ColorScheme.light(
    primary: AppLightColors.primary,
    onPrimary: Colors.white,
    secondary: AppLightColors.secondary,
    onSecondary: Colors.white,
    surface: AppLightColors.surface,
    onSurface: AppLightColors.textPrimary,
    outline: AppLightColors.outline,
    error: AppLightColors.error,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppLightColors.textPrimary,
      displayColor: AppLightColors.textPrimary,
      fontFamilyFallback: unicodeFontFallback,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppLightColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppLightColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Color(0x337C3AED),
      height: 68,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppLightColors.textPrimary,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    dividerColor: AppLightColors.outline,
  );
}
