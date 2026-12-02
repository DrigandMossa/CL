import 'package:material_ui/material_ui.dart';

import '../data/syllabary.dart';
import '../state/progress.dart';
import '../theme.dart';
import 'trace_screen.dart';

class SyllabaryScreen extends StatelessWidget {
  const SyllabaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final traced = ProgressScope.of(context).traced;
    Widget cell(String roman) {
      if (roman.isEmpty) return const SizedBox();
      final s = byRoman[roman]!;
      return Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: (traced[s.glyph] ?? 0) > 0 ? AppColors.good.withValues(alpha: 0.6) : scheme.outlineVariant,
              width: 1.5,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showSyllableSheet(context, s),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Text(s.glyph, style: cherokeeStyle(30)),
                  Text(s.roman, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Text(
            'The Syllabary',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Text(
            '85 symbols, one for each syllable. Tap any symbol to see how it sounds and to practice writing it.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ),
        Row(
          children: [
            const SizedBox(width: 64),
            for (final v in ['a', 'e', 'i', 'o', 'u', 'v'])
              Expanded(
                child: Text(
                  v,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary, fontSize: 16),
                ),
              ),
          ],
        ),
        for (final row in syllabaryRows) ...[
          Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(row.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              for (final r in row.cells) Expanded(child: cell(r)),
            ],
          ),
          if (row.extras.isNotEmpty)
            Row(
              children: [
                const SizedBox(width: 64),
                for (final r in row.extras) Expanded(child: cell(r)),
                for (var i = row.extras.length; i < 6; i++) const Expanded(child: SizedBox()),
              ],
            ),
        ],
        const SizedBox(height: 16),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Pronunciation tips\n\n'
              '• Vowels: a (father), e (they), i (machine), o (note), u (rule), v (a nasal "uh").\n'
              '• G and D are softer than in English, often between g/k and d/t.\n'
              '• Ꭷ ka, Ꮤ ta, Ꮦ te, Ꮨ ti and Ꮭ tla are the crisp, breathy versions.\n'
              '• Ts (Ꮳ row) sounds like "j" or "ch" for many speakers.\n'
              '• The syllabary does not show tone or vowel length; listen to fluent speakers to learn those.',
              style: const TextStyle(height: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

void showSyllableSheet(BuildContext context, Syllable s) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.glyph,
                textAlign: TextAlign.center,
                style: cherokeeStyle(120, color: scheme.primary),
              ),
              Text(
                s.roman,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'Sounds like: ${s.soundHint}',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodyLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'U+${s.glyph.runes.first.toRadixString(16).toUpperCase()}',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => TraceScreen(start: s)));
                },
                icon: const Icon(Icons.draw_outlined),
                label: const Text('PRACTICE WRITING'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
