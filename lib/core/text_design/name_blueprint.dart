import 'dart:math';

import 'combining_marks.dart';
import 'design_types.dart';
import 'graphemes.dart';
import 'lookalikes.dart';
import 'mega_decorative_catalog.dart';
import 'text_fonts.dart';

/// Matched-weight lookalike families so mixed letters inside a name keep
/// harmonious stroke thickness and x-height.
enum LookalikeFamily {
  boldMathGreek('Bold + Greek'),
  softMixedCase('Mixed Case'),
  smallCapsSuper('Small Caps'),
  gothicHybrid('Gothic Hybrid'),
  bmpGaming('BMP Gaming');

  const LookalikeFamily(this.label);
  final String label;
}

/// Intentional 7-layer composition blueprints learned from hand-crafted
/// UnicodePad / Bk-Tips tutorials and pro bio designs.
enum BlueprintPreset {
  doubleRailBanner('Double Rail Banner'),
  heroBoxed('Hero Boxed Letter'),
  arrowPierced('Arrow-Pierced Line'),
  floatingTagPair('Floating Tag Pair'),
  emojiAnchorSplit('Emoji Anchor Split'),
  selectiveContrast('Selective Contrast'),
  minimalProMark('Minimal Pro Mark');

  const BlueprintPreset(this.label);
  final String label;
}

/// Per-letter styling state used by both the blueprint engine and the
/// interactive Letter-by-Letter Studio.
class StyledLetter {
  const StyledLetter({
    required this.original,
    required this.display,
    this.underline = '',
    this.mark = '',
    this.boxLeft = '',
    this.boxRight = '',
  });

  final String original;
  final String display;
  final String underline;
  final String mark;
  final String boxLeft;
  final String boxRight;

  StyledLetter copyWith({
    String? display,
    String? underline,
    String? mark,
    String? boxLeft,
    String? boxRight,
  }) =>
      StyledLetter(
        original: original,
        display: display ?? this.display,
        underline: underline ?? this.underline,
        mark: mark ?? this.mark,
        boxLeft: boxLeft ?? this.boxLeft,
        boxRight: boxRight ?? this.boxRight,
      );

  /// Exact output sequence without normalization.
  String render() => '$boxLeft$display$underline$mark$boxRight';
}

/// Curated pools for the interactive Letter-by-Letter Studio and Blueprint Engine.
abstract final class BlueprintPools {
  static const anchors = <String>['⦁', '∴', '⍣', '࿎', '★', '•', '×', '∘', '◈', '✦'];
  static const rails = <String>['⎯', '⏤', '⎯\u0305\u0332', '―', '━', '═', '─'];
  static const underlines = <String>['\uABED', '\u193B', '\u0332', '\u0333'];
  static const pierceMarks = <String>[
    '\u20EA', // leftwards arrow overlay
    '\u20EE', // left arrow below
    '\u20EF', // right arrow below
    '\u20E9', // wide bridge above
    '\u0353', // X below
    '\u033D', // X above
    '\u20EC', // right harpoon below
    '\u20D7', // right arrow above
  ];
  static const accents = <String>[
    '\u033D', '\u0353', '\u20EA', '\u20EE', '\u20EF', '\u20E9',
    '\u20EC', '\u20D7', '\u05AF', '\u1ABB', '\u0307', '\u0308',
    '\u030A', '\u0300', '\u0323', '\u20DB',
  ];
  static const heroBoxes = <(String, String)>[
    ('[', ']'),
    ('〖', '〗'),
    ('『', '』'),
    ('【', '】'),
    ('⟨', '⟩'),
    ('「', '」'),
    ('❨', '❩'),
  ];
  static const bridges = <String>[
    '➳', '➔', '⟿', '×', '•', '⸙', '♛', '♡', '⚔', '⚡',
    '🔥\u20DD', '🦋\u20DD', '⭐\u20DD', '👑\u20DD', '💎\u20DD',
    '🖤\u20DD', '🌱\u20DD', '🌹\u20DD',
  ];
  static const tails = <String>[
    '⎯⃪', '←⎯', '!!→', '⤖', '⎯→', '──♡', '⸙', '࿐', '彡', 'ツ', '亗', '∆',
  ];
  static const tags = <String>[
    'iᵐ', 'cute', 'uff', 'HOT', 'def', 'UR', 'king', 'queen',
    'boss', 'pro', 'vip', 'dark', 'love', 'solo', 'star', 'real',
  ];
  static const emojiAnchors = <String>[
    '🔥\u20DD', '🖤\u20DD', '🦋\u20DD', '👑\u20DD', '🌱\u20DD',
    '⭐\u20DD', '💎\u20DD', '🥀', '🕊', '🌸', '⚡', '💀\u20DD',
  ];

