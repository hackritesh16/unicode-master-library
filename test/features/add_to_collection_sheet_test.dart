import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/features/symbols/presentation/add_to_collection_sheet.dart';
import 'package:unicode_master_library/services/symbol_collections_service.dart';

void main() {
  testWidgets('creates a new collection and toggles saved styled name',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    const styled = '꧁༒ʀɪᴛᴇsʜ༒꧂';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAddToCollectionSheet(context, value: styled),
              child: const Text('Open Picker'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Picker'));
    await tester.pumpAndSettle();

    expect(find.text('Add to collection'), findsOneWidget);
    await tester.tap(find.byKey(const Key('create-collection-from-picker')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('new-collection-name-input')),
      'Free Fire Names',
    );
    await tester.tap(find.byKey(const Key('new-collection-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Free Fire Names'), findsOneWidget);
    expect(find.text('1 item'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final service = SymbolCollectionsService(prefs);
    final cols = service.getCollections();
    expect(cols.length, 1);
    expect(cols.first.items, [styled]);

    // Tapping again removes it from the playlist.
    await tester.tap(find.text('Free Fire Names'));
    await tester.pumpAndSettle();
    expect(find.text('0 items'), findsOneWidget);
    expect(service.getCollections().first.items, isEmpty);
  });
}
