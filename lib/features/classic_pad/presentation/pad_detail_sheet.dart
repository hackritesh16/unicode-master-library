import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/unicode/code_point.dart';
import '../domain/pad_logic.dart';
import 'native_unicode_editor.dart';

/// Rows of the detail view from a repository detail map (which may be null
/// when the Unicode data is not installed).
List<(String, String)> detailRows(String value, Map<String, Object?>? detail) {
  final cps = value.runes.toList();
  final rows = <(String, String)>[
    ('Code point', formatCodePointSequence(cps)),
    ('UTF-8', cps.where(isUnicodeScalar).map(utf8Hex).join(' ')),
    (
      'UTF-16',
      value.codeUnits
          .map((u) => u.toRadixString(16).toUpperCase().padLeft(4, '0'))
          .join(' '),
    ),
    ('HTML', convertText(value, PadConversion.toHtml)),
  ];
  if (detail == null) return rows;
  const columns = {
    'Block': 'block',
    'Script': 'script',
    'Category': 'category',
    'Combining class': 'combining_class',
    'Unicode age': 'age',
    'East Asian width': 'east_asian_width',
    'Decomposition': 'decomposition',
    'Numeric value': 'numeric_value',
    'Uppercase': 'uppercase_mapping',
    'Lowercase': 'lowercase_mapping',
    'Titlecase': 'titlecase_mapping',
  };
  for (final column in columns.entries) {
    final text = '${detail[column.value] ?? ''}';
    if (text.isNotEmpty) rows.add((column.key, text));
  }
  for (final (label, key, field) in const [
    ('Aliases', 'aliases', 'alias'),
    ('Properties', 'properties', 'name'),
  ]) {
    final list = detail[key] as List?;
    if (list != null && list.isNotEmpty) {
      rows.add((label, list.map((e) => (e as Map)[field]).join(', ')));
    }
  }
  return rows;
}

/// Compact character detail sheet with an expand/collapse arrow for full
/// Unicode metadata. Opens small so Classic Pad remains visible behind it.
class PadDetailSheet extends StatefulWidget {
  const PadDetailSheet({
    required this.value,
    required this.detail,
    required this.onInsert,
    required this.onCopy,
    required this.onFavorite,
    this.onShowInList,
    this.useDeviceFont = false,
    this.useNativeGlyph = true,
    super.key,
  });

  final String value;
  final Map<String, Object?>? detail;
  final VoidCallback onInsert;
  final VoidCallback onCopy;
  final VoidCallback onFavorite;

  /// Jumps Classic Pad's List tab straight to this character's block and
  /// highlights the character cell.
  final VoidCallback? onShowInList;
  final bool useDeviceFont;
  final bool useNativeGlyph;

  @override
  State<PadDetailSheet> createState() => _PadDetailSheetState();
}

class _PadDetailSheetState extends State<PadDetailSheet> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final name = widget.detail?['name'] as String?;
    final block = widget.detail?['block'] as String?;
    final codePointText = formatCodePointSequence(widget.value.runes);
    final colorScheme = Theme.of(context).colorScheme;
    final secondary = colorScheme.onSurface.withValues(alpha: 0.7);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rows = detailRows(widget.value, widget.detail);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Compact header: glyph on checkerboard beside name, code point
              // and tappable block link.
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CustomPaint(
                        painter: _Checkerboard(isDark: isDark),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: NativeUnicodeGlyph(
                            text: padGlyph(widget.value),
                            fontSize: 42,
                            color: colorScheme.onSurface,
                            useDeviceFont: widget.useDeviceFont,
                            useNative: widget.useNativeGlyph,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (name != null)
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        const SizedBox(height: 2),
                        SelectableText(
                          codePointText,
                          style: TextStyle(
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        if (block != null && block.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          InkWell(
                            key: const Key('pad-detail-block-link'),
                            onTap: widget.onShowInList,
                            borderRadius: BorderRadius.circular(6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    block,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: widget.onShowInList != null
                                          ? colorScheme.primary
                                          : secondary,
                                      fontSize: 12,
                                      decoration: widget.onShowInList != null
                                          ? TextDecoration.underline
                                          : TextDecoration.none,
                                    ),
                                  ),
                                ),
                                if (widget.onShowInList != null)
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton(
                    onPressed: widget.onInsert,
                    child: const Text('Insert'),
                  ),
                  OutlinedButton(
                    onPressed: widget.onCopy,
                    child: const Text('Copy'),
                  ),
                  OutlinedButton(
                    onPressed: widget.onFavorite,
                    child: const Text('Favorite'),
                  ),
                  if (widget.onShowInList != null)
                    OutlinedButton.icon(
                      key: const Key('pad-detail-show-in-list'),
                      onPressed: widget.onShowInList,
                      icon: const Icon(Icons.my_location_rounded, size: 16),
                      label: const Text('Show in List'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Expand / collapse arrow for full metadata.
              InkWell(
                key: const Key('pad-detail-expand-toggle'),
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _expanded ? 'Hide details' : 'Full details',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0.0,
                        duration: AppMotion.standard,
                        curve: AppMotion.easeOut,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: colorScheme.primary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_expanded) ...[
                const Divider(height: 12),
                for (final (label, text) in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(
                            label,
                            style: TextStyle(color: secondary),
                          ),
                        ),
                        Expanded(
                          child: label == 'Block' && widget.onShowInList != null
                              ? InkWell(
                                  onTap: widget.onShowInList,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          text,
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: colorScheme.primary,
                                      ),
                                    ],
                                  ),
                                )
                              : SelectableText(text),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Checkerboard extends CustomPainter {
  const _Checkerboard({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 12.0;
    final paint = Paint()..color = isDark ? Colors.white10 : Colors.black12;
    for (var x = 0; x * cell < size.width; x++) {
      for (var y = 0; y * cell < size.height; y++) {
        if ((x + y).isEven) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Checkerboard oldDelegate) =>
      oldDelegate.isDark != isDark;
}
