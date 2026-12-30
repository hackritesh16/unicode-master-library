import 'graphemes.dart';
import 'pro_name_engine.dart';

/// Interpreted result of a natural-language, Hinglish, single-letter, or
/// symbol query typed into Name Studio's smart search bar.
class SmartQueryIntent {
  const SmartQueryIntent({
    required this.name,
    required this.summary,
    this.mode,
    this.freeFireStyle,
    this.enableAdvancedUnicode = false,
    this.enableMegaDecorative = false,
    this.isSingleLetter = false,
    this.symbolSearchQuery,
  });

  /// Extracted clean name (empty when the user only asked for a style/bio).
  final String name;

  /// Short human-readable badge shown in the UI (e.g. `Ronak · Pro Bio`).
  final String summary;

  /// Detected target section (`normal`, `proBio`, `freeFire`), or null to keep
  /// the user's current selection.
  final NameStudioMode? mode;

  /// Detected Free Fire sub-style when [mode] is [NameStudioMode.freeFire].
  final FreeFireStyle? freeFireStyle;

  final bool enableAdvancedUnicode;
  final bool enableMegaDecorative;

  /// True when the user entered a single character (e.g. `"R"`, `"a"`).
  final bool isSingleLetter;

  /// Non-null when the user looks like they want to browse/copy symbols
  /// (e.g. `"arrow"`, `"star"`, `"heart"`, `"U+2605"`).
  final String? symbolSearchQuery;
}

/// Parses free-form Hindi / Hinglish / English queries such as:
/// - `"mujhe Ronak Naam Ka special design banaa do"` → `Ronak` + `Pro Bio` + Advanced + Mega
/// - `"mere ko bio likh do"` → `Pro Bio` + Mega
/// - `"free fire king attitude"` → `Free Fire` + `Attitude`
/// - `"R"` → single-letter mode (all Unicode A–Z variations + designs!)
/// - `"arrow"` / `"U+2605"` → offers direct jump into Mega Decorative Browser
abstract final class SmartQueryParser {
  static const Set<String> _stopWords = {
    'mujhe', 'mjhe', 'mujhko', 'mere', 'mera', 'meri', 'ko', 'ka', 'ke', 'ki',
    'naam', 'nam', 'name', 'naame', 'special', 'stylish', 'design', 'dizain',
    'style', 'banaa', 'banao', 'bana', 'banado', 'bna', 'bnado', 'do', 'de',
    'dedo', 'likh', 'likhdo', 'likho', 'bio', 'pro', 'hard', 'best', 'new',
    'cool', 'unique', 'vip', 'for', 'make', 'create', 'generate', 'please',
    'pls', 'plz', 'give', 'me', 'a', 'an', 'the', 'of', 'with', 'in', 'ek',
    'bahut', 'koi', 'alag', 'wala', 'wali', 'chahiye', 'free', 'fire', 'ff',
    'freefire', 'gaming', 'nick', 'nickname', 'normal', 'simple', 'font',
    'unicode', 'advanced', 'mega', 'decorative', 'symbol', 'symbols',
    'boss', 'king', 'attitude', 'girl', 'clan', 'exotic', 'instagram', 'insta',
    'whatsapp', 'fb', 'facebook', 'youtube', 'yt', 'bgmi', 'pubg',
    'मुझे', 'मेरे', 'मेरा', 'नाम', 'का', 'के', 'की', 'को', 'बना', 'बनाओ', 'दो',
    'दे', 'लिख', 'बायो', 'डिज़ाइन', 'डिजाइन', 'स्पेशल', 'स्टाइलिश',
  };

  static const Set<String> _symbolKeywords = {
    'arrow', 'star', 'heart', 'crown', 'flower', 'line', 'lines', 'rail',
    'underline', 'bracket', 'brackets', 'frame', 'dot', 'cross', 'sword',
    'fire', 'flame', 'skull', 'moon', 'sun', 'music', 'wing', 'circle',
    'box', 'diamond', 'sparkle', 'space', 'invisible', 'mark', 'marks',
    'emoji', 'symbol', 'symbols', 'ornament',
  };

  static SmartQueryIntent parse(String rawInput, {String fallbackName = ''}) {
    final trimmed = rawInput.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) {
      return SmartQueryIntent(name: fallbackName, summary: '');
    }

    final lower = trimmed.toLowerCase();

    // 1. Direct U+XXXX / 0xXXXX symbol lookup
    if (RegExp(r'^(u\+|0x)[0-9a-f]{2,6}$', caseSensitive: false)
        .hasMatch(trimmed)) {
      return SmartQueryIntent(
        name: fallbackName,
        summary: 'Symbol search: $trimmed',
        symbolSearchQuery: trimmed,
      );
    }

