/// The Cherokee syllabary (ᏣᎳᎩ ᎦᏬᏂᎯᏍᏗ), created by Sequoyah (ᏍᏏᏉᏯ) around 1821.
///
/// The 85 characters of the modern syllabary occupy Unicode U+13A0 to U+13F4.
/// Each character stands for a whole syllable (or, for Ꮝ, the lone sound "s").
library;

class Syllable {
  const Syllable(this.glyph, this.roman);

  /// The syllabary character, e.g. Ꭰ.
  final String glyph;

  /// The standard romanization, e.g. "a", "ga", "tsi".
  final String roman;

  /// The vowel this syllable ends in (a, e, i, o, u, v), or '' for Ꮝ.
  String get vowel {
    final last = roman.substring(roman.length - 1);
    return 'aeiouv'.contains(last) ? last : '';
  }

  /// The English letter (or digit) this character resembles, if any.
  String? get lookalike => lookalikes[glyph];

  bool get looksEnglish => lookalikes.containsKey(glyph);

  /// A short English-speaker friendly hint for how this syllable sounds.
  String get soundHint {
    final special = specialHints[roman];
    if (special != null) return special;
    final v = vowel;
    final cons = v.isEmpty ? roman : roman.substring(0, roman.length - 1);
    final c = consonantHints[cons];
    final vh = vowelHints[v];
    if (cons.isEmpty) return vh!;
    return '${c ?? cons} + $vh';
  }
}

const specialHints = <String, String>{
  's': '"s" on its own, as in "yes". It joins other syllables, as in ᎣᏍᏓ (o-s-da, "good").',
  'nah': '"nah", an "n" + "a" closed with a breathy "h"',
  'hna': '"hna", a breathy "n" + "a"',
  'ka': '"ka", a crisp "k" with a puff of air + "a" as in "father"',
  'ta': '"ta", a crisp "t" with a puff of air + "a" as in "father"',
  'te': '"te", a crisp "t" + "e" as in "they"',
  'ti': '"ti", a crisp "t" + "i" as in "machine"',
  'dla': '"dla", a "d" released into an "l" + "a" as in "father"',
  'tla': '"tla", a "t" released into an "l" + "a" as in "father"',
};

const vowelHints = <String, String>{
  'a': '"a" as in "father"',
  'e': '"e" as in "they" (or a short "e" as in "met")',
  'i': '"i" as in "machine" (or a short "i" as in "pit")',
  'o': '"o" as in "note" (or "aw" as in "law")',
  'u': '"u" as in "rule" (or "oo" as in "book")',
  'v': 'a nasal "uh", like "u" in "but" said through the nose',
};

const consonantHints = <String, String>{
  'g': '"g" (often sounds between "g" and "k")',
  'k': '"k", a crisp k with a puff of air',
  'h': '"h" as in "hat"',
  'hn': '"hn", a breathy "n"',
  'l': '"l" as in "lake"',
  'm': '"m" as in "moon"',
  'n': '"n" as in "now"',
  'na': '"n"',
  'qu': '"kw" as in "queen" (often written "gw")',
  's': '"s" as in "sun"',
  'd': '"d" (often sounds between "d" and "t")',
  't': '"t", a crisp t with a puff of air',
  'dl': '"dl", a "d" released into an "l"',
  'tl': '"tl", a "t" released into an "l"',
  'ts': '"ts" or "j" (varies by community: "ch", "j", or "ts")',
  'w': '"w" as in "water"',
  'y': '"y" as in "yes"',
};

/// Characters that look like English letters or digits. They do NOT sound
/// like the English letter: Ꭰ looks like D but says "a".
const lookalikes = <String, String>{
  'Ꭰ': 'D', 'Ꭱ': 'R', 'Ꭲ': 'T', 'Ꭵ': 'i', 'Ꭹ': 'y', 'Ꭺ': 'A', 'Ꭻ': 'J', 'Ꭼ': 'E', //
  'Ꮃ': 'W', 'Ꮇ': 'M', 'Ꮋ': 'H', 'Ꮍ': 'y', 'Ꮐ': 'G', 'Ꮒ': 'h', 'Ꮓ': 'Z', 'Ꮖ': 'I',
  'Ꮞ': '4', 'Ꮟ': 'b', 'Ꮢ': 'R', 'Ꮤ': 'W', 'Ꮩ': 'V', 'Ꮪ': 'S', 'Ꮮ': 'L', 'Ꮯ': 'C',
  'Ꮲ': 'P', 'Ꮶ': 'K', 'Ꮷ': 'd', 'Ꮽ': '9', 'Ꮾ': '6', 'Ᏼ': 'B',
};

/// Ways to group the syllabary for browsing and practice.
enum LetterGroup {
  all('All'),
  lookalike('Look like English'),
  unique('Uniquely Cherokee');

