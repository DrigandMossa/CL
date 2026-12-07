/// Word patterns for grammar practice: the same prefix or ending across several words.
///
/// Every form here is said by a fluent speaker in the "We Are Learning Cherokee"
/// recordings (see tool/audio/real_sources.json), so learners hear the real thing.
library;

import 'dart:math';

import '../models/exercise.dart';

class Form {
  const Form(this.cherokee, this.roman, this.english, this.part);
  final String cherokee;
  final String roman;
  final String english;

  /// The prefix or ending this form shows, e.g. "Ꮵ tsi-".
  final String part;
}

enum PatternKind { person, owner, plural, question }

class GrammarPattern {
  const GrammarPattern(this.kind, this.title, this.explain, this.forms);
  final PatternKind kind;
  final String title;
  final String explain;
  final List<Form> forms;
}

const grammarPatterns = <GrammarPattern>[
  GrammarPattern(
    PatternKind.person,
    'Who is speaking?',
    'The front of a verb says who does the action. The rest, -ᏬᏂᎭ (woniha), means "speaking".',
    [
      Form('ᏥᏬᏂᎭ', 'tsiwoniha', 'I am speaking', 'Ꮵ tsi-'),
      Form('ᎯᏬᏂᎭ', 'hiwoniha', 'you are speaking', 'Ꭿ hi-'),
      Form('ᎦᏬᏂᎭ', 'gawoniha', 'he or she is speaking', 'Ꭶ ga-'),
      Form('ᎠᏂᏬᏂᎭ', 'aniwoniha', 'they are speaking', 'ᎠᏂ ani-'),
      Form('ᎢᏗᏬᏂᎭ', 'idiwoniha', 'you all and I are speaking', 'ᎢᏗ idi-'),
    ],
  ),
  GrammarPattern(
    PatternKind.person,
    'I am, you are',
    'The same person prefixes work on ᏴᏫ (yvwi), "person". ᎠᏴᏫ (ayvwi) is "a person".',
    [
      Form('ᏥᏴᏫ', 'tsiyvwi', 'I am a person', 'Ꮵ tsi-'),
      Form('ᎯᏴᏫ', 'hiyvwi', 'you are a person', 'Ꭿ hi-'),
      Form('ᎠᏴᏫ', 'ayvwi', 'a person', 'Ꭰ a-'),
      Form('ᎠᏂᏴᏫ', 'aniyvwi', 'people', 'ᎠᏂ ani-'),
    ],
  ),
  GrammarPattern(
    PatternKind.owner,
    'Whose mother?',
    'Family words are said with an owner, shown by a prefix: ᎠᎩ- my, Ꮳ- your, Ꭴ- his or her.',
    [
      Form('ᎠᎩᏥ', 'agitsi', 'my mother', 'ᎠᎩ agi-'),
      Form('ᏣᏥ', 'tsatsi', 'your mother', 'Ꮳ tsa-'),
      Form('ᎤᏥ', 'utsi', 'his or her mother', 'Ꭴ u-'),
    ],
  ),
  GrammarPattern(
    PatternKind.owner,
    'Whose chief?',
    'The owner prefixes again, on ᎬᏫᏳᎯ (gvwiyuhi), "chief". ᎤᏂ- (uni-) means "their".',
    [
      Form('ᎠᎩᎬᏫᏳᎯ', 'agigvwiyuhi', 'my chief', 'ᎠᎩ agi-'),
      Form('ᏣᎬᏫᏳᎯ', 'tsagvwiyuhi', 'your chief', 'Ꮳ tsa-'),
      Form('ᎤᎬᏫᏳᎯ', 'ugvwiyuhi', 'his or her chief', 'Ꭴ u-'),
      Form('ᎤᏂᎬᏫᏳᎯ', 'unigvwiyuhi', 'their chief', 'ᎤᏂ uni-'),
    ],
  ),
  GrammarPattern(
    PatternKind.plural,
    'More than one person',
    'ᎠᏂ- (ani-) at the front makes a word about people plural.',
    [
      Form('ᏣᎳᎩ', 'tsalagi', 'Cherokee', 'one'),
      Form('ᎠᏂᏣᎳᎩ', 'anitsalagi', 'Cherokee people', 'ᎠᏂ ani-'),
      Form('ᎠᏴᏫ', 'ayvwi', 'a person', 'one'),
      Form('ᎠᏂᏴᏫ', 'aniyvwi', 'people', 'ᎠᏂ ani-'),
    ],
  ),
  GrammarPattern(
    PatternKind.question,
    'Asking yes or no',
    'The ending -Ꮷ (-tsu) on a word turns it into a yes-or-no question about that word.',
    [
      Form('ᏙᎯ', 'dohi', 'at peace', 'statement'),
      Form('ᏙᎯᏧ', 'dohitsu', 'are you at peace? (how are you?)', 'Ꮷ -tsu'),
      Form('ᏣᎳᎩ', 'tsalagi', 'Cherokee', 'statement'),
      Form('ᏣᎳᎩᏧ', 'tsalagitsu', 'is it Cherokee?', 'Ꮷ -tsu'),
    ],
  ),
];

