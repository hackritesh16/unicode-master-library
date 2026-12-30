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
    final secondaryText = colorScheme.onSurfaceVariant;

    final canInstall = state.installedVersion == null &&
        (state.status == UnicodeDbStatus.notInstalled ||
            state.status == UnicodeDbStatus.failed);
    final updateAvailable = state.status == UnicodeDbStatus.ready &&
        state.latestVersion != null &&
        state.latestVersion != state.installedVersion;

    final (statusLabel, statusColor, statusIcon) = switch (state.status) {
      UnicodeDbStatus.ready => (
          'READY',
          AppAccents.emerald,
          Icons.check_circle_rounded,
        ),
      UnicodeDbStatus.installing => (
          'SYNCING',
          AppAccents.cyan,
          Icons.downloading_rounded,
        ),
      UnicodeDbStatus.failed => (
          'ERROR',
          colorScheme.error,
          Icons.error_outline_rounded,
        ),
      UnicodeDbStatus.checking => (
          'CHECKING',
          secondaryText,
          Icons.hourglass_top_rounded,
        ),
      UnicodeDbStatus.notInstalled => (
          'OPTIONAL',
          AppAccents.amber,
          Icons.cloud_download_outlined,
        ),
    };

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
          AppSpacing.navClearance,
        ),
        children: [
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(
                      icon: Icons.palette_outlined,
                      color: AppAccents.violet,
                      size: 34,
                      iconSize: 18,
                      radius: 10,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        strings.appearanceSection,
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.ms),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(strings.themeDark),
                        icon: const Icon(Icons.dark_mode_outlined, size: 17),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(strings.themeLight),
                        icon: const Icon(Icons.light_mode_outlined, size: 17),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(strings.themeSystem),
                        icon: const Icon(Icons.brightness_auto_outlined,
                            size: 17),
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
          const SizedBox(height: AppSpacing.ms),
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(
                      icon: Icons.translate_rounded,
                      color: AppAccents.cyan,
                      size: 34,
                      iconSize: 18,
                      radius: 10,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        strings.languageSection,
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.ms),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'en',
                        label: Text(strings.languageEnglish),
                        icon: const Icon(Icons.abc_rounded, size: 19),
                      ),
                      ButtonSegment(
                        value: 'hi',
                        label: Text(strings.languageHindi),
                        icon: const Icon(Icons.language_rounded, size: 17),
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
          const SizedBox(height: AppSpacing.ms),
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(
                      icon: Icons.storage_rounded,
                      color: AppAccents.indigo,
                      size: 34,
                      iconSize: 18,
                      radius: 10,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        strings.unicodeDbSection,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    StatusPill(
                      label: statusLabel,
                      color: statusColor,
                      icon: statusIcon,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.ms),
                Text(
                  _statusLine(state, strings),
                  style: textTheme.bodyMedium?.copyWith(color: secondaryText),
                ),
                if (state.status == UnicodeDbStatus.installing) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(value: state.progress),
                  ),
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
                      FilledButton.icon(
                        onPressed: controller.install,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text(strings.downloadData),
                      ),
                    if (state.status == UnicodeDbStatus.ready)
                      OutlinedButton.icon(
                        onPressed: controller.checkForUpdate,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(strings.checkUpdates),
                      ),
                    if (updateAvailable)
                      FilledButton.icon(
                        onPressed: controller.install,
                        icon: const Icon(Icons.system_update_rounded, size: 18),
                        label: Text(strings.updateTo(state.latestVersion!)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.ms),
          GlassSurface(
            blurEnabled: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBadge(
                  icon: Icons.verified_user_outlined,
                  color: AppAccents.emerald,
                  size: 34,
                  iconSize: 18,
                  radius: 10,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.offlinePrivacyTitle,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        strings.offlinePrivacyBody,
                        style: textTheme.bodySmall
                            ?.copyWith(color: secondaryText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              strings.unicodeAttribution,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: secondaryText.withValues(alpha: 0.8),
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
