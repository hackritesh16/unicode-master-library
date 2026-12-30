import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/main.dart';
import 'package:unicode_master_library/shared/widgets/app_shell.dart';

void main() {
  testWidgets('switches between dark/light theme and English/Hindi UI',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: UnicodeMasterApp()));
    await tester.pumpAndSettle();

    final bar = find.byType(GlassSlideNavBar);
    await tester.tap(find.descendant(of: bar, matching: find.text('Settings')));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(find.text('सेटिंग्स'), findsWidgets);
    expect(find.text('होम'), findsOneWidget);
    expect(find.text('लाइब्रेरी'), findsOneWidget);
  });
}
