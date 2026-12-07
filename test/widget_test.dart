import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsalagi_learn/data/course.dart';
import 'package:tsalagi_learn/data/grammar_patterns.dart';
import 'package:tsalagi_learn/data/strokes.dart';
import 'package:tsalagi_learn/data/syllabary.dart';
import 'package:tsalagi_learn/data/vocab.dart';
import 'package:tsalagi_learn/main.dart';
import 'package:tsalagi_learn/models/exercise.dart';
import 'package:tsalagi_learn/state/progress.dart';
import 'package:tsalagi_learn/widgets/speaker.dart';
import 'package:tsalagi_learn/data/audio_manifest.dart';

void main() {
  Sound.enabled = false;

  group('syllabary', () {
    test('has all 85 characters, U+13A0..U+13F4', () {
      expect(syllabary.length, 85);
      expect(syllabary.first.glyph, 'Ꭰ');
      expect(syllabary.last.glyph, 'Ᏼ');
      expect(syllabary.last.glyph.runes.first, 0x13F4);
      expect(byRoman.length, 85, reason: 'romanizations are unique');
    });

    test('spot-check known characters', () {
      expect(byGlyph['Ꮝ']!.roman, 's');
      expect(byGlyph['Ꭷ']!.roman, 'ka');
      expect(byGlyph['Ꮏ']!.roman, 'hna');
      expect(byGlyph['Ꮐ']!.roman, 'nah');
      expect(byGlyph['Ꮳ']!.roman, 'tsa');
      expect(byGlyph['Ꮹ']!.roman, 'wa');
      expect(byGlyph['Ꮬ']!.roman, 'dla');
      expect(byGlyph['Ꮭ']!.roman, 'tla');
    });

    test('chart rows cover every character exactly once', () {
      final all = [for (final r in syllabaryRows) ...r.all];
      expect(all.length, 85);
      expect(all.toSet().length, 85);
    });

    test('every syllable has a sound hint', () {
      for (final s in syllabary) {
        expect(s.soundHint, isNotEmpty, reason: s.roman);
      }
    });
  });

  group('writing guides', () {
    test('every character has stroke arrows', () {
      for (final s in syllabary) {
        final strokes = strokeGuides[s.glyph];
        expect(strokes, isNotNull, reason: s.roman);
        expect(strokes, isNotEmpty, reason: s.roman);
        for (final st in strokes!) {
          expect(st.length.isEven && st.length >= 4, isTrue, reason: s.roman);
          for (final v in st) {
            expect(v, inInclusiveRange(-0.1, 1.1), reason: s.roman);
          }
        }
      }
      expect(strokeGuides.length, 85);
    });

    test('look-alike and uniquely Cherokee groups split the syllabary', () {
      final look = LetterGroup.lookalike.letters;
      final unique = LetterGroup.unique.letters;
      expect(look.length + unique.length, 85);
      expect(look.toSet().intersection(unique.toSet()), isEmpty);
      expect(byGlyph['Ꭰ']!.lookalike, 'D');
      expect(byGlyph['Ꭰ']!.roman, 'a');
      for (final g in lookalikes.keys) {
        expect(byGlyph.containsKey(g), isTrue, reason: g);
      }
    });
  });

  group('audio', () {
    test('every syllable and word has a clip', () {
      for (final s in syllabary) {
        expect(audioClips.containsKey(s.glyph), isTrue, reason: s.roman);
      }
      for (final w in allWords) {
        expect(audioClips.containsKey(w.cherokee), isTrue, reason: w.english);
      }
    });

    test('every Cherokee word shown in the app has a clip', () {
      final run = RegExp('[\u13A0-\u13F4]+(?: [\u13A0-\u13F4]+)*');
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart') || f.path.endsWith('strokes.dart') || f.path.endsWith('audio_manifest.dart')) {
          continue;
        }
        for (final m in run.allMatches(f.readAsStringSync())) {
          for (final w in [m.group(0)!, ...m.group(0)!.split(' ')]) {
            expect(audioClips.containsKey(w), isTrue, reason: '$w in ${f.path}');
          }
        }
      }
    });

    test('every clip folder is bundled in pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final c in audioClips.values) {
        final dir = 'assets/${c.$1.substring(0, c.$1.lastIndexOf('/') + 1)}';
        expect(pubspec.contains('- $dir\n'), isTrue, reason: '$dir is not listed under flutter: assets:');
      }
    });

    test('every clip file exists', () {
      for (final c in audioClips.values) {
        expect(File('assets/${c.$1}').existsSync(), isTrue, reason: c.$1);
      }
    });
  });

  group('vocabulary', () {
    test('every word is written only in syllabary characters', () {
      for (final w in allWords) {
        for (final r in w.cherokee.runes) {
          final ch = String.fromCharCode(r);
          expect(ch == ' ' || byGlyph.containsKey(ch), isTrue, reason: '${w.english}: $ch');
        }
      }
    });

    test('romanization matches spelling for sample words', () {
      expect(romanizeSyllables('ᎣᏏᏲ'), 'o-si-yo');
      expect(romanizeSyllables('ᏩᏙ'), 'wa-do');
      expect(romanizeSyllables('ᏣᎳᎩ'), 'tsa-la-gi');
    });
  });

  group('lessons', () {
    test('every lesson builds valid exercises', () {
      for (var seed = 0; seed < 20; seed++) {
        for (final l in allLessons) {
          final ex = buildLesson(l, random: Random(seed));
          expect(ex, isNotEmpty, reason: l.id);
          for (final e in ex) {
            if (e is Choice) {
              expect(e.correct, inInclusiveRange(0, e.options.length - 1), reason: l.id);
              expect(e.options.toSet().length, e.options.length, reason: '${l.id}: duplicate options');
              expect(e.options.length, greaterThanOrEqualTo(2));
            }
            if (e is MatchPairs) expect(e.pairs.length, greaterThanOrEqualTo(2));
            if (e is BuildWord) {
              for (final a in e.answer) {
                expect(e.tiles, contains(a));
              }
            }
          }
        }
      }
    });

    test('review works with no progress and with full progress', () {
      expect(buildReview({}), isNotEmpty);
      expect(buildReview(allLessons.map((l) => l.id).toSet()), isNotEmpty);
    });

    test('speaking practice is all speaking, with a voice to copy for each item', () {
      for (final done in [<String>{}, allLessons.map((l) => l.id).toSet()]) {
        final steps = buildSpeakingPractice(done, random: Random(1));
        expect(steps.length, greaterThanOrEqualTo(6));
        for (final e in steps) {
          expect(e, isA<SpeakTask>());
          expect(audioClips.containsKey((e as SpeakTask).text), isTrue, reason: e.text);
        }
        expect(
          steps.where((e) => audioClips[(e as SpeakTask).text]!.$2).length,
          greaterThanOrEqualTo(steps.length ~/ 2),
        );
      }
    });

    test('grammar practice uses only patterns with consistent prefixes', () {
      for (final p in grammarPatterns) {
        for (final f in p.forms) {
          if (f.part.endsWith('-')) {
            final prefix = f.part.split(' ').first;
            expect(f.cherokee.startsWith(prefix), isTrue, reason: '${f.cherokee} should start with $prefix');
          } else if (f.part.startsWith('Ꮷ')) {
            expect(f.cherokee.endsWith('Ꮷ'), isTrue, reason: f.cherokee);
          }
        }
      }
      for (var seed = 0; seed < 30; seed++) {
        final steps = buildGrammarPractice(random: Random(seed));
        expect(steps.whereType<InfoCard>().length, 3);
        for (final c in steps.whereType<Choice>()) {
          expect(c.correct, inInclusiveRange(0, c.options.length - 1));
          expect(c.options.toSet().length, c.options.length);
        }
      }
    });

    test('lesson ids are unique', () {
      expect(allLessons.map((l) => l.id).toSet().length, allLessons.length);
    });
  });

  group('progress', () {
    test('streak grows on consecutive days and resets after a gap', () async {
      final p = Progress.memory();
      var day = DateTime(2026, 3, 1, 10);
      p.now = () => day;
      await p.finishLesson('a', earnedXp: 10, perfect: true);
      expect(p.currentStreak, 1);
      await p.finishLesson('b', earnedXp: 10, perfect: false);
      expect(p.currentStreak, 1, reason: 'same day');
      expect(p.todayXp, 20);
      day = DateTime(2026, 3, 2, 9);
      expect(p.currentStreak, 1, reason: 'still alive the next day');
      await p.recordTrace('Ꭰ');
      expect(p.currentStreak, 2);
      day = DateTime(2026, 3, 5);
      expect(p.currentStreak, 0);
      await p.finishLesson(null, earnedXp: 8, perfect: true);
      expect(p.currentStreak, 1);
      expect(p.bestStreak, 2);
      expect(p.xp, 10 + 10 + 2 + 8);
      expect(p.perfectLessons, 2);
    });

    test('lesson settings remove listening and speaking exercises', () async {
      final p = Progress.memory();
      final lesson = allLessons.firstWhere((l) => l.id == 'v-greet1');
      final all = buildLesson(lesson, random: Random(1));
      expect(all.whereType<SpeakTask>(), isNotEmpty);
      expect(all.whereType<Choice>().where((c) => c.listen != null), isNotEmpty);

      // Defaults: listening on, speaking off.
      var steps = p.applySettings(all);
      expect(steps.whereType<SpeakTask>(), isEmpty);
      expect(steps.whereType<Choice>().where((c) => c.listen != null), isNotEmpty);

      await p.setLessonSettings(listening: false, speaking: true);
      steps = p.applySettings(all);
      expect(steps.whereType<SpeakTask>(), isNotEmpty);
      expect(steps.whereType<Choice>().where((c) => c.listen != null), isEmpty);
      expect(p.toJson()['speaking'], isTrue);
    });

    test('lessons unlock in order', () async {
      final p = Progress.memory();
      expect(p.isUnlocked(allLessons[0]), isTrue);
      expect(p.isUnlocked(allLessons[1]), isFalse);
      await p.finishLesson(allLessons[0].id, earnedXp: 10, perfect: true);
      expect(p.isUnlocked(allLessons[1]), isTrue);
      expect(p.nextLesson, allLessons[1]);
    });
  });

  testWidgets('app opens, a lesson can be played through', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final progress = Progress.memory();
    await tester.pumpWidget(TsalagiApp(progress: progress));
    expect(find.text('The Syllabary I'), findsOneWidget);

    await tester.tap(find.text('How the syllabary works'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('START  +10 XP'));
    await tester.pumpAndSettle();

    // Play through the grammar lesson, always picking the right answer.
    final steps = buildLesson(allLessons.first);
    for (final step in steps) {
      if (step is Choice) {
        await tester.tap(find.text(step.options[step.correct]).last);
        await tester.pump();
        await tester.tap(find.text('CHECK'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('CONTINUE'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Perfect lesson!'), findsOneWidget);
    expect(progress.completed, contains(allLessons.first.id));
    expect(progress.xp, 15);
    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();
    expect(find.text('Vowels  Ꭰ Ꭱ Ꭲ'), findsOneWidget);
  });

  testWidgets('lesson settings can be toggled from the Learn screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final progress = Progress.memory();
    await tester.pumpWidget(TsalagiApp(progress: progress));
    await tester.tap(find.byTooltip('Lesson settings'));
    await tester.pumpAndSettle();
    expect(find.text('Speaking exercises'), findsOneWidget);
    await tester.tap(find.text('Speaking exercises'));
    await tester.pumpAndSettle();
    expect(progress.speakingExercises, isTrue);
    await tester.tap(find.text('Listening exercises'));
    await tester.pumpAndSettle();
    expect(progress.listeningExercises, isFalse);
  });

  testWidgets('syllabary tab shows the full chart', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(TsalagiApp(progress: Progress.memory()));
    await tester.tap(find.text('Syllabary'));
    await tester.pumpAndSettle();
    expect(find.text('Ꭰ'), findsWidgets);
    expect(find.text('The Syllabary'), findsOneWidget);
    await tester.tap(find.text('Look like English (30)'));
    await tester.pumpAndSettle();
    expect(find.text('looks like D'), findsOneWidget);
    await tester.tap(find.text('Uniquely Cherokee (55)'));
    await tester.pumpAndSettle();
    expect(find.text('looks like D'), findsNothing);
  });

  testWidgets('sound plays only when a speaker button is tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Sound.played.clear();
    await tester.pumpWidget(TsalagiApp(progress: Progress.memory()));
    await tester.tap(find.text('Syllabary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ꭰ').first);
    await tester.pumpAndSettle();
    expect(Sound.played, isEmpty, reason: 'opening a letter must not play it');
    await tester.tap(find.byTooltip('Listen').last);
    await tester.pump();
    expect(Sound.played, ['Ꭰ']);
  });
}
