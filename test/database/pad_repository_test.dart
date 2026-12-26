import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:unicode_master_library/database/pad_repository.dart';
import 'package:unicode_master_library/database/unicode_importer.dart';
import 'package:unicode_master_library/database/unicode_schema.dart';

import '../fixtures/ucd_fixture.dart';

void main() {
  late Database db;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openUnicodeDatabase(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    await UnicodeImporter(db).importBundle(fixtureBundle);
  });
  tearDown(() => db.close());

  test('assigned code points include ranges and follow the version', () async {
    final repository = PadRepository(db);
    final latin = await repository.assigned(0x0, 0x7F);
    expect([for (var i = 0; i < latin.length; i++) latin[i]], [0x0, 0x41]);
    expect((await repository.assigned(0x3400, 0x4DBF)).length, 0x19C0);
    final old = await repository.assigned(0x1F600, 0x1F64F, maxAge: '1.1');
    expect(old.length, 0);
  });

  test('emoji are grouped and only fully qualified ones listed', () async {
    final repository = PadRepository(db);
    final groups = await repository.emojiGroups();
    expect(groups, ['Smileys & Emotion']);
    expect(
      await repository.emojiInGroup(groups.first),
      ['\u{1F600}', '\u263A\uFE0F'],
    );
  });
}
