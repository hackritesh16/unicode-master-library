import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unicode_master_library/features/favorites/presentation/library_screen.dart';
import 'package:unicode_master_library/services/library_storage_service.dart';

void main() {
  testWidgets('filters, edits and duplicates favorites in LibraryScreen',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LibraryStorageService(await SharedPreferences.getInstance());
    await storage.addFavorite(kind: 'name-design', title: 'Alpha', content: '★A★');
    await storage.addFavorite(kind: 'symbol', title: 'Heart', content: '❤');

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LibraryScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Heart'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('library-search-field')), 'Heart');
    await tester.pumpAndSettle();
    expect(find.text('Heart'), findsWidgets);
    expect(find.text('Alpha'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(find.text('Heart copy'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('favorite-edit-title')), 'Love');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Love'), findsOneWidget);
  });
}