    // 2. Single-character input (e.g. "R", "s", "A")
    final graphemes = splitGraphemes(trimmed);
    if (graphemes.length == 1 && !RegExp(r'\s').hasMatch(trimmed)) {
      return SmartQueryIntent(
        name: trimmed,
        summary: 'Single letter "$trimmed" · All variations',
        enableAdvancedUnicode: true,
        isSingleLetter: true,
      );
    }

    // 3. Detect pure symbol keyword search (e.g. "arrow", "star crown")
    final words = trimmed.split(' ');
    final lowerWords = [for (final w in words) w.toLowerCase()];
    final allSymbolWords =
        lowerWords.every((w) => _symbolKeywords.contains(w) || w == 'for');
    if (allSymbolWords) {
      return SmartQueryIntent(
        name: fallbackName,
        summary: 'Symbol browser: $trimmed',
        symbolSearchQuery: trimmed,
      );
    }

    // 4. Detect intent keywords across Hinglish / Hindi / English
    final wantsFreeFire = lower.contains('free fire') ||
        lower.contains('freefire') ||
        lowerWords.contains('ff') ||
        lowerWords.contains('bgmi') ||
        lowerWords.contains('pubg');

    final wantsProBio = lowerWords.contains('bio') ||
        lowerWords.contains('बायो') ||
        lowerWords.contains('special') ||
        lowerWords.contains('स्पेशल') ||
        lowerWords.contains('hard') ||
        lowerWords.contains('pro') ||
        lowerWords.contains('stylish') ||
        lowerWords.contains('स्टाइलिश') ||
        lowerWords.contains('insta') ||
        lowerWords.contains('instagram') ||
        lowerWords.contains('unicode') ||
        lowerWords.contains('advanced') ||
        lowerWords.contains('mega');

    final wantsNormal =
        lowerWords.contains('normal') || lowerWords.contains('simple');

    NameStudioMode? mode;
    if (wantsFreeFire) {
      mode = NameStudioMode.freeFire;
    } else if (wantsProBio) {
      mode = NameStudioMode.proBio;
    } else if (wantsNormal) {
      mode = NameStudioMode.normal;
    }

    FreeFireStyle? ffStyle;
    if (wantsFreeFire) {
      if (lowerWords.contains('boss')) {
        ffStyle = FreeFireStyle.boss;
      } else if (lowerWords.contains('king')) {
        ffStyle = FreeFireStyle.king;
      } else if (lowerWords.contains('attitude')) {
        ffStyle = FreeFireStyle.attitude;
      } else if (lowerWords.contains('girl')) {
        ffStyle = FreeFireStyle.girl;
      } else if (lowerWords.contains('clan')) {
        ffStyle = FreeFireStyle.clan;
      } else if (lowerWords.contains('exotic')) {
        ffStyle = FreeFireStyle.exotic;
      }
    }

    final hasSentenceKeywords =
        lowerWords.any((w) => _stopWords.contains(w)) && words.length >= 2;

    // Plain name (no sentence filler words)
    if (!hasSentenceKeywords) {
      return SmartQueryIntent(
        name: trimmed,
        summary: '',
        mode: mode,
        freeFireStyle: ffStyle,
      );
    }

    // Extract actual name words by stripping Hinglish/English intent words.
    final extracted = <String>[];
    for (final w in words) {
      final cleaned = w.replaceAll(RegExp(r'[,!?."]+'), '');
      if (cleaned.isEmpty) continue;
      if (_stopWords.contains(cleaned.toLowerCase())) continue;
      extracted.add(cleaned);
    }

    final finalName = extracted.isNotEmpty
        ? extracted.join(' ')
        : (fallbackName.trim().isNotEmpty
            ? fallbackName.trim()
            : (wantsFreeFire ? 'King' : 'Bio'));

    final parts = <String>[finalName];
    if (mode == NameStudioMode.freeFire) {
      parts.add(ffStyle == null ? 'Free Fire' : 'Free Fire · ${ffStyle.label}');
    } else if (mode == NameStudioMode.proBio) {
      parts.add('Pro Bio');
    } else if (mode == NameStudioMode.normal) {
      parts.add('Normal');
    }

    final enableAdvanced = wantsProBio ||
        lowerWords.contains('special') ||
        lowerWords.contains('unique') ||
        lowerWords.contains('advanced');
    final enableMega =
        wantsProBio || wantsFreeFire || lowerWords.contains('decorative');

    return SmartQueryIntent(
      name: finalName,
      summary: parts.join(' · '),
      mode: mode,
      freeFireStyle: ffStyle,
      enableAdvancedUnicode: enableAdvanced,
      enableMegaDecorative: enableMega,
    );
  }
}
