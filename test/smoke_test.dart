import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/main.dart';

void main() {
  testWidgets('app starts on Home with five nav destinations', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UnicodeMasterApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Explorer'), findsNothing);
  });

  testWidgets('tapping a destination switches section', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UnicodeMasterApp()));
    await tester.pumpAndSettle();

    final bar = find.byType(NavigationBar);
    expect(tester.widget<NavigationBar>(bar).selectedIndex, 0);

    await tester.tap(
      find.descendant(of: bar, matching: find.text('Studio')),
    );
    await tester.pumpAndSettle();

    // Assert on the navigation state rather than on icon widgets, which the
    // design system is free to restyle.
    expect(tester.widget<NavigationBar>(bar).selectedIndex, 1);

    // System back from a non-Home tab returns to Home instead of exiting.
    final shellPopScope = find
        .ancestor(of: bar, matching: find.byType(PopScope<Object?>))
        .first;
    final popScope = tester.widget<PopScope<Object?>>(shellPopScope);
    expect(popScope.canPop, isFalse);
    popScope.onPopInvokedWithResult!(false, null);
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(bar).selectedIndex, 0);
    expect(tester.widget<PopScope<Object?>>(shellPopScope).canPop, isTrue);
  });
}