/// A grammar study session: three patterns, each shown as a table and then practiced,
/// with "use the same prefix on a new word" questions between related patterns.
List<Exercise> buildGrammarPractice({Random? random}) {
  final rnd = random ?? Random();
  final picked = (grammarPatterns.toList()..shuffle(rnd)).take(3).toList();
  final out = <Exercise>[];
  for (final p in picked) {
    out.add(
      InfoCard(
        title: p.title,
        big: p.forms.map((f) => f.cherokee).join('\n'),
        subtitle: p.forms.map((f) => f.part).where((x) => x.contains(' ')).toSet().join('  ·  '),
        body: '${p.explain}\n\n${p.forms.map((f) => '${f.cherokee} ${f.roman}: ${f.english}').join('\n')}',
      ),
    );
    final f = p.forms.toList()..shuffle(rnd);
    final cherokeeOpts = (p.forms.map((x) => x.cherokee).toList()..shuffle(rnd));
    out.add(
      Choice(
        prompt: 'Which word means "${f[0].english}"?',
        options: cherokeeOpts,
        correct: cherokeeOpts.indexOf(f[0].cherokee),
        cherokeeOptions: true,
        note: '${f[0].cherokee} ${f[0].roman}${f[0].part.contains(' ') ? ' (${f[0].part})' : ''}.',
      ),
    );
    final englishOpts = (p.forms.map((x) => x.english).toList()..shuffle(rnd));
    out.add(
      Choice(
        prompt: 'What does this mean?',
        big: f[1].cherokee,
        options: englishOpts,
        correct: englishOpts.indexOf(f[1].english),
      ),
    );
    // Transfer: a prefix learned on one word, used on another word of the same kind.
    final other = grammarPatterns.where((q) => q != p && q.kind == p.kind && q.kind != PatternKind.plural).toList()
      ..shuffle(rnd);
    if (other.isNotEmpty) {
      final shared = [
        for (final a in p.forms)
          for (final b in other.first.forms)
            if (a.part == b.part) (a, b),
      ]..shuffle(rnd);
      if (shared.isNotEmpty) {
        final (a, b) = shared.first;
        final opts = (other.first.forms.map((x) => x.cherokee).toList()..shuffle(rnd));
        out.add(
          Choice(
            prompt:
                '${a.cherokee} is "${a.english}". Using the same ${a.part.endsWith('-') ? 'prefix' : 'ending'}, '
                'which word means "${b.english}"?',
            options: opts,
            correct: opts.indexOf(b.cherokee),
            cherokeeOptions: true,
            note: 'Both start with ${a.part}.',
          ),
        );
      }
    }
  }
  final last = picked.last;
  out.add(MatchPairs(pairs: [for (final f in last.forms) (f.cherokee, f.english)]));
  return out;
}
