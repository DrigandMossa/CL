import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/exercise.dart';
import 'audio_manifest.dart';
import 'grammar.dart';
import 'syllabary.dart';
import 'vocab.dart';

enum LessonKind { syllables, vocab, grammar }

class Lesson {
  const Lesson.syllables(this.id, this.title, this.rows)
    : kind = LessonKind.syllables,
      words = const [],
      grammar = null;
  const Lesson.vocab(this.id, this.title, this.words) : kind = LessonKind.vocab, rows = const [], grammar = null;
  const Lesson.grammar(this.id, this.title, this.grammar)
    : kind = LessonKind.grammar,
      rows = const [],
      words = const [];

  final String id;
  final String title;
  final LessonKind kind;
  final List<int> rows; // indexes into syllabaryRows
  final List<Word> words;
  final List<Exercise> Function()? grammar;

  List<Syllable> get syllables => [for (final r in rows) ...syllabaryRows[r].all];

  IconData get icon => switch (kind) {
    LessonKind.syllables => Icons.edit_note,
    LessonKind.vocab => Icons.chat_bubble_outline,
    LessonKind.grammar => Icons.menu_book_outlined,
  };
}

class Unit {
  const Unit(this.title, this.description, this.color, this.lessons);
  final String title;
  final String description;
  final Color color;
  final List<Lesson> lessons;
}

final course = <Unit>[
  Unit('The Syllabary I', 'Vowels and your first consonant rows', const Color(0xFFB5482B), [
    const Lesson.grammar('g-basics', 'How the syllabary works', grammarSyllabaryBasics),
    const Lesson.syllables('s-vowels', 'Vowels  Ꭰ Ꭱ Ꭲ', [0]),
    const Lesson.syllables('s-g', 'G / K  Ꭶ Ꭸ Ꭹ', [1]),
    const Lesson.syllables('s-h', 'H  Ꭽ Ꭾ Ꭿ', [2]),
    const Lesson.syllables('s-l', 'L  Ꮃ Ꮄ Ꮅ', [3]),
  ]),
  Unit('First Words', 'Greetings and saying thank you', const Color(0xFF1F8A88), [
    Lesson.vocab('v-greet1', 'Hello & thank you', greetings.sublist(0, 4)),
    Lesson.vocab('v-greet2', 'Yes, no, see you', greetings.sublist(4)),
  ]),
  Unit('The Syllabary II', 'M, N, Qu and S rows', const Color(0xFF7A5C2E), [
    const Lesson.syllables('s-m', 'M  Ꮉ Ꮊ Ꮋ', [4]),
    const Lesson.syllables('s-n', 'N  Ꮎ Ꮑ Ꮒ', [5]),
    const Lesson.syllables('s-qu', 'Qu  Ꮖ Ꮗ Ꮘ', [6]),
    const Lesson.syllables('s-s', 'S  Ꮜ Ꮞ Ꮟ', [7]),
  ]),
  Unit('Counting', 'Numbers one to ten', const Color(0xFF3D6B4F), [
    Lesson.vocab('v-num1', 'One to five', numbers.sublist(0, 5)),
    Lesson.vocab('v-num2', 'Six to ten', numbers.sublist(5)),
  ]),
  Unit('The Syllabary III', 'D/T, Dl/Tl, Ts, W and Y rows', const Color(0xFF8C3B5E), [
    const Lesson.syllables('s-d', 'D / T  Ꮣ Ꮥ Ꮧ', [8]),
    const Lesson.syllables('s-dl', 'Dl / Tl  Ꮬ Ꮮ Ꮯ', [9]),
    const Lesson.syllables('s-ts', 'Ts  Ꮳ Ꮴ Ꮵ', [10]),
    const Lesson.syllables('s-w', 'W  Ꮹ Ꮺ Ꮻ', [11]),
    const Lesson.syllables('s-y', 'Y  Ꮿ Ᏸ Ᏹ', [12]),
  ]),
  Unit('People & Family', 'Who\'s who, and saying "my"', const Color(0xFFB5482B), [
    Lesson.vocab('v-people', 'People', people.sublist(0, 4)),
    Lesson.vocab('v-family', 'Family', people.sublist(4)),
    const Lesson.grammar('g-poss', 'My, your, his or her', grammarPossession),
  ]),
  Unit('Speaking', 'How verbs work', const Color(0xFF1F8A88), [
    const Lesson.grammar('g-pron', 'I, you, he or she', grammarPronouns),
    const Lesson.grammar('g-plural', 'Plurals and questions', grammarPlurals),
    Lesson.vocab('v-quest', 'Question words', questionWords),
  ]),
  Unit('Animals', 'Creatures of the woods and home', const Color(0xFF7A5C2E), [
    Lesson.vocab('v-anim1', 'At home', animals.sublist(0, 5)),
    Lesson.vocab('v-anim2', 'In the woods', animals.sublist(5)),
  ]),
  Unit('Colors & Nature', 'The world around you', const Color(0xFF3D6B4F), [
    Lesson.vocab('v-color', 'Colors', colors),
    Lesson.vocab('v-nature', 'Nature', nature.sublist(0, 7)),
    Lesson.vocab('v-food', 'Food', nature.sublist(7)),
  ]),
];

