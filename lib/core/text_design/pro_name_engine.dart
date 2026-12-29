import 'dart:math';

import 'combining_marks.dart';
import 'design_types.dart';
import 'graphemes.dart';
import 'lookalikes.dart';
import 'text_fonts.dart';

/// Maximum nickname slot length enforced by Free Fire / Free Fire MAX.
const int freeFireMaxSlots = 12;

/// Hangul Filler (`U+3164`): the community-standard invisible space accepted
/// by Free Fire because regular keyboard spaces are rejected.
const String freeFireInvisibleSpace = '\u3164';

/// Approximate slot count used by Free Fire (UTF-16 code units; non-BMP glyphs
/// count as 2 slots — the "double character trap").
int freeFireSlotCount(String text) => text.codeUnits.length;

/// Three creation styles exposed inside Name Studio.
enum NameStudioMode { normal, proBio, freeFire }

/// NickFinder / YouTube inspired Free Fire nickname styles.
enum FreeFireStyle {
  all('All'),
  boss('Boss'),
  king('King'),
  attitude('Attitude'),
  girl('Girl');

  const FreeFireStyle(this.label);
  final String label;
}

/// Architectural pattern for each Pro Bio design so outputs look genuinely
/// varied — never copy-pasting one reference name's fixed prefix/suffix.
enum _ProArchetype {
  floatingTagLine,
  arrowClash,
  boxedHeroLetter,
  dottedLineArt,
  twoWordBridge,
  underWavePro,
  symmetricFrame,
  minimalProTag,
  doubleRailSandwich,
  arrowPierced,
}

/// Generator for:
/// 1. **Pro Bio** — 8 procedural UnicodePad / Bk-Tips–inspired archetypes
///    (floating small tags on lines, arrow clash, boxed hero letter, dotted
///    line art, multi-script uneven underlines, mid-word bridges, symmetric
///    frames, minimal NickFinder tags).
/// 2. **Free Fire** — NickFinder.com–inspired unique nicknames using BMP-safe
///    lookalikes, small caps, community symbols and `U+3164` invisible space,
///    strictly capped at [freeFireMaxSlots] UTF-16 slots whenever input fits.
abstract final class ProNameEngine {
  static const _floatingTags = <String>[
    'cute',
    'king',
    'queen',
    'boss',
    'pro',
    'vip',
    'dark',
    'love',
    'fire',
    'star',
    'solo',
    'real',
    'only',
    'epic',
  ];

  // Small superscript letters for floating tags above lines (BMP-safe!).
  static const _superMap = <String, String>{
    'a': 'ᵃ', 'b': 'ᵇ', 'c': 'ᶜ', 'd': 'ᵈ', 'e': 'ᵉ', 'f': 'ᶠ', 'g': 'ᵍ',
    'h': 'ʰ', 'i': 'ⁱ', 'j': 'ʲ', 'k': 'ᵏ', 'l': 'ˡ', 'm': 'ᵐ', 'n': 'ⁿ',
    'o': 'ᵒ', 'p': 'ᵖ', 'q': 'ᑫ', 'r': 'ʳ', 's': 'ˢ', 't': 'ᵗ', 'u': 'ᵘ',
    'v': 'ᵛ', 'w': 'ʷ', 'x': 'ˣ', 'y': 'ʸ', 'z': 'ᶻ',
    '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶',
    '7': '⁷', '8': '⁸', '9': '⁹',
  };

  static const _leftArrows = <String>[
    '★―――→',
    '×――→',
    '⋆―►',
    '⎯⎯→',
    '•――➳',
    '°――➔',
    '×͜×―→',
    '✦――▸',
    '◈――➤',
    '⋆――»',
  ];

  static const _rightArrows = <String>[
    '←―――★',
    '←――×',
    '◄―⋆',
    '←⎯⎯',
    '➳――•',
    '➔――°',
    '←―×͜×',
    '◂――✦',
    '➤――◈',
    '«――⋆',
  ];

  static const _bridges = <String>[
    '➳',
    '➔',
    '⟿',
    '×',
    '•',
    '⸙',
    '♛',
    '♡',
    '⚔',
    '⚡',
    '🔥\u20DD',
    '🦋\u20DD',
    '⭐\u20DD',
    '👑\u20DD',
    '💎\u20DD',
    '🌹\u20DD',
  ];

