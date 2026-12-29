import 'dart:math';

import 'combining_marks.dart';
import 'design_types.dart';
import 'lookalikes.dart';
import 'name_blueprint.dart';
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

/// Facade for Name Studio's two specialized generators:
/// 1. **Pro Bio** — delegates to the 7-layer [NameBlueprintEngine].
/// 2. **Free Fire** — NickFinder.com–inspired unique nicknames using BMP-safe
///    lookalikes, small caps, community symbols and `U+3164` invisible space,
///    strictly capped at [freeFireMaxSlots] UTF-16 slots whenever input fits.
abstract final class ProNameEngine {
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

  static DesignBatch generateProBio(
    String rawName, {
    int count = 20,
    int? seed,
    bool useLookalikes = true,
    bool useMarks = true,
    String floatingTag = '',
    BlueprintPreset? onlyPreset,
    LookalikeFamily? onlyFamily,
    Set<String> exclude = const {},
  }) =>
      NameBlueprintEngine.generateBatch(
        rawName,
        count: count,
        seed: seed,
        onlyPreset: onlyPreset,
        onlyFamily: onlyFamily,
        useLookalikes: useLookalikes,
        useMarks: useMarks,
        floatingTag: floatingTag,
        exclude: exclude,
      );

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
