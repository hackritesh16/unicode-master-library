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

  test('advanced mode provides huge A-Z and a-z variation pools', () {
    for (var cp = 0x41; cp <= 0x5A; cp++) {
      final adv = Lookalikes.forRune(cp, bmpOnly: false, advanced: true);
      expect(
        adv.length,
        greaterThanOrEqualTo(30),
        reason: 'expected >=30 advanced variations for ${String.fromCharCode(cp)}',
      );
      final bmpAdv = Lookalikes.forRune(cp, bmpOnly: true, advanced: true);
      for (final g in bmpAdv) {
        expect(g.codeUnits.length, 1, reason: 'non-BMP in bmpOnly: $g');
      }
    }
    for (var cp = 0x61; cp <= 0x7A; cp++) {
      final adv = Lookalikes.forRune(cp, bmpOnly: false, advanced: true);
      expect(
        adv.length,
        greaterThanOrEqualTo(25),
        reason: 'expected >=25 advanced variations for ${String.fromCharCode(cp)}',
      );
    }
  });

  test('mergeScanned enriches advanced pools without duplicates', () {
    final before = Lookalikes.forRune(0x41, advanced: true).length;
    Lookalikes.mergeScanned({0x41: ['𐌀', 'А']}); // А already exists, 𐌀 is new
    final after = Lookalikes.forRune(0x41, advanced: true);
    expect(after.contains('𐌀'), isTrue);
    expect(after.length, greaterThanOrEqualTo(before + 1));
    expect(after.toSet().length, after.length);
  });
}
