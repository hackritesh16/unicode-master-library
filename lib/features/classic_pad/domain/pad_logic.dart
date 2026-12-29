/// Pure editing, conversion and lookup logic of the Classic Pad.
library;

import 'package:characters/characters.dart';

import '../../../core/unicode/code_point.dart';
import '../../../core/unicode/normalization.dart';

/// Editor content with the caret position in UTF-16 units.
class PadText {
  const PadText(this.text, this.cursor);

  final String text;
  final int cursor;
}

/// Replaces the selection with [value]. An invalid selection means "at end".
PadText insertText(String text, int start, int end, String value) {
  final valid = start >= 0 && end >= start && end <= text.length;
  final from = valid ? start : text.length;
  final to = valid ? end : text.length;
  return PadText(text.replaceRange(from, to, value), from + value.length);
}

/// Deletes the selection, or else what is before the caret: one grapheme
/// cluster, or one code point when [byGrapheme] is false.
PadText backspaceText(
  String text,
  int start,
  int end, {
  bool byGrapheme = true,
}) {
  final valid = start >= 0 && end >= start && end <= text.length;
  final from = valid ? start : text.length;
  final to = valid ? end : text.length;
  if (from != to) {
    return PadText(text.replaceRange(from, to, ''), from);
  }
  if (from == 0) {
    return PadText(text, 0);
  }
  final before = text.substring(0, from);
  final kept = byGrapheme
      ? before.characters.skipLast(1).toString()
      : String.fromCharCodes(before.runes.toList()..removeLast());
  return PadText(kept + text.substring(from), kept.length);
}

/// Bounded undo and redo.
class PadHistory {
  PadHistory({this.limit = 200});

  final int limit;
  final List<PadText> _undo = [];
  final List<PadText> _redo = [];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  void record(PadText previous) {
    _undo.add(previous);
    if (_undo.length > limit) _undo.removeAt(0);
    _redo.clear();
  }

  PadText? undo(PadText current) {
    if (_undo.isEmpty) return null;
    _redo.add(current);
    return _undo.removeLast();
  }

  PadText? redo(PadText current) {
    if (_redo.isEmpty) return null;
    _undo.add(current);
    return _redo.removeLast();
  }

  void clear() {
    _undo.clear();
    _redo.clear();
  }
}

/// Code points given as ordered intervals, indexable without expanding them,
/// so blocks with tens of thousands of ideographs stay cheap. Surrogates are
/// left out because they cannot be typed.
class CodePointRuns {
  CodePointRuns(Iterable<(int, int)> runs) {
    void add(int start, int end) {
      if (end < start) return;
      _starts.add(start);
      _ends.add(end);
      _offsets.add(length);
      length += end - start + 1;
    }

    final sorted = runs.toList()..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (start, end) in sorted) {
      add(start, end < 0xD7FF ? end : (start < 0xD800 ? 0xD7FF : -1));
      add(start > 0xE000 ? start : 0xE000, end);
    }
  }

  final List<int> _starts = [];
  final List<int> _ends = [];
  final List<int> _offsets = [];
  int length = 0;

  int operator [](int index) {
    RangeError.checkValidIndex(index, this, 'index', length);
    var low = 0;
    var high = _offsets.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (_offsets[middle] <= index) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return _starts[low] + index - _offsets[low];
  }

  /// Returns the index of [codePoint], or `-1` when it is not present.
  int indexOf(int codePoint) {
    if (_starts.isEmpty) return -1;
    var low = 0;
    var high = _starts.length - 1;
    while (low <= high) {
      final middle = (low + high) ~/ 2;
      if (codePoint < _starts[middle]) {
        high = middle - 1;
      } else if (codePoint > _ends[middle]) {
        low = middle + 1;
      } else {
        return _offsets[middle] + codePoint - _starts[middle];
      }
    }
    return -1;
  }
}

final _mark = RegExp(r'^\p{M}', unicode: true);
final _invisible = RegExp(r'^[\p{Cc}\p{Cf}\p{Z}]+$', unicode: true);

/// True when [value] is a single Unicode combining mark (`Mn`, `Mc`, or `Me`).
bool isCombiningMarkValue(String value) =>
    value.runes.length == 1 && _mark.hasMatch(value);

