import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/theme/unicode_fonts.dart';
import 'package:unicode_master_library/features/classic_pad/data/pad_store.dart';
import 'package:unicode_master_library/features/classic_pad/domain/pad_logic.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/pad_detail_sheet.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/pad_grid.dart';

void main() {
  testWidgets('PadDetailSheet opens compact and expands with arrow',
      (tester) async {
    var jumpCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PadDetailSheet(
            value: '\u{1D6C5}',
            detail: const {
              'name': 'MATHEMATICAL BOLD SMALL DELTA',
              'block': 'Mathematical Alphanumeric Symbols',
              'script': 'Common',
              'category': 'Ll',
              'east_asian_width': 'N',
            },
            onInsert: () {},
            onCopy: () {},
            onFavorite: () {},
            onShowInList: () => jumpCalls++,
          ),
        ),
      ),
    );

    // Compact header is visible, full rows are hidden by default.
    expect(find.text('MATHEMATICAL BOLD SMALL DELTA'), findsOneWidget);
    expect(find.text('U+1D6C5'), findsOneWidget);
    expect(find.text('Show in List'), findsOneWidget);
    expect(find.text('Full details'), findsOneWidget);
    expect(find.text('UTF-8'), findsNothing);
    expect(find.text('East Asian width'), findsNothing);

    await tester.tap(find.byKey(const Key('pad-detail-show-in-list')));
    expect(jumpCalls, 1);

    await tester.tap(find.byKey(const Key('pad-detail-block-link')));
    expect(jumpCalls, 2);

    // Tap arrow to expand full details.
    await tester.tap(find.byKey(const Key('pad-detail-expand-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Hide details'), findsOneWidget);
    expect(find.text('UTF-8'), findsOneWidget);
    expect(find.text('East Asian width'), findsOneWidget);

    // Tap again to collapse back to compact view.
    await tester.tap(find.byKey(const Key('pad-detail-expand-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Full details'), findsOneWidget);
    expect(find.text('UTF-8'), findsNothing);
  });

  testWidgets('PadGrid highlights jumped character and uses Roboto fallback',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PadGrid(
            itemCount: 3,
            itemAt: (i) => ['A', '\u{1D6C5}', 'C'][i],
            columns: 3,
            listMode: false,
            highlightedValue: '\u{1D6C5}',
            onInsert: (_) {},
            onDetail: (_) {},
          ),
        ),
      ),
    );

    final text = tester.widget<Text>(find.text('\u{1D6C5}'));
    expect(text.style?.fontFamily, 'Roboto');
    expect(text.style?.fontFamilyFallback?.first, 'Noto Sans Math');
    expect(text.style?.fontFamilyFallback, contains('Noto Sans Symbols 2'));
  });

  testWidgets('UnicodeTextEditingController isolates clusters without changing text',
      (tester) async {
    const sample = '\u{1D6B4}\u{ABED}\u{1F33F}\u{20DD}';
    final controller = UnicodeTextEditingController(text: sample);
    addTearDown(controller.dispose);
    late TextSpan built;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            built = controller.buildTextSpan(
              context: context,
              withComposing: false,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(built.toPlainText(), sample);
    expect(built.children, isNotEmpty);
    final firstSpan = built.children!.first as TextSpan;
    expect(firstSpan.style?.fontFamily, 'Roboto');
  });

  test('PadSettings persists useDeviceFont and multiline with safe defaults', () {
    const defaults = PadSettings();
    expect(defaults.useDeviceFont, isFalse);
    expect(defaults.multiline, isFalse);

    final restored = PadSettings.fromJson(
      defaults.copyWith(useDeviceFont: true, multiline: true).toJson(),
    );
    expect(restored.useDeviceFont, isTrue);
    expect(restored.multiline, isTrue);

    // Backwards compatibility with older saved JSON that lacks the keys.
    final legacy = PadSettings.fromJson(const {});
    expect(legacy.useDeviceFont, isFalse);
    expect(legacy.multiline, isFalse);
  });

  testWidgets('PadGrid renders visible U+ABED mark preview and inserts exact char',
      (tester) async {
    String? inserted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PadGrid(
            itemCount: 2,
            itemAt: (i) => ['\u{1D42D}', '\uABED'][i],
            columns: 4,
            listMode: false,
            onInsert: (value) => inserted = value,
            onDetail: (_) {},
          ),
        ),
      ),
    );

    expect(isCombiningMarkValue('\uABED'), isTrue);
    expect(isCombiningMarkValue('\u{1D42D}'), isFalse);
    expect(find.byKey(const Key('mark-preview-ABED')), findsOneWidget);
    expect(find.text('ABED'), findsOneWidget);

    await tester.tap(find.byKey(const Key('mark-preview-ABED')));
    expect(inserted, '\uABED');
  });

  test('fallbackForMarkOnDottedCircle keeps dotted circle font before script font', () {
    final chain = fallbackForMarkOnDottedCircle('\uABE5');
    final symbolsIndex = chain.indexOf('Noto Sans Symbols 2');
    final robotoIndex = chain.indexOf('Roboto');
    final scriptIndex = chain.indexOf('Noto Sans Meetei Mayek');
    expect(symbolsIndex, 0);
    expect(robotoIndex, lessThan(scriptIndex));
  });
}
