import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/unicode/code_point.dart';
import '../domain/pad_logic.dart';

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

/// Large view on a checkerboard plus everything known about the character.
class PadDetailSheet extends StatelessWidget {
  const PadDetailSheet({
    required this.value,
    required this.detail,
    required this.onInsert,
    required this.onCopy,
    required this.onFavorite,
    super.key,
  });

  final String value;
  final Map<String, Object?>? detail;
  final VoidCallback onInsert;
  final VoidCallback onCopy;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final name = detail?['name'] as String?;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          children: [
            SizedBox(
              width: 160,
              height: 160,
              child: CustomPaint(
                painter: const _Checkerboard(),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FittedBox(
                    child: Text(
                      padGlyph(value),
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
            if (name != null) ...[
              const SizedBox(height: 10),
              Text(
                name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(onPressed: onInsert, child: const Text('Insert')),
                OutlinedButton(onPressed: onCopy, child: const Text('Copy')),
                OutlinedButton(
                  onPressed: onFavorite,
                  child: const Text('Favorite'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final (label, text) in detailRows(value, detail))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: Text(
                        label,
                        style:
                            const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Expanded(child: SelectableText(text)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Checkerboard extends CustomPainter {
  const _Checkerboard();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 16.0;
    final paint = Paint()..color = Colors.white10;
    for (var x = 0; x * cell < size.width; x++) {
      for (var y = 0; y * cell < size.height; y++) {
        if ((x + y).isEven) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Checkerboard oldDelegate) => false;
}