/// What to draw on a key for [value]: marks sit on a dotted circle and
/// invisible characters show their code point.
String padGlyph(String value) {
  if (value.isEmpty) return '';
  if (_invisible.hasMatch(value)) return formatCodePoint(value.runes.first);
  return _mark.hasMatch(value) ? '\u25CC$value' : value;
}

/// Whole-text conversions offered by the converter.
enum PadConversion {
  upper('UPPERCASE'),
  lower('lowercase'),
  nfc('NFC'),
  nfd('NFD'),
  nfkc('NFKC'),
  nfkd('NFKD'),
  toCodePoints('To U+ code points'),
  fromCodePoints('From U+ code points'),
  toHtml('To HTML entities'),
  fromHtml('From HTML numeric entities'),
  toEscapes(r'To \u{...} escapes'),
  fromEscapes(r'From \u{...} escapes');

  const PadConversion(this.label);
  final String label;
}

final _htmlEntity = RegExp(r'&#(x[0-9a-fA-F]+|[0-9]+);');
final _escape = RegExp(r'\\u\{([0-9a-fA-F]+)\}');

String _scalarOr(String? hexOrDecimal, int radix, String fallback) {
  final cp = int.tryParse(hexOrDecimal ?? '', radix: radix);
  return cp != null && isUnicodeScalar(cp) ? String.fromCharCode(cp) : fallback;
}

/// Applies [conversion]. Throws [FormatException] when the text is not in the
/// expected input form.
String convertText(String text, PadConversion conversion) {
  String hex(int cp) => cp.toRadixString(16).toUpperCase();
  switch (conversion) {
    case PadConversion.upper:
      return text.toUpperCase();
    case PadConversion.lower:
      return text.toLowerCase();
    case PadConversion.nfc:
      return normalizeText(text, NormalizationForm.nfc);
    case PadConversion.nfd:
      return normalizeText(text, NormalizationForm.nfd);
    case PadConversion.nfkc:
      return normalizeText(text, NormalizationForm.nfkc);
    case PadConversion.nfkd:
      return normalizeText(text, NormalizationForm.nfkd);
    case PadConversion.toCodePoints:
      return formatCodePointSequence(text.runes);
    case PadConversion.fromCodePoints:
      final cps = parseCodePointSequence(
        text.replaceAll(RegExp('[uU]\\+'), ''),
      );
      if (!cps.every(isUnicodeScalar)) {
        throw FormatException('Surrogate code point', text);
      }
      return String.fromCharCodes(cps);
    case PadConversion.toHtml:
      return text.runes.map((cp) => '&#x${hex(cp)};').join();
    case PadConversion.fromHtml:
      return text.replaceAllMapped(_htmlEntity, (match) {
        final body = match[1]!;
        final isHex = body.startsWith('x');
        return _scalarOr(
          isHex ? body.substring(1) : body,
          isHex ? 16 : 10,
          match[0]!,
        );
      });
    case PadConversion.toEscapes:
      return text.runes.map((cp) => '\\u{${hex(cp)}}').join();
    case PadConversion.fromEscapes:
      return text.replaceAllMapped(
        _escape,
        (match) => _scalarOr(match[1], 16, match[0]!),
      );
  }
}

/// The five skin tone modifiers.
const skinTones = [0x1F3FB, 0x1F3FC, 0x1F3FD, 0x1F3FE, 0x1F3FF];

String _toneless(String emoji) => String.fromCharCodes(
      emoji.runes.where((cp) => !skinTones.contains(cp) && cp != 0xFE0F),
    );

/// One key per emoji: the variants carrying [tone] where they exist, the
/// untoned form otherwise.
List<String> applySkinTone(List<String> emoji, int? tone) {
  bool toned(String value) => value.runes.any(skinTones.contains);
  final variants = <String, String>{};
  if (tone != null) {
    for (final value in emoji.where(toned)) {
      if (value.runes.where(skinTones.contains).every((cp) => cp == tone)) {
        variants[_toneless(value)] = value;
      }
    }
  }
  return [
    for (final value in emoji)
      if (!toned(value)) variants[_toneless(value)] ?? value,
  ];
}
