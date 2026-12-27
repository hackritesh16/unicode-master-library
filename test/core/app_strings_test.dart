import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/l10n/app_strings.dart';

void main() {
  test('English and Hindi strings provide localized navigation and labels', () {
    final en = AppStrings.of('en');
    final hi = AppStrings.of('hi');

    expect(en.isHindi, isFalse);
    expect(hi.isHindi, isTrue);
    expect(en.navHome, 'Home');
    expect(hi.navHome, 'होम');
    expect(en.navSettings, 'Settings');
    expect(hi.navSettings, 'सेटिंग्स');
    expect(en.collectionsTitle, isNotEmpty);
    expect(hi.collectionsTitle, isNotEmpty);
    expect(en.dbReady('16.0.0', 100), contains('16.0.0'));
    expect(hi.dbReady('16.0.0', 100), contains('16.0.0'));
  });

  test('unknown locale code falls back to English', () {
    expect(AppStrings.of('fr').localeCode, 'en');
    expect(AppStrings.of('fr').navHome, 'Home');
  });
}
