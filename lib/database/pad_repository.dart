import 'package:sqflite/sqflite.dart';

import '../features/classic_pad/domain/pad_logic.dart';

/// Lookups the Classic Pad needs on top of the library repository.
class PadRepository {
  const PadRepository(this.db);

  final Database db;

  /// Assigned code points of [start]..[end], including First/Last ranges such
  /// as CJK. With [maxAge], only those present in that Unicode version.
  Future<CodePointRuns> assigned(int start, int end, {String? maxAge}) async {
    if (maxAge != null) {
      final rows = await db.rawQuery(
        'SELECT start, end_cp FROM ages WHERE start <= ? AND end_cp >= ? '
        'AND CAST(version AS REAL) <= ?',
        [end, start, double.parse(maxAge)],
      );
      return CodePointRuns([
        for (final row in rows) _clip(row, start, end),
      ]);
    }
    final explicit = await db.query(
      'characters',
      columns: ['cp'],
      where: 'cp BETWEEN ? AND ?',
      whereArgs: [start, end],
    );
    final ranges = await db.query(
      'char_ranges',
      columns: ['start', 'end_cp'],
      where: 'start <= ? AND end_cp >= ?',
      whereArgs: [end, start],
    );
    return CodePointRuns([
      for (final row in explicit) (row['cp']! as int, row['cp']! as int),
      for (final row in ranges) _clip(row, start, end),
    ]);
  }

  static (int, int) _clip(Map<String, Object?> row, int start, int end) {
    final from = row['start']! as int;
    final to = row['end_cp']! as int;
    return (from > start ? from : start, to < end ? to : end);
  }

  /// Emoji group names in the order of emoji-test.txt.
  Future<List<String>> emojiGroups() async {
    final rows = await db.rawQuery(
      'SELECT grp FROM emoji_sequences GROUP BY grp ORDER BY MIN(id)',
    );
    return [for (final row in rows) row['grp']! as String];
  }

  /// Fully qualified emoji of one group, each sequence kept intact.
  Future<List<String>> emojiInGroup(String group) async {
    final rows = await db.query(
      'emoji_sequences',
      columns: ['sequence'],
      where: "grp = ? AND status = 'fully-qualified'",
      whereArgs: [group],
      orderBy: 'id ASC',
    );
    return [for (final row in rows) row['sequence']! as String];
  }
}
