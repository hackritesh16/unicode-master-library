import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/theme/unicode_fonts.dart';
import 'package:unicode_master_library/features/classic_pad/data/pad_store.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/native_unicode_editor.dart';

void main() {
  testWidgets('NativeUnicodeEditor falls back to TextField in tests and preserves text',
      (tester) async {
    final controller = UnicodeTextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NativeUnicodeEditor(
            fieldKey: const Key('editor'),
            controller: controller,
            textSize: 24,
            textColor: Colors.white,
            underlineColor: Colors.purple,
            hintText: 'Type here',
          ),
        ),
      ),
    );

    expect(find.byType(TextField), findsOneWidget);
    const sample = '\u2013\uABED\u{1D6B4}\u{1F33F}\u20DD';
    await tester.enterText(find.byKey(const Key('editor')), sample);
    expect(controller.text, sample);
  });

  testWidgets('NativeUnicodeGlyph renders fallback Text in tests',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NativeUnicodeGlyph(
            text: '\u{1D6C5}',
            fontSize: 42,
            color: Colors.white,
          ),
        ),
      ),
    );

    expect(find.text('\u{1D6C5}'), findsOneWidget);
  });

  test('PadSettings persists nativeEditor with default true', () {
    const defaults = PadSettings();
    expect(defaults.nativeEditor, isTrue);

    final restored = PadSettings.fromJson(
      defaults.copyWith(nativeEditor: false).toJson(),
    );
    expect(restored.nativeEditor, isFalse);

    // Backwards compatibility for older exports without nativeEditor.
    expect(PadSettings.fromJson(const {}).nativeEditor, isTrue);
  });
}
