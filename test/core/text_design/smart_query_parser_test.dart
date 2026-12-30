import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/text_design/mega_decorative_catalog.dart';
import 'package:unicode_master_library/core/text_design/pro_name_engine.dart';
import 'package:unicode_master_library/core/text_design/smart_query_parser.dart';

void main() {
  group('SmartQueryParser', () {
    test('extracts name and Pro Bio intent from Hinglish sentence', () {
      final intent = SmartQueryParser.parse(
        'mujhe Ronak Naam Ka special design banaa do',
      );
      expect(intent.name, 'Ronak');
      expect(intent.mode, NameStudioMode.proBio);
      expect(intent.enableAdvancedUnicode, isTrue);
      expect(intent.enableMegaDecorative, isTrue);
    });

    test('handles bio request with no name cleanly', () {
      final intent = SmartQueryParser.parse('mere ko bio likh do');
      expect(intent.mode, NameStudioMode.proBio);
      expect(intent.name, isNotEmpty);
    });

    test('detects Free Fire style keywords', () {
      final intent = SmartQueryParser.parse('free fire king attitude Rahul');
      expect(intent.mode, NameStudioMode.freeFire);
      expect(intent.freeFireStyle, FreeFireStyle.king);
      expect(intent.name, 'Rahul');
    });

    test('detects single-letter query for variation browsing', () {
      final intent = SmartQueryParser.parse('R');
      expect(intent.isSingleLetter, isTrue);
      expect(intent.name, 'R');
      expect(intent.enableAdvancedUnicode, isTrue);
    });

    test('detects symbol and U+ code point search queries', () {
      expect(SmartQueryParser.parse('arrow').symbolSearchQuery, 'arrow');
      expect(SmartQueryParser.parse('U+2605').symbolSearchQuery, 'U+2605');
    });
  });

  group('MegaDecorativeCatalog', () {
    test('loads thousands of clean unique entries with no variation selectors', () {
      final all = MegaDecorativeCatalog.all;
      expect(all.length, greaterThan(3500));
      expect(
        all.every((e) => !(e.codePoint >= 0xFE00 && e.codePoint <= 0xFE0F)),
        isTrue,
      );
      expect(
        all.any((e) => e.codePoint == 0x3164),
        isTrue,
        reason: 'Free Fire invisible space U+3164 must be included',
      );
      expect(all.any((e) => e.glyph == '亗'), isTrue);
      expect(all.any((e) => e.glyph == 'ツ'), isTrue);
      expect(all.any((e) => e.codePoint == 0xABED), isTrue);
    });

    test('searches by keyword, U+ code point, and exact glyph', () {
      expect(MegaDecorativeCatalog.search('arrow'), isNotEmpty);
      expect(
        MegaDecorativeCatalog.search('U+2605').any((e) => e.codePoint == 0x2605),
        isTrue,
      );
      expect(
        MegaDecorativeCatalog.search('ツ').any((e) => e.glyph == 'ツ'),
        isTrue,
      );
      expect(
        MegaDecorativeCatalog.search('', category: 'Pro FF'),
        isNotEmpty,
      );
    });
  });
}
