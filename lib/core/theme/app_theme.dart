import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'unicode_fonts.dart';

/// Builds the app-wide dark Material 3 studio theme.
///
/// Scaffolds are transparent on purpose: `GlassBackground` (installed through
/// `MaterialApp.builder`) paints the ambient backdrop behind every screen so
/// glass surfaces have depth without overpowering text contrast.
ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.secondary,
    onSecondary: Color(0xFF061522),
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    surfaceContainerLowest: AppColors.background,
    surfaceContainerLow: AppColors.backgroundElevated,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHighest,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineSubtle,
    error: AppColors.error,
    onError: Color(0xFF1F0A0A),
  );

  return _buildStudioTheme(
    scheme: scheme,
    brightness: Brightness.dark,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    surface: AppColors.surface,
    surfaceHigh: AppColors.surfaceHigh,
    outline: AppColors.outline,
    inputFill: const Color(0xCC121424),
    snackBarBg: AppColors.surfaceHighest,
    snackBarFg: AppColors.textPrimary,
  );
}

/// Builds the app-wide light Material 3 studio theme paired with the soft
/// ambient backdrop in `GlassBackground`.
ThemeData buildLightTheme() {
  const scheme = ColorScheme.light(
    primary: AppLightColors.primary,
    onPrimary: Colors.white,
    secondary: AppLightColors.secondary,
    onSecondary: Colors.white,
    surface: AppLightColors.surface,
    onSurface: AppLightColors.textPrimary,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppLightColors.background,
    surfaceContainer: AppLightColors.backgroundElevated,
    surfaceContainerHigh: AppLightColors.surfaceHigh,
    surfaceContainerHighest: AppLightColors.surfaceHighest,
    onSurfaceVariant: AppLightColors.textSecondary,
    outline: AppLightColors.outline,
    outlineVariant: AppLightColors.outlineSubtle,
    error: AppLightColors.error,
    onError: Colors.white,
  );

  return _buildStudioTheme(
    scheme: scheme,
    brightness: Brightness.light,
    textPrimary: AppLightColors.textPrimary,
    textSecondary: AppLightColors.textSecondary,
    surface: AppLightColors.surface,
    surfaceHigh: AppLightColors.surfaceHigh,
    outline: AppLightColors.outline,
    inputFill: const Color(0xF2FFFFFF),
    snackBarBg: AppLightColors.textPrimary,
    snackBarFg: Colors.white,
  );
}

ThemeData _buildStudioTheme({
  required ColorScheme scheme,
  required Brightness brightness,
  required Color textPrimary,
  required Color textSecondary,
  required Color surface,
  required Color surfaceHigh,
  required Color outline,
  required Color inputFill,
  required Color snackBarBg,
  required Color snackBarFg,
}) {
  final isDark = brightness == Brightness.dark;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
  );

  final textTheme = base.textTheme
      .apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
        fontFamilyFallback: unicodeFontFallback,
      )
      .copyWith(
        headlineSmall: TextStyle(
          color: textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          height: 1.2,
          fontFamilyFallback: unicodeFontFallback,
        ),
        titleLarge: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          height: 1.25,
          fontFamilyFallback: unicodeFontFallback,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          height: 1.3,
          fontFamilyFallback: unicodeFontFallback,
        ),
        titleSmall: TextStyle(
          color: textPrimary,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.05,
          fontFamilyFallback: unicodeFontFallback,
        ),
        bodyMedium: TextStyle(
          color: textPrimary,
          fontSize: 14,
          height: 1.42,
          fontFamilyFallback: unicodeFontFallback,
        ),
        bodySmall: TextStyle(
          color: textSecondary,
          fontSize: 12,
          height: 1.38,
          fontFamilyFallback: unicodeFontFallback,
        ),
        labelLarge: TextStyle(
          color: textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.15,
          fontFamilyFallback: unicodeFontFallback,
        ),
      );

  final borderColor =
      isDark ? const Color(0x33FFFFFF) : outline.withValues(alpha: 0.9);
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
    borderSide: BorderSide(color: borderColor, width: 1),
  );

  return base.copyWith(
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: TextStyle(
        color: textPrimary,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        fontFamilyFallback: unicodeFontFallback,
      ),
      iconTheme: IconThemeData(color: textPrimary, size: 22),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: TextStyle(color: textSecondary, fontSize: 13.5),
      floatingLabelStyle: TextStyle(
        color: scheme.primary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(
        color: textSecondary.withValues(alpha: 0.8),
        fontSize: 13.5,
      ),
      prefixIconColor: textSecondary,
      suffixIconColor: textSecondary,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        borderSide: BorderSide(color: scheme.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
          ),
        ),
        side: WidgetStatePropertyAll(BorderSide(color: borderColor, width: 1)),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary.withValues(alpha: isDark ? 0.28 : 0.14);
          }
          return isDark ? const Color(0x66151726) : const Color(0xD9FFFFFF);
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? Colors.white : scheme.primary;
          }
          return textSecondary;
        }),
        textStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 12.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
          );
        }),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor:
          isDark ? const Color(0x88181B2C) : const Color(0xFFFFFFFF),
      selectedColor: scheme.primary.withValues(alpha: isDark ? 0.3 : 0.15),
      checkmarkColor: isDark ? Colors.white : scheme.primary,
      side: BorderSide(color: borderColor, width: 0.9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      labelStyle: TextStyle(
        color: textPrimary,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: TextStyle(
        color: isDark ? Colors.white : scheme.primary,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        ),
        textStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        side: BorderSide(color: borderColor, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        ),
        foregroundColor: textPrimary,
        backgroundColor:
            isDark ? const Color(0x331B1D2E) : const Color(0xBFFFFFFF),
        textStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        textStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.white;
        return isDark ? const Color(0xFFAEB4CC) : const Color(0xFFFFFFFF);
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return isDark ? const Color(0xFF282C42) : const Color(0xFFCBD5E1);
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return isDark ? const Color(0x33FFFFFF) : const Color(0x220F172A);
      }),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: isDark ? Colors.white : scheme.primary,
      unselectedLabelColor: textSecondary,
      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      unselectedLabelStyle:
          const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: borderColor,
      indicator: UnderlineTabIndicator(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        borderSide: BorderSide(color: scheme.primary, width: 2.5),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? AppColors.surface : AppLightColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.65 : 0.42),
      showDragHandle: true,
      dragHandleColor: isDark ? const Color(0x55FFFFFF) : const Color(0x330F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusSheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: isDark ? AppColors.surfaceHigh : AppLightColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: borderColor, width: 0.9),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: isDark ? AppColors.surfaceHigh : AppLightColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 0.9),
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        side: BorderSide(color: borderColor, width: 0.9),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: textSecondary,
      textColor: textPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: borderColor,
      thickness: 0.8,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: surfaceHigh,
      linearMinHeight: 6,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 4,
      backgroundColor: scheme.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      backgroundColor: snackBarBg,
      contentTextStyle: TextStyle(
        color: snackBarFg,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark ? const Color(0x33FFFFFF) : Colors.transparent,
        ),
      ),
    ),
    dividerColor: outline,
  );
}
