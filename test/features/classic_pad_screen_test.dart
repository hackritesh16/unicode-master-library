import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/classic_pad_screen.dart';

void main() {
  testWidgets('insert, backspace, undo, redo and recent', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ClassicPadScreen())),
    );
    await tester.pumpAndSettle();

    String editor() => tester
        .widget<TextField>(find.byKey(const Key('pad-editor')))
        .controller!
        .text;

    final tabLabels = tester
        .widgetList<Tab>(find.byType(Tab))
        .map((tab) => tab.text)
        .toList();
    expect(tabLabels, ['Recent', 'Favorite', 'List', 'Find', 'Input', 'Emoji']);

    await tester.tap(find.widgetWithText(Tab, 'Input'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pad-code-input')), 'U+2605');
    await tester.pump();
    await tester.tap(find.text('Insert'));
    await tester.pump();
    await tester.tap(find.text('Insert'));
    await tester.pumpAndSettle();
    expect(editor(), '\u2605\u2605');

    await tester.tap(find.byTooltip('Backspace'));
    await tester.pump();
    expect(editor(), '\u2605');
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(editor(), '\u2605\u2605');
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();
    expect(editor(), '\u2605');

    await tester.tap(find.widgetWithText(Tab, 'Recent'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(GridView),
      matching: find.text('\u2605'),
    ));
    await tester.pumpAndSettle();
    expect(editor(), '\u2605\u2605');
  });
}
