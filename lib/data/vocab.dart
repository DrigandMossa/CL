/// Vocabulary used in the course.
///
/// Spellings follow common Cherokee Nation / EBCI teaching materials.
/// Cherokee has dialect variation (Oklahoma / Overhill and North Carolina /
/// Kituwah), and tone and vowel length are not written in the syllabary.
/// Every entry should be reviewed by a first-language speaker before release.
library;

class Word {
  const Word(this.cherokee, this.roman, this.english, {this.note});

  /// Syllabary spelling.
  final String cherokee;

  /// Common romanized spelling as taught in classes.
  final String roman;

  /// English meaning.
  final String english;

  /// Optional usage note.
  final String? note;

  /// One tile per syllable (only meaningful for single words).
  List<String> get syllables => cherokee.runes.map(String.fromCharCode).toList();

  bool get isPhrase => cherokee.contains(' ');
}

const greetings = <Word>[
  Word('ᎣᏏᏲ', 'osiyo', 'hello', note: 'The everyday greeting.'),
  Word('ᏙᎯᏧ', 'dohitsu', 'how are you?', note: 'Literally "are you at peace?". The -tsu ending marks a question.'),
  Word('ᎣᏏᏊ', 'osigwu', "I'm fine", note: 'A common answer to ᏙᎯᏧ.'),
  Word('ᏂᎯᎾ', 'nihina', 'and you?', note: 'ᏂᎯ (nihi) means "you"; said back after answering ᏙᎯᏧ.'),
  Word('ᏩᏙ', 'wado', 'thank you'),
  Word('ᎥᎥ', 'vv', 'yes'),
  Word('ᎥᏝ', 'vtla', 'no'),
  Word(
    'ᏙᎾᏓᎪᎲᎢ',
    'donadagohvi',
    'until we meet again',
    note: 'Cherokee has no word for "goodbye"; you say "we will see each other again".',
  ),
];

const numbers = <Word>[
  Word('ᏌᏊ', 'sagwu', 'one'),
  Word('ᏔᎵ', 'tali', 'two'),
  Word('ᏦᎢ', 'tsoi', 'three'),
  Word('ᏅᎩ', 'nvgi', 'four'),
  Word('ᎯᏍᎩ', 'hisgi', 'five'),
  Word('ᏑᏓᎵ', 'sudali', 'six'),
  Word('ᎦᎵᏉᎩ', 'galigwogi', 'seven'),
  Word('ᏧᏁᎳ', 'tsunela', 'eight'),
  Word('ᏐᏁᎳ', 'sonela', 'nine'),
  Word('ᏍᎪᎯ', 'sgohi', 'ten'),
];

const people = <Word>[
  Word('ᎠᏍᎦᏯ', 'asgaya', 'man'),
  Word('ᎠᎨᏴ', 'ageyv', 'woman'),
  Word('ᎠᏧᏣ', 'atsutsa', 'boy'),
  Word('ᎠᎨᏳᏣ', 'ageyutsa', 'girl'),
  Word('ᎡᏥ', 'etsi', 'mother', note: 'Also used when speaking to your mother.'),
  Word('ᎡᏙᏓ', 'edoda', 'father'),
  Word('ᎡᎵᏏ', 'elisi', 'grandmother'),
  Word('ᏣᎳᎩ', 'tsalagi', 'Cherokee'),
  Word('ᎠᏂᏣᎳᎩ', 'anitsalagi', 'Cherokee people', note: 'ᎠᏂ- (ani-) makes a plural for people.'),
];

const animals = <Word>[
  Word('ᏪᏌ', 'wesa', 'cat'),
  Word('ᎩᏟ', 'gitli', 'dog'),
  Word('ᏥᏍᏆ', 'tsisgwa', 'bird'),
  Word('ᎠᏣᏗ', 'atsadi', 'fish'),
  Word('ᏲᎾ', 'yona', 'bear'),
  Word('ᏩᎭᏯ', 'wahaya', 'wolf'),
  Word('ᎠᏫ', 'awi', 'deer'),
  Word('ᏥᏍᏚ', 'tsisdu', 'rabbit'),
  Word('ᏓᎦᏏ', 'dagasi', 'turtle'),
  Word('ᏐᏈᎵ', 'sogwili', 'horse'),
];

const colors = <Word>[
  Word('ᎩᎦᎨ', 'gigage', 'red'),
  Word('ᏌᎪᏂᎨ', 'sagonige', 'blue'),
  Word('ᏓᎶᏂᎨ', 'dalonige', 'yellow'),
  Word('ᎤᏁᎦ', 'unega', 'white'),
  Word('ᎬᎿᎨ', 'gvhnage', 'black'),
  Word('ᎢᏤᎢᏳᏍᏗ', 'itseiyusdi', 'green', note: 'Literally "like new", as in new growth.'),
];

const nature = <Word>[
  Word('ᎠᎹ', 'ama', 'water'),
  Word('ᎠᏥᎸ', 'atsilv', 'fire'),
  Word('ᏅᏯ', 'nvya', 'rock, stone'),
  Word('ᏅᏙ', 'nvdo', 'sun, moon', note: 'ᏅᏙ means sun or moon; context (day or night) makes it clear.'),
  Word('ᎡᎶᎯ', 'elohi', 'earth'),
  Word('ᏡᎬ', 'tlugv', 'tree'),
  Word('ᎠᎦᏍᎬ', 'agasgv', "it's raining"),
  Word('ᏎᎷ', 'selu', 'corn'),
  Word('ᎦᏚ', 'gadu', 'bread'),
  Word('ᏚᏯ', 'tuya', 'beans'),
];

const questionWords = <Word>[Word('ᎦᏙ', 'gado', 'what?'), Word('ᎭᏢ', 'hatlv', 'where?'), Word('ᎦᎪ', 'gago', 'who?')];

const allWords = [...greetings, ...numbers, ...people, ...animals, ...colors, ...nature, ...questionWords];
