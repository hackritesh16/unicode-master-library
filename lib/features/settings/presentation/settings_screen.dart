import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../providers/unicode_db_provider.dart';
import '../../../shared/widgets/glass_widgets.dart';

String _statusLine(UnicodeDbState s, AppStrings strings) {
  switch (s.status) {
    case UnicodeDbStatus.checking:
      return strings.dbChecking;
    case UnicodeDbStatus.notInstalled:
      return strings.dbNotInstalled;
    case UnicodeDbStatus.installing:
      return s.stage;
    case UnicodeDbStatus.ready:
      return strings.dbReady(s.installedVersion ?? '', s.characterCount);
    case UnicodeDbStatus.failed:
      return strings.dbFailed;
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(unicodeDbControllerProvider);
    final controller = ref.read(unicodeDbControllerProvider.notifier);
    final appSettings = ref.watch(appSettingsProvider);
    final appSettingsController = ref.read(appSettingsProvider.notifier);
    final strings = ref.watch(appStringsProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final secondaryText = colorScheme.onSurface.withValues(alpha: 0.7);

    final canInstall = state.installedVersion == null &&
        (state.status == UnicodeDbStatus.notInstalled ||
            state.status == UnicodeDbStatus.failed);
    final updateAvailable = state.status == UnicodeDbStatus.ready &&
        state.latestVersion != null &&
        state.latestVersion != state.installedVersion;

    return Scaffold(
      appBar: GlassAppBar(title: Text(strings.settingsTitle)),
      body: ListView(
        key: const PageStorageKey('settings-list'),
        primary: false,
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          110,
        ),
        children: [
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.appearanceSection, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(strings.themeDark),
                        icon: const Icon(Icons.dark_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(strings.themeLight),
                        icon: const Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(strings.themeSystem),
                        icon: const Icon(Icons.brightness_auto_outlined),
                      ),
                    ],
                    selected: {appSettings.themeMode},
                    onSelectionChanged: (selection) =>
                        appSettingsController.setThemeMode(selection.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.languageSection, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'en',
                        label: Text(strings.languageEnglish),
                        icon: const Icon(Icons.translate_rounded),
                      ),
                      ButtonSegment(
                        value: 'hi',
                        label: Text(strings.languageHindi),
                        icon: const Icon(Icons.language_rounded),
                      ),
                    ],
                    selected: {appSettings.localeCode},
                    onSelectionChanged: (selection) =>
                        appSettingsController.setLocaleCode(selection.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.unicodeDbSection, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _statusLine(state, strings),
                  style: textTheme.bodyMedium?.copyWith(color: secondaryText),
                ),
                if (state.status == UnicodeDbStatus.installing) ...[
                  const SizedBox(height: AppSpacing.md),
                  LinearProgressIndicator(value: state.progress),
                ],
                if (state.error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    state.error!,
                    style:
                        textTheme.bodySmall?.copyWith(color: colorScheme.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (canInstall)
                      FilledButton(
                        onPressed: controller.install,
                        child: Text(strings.downloadData),
                      ),
                    if (state.status == UnicodeDbStatus.ready)
                      OutlinedButton(
                        onPressed: controller.checkForUpdate,
                        child: Text(strings.checkUpdates),
                      ),
                    if (updateAvailable)
                      FilledButton(
                        onPressed: controller.install,
                        child: Text(strings.updateTo(state.latestVersion!)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.offlinePrivacyTitle, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.offlinePrivacyBody,
                  style: textTheme.bodySmall?.copyWith(color: secondaryText),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            strings.unicodeAttribution,
            style: textTheme.bodySmall?.copyWith(color: secondaryText),
          ),
        ],
      ),
    );
  }
}
