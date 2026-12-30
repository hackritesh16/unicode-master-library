import 'dart:math';

import 'combining_marks.dart';
import 'design_types.dart';
import 'lookalikes.dart';
import 'mega_decorative_catalog.dart';
import 'name_blueprint.dart';
import 'text_fonts.dart';

/// Maximum nickname slot length enforced by Free Fire / Free Fire MAX.
const int freeFireMaxSlots = 12;

/// Hangul Filler (`U+3164`): the community-standard invisible space accepted
/// by Free Fire because regular keyboard spaces are rejected.
const String freeFireInvisibleSpace = '\u3164';

/// Braille Pattern Blank (`U+2800`): popular backup invisible space when a
/// server or guild tag rejects `U+3164`.
const String freeFireBrailleSpace = '\u2800';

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
  girl('Girl'),
  clan('Clan'),
  exotic('Exotic');

  const FreeFireStyle(this.label);
  final String label;
}

/// Letter styling families used in Free Fire nicknames.
enum FreeFireLetterStyle {
  auto('Auto'),
  smallCaps('Small Caps'),
  cherokee('Cherokee'),
  exotic('Exotic Mix'),
  superTail('Super'),
  strike('Strike'),
  spaced('Spaced'),
  mono('Mono');

  const FreeFireLetterStyle(this.label);
  final String label;
}

class _FfTemplate {
  const _FfTemplate(
    this.left,
    this.midBadge,
    this.right, {
    this.styles = const [],
    this.usesSpace = false,
    this.extendedOnly = false,
  });

  final String left;
  final String midBadge;
  final String right;
  final List<FreeFireStyle> styles;
  final bool usesSpace;
  final bool extendedOnly;

  bool matches(FreeFireStyle style) =>
      style == FreeFireStyle.all || styles.isEmpty || styles.contains(style);
}

/// Facade for Name Studio's two specialized generators:
/// 1. **Pro Bio** — delegates to the 7-layer [NameBlueprintEngine].
/// 2. **Free Fire** — rich multi-layer nickname generator modeled after real
///    pro Free Fire, NickFinder and YouTube combos: clan prefixes (`『ᴾᴿᴼ』`,
///    `亗ㅤ`, `么ㅤ`, `ᶠᶠㅤ`, `Ꭲsㅤ乂ㅤ`, `乂ᴵᴬᴹㅤ`), ornate frames (`꧁༒…༒꧂`,
///    `ঔৣ☬…☬ঔৣ`, `꧁☆☬…☬☆꧂`, `★彡…彡★`, `༺…༻`, `◥…◤`, `×͜×…ツ`,
///    `꧁𖤍𖤓…𖤓𖤍꧂`), badges (`ᴮᴼˢˢ`, `⁹⁹`, `ツ`, `᭄`, `࿐`, `╰⁔╯₄₇`, `→➈`,
///    `፝֟፝֟`, `🅥`), matched BMP letter families (`Small Caps`, `Cherokee`,
///    `Exotic`, `Super`, `Strike`, `Spaced`), and `U+3164` invisible spacing.
abstract final class ProNameEngine {
  // Single-slot BMP Cherokee capitals + gaming lookalikes (e.g. Ꭲɪᴛᴀɴ, Ꮇᴀꜰɪᴀ).
  static const Map<int, String> _cherokeeCaps = {
    0x61: 'Ꭺ',
    0x62: 'Ᏼ',
    0x63: 'Ꮯ',
    0x64: 'Ꭰ',
    0x65: 'Ꭼ',
    0x66: 'ꜰ',
    0x67: 'Ꮐ',
    0x68: 'Ꮋ',
    0x69: 'Ꮖ',
    0x6A: 'Ꭻ',
    0x6B: 'Ꮶ',
    0x6C: 'Ꮮ',
    0x6D: 'Ꮇ',
    0x6E: 'Ꮑ',
    0x6F: 'Ꮎ',
    0x70: 'Ꭾ',
    0x71: 'ǫ',
    0x72: 'Ꮢ',
    0x73: 'Ꮪ',
    0x74: 'Ꭲ',
    0x75: 'ʊ',
    0x76: 'Ꮩ',
    0x77: 'Ꮤ',
    0x78: '×',
    0x79: 'Ꮍ',
    0x7A: 'Ꮓ',
  };

  // Single-slot BMP multi-script gaming lookalikes (e.g. Ꭾիѻєɳıẋ).
  static const Map<int, String> _exoticMix = {
    0x61: 'ᴀ',
    0x62: 'Ꮟ',
    0x63: 'ᴄ',
    0x64: 'ᴅ',
    0x65: 'є',
    0x66: 'ғ',
    0x67: 'ɢ',
    0x68: 'ի',
    0x69: 'ı',
    0x6A: 'ᴊ',
    0x6B: 'ᴋ',
    0x6C: 'ʟ',
    0x6D: 'ɱ',
    0x6E: 'ɳ',
    0x6F: 'ѻ',
    0x70: 'Ꭾ',
    0x71: 'ǫ',
    0x72: 'я',
    0x73: 'ꜱ',
    0x74: '†',
    0x75: 'ʊ',
    0x76: 'ᴠ',
    0x77: 'ѡ',
    0x78: 'ẋ',
    0x79: 'ყ',
    0x7A: 'ᴢ',
  };

