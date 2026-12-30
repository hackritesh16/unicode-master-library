import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/features/name_studio/presentation/letter_designer_sheet.dart';

void main() {
  testWidgets('Letter-by-Letter Studio selects letter, adds box and resets',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showLetterDesignerSheet(context, initialName: 'Ravi'),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Letter-by-Letter Studio'), findsOneWidget);
    expect(find.byKey(const Key('letter-chip-0')), findsOneWidget);

    await tester.tap(find.text('[]'));
    await tester.pumpAndSettle();
    expect(find.text('[R]avi'), findsOneWidget);

    await tester.tap(find.byTooltip('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi'), findsOneWidget);
  });

  testWidgets('Free Fire Letter Studio shows slot counter, space & advanced toggle',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showLetterDesignerSheet(
                context,
                initialName: 'King',
                freeFireMode: true,
                strictLimit: true,
                advancedUnicode: false,
              ),
              child: const Text('Open FF'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open FF'));
    await tester.pumpAndSettle();

    expect(find.text('Free Fire Letter Studio'), findsOneWidget);
    expect(find.textContaining('Free Fire slots'), findsOneWidget);
    expect(find.byKey(const Key('letter-add-ff-space')), findsOneWidget);
    expect(find.byKey(const Key('letter-studio-advanced-switch')), findsOneWidget);
    expect(find.byKey(const Key('letter-studio-bmp-switch')), findsOneWidget);

    await tester.tap(find.byKey(const Key('letter-studio-advanced-switch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('variations for selected letter'), findsOneWidget);
  });
}
