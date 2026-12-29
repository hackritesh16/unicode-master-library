import '../unicode/code_point.dart';

/// A curated, searchable entry for the Style Palette.
///
/// [value] is the exact text copied to the clipboard. Combining marks use a
/// dotted-circle preview so they remain visible without changing copy output.
class StylePaletteEntry {
  const StylePaletteEntry({
    required this.name,
    required this.category,
    required this.codePoint,
    required this.value,
    this.isCombiningMark = false,
  });

  final String name;
  final String category;
  final int codePoint;
  final String value;
  final bool isCombiningMark;

  String get code => formatCodePoint(codePoint);
  String get preview => isCombiningMark ? '\u25CC$value' : value;
}

abstract final class StylePalette {
  static const entries = <StylePaletteEntry>[
    StylePaletteEntry(name: 'Combining Grave Accent', category: 'Above marks', codePoint: 0x0300, value: '\u0300', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Acute Accent', category: 'Above marks', codePoint: 0x0301, value: '\u0301', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Circumflex Accent', category: 'Above marks', codePoint: 0x0302, value: '\u0302', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Tilde', category: 'Above marks', codePoint: 0x0303, value: '\u0303', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Macron', category: 'Above marks', codePoint: 0x0304, value: '\u0304', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Overline', category: 'Above marks', codePoint: 0x0305, value: '\u0305', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Dot Above', category: 'Above marks', codePoint: 0x0307, value: '\u0307', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Diaeresis', category: 'Above marks', codePoint: 0x0308, value: '\u0308', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Ring Above', category: 'Above marks', codePoint: 0x030A, value: '\u030A', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Double Acute Accent', category: 'Above marks', codePoint: 0x030B, value: '\u030B', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Caron', category: 'Above marks', codePoint: 0x030C, value: '\u030C', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Dot Below', category: 'Below marks', codePoint: 0x0323, value: '\u0323', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Diaeresis Below', category: 'Below marks', codePoint: 0x0324, value: '\u0324', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Ring Below', category: 'Below marks', codePoint: 0x0325, value: '\u0325', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Cedilla', category: 'Below marks', codePoint: 0x0327, value: '\u0327', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Ogonek', category: 'Below marks', codePoint: 0x0328, value: '\u0328', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Low Line', category: 'Below marks', codePoint: 0x0332, value: '\u0332', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Double Low Line', category: 'Below marks', codePoint: 0x0333, value: '\u0333', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Short Stroke Overlay', category: 'Overlay marks', codePoint: 0x0335, value: '\u0335', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Long Stroke Overlay', category: 'Overlay marks', codePoint: 0x0336, value: '\u0336', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Short Solidus Overlay', category: 'Overlay marks', codePoint: 0x0337, value: '\u0337', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Long Solidus Overlay', category: 'Overlay marks', codePoint: 0x0338, value: '\u0338', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Enclosing Circle', category: 'Enclosing marks', codePoint: 0x20DD, value: '\u20DD', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Enclosing Square', category: 'Enclosing marks', codePoint: 0x20DE, value: '\u20DE', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Enclosing Diamond', category: 'Enclosing marks', codePoint: 0x20DF, value: '\u20DF', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Enclosing Circle Backslash', category: 'Enclosing marks', codePoint: 0x20E0, value: '\u20E0', isCombiningMark: true),
    StylePaletteEntry(name: 'Black Star', category: 'Stars', codePoint: 0x2605, value: '★'),
    StylePaletteEntry(name: 'White Star', category: 'Stars', codePoint: 0x2606, value: '☆'),
    StylePaletteEntry(name: 'Sparkles', category: 'Stars', codePoint: 0x2728, value: '✨'),
    StylePaletteEntry(name: 'Black Heart Suit', category: 'Hearts', codePoint: 0x2665, value: '♥'),
    StylePaletteEntry(name: 'White Heart Suit', category: 'Hearts', codePoint: 0x2661, value: '♡'),
    StylePaletteEntry(name: 'Heavy Black Heart', category: 'Hearts', codePoint: 0x2764, value: '❤'),
    StylePaletteEntry(name: 'Rightwards Arrow', category: 'Arrows', codePoint: 0x2192, value: '→'),
    StylePaletteEntry(name: 'Rightwards Double Arrow', category: 'Arrows', codePoint: 0x21D2, value: '⇒'),
    StylePaletteEntry(name: 'North East Arrow', category: 'Arrows', codePoint: 0x2197, value: '↗'),
    StylePaletteEntry(name: 'South East Arrow', category: 'Arrows', codePoint: 0x2198, value: '↘'),
    StylePaletteEntry(name: 'Black Diamond', category: 'Shapes', codePoint: 0x25C6, value: '◆'),
    StylePaletteEntry(name: 'White Diamond', category: 'Shapes', codePoint: 0x25C7, value: '◇'),
    StylePaletteEntry(name: 'Black Circle', category: 'Shapes', codePoint: 0x25CF, value: '●'),
    StylePaletteEntry(name: 'White Circle', category: 'Shapes', codePoint: 0x25CB, value: '○'),
    StylePaletteEntry(name: 'Black Square', category: 'Shapes', codePoint: 0x25A0, value: '■'),
    StylePaletteEntry(name: 'White Square', category: 'Shapes', codePoint: 0x25A1, value: '□'),
    StylePaletteEntry(name: 'Music Note', category: 'Music', codePoint: 0x266A, value: '♪'),
    StylePaletteEntry(name: 'Beamed Eighth Notes', category: 'Music', codePoint: 0x266B, value: '♫'),
    // Pro / Hard bio marks (curved connected underlines & multi-script marks)
    StylePaletteEntry(name: 'Meetei Mayek Apun Iyek (Connected Underline)', category: 'Pro / Hard Marks', codePoint: 0xABED, value: '\uABED', isCombiningMark: true),
    StylePaletteEntry(name: 'Limbu Sign Sa-I (Underline)', category: 'Pro / Hard Marks', codePoint: 0x193B, value: '\u193B', isCombiningMark: true),
    StylePaletteEntry(name: 'Meetei Mayek Vowel Sign Anap', category: 'Pro / Hard Marks', codePoint: 0xABE5, value: '\uABE5', isCombiningMark: true),
    StylePaletteEntry(name: 'Meetei Mayek Vowel Sign Unap', category: 'Pro / Hard Marks', codePoint: 0xABE8, value: '\uABE8', isCombiningMark: true),
    StylePaletteEntry(name: 'Limbu Small Letter Anusvara', category: 'Pro / Hard Marks', codePoint: 0x1932, value: '\u1932', isCombiningMark: true),
    StylePaletteEntry(name: 'Limbu Small Letter Nga', category: 'Pro / Hard Marks', codePoint: 0x1931, value: '\u1931', isCombiningMark: true),
    StylePaletteEntry(name: 'Hebrew Mark Masora Circle', category: 'Pro / Hard Marks', codePoint: 0x05AF, value: '\u05AF', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining X Above', category: 'Pro / Hard Marks', codePoint: 0x033D, value: '\u033D', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Parentheses Above', category: 'Pro / Hard Marks', codePoint: 0x1ABB, value: '\u1ABB', isCombiningMark: true),
    // Exotic bio ornaments & lookalikes
    StylePaletteEntry(name: 'Ogham Space Mark (Dash)', category: 'Exotic Ornaments', codePoint: 0x1680, value: '\u1680'),
    StylePaletteEntry(name: 'En Dash', category: 'Exotic Ornaments', codePoint: 0x2013, value: '–'),
    StylePaletteEntry(name: 'Balinese Musical Symbol Ping', category: 'Exotic Ornaments', codePoint: 0x1B7C, value: '᭼'),
    StylePaletteEntry(name: 'Circle With Vertical Fill', category: 'Exotic Ornaments', codePoint: 0x25CD, value: '◍'),
    StylePaletteEntry(name: 'Ethiopic Tonal Mark Yizet', category: 'Exotic Ornaments', codePoint: 0x1390, value: '᎐'),
    StylePaletteEntry(name: 'Tagalog Letter Ta', category: 'Exotic Ornaments', codePoint: 0x1706, value: 'ᜆ'),
    StylePaletteEntry(name: 'Gothic Letter Ahsa (A)', category: 'Exotic Ornaments', codePoint: 0x10330, value: '𐌰'),
    StylePaletteEntry(name: 'Gothic Letter Kusma (K)', category: 'Exotic Ornaments', codePoint: 0x1033A, value: '𐌺'),
    StylePaletteEntry(name: 'Math Bold Capital Nu (N)', category: 'Exotic Ornaments', codePoint: 0x1D6B4, value: '𝚴'),
    StylePaletteEntry(name: 'Cherokee Small Letter V (i)', category: 'Exotic Ornaments', codePoint: 0xAB75, value: 'ꭵ'),
    StylePaletteEntry(name: 'Math Bold Small Epsilon (e)', category: 'Exotic Ornaments', codePoint: 0x1D6C6, value: '𝛆'),
    StylePaletteEntry(name: 'Math Bold Small Delta (s)', category: 'Exotic Ornaments', codePoint: 0x1D6C5, value: '𝛅'),
    // Master seamless lines, combining arrows & geometric anchors (UnicodePad pro style)
    StylePaletteEntry(name: 'Combining X Below', category: 'Pro / Hard Marks', codePoint: 0x0353, value: '\u0353', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Left Arrow Below', category: 'Pro / Hard Marks', codePoint: 0x20EE, value: '\u20EE', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Right Arrow Below', category: 'Pro / Hard Marks', codePoint: 0x20EF, value: '\u20EF', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Leftwards Arrow Overlay', category: 'Pro / Hard Marks', codePoint: 0x20EA, value: '\u20EA', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Wide Bridge Above', category: 'Pro / Hard Marks', codePoint: 0x20E9, value: '\u20E9', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Right Harpoon Below', category: 'Pro / Hard Marks', codePoint: 0x20EC, value: '\u20EC', isCombiningMark: true),
    StylePaletteEntry(name: 'Combining Right Arrow Above', category: 'Pro / Hard Marks', codePoint: 0x20D7, value: '\u20D7', isCombiningMark: true),
    StylePaletteEntry(name: 'Z Notation Spot', category: 'Exotic Ornaments', codePoint: 0x2981, value: '⦁'),
    StylePaletteEntry(name: 'Horizontal Line Extension', category: 'Exotic Ornaments', codePoint: 0x23AF, value: '⎯'),
    StylePaletteEntry(name: 'Straightness Line', category: 'Exotic Ornaments', codePoint: 0x23E4, value: '⏤'),
    StylePaletteEntry(name: 'Therefore Triple Dot', category: 'Exotic Ornaments', codePoint: 0x2234, value: '∴'),
    StylePaletteEntry(name: 'APL Star Diaeresis', category: 'Exotic Ornaments', codePoint: 0x2363, value: '⍣'),
    StylePaletteEntry(name: 'Tibetan Triple Circle', category: 'Exotic Ornaments', codePoint: 0x0FCE, value: '࿎'),
    // Iconic Free Fire clan / badge / invisible-space characters
    StylePaletteEntry(name: 'Free Fire Invisible Space (Hangul Filler)', category: 'Free Fire Symbols', codePoint: 0x3164, value: '\u3164'),
    StylePaletteEntry(name: 'Braille Blank Space', category: 'Free Fire Symbols', codePoint: 0x2800, value: '\u2800'),
    StylePaletteEntry(name: 'FF Crown Emblem (CJK 4E97)', category: 'Free Fire Symbols', codePoint: 0x4E97, value: '亗'),
    StylePaletteEntry(name: 'FF Clan Mark (CJK 4E48)', category: 'Free Fire Symbols', codePoint: 0x4E48, value: '么'),
    StylePaletteEntry(name: 'FF Katakana Smile (Tsu)', category: 'Free Fire Symbols', codePoint: 0x30C4, value: 'ツ'),
    StylePaletteEntry(name: 'FF Javanese Wing Mark', category: 'Free Fire Symbols', codePoint: 0xA9C4, value: '᭄'),
    StylePaletteEntry(name: 'FF Tibetan Wing Tail', category: 'Free Fire Symbols', codePoint: 0x0FD0, value: '࿐'),
    StylePaletteEntry(name: 'FF Cross Blade (Yi)', category: 'Free Fire Symbols', codePoint: 0x4E42, value: '乂'),
    StylePaletteEntry(name: 'FF Left Ornate Bracket', category: 'Free Fire Symbols', codePoint: 0xA9C1, value: '꧁'),
    StylePaletteEntry(name: 'FF Right Ornate Bracket', category: 'Free Fire Symbols', codePoint: 0xA9C2, value: '꧂'),
    StylePaletteEntry(name: 'FF Sword / Cross Mark', category: 'Free Fire Symbols', codePoint: 0x0F12, value: '༒'),
    StylePaletteEntry(name: 'FF Khanda Emblem', category: 'Free Fire Symbols', codePoint: 0x262C, value: '☬'),
    StylePaletteEntry(name: 'FF Double Smile Tail', category: 'Free Fire Symbols', codePoint: 0x3032, value: '〲'),
    StylePaletteEntry(name: 'FF Pointing Hand', category: 'Free Fire Symbols', codePoint: 0x261E, value: '☞'),
    StylePaletteEntry(name: 'FF Circled Nine', category: 'Free Fire Symbols', codePoint: 0x2788, value: '➈'),
    StylePaletteEntry(name: 'FF Verified Badge V', category: 'Free Fire Symbols', codePoint: 0x1F165, value: '🅥'),
    StylePaletteEntry(name: 'FF Bamum Wing Mark', category: 'Free Fire Symbols', codePoint: 0x1690D, value: '𖤍'),
    StylePaletteEntry(name: 'FF Bamum Sun Mark', category: 'Free Fire Symbols', codePoint: 0x16913, value: '𖤓'),
    StylePaletteEntry(name: 'Ethiopic Combining Gemination', category: 'Pro / Hard Marks', codePoint: 0x135D, value: '\u135D', isCombiningMark: true),
    StylePaletteEntry(name: 'Hebrew Accent Qarney Para', category: 'Pro / Hard Marks', codePoint: 0x059F, value: '\u059F', isCombiningMark: true),
  ];

  static List<String> get categories => [
        'All',
        ...entries.map((entry) => entry.category).toSet(),
      ];

  /// Searches by official Unicode name, visible glyph or code point.
  static List<StylePaletteEntry> search(
    String query, {
    String category = 'All',
  }) {
    final q = query.trim().toLowerCase();
    return entries.where((entry) {
      if (category != 'All' && entry.category != category) return false;
      if (q.isEmpty) return true;
      return entry.name.toLowerCase().contains(q) ||
          entry.value.contains(query.trim()) ||
          entry.code.toLowerCase().contains(q) ||
          entry.codePoint.toRadixString(16).toLowerCase() == q.replaceFirst('u+', '');
    }).toList(growable: false);
  }
}
