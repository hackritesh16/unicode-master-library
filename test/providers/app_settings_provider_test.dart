import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/providers/app_settings_provider.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults to dark theme and English locale', () {
    final controller = AppSettingsController(autoLoad: false);
    expect(controller.state.themeMode, ThemeMode.dark);
    expect(controller.state.localeCode, 'en');
  });

  test('persists theme mode and Hindi locale across controller instances',
      () async {
    final first = AppSettingsController();
    await first.setThemeMode(ThemeMode.light);
    await first.setLocaleCode('hi');

    final second = AppSettingsController();
    await Future<void>.delayed(Duration.zero);
    expect(second.state.themeMode, ThemeMode.light);
    expect(second.state.localeCode, 'hi');
  });

  test('unknown locale normalizes to English', () async {
    final controller = AppSettingsController();
    await controller.setLocaleCode('de');
    expect(controller.state.localeCode, 'en');
  });
}
