import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/features/symbols/presentation/mega_decorative_browser_screen.dart';

void main() {
  testWidgets('MegaDecorativeBrowserScreen renders categories and filters by search',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: MegaDecorativeBrowserScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mega Decorative Browser'), findsOneWidget);
    expect(find.text('Pro FF'), findsOneWidget);
    expect(find.text('Arrows'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('mega-browser-search')),
      'U+2605',
    );
    await tester.pumpAndSettle();
    expect(find.text('BLACK STAR'), findsOneWidget);
    expect(find.text('★'), findsOneWidget);
  });
}