  static const _lineChars = <String>['⎯', '⏤', '─', '―', '━', '═', '┄', '┈'];
  static const _lineDots = <String>['⦁', '∴', '⍣', '࿎', '×', '•', '∘', '°', '⋆', '✦', '✧', '◈', '◎', '˖'];
  static const _minimalTags = <String>['⸙', 'ツ', '亗', '∆', '彡', '࿐', '〆', 'メ', '★', '♡', '✧', '♛', '⍣', '࿎', '⦁'];

  static const _symFrames = <(String, String)>[
    ('꧁༺', '༻꧂'),
    ('꧁༒', '༒꧂'),
    ('《', '》'),
    ('『', '』'),
    ('〖', '〗'),
    ('⫷', '⫸'),
    ('×͜×', '×͜×'),
    ('°ㇱ', 'ㇱ°'),
    ('⎝⎝', '⎠⎠'),
    ('༺', '༻'),
    ('【', '】'),
    ('⟨', '⟩'),
  ];

  static const _underlines = <String>[
    '\uABED', // Meetei Mayek Apun Iyek (curved connected underline)
    '\u193B', // Limbu Sign Sa-I (low connector line)
    '\u0332', // Combining Low Line
    '\u0333', // Combining Double Low Line
  ];

  static const _accents = <String>[
    '\u033D', // Combining X Above
    '\u0353', // Combining X Below
    '\u20EE', // Combining Left Arrow Below
    '\u20EF', // Combining Right Arrow Below
    '\u20EA', // Combining Leftwards Arrow Overlay
    '\u20E9', // Combining Wide Bridge Above
    '\u20EC', // Combining Right Harpoon Below
    '\u20D7', // Combining Right Arrow Above
    '\u0307', // Dot Above
    '\u0308', // Diaeresis
    '\u030A', // Ring Above
    '\u0300', // Grave Accent
    '\u0323', // Dot Below
    '\u20DB', // Three Dots Above
    '\u05AF', // Hebrew Mark Masora Circle
    '\u1ABB', // Combining Parentheses Above
    '\u035B', // Zigzag Above
  ];

  // Combining marks specifically for razor-sharp arrow-pierced pro lines.
  static const _pierceMarks = <String>[
    '\u20EA', // leftwards arrow overlay
    '\u20EE', // left arrow below
    '\u20EF', // right arrow below
    '\u20E9', // wide bridge above
    '\u0353', // X below
    '\u033D', // X above
    '\u20EC', // right harpoon below
    '\u20D7', // right arrow above
  ];

  static const _proEmojis = <String>[
    '🔥', '🖤', '🌱', '🦋', '🌸', '👑', '⚡', '🥀', '🕊', '💀', '🌼', '💎', '✨',
  ];

  static const _heroBoxPairs = <(String, String)>[
    ('[', ']'),
    ('〖', '〗'),
    ('『', '』'),
    ('【', '】'),
    ('⟨', '⟩'),
    ('「', '」'),
    ('❨', '❩'),
  ];

  // NickFinder.com/freefire–verified BMP-safe frames & style pools.
  static const _ffFrames = <(String, String)>[
    ('', ''),
    ('꧁', '꧂'),
    ('꧁༒', '༒꧂'),
    ('꧁☬', '☬꧂'),
    ('『', '』'),
    ('【', '】'),
    ('《', '》'),
    ('〈', '〉'),
    ('⫷', '⫸'),
    ('×͜×', '×͜×'),
    ('°ㇱ', 'ㇱ°'),
    ('⎝', '⎠'),
    ('┌', '┐'),
    ('乂', '乂'),
    ('★', '★'),
    ('×', '×'),
    ('亗', '亗'),
    ('乡', '乡'),
    ('父', '父'),
    ('⚔', '⚔'),
    ('メ', 'メ'),
    ('', '⸙'),
    ('', 'ツ'),
    ('', '亗'),
    ('', 'メ'),
    ('', '〆'),
    ('', '々'),
    ('', '★'),
    ('', '⚡'),
    ('', '☠'),
    ('', '࿐'),
    ('', '彡'),
    ('', '∆'),
    ('', '!!'),
  ];