  const LetterGroup(this.label);
  final String label;

  List<Syllable> get letters => switch (this) {
    LetterGroup.all => syllabary,
    LetterGroup.lookalike => syllabary.where((s) => s.looksEnglish).toList(),
    LetterGroup.unique => syllabary.where((s) => !s.looksEnglish).toList(),
  };

  String get description => switch (this) {
    LetterGroup.all => 'The full syllabary, one symbol for each syllable.',
    LetterGroup.lookalike =>
      'These look like English letters but sound completely different. '
          'Ꭰ looks like D but says "a". Learn them as new symbols!',
    LetterGroup.unique => 'Shapes found only in the Cherokee syllabary.',
  };
}

/// Romanizations in Unicode order, U+13A0 .. U+13F4.
const _romanInUnicodeOrder = <String>[
  'a', 'e', 'i', 'o', 'u', 'v', //
  'ga', 'ka', 'ge', 'gi', 'go', 'gu', 'gv',
  'ha', 'he', 'hi', 'ho', 'hu', 'hv',
  'la', 'le', 'li', 'lo', 'lu', 'lv',
  'ma', 'me', 'mi', 'mo', 'mu',
  'na', 'hna', 'nah', 'ne', 'ni', 'no', 'nu', 'nv',
  'qua', 'que', 'qui', 'quo', 'quu', 'quv',
  'sa', 's', 'se', 'si', 'so', 'su', 'sv',
  'da', 'ta', 'de', 'te', 'di', 'ti', 'do', 'du', 'dv',
  'dla', 'tla', 'tle', 'tli', 'tlo', 'tlu', 'tlv',
  'tsa', 'tse', 'tsi', 'tso', 'tsu', 'tsv',
  'wa', 'we', 'wi', 'wo', 'wu', 'wv',
  'ya', 'ye', 'yi', 'yo', 'yu', 'yv',
];

/// All 85 syllables in Unicode order.
final List<Syllable> syllabary = [
  for (var i = 0; i < _romanInUnicodeOrder.length; i++)
    Syllable(String.fromCharCode(0x13A0 + i), _romanInUnicodeOrder[i]),
];

final Map<String, Syllable> byGlyph = {for (final s in syllabary) s.glyph: s};
final Map<String, Syllable> byRoman = {for (final s in syllabary) s.roman: s};

/// One row of the traditional syllabary chart.
class SyllabaryRow {
  const SyllabaryRow(this.name, this.cells, [this.extras = const []]);

  /// Display name, e.g. "G / K".
  final String name;

  /// Six romanizations for the a, e, i, o, u, v columns ('' where none exists).
  final List<String> cells;

  /// Extra syllables that belong to this row but don't fit the six columns.
  final List<String> extras;

  List<Syllable> get all => [
    for (final r in [...cells, ...extras])
      if (r.isNotEmpty) byRoman[r]!,
  ];
}

const syllabaryRows = <SyllabaryRow>[
  SyllabaryRow('Vowels', ['a', 'e', 'i', 'o', 'u', 'v']),
  SyllabaryRow('G / K', ['ga', 'ge', 'gi', 'go', 'gu', 'gv'], ['ka']),
  SyllabaryRow('H', ['ha', 'he', 'hi', 'ho', 'hu', 'hv']),
  SyllabaryRow('L', ['la', 'le', 'li', 'lo', 'lu', 'lv']),
  SyllabaryRow('M', ['ma', 'me', 'mi', 'mo', 'mu', '']),
  SyllabaryRow('N', ['na', 'ne', 'ni', 'no', 'nu', 'nv'], ['hna', 'nah']),
  SyllabaryRow('Qu (Gw)', ['qua', 'que', 'qui', 'quo', 'quu', 'quv']),
  SyllabaryRow('S', ['sa', 'se', 'si', 'so', 'su', 'sv'], ['s']),
  SyllabaryRow('D / T', ['da', 'de', 'di', 'do', 'du', 'dv'], ['ta', 'te', 'ti']),
  SyllabaryRow('Dl / Tl', ['dla', 'tle', 'tli', 'tlo', 'tlu', 'tlv'], ['tla']),
  SyllabaryRow('Ts (J)', ['tsa', 'tse', 'tsi', 'tso', 'tsu', 'tsv']),
  SyllabaryRow('W', ['wa', 'we', 'wi', 'wo', 'wu', 'wv']),
  SyllabaryRow('Y', ['ya', 'ye', 'yi', 'yo', 'yu', 'yv']),
];

/// Romanize any Cherokee text syllable by syllable, e.g. ᎣᏏᏲ -> o-si-yo.
String romanizeSyllables(String text) {
  final words = text.split(' ');
  return words
      .map((w) => w.runes.map((r) => byGlyph[String.fromCharCode(r)]?.roman ?? String.fromCharCode(r)).join('-'))
      .join(' ');
}