final List<Lesson> allLessons = [for (final u in course) ...u.lessons];

/// Every syllable taught up to and including [lesson] (used for distractors).
List<Syllable> learnedThrough(Lesson lesson) {
  final out = <Syllable>[];
  for (final l in allLessons) {
    out.addAll(l.syllables);
    if (l.id == lesson.id) break;
  }
  return out;
}

/// Builds the steps for a lesson. Randomized each time.
List<Exercise> buildLesson(Lesson lesson, {Random? random}) {
  final rnd = random ?? Random();
  switch (lesson.kind) {
    case LessonKind.grammar:
      return lesson.grammar!();
    case LessonKind.syllables:
      return _syllableLesson(lesson.syllables, learnedThrough(lesson), rnd);
    case LessonKind.vocab:
      return _vocabLesson(lesson.words, rnd);
  }
}

List<T> _pick<T>(List<T> pool, int n, Random rnd, {required T include}) {
  final others = pool.where((e) => e != include).toList()..shuffle(rnd);
  return ([include, ...others.take(n - 1)])..shuffle(rnd);
}

Choice glyphToSound(Syllable s, List<Syllable> pool, Random rnd) {
  final opts = _pick(pool, 4, rnd, include: s);
  return Choice(
    prompt: 'What sound does this make?',
    big: s.glyph,
    options: [for (final o in opts) o.roman],
    correct: opts.indexOf(s),
    note: s.soundHint,
  );
}

Choice soundToGlyph(Syllable s, List<Syllable> pool, Random rnd) {
  final opts = _pick(pool, 4, rnd, include: s);
  return Choice(
    prompt: 'Which symbol says "${s.roman}"?',
    big: s.roman,
    bigIsCherokee: false,
    options: [for (final o in opts) o.glyph],
    correct: opts.indexOf(s),
    cherokeeOptions: true,
  );
}