  static const _ffStyleFrames = <FreeFireStyle, List<(String, String)>>{
    FreeFireStyle.boss: [
      ('ᴮᴼˢˢ', ''),
      ('亗', '亗'),
      ('×͜×', '×͜×'),
      ('꧁༒', '༒꧂'),
      ('乂', '乂'),
      ('', 'ᴮᴼˢˢ'),
      ('', '࿐'),
      ('', '彡'),
      ('『', '』'),
      ('⫷', '⫸'),
      ('【', '】'),
      ('★', '★'),
      ('', '☠'),
      ('', '²™'),
    ],
    FreeFireStyle.king: [
      ('♛', '♛'),
      ('♚', '♚'),
      ('꧁☬', '☬꧂'),
      ('꧁༒', '༒꧂'),
      ('亗', '亗'),
      ('', 'ᴷᴵᴺᴳ'),
      ('ᴳᵒᵈ', ''),
      ('', 'ᴾᴿᴼ'),
      ('✟', '✟'),
      ('『', '』'),
      ('', 'ツ'),
      ('', '⸙'),
    ],
    FreeFireStyle.attitude: [
      ('☠', '☠'),
      ('乂', '乂'),
      ('×͜×', '×͜×'),
      ('°ㇱ', 'ㇱ°'),
      ('⫷', '⫸'),
      ('⚔', '⚔'),
      ('⚡', '⚡'),
      ('', '〆'),
      ('', 'メ'),
      ('', '乡'),
      ('父', '父'),
      ('', '∆'),
      ('༒', '༒'),
      ('', '!!'),
    ],
    FreeFireStyle.girl: [
      ('♡', '♡'),
      ('❥', '❥'),
      ('✧', '✧'),
      ('⎝', '⎠'),
      ('꧁༒', '༒꧂'),
      ('°ㇱ', 'ㇱ°'),
      ('『', '』'),
      ('《', '》'),
      ('♛', '♛'),
      ('', '⸙'),
      ('', '♡'),
      ('', 'ツ'),
    ],
  };

  static const _ffDividers = <String>[
    freeFireInvisibleSpace,
    '᭄',
    '・',
    '×',
    '丨',
    'メ',
    '々',
  ];

  static String _toSuperscript(String text, {bool spaced = false}) {
    final chars = <String>[];
    for (final rune in text.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      if (ch == ' ') {
        chars.add(' ');
      } else {
        chars.add(_superMap[ch] ?? ch);
      }
    }
    return spaced ? chars.join(' ') : chars.join();
  }

  /// Generates diverse, original Pro Bio designs across 8 rotating
  /// composition archetypes (never repeating the same fixed template).
  ///
  /// When [floatingTag] is provided (e.g., `'cute'`, `'meri maa'`, `'king'`),
  /// floating-tag archetypes place that exact word in tiny letters above lines.
  static DesignBatch generateProBio(
    String rawName, {
    int count = 20,
    int? seed,
    bool useLookalikes = true,
    bool useMarks = true,
    String floatingTag = '',
    Set<String> exclude = const {},
  }) {
    final name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) {
      return const DesignBatch(
        designs: [],
        requested: 0,
        notes: ['Enter a name to generate Pro Bio designs.'],
      );
    }

    final rng = Random(seed ?? DateTime.now().microsecondsSinceEpoch);
    final target = count.clamp(1, 100);
    final seen = <String>{...exclude};
    final designs = <GeneratedDesign>[];
    final words = name.split(' ');
    final customTag = floatingTag.trim();
    const archetypes = _ProArchetype.values;
    var attempts = 0;
    var cursor = 0;

    while (designs.length < target && attempts < target * 70) {
      attempts++;
      final archetype = archetypes[cursor % archetypes.length];
      cursor++;
      final text = _buildArchetype(
        archetype,
        words: words,
        rng: rng,
        useLookalikes: useLookalikes,
        useMarks: useMarks,
        customTag: customTag,
      );
      if (text.isEmpty || !seen.add(text)) continue;

      designs.add(
        GeneratedDesign(
          text: text,
          themeId: 'pro_hard',
          fontIds: [useLookalikes ? 'pro_exotic' : 'bold'],
          markCodePoints: useMarks
              ? (text.runes
                  .where((cp) =>
                      cp == 0xABED ||
                      cp == 0x193B ||
                      cp == 0x05AF ||
                      cp == 0x033D ||
                      cp == 0x1ABB ||
                      cp == 0x0332 ||
                      cp == 0x0333 ||
                      cp == 0x0307 ||
                      cp == 0x030A ||
                      cp == 0x20DB)
                  .toSet()
                  .toList()
                ..sort())
              : const [],
          warnings: const [
            CompatibilityWarning(
              WarningLevel.caution,
              'Pro Bio mixes multiple Unicode styles and decorative marks. '
              'Tap Details for a native Android preview.',
            ),
          ],
        ),
      );
    }

