import 'package:flutter/material.dart';

/// Lightweight, offline localization strings for English (`en`) and Hindi (`hi`).
///
/// Keeping this dictionary pure Dart avoids extra code-generation steps and
/// keeps widget tests simple and fast.
class AppStrings {
  const AppStrings._(this.localeCode);

  final String localeCode;

  bool get isHindi => localeCode == 'hi';

  Locale get locale => Locale(isHindi ? 'hi' : 'en');

  static const supportedCodes = <String>['en', 'hi'];

  static AppStrings of(String code) =>
      code == 'hi' ? const AppStrings._('hi') : const AppStrings._('en');

  String _pick(String en, String hi) => isHindi ? hi : en;

  // App & navigation
  String get appTitle => _pick('Unicode Master Library', 'यूनिकोड मास्टर लाइब्रेरी');
  String get navHome => _pick('Home', 'होम');
  String get navExplorer => _pick('Explorer', 'एक्सप्लोरर');
  String get navStudio => _pick('Studio', 'स्टूडियो');
  String get navPad => _pick('Pad', 'पैड');
  String get navLibrary => _pick('Library', 'लाइब्रेरी');
  String get navSettings => _pick('Settings', 'सेटिंग्स');

  // Home screen
  String get heroTitle => _pick('Explore. Create. Express.', 'खोजें। बनाएं। सजाएं।');
  String get heroSubtitle => _pick(
        'Your offline workspace for Unicode characters and creative text.',
        'यूनिकोड अक्षरों और स्टाइलिश टेक्स्ट के लिए आपका ऑफलाइन टूल।',
      );
  String get quickAccess => _pick('QUICK ACCESS', 'त्वरित उपयोग');
  String get cardExplorerTitle => _pick('Unicode Explorer', 'यूनिकोड एक्सप्लोरर');
  String get cardExplorerSubtitle => _pick('Find any character', 'कोई भी अक्षर खोजें');
  String get cardBlocksTitle => _pick('Unicode Blocks', 'यूनिकोड ब्लॉक');
  String get cardBlocksSubtitle => _pick('Browse block by block', 'ब्लॉक के अनुसार देखें');
  String get cardStudioTitle => _pick('Name Studio', 'नेम स्टूडियो');
  String get cardStudioSubtitle => _pick('Style your name', 'अपना नाम स्टाइल करें');
  String get cardPadTitle => _pick('Classic Pad', 'क्लासिक पैड');
  String get cardPadSubtitle => _pick('Type any Unicode character', 'कोई भी यूनिकोड अक्षर लिखें');
  String get cardSymbolsTitle => _pick('Emoji & Symbols', 'इमोजी और सिंबल');
  String get cardSymbolsSubtitle => _pick('Browse and copy symbols', 'सिंबल देखें और कॉपी करें');
  String get cardMegaBrowserTitle => _pick('Mega Decorative Browser', 'मेगा डेकोरेटिव ब्राउज़र');
  String get cardMegaBrowserSubtitle => _pick('Search 3,890+ marks, frames & FF icons', '3,890+ मार्क्स, फ्रेम और FF सिंबल खोजें');
  String get cardCollectionsTitle => _pick('Custom Collections', 'कस्टम कलेक्शन');
  String get cardCollectionsSubtitle => _pick('Group your favorite symbols', 'पसंदीदा सिंबल सेव करें');
  String get cardCombiningTitle => _pick('Combining Marks Lab', 'कंबाइनिंग मार्क्स लैब');
  String get cardCombiningSubtitle => _pick('Experiment with marks', 'मार्क्स के साथ प्रयोग करें');

  // Settings screen
  String get settingsTitle => _pick('Settings', 'सेटिंग्स');
  String get appearanceSection => _pick('Appearance', 'थीम और दिखावट');
  String get themeDark => _pick('Dark', 'डार्क');
  String get themeLight => _pick('Light', 'लाइट');
  String get themeSystem => _pick('System', 'सिस्टम');
  String get languageSection => _pick('Language', 'भाषा');
  String get languageEnglish => 'English';
  String get languageHindi => 'हिन्दी';
  String get unicodeDbSection => _pick('Unicode database', 'यूनिकोड डेटाबेस');
  String get dbChecking => _pick('Checking installed data...', 'इंस्टॉल किया गया डेटा जांचा जा रहा है...');
  String get dbNotInstalled => _pick(
        'Not installed. Download the official Unicode data once; after that the app works offline.',
        'डेटा इंस्टॉल नहीं है। एक बार आधिकारिक यूनिकोड डेटा डाउनलोड करें; इसके बाद ऐप पूरी तरह ऑफलाइन चलता है।',
      );
  String dbReady(String version, int count) => _pick(
        'Unicode $version installed ($count explicit characters).',
        'यूनिकोड $version इंस्टॉल है ($count अक्षर उपलब्ध)।',
      );
  String get dbFailed => _pick(
        'Unicode data is not available.',
        'यूनिकोड डेटा उपलब्ध नहीं है।',
      );
  String get downloadData => _pick('Download Unicode data', 'यूनिकोड डेटा डाउनलोड करें');
  String get checkUpdates => _pick('Check for updates', 'अपडेट जांचें');
  String updateTo(String version) => _pick('Update to $version', '$version पर अपडेट करें');
  String get offlinePrivacyTitle => _pick('Offline & Privacy', 'ऑफलाइन और गोपनीयता');
  String get offlinePrivacyBody => _pick(
        'Works offline after the one-time Unicode download. No account or login required. No ads or tracking.',
        'एक बार यूनिकोड डेटा डाउनलोड करने के बाद ऐप ऑफलाइन चलता है। किसी लॉगिन या अकाउंट की जरूरत नहीं। कोई विज्ञापन नहीं।',
      );
  String get unicodeAttribution => _pick(
        'Unicode data: \u00a9 Unicode, Inc., distributed under the Unicode License. Source: unicode.org/Public/UCD/latest.',
        'यूनिकोड डेटा: \u00a9 Unicode, Inc. (Unicode License). स्रोत: unicode.org/Public/UCD/latest.',
      );

