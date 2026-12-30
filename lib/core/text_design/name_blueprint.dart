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
  boldItalic('Bold Italic'),
  boldSerif('Bold Serif'),
  softMixedCase('Mixed Case'),
  smallCapsSuper('Small Caps'),
  gothicHybrid('Gothic Hybrid'),
  bmpGaming('BMP Gaming');

  const LookalikeFamily(this.label);
  final String label;
}

/// Intentional 7-layer composition blueprints learned from hand-crafted
/// UnicodePad / Bk-Tips tutorials and the user's signature pro bio designs.
enum BlueprintPreset {
  ribbonButterfly('Ribbon Butterfly'),
  signatureArrow('Signature Arrow'),
  wingedHalo('Winged Halo'),
  doubleRailBanner('Double Rail Banner'),
  heroBoxed('Hero Boxed Letter'),
  arrowPierced('Arrow-Pierced Line'),
  floatingTagPair('Floating Tag Pair'),
  emojiAnchorSplit('Emoji Anchor Split'),
  selectiveContrast('Selective Contrast'),
  minimalProMark('Minimal Pro Mark');

  const BlueprintPreset(this.label);
  final String label;

  /// True for the 3 flagship handcrafted signature presets.
  bool get isSignature =>
      this == ribbonButterfly ||
      this == signatureArrow ||
      this == wingedHalo;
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
    '🎀', '💜', '🪽',
  ];

  // Curated single-mood emoji vibes inspired by the user's clean signatures.
  // Keeping every emoji inside one design from the same vibe avoids jarring
  // clashes (e.g. skull + flower + fire in the same line).
  static const cleanVibes = <({
    String id,
    List<String> lead,
    List<String> mid,
    List<String> tail,
  })>[
    (
      id: 'cute_ribbon',
      lead: ['🎀', '🌸', '🌷', '🌺', '🍓'],
      mid: ['💗', '🤍', '💖', '✨'],
      tail: ['🦋', '🕊', '🌸', '✨', '🌷'],
    ),
    (
      id: 'dark_attitude',
      lead: ['🌱', '🥀', '⚡', '🕸', '🍃'],
      mid: ['🖤', '🤍', '🔥', '⛓'],
      tail: ['🚬', '🖤', '🥀', '⚡', '🦅'],
    ),
    (
      id: 'purple_halo',
      lead: ['🪽', '🌙', '🫧', '🦋', '☁'],
      mid: ['💜', '🤍', '✨', '💎'],
      tail: ['💜', '🦋', '✨', '🌙', '🕊'],
    ),
    (
      id: 'royal_clean',
      lead: ['👑', '⚜', '🔥', '⭐', '💎'],
      mid: ['💛', '🖤', '✨', '👑'],
      tail: ['🔥', '👑', '💎', '✦', '🦅'],
    ),
    (
      id: 'calm_dove',
      lead: ['🕊', '🌿', '☁', '🍃', '🌼'],
      mid: ['🤍', '✨', '💫', '🫧'],
      tail: ['🕊', '🤍', '🌿', '✨', '🦋'],
    ),
  ];

  // Clean side-rail and bracket architectures learned from Sefali / Ritesh /
  // Mihir: heavy decorative art stays on the side rails, leaving the center
  // name crisp and effortless to read.
  static const cleanSoftBrackets = <(String, String)>[
    ('⸨', '⸩'),
    ('⦅', '⦆'),
    ('〔', '〕'),
    ('〖', '〗'),
    ('⟨', '⟩'),
    ('『', '』'),
  ];
  static const cleanSoftBridges = <String>[
    '᛫──\u0362\u20DC\u20DC⎼⎼⎼\u20E1\u20DD\uABED',
    '᛫──\u0362\u20DC⎼⎼⎼\u20E1\u20DD\uABED',
    '᛫──\u0362\u20DC\u20DC⏤⏤\u20E1\u20DD\uABED',
    '᛫⏤⏤\u20DC⎼⎼\u20E1\u20DD\uABED',
    '──\u0362\u20DC\u20DC──\u20E1\u20DD\uABED',
    '──\u0362\u20DC\u20E1\u20DD\uABED',
  ];
  static const cleanSoftTails = <String>[
    '꧊‹', '꧊', '‹', '᪲‹', '࿐‹', '✦‹', '⊹‹',
  ];
  static const cleanArrowLeads = <String>[
    '⦁⎯\uABED\u0353\u20EE\u20EE\u20E9',
    '⦁⎯\uABED\u0353\u20EE',
    '⦁⏤\uABED\u0353\u20EE\u20E9',
    '∘⎯\uABED\u0353\u20EE\u20E9',
    '◈⎯\uABED\u0353\u20EE',
    '✦⎯\uABED\u0353\u20EE\u20EE',
  ];
  static const cleanMidBridges = <String>[
    '\uABED⏤∴\uABED\u20DD',
    '\uABED⏤⍣\uABED\u20DD',
    '\uABED⏤࿎\uABED\u20DD',
    '\uABED•∴\uABED\u20DD',
    '\uABED──\u20DD',
  ];
  static const cleanArrowTails = <String>[
    '\uABED\u0353\u20E9⍣࿎',
    '\uABED\u20E9⍣',
    '\uABED\u20E9✦',
    '\uABED\u0353\u20E9࿎',
    '⍣࿎',
    '࿐',
  ];
  static const cleanArrowEnds = <String>[
    '⎯\u20EA⦁', '⎯⦁', '⏤\u20EA⦁', '⎯∘', '⎯◈', '⎯\u20EA✦',
  ];

  static const signatureLeadEmojis = <String>[
    '🌱', '🪽', '🎀', '🦋', '🥀', '🌸', '🕊', '⚡', '🔥', '👑', '💎', '🌙',
  ];
  static const signatureMidEmojis = <String>[
    '🖤', '💜', '🤍', '❤\uFE0F', '💙', '💖', '🌹', '✨', '👑', '🔥', '🦋',
  ];
  static const signatureTailEmojis = <String>[
    '🦋', '🚬', '💜', '🖤', '🕊', '👑', '🌸', '🔥', '💎', '🥀', '✨',
  ];

  /// Preview samples of the 3 handcrafted signature presets rendered live for
  /// any [rawName].
  static List<({BlueprintPreset preset, String preview, String subtitle})>
      signaturePreviews(String rawName) {
    final clean = rawName.trim().isEmpty ? 'Ritesh' : rawName.trim();
    return [
      (
        preset: BlueprintPreset.ribbonButterfly,
        preview: NameBlueprintEngine.composeSignature(
          clean,
          BlueprintPreset.ribbonButterfly,
        ),
        subtitle: '⸨᛫──⃜⃜͢⎼⎼⎼⃡⃝꯭🎀꯭…꧊‹🦋⸩',
      ),
      (
        preset: BlueprintPreset.signatureArrow,
        preview: NameBlueprintEngine.composeSignature(
          clean,
          BlueprintPreset.signatureArrow,
        ),
        subtitle: '⦁⎯꯭͓⃮⃮⃩🌱꯭⏤∴꯭⃝🖤꯭…⎯⃪⦁',
      ),
      (
        preset: BlueprintPreset.wingedHalo,
        preview: NameBlueprintEngine.composeSignature(
          clean,
          BlueprintPreset.wingedHalo,
        ),
        subtitle: '⦁⎯꯭͓⃮🪽꯭⏤∴꯭⃝…꯭⃩⍣💜⎯⦁',
      ),
    ];
  }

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

      case LookalikeFamily.boldItalic:
        return TextFonts.boldItalic.apply(grapheme);

      case LookalikeFamily.boldSerif:
        return TextFonts.bold.apply(grapheme);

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

  static ({String lead, String mid, String tail}) _pickVibe(Random rng) {
    final vibe = _pick(BlueprintPools.cleanVibes, rng);
    return (
      lead: _pick(vibe.lead, rng),
      mid: _pick(vibe.mid, rng),
      tail: _pick(vibe.tail, rng),
    );
  }

  /// Styles [word] using a unified, clean font family and **restrained**
  /// selective marks inspired by the user's handcrafted names:
  /// - Soft styles keep 0 marks on the name (all art lives on the rails).
  /// - Kinetic/arrow styles place marks only on the initial letter, one `i`
  ///   accent, occasional tall letters (`t`/`h`/`k`), and subtle `꯭` joins.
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
        ? (rng.nextDouble() < 0.72 ? 0 : gs.length - 1)
        : -1;
    final box = boxOneHero ? _pick(BlueprintPools.heroBoxes, rng) : ('', '');
    final out = StringBuffer();
    var accentedI = false;
    var joinCount = 0;

    for (var i = 0; i < gs.length; i++) {
      final g = gs[i];
      if (isBlankGrapheme(g)) {
        out.write(' ');
        continue;
      }
      var display = _styleGlyph(
        g,
        i,
        gs.length,
        family,
        rng,
        useLookalikes && advancedUnicode,
        advancedUnicode: advancedUnicode,
      );
      final lower = g.toLowerCase();
      final isFirst = i == 0;
      final isLast = i == gs.length - 1;
      var underline = '';
      var mark = '';

      if (useMarks && i != heroIdx) {
        if (doubleRail) {
          // Clean continuous rail underline with zero messy letter spam.
          underline = '\u0305\u0332';
          if (isFirst && rng.nextDouble() < 0.55) {
            mark = '\u20EA';
          }
        } else if (arrowPierce) {
          // Restrained Ritesh/Mihir kinetic rhythm:
          // initial arrow + optional `ĭ꯭̽` + max 1–2 tall consonants + clean `꯭`.
          if (isFirst) {
            mark = rng.nextBool() ? '\u20EA\u20EE' : '\u20EA';
          } else if (lower == 'i' && !accentedI && !isLast) {
            accentedI = true;
            if (rng.nextBool()) {
              display = g == 'I' ? 'Ĭ' : 'ĭ';
            }
            mark = '\u033D\uABED';
            joinCount++;
          } else if ((lower == 't' || lower == 'h' || lower == 'k') &&
              !isLast &&
              rng.nextDouble() < 0.65) {
            mark = '\u20EA';
          } else if (!isLast && joinCount < 2 && rng.nextDouble() < 0.32) {
            underline = '\uABED';
            joinCount++;
          }
        } else {
          // Clean editorial accent: keep middle letters crisp & readable.
          if (isFirst && rng.nextDouble() < 0.45) {
            mark = '\u20EA';
          } else if (lower == 'i' && !accentedI && rng.nextDouble() < 0.55) {
            accentedI = true;
            mark = '\u033D';
          } else if (!isLast && joinCount < 1 && rng.nextDouble() < 0.35) {
            underline = '\uABED';
            joinCount++;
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

  /// Renders the exact handcrafted signature style for [word] when using the
  /// canonical icons, or remixes kinetic arrows/underline/emoji when [rng] is
  /// provided.
  static String composeSignature(
    String rawName,
    BlueprintPreset preset, {
    Random? rng,
    bool useMarks = true,
    bool advancedUnicode = false,
  }) {
    final name = rawName.trim().isEmpty ? 'Ritesh' : rawName.trim();
    final isExact = rng == null;

    String glyphFor(String g, {required bool boldItalic}) {
      if (g.runes.length != 1 || isBlankGrapheme(g)) return g;
      final rune = g.runes.first;
      final isAscii =
          (rune >= 0x41 && rune <= 0x5A) || (rune >= 0x61 && rune <= 0x7A);
      if (!isAscii) return g;
      if (advancedUnicode && rng != null && rng.nextDouble() < 0.45) {
        final pool = Lookalikes.forRune(rune, bmpOnly: false, advanced: true);
        if (pool.isNotEmpty) return _pick(pool, rng);
      }
      return boldItalic
          ? TextFonts.boldItalic.apply(g)
          : TextFonts.bold.apply(g);
    }

    String kineticBold(String text, {required bool heavy}) {
      final gs = splitGraphemes(text);
      final out = StringBuffer();
      for (var i = 0; i < gs.length; i++) {
        final g = gs[i];
        if (isBlankGrapheme(g)) {
          out.write(' ');
          continue;
        }
        final lower = g.toLowerCase();
        var styled = glyphFor(g, boldItalic: false);
        var mark = '';
        if (useMarks) {
          if (i == 0) {
            // Hero initial: bold serif + piercing leftwards arrow overlay.
            mark = heavy ? '\u20EA\u20EE' : '\u20EA';
          } else if (lower == 'i' && heavy) {
            // Iconic breve+X-above 'ĭ꯭̽' signature motif.
            styled = g == 'I' ? 'Ĭ' : 'ĭ';
            mark = '\u033D\uABED';
          } else if (lower == 'i' && !heavy) {
            mark = i == 1 ? '\u033D\uABED' : '';
          } else if (lower == 't' || lower == 'h' || lower == 'k') {
            mark = i == gs.length - 1 ? '' : '\u20EA';
          } else if (lower == 's' && i < gs.length - 1) {
            mark = '\uABED';
          } else if (rng != null && rng.nextDouble() < 0.28 && i < gs.length - 1) {
            mark = _pick(const ['\uABED', '\u20EA', '\u033D'], rng);
          }
        }
        out.write('$styled$mark');
      }
      return out.toString();
    }

    switch (preset) {
      case BlueprintPreset.ribbonButterfly:
        final vibe = isExact ? null : _pickVibe(rng);
        final e1 = isExact ? '🎀' : vibe!.lead;
        final e2 = isExact ? '🦋' : vibe!.tail;
        final wrap = isExact
            ? ('⸨', '⸩')
            : _pick(BlueprintPools.cleanSoftBrackets, rng);
        final bridge = isExact
            ? '᛫──\u0362\u20DC\u20DC⎼⎼⎼\u20E1\u20DD\uABED'
            : _pick(BlueprintPools.cleanSoftBridges, rng);
        final useItalic = isExact || rng.nextDouble() < 0.72;
        final body = [
          for (final g in splitGraphemes(name))
            useItalic
                ? glyphFor(g, boldItalic: true)
                : (g.runes.length == 1 && !isBlankGrapheme(g)
                    ? TextFonts.boldScript.apply(g)
                    : g),
        ].join();
        final tail = isExact
            ? '꧊‹'
            : _pick(BlueprintPools.cleanSoftTails, rng);
        final sep = useMarks ? '\uABED' : ' ';
        return '${wrap.$1}$bridge$e1$sep$body$tail$e2${wrap.$2}';

      case BlueprintPreset.signatureArrow:
        final vibe = isExact ? null : _pickVibe(rng);
        final e1 = isExact ? '🌱' : vibe!.lead;
        final e2 = isExact ? '🖤' : vibe!.mid;
        final e3 = isExact ? '🚬' : vibe!.tail;
        final lead = isExact
            ? (useMarks ? '⦁⎯\uABED\u0353\u20EE\u20EE\u20E9' : '⦁⎯')
            : (useMarks ? _pick(BlueprintPools.cleanArrowLeads, rng) : '⦁⎯');
        final mid = isExact
            ? (useMarks ? '\uABED⏤∴\uABED\u20DD' : '⏤∴')
            : (useMarks ? _pick(BlueprintPools.cleanMidBridges, rng) : '⏤∴');
        final tail = isExact
            ? (useMarks ? '\uABED\u0353\u20E9⍣࿎' : '⍣࿎')
            : (useMarks ? _pick(BlueprintPools.cleanArrowTails, rng) : '⍣࿎');
        final end = isExact
            ? (useMarks ? '⎯\u20EA⦁' : '⎯⦁')
            : (useMarks ? _pick(BlueprintPools.cleanArrowEnds, rng) : '⎯⦁');
        final body = kineticBold(name, heavy: true);
        return '$lead$e1$mid$e2${useMarks ? '\uABED' : ''}$body$tail$e3$end';

      case BlueprintPreset.wingedHalo:
        final vibe = isExact ? null : _pickVibe(rng);
        final e1 = isExact ? '🪽' : vibe!.lead;
        final e2 = isExact ? '💜' : vibe!.mid;
        final lead = isExact
            ? (useMarks ? '⦁⎯\uABED\u0353\u20EE' : '⦁⎯')
            : (useMarks ? _pick(BlueprintPools.cleanArrowLeads, rng) : '⦁⎯');
        final mid = isExact
            ? (useMarks ? '\uABED⏤∴\uABED\u20DD' : '⏤∴')
            : (useMarks ? _pick(BlueprintPools.cleanMidBridges, rng) : '⏤∴');
        final tail = isExact
            ? (useMarks ? '\uABED\u20E9⍣' : '⍣')
            : (useMarks ? _pick(BlueprintPools.cleanArrowTails, rng) : '⍣');
        final end = isExact
            ? '⎯⦁'
            : (useMarks ? _pick(BlueprintPools.cleanArrowEnds, rng) : '⎯⦁');
        final body = kineticBold(name, heavy: false);
        return '$lead$e1$mid$body$tail$e2$end';

      default:
        return name;
    }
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
    final vibe = _pickVibe(rng);

    switch (preset) {
      case BlueprintPreset.ribbonButterfly:
      case BlueprintPreset.signatureArrow:
      case BlueprintPreset.wingedHalo:
        return composeSignature(
          full,
          preset,
          rng: rng,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
        );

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
        final ornate = useMarks && rng.nextBool() ? '\uABED\u20DD' : '';
        return '$anchorL$rail$ornate$leadTag$body$rail${vibe.tail}$anchorR';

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
        final tail = _pick(BlueprintPools.cleanArrowEnds, rng);
        return '$anchorL$lead ${vibe.lead} $body$rest $tail';

      case BlueprintPreset.arrowPierced:
        final railL = useMarks
            ? _pick(BlueprintPools.cleanArrowLeads, rng)
            : '⦁⎯';
        final tail = useMarks
            ? _pick(BlueprintPools.cleanArrowTails, rng)
            : '⍣';
        final end = useMarks
            ? _pick(BlueprintPools.cleanArrowEnds, rng)
            : '⎯⦁';
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
          arrowPierce: true,
        );
        final mid = useMarks
            ? _pick(BlueprintPools.cleanMidBridges, rng)
            : '⏤∴';
        return '$railL${vibe.lead}$mid$body$tail${vibe.tail}$end';

      case BlueprintPreset.floatingTagPair:
        final wrap = _pick(BlueprintPools.cleanSoftBrackets, rng);
        final line = _pick(const ['⎯⎯', '⏤⏤', '──'], rng);
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: false,
          advancedUnicode: advancedUnicode,
        );
        return '${wrap.$1}$line$tag ${vibe.mid} $body $line${vibe.tail}${wrap.$2}';

      case BlueprintPreset.emojiAnchorSplit:
        final wrap = _pick(BlueprintPools.cleanSoftBrackets, rng);
        final core = words.length > 1
            ? [
                for (final w in words)
                  _composeCore(
                    w,
                    family: family,
                    rng: rng,
                    useLookalikes: useLookalikes,
                    useMarks: false,
                    advancedUnicode: advancedUnicode,
                  ),
              ].join(' ${vibe.mid} ')
            : '${vibe.lead} ${_composeCore(full, family: family, rng: rng, useLookalikes: useLookalikes, useMarks: false, advancedUnicode: advancedUnicode)} ${vibe.tail}';
        return '${wrap.$1}⏤ $core ⏤${wrap.$2}';

      case BlueprintPreset.selectiveContrast:
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: useMarks,
          advancedUnicode: advancedUnicode,
        );
        final tail = _pick(BlueprintPools.cleanSoftTails, rng);
        return '${vibe.lead} $body $tail ${vibe.tail}';

      case BlueprintPreset.minimalProMark:
        final body = _composeCore(
          full,
          family: family,
          rng: rng,
          useLookalikes: useLookalikes,
          useMarks: false,
          advancedUnicode: advancedUnicode,
        );
        final spaced = splitGraphemes(full).length <= 9 && rng.nextBool()
            ? splitGraphemes(body).join(' ')
            : body;
        final mark = _pick(const ['⸙', 'ツ', '亗', '∆', '彡', '࿐', '꧊‹', '★'], rng);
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
    // Default to clean, unified single-font families learned from the user's
    // handcrafted names unless the user picks a family or enables Advanced Mode.
    final families = onlyFamily != null
        ? [onlyFamily]
        : (advancedUnicode
            ? const [
                LookalikeFamily.boldItalic,
                LookalikeFamily.boldSerif,
                LookalikeFamily.boldMathGreek,
                LookalikeFamily.softMixedCase,
                LookalikeFamily.smallCapsSuper,
                LookalikeFamily.gothicHybrid,
              ]
            : const [
                LookalikeFamily.boldItalic,
                LookalikeFamily.boldSerif,
                LookalikeFamily.smallCapsSuper,
              ]);

    // Seed the exact handcrafted reference signatures first so users always
    // get their flagship Ribbon Butterfly / Signature Arrow / Winged Halo
    // designs right at the top of Pro Bio (and when selecting that preset).
    final exactPresets = onlyPreset != null
        ? [if (onlyPreset.isSignature) onlyPreset]
        : const [
            BlueprintPreset.ribbonButterfly,
            BlueprintPreset.signatureArrow,
            BlueprintPreset.wingedHalo,
          ];
    for (final preset in exactPresets) {
      if (designs.length >= target) break;
      final exact = composeSignature(
        cleaned,
        preset,
        useMarks: useMarks,
        advancedUnicode: false,
      );
      if (exact.isNotEmpty && seen.add(exact)) {
        designs.add(
          GeneratedDesign(
            text: exact,
            themeId: 'pro_hard',
            fontIds: [
              preset == BlueprintPreset.ribbonButterfly
                  ? 'bold_italic'
                  : 'bold',
            ],
            markCodePoints: useMarks
                ? (exact.runes
                    .where((cp) =>
                        cp == 0xABED ||
                        cp == 0x0353 ||
                        cp == 0x033D ||
                        cp == 0x0362 ||
                        cp == 0x20DC ||
                        cp == 0x20DD ||
                        cp == 0x20E1 ||
                        cp == 0x20E9 ||
                        cp == 0x20EA ||
                        cp == 0x20EE)
                    .toSet()
                    .toList()
                  ..sort())
                : const [],
            warnings: [
              CompatibilityWarning(
                WarningLevel.caution,
                '${preset.label} · Signature preset. Tap Details for native '
                'Android preview; rendering varies across apps.',
              ),
            ],
          ),
        );
      }
    }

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
                      cp == 0x0362 ||
                      cp == 0x20DC ||
                      cp == 0x20DD ||
                      cp == 0x20E1 ||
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