  static const _superMap = <String, String>{
    'a': 'ᵃ', 'b': 'ᵇ', 'c': 'ᶜ', 'd': 'ᵈ', 'e': 'ᵉ', 'f': 'ᶠ', 'g': 'ᵍ',
    'h': 'ʰ', 'i': 'ⁱ', 'j': 'ʲ', 'k': 'ᵏ', 'l': 'ˡ', 'm': 'ᵐ', 'n': 'ⁿ',
    'o': 'ᵒ', 'p': 'ᵖ', 'q': 'ᑫ', 'r': 'ʳ', 's': 'ˢ', 't': 'ᵗ', 'u': 'ᵘ',
    'v': 'ᵛ', 'w': 'ʷ', 'x': 'ˣ', 'y': 'ʸ', 'z': 'ᶻ',
    '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶',
    '7': '⁷', '8': '⁸', '9': '⁹',
  };

  /// Converts [text] into tiny superscript letters for floating tags above
  /// lines. Characters without a superscript equivalent stay as typed.
  static String toFloatingTag(String text, {bool spaced = false}) {
    final chars = <String>[];
    for (final rune in text.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      chars.add(ch == ' ' ? ' ' : (_superMap[ch] ?? ch));
    }
    return spaced ? chars.join(' ') : chars.join();
  }

  /// Candidate lookalike twins for a single letter grapheme (always includes
  /// the original letter first so users can revert cleanly).
  static List<String> twinsFor(
    String grapheme, {
    bool advanced = false,
    bool bmpOnly = false,
  }) {
    if (grapheme.runes.length != 1) return [grapheme];
    final rune = grapheme.runes.first;
    final seen = <String>{grapheme};
    void add(String value) {
      if (value.isEmpty) return;
      if (bmpOnly && value.codeUnits.length != 1) return;
      seen.add(value);
    }

    final fontList = bmpOnly
        ? [TextFonts.smallCaps, TextFonts.fullwidth, TextFonts.circled]
        : [
            TextFonts.proExotic,
            TextFonts.bold,
            TextFonts.boldScript,
            TextFonts.boldFraktur,
            TextFonts.doubleStruck,
            TextFonts.monospace,
            TextFonts.smallCaps,
            TextFonts.circled,
            TextFonts.squared,
          ];
    for (final font in fontList) {
      add(font.apply(grapheme));
    }
    for (final alt in Lookalikes.forRune(
      rune,
      bmpOnly: bmpOnly,
      advanced: advanced,
    )) {
      add(alt);
    }
    if (advanced) {
      for (final alt in Lookalikes.allVariationsFor(
        grapheme,
        bmpOnly: bmpOnly,
        advanced: true,
      )) {
        add(alt);
      }
    }
    return seen.toList();
  }
}