  // Library screen
  String get libraryTitle => _pick('My Library', 'मेरी लाइब्रेरी');
  String get tabFavorites => _pick('Favorites', 'पसंदीदा');
  String get tabHistory => _pick('History', 'इतिहास');
  String get searchLibraryHint => _pick('Search favorites or history...', 'पसंदीदा या इतिहास खोजें...');
  String get clearHistory => _pick('Clear history', 'इतिहास साफ करें');
  String get clearSearch => _pick('Clear search', 'खोज साफ करें');
  String get copy => _pick('Copy', 'कॉपी');
  String get share => _pick('Share', 'शेयर');
  String get addToCollection =>
      _pick('Add to collection', 'कलेक्शन में जोड़ें');
  String get edit => _pick('Edit', 'संपादित करें');
  String get duplicate => _pick('Duplicate', 'डुप्लिकेट');
  String get remove => _pick('Remove', 'हटाएं');
  String get save => _pick('Save', 'सेव करें');
  String get cancel => _pick('Cancel', 'रद्द करें');
  String get close => _pick('Close', 'बंद करें');
  String get delete => _pick('Delete', 'हटाएं');
  String get rename => _pick('Rename', 'नाम बदलें');
  String get copiedFromLibrary => _pick('Copied from Library', 'लाइब्रेरी से कॉपी किया गया');
  String get editFavoriteTitle => _pick('Edit favorite', 'पसंदीदा बदलें');
  String get titleLabel => _pick('Title', 'शीर्षक');
  String get contentLabel => _pick('Text / Symbol', 'टेक्स्ट / सिंबल');
  String get emptyHistoryTitle => _pick('No recent activity', 'अभी कोई गतिविधि नहीं');
  String get emptyHistorySubtitle => _pick(
        'Items you create or copy will appear here.',
        'आप जो भी बनाएंगे या कॉपी करेंगे, वह यहां दिखेगा।',
      );
  String get emptyFavoritesTitle => _pick('No favorites yet', 'अभी कोई पसंदीदा नहीं');
  String get emptyFavoritesSubtitle => _pick(
        'Save symbols and decorated text to find them quickly.',
        'जल्दी खोजने के लिए सिंबल और सजाए गए नाम यहां सेव करें।',
      );
  String get noMatchingItems => _pick('No matching items', 'कोई मिलता-जुलता आइटम नहीं');

  // Custom Symbol Collections
  String get collectionsTitle => _pick('Custom Collections', 'कस्टम कलेक्शन');
  String get newCollection => _pick('New collection', 'नया कलेक्शन');
  String get collectionNameLabel => _pick('Collection name', 'कलेक्शन का नाम');
  String get collectionNameHint => _pick('e.g. Gaming icons, Hearts, Stars', 'जैसे: गेमिंग आइकन, स्टार्स');
  String get emptyCollectionsTitle => _pick('No custom collections yet', 'अभी कोई कस्टम कलेक्शन नहीं');
  String get emptyCollectionsSubtitle => _pick(
        'Create groups for your favorite symbols, emojis, or code points like U+2605.',
        'अपने पसंदीदा सिंबल, इमोजी या कोड पॉइंट (जैसे U+2605) के लिए ग्रुप बनाएं।',
      );
  String get addSymbol => _pick('Add symbol', 'सिंबल जोड़ें');
  String get addSymbolHint => _pick('Paste glyph or type U+2605', 'सिंबल पेस्ट करें या U+2605 लिखें');
  String get invalidCodePoint => _pick(
        'Enter a symbol or valid code point (e.g. U+2605).',
        'सही सिंबल या कोड पॉइंट लिखें (जैसे U+2605)।',
      );
  String collectionItemsCount(int count) =>
      _pick(count == 1 ? '1 symbol' : '$count symbols', '$count सिंबल');
  String get copied => _pick('Copied', 'कॉपी हो गया');
  String get exportJson => _pick('Export JSON', 'JSON एक्सपोर्ट करें');
  String get importJson => _pick('Import JSON', 'JSON इम्पोर्ट करें');
  String get exportedToClipboard =>
      _pick('Collections JSON copied to clipboard', 'कलेक्शन JSON क्लिपबोर्ड पर कॉपी हो गया');
  String get importSuccess =>
      _pick('Collections imported', 'कलेक्शन इम्पोर्ट हो गए');
  String get importFailed =>
      _pick('Invalid collections JSON in clipboard', 'क्लिपबोर्ड में सही कलेक्शन JSON नहीं है');
  String get create => _pick('Create', 'बनाएं');
  String get add => _pick('Add', 'जोड़ें');
  String get emptyCollectionItems =>
      _pick('No symbols yet. Tap + Add symbol.', 'अभी कोई सिंबल नहीं। सिंबल जोड़ने के लिए + दबाएं।');
  String get openCollections => _pick('Custom collections', 'कस्टम कलेक्शन खोलें');
}
