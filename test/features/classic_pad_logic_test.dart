import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/features/classic_pad/data/pad_store.dart';
import 'package:unicode_master_library/features/classic_pad/domain/pad_logic.dart';

void main() {
  const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}';

  test('insert replaces the selection or appends', () {
    expect(insertText('abc', 1, 2, 'X').text, 'aXc');
    expect(insertText('abc', -1, -1, 'X').text, 'abcX');
    expect(insertText('abc', 0, 0, '\u{1F600}').cursor, 2);
  });

  test('backspace removes a cluster or one code point', () {
    const text = 'a$family';
    expect(backspaceText(text, text.length, text.length).text, 'a');
    final one = backspaceText(
      text,
      text.length,
      text.length,
      byGrapheme: false,
    );
    expect(one.text, 'a\u{1F468}\u200D\u{1F469}\u200D');
    expect(backspaceText('abc', 0, 0).text, 'abc');
  });

  test('undo and redo walk the history', () {
    final history = PadHistory(limit: 2);
    for (final text in ['', 'a', 'ab']) {
      history.record(PadText(text, text.length));
    }
    expect(history.undo(const PadText('abc', 3))!.text, 'ab');
    expect(history.redo(const PadText('ab', 2))!.text, 'abc');
    history.undo(const PadText('abc', 3));
    history.undo(const PadText('ab', 2));
    expect(history.canUndo, isFalse);
  });

  test('code point runs index across gaps and skip surrogates', () {
    final runs = CodePointRuns([(0x61, 0x62), (0x41, 0x41), (0xD7FF, 0xE000)]);
    expect(
      [for (var i = 0; i < runs.length; i++) runs[i]],
      [0x41, 0x61, 0x62, 0xD7FF, 0xE000],
    );
    expect(runs.indexOf(0x41), 0);
    expect(runs.indexOf(0x61), 1);
    expect(runs.indexOf(0x62), 2);
    expect(runs.indexOf(0xD7FF), 3);
    expect(runs.indexOf(0xE000), 4);
    expect(runs.indexOf(0xD800), -1);
    expect(runs.indexOf(0x9999), -1);
    expect(CodePointRuns([(0xD800, 0xDFFF)]).length, 0);
  });

  test('glyphs for marks and invisible characters', () {
    expect(padGlyph('\u0307'), '\u25CC\u0307');
    expect(padGlyph('\u200B'), 'U+200B');
    expect(padGlyph(family), family);
  });

  test('conversions round trip', () {
    const text = 'A\u0308\u{1F600}';
    for (final (to, from) in [
      (PadConversion.toCodePoints, PadConversion.fromCodePoints),
      (PadConversion.toHtml, PadConversion.fromHtml),
      (PadConversion.toEscapes, PadConversion.fromEscapes),
    ]) {
      expect(convertText(convertText(text, to), from), text);
    }
    expect(convertText('A\u0308', PadConversion.nfc), '\u00C4');
    expect(
      () => convertText('hello', PadConversion.fromCodePoints),
      throwsFormatException,
    );
  });

  test('skin tone replaces emoji that have variants', () {
    const wave = '\u{1F44B}';
    const toned = '\u{1F44B}\u{1F3FD}';
    const list = [wave, toned, '\u{1F600}'];
    expect(applySkinTone(list, 0x1F3FD), [toned, '\u{1F600}']);
    expect(applySkinTone(list, null), [wave, '\u{1F600}']);
  });

  test('export and import round trip, bad input changes nothing', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PadStore(await SharedPreferences.getInstance());
    await store.addRecent('a');
    await store.addRecent('b');
    await store.archive('hello');
    final exported = store.exportJson();
    await store.clearRecents();
    await store.addRecent('c');
    await store.importJson(exported);
    expect(store.recents, ['c', 'b', 'a']);
    expect(store.sessions, ['hello']);
    await expectLater(store.importJson('{}'), throwsFormatException);
    expect(store.recents, ['c', 'b', 'a']);
  });
}