/// 7-layer blueprint engine that places marks intentionally at junctions,
/// focal initials, rails, and word transitions rather than uniformly everywhere.
abstract final class NameBlueprintEngine {
  static String _styleGlyph(
    String grapheme,
    int index,
    int total,
    LookalikeFamily family,
    Random rng,
    bool useLookalikes, {
    bool advancedUnicode = false,
  }) {
    if (grapheme.runes.length != 1 || isBlankGrapheme(grapheme)) {
      return grapheme;
    }
    final rune = grapheme.runes.first;
    final isAscii = (rune >= 0x41 && rune <= 0x5A) || (rune >= 0x61 && rune <= 0x7A);
    if (!isAscii) return grapheme; // Preserve Hindi/Devanagari/emoji verbatim!

    if (advancedUnicode) {
      final pool = Lookalikes.forRune(rune, bmpOnly: false, advanced: true);
      if (pool.isNotEmpty && rng.nextDouble() < 0.85) {
        return _pick(pool, rng);
      }
    }

    switch (family) {
      case LookalikeFamily.boldMathGreek:
        if (useLookalikes && rng.nextDouble() < 0.65) {
          final exotic = Lookalikes.exoticExtra[rune];
          if (exotic != null && exotic.isNotEmpty) {
            return _pick(exotic, rng);
          }
        }
        return TextFonts.proExotic.apply(grapheme);

      case LookalikeFamily.softMixedCase:
        // Playful contrast like HOTsPOt / Pāla / MUTE Girl.
        if (index == 0 || index == total - 1 || rng.nextDouble() < 0.45) {
          return TextFonts.bold.apply(grapheme.toUpperCase());
        }
        return TextFonts.smallCaps.apply(grapheme.toLowerCase());

      case LookalikeFamily.smallCapsSuper:
        if (index == 0) {
          return TextFonts.boldScript.apply(grapheme.toUpperCase());
        }
        return TextFonts.smallCaps.apply(grapheme);

      case LookalikeFamily.gothicHybrid:
        if (useLookalikes && (rune == 0x41 || rune == 0x4B || rune == 0x61 || rune == 0x6B)) {
          final exotic = Lookalikes.exoticExtra[rune];
          if (exotic != null && exotic.isNotEmpty) return exotic.first;
        }
        return index.isEven
            ? TextFonts.boldFraktur.apply(grapheme)
            : TextFonts.bold.apply(grapheme);

      case LookalikeFamily.bmpGaming:
        if (useLookalikes && rng.nextDouble() < 0.72) {
          final bmp = Lookalikes.forRune(rune, bmpOnly: true);
          if (bmp.isNotEmpty) return _pick(bmp, rng);
        }
        return TextFonts.smallCaps.apply(grapheme);
    }
  }

  static bool _isVowel(String g) {
    if (g.runes.length != 1) return false;
    final ch = g.toLowerCase();
    return ch == 'a' || ch == 'e' || ch == 'i' || ch == 'o' || ch == 'u';
  }

  /// Styles [word] using matched-weight family [family] and **intentional**
  /// junction-aware decoration (edges, vowels, and optional hero initial box).
  static String _composeCore(
    String word, {
    required LookalikeFamily family,
    required Random rng,
    required bool useLookalikes,
    required bool useMarks,
    bool advancedUnicode = false,
    bool boxOneHero = false,
    bool doubleRail = false,
    bool arrowPierce = false,
  }) {
    final gs = splitGraphemes(word);
    if (gs.isEmpty) return word;
    final heroIdx = boxOneHero
        ? (rng.nextDouble() < 0.65 ? 0 : gs.length - 1)
        : -1;
    final box = boxOneHero ? _pick(BlueprintPools.heroBoxes, rng) : ('', '');
    final baseUnderline = _pick(BlueprintPools.underlines, rng);
    final out = StringBuffer();

    for (var i = 0; i < gs.length; i++) {
      final g = gs[i];
      if (isBlankGrapheme(g)) {
        out.write(' ');
        continue;
      }
      final display = _styleGlyph(
        g,
        i,
        gs.length,
        family,
        rng,
        useLookalikes,
        advancedUnicode: advancedUnicode,
      );
      final isEdge = i == 0 || i == gs.length - 1;
      var underline = '';
      var mark = '';

      if (useMarks && i != heroIdx) {
        if (doubleRail) {
          underline = '\u0305\u0332';
          if (isEdge || (rng.nextDouble() < 0.25 && _isVowel(g))) {
            mark = _pick(BlueprintPools.pierceMarks, rng);
          }
        } else if (arrowPierce) {
          // Piercing arrows concentrate at start, end and vowels.
          if (isEdge) {
            underline = baseUnderline;
            mark = _pick(BlueprintPools.pierceMarks, rng);
          } else if (_isVowel(g) || rng.nextDouble() < 0.4) {
            mark = _pick(BlueprintPools.pierceMarks, rng);
          } else if (rng.nextDouble() < 0.45) {
            underline = baseUnderline;
          }
        } else {
          // Selective contrast: decorate edges and occasional vowels while
          // leaving middle consonants crisp and readable.
          if (isEdge) {
            underline = baseUnderline;
            if (rng.nextDouble() < 0.45) {
              mark = _pick(BlueprintPools.accents, rng);
            }
          } else if (_isVowel(g) && rng.nextDouble() < 0.55) {
            mark = _pick(BlueprintPools.accents, rng);
          } else if (rng.nextDouble() < 0.35) {
            underline = baseUnderline;
          }
        }
      }

      if (i == heroIdx) {
        out.write('${box.$1}$display${box.$2}');
      } else {
        out.write('$display$underline$mark');
      }
    }
    return out.toString();
  }

