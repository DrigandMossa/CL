import 'package:material_ui/material_ui.dart';

import '../data/course.dart';
import '../data/grammar_patterns.dart';
import '../data/syllabary.dart';
import '../state/progress.dart';
import '../theme.dart';
import 'lesson_screen.dart';
import 'trace_screen.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final learned = <Syllable>[
      for (final l in allLessons)
        if (progress.completed.contains(l.id)) ...l.syllables,
    ];
    Widget card(String title, String body, IconData icon, Color color, VoidCallback onTap) => Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color,
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(body),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
          child: Text(
            'Practice',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        card(
          'Quick review',
          'A mixed quiz of the symbols and words you have learned. +8 XP',
          Icons.replay,
          AppColors.river,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    LessonScreen(title: 'Review', exercises: progress.applySettings(buildReview(progress.completed))),
              ),
            );
          },
        ),
        card(
          'Speaking practice',
          'Hear a fluent speaker, then say syllables and words yourself. The app checks your pronunciation. +8 XP',
          Icons.mic,
          AppColors.good,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    LessonScreen(title: 'Speaking practice', exercises: buildSpeakingPractice(progress.completed)),
              ),
            );
          },
        ),
        card(
          'Grammar patterns',
          'See how prefixes and endings change a word: who is speaking, whose it is, plurals and questions. Then use them on new words. +8 XP',
          Icons.account_tree_outlined,
          const Color(0xFF5B4B8A),
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LessonScreen(title: 'Grammar patterns', exercises: buildGrammarPractice()),
              ),
            );
          },
        ),
        card(
          'Trace the letters',
          'Follow the numbered arrows over each symbol. Pick all letters, English look-alikes, or uniquely Cherokee ones. +2 XP per letter',
          Icons.draw_outlined,
          AppColors.clay,
          () {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => TraceScreen(only: learned.isEmpty ? null : learned)));
          },
        ),
        card(
          'Write from memory',
          'See the sound, then write the symbol with no guide. +3 XP per letter',
          Icons.psychology_alt,
          const Color(0xFF8C3B5E),
          () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => TraceScreen(fromMemory: true, only: learned.isEmpty ? null : learned)),
            );
          },
        ),
        if (learned.isEmpty)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              'Finish syllabary lessons in Learn to focus practice on the symbols you know. Until then, practice covers all 85.',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}
