import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/features/classic_pad/data/pad_store.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/pad_detail_sheet.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/pad_grid.dart';

void main() {
  testWidgets('PadDetailSheet shows Show in List button and tappable Block',
      (tester) async {
    var jumpCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PadDetailSheet(
            value: '\u{1D411}',
            detail: const {
              'name': 'MATHEMATICAL BOLD CAPITAL R',
              'block': 'Mathematical Alphanumeric Symbols',
            },
            onInsert: () {},
            onCopy: () {},
            onFavorite: () {},
            onShowInList: () => jumpCalls++,
          ),
        ),
      ),
    );

    expect(find.text('Show in List'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pad-detail-show-in-list')));
    expect(jumpCalls, 1);

    await tester.tap(find.text('Mathematical Alphanumeric Symbols'));
    expect(jumpCalls, 2);
  });

  testWidgets('PadGrid highlights jumped character and uses sans-serif fallback',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PadGrid(
            itemCount: 3,
            itemAt: (i) => ['A', 'B', 'C'][i],
            columns: 3,
            listMode: false,
            highlightedValue: 'B',
            onInsert: (_) {},
            onDetail: (_) {},
          ),
        ),
      ),
    );

    final text = tester.widget<Text>(find.text('B'));
    expect(text.style?.fontFamily, 'sans-serif');
    expect(text.style?.fontFamilyFallback, contains('Noto Sans Symbols 2'));
    expect(text.style?.fontFamilyFallback, contains('Noto Sans Math'));
  });

  test('PadSettings persists useDeviceFont option with safe default', () {
    const defaults = PadSettings();
    expect(defaults.useDeviceFont, isFalse);

    final restored = PadSettings.fromJson(
      defaults.copyWith(useDeviceFont: true).toJson(),
    );
    expect(restored.useDeviceFont, isTrue);

    // Backwards compatibility with older saved JSON that lacks the key.
    expect(PadSettings.fromJson(const {}).useDeviceFont, isFalse);
  });
}