List<Exercise> _syllableLesson(List<Syllable> fresh, List<Syllable> learned, Random rnd) {
  // Distractors favour this lesson's syllables, plus a few older ones.
  final pool = {...fresh, ...(learned.toList()..shuffle(rnd)).take(6)}.toList();
  final out = <Exercise>[];
  for (var i = 0; i < fresh.length; i++) {
    final s = fresh[i];
    out.add(
      InfoCard(
        title: 'New symbol',
        big: s.glyph,
        subtitle: s.roman,
        body: s.looksEnglish
            ? '${s.soundHint}\n\nCareful: it looks like the English "${s.lookalike}", but it says "${s.roman}".'
            : s.soundHint,
        isNew: true,
      ),
    );
    if (i < 2) out.add(TraceTask(glyph: s.glyph, roman: s.roman));
    if (i >= 1) {
      out.add(rnd.nextBool() ? glyphToSound(fresh[i - 1], pool, rnd) : soundToGlyph(fresh[i - 1], pool, rnd));
    }
  }
  final shuffled = fresh.toList()..shuffle(rnd);
  out.add(MatchPairs(pairs: [for (final s in shuffled.take(4)) (s.glyph, s.roman)]));
  for (final s in shuffled.take(4)) {
    out.add(rnd.nextBool() ? glyphToSound(s, pool, rnd) : soundToGlyph(s, pool, rnd));
  }
  final listenSay = fresh.toList()..shuffle(rnd);
  for (final s in listenSay.take(2)) {
    out.add(listenToGlyph(s, pool, rnd));
  }
  out.add(SpeakTask(text: listenSay.last.glyph, roman: listenSay.last.roman));
  out.add(TraceTask(glyph: shuffled.last.glyph, roman: shuffled.last.roman));
  return out;
}

/// "Which symbol do you hear?"
Choice listenToGlyph(Syllable s, List<Syllable> pool, Random rnd) {
  final opts = _pick(pool, 4, rnd, include: s);
  return Choice(
    prompt: 'Which symbol do you hear?',
    listen: s.glyph,
    options: [for (final o in opts) o.glyph],
    correct: opts.indexOf(s),
    cherokeeOptions: true,
    note: '${s.glyph} says "${s.roman}".',
  );
}

/// "What does the word you hear mean?"
Choice listenToMeaning(Word w, List<Word> pool, Random rnd) {
  final opts = _pick(pool, min(4, pool.length), rnd, include: w);
  return Choice(
    prompt: 'What do you hear?',
    listen: w.cherokee,
    options: [for (final o in opts) o.english],
    correct: opts.indexOf(w),
    note: '${w.cherokee} (${w.roman}) means "${w.english}".',
  );
}

Choice wordToMeaning(Word w, List<Word> pool, Random rnd) {
  final opts = _pick(pool, min(4, pool.length), rnd, include: w);
  return Choice(
    prompt: 'What does this mean?',
    big: w.cherokee,
    options: [for (final o in opts) o.english],
    correct: opts.indexOf(w),
    note: '${w.cherokee} (${w.roman}) means "${w.english}".',
  );
}

Choice meaningToWord(Word w, List<Word> pool, Random rnd) {
  final opts = _pick(pool, min(4, pool.length), rnd, include: w);
  return Choice(
    prompt: 'How do you say "${w.english}"?',
    options: [for (final o in opts) o.cherokee],
    correct: opts.indexOf(w),
    cherokeeOptions: true,
    note: '"${w.english}" is ${w.cherokee} (${w.roman}).',
  );
}

BuildWord buildWord(Word w, Random rnd) {
  final extra = (syllabary.toList()..shuffle(rnd)).where((s) => !w.syllables.contains(s.glyph)).take(2);
  return BuildWord(
    english: w.english,
    roman: w.roman,
    answer: w.syllables,
    tiles: [...w.syllables, ...extra.map((s) => s.glyph)]..shuffle(rnd),
  );
}

