import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';

const _themeModeKey = 'app_theme_mode_v1';
const _localeCodeKey = 'app_locale_v1';

/// User-configurable global app preferences (theme mode and UI language).
class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.dark,
    this.localeCode = 'en',
  });

  final ThemeMode themeMode;
  final String localeCode;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? localeCode,
  }) =>
      AppSettingsState(
        themeMode: themeMode ?? this.themeMode,
        localeCode: localeCode ?? this.localeCode,
      );
}

class AppSettingsController extends StateNotifier<AppSettingsState> {
  AppSettingsController({bool autoLoad = true})
      : super(const AppSettingsState()) {
    if (autoLoad) {
      _load();
    }
  }

  SharedPreferences? _prefs;

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> _load() async {
    try {
      final prefs = await _ensurePrefs();
      final rawTheme = prefs.getString(_themeModeKey);
      final rawLocale = prefs.getString(_localeCodeKey);
      if (!mounted) return;
      state = AppSettingsState(
        themeMode: _parseThemeMode(rawTheme),
        localeCode: rawLocale == 'hi' ? 'hi' : 'en',
      );
    } catch (_) {
      // Fall back to defaults in test environments without mocked preferences.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    try {
      final prefs = await _ensurePrefs();
      await prefs.setString(_themeModeKey, _serializeThemeMode(mode));
    } catch (_) {
      // Keep the in-memory update even if persistence is unavailable.
    }
  }

  Future<void> setLocaleCode(String code) async {
    final normalized = code == 'hi' ? 'hi' : 'en';
    state = state.copyWith(localeCode: normalized);
    try {
      final prefs = await _ensurePrefs();
      await prefs.setString(_localeCodeKey, normalized);
    } catch (_) {
      // Keep the in-memory update even if persistence is unavailable.
    }
  }

  static ThemeMode _parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      case 'dark':
      default:
        return ThemeMode.dark;
    }
  }

  static String _serializeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.system:
        return 'system';
      case ThemeMode.dark:
        return 'dark';
    }
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsController, AppSettingsState>(
  (ref) => AppSettingsController(),
);

final appStringsProvider = Provider<AppStrings>(
  (ref) => AppStrings.of(ref.watch(appSettingsProvider).localeCode),
);
