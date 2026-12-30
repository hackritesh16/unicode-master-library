import 'package:flutter/material.dart';

import '../../../core/text_design/combining_marks.dart';
import '../../../core/text_design/design_themes.dart';
import '../../../core/text_design/design_types.dart';
import '../../../core/text_design/text_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../features/classic_pad/presentation/native_unicode_editor.dart';
import '../../../services/export_formats.dart';
import '../../../shared/widgets/glass_widgets.dart';

/// Gallery-style showcase card for one generated Unicode design or font style.
///
/// Tapping anywhere on the card copies the text; compact trailing icons toggle
/// favorite, save to a custom collection, or inspect code points. Deliberately
/// blur-free so scrolling long result lists stays silky-smooth.
class DesignCard extends StatelessWidget {
  const DesignCard({
    required this.text,
    required this.caption,
    required this.isFavorite,
    required this.onCopy,
    required this.onFavorite,
    super.key,
    this.onDetails,
    this.onAddToCollection,
    this.hasCaution = false,
    this.useNativeText = false,
    this.isFeatured = false,
  });

  final String text;
  final String caption;
  final bool isFavorite;
  final bool hasCaution;
  final bool useNativeText;
  final bool isFeatured;
  final VoidCallback onCopy;
  final VoidCallback onFavorite;
  final VoidCallback? onDetails;
  final VoidCallback? onAddToCollection;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final secondary = scheme.onSurfaceVariant;
    final stageBg = isDark ? const Color(0x55080912) : const Color(0xFFF3F5FC);
    final hairline = isFeatured
        ? scheme.primary.withValues(alpha: isDark ? 0.34 : 0.25)
        : (isDark ? const Color(0x1CFFFFFF) : const Color(0xFFE2E8F0));

    return GlassSurface(
      blurEnabled: false,
      padding: EdgeInsets.zero,
      radius: AppSpacing.radiusCard,
      borderColor: isFeatured
          ? scheme.primary.withValues(alpha: isDark ? 0.55 : 0.45)
          : null,
      child: InkWell(
        onTap: onCopy,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: Column(
          children: [
            // Recessed preview stage lets complex marks breathe cleanly.
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: stageBg,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: hairline, width: 0.7),
              ),
              child: useNativeText
                  ? NativeUnicodeText(
                      text: text,
                      fontSize: 22,
                      height: 1.6,
                      color: scheme.onSurface,
                    )
                  : UnicodeRichText(
                      text: text,
                      textAlign: TextAlign.center,
                      fontSize: 22,
                      height: 1.6,
                      color: scheme.onSurface,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: secondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (hasCaution)
                    const Tooltip(
                      message: 'Some marks may render differently in other apps',
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppAccents.amber,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Copy',
                    visualDensity: VisualDensity.compact,
                    iconSize: 19,
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded),
                  ),
                  IconButton(
                    tooltip: isFavorite ? 'Remove favorite' : 'Add favorite',
                    visualDensity: VisualDensity.compact,
                    iconSize: 19,
                    onPressed: onFavorite,
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite ? AppAccents.rose : null,
                    ),
                  ),
                  if (onAddToCollection != null)
                    IconButton(
                      tooltip: 'Add to collection',
                      visualDensity: VisualDensity.compact,
                      iconSize: 20,
                      onPressed: onAddToCollection,
                      icon: const Icon(Icons.playlist_add_rounded),
                    ),
                  if (onDetails != null)
                    IconButton(
                      tooltip: 'Details',
                      visualDensity: VisualDensity.compact,
                      iconSize: 19,
                      onPressed: onDetails,
                      icon: const Icon(Icons.more_horiz_rounded),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Caption such as `Cute · Mathematical Bold + Script`.
String designCaption(GeneratedDesign design) {
  final theme = DesignThemes.byId(design.themeId)?.label ?? design.themeId;
  final fonts = [
    for (final id in design.fontIds) TextFonts.byId(id)?.label ?? id,
  ];
  return fonts.isEmpty ? theme : '$theme · ${fonts.join(' + ')}';
}

/// Result of the details sheet.
enum DesignAction { copy, copyCodePoints, share, addToCollection }

/// Shows code points, compatibility advice and actions for [design].
Future<DesignAction?> showDesignDetails(
  BuildContext context,
  GeneratedDesign design,
) {
  return showModalBottomSheet<DesignAction>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
      final secondary = scheme.onSurfaceVariant;
      final inspectorBg =
          isDark ? const Color(0xFF0A0B14) : const Color(0xFFF3F5FC);
      final inspectorBorder =
          isDark ? const Color(0x28FFFFFF) : const Color(0xFFD6DCEB);

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.92,
        minChildSize: 0.42,
        builder: (context, controller) {
          return ListView(
            controller: controller,
            physics: const ClampingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                decoration: BoxDecoration(
                  color: inspectorBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                  border: Border.all(color: inspectorBorder, width: 0.9),
                ),
                child: Column(
                  children: [
                    NativeUnicodeText(
                      text: design.text,
                      fontSize: 26,
                      height: 1.6,
                      maxLines: 4,
                      color: scheme.onSurface,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusPill(
                          label: designCaption(design),
                          color: scheme.primary,
                        ),
                        StatusPill(
                          label: '${design.graphemeCount} chars',
                          color: AppAccents.cyan,
                        ),
                        StatusPill(
                          label: '${design.codePoints.length} cp',
                          color: secondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      label: 'Copy',
                      icon: Icons.copy_rounded,
                      filled: true,
                      onPressed: () =>
                          Navigator.of(sheetContext).pop(DesignAction.copy),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassButton(
                      label: 'Share',
                      icon: Icons.share_rounded,
                      onPressed: () =>
                          Navigator.of(sheetContext).pop(DesignAction.share),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(sheetContext)
                      .pop(DesignAction.addToCollection),
                  icon: const Icon(Icons.playlist_add_rounded, size: 18),
                  label: const Text('Add to collection'),
                ),
              ),
              const SizedBox(height: 22),
              SectionHeader(
                title: 'CODE POINTS',
                accentColor: scheme.secondary,
                trailing: TextButton.icon(
                  onPressed: () => Navigator.of(sheetContext)
                      .pop(DesignAction.copyCodePoints),
                  icon: const Icon(Icons.copy_all_rounded, size: 16),
                  label: const Text('Copy all'),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: inspectorBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                  border: Border.all(color: inspectorBorder, width: 0.9),
                ),
                child: SelectableText(
                  ExportFormats.codePointsOf(design.text),
                  style: TextStyle(
                    color: scheme.secondary,
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(
                title: 'COMPATIBILITY',
                accentColor: AppAccents.amber,
              ),
              const SizedBox(height: 10),
              for (final warning in design.warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        warning.level == WarningLevel.caution
                            ? Icons.warning_amber_rounded
                            : Icons.info_outline_rounded,
                        size: 18,
                        color: warning.level == WarningLevel.caution
                            ? AppAccents.amber
                            : secondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          warning.message,
                          style: TextStyle(color: scheme.onSurface, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                renderingDisclaimer,
                style: TextStyle(color: secondary, fontSize: 12),
              ),
            ],
          );
        },
      );
    },
  );
}
