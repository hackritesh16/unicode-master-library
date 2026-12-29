import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/text_design/lookalikes.dart';

void main() {
  test('BMP lookalikes are single UTF-16 code units with broad coverage', () {
    for (var cp = 0x41; cp <= 0x5A; cp++) {
      final upper = Lookalikes.forRune(cp, bmpOnly: true);
      expect(upper, isNotEmpty, reason: 'upper $cp');
      for (final glyph in upper) {
        expect(glyph.codeUnits.length, 1, reason: 'non-BMP glyph $glyph');
      }
    }
    for (var cp = 0x61; cp <= 0x7A; cp++) {
      final lower = Lookalikes.forRune(cp, bmpOnly: true);
      expect(lower, isNotEmpty, reason: 'lower $cp');
      for (final glyph in lower) {
        expect(glyph.codeUnits.length, 1, reason: 'non-BMP glyph $glyph');
      }
    }
  });

  test('S and s provide many distinct Unicode lookalikes', () {
    expect(Lookalikes.forRune(0x53, bmpOnly: false).toSet().length, greaterThan(15));
    expect(Lookalikes.forRune(0x73, bmpOnly: false).toSet().length, greaterThan(12));
  });

  test('applyRandom preserves Hindi and emoji clusters exactly', () {
    const hindi = 'रितेश';
    expect(Lookalikes.applyRandom(hindi, Random(1)), hindi);
    const emoji = '🌿\u20DD';
    expect(Lookalikes.applyRandom(emoji, Random(1)), emoji);
  });
}