  /// Composes one intentional 7-layer design using [preset] and [family].
  static String compose({
    required List<String> words,
    required BlueprintPreset preset,
    required LookalikeFamily family,
    required Random rng,
    bool useLookalikes = true,
    bool useMarks = true,
    bool advancedUnicode = false,
    bool megaDecorative = false,
    String customTag = '',
  }) {
    final full = words.join(' ');
    final anchorPool = megaDecorative
        ? MegaDecorativeCatalog.megaAnchors
        : BlueprintPools.anchors;
    final railPool = megaDecorative
        ? MegaDecorativeCatalog.megaRails
        : BlueprintPools.rails;
    final anchorL = _pick(anchorPool, rng);
    final anchorR = rng.nextBool() ? anchorL : _pick(anchorPool, rng);
    final tagRaw = customTag.trim().isNotEmpty
        ? customTag.trim()
        : _pick(BlueprintPools.tags, rng);
    final tag = BlueprintPools.toFloatingTag(tagRaw, spaced: rng.nextBool());

    switch (preset) {
      case BlueprintPreset.doubleRailBanner:
        final railGlyph = megaDecorative ? _pick(railPool, rng) : '⎯';
        final rail = '$railGlyph${useMarks ? '\u0305\u0332' : ''}';
        final leadTag = rng.nextBool() ? '$tag ' : '';
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
          doubleRail: true,
        );
        final emoji = _pick(BlueprintPools.emojiAnchors, rng);
        return '$anchorL$rail$leadTag$body$rail$emoji$anchorR';

      case BlueprintPreset.heroBoxed:
        final lead = '${_pick(railPool, rng)}⎯';
        final body = _composeCore(
          words.first,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
          boxOneHero: true,
        );
        final rest = words.length > 1
            ? ' ${_composeCore(words.skip(1).join(' '), family: family, rng: rng, useLookalikes: useLookalikes, useMarks: useMarks, advancedUnicode: advancedUnicode)}'
            : '';
        final tail = _pick(BlueprintPools.tails, rng);
        return '$anchorL$lead $body$rest $tail';

      case BlueprintPreset.arrowPierced:
        final railL = useMarks
            ? '⎯${_pick(BlueprintPools.underlines, rng)}${_pick(BlueprintPools.pierceMarks, rng)}'
            : '⎯⎯';
        final tail = useMarks
            ? '⎯${_pick(BlueprintPools.pierceMarks, rng)}$anchorR'
            : '⎯$anchorR';
        final hook = _pick(BlueprintPools.emojiAnchors, rng);
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
          arrowPierce: true,
        );
        final mid = _pick(const ['⏤', '⎯', '∴', '⍣', '࿎'], rng);
        return '$anchorL$railL$hook$mid$body$tail';

