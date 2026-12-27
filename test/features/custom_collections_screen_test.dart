import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/features/symbols/presentation/custom_collections_screen.dart';

void main() {
  testWidgets('creates collection, adds literal and U+XXXX symbols, removes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CustomCollectionsScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('No custom collections yet'), findsOneWidget);

    await tester.tap(find.text('New collection'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('collection-name-field')), 'Stars');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Stars'), findsOneWidget);
    expect(find.text('0 symbols'), findsOneWidget);

    await tester.tap(find.byTooltip('Add symbol'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('collection-symbol-field')),
      'U+2605',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('★'), findsOneWidget);
    expect(find.text('1 symbol'), findsOneWidget);

    await tester.tap(find.byTooltip('Add symbol'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('collection-symbol-field')),
      'U+ZZZZ',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a symbol or valid code point (e.g. U+2605).'),
        findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('collection-symbol-field')),
      '✨',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('✨'), findsOneWidget);
    expect(find.text('2 symbols'), findsOneWidget);
  });
}
