import 'package:sqflite/sqflite.dart';

import '../unicode/code_point.dart';
import 'lookalikes.dart';

/// Scans the offline Unicode SQLite database (`characters` table) for
/// characters whose official Unicode name corresponds to an English alphabet
/// letter (`A`–`Z`, `a`–`z`), such as Mathematical, Circled, Squared,
/// Fullwidth, Small Capital, Modifier, Parenthesized, and Extended Latin
/// letter variants.
///
/// Results are merged into [Lookalikes] so **Advanced Unicode Mode** and
/// **Letter-by-Letter Studio** automatically include every installed Unicode
/// variation on top of the built-in curated catalog.
abstract final class AdvancedUnicodeScanner {
  static bool _scanned = false;

  static final RegExp _upperPattern = RegExp(
    r'\b(?:CAPITAL|UPPERCASE)\s+(?:LETTER|SCRIPT|FRAKTUR|DOUBLE-STRUCK|SANS-SERIF|MONOSPACE|SMALL)\s+([A-Z])$',
  );
  static final RegExp _genericCapitalPattern = RegExp(
    r'\b(?:CAPITAL|PARENTHESIZED|CIRCLED|SQUARED)\s+(?:LATIN\s+)?(?:CAPITAL\s+)?LETTER\s+([A-Z])\b',
  );
  static final RegExp _lowerPattern = RegExp(
    r'\b(?:SMALL|MODIFIER)\s+(?:LATIN\s+)?LETTER\s+(?:SMALL\s+)?([A-Z])\b',
  );
  static final RegExp _smallCapPattern = RegExp(
    r'\bSMALL\s+CAPITAL\s+([A-Z])$',
  );

  /// Queries [db] once and merges discovered A–Z / a–z variations into
  /// [Lookalikes]. Returns how many new characters were indexed.
  static Future<int> scanAndMerge(Database db) async {
    if (_scanned) return 0;
    try {
      final rows = await db.rawQuery(
        '''
        SELECT cp, name, category
        FROM characters
        WHERE category NOT IN ('Mn', 'Mc', 'Me', 'Cc', 'Cf', 'Cs', 'Co', 'Cn')
          AND (
            name LIKE '%LETTER %'
            OR name LIKE '%SMALL CAPITAL %'
            OR name LIKE 'CIRCLED LATIN%'
            OR name LIKE 'NEGATIVE CIRCLED LATIN%'
            OR name LIKE 'SQUARED LATIN%'
            OR name LIKE 'NEGATIVE SQUARED LATIN%'
            OR name LIKE 'FULLWIDTH LATIN%'
            OR name LIKE 'PARENTHESIZED LATIN%'
            OR name LIKE 'MATHEMATICAL %'
          )
        ORDER BY cp ASC
        LIMIT 8000
        ''',
      );

      final discovered = <int, List<String>>{};
      var total = 0;

      for (final row in rows) {
        final cp = row['cp'] as int?;
        final name = row['name'] as String?;
        if (cp == null || name == null || !isUnicodeScalar(cp)) continue;
        // Skip plain ASCII itself.
        if (cp >= 0x41 && cp <= 0x5A) continue;
        if (cp >= 0x61 && cp <= 0x7A) continue;
        // Skip multi-letter ligatures, digraphs, or combining marks.
        if (name.contains('DIGRAPH') ||
            name.contains('LIGATURE') ||
            name.contains('WITH ') ||
            name.contains('COMBINING')) {
          continue;
        }

        final upperMatch =
            _upperPattern.firstMatch(name) ?? _genericCapitalPattern.firstMatch(name);
        final smallCapMatch = _smallCapPattern.firstMatch(name);
        final lowerMatch = _lowerPattern.firstMatch(name);

        final int targetRune;
        if (name.contains('SMALL') && lowerMatch != null && !name.contains('CAPITAL')) {
          targetRune = lowerMatch.group(1)!.toLowerCase().codeUnitAt(0);
        } else if (smallCapMatch != null) {
          targetRune = smallCapMatch.group(1)!.codeUnitAt(0);
        } else if (upperMatch != null) {
          targetRune = upperMatch.group(1)!.codeUnitAt(0);
        } else {
          continue;
        }

        final list = discovered.putIfAbsent(targetRune, () => <String>[]);
        if (list.length >= 60) continue; // Keep per-letter memory lean.
        list.add(String.fromCharCode(cp));
        total++;
      }

      if (discovered.isNotEmpty) {
        Lookalikes.mergeScanned(discovered);
      }
      _scanned = true;
      return total;
    } catch (_) {
      // Non-fatal: the large built-in curated catalog always works offline.
      return 0;
    }
  }
}