      case BlueprintPreset.floatingTagPair:
        final line = _pick(const ['⎯⎯', '⏤⏤', '――', '──'], rng);
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
        );
        final tail = _pick(BlueprintPools.tails, rng);
        return '$anchorL$line$tag $anchorR $body $line$tail';

      case BlueprintPreset.emojiAnchorSplit:
        final bridge = _pick(BlueprintPools.emojiAnchors, rng);
        final core = words.length > 1
            ? [
                for (final w in words)
                  _composeCore(
                    w,
                    family: family,
                    rng: rng,
                    useLookalikes: useLookalikes,
                    useMarks: useMarks,
                    advancedUnicode: advancedUnicode,
                  ),
              ].join(' $bridge ')
            : '$bridge ${_composeCore(full, family: family, rng: rng, useLookalikes: useLookalikes, useMarks: useMarks, advancedUnicode: advancedUnicode)}';
        const line = '⎯⎯';
        return '$anchorL$line $core $line$anchorR';

      case BlueprintPreset.selectiveContrast:
        final body = _composeCore(
          full,
          family: LookalikeFamily.softMixedCase,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
        );
        final tail = _pick(BlueprintPools.tails, rng);
        return '$anchorL $body $tail';

      case BlueprintPreset.minimalProMark:
        final body = _composeCore(
          full,
          family: LookalikeFamily.smallCapsSuper,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: false,
          advancedUnicode: advancedUnicode,
        );
        final spaced = splitGraphemes(full).length <= 9 && rng.nextBool()
            ? splitGraphemes(body).join(' ')
            : body;
        final mark = _pick(const ['⸙', 'ツ', '亗', '∆', '彡', '࿐', '〆', 'メ', '★'], rng);
        return '$spaced $mark';
    }
  }

  /// Convenience generator producing unique [GeneratedDesign] batches across
  /// all 7 blueprints and matched-weight lookalike families.
  static DesignBatch generateBatch(
    String rawName, {
    int count = 20,
    int? seed,
    BlueprintPreset? onlyPreset,
    LookalikeFamily? onlyFamily,
    bool useLookalikes = true,
    bool useMarks = true,
    bool advancedUnicode = false,
    bool megaDecorative = false,
    String floatingTag = '',
    Set<String> exclude = const {},
  }) {
    final cleaned = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) {
      return const DesignBatch(
        designs: [],
        requested: 0,
        notes: ['Enter a name to generate designs.'],
      );
    }

    final rng = Random(seed ?? DateTime.now().microsecondsSinceEpoch);
    final target = count.clamp(1, 100);
    final seen = <String>{...exclude};
    final designs = <GeneratedDesign>[];
    final words = cleaned.split(' ');
    final presets = onlyPreset != null ? [onlyPreset] : BlueprintPreset.values;
    final families = onlyFamily != null
        ? [onlyFamily]
        : const [
            LookalikeFamily.boldMathGreek,
            LookalikeFamily.softMixedCase,
            LookalikeFamily.smallCapsSuper,
            LookalikeFamily.gothicHybrid,
          ];

    var attempts = 0;
    var cursor = 0;
    while (designs.length < target && attempts < target * 80) {
      attempts++;
      final preset = presets[cursor % presets.length];
      final family = families[(cursor ~/ presets.length + rng.nextInt(families.length)) % families.length];
      cursor++;

      final text = compose(
        words: words,
        preset: preset,
        family: family,
        rng: rng,
        useLookalikes: useLookalikes,
        useMarks: useMarks,
        advancedUnicode: advancedUnicode,
        megaDecorative: megaDecorative,
        customTag: floatingTag,
      );
      if (text.isEmpty || !seen.add(text)) continue;

      designs.add(
        GeneratedDesign(
          text: text,
          themeId: 'pro_hard',
          fontIds: [family == LookalikeFamily.boldMathGreek ? 'pro_exotic' : 'bold'],
          markCodePoints: useMarks
              ? (text.runes
                  .where((cp) =>
                      cp == 0xABED ||
                      cp == 0x193B ||
                      cp == 0x0332 ||
                      cp == 0x0333 ||
                      cp == 0x0305 ||
                      cp == 0x20EA ||
                      cp == 0x20EE ||
                      cp == 0x20EF ||
                      cp == 0x20E9 ||
                      cp == 0x0353 ||
                      cp == 0x033D)
                  .toSet()
                  .toList()
                ..sort())
              : const [],
          warnings: [
            CompatibilityWarning(
              WarningLevel.caution,
              '${preset.label} · ${family.label}. Tap Details for native '
              'Android preview; rendering varies across apps.',
            ),
          ],
        ),
      );
    }

    return DesignBatch(
      designs: designs,
      requested: target,
      notes: designs.length < target
          ? ['Generated ${designs.length} unique blueprint designs.']
          : const [],
    );
  }

  static T _pick<T>(List<T> items, Random rng) =>
      items[rng.nextInt(items.length)];
}
