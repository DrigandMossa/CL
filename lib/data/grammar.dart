/// Grammar lessons: short explanations followed by checks.
library;

import '../models/exercise.dart';

List<Exercise> grammarSyllabaryBasics() => const [
  InfoCard(
    title: 'One symbol, one syllable',
    big: 'ᏣᎳᎩ',
    subtitle: 'tsa-la-gi',
    body:
        'Sequoyah created the syllabary around 1821. Unlike an alphabet, each symbol '
        'is a whole syllable: a consonant plus a vowel. ᏣᎳᎩ is three symbols, '
        'Ꮳ tsa + Ꮃ la + Ꭹ gi.',
  ),
  InfoCard(
    title: 'Six vowels',
    big: 'Ꭰ Ꭱ Ꭲ Ꭳ Ꭴ Ꭵ',
    subtitle: 'a  e  i  o  u  v',
    body:
        'Cherokee has six vowels. The sixth, written "v", is a nasal "uh" sound, '
        'like the "u" in "but" said through the nose.',
  ),
  Choice(
    prompt: 'How many syllables are in ᎣᏏᏲ (hello)?',
    big: 'ᎣᏏᏲ',
    options: ['2', '3', '5'],
    correct: 1,
    note: 'Ꭳ o + Ꮟ si + Ᏺ yo: three symbols, three syllables.',
  ),
  InfoCard(
    title: 'Ꮝ is special',
    big: 'Ꮝ',
    subtitle: 's',
    body:
        'Ꮝ is the only symbol with no vowel. It is a lone "s" that clusters with the '
        'next syllable, as in ᎣᏍᏓ (o-s-da, "good") and ᎯᏍᎩ (hi-s-gi, "five").',
  ),
  Choice(
    prompt: 'Which symbol is the nasal vowel "v"?',
    options: ['Ꭰ', 'Ꭵ', 'Ꭴ', 'Ꭲ'],
    correct: 1,
    cherokeeOptions: true,
  ),
  InfoCard(
    title: 'What isn\'t written',
    big: 'Ꭰ',
    body:
        'Cherokee uses tone and vowel length to tell words apart, but the syllabary '
        'does not mark them. Fluent readers know the word from context. Listening to '
        'speakers is the best way to learn the real sounds.',
  ),
];

List<Exercise> grammarPronouns() => const [
  InfoCard(
    title: 'Verbs carry the person',
    big: 'ᏥᏬᏂᎭ',
    subtitle: 'tsiwoniha: I am speaking',
    body:
        'A Cherokee verb begins with a prefix that tells you who is doing the action. '
        'A whole English sentence can be a single Cherokee word.',
  ),
  InfoCard(
    title: 'I, you, he or she',
    big: 'ᏥᏬᏂᎭ\nᎭᏬᏂᎭ\nᎦᏬᏂᎭ',
    subtitle: 'tsi-  I    ·    ha-  you    ·    ga-  he/she',
    body:
        'ᏥᏬᏂᎭ tsiwoniha: I am speaking\nᎭᏬᏂᎭ hawoniha: you are speaking\n'
        'ᎦᏬᏂᎭ gawoniha: he or she is speaking',
  ),
  Choice(
    prompt: 'Which word means "you are speaking"?',
    options: ['ᏥᏬᏂᎭ', 'ᎭᏬᏂᎭ', 'ᎦᏬᏂᎭ'],
    correct: 1,
    cherokeeOptions: true,
    note: 'The prefix Ꭽ- (ha-) marks "you" (one person).',
  ),
  Choice(
    prompt: 'What does ᎦᏬᏂᎭ mean?',
    big: 'ᎦᏬᏂᎭ',
    options: ['I am speaking', 'you are speaking', 'he or she is speaking'],
    correct: 2,
  ),
  Choice(prompt: 'Which prefix means "I" in ᏥᏬᏂᎭ?', big: 'ᏥᏬᏂᎭ', options: ['Ꮵ tsi-', 'Ꮼ wo-', 'Ꭽ ha-'], correct: 0),
];

List<Exercise> grammarPossession() => const [
  InfoCard(
    title: 'My, your, his or her',
    big: 'ᎠᎩᏥ',
    subtitle: 'agitsi: my mother',
    body:
        'Body parts and family members are almost always said with an owner. '
        'The owner is a prefix on the noun.',
  ),
  InfoCard(
    title: 'Mother',
    big: 'ᎠᎩᏥ\nᏣᏥ\nᎤᏥ',
    subtitle: 'agi-  my   ·   tsa-  your   ·   u-  his/her',
    body: 'ᎠᎩᏥ agitsi: my mother\nᏣᏥ tsatsi: your mother\nᎤᏥ utsi: his or her mother',
  ),
  Choice(prompt: 'How do you say "your mother"?', options: ['ᎠᎩᏥ', 'ᏣᏥ', 'ᎤᏥ'], correct: 1, cherokeeOptions: true),
  Choice(
    prompt: 'What does ᎤᏥ mean?',
    big: 'ᎤᏥ',
    options: ['my mother', 'your mother', 'his or her mother'],
    correct: 2,
  ),
];

List<Exercise> grammarPlurals() => const [
  InfoCard(
    title: 'Plurals for people',
    big: 'ᎠᏂᏣᎳᎩ',
    subtitle: 'anitsalagi: Cherokee people',
    body:
        'Adding the prefix ᎠᏂ- (ani-) to a word for a person makes it plural. '
        'ᏣᎳᎩ (tsalagi) is "Cherokee"; ᎠᏂᏣᎳᎩ (anitsalagi) is "Cherokee people". '
        'Many other nouns use a different plural prefix, Ꮣ- or Ꮧ- (da- or di-).',
  ),
  Choice(
    prompt: 'Which prefix makes "Cherokee" into "Cherokee people"?',
    big: 'ᏣᎳᎩ → ᎠᏂᏣᎳᎩ',
    options: ['ᎠᏂ ani-', 'ᎠᎩ agi-', 'ᏥᏍ tsis-'],
    correct: 0,
  ),
  InfoCard(
    title: 'Asking questions',
    big: 'ᏙᎯᏧ',
    subtitle: 'dohi + -tsu',
    body:
        'Yes/no questions are often marked by an ending on the word being asked '
        'about, such as -Ꮷ (-tsu) or -Ꮝ (-s). ᏙᎯ (dohi) means "at peace"; '
        'ᏙᎯᏧ (dohitsu) asks "are you at peace?", the way to ask "how are you?".',
  ),
  Choice(
    prompt: 'What turns ᏙᎯ into a question?',
    big: 'ᏙᎯ → ᏙᎯᏧ',
    options: ['the ending Ꮷ -tsu', 'the prefix ᎠᏂ ani-', 'the word ᎥᎥ yes'],
    correct: 0,
  ),
];
