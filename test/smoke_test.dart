import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/main.dart';
import 'package:unicode_master_library/shared/widgets/app_shell.dart';

void main() {
  testWidgets('app starts on Home with five glass nav destinations',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UnicodeMasterApp()));
    await tester.pumpAndSettle();

    expect(find.byType(GlassSlideNavBar), findsOneWidget);
    expect(find.byKey(const Key('nav-sliding-pill')), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      expect(find.byKey(Key('nav-item-$i')), findsOneWidget);
    }
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Explorer'), findsNothing);
  });

  testWidgets('tapping and sliding the glass nav bar switches sections',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UnicodeMasterApp()));
    await tester.pumpAndSettle();

    final bar = find.byType(GlassSlideNavBar);
    expect(tester.widget<GlassSlideNavBar>(bar).selectedIndex, 0);

    await tester.tap(find.byKey(const Key('nav-item-1')));
    await tester.pumpAndSettle();
    expect(tester.widget<GlassSlideNavBar>(bar).selectedIndex, 1);

    // Slide finger horizontally from Studio to Settings across the glass bar.
    final rect = tester.getRect(bar);
    await tester.dragFrom(
      Offset(rect.left + rect.width * 0.30, rect.center.dy),
      Offset(rect.width * 0.58, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<GlassSlideNavBar>(bar).selectedIndex, 4);

    // System back from a non-Home tab returns to Home instead of exiting.
    final shellPopScope = find.byKey(const Key('app-shell-pop-scope'));
    final popScope = tester.widget<PopScope<dynamic>>(shellPopScope);
    expect(popScope.canPop, isFalse);
    popScope.onPopInvokedWithResult!(false, null);
    await tester.pumpAndSettle();
    expect(tester.widget<GlassSlideNavBar>(bar).selectedIndex, 0);
    expect(tester.widget<PopScope<dynamic>>(shellPopScope).canPop, isTrue);
  });
}