  static const Map<int, String> _heroLead = {
    0x61: 'Ꭺ',
    0x62: 'Ᏼ',
    0x63: 'Ꮯ',
    0x64: 'Ꭰ',
    0x65: 'Ꭼ',
    0x66: 'Ƒ',
    0x67: 'Ꮐ',
    0x68: 'Ꮋ',
    0x69: 'Ꮖ',
    0x6A: 'Ꭻ',
    0x6B: 'Ꮶ',
    0x6C: 'Ꮮ',
    0x6D: 'Ꮇ',
    0x6E: 'Ꮑ',
    0x6F: 'Ꮎ',
    0x70: 'Ƥ',
    0x71: 'ǫ',
    0x72: 'Ꮢ',
    0x73: 'Ꮪ',
    0x74: 'Ꭲ',
    0x75: 'ʊ',
    0x76: 'Ꮩ',
    0x77: 'Ꮤ',
    0x78: '᙭',
    0x79: 'Ƴ',
    0x7A: 'Ꮓ',
  };

  // Authentic Free Fire templates (ordered rich-first so tight slots pick the
  // most stylish fitting wraps before falling back to compact ones).
  static const List<_FfTemplate> _templates = [
    // Iconic royal / dragon / demon multi-layer wraps
    _FfTemplate('꧁༒', '', '༒꧂', styles: [FreeFireStyle.king, FreeFireStyle.boss, FreeFireStyle.girl]),
    _FfTemplate('꧁༒', 'ᴮᴼˢˢ', '༒꧂', styles: [FreeFireStyle.boss]),
    _FfTemplate('꧁༒', '⁹⁹', '༒꧂', styles: [FreeFireStyle.king, FreeFireStyle.girl]),
    _FfTemplate('꧁༒', '᭄', '༒꧂', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('꧁༒', 'ツ', '༒꧂', styles: [FreeFireStyle.attitude, FreeFireStyle.king]),
    _FfTemplate('꧁☆☬', '', '☬☆꧂', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('꧁☆☬', '⁹⁹', '☬☆꧂', styles: [FreeFireStyle.king]),
    _FfTemplate('꧁☆☬', 'ᴮᴼˢˢ', '☬☆꧂', styles: [FreeFireStyle.boss, FreeFireStyle.girl]),
    _FfTemplate('꧁☆☬', '᭄', '☬☆꧂', styles: [FreeFireStyle.attitude]),
    _FfTemplate('꧁☆☬', 'ツ', '☬☆꧂', styles: [FreeFireStyle.king]),
    _FfTemplate('ঔৣ☬', '', '☬ঔৣ', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    _FfTemplate('ঔৣ☬', '⁹⁹', '☬ঔৣ', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    _FfTemplate('ঔৣ☬', 'ᴮᴼˢˢ', '☬ঔৣ', styles: [FreeFireStyle.boss, FreeFireStyle.exotic]),
    _FfTemplate('ঔৣ☬', '᭄', '☬ঔৣ', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    _FfTemplate('ঔৣ☬', 'ツ', '☬ঔৣ', styles: [FreeFireStyle.exotic]),
    _FfTemplate('꧁ঔৣ', '', 'ঔৣ꧂', styles: [FreeFireStyle.king, FreeFireStyle.exotic]),
    _FfTemplate('꧁ঔৣ', '⁹⁹', 'ঔৣ꧂', styles: [FreeFireStyle.exotic]),
    _FfTemplate('꧁ঔৣ', 'ᴮᴼˢˢ', 'ঔৣ꧂', styles: [FreeFireStyle.boss, FreeFireStyle.exotic]),
    _FfTemplate('꧁ঔৣ', 'ツ', 'ঔৣ꧂', styles: [FreeFireStyle.exotic]),
    _FfTemplate('꧁ঔৣ', '᭄', 'ঔৣ꧂', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    // Exotic runic / verified / arrow-pierced combos
    _FfTemplate('꧁𖤍', '', '𖤍꧂', styles: [FreeFireStyle.exotic, FreeFireStyle.attitude], extendedOnly: true),
    _FfTemplate('꧁𖤍𖤓', '', '𖤓𖤍꧂', styles: [FreeFireStyle.exotic], extendedOnly: true),
    _FfTemplate('ㅤ×͜×〲☞ㅤ', '', 'ㅤ🅥', styles: [FreeFireStyle.exotic, FreeFireStyle.clan], usesSpace: true, extendedOnly: true),
    _FfTemplate('Ꭲsㅤ乂ㅤ', '', '→➈', styles: [FreeFireStyle.clan, FreeFireStyle.exotic], usesSpace: true),
    _FfTemplate('么', '', '╰⁔╯₄₇', styles: [FreeFireStyle.clan, FreeFireStyle.exotic]),
    _FfTemplate('', '╰⁔╯₄₇', '', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    _FfTemplate('', '→➈', '', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    _FfTemplate('', '፝֟፝֟', '', styles: [FreeFireStyle.exotic, FreeFireStyle.attitude]),
    _FfTemplate('', '፝֟', '', styles: [FreeFireStyle.exotic]),
    // Pro / Clan prefix + U+3164 invisible space combos
    _FfTemplate('『ᴾᴿᴼ』', 'ᴮᴼˢˢ', '࿐', styles: [FreeFireStyle.clan, FreeFireStyle.boss]),
    _FfTemplate('『ᴾᴿᴼ』', '⁹⁹', '࿐', styles: [FreeFireStyle.clan, FreeFireStyle.king]),
    _FfTemplate('『ᴾᴿᴼ』', '᭄', '࿐', styles: [FreeFireStyle.clan, FreeFireStyle.attitude]),
    _FfTemplate('『ᴾᴿᴼ』', 'ツ', '࿐', styles: [FreeFireStyle.clan]),
    _FfTemplate('『ᴾᴿᴼ』', '', '࿐', styles: [FreeFireStyle.clan, FreeFireStyle.boss]),
    _FfTemplate('亗ㅤ', 'ツ', 'ㅤ亗', styles: [FreeFireStyle.clan, FreeFireStyle.boss], usesSpace: true),
    _FfTemplate('亗ㅤ', '⁹⁹', 'ㅤ亗', styles: [FreeFireStyle.clan, FreeFireStyle.king], usesSpace: true),
    _FfTemplate('亗ㅤ', 'ᴮᴼˢˢ', 'ㅤ亗', styles: [FreeFireStyle.clan, FreeFireStyle.boss], usesSpace: true),
    _FfTemplate('亗ㅤ', '᭄', 'ㅤ亗', styles: [FreeFireStyle.clan, FreeFireStyle.attitude], usesSpace: true),
    _FfTemplate('亗ㅤ', '', 'ㅤ亗', styles: [FreeFireStyle.clan, FreeFireStyle.boss], usesSpace: true),
    _FfTemplate('亗', '', 'ㅤ!!', styles: [FreeFireStyle.clan, FreeFireStyle.attitude], usesSpace: true),
    _FfTemplate('亗', '', 'ツ', styles: [FreeFireStyle.clan, FreeFireStyle.boss]),
    _FfTemplate('么ㅤ', 'ᴮᴼˢˢ', 'ㅤ么', styles: [FreeFireStyle.clan, FreeFireStyle.boss], usesSpace: true),
    _FfTemplate('么ㅤ', '⁹⁹', 'ㅤ么', styles: [FreeFireStyle.clan, FreeFireStyle.king], usesSpace: true),
    _FfTemplate('么ㅤ', '᭄', 'ㅤ么', styles: [FreeFireStyle.clan, FreeFireStyle.attitude], usesSpace: true),
    _FfTemplate('么ㅤ', 'ツ', 'ㅤ么', styles: [FreeFireStyle.clan], usesSpace: true),
    _FfTemplate('么ㅤ', '', 'ㅤ么', styles: [FreeFireStyle.clan], usesSpace: true),
    _FfTemplate('ᶠᶠㅤ', '᭄', 'ㅤ࿐', styles: [FreeFireStyle.clan, FreeFireStyle.attitude], usesSpace: true),
    _FfTemplate('ᶠᶠㅤ', 'ᴮᴼˢˢ', 'ㅤ࿐', styles: [FreeFireStyle.clan, FreeFireStyle.boss], usesSpace: true),
    _FfTemplate('ᶠᶠㅤ', '⁹⁹', 'ㅤ࿐', styles: [FreeFireStyle.clan, FreeFireStyle.king], usesSpace: true),
    _FfTemplate('ᶠᶠㅤ', 'ツ', 'ㅤ࿐', styles: [FreeFireStyle.clan], usesSpace: true),
    _FfTemplate('ᶠᶠㅤ', '', 'ㅤ࿐', styles: [FreeFireStyle.clan], usesSpace: true),
    _FfTemplate('乂ᴵㅤᴬᴹㅤ', '', 'ㅤ乂', styles: [FreeFireStyle.clan, FreeFireStyle.attitude], usesSpace: true),
    _FfTemplate('ᴵᴬᴹㅤ', '', 'ツ', styles: [FreeFireStyle.clan, FreeFireStyle.attitude], usesSpace: true),
    // Sharp angular / weapon / skull / flame wraps
    _FfTemplate('◥', '⁹⁹', '◤', styles: [FreeFireStyle.attitude, FreeFireStyle.king]),
    _FfTemplate('◥', 'ᴮᴼˢˢ', '◤', styles: [FreeFireStyle.boss]),
    _FfTemplate('◥', '᭄', '◤', styles: [FreeFireStyle.attitude]),
    _FfTemplate('◥', 'ツ', '◤', styles: [FreeFireStyle.clan]),
    _FfTemplate('◥', '', '◤', styles: [FreeFireStyle.attitude, FreeFireStyle.clan]),
    _FfTemplate('◤', '᭄', '◢', styles: [FreeFireStyle.attitude]),
    _FfTemplate('◤', '⁹⁹', '◢', styles: [FreeFireStyle.king]),
    _FfTemplate('◤', 'ᴮᴼˢˢ', '◢', styles: [FreeFireStyle.boss]),
    _FfTemplate('◤', 'ツ', '◢', styles: [FreeFireStyle.attitude]),
    _FfTemplate('◤', '', '◢', styles: [FreeFireStyle.attitude]),
    _FfTemplate('༺', 'ᴮᴼˢˢ', '༻', styles: [FreeFireStyle.boss, FreeFireStyle.king]),
    _FfTemplate('༺', '⁹⁹', '༻', styles: [FreeFireStyle.king]),
    _FfTemplate('༺', '᭄', '༻', styles: [FreeFireStyle.attitude]),
    _FfTemplate('༺', 'ツ', '༻', styles: [FreeFireStyle.girl, FreeFireStyle.king]),
    _FfTemplate('༺', '', '༻', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('『', 'ᴮᴼˢˢ', '』ツ', styles: [FreeFireStyle.boss, FreeFireStyle.clan]),
    _FfTemplate('『', '⁹⁹', '』ツ', styles: [FreeFireStyle.king, FreeFireStyle.clan]),
    _FfTemplate('『', '᭄', '』ツ', styles: [FreeFireStyle.attitude, FreeFireStyle.clan]),
    _FfTemplate('『', '', '』ツ', styles: [FreeFireStyle.clan]),
    _FfTemplate('『', '', '』', styles: [FreeFireStyle.clan, FreeFireStyle.girl]),
    _FfTemplate('⚡', '᭄', '⚡', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('⚡', '⁹⁹', '⚡', styles: [FreeFireStyle.king, FreeFireStyle.attitude]),
    _FfTemplate('⚡', 'ᴮᴼˢˢ', '⚡', styles: [FreeFireStyle.boss]),
    _FfTemplate('⚡', 'ツ', '⚡', styles: [FreeFireStyle.attitude]),
    _FfTemplate('⚡', '', '⚡', styles: [FreeFireStyle.attitude]),
    _FfTemplate('♨', 'ツ', '♨', styles: [FreeFireStyle.attitude]),
    _FfTemplate('♨', '⁹⁹', '♨', styles: [FreeFireStyle.attitude]),
    _FfTemplate('♨', 'ᴮᴼˢˢ', '♨', styles: [FreeFireStyle.boss]),
    _FfTemplate('♨', '᭄', '♨', styles: [FreeFireStyle.attitude]),
    _FfTemplate('♨', '', '♨', styles: [FreeFireStyle.attitude]),
    _FfTemplate('乂', 'ᴮᴼˢˢ', '乂', styles: [FreeFireStyle.boss, FreeFireStyle.attitude]),
    _FfTemplate('乂', '⁹⁹', '乂', styles: [FreeFireStyle.attitude]),
    _FfTemplate('乂', '᭄', '乂', styles: [FreeFireStyle.attitude]),
    _FfTemplate('乂', 'ツ', '乂', styles: [FreeFireStyle.attitude]),
    _FfTemplate('乂', '', '乂', styles: [FreeFireStyle.attitude, FreeFireStyle.clan]),
    _FfTemplate('☯', '᭄', '☯', styles: [FreeFireStyle.king, FreeFireStyle.attitude]),
    _FfTemplate('☯', '⁹⁹', '☯', styles: [FreeFireStyle.king]),
    _FfTemplate('☯', 'ᴮᴼˢˢ', '☯', styles: [FreeFireStyle.boss]),
    _FfTemplate('☯', 'ツ', '☯', styles: [FreeFireStyle.girl]),
    _FfTemplate('☯', '', '☯', styles: [FreeFireStyle.king]),
    _FfTemplate('•', 'ツ', '•', styles: [FreeFireStyle.girl]),
    _FfTemplate('•', '⁹⁹', '•', styles: [FreeFireStyle.king]),
    _FfTemplate('•', 'ᴮᴼˢˢ', '•', styles: [FreeFireStyle.boss]),
    _FfTemplate('•', '᭄', '•', styles: [FreeFireStyle.attitude]),
    _FfTemplate('•', '', '•', styles: [FreeFireStyle.girl]),
    _FfTemplate('♠', '⁹⁹', '♠', styles: [FreeFireStyle.king, FreeFireStyle.attitude]),
    _FfTemplate('♠', 'ᴮᴼˢˢ', '♠', styles: [FreeFireStyle.boss]),
    _FfTemplate('♠', '᭄', '♠', styles: [FreeFireStyle.attitude]),
    _FfTemplate('♠', 'ツ', '♠', styles: [FreeFireStyle.king]),
    _FfTemplate('♠', '', '♠', styles: [FreeFireStyle.attitude]),
    _FfTemplate('★彡', '⁹⁹', '彡★', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('★彡', 'ᴮᴼˢˢ', '彡★', styles: [FreeFireStyle.boss]),
    _FfTemplate('★彡', '᭄', '彡★', styles: [FreeFireStyle.attitude]),
    _FfTemplate('★彡', 'ツ', '彡★', styles: [FreeFireStyle.king]),
    _FfTemplate('★彡', '', '彡★', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('♛', 'ツ', '♛', styles: [FreeFireStyle.king, FreeFireStyle.girl]),
    _FfTemplate('♛', '⁹⁹', '♛', styles: [FreeFireStyle.king]),
    _FfTemplate('♛', 'ᴮᴼˢˢ', '♛', styles: [FreeFireStyle.boss, FreeFireStyle.king]),
    _FfTemplate('♛', '᭄', '♛', styles: [FreeFireStyle.king]),
    _FfTemplate('♛', '', '♛', styles: [FreeFireStyle.king, FreeFireStyle.girl]),
    _FfTemplate('♕', '⁹⁹', '♕', styles: [FreeFireStyle.king, FreeFireStyle.girl]),
    _FfTemplate('♕', 'ᴮᴼˢˢ', '♕', styles: [FreeFireStyle.boss, FreeFireStyle.king]),
    _FfTemplate('♕', '᭄', '♕', styles: [FreeFireStyle.girl]),
    _FfTemplate('♕', 'ツ', '♕', styles: [FreeFireStyle.girl]),
    _FfTemplate('♕', '', '♕', styles: [FreeFireStyle.king, FreeFireStyle.girl]),
    _FfTemplate('☠︎', '⁹⁹', '☠︎', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('☠︎', 'ᴮᴼˢˢ', '☠︎', styles: [FreeFireStyle.boss, FreeFireStyle.attitude]),
    _FfTemplate('☠︎', '᭄', '☠︎', styles: [FreeFireStyle.attitude]),
    _FfTemplate('☠︎', 'ツ', '☠︎', styles: [FreeFireStyle.attitude]),
    _FfTemplate('☠︎', '', '☠︎', styles: [FreeFireStyle.attitude]),
    _FfTemplate('☠', '', '☠', styles: [FreeFireStyle.attitude]),
    _FfTemplate('༄', 'ᴮᴼˢˢ', '࿐', styles: [FreeFireStyle.boss, FreeFireStyle.girl]),
    _FfTemplate('༄', '⁹⁹', '࿐', styles: [FreeFireStyle.king]),
    _FfTemplate('༄', '᭄', '࿐', styles: [FreeFireStyle.attitude]),
    _FfTemplate('༄', 'ツ', '࿐', styles: [FreeFireStyle.girl]),
    _FfTemplate('×͜×', '᭄', 'ツ', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('×͜×', 'ᴮᴼˢˢ', 'ツ', styles: [FreeFireStyle.boss]),
    _FfTemplate('×͜×', '⁹⁹', 'ツ', styles: [FreeFireStyle.attitude]),
    _FfTemplate('×͜×', '', 'ツ', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('×͜×ㅤ', '', 'ㅤ×͜×', styles: [FreeFireStyle.attitude], usesSpace: true),
    _FfTemplate('×͜×', '', '×͜×', styles: [FreeFireStyle.attitude]),
    _FfTemplate('✿', 'ツ', '࿐', styles: [FreeFireStyle.girl]),
    _FfTemplate('✿', '⁹⁹', '࿐', styles: [FreeFireStyle.girl]),
    _FfTemplate('✿', 'ᴮᴼˢˢ', '࿐', styles: [FreeFireStyle.girl, FreeFireStyle.boss]),
    _FfTemplate('✿', '᭄', '࿐', styles: [FreeFireStyle.girl]),
    _FfTemplate('✿', '', '࿐', styles: [FreeFireStyle.girl]),
    // Compact high-impact wraps (always fit tight 12-slot names!)
    _FfTemplate('꧁', '', '꧂', styles: [FreeFireStyle.king, FreeFireStyle.boss, FreeFireStyle.girl]),
    _FfTemplate('【', '', '】', styles: [FreeFireStyle.clan, FreeFireStyle.boss]),
    _FfTemplate('《', '', '》', styles: [FreeFireStyle.girl, FreeFireStyle.king]),
    _FfTemplate('〈', '', '〉', styles: [FreeFireStyle.clan]),
    _FfTemplate('⫷', '', '⫸', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('°ㇱ', '', 'ㇱ°', styles: [FreeFireStyle.girl, FreeFireStyle.attitude]),
    _FfTemplate('⎝', '', '⎠', styles: [FreeFireStyle.girl]),
    _FfTemplate('乡', '', '乡', styles: [FreeFireStyle.clan, FreeFireStyle.attitude]),
    _FfTemplate('父', '', '父', styles: [FreeFireStyle.attitude, FreeFireStyle.clan]),
    _FfTemplate('⚔', '', '⚔', styles: [FreeFireStyle.attitude]),
    _FfTemplate('メ', '', 'メ', styles: [FreeFireStyle.attitude, FreeFireStyle.clan]),
    _FfTemplate('♡', '', '♡', styles: [FreeFireStyle.girl]),
    _FfTemplate('❥', '', '❥', styles: [FreeFireStyle.girl]),
    _FfTemplate('✧', '', '✧', styles: [FreeFireStyle.girl]),
    _FfTemplate('༒', '', '༒', styles: [FreeFireStyle.attitude, FreeFireStyle.boss]),
    _FfTemplate('✟', '', '✟', styles: [FreeFireStyle.king, FreeFireStyle.attitude]),
    _FfTemplate('★', '', '★', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('', 'ᴮᴼˢˢ', '࿐', styles: [FreeFireStyle.boss]),
    _FfTemplate('', '⁹⁹', 'ツ', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('', 'ㅤツ', '', styles: [FreeFireStyle.clan], usesSpace: true),
    _FfTemplate('', 'ㅤ亗', '', styles: [FreeFireStyle.clan, FreeFireStyle.boss], usesSpace: true),
    _FfTemplate('', 'ㅤ࿐', '', styles: [FreeFireStyle.girl, FreeFireStyle.clan], usesSpace: true),
    _FfTemplate('', 'ᴮᴼˢˢ', '', styles: [FreeFireStyle.boss]),
    _FfTemplate('', 'ᴾᴿᴼ', '', styles: [FreeFireStyle.king, FreeFireStyle.clan]),
    _FfTemplate('', 'ᴷᴵᴺᴳ', '', styles: [FreeFireStyle.king]),
    _FfTemplate('', '⁹⁹', '', styles: [FreeFireStyle.king, FreeFireStyle.boss]),
    _FfTemplate('', '₄₇', '', styles: [FreeFireStyle.attitude, FreeFireStyle.exotic]),
    _FfTemplate('', 'ツ', '', styles: [FreeFireStyle.girl, FreeFireStyle.king]),
    _FfTemplate('', '᭄', '', styles: [FreeFireStyle.attitude]),
    _FfTemplate('', '࿐', '', styles: [FreeFireStyle.girl, FreeFireStyle.boss]),
    _FfTemplate('', '彡', '', styles: [FreeFireStyle.boss]),
    _FfTemplate('', '〆', '', styles: [FreeFireStyle.attitude]),
    _FfTemplate('', 'メ', '', styles: [FreeFireStyle.attitude]),
    _FfTemplate('', '々', '', styles: [FreeFireStyle.attitude]),
    _FfTemplate('', '⸙', '', styles: [FreeFireStyle.girl, FreeFireStyle.king]),
    _FfTemplate('', '!!', '', styles: [FreeFireStyle.attitude]),
    _FfTemplate('', '∆', '', styles: [FreeFireStyle.attitude]),
  ];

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
    bool advancedUnicode = false,
    bool megaDecorative = false,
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
        advancedUnicode: advancedUnicode,
        megaDecorative: megaDecorative,
        floatingTag: floatingTag,
        exclude: exclude,
      );

  static String _mapWithTable(String text, Map<int, String> table) {
    final buf = StringBuffer();
    for (final rune in text.runes) {
      final lower = (rune >= 0x41 && rune <= 0x5A) ? rune + 32 : rune;
      buf.write(table[lower] ?? String.fromCharCode(rune));
    }
    return buf.toString();
  }

  static String _styleWord(
    String word,
    FreeFireLetterStyle letterStyle,
    bool useInvisibleSpace,
    bool strictLimit,
    bool advancedUnicode,
    Random rng,
  ) {
    if (advancedUnicode && letterStyle == FreeFireLetterStyle.auto) {
      return Lookalikes.applyRandom(
        word,
        rng,
        bmpOnly: strictLimit,
        advanced: true,
        chance: 0.92,
      );
    }
    switch (letterStyle) {
      case FreeFireLetterStyle.smallCaps:
        return TextFonts.smallCaps.apply(word);
      case FreeFireLetterStyle.cherokee:
        // First letter Cherokee cap, rest Small Caps (e.g. Ꭲɪᴛᴀɴ, Ꮇᴀꜰɪᴀ).
        if (word.isEmpty) return word;
        final runes = word.runes.toList();
        final firstLower =
            (runes.first >= 0x41 && runes.first <= 0x5A) ? runes.first + 32 : runes.first;
        final head = rng.nextBool()
            ? (_cherokeeCaps[firstLower] ?? String.fromCharCode(runes.first))
            : _mapWithTable(String.fromCharCode(runes.first), _cherokeeCaps);
        if (runes.length == 1) return head;
        final tailRaw = String.fromCharCodes(runes.skip(1));
        final tail = rng.nextDouble() < 0.72
            ? TextFonts.smallCaps.apply(tailRaw)
            : _mapWithTable(tailRaw, _cherokeeCaps);
        return '$head$tail';
      case FreeFireLetterStyle.exotic:
        return _mapWithTable(word, _exoticMix);
      case FreeFireLetterStyle.superTail:
        // Iconic Ƥʸʳᵒ / Ƥʸʳᵒ†̶ᵉ̶ᶜ̶ʰ look.
        if (word.isEmpty) return word;
        final runes = word.runes.toList();
        final firstLower =
            (runes.first >= 0x41 && runes.first <= 0x5A) ? runes.first + 32 : runes.first;
        final head = _heroLead[firstLower] ?? String.fromCharCode(runes.first);
        if (runes.length == 1) return head;
        final tailRaw = String.fromCharCodes(runes.skip(1));
        final sup = TextFonts.superscript.apply(tailRaw);
        if (!strictLimit && rng.nextDouble() < 0.45) {
          final struck = StringBuffer();
          for (final r in sup.runes) {
            struck.writeCharCode(r);
            struck.writeCharCode(0x0336);
          }
          return '$head$struck';
        }
        return '$head$sup';
      case FreeFireLetterStyle.strike:
        final sc = TextFonts.smallCaps.apply(word);
        if (strictLimit) {
          // Strike every other letter only if budget is huge; otherwise apply
          // light `፝֟` accent on the whole word inside templates.
          return _mapWithTable(word, _exoticMix);
        }
        final buf = StringBuffer();
        for (final r in sc.runes) {
          buf.writeCharCode(r);
          buf.writeCharCode(0x0336);
        }
        return buf.toString();
      case FreeFireLetterStyle.spaced:
        final sc = rng.nextBool()
            ? TextFonts.smallCaps.apply(word)
            : _styleWord(word, FreeFireLetterStyle.cherokee, useInvisibleSpace, strictLimit, advancedUnicode, rng);
        if (!useInvisibleSpace) return sc;
        return sc.runes
            .map(String.fromCharCode)
            .join(freeFireInvisibleSpace);
      case FreeFireLetterStyle.mono:
        return TextFonts.monospace.apply(word);
      case FreeFireLetterStyle.auto:
        final roll = rng.nextDouble();
        if (roll < 0.34) return TextFonts.smallCaps.apply(word);
        if (roll < 0.62) {
          return _styleWord(word, FreeFireLetterStyle.cherokee, useInvisibleSpace, strictLimit, advancedUnicode, rng);
        }
        if (roll < 0.80) return _mapWithTable(word, _exoticMix);
        if (roll < 0.92) {
          return _styleWord(word, FreeFireLetterStyle.superTail, useInvisibleSpace, strictLimit, advancedUnicode, rng);
        }
        return Lookalikes.applyRandom(
          word,
          rng,
          bmpOnly: strictLimit,
          advanced: advancedUnicode,
          chance: 0.55 + rng.nextDouble() * 0.4,
        );
    }
  }

  /// Generates unique NickFinder / YouTube / pro-player Free Fire nicknames.
  ///
  /// When [strictLimit] is true (default), outputs whose core fits in
  /// [freeFireMaxSlots] UTF-16 slots are strictly capped at 12 slots. Turning
  /// [strictLimit] off unlocks extended clan/bio combos (`『ᴾᴿᴼ』ᴋɪɴɢᴮᴼˢˢ࿐`,
  /// `꧁𖤍𖤓Ꭾիѻєɳıẋ𖤓𖤍꧂`, `ㅤ×͜×〲☞ㅤ𝙰𝙻𝙾𝙽𝙴ㅤ🅥`, `†̶ᵉ̶ᶜ̶ʰ`, `፝֟፝֟`).
  static DesignBatch generateFreeFire(
    String rawName, {
    int count = 20,
    int? seed,
    bool useInvisibleSpace = true,
    bool strictLimit = true,
    bool advancedUnicode = false,
    bool megaDecorative = false,
    FreeFireStyle style = FreeFireStyle.all,
    FreeFireLetterStyle letterStyle = FreeFireLetterStyle.auto,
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

    if (strictLimit && freeFireSlotCount(cleaned) > freeFireMaxSlots) {
      notes.add(
        'Your input is ${freeFireSlotCount(cleaned)} characters. Free Fire '
        'allows at most $freeFireMaxSlots slots — shorten it or enable '
        '"Allow long / bio FF styles".',
      );
    }

    final dividerChoices = useInvisibleSpace
        ? const [freeFireInvisibleSpace, freeFireInvisibleSpace, '・', '×', '᭄', 'メ', '丨']
        : _ffDividers.where((d) => d != freeFireInvisibleSpace).toList();

    final baseTemplates = _templates.where((t) {
      if (strictLimit && t.extendedOnly) return false;
      if (!useInvisibleSpace && t.usesSpace) return false;
      return true;
    }).toList();

    final matchingTemplates =
        baseTemplates.where((t) => t.matches(style)).toList();
    final extraMega = megaDecorative
        ? [
            for (final (l, r) in MegaDecorativeCatalog.megaWraps)
              _FfTemplate(l, '', r),
            for (final a in MegaDecorativeCatalog.megaArrows.take(18))
              _FfTemplate(a, '', a),
          ]
        : const <_FfTemplate>[];
    final templatePool = matchingTemplates.isNotEmpty
        ? [...matchingTemplates, ...extraMega]
        : [...baseTemplates, ...extraMega];

    final effectiveStyle =
        (strictLimit && letterStyle == FreeFireLetterStyle.mono)
            ? FreeFireLetterStyle.smallCaps
            : letterStyle;

    // Shuffle template order once per batch so every call opens with bold,
    // high-impact variety instead of repeating the same plain wraps.
    final shuffled = [...templatePool]..shuffle(rng);

    var attempts = 0;
    while (designs.length < target && attempts < target * 120) {
      attempts++;
      final words = cleaned.split(' ');
      final divider = _pick(dividerChoices, rng);

      final FreeFireLetterStyle chosenLetter;
      if (effectiveStyle != FreeFireLetterStyle.auto) {
        chosenLetter = effectiveStyle;
      } else if (!strictLimit && rng.nextDouble() < 0.14) {
        chosenLetter = FreeFireLetterStyle.mono;
      } else if (!strictLimit && rng.nextDouble() < 0.14) {
        chosenLetter = FreeFireLetterStyle.strike;
      } else if (useInvisibleSpace &&
          words.length == 1 &&
          freeFireSlotCount(cleaned) <= (strictLimit ? 5 : 9) &&
          rng.nextDouble() < 0.18) {
        chosenLetter = FreeFireLetterStyle.spaced;
      } else {
        chosenLetter = FreeFireLetterStyle.auto;
      }

      final styledWords = [
        for (final w in words)
          _styleWord(
            w,
            chosenLetter,
            useInvisibleSpace,
            strictLimit,
            advancedUnicode,
            rng,
          ),
      ];
      final core = styledWords.join(divider);
      final coreSlots = freeFireSlotCount(core);

      final _FfTemplate tpl;
      if (strictLimit) {
        final fitting = [
          for (final t in shuffled)
            if (coreSlots +
                    freeFireSlotCount(t.left) +
                    freeFireSlotCount(t.midBadge) +
                    freeFireSlotCount(t.right) <=
                freeFireMaxSlots)
              t,
        ];
        if (fitting.isNotEmpty) {
          // Prefer richer ornate combos when budget allows.
          final rich = [
            for (final t in fitting)
              if (t.left.isNotEmpty || t.midBadge.isNotEmpty || t.right.isNotEmpty)
                t,
          ];
          final pickFrom = rich.isNotEmpty ? rich : fitting;
          tpl = pickFrom[(attempts - 1 + rng.nextInt(pickFrom.length)) %
              pickFrom.length];
        } else {
          tpl = const _FfTemplate('', '', '');
        }
      } else {
        tpl = shuffled[(attempts - 1) % shuffled.length];
      }

      final candidate = '${tpl.left}$core${tpl.midBadge}${tpl.right}';
      final slots = freeFireSlotCount(candidate);

      if (candidate.contains(' ')) continue;
      if (strictLimit && coreSlots <= freeFireMaxSlots && slots > freeFireMaxSlots) {
        continue;
      }
      if (!seen.add(candidate)) continue;

      final fits = slots <= freeFireMaxSlots;
      final usesNonBmp = candidate.runes.any((r) => r > 0xFFFF);
      designs.add(
        GeneratedDesign(
          text: candidate,
          themeId: 'gaming',
          fontIds: [chosenLetter.name],
          markCodePoints: const [],
          warnings: [
            CompatibilityWarning(
              fits ? WarningLevel.info : WarningLevel.caution,
              fits
                  ? '$slots/$freeFireMaxSlots Free Fire slots · '
                      '${usesNonBmp ? "includes 2-slot symbol" : "BMP-safe symbols"}.'
                  : '$slots/$freeFireMaxSlots slots — extended bio/clan style.',
            ),
            const CompatibilityWarning(
              WarningLevel.info,
              'Uses U+3164 invisible space instead of normal spaces. '
              'Exact acceptance varies by Free Fire server/region.',
            ),
          ],
        ),
      );
    }

    if (designs.length < target && notes.isEmpty) {
      notes.add(
        'Generated ${designs.length} unique Free Fire nicknames'
        '${strictLimit ? " within $freeFireMaxSlots slots" : ""}.',
      );
    }
    return DesignBatch(designs: designs, requested: target, notes: notes);
  }

  static T _pick<T>(List<T> items, Random rng) =>
      items[rng.nextInt(items.length)];
}