List<Exercise> _vocabLesson(List<Word> words, Random rnd) {
  // Wider pool for distractors, from the same theme where possible.
  final theme = allWords.where((w) => !words.contains(w)).toList()..shuffle(rnd);
  final pool = [...words, ...theme.take(3)];
  final out = <Exercise>[];
  for (var i = 0; i < words.length; i++) {
    final w = words[i];
    out.add(
      InfoCard(
        title: 'New word',
        big: w.cherokee,
        subtitle: '${w.roman}  ·  ${romanizeSyllables(w.cherokee)}',
        body: '"${w.english}"${w.note != null ? '\n\n${w.note}' : ''}',
        isNew: true,
      ),
    );
    out.add(wordToMeaning(w, pool, rnd));
    if (i >= 1) out.add(meaningToWord(words[i - 1], pool, rnd));
  }
  final shuffled = words.toList()..shuffle(rnd);
  out.add(MatchPairs(pairs: [for (final w in shuffled.take(4)) (w.cherokee, w.english)]));
  for (final w in shuffled.where((w) => !w.isPhrase).take(2)) {
    out.add(buildWord(w, rnd));
  }
  for (final w in shuffled.take(2)) {
    out.add(listenToMeaning(w, pool, rnd));
  }
  for (final w in shuffled.reversed.take(2)) {
    out.add(SpeakTask(text: w.cherokee, roman: w.roman, english: w.english));
  }
  out.add(meaningToWord(shuffled.last, pool, rnd));
  return out;
}

/// A quick mixed review of everything learned so far.
List<Exercise> buildReview(Set<String> completedIds, {Random? random}) {
  final rnd = random ?? Random();
  final syl = <Syllable>[];
  final words = <Word>[];
  for (final l in allLessons) {
    if (!completedIds.contains(l.id)) continue;
    syl.addAll(l.syllables);
    words.addAll(l.words);
  }
  if (syl.isEmpty) syl.addAll(syllabaryRows[0].all);
  final out = <Exercise>[];
  final s = syl.toList()..shuffle(rnd);
  for (final x in s.take(5)) {
    out.add(switch (rnd.nextInt(3)) {
      0 => glyphToSound(x, syl, rnd),
      1 => soundToGlyph(x, syl, rnd),
      _ => listenToGlyph(x, syl, rnd),
    });
  }
  if (words.length >= 4) {
    final w = words.toList()..shuffle(rnd);
    for (final x in w.take(4)) {
      out.add(rnd.nextBool() ? wordToMeaning(x, words, rnd) : meaningToWord(x, words, rnd));
    }
    final single = w.where((x) => !x.isPhrase).toList();
    if (single.isNotEmpty) out.add(buildWord(single.first, rnd));
  }
  out.add(TraceTask(glyph: s.first.glyph, roman: s.first.roman));
  out.add(SpeakTask(text: s.last.glyph, roman: s.last.roman));
  out.shuffle(rnd);
  return out;
}

/// A speaking-only session: say learned syllables and words aloud and get them checked.
/// Items with real speaker recordings come first so there is a fluent voice to copy.
List<Exercise> buildSpeakingPractice(Set<String> completedIds, {Random? random}) {
  final rnd = random ?? Random();
  final syl = <Syllable>[];
  final words = <Word>[];
  for (final l in allLessons) {
    if (!completedIds.contains(l.id)) continue;
    syl.addAll(l.syllables);
    words.addAll(l.words);
  }
  if (syl.isEmpty) syl.addAll(syllabaryRows[0].all);
  if (words.isEmpty) words.addAll(allLessons.expand((l) => l.words).take(6));
  List<T> pick<T>(List<T> items, String Function(T) text, int n) {
    final withClip = items.where((x) => audioClips.containsKey(text(x))).toSet().toList()..shuffle(rnd);
    final real = withClip.where((x) => audioClips[text(x)]!.$2).toList();
    final rest = withClip.where((x) => !audioClips[text(x)]!.$2).toList();
    // Mostly real recordings, with one computer-voice item for variety when there is one.
    return [...real.take(n - (rest.isEmpty ? 0 : 1)), ...rest].take(n).toList()..shuffle(rnd);
  }

  final out = <Exercise>[
    for (final s in pick(syl, (s) => s.glyph, 5)) SpeakTask(text: s.glyph, roman: s.roman),
    for (final w in pick(words.where((w) => !w.isPhrase).toList(), (w) => w.cherokee, 5))
      SpeakTask(text: w.cherokee, roman: w.roman, english: w.english),
  ];
  return out;
}
