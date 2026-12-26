import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/pad_logic.dart';

/// Lazy grid (or single-column list) of insertable characters. Tap inserts,
/// long press opens the details.
class PadGrid extends StatelessWidget {
  const PadGrid({
    required this.itemCount,
    required this.itemAt,
    required this.columns,
    required this.listMode,
    required this.onInsert,
    required this.onDetail,
    this.describe,
    this.emptyText = 'Nothing here yet.',
    super.key,
  });

  final int itemCount;
  final String Function(int index) itemAt;
  final int columns;
  final bool listMode;
  final ValueChanged<String> onInsert;
  final ValueChanged<String> onDetail;

  /// Text beside each character in list mode.
  final Future<String> Function(String value)? describe;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyText, textAlign: TextAlign.center),
        ),
      );
    }
    if (listMode) {
      return ListView.builder(
        itemCount: itemCount,
        itemBuilder: (context, index) {
          final value = itemAt(index);
          return ListTile(
            leading: Text(padGlyph(value), style: const TextStyle(fontSize: 24)),
            title: describe == null
                ? null
                : FutureBuilder<String>(
                    future: describe!(value),
                    builder: (context, snapshot) => Text(snapshot.data ?? ''),
                  ),
            onTap: () => onInsert(value),
            onLongPress: () => onDetail(value),
          );
        },
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(6),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        final value = itemAt(index);
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onInsert(value),
            onLongPress: () => onDetail(value),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  padGlyph(value),
                  style: const TextStyle(
                    fontSize: 26,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
