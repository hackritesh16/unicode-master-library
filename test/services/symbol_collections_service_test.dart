import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/services/symbol_collections_service.dart';

void main() {
  late SymbolCollectionsService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    service = SymbolCollectionsService(await SharedPreferences.getInstance());
  });

  test('creates, renames, populates and deletes collections', () async {
    final created = await service.createCollection(
      'Stars',
      initialItems: const ['★', '☆', '★'],
    );
    expect(created.name, 'Stars');
    expect(created.items, ['★', '☆']);

    expect(await service.addItem(created.id, '✨'), isTrue);
    expect(await service.addItem(created.id, '✨'), isFalse);
    expect(service.getCollections().single.items, ['★', '☆', '✨']);

    expect(await service.renameCollection(created.id, 'Favorites'), isTrue);
    expect(service.getCollections().single.name, 'Favorites');

    expect(await service.removeItem(created.id, '☆'), isTrue);
    expect(service.getCollections().single.items, ['★', '✨']);

    expect(await service.deleteCollection(created.id), isTrue);
    expect(service.getCollections(), isEmpty);
  });

  test('preserves exact combining and ZWJ sequences without normalization',
      () async {
    final created = await service.createCollection('Exact');
    const combining = 'e\u0301'; // decomposed e + combining acute
    const zwj = '👨\u200d💻';
    await service.addItem(created.id, combining);
    await service.addItem(created.id, zwj);

    final reloaded = SymbolCollectionsService(
      await SharedPreferences.getInstance(),
    ).getCollections().single;
    expect(reloaded.items, [combining, zwj]);
    expect(reloaded.items.first.codeUnits, combining.codeUnits);
  });

  test('exports and merges collections JSON safely', () async {
    final one = await service.createCollection('Hearts', initialItems: ['❤']);
    final json = service.exportJson();

    await service.addItem(one.id, '💙');
    final touched = await service.importJson(json, merge: true);
    expect(touched, 1);
    expect(service.getCollections().single.items, ['❤', '💙']);

    expect(
      () => service.importJson('{not valid json'),
      throwsFormatException,
    );
    expect(
      () => service.importJson('{"format":"other","collections":[]}'),
      throwsFormatException,
    );
  });
}
