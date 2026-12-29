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

/// Generator for:
/// 1. **Pro / Hard Bio** — asymmetric, multi-script names with uneven
///    per-letter underlines, dots, rare marks and multi-variant lookalikes
///    inspired by `–꯭᭼◍꯭֯𝚴꯭𐌺꯭ꯥ🌿⃝ 𝐑᤻ꭵ꯭𝐭𝛆꯭̽𝛅𝐡꯭ᤲᤱ᪻🌾ꯨ᎐ᜆ`.
/// 2. **Free Fire** — unique nicknames using BMP-safe lookalikes, Free Fire
///    community symbols and `U+3164` invisible space, strictly capped at
///    [freeFireMaxSlots] UTF-16 slots whenever the input fits.
abstract final class ProNameEngine {
  // Asymmetric prefix/suffix ornaments inspired by real pro bio names.
  static const _proPrefixes = <String>[
    '–\uABED᭼◍\u05AF\uABED',
    '–\uABED᭼\uABED',
    '–\u1680',
    '◌\u05AF\uABED',
    '⫷\uABED᭼',
    '༺\uABED',
    '–\uABED◍\u05AF',
    '✦\uABED᭼',
    '–\uABED\u193B',
    '•\u05AF\uABED',
  ];

  static const _proSuffixes = <String>[
    '\uABEDᤲᤱ᪻🌾ꯨ᎐ᜆ',
    '\uABEDᤲᤱ᎐ᜆ',
    '\uABED\u1932\u1931\u1ABB',
    '\uABEDᤲᤱᜆ',
    '\uABED\uABE8᎐ᜆ',
    '\u193B\u1932\u1931',
    '᭼◍\u05AF\uABED',
    '\uABEDᤱ᪻᎐',
    '–\uABEDᜆ',
    '\uABED\uABE5\u1680',
  ];

  static const _proBridges = <String>[
    '🌿\u20DD\u1680',
    '🔥\u20DD\u1680',
    '🦋\u20DD\u1680',
    '👑\u20DD\u1680',
    '⚡\u20DD\u1680',
    '🌙\u20DD\u1680',
    '💀\u20DD\u1680',
    '–\u1680',
    '᭼\u1680',
    '🌾\u20DD\u1680',
  ];

  // Connected underlines placed unevenly between/under selected letters.
  static const _proUnderlines = <String>[
    '\uABED', // Meetei Mayek Apun Iyek (curved connected underline)
    '\u193B', // Limbu Sign Sa-I (low connector line)
    '\u0332', // Combining Low Line
    '\u0333', // Combining Double Low Line
  ];

