import 'package:flutter/material.dart';

/// Standard Android sans-serif family that routes through the OS `fonts.xml`
/// fallback table instead of an OEM custom theme font that often turns
/// symbols, math letters and combining marks into tofu boxes (`□`).
const String unicodePrimaryFont = 'sans-serif';

/// Broad fallback chain covering standard scripts, math, symbols, combining
/// marks, Devanagari and emoji across Android devices.
const List<String> unicodeFontFallback = <String>[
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
  'Roboto',
  'Noto Color Emoji',
  'DroidSansFallback',
];

/// Builds a [TextStyle] tuned for rendering arbitrary Unicode characters with
/// maximum fallback coverage. When [useDeviceFont] is true, the phone's theme
/// font is tried first while still keeping [unicodeFontFallback] behind it.
TextStyle unicodeTextStyle({
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? height,
  bool useDeviceFont = false,
}) =>
    TextStyle(
      fontFamily: useDeviceFont ? null : unicodePrimaryFont,
      fontFamilyFallback: unicodeFontFallback,
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
    );