    return DesignBatch(
      designs: designs,
      requested: target,
      notes: designs.length < target
          ? ['Generated ${designs.length} unique Pro Bio designs.']
          : const [],
    );
  }

  static String _buildArchetype(
    _ProArchetype archetype, {
    required List<String> words,
    required Random rng,
    required bool useLookalikes,
    required bool useMarks,
    required String customTag,
  }) {
    final full = words.join(' ');
    switch (archetype) {
      case _ProArchetype.floatingTagLine:
        final tag = customTag.isNotEmpty ? customTag : _pick(_floatingTags, rng);
        final superTag = _toSuperscript(tag, spaced: rng.nextBool());
        final line = _pick(_lineChars, rng) * (2 + rng.nextInt(2));
        final dot = _pick(_lineDots, rng);
        final styled = _styleWord(
          full,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          markRate: 0.45,
        );
        final tail = rng.nextBool() ? ' $dot$line→' : ' $line${_pick(_minimalTags, rng)}';
        return '${_pick(_minimalTags, rng)}$line$superTag $dot $styled$tail';

      case _ProArchetype.arrowClash:
        final left = _pick(_leftArrows, rng);
        final right = _pick(_rightArrows, rng);
        final core = [
          for (final w in words)
            _styleWord(
              w,
              rng: rng,
              useLookalikes: useLookalikes,
              useMarks: useMarks,
              markRate: 0.35,
            ),
        ].join(' ${_pick(_bridges, rng)} ');
        return '$left $core $right';

      case _ProArchetype.boxedHeroLetter:
        final first = words.first;
        final gs = splitGraphemes(first);
        if (gs.isEmpty) return full;
        final box = _pick(_heroBoxPairs, rng);
        final heroIdx = rng.nextBool() ? 0 : gs.length - 1;
        final buf = StringBuffer();
        for (var i = 0; i < gs.length; i++) {
          final styled = _styleWord(
            gs[i],
            rng: rng,
            useLookalikes: useLookalikes,
            useMarks: useMarks && i != heroIdx,
            markRate: 0.4,
          );
          buf.write(i == heroIdx ? '${box.$1}$styled${box.$2}' : styled);
        }
        final rest = words.length > 1
            ? ' ${_styleWord(words.skip(1).join(' '), rng: rng, useLookalikes: useLookalikes, useMarks: useMarks, markRate: 0.3)}'
            : '';
        final tag = customTag.isNotEmpty
            ? ' ${_toSuperscript(customTag)}'
            : ' ${_pick(_minimalTags, rng)}';
        final dot = _pick(_lineDots, rng);
        final line = _pick(_lineChars, rng) * 2;
        return '$dot$line $buf$rest$tag $line$dot';

      case _ProArchetype.dottedLineArt:
        final lc = _pick(_lineChars, rng);
        final d1 = _pick(_lineDots, rng);
        final d2 = _pick(_lineDots, rng);
        final markOnLine = useMarks ? _pick(_accents, rng) : '';
        final left = '$d1$lc$markOnLine$lc$d2';
        final right = '$d2$lc$markOnLine$lc$d1';
        final core = _styleWord(
          full,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          markRate: 0.55,
        );
        return '$left $core $right';

      case _ProArchetype.twoWordBridge:
        final bridge = _pick(_bridges, rng);
        final d = _pick(_lineDots, rng);
        final core = words.length > 1
            ? [
                for (final w in words)
                  _styleWord(
                    w,
                    rng: rng,
                    useLookalikes: useLookalikes,
                    useMarks: useMarks,
                    markRate: 0.5,
                  ),
              ].join(' $bridge ')
            : '$bridge ${_styleWord(full, rng: rng, useLookalikes: useLookalikes, useMarks: useMarks, markRate: 0.5)} $bridge';
        final tag = customTag.isNotEmpty
            ? '${_toSuperscript(customTag)} '
            : '';
        return '$d $tag$core $d';

      case _ProArchetype.underWavePro:
        final core = [
          for (final w in words)
            _styleWord(
              w,
              rng: rng,
              useLookalikes: useLookalikes,
              useMarks: useMarks,
              markRate: 0.72,
            ),
        ].join(' ${_pick(_lineDots, rng)} ');
        final l = _pick(_minimalTags, rng);
        final r = _pick(_minimalTags, rng);
        return '$l $core $r';

      case _ProArchetype.symmetricFrame:
        final (l, r) = _pick(_symFrames, rng);
        final core = _styleWord(
          full,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          markRate: 0.35,
        );
        return '$l $core $r';

      case _ProArchetype.minimalProTag:
        final styled = useLookalikes
            ? Lookalikes.applyRandom(full, rng, bmpOnly: true, chance: 0.9)
            : TextFonts.smallCaps.apply(full);
        final spaced = splitGraphemes(styled).length <= 10 && rng.nextBool()
            ? splitGraphemes(styled).join(' ')
            : styled;
        final t1 = _pick(_minimalTags, rng);
        final t2 = _pick(_lineDots, rng);
        return rng.nextBool() ? '$spaced $t1' : '$t2 $spaced $t1';

      case _ProArchetype.doubleRailSandwich:
        // Seamless overline + underline sandwich (like HOTsPOt / MUTE Girl /
        // Feeling in UnicodePad pro tutorials) with optional floating tag.
        final tag = customTag.isNotEmpty
            ? '${_toSuperscript(customTag)} '
            : (rng.nextBool() ? '${_toSuperscript(_pick(_floatingTags, rng))} ' : '');
        final rail = '⎯${useMarks ? '\u0305\u0332' : ''}';
        final emoji = _pick(_proEmojis, rng);
        final buf = StringBuffer();
        for (final g in splitGraphemes(full)) {
          var styled = g;
          if (g.runes.length == 1) {
            final rune = g.runes.first;
            styled = useLookalikes && rng.nextDouble() < 0.65
                ? (Lookalikes.forRune(rune, bmpOnly: false).isNotEmpty
                    ? _pick(Lookalikes.forRune(rune, bmpOnly: false), rng)
                    : TextFonts.bold.apply(g))
                : TextFonts.bold.apply(g);
          }
          buf.write(styled);
          if (useMarks && !isBlankGrapheme(g)) {
            buf.write('\u0305\u0332');
            if (rng.nextDouble() < 0.3) buf.write(_pick(_pierceMarks, rng));
          }
        }
        final spot = _pick(['⦁', '∴', '⍣', '࿎', '•'], rng);
        return '$spot$rail$tag$buf$rail$emoji\u20DD$spot';

      case _ProArchetype.arrowPierced:
        // Seamless line extensions pierced with combining arrows (⃪, ⃮, ⃩, ͓, ̽)
        // and triple-dot anchors.
        final anchorL = _pick(['⦁', '∴', '࿎', '⍣'], rng);
        final anchorR = _pick(['⦁', '∴', '࿎', '⍣'], rng);
        final leftTrail = useMarks
            ? '⎯${_pick(_underlines, rng)}${_pick(_pierceMarks, rng)}${_pick(_pierceMarks, rng)}'
            : '⎯⎯';
        final rightTrail = useMarks
            ? '⎯${_pick(_pierceMarks, rng)}$anchorR'
            : '⎯$anchorR';
        final leadEmoji = '${_pick(_proEmojis, rng)}${useMarks ? '\u20DD' : ''}';
        final buf = StringBuffer();
        for (final g in splitGraphemes(full)) {
          var styled = g;
          if (g.runes.length == 1) {
            final choices = Lookalikes.forRune(g.runes.first, bmpOnly: false);
            styled = useLookalikes && choices.isNotEmpty && rng.nextDouble() < 0.78
                ? _pick(choices, rng)
                : TextFonts.proExotic.apply(g);
          }
          buf.write(styled);
          if (useMarks && !isBlankGrapheme(g)) {
            final roll = rng.nextDouble();
            if (roll < 0.55) {
              buf.write(_pick(_underlines, rng));
              buf.write(_pick(_pierceMarks, rng));
            } else if (roll < 0.85) {
              buf.write(_pick(_pierceMarks, rng));
            }
          }
        }
        final mid = _pick(['⏤', '⎯', '∴', '⍣', '࿎'], rng);
        return '$anchorL$leftTrail$leadEmoji$mid$buf$rightTrail';
    }
  }

  static String _styleWord(
    String word, {
    required Random rng,
    required bool useLookalikes,
    required bool useMarks,
    required double markRate,
  }) {
    final baseFont = _pick(
      [
        TextFonts.proExotic,
        TextFonts.bold,
        TextFonts.boldScript,
        TextFonts.boldFraktur,
        TextFonts.doubleStruck,
        TextFonts.smallCaps,
      ],
      rng,
    );
    final graphemes = splitGraphemes(word);
    final out = StringBuffer();
    for (final g in graphemes) {
      String styled = g;
      if (g.runes.length == 1) {
        final rune = g.runes.first;
        if (useLookalikes && rng.nextDouble() < 0.7) {
          final choices = Lookalikes.forRune(rune, bmpOnly: false);
          styled = choices.isNotEmpty ? _pick(choices, rng) : baseFont.apply(g);
        } else {
          styled = baseFont.apply(g);
        }
      }
      out.write(styled);

      if (!useMarks || isBlankGrapheme(g)) continue;
      if (rng.nextDouble() < markRate) {
        final kind = rng.nextDouble();
        if (kind < 0.5) {
          out.write(_pick(_underlines, rng));
          if (rng.nextDouble() < 0.35) {
            out.write(_pick(_accents, rng));
          }
        } else {
          out.write(_pick(_accents, rng));
        }
      }
    }
    return out.toString();
  }

  /// Generates unique NickFinder.com/freefire–inspired nicknames using BMP-only
  /// lookalikes and community-tested symbols within the 12-slot cap.
  static DesignBatch generateFreeFire(
    String rawName, {
    int count = 20,
    int? seed,
    bool useInvisibleSpace = true,
    FreeFireStyle style = FreeFireStyle.all,
    Set<String> exclude = const {},
  }) {
    final cleaned = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) {
      return const DesignBatch(
        designs: [],
        requested: 0,
        notes: ['Enter a name to generate Free Fire nicknames.'],
      );
    }

    final rng = Random(seed ?? DateTime.now().microsecondsSinceEpoch);
    final target = count.clamp(1, 100);
    final seen = <String>{...exclude};
    final designs = <GeneratedDesign>[];
    final notes = <String>[];

    if (freeFireSlotCount(cleaned) > freeFireMaxSlots) {
      notes.add(
        'Your input is ${freeFireSlotCount(cleaned)} characters. Free Fire '
        'allows at most $freeFireMaxSlots slots — shorten the name to fit.',
      );
    }

    final dividerChoices = useInvisibleSpace
        ? _ffDividers
        : _ffDividers.where((d) => d != freeFireInvisibleSpace).toList();
    final framePool = style == FreeFireStyle.all
        ? _ffFrames
        : <(String, String)>[..._ffStyleFrames[style]!, ..._ffFrames];

    var attempts = 0;
    while (designs.length < target && attempts < target * 90) {
      attempts++;
      final words = cleaned.split(' ');
      final divider = _pick(dividerChoices, rng);
      final useSmallCaps = rng.nextDouble() < 0.28;
      final styledWords = [
        for (final w in words)
          useSmallCaps
              ? TextFonts.smallCaps.apply(w)
              : Lookalikes.applyRandom(
                  w,
                  rng,
                  bmpOnly: true,
                  chance: 0.45 + rng.nextDouble() * 0.5,
                ),
      ];
      final core = styledWords.join(divider);

      final coreSlots = freeFireSlotCount(core);
      final fittingFrames = [
        for (final f in framePool)
          if (coreSlots + freeFireSlotCount(f.$1) + freeFireSlotCount(f.$2) <=
              freeFireMaxSlots)
            f,
      ];
      final (left, right) = fittingFrames.isNotEmpty
          ? _pick(fittingFrames, rng)
          : ('', '');
      final candidate = '$left$core$right';
      final slots = freeFireSlotCount(candidate);

      if (coreSlots <= freeFireMaxSlots && slots > freeFireMaxSlots) {
        continue;
      }
      if (!seen.add(candidate)) continue;

      final fits = slots <= freeFireMaxSlots;
      designs.add(
        GeneratedDesign(
          text: candidate,
          themeId: 'gaming',
          fontIds: [useSmallCaps ? 'small_caps' : 'plain'],
          markCodePoints: const [],
          warnings: [
            CompatibilityWarning(
              fits ? WarningLevel.info : WarningLevel.caution,
              fits
                  ? '$slots/$freeFireMaxSlots Free Fire slots · BMP-safe symbols.'
                  : '$slots/$freeFireMaxSlots slots — exceeds Free Fire limit.',
            ),
            const CompatibilityWarning(
              WarningLevel.info,
              'Uses single-slot Unicode lookalikes and U+3164 invisible '
              'space. Exact acceptance depends on your game server/region.',
            ),
          ],
        ),
      );
    }

    if (designs.length < target && notes.isEmpty) {
      notes.add(
        'Generated ${designs.length} unique Free Fire nicknames within '
        '$freeFireMaxSlots slots.',
      );
    }
    return DesignBatch(designs: designs, requested: target, notes: notes);
  }

  static T _pick<T>(List<T> items, Random rng) =>
      items[rng.nextInt(items.length)];
}