  // Organic dots, rings, X-marks, parentheses and rare script marks.
  static const _proAccents = <String>[
    '\u033D', // Combining X Above
    '\u05AF', // Hebrew Mark Masora Circle
    '\u1ABB', // Combining Parentheses Above
    '\u1932', // Limbu Small Letter Anusvara
    '\u1931', // Limbu Small Letter Nga
    '\uABE5', // Meetei Mayek Vowel Sign Anap
    '\uABE8', // Meetei Mayek Vowel Sign Unap
    '\u0307', // Dot Above
    '\u0308', // Diaeresis
    '\u030A', // Ring Above
    '\u0300', // Grave Accent
    '\u0323', // Dot Below
    '\u20DB', // Three Dots Above
  ];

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
    ('★', '★'),
    ('×', '×'),
    ('亗', '亗'),
    ('乡', '乡'),
    ('父', '父'),
    ('⚔', '⚔'),
    ('メ', 'メ'),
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
  ];

  static const _ffStyleFrames = <FreeFireStyle, List<(String, String)>>{
    FreeFireStyle.boss: [
      ('ᴮᴼˢˢ', ''),
      ('亗', '亗'),
      ('×͜×', '×͜×'),
      ('꧁༒', '༒꧂'),
      ('', 'ᴮᴼˢˢ'),
      ('', '࿐'),
      ('', '彡'),
      ('『', '』'),
      ('⫷', '⫸'),
      ('【', '】'),
      ('★', '★'),
      ('', '☠'),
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
      ('★', '★'),
    ],
    FreeFireStyle.attitude: [
      ('☠', '☠'),
      ('×͜×', '×͜×'),
      ('°ㇱ', 'ㇱ°'),
      ('⫷', '⫸'),
      ('⚔', '⚔'),
      ('⚡', '⚡'),
      ('', '〆'),
      ('', 'メ'),
      ('', '乡'),
      ('父', '父'),
      ('『', '』'),
      ('༒', '༒'),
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
      ('★', '★'),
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

  /// Generates wild, asymmetric, multi-script heavy bio designs where every
  /// letter can pick a different lookalike Unicode and uneven marks/underlines.
  static DesignBatch generateProBio(
    String rawName, {
    int count = 20,
    int? seed,
    bool useLookalikes = true,
    bool useMarks = true,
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
    var attempts = 0;

    while (designs.length < target && attempts < target * 60) {
      attempts++;
      final prefix = _pick(_proPrefixes, rng);
      final suffix = _pick(_proSuffixes, rng);
      final bridge = words.length > 1
          ? _pick(_proBridges, rng)
          : (rng.nextDouble() < 0.45 ? _pick(_proBridges, rng) : '');
      final baseFont =
          rng.nextDouble() < 0.5 ? TextFonts.proExotic : TextFonts.bold;

      final wordParts = <String>[];
      for (final word in words) {
        wordParts.add(
          _decorateProWord(
            word,
            baseFont: baseFont,
            rng: rng,
            useLookalikes: useLookalikes,
            useMarks: useMarks,
          ),
        );
      }

      final core = wordParts.length > 1
          ? wordParts.join(bridge)
          : (bridge.isNotEmpty ? '$bridge${wordParts.first}' : wordParts.first);
      final text = '$prefix$core$suffix';
      if (!seen.add(text)) continue;

      designs.add(
        GeneratedDesign(
          text: text,
          themeId: 'pro_hard',
          fontIds: [useLookalikes ? 'pro_exotic' : baseFont.id],
          markCodePoints: useMarks
              ? (text.runes
                  .where((cp) =>
                      cp == 0xABED ||
                      cp == 0x193B ||
                      cp == 0x05AF ||
                      cp == 0x033D ||
                      cp == 0x1ABB ||
                      cp == 0x1932 ||
                      cp == 0x1931 ||
                      cp == 0x0332 ||
                      cp == 0x0307)
                  .toSet()
                  .toList()
                ..sort())
              : const [],
          warnings: const [
            CompatibilityWarning(
              WarningLevel.caution,
              'Pro Bio uses rare multi-script marks. Some older apps or '
              'games may display boxes or simplify placement.',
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

  static String _decorateProWord(
    String word, {
    required TextFont baseFont,
    required Random rng,
    required bool useLookalikes,
    required bool useMarks,
  }) {
    final graphemes = splitGraphemes(word);
    final out = StringBuffer();
    for (var i = 0; i < graphemes.length; i++) {
      final g = graphemes[i];
      String styled = g;
      if (g.runes.length == 1) {
        final rune = g.runes.first;
        if (useLookalikes && rng.nextDouble() < 0.72) {
          final choices = Lookalikes.forRune(rune, bmpOnly: false);
          if (choices.isNotEmpty) {
            styled = _pick(choices, rng);
          } else {
            styled = baseFont.apply(g);
          }
        } else {
          styled = baseFont.apply(g);
        }
      }
      out.write(styled);

      if (!useMarks || isBlankGrapheme(g)) continue;
      // Uneven organic placement: some letters get connected underline, some
      // get rare dots/rings/X-marks, some stay clean — just like pro bio names.
      final roll = rng.nextDouble();
      if (roll < 0.42) {
        out.write(_pick(_proUnderlines, rng));
        if (rng.nextDouble() < 0.42) {
          out.write(_pick(_proAccents, rng));
        }
      } else if (roll < 0.74) {
        out.write(_pick(_proAccents, rng));
      } else if (roll < 0.85 && i == graphemes.length - 1) {
        out.write('\uABED');
        out.write(_pick(_proAccents, rng));
      }
    }
    return out.toString();
  }

  /// Generates unique Free Fire–ready nicknames using BMP-only lookalikes and
  /// community-tested symbols within the 12-slot nickname cap.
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

    // If the raw name itself is longer than 12 characters, keep a safe trimmed
    // warning so the user knows Free Fire will reject >12 slots.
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
    while (designs.length < target && attempts < target * 80) {
      attempts++;
      final words = cleaned.split(' ');
      final divider = _pick(dividerChoices, rng);
      final styledWords = [
        for (final w in words)
          Lookalikes.applyRandom(
            w,
            rng,
            bmpOnly: true,
            chance: 0.45 + rng.nextDouble() * 0.5,
          ),
      ];
      final core = styledWords.join(divider);

      // Pick only frames that still fit within the 12-slot Free Fire limit
      // (when the core itself fits).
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
          fontIds: const ['plain'],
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
