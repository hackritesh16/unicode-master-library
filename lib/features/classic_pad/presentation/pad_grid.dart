import 'package:flutter/material.dart';

import '../../../core/theme/unicode_fonts.dart';
import '../../../shared/widgets/combining_mark_glyph.dart';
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
    this.highlightedValue,
    this.scrollController,
    this.useDeviceFont = false,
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

  /// When set, the matching character cell is visually highlighted (used when
  /// jumping from Details → List tab).
  final String? highlightedValue;
  final ScrollController? scrollController;
  final bool useDeviceFont;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
        controller: scrollController,
        primary: false,
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          final value = itemAt(index);
          final highlighted = highlightedValue == value;
          return Container(
            color: highlighted
                ? colorScheme.primary.withValues(alpha: 0.22)
                : null,
            child: ListTile(
              leading: isCombiningMarkValue(value)
                  ? CombiningMarkGlyph(
                      value: value,
                      size: 28,
                      color: colorScheme.onSurface,
                      useDeviceFont: useDeviceFont,
                    )
                  : Text(
                      padGlyph(value),
                      style: unicodeTextStyle(
                        fontSize: 24,
                        color: colorScheme.onSurface,
                        useDeviceFont: useDeviceFont,
                        fallback: fallbackForCluster(value),
                      ),
                    ),
              title: describe == null
                  ? null
                  : FutureBuilder<String>(
                      future: describe!(value),
                      builder: (context, snapshot) => Text(snapshot.data ?? ''),
                    ),
              onTap: () => onInsert(value),
              onLongPress: () => onDetail(value),
            ),
          );
        },
      );
    }
    return GridView.builder(
      controller: scrollController,
      primary: false,
      physics: const ClampingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.all(6),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        final value = itemAt(index);
        final highlighted = highlightedValue == value;
        return Material(
          color: highlighted
              ? colorScheme.primary.withValues(alpha: 0.28)
              : colorScheme.surface.withValues(alpha: 0.88),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: highlighted
                ? BorderSide(color: colorScheme.primary, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onInsert(value),
            onLongPress: () => onDetail(value),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: isCombiningMarkValue(value)
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CombiningMarkGlyph(
                            value: value,
                            size: 24,
                            color: colorScheme.onSurface,
                            useDeviceFont: useDeviceFont,
                          ),
                          Text(
                            value.runes.first
                                .toRadixString(16)
                                .toUpperCase()
                                .padLeft(4, '0'),
                            style: TextStyle(
                              fontSize: 7.5,
                              height: 1.0,
                              color:
                                  colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        padGlyph(value),
                        style: unicodeTextStyle(
                          fontSize: 26,
                          color: colorScheme.onSurface,
                          useDeviceFont: useDeviceFont,
                          fallback: fallbackForCluster(value),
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
