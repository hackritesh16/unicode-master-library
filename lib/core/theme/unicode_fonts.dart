import 'package:flutter/material.dart';

/// Standard Roboto family avoids OEM theme fonts on devices that alias
/// `sans-serif` to a stylized display font.
const String unicodePrimaryFont = 'Roboto';

/// Broad fallback chain covering standard scripts, math, symbols, combining
/// marks, Devanagari, rare bio scripts and emoji across Android devices.
const List<String> unicodeFontFallback = <String>[
  'Roboto',
  'sans-serif',
  'Noto Sans',
  'Noto Sans Symbols',
  'Noto Sans Symbols 2',
  'Noto Sans Math',
  'Noto Sans Devanagari',
  'Noto Sans Meetei Mayek',
  'Noto Sans Limbu',
  'Noto Sans Gothic',
  'Noto Sans Cherokee',
  'Noto Sans Tagalog',
  'Noto Sans Balinese',
  'Noto Sans Ethiopic',
  'Noto Sans Hebrew',
  'Noto Sans Ogham',
  'Noto Sans CJK SC',
  'Noto Sans Arabic',
  'Noto Serif',
  'Noto Color Emoji',
  'DroidSansFallback',
];

/// Returns a prioritized fallback chain for the base script of [cluster].
/// Putting the matching script font first helps Flutter's HarfBuzz shaper
/// resolve multi-script strings without letting one script poison its neighbor.
List<String> fallbackForCluster(String cluster) {
  if (cluster.isEmpty) return unicodeFontFallback;
  final first = cluster.runes.first;
  String? preferred;
  if (first >= 0x1F300 && first <= 0x1FAFF ||
      (first >= 0x2600 && first <= 0x27BF)) {
    preferred = 'Noto Color Emoji';
  } else if (first >= 0x1D400 && first <= 0x1D7FF) {
    preferred = 'Noto Sans Math';
  } else if (first >= 0x10330 && first <= 0x1034F) {
    preferred = 'Noto Sans Gothic';
  } else if (first >= 0xAB70 && first <= 0xABBF) {
    preferred = 'Noto Sans Cherokee';
  } else if (first >= 0xABC0 && first <= 0xABFF) {
    preferred = 'Noto Sans Meetei Mayek';
  } else if (first >= 0x1900 && first <= 0x194F) {
    preferred = 'Noto Sans Limbu';
  } else if (first >= 0x1700 && first <= 0x171F) {
    preferred = 'Noto Sans Tagalog';
  } else if (first >= 0x1B00 && first <= 0x1B7F) {
    preferred = 'Noto Sans Balinese';
  } else if (first >= 0x1200 && first <= 0x139F) {
    preferred = 'Noto Sans Ethiopic';
  } else if (first >= 0x0590 && first <= 0x05FF) {
    preferred = 'Noto Sans Hebrew';
  } else if (first >= 0x1680 && first <= 0x169F) {
    preferred = 'Noto Sans Ogham';
  } else if (first >= 0x0900 && first <= 0x097F) {
    preferred = 'Noto Sans Devanagari';
  } else if ((first >= 0x2000 && first <= 0x2BFF) ||
      (first >= 0x1D00 && first <= 0x1DFF)) {
    preferred = 'Noto Sans Symbols 2';
  }
  if (preferred == null) return unicodeFontFallback;
  return <String>[
    preferred,
    ...unicodeFontFallback.where((f) => f != preferred),
  ];
}

/// Fallback chain for a combining mark rendered on a dotted circle
/// (`U+25CC`). Ensures `U+25CC` resolves via `Noto Sans Symbols 2` / `Roboto`
/// while keeping the mark's own script font immediately behind it so a rare
/// script font without `U+25CC` cannot hide the dotted circle.
List<String> fallbackForMarkOnDottedCircle(String mark) {
  final baseFirst = fallbackForCluster('\u25CC').first;
  final markPreferred = fallbackForCluster(mark).first;
  return <String>[
    baseFirst,
    if (baseFirst != 'Roboto') 'Roboto',
    if (markPreferred != baseFirst && markPreferred != 'Roboto') markPreferred,
    ...unicodeFontFallback.where(
      (f) => f != baseFirst && f != 'Roboto' && f != markPreferred,
    ),
  ];
}

/// Builds a [TextStyle] tuned for rendering arbitrary Unicode characters with
/// maximum fallback coverage. When [useDeviceFont] is true, the phone's theme
/// font is tried first while still keeping [unicodeFontFallback] behind it.
TextStyle unicodeTextStyle({
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? height,
  bool useDeviceFont = false,
  List<String>? fallback,
}) =>
    TextStyle(
      fontFamily: useDeviceFont ? null : unicodePrimaryFont,
      fontFamilyFallback: fallback ?? unicodeFontFallback,
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
    );

/// Builds a [TextSpan] where each grapheme cluster gets its own
/// script-prioritized fallback chain so a leading emoji (e.g. `😈` or `🌷`)
/// never poisons neighboring math letters + combining marks (`𝑺̳𝒆̳𝒇̳𝒂̳𝒍̳𝒊̳`,
/// `𝑆̣𝑒̣𝑓̣𝑎̣𝑙̣𝑖̣`) inside Flutter's text shaper.
TextSpan buildUnicodeTextSpan({
  required String text,
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? height,
  bool useDeviceFont = false,
}) {
  final baseStyle = unicodeTextStyle(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    height: height,
    useDeviceFont: useDeviceFont,
  );
  if (text.isEmpty) return TextSpan(text: '', style: baseStyle);
  return TextSpan(
    style: baseStyle,
    children: [
      for (final cluster in text.characters)
        TextSpan(
          text: cluster,
          style: baseStyle.copyWith(
            fontFamily: useDeviceFont ? null : unicodePrimaryFont,
            fontFamilyFallback: fallbackForCluster(cluster),
          ),
        ),
    ],
  );
}

/// Fast pure-Flutter text widget that isolates each grapheme cluster's font
/// fallback chain (zero PlatformView scroll lag).
class UnicodeRichText extends StatelessWidget {
  const UnicodeRichText({
    required this.text,
    super.key,
    this.fontSize,
    this.color,
    this.fontWeight,
    this.height,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.useDeviceFont = false,
  });

  final String text;
  final double? fontSize;
  final Color? color;
  final FontWeight? fontWeight;
  final double? height;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow overflow;
  final bool useDeviceFont;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      buildUnicodeTextSpan(
        text: text,
        fontSize: fontSize,
        color: color,
        fontWeight: fontWeight,
        height: height,
        useDeviceFont: useDeviceFont,
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// A [TextEditingController] that isolates grapheme clusters into separate
/// [TextSpan]s with script-prioritized fallbacks. This keeps combining marks
/// attached to their own base while reducing cross-script fallback bleed.
class UnicodeTextEditingController extends TextEditingController {
  UnicodeTextEditingController({super.text});

  bool useDeviceFont = false;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final baseStyle = style ?? unicodeTextStyle(useDeviceFont: useDeviceFont);
    if (text.isEmpty) {
      return TextSpan(text: '', style: baseStyle);
    }
    final children = <InlineSpan>[];
    for (final cluster in text.characters) {
      children.add(
        TextSpan(
          text: cluster,
          style: baseStyle.copyWith(
            fontFamily: useDeviceFont ? null : unicodePrimaryFont,
            fontFamilyFallback: fallbackForCluster(cluster),
          ),
        ),
      );
    }
    return TextSpan(style: baseStyle, children: children);
  }
}
