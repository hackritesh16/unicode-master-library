import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/core/text_design/design_engine.dart';
import 'package:unicode_master_library/core/text_design/design_types.dart';
import 'package:unicode_master_library/core/text_design/text_fonts.dart';
import 'package:unicode_master_library/core/theme/unicode_fonts.dart';
import 'package:unicode_master_library/features/name_studio/presentation/design_card.dart';
import 'package:unicode_master_library/features/name_studio/presentation/name_studio_screen.dart';
import 'package:unicode_master_library/services/library_storage_service.dart';

List<String> expectedDesigns(String name, int seed, {int count = 20}) {
  return DesignEngine.generate(
    DesignRequest(name: name, count: count, seed: seed),
  ).designs.map((design) => design.text).toList();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // The results are a lazy list: use a tall viewport so every card is built.
  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpStudio(WidgetTester tester, {int seed = 5}) async {
    tallView(tester);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: NameStudioScreen(seed: seed)),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows the designs the engine generates for the name',
      (tester) async {
    await pumpStudio(tester);
    expect(find.text('Name Studio'), findsOneWidget);
    expect(find.text('Generate 20 designs'), findsOneWidget);

    final expected = expectedDesigns('Sefali', 5);
    expect(expected.length, 20);
    expect(find.byType(DesignCard), findsNWidgets(20));
    for (final text in expected) {
      expect(find.text(text, findRichText: true), findsOneWidget, reason: text);
    }
  });

  testWidgets('Generate replaces the designs, count selector changes label',
      (tester) async {
    await pumpStudio(tester);
    await tester.tap(find.byKey(const Key('studio-options-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50'));
    await tester.pump();
    expect(find.text('Generate 50 designs'), findsOneWidget);

    await tester.tap(find.text('Generate 50 designs'));
    await tester.pump();
    // The second round uses seed + 1 and a count of 50.
    final expected = expectedDesigns('Sefali', 6, count: 50);
    expect(find.text(expected.first, findRichText: true), findsOneWidget);
  });

  testWidgets('tapping copy puts the exact design on the clipboard',
      (tester) async {
    final clipboard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await pumpStudio(tester);
    await tester.tap(find.byTooltip('Copy').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(clipboard, [expectedDesigns('Sefali', 5).first]);
    expect(find.text('Copied'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final history = LibraryStorageService(prefs).getHistory();
    expect(history.single.content, expectedDesigns('Sefali', 5).first);
    expect(history.single.kind, 'name-design');
  });

  testWidgets('favorite button saves and removes the design', (tester) async {
    await pumpStudio(tester);
    await tester.tap(find.byTooltip('Add favorite').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final prefs = await SharedPreferences.getInstance();
    final storage = LibraryStorageService(prefs);
    expect(storage.getFavorites().single.content,
        expectedDesigns('Sefali', 5).first);
    expect(find.byTooltip('Remove favorite'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove favorite'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(storage.getFavorites(), isEmpty);
  });

  testWidgets('font styles tab styles the name live', (tester) async {
    await pumpStudio(tester);
    await tester.tap(find.text('Font styles'));
    await tester.pump();
    expect(
      find.text(TextFonts.bold.apply('Sefali'), findRichText: true),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'NK Player');
    await tester.pump();
    expect(
      find.text(TextFonts.bold.apply('NK Player'), findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text(TextFonts.script.apply('NK Player'), findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('details sheet shows code points and compatibility advice',
      (tester) async {
    await pumpStudio(tester);
    await tester.tap(find.byTooltip('Details').first);
    await tester.pumpAndSettle();
    expect(find.text('CODE POINTS'), findsOneWidget);
    expect(find.text('COMPATIBILITY'), findsOneWidget);
    expect(find.textContaining('U+'), findsWidgets);
    expect(find.textContaining('other apps and fonts may move'), findsNothing);
    expect(find.textContaining('Other apps and fonts may move'), findsWidgets);
  });

  testWidgets('empty name shows no designs', (tester) async {
    tallView(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: NameStudioScreen(initialName: '', seed: 1)),
      ),
    );
    await tester.pump();
    expect(find.byType(DesignCard), findsNothing);
  });

  testWidgets('options start compact and expand via arrow toggle',
      (tester) async {
    await pumpStudio(tester);
    expect(find.byKey(const Key('studio-options-toggle')), findsOneWidget);
    // Compact by default: switches inside Options & Presets are hidden.
    expect(
      find.byKey(const Key('normal-advanced-unicode-switch')),
      findsNothing,
    );
    expect(find.byKey(const Key('sig-preset-ribbonButterfly')), findsOneWidget);
    expect(find.byKey(const Key('sig-preset-signatureArrow')), findsOneWidget);
    expect(find.byKey(const Key('sig-preset-wingedHalo')), findsOneWidget);

    await tester.tap(find.byKey(const Key('studio-options-toggle')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('normal-advanced-unicode-switch')),
      findsOneWidget,
    );
  });

  testWidgets('switches to Pro Bio and Free Fire modes', (tester) async {
    await pumpStudio(tester);
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Pro Bio'), findsOneWidget);
    expect(find.text('Free Fire'), findsOneWidget);

    await tester.tap(find.byKey(const Key('studio-options-toggle')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pro Bio'));
    await tester.pump();
    expect(find.text('Multi-variant lookalikes'), findsOneWidget);
    expect(find.byKey(const Key('pro-advanced-unicode-switch')), findsOneWidget);
    expect(find.byType(DesignCard), findsNWidgets(20));

    await tester.tap(find.text('Free Fire'));
    await tester.pump();
    expect(find.text('Copy U+3164 (ㅤ)'), findsOneWidget);
    expect(find.text('Copy U+2800 (⠀)'), findsOneWidget);
    expect(find.text('Boss'), findsOneWidget);
    expect(find.text('King'), findsOneWidget);
    expect(find.text('Attitude'), findsOneWidget);
    expect(find.text('Girl'), findsOneWidget);
    expect(find.text('Clan'), findsOneWidget);
    expect(find.text('Exotic'), findsOneWidget);
    expect(find.text('Cherokee'), findsOneWidget);
    expect(find.text('Exotic Mix'), findsOneWidget);
    expect(find.byKey(const Key('ff-advanced-unicode-switch')), findsOneWidget);
    expect(find.byKey(const Key('open-ff-letter-studio')), findsOneWidget);
    expect(find.textContaining('/ 12 slots'), findsOneWidget);
    expect(find.byType(DesignCard), findsNWidgets(20));

    await tester.tap(find.byKey(const Key('ff-advanced-unicode-switch')));
    await tester.pump();
    expect(find.byType(DesignCard), findsNWidgets(20));

    await tester.tap(find.text('King'));
    await tester.pump();
    expect(find.byType(DesignCard), findsNWidgets(20));
  });

  testWidgets('Normal mode exposes Advanced Unicode Mode and Letter Studio',
      (tester) async {
    await pumpStudio(tester);
    await tester.tap(find.byKey(const Key('studio-options-toggle')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('normal-advanced-unicode-switch')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('normal-native-preview-switch')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('open-normal-letter-studio')), findsOneWidget);

    await tester.tap(find.byKey(const Key('normal-advanced-unicode-switch')));
    await tester.pump();
    expect(find.byType(DesignCard), findsNWidgets(20));

    // Expanding & collapsing Customize decoration must never throw or glitch.
    await tester.tap(find.byKey(const Key('customize-decoration-toggle')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('FONT STYLES'), findsOneWidget);

    await tester.tap(find.byKey(const Key('customize-decoration-toggle')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('FONT STYLES'), findsNothing);
  });

  testWidgets('fast scroll slider and up/down arrows jump instantly',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: NameStudioScreen(seed: 5)),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('studio-scroll-top')), findsOneWidget);
    expect(find.byKey(const Key('studio-scroll-bottom')), findsOneWidget);
    expect(find.byKey(const Key('studio-scroll-slider')), findsOneWidget);

    final scrollable = find.byType(CustomScrollView).first;
    final state = tester.widget<CustomScrollView>(scrollable);
    expect(state.controller!.offset, 0);

    await tester.tap(find.byKey(const Key('studio-scroll-bottom')));
    await tester.pump();
    expect(state.controller!.offset, greaterThan(0));

    await tester.tap(find.byKey(const Key('studio-scroll-top')));
    await tester.pump();
    expect(state.controller!.offset, 0);
  });

  test('buildUnicodeTextSpan isolates emoji from math + combining mark runs', () {
    const sample = '😈 ✘ \u{1D47A}\u0333\u{1D486}\u0333 ✘ 😈';
    final span = buildUnicodeTextSpan(text: sample, fontSize: 22);
    expect(span.toPlainText(), sample);
    final children = span.children!.cast<TextSpan>();
    // First cluster is 😈 -> Noto Color Emoji first.
    expect(children.first.style?.fontFamilyFallback?.first, 'Noto Color Emoji');
    // Math bold italic + double low line cluster gets Noto Sans Math first.
    final mathSpan = children.firstWhere((c) => c.text == '\u{1D47A}\u0333');
    expect(mathSpan.style?.fontFamilyFallback?.first, 'Noto Sans Math');
  });
}
