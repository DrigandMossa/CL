import 'package:material_ui/material_ui.dart';

import '../data/course.dart';
import '../state/progress.dart';
import '../theme.dart';
import '../widgets/speaker.dart';
import '../widgets/lesson_settings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = ProgressScope.of(context);
    final theme = Theme.of(context);
    Widget stat(IconData icon, Color color, String value, String label) => Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                    Text(label, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Last 7 days of XP.
    final now = p.now();
    final days = [for (var d = 6; d >= 0; d--) DateTime(now.year, now.month, now.day - d)];
    final maxXp = days.map((d) => p.xpByDay[dayKey(d)] ?? 0).fold<int>(p.dailyGoal, (a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Your progress', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(
          children: [
            stat(Icons.local_fire_department, AppColors.clay, '${p.currentStreak}', 'Day streak'),
            stat(Icons.bolt, AppColors.gold, '${p.xp}', 'Total XP'),
          ],
        ),
        Row(
          children: [
            stat(Icons.school, AppColors.river, '${p.completed.length}/${allLessons.length}', 'Lessons'),
            stat(Icons.draw, const Color(0xFF8C3B5E), '${p.traced.length}/85', 'Letters written'),
          ],
        ),
        Row(
          children: [
            stat(Icons.emoji_events, AppColors.gold, '${p.bestStreak}', 'Best streak'),
            stat(Icons.verified, AppColors.good, '${p.perfectLessons}', 'Perfect lessons'),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('This week', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final d in days)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text('${p.xpByDay[dayKey(d)] ?? 0}', style: const TextStyle(fontSize: 11)),
                              const SizedBox(height: 2),
                              Container(
                                height: 80 * ((p.xpByDay[dayKey(d)] ?? 0) / maxXp) + 2,
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: (p.xpByDay[dayKey(d)] ?? 0) >= p.dailyGoal ? AppColors.gold : AppColors.river,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1],
                                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const LessonSettingsCard(),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily goal', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 10, label: Text('Casual')),
                    ButtonSegment(value: 30, label: Text('Regular')),
                    ButtonSegment(value: 50, label: Text('Serious')),
                  ],
                  selected: {p.dailyGoal},
                  onSelectionChanged: (v) => p.setDailyGoal(v.first),
                ),
                const SizedBox(height: 6),
                Text('${p.dailyGoal} XP a day', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About this course', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(_about, style: TextStyle(height: 1.45)),
                const ListenChips(_about),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            await Sound.play('Ꭰ');
            await Future<void>.delayed(const Duration(milliseconds: 300));
            if (!context.mounted) return;
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Sound test'),
                content: SelectableText(
                  'You should have heard "a" (Ꭰ). If you heard nothing, send this to the app maker:\n\n'
                  '${Sound.lastReport}',
                ),
                actions: [
                  TextButton(onPressed: () => Sound.play('Ꭰ'), child: const Text('Play again')),
                  FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                ],
              ),
            );
          },
          icon: const Icon(Icons.volume_up_rounded),
          label: const Text('Test sound'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.bad),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Reset all progress?'),
                content: const Text('This clears your XP, streak and finished lessons. It cannot be undone.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            );
            if (ok == true) await p.reset();
          },
          icon: const Icon(Icons.restart_alt),
          label: const Text('Reset progress'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

const _about =
    'ᏣᎳᎩ ᎦᏬᏂᎯᏍᏗ (Tsalagi Gawonihisdi) is the Cherokee language. The syllabary was created by '
    'Sequoyah (ᏍᏏᏉᏯ) around 1821.\n\n'
    'Words and spellings follow common teaching materials. Cherokee varies between communities, '
    'and the syllabary does not show tone, so learn alongside fluent speakers whenever you can. '
    'Most sounds are real recordings of fluent Cherokee speakers from the Cherokee Nation word '
    'list, "We Are Learning Cherokee" and "See Say Write" (CherokeeLanguage audio collection, '
    'CC BY-NC 4.0). The rest use a computer voice (Piper "lessac") tuned to sound as close to '
    'those recordings as possible. It is not a fluent speaker: tone is not right.\n\n'
    'Speaking exercises are checked on your device by a multilingual phone recognizer '
    '(Allosaurus, GPL-3.0) limited to Cherokee sounds. It was tested on recordings of fluent '
    'speakers, but treat its verdict as a guide.\n\n'
    'Cherokee text uses the Noto Sans Cherokee font (SIL Open Font License).';
