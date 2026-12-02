import 'package:material_ui/material_ui.dart';

import '../data/syllabary.dart';
import '../state/progress.dart';
import '../theme.dart';
import '../widgets/trace_pad.dart';

/// Free writing practice across the whole syllabary.
class TraceScreen extends StatefulWidget {
  const TraceScreen({super.key, this.start, this.fromMemory = false, this.only});

  final Syllable? start;

  /// Hide the guide letter: write it from memory.
  final bool fromMemory;

  /// Limit practice to these syllables (defaults to all 85).
  final List<Syllable>? only;

  @override
  State<TraceScreen> createState() => _TraceScreenState();
}

class _TraceScreenState extends State<TraceScreen> {
  late final List<Syllable> list = widget.only ?? syllabary;
  late int i = widget.start == null ? 0 : list.indexOf(widget.start!).clamp(0, list.length - 1);
  late bool memory = widget.fromMemory;
  var pad = GlobalKey<TracePadState>();
  TraceResult? result;
  bool peek = false;

  Syllable get s => list[i];

  void _go(int delta) => setState(() {
    i = (i + delta) % list.length;
    if (i < 0) i += list.length;
    pad = GlobalKey();
    result = null;
    peek = false;
  });

  Future<void> _check() async {
    final r = await pad.currentState!.score();
    if (!mounted) return;
    setState(() => result = r);
    if (r.passed) await ProgressScope.of(context).recordTrace(s.glyph, earnedXp: memory ? 3 : 2);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final r = result;
    final count = ProgressScope.of(context).traced[s.glyph] ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(memory ? 'Write from memory' : 'Writing practice'),
        actions: [
          Row(
            children: [
              const Text('Memory'),
              Switch(
                value: memory,
                onChanged: (v) => setState(() {
                  memory = v;
                  pad = GlobalKey();
                  result = null;
                }),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(onPressed: () => _go(-1), icon: const Icon(Icons.chevron_left)),
                    Expanded(
                      child: Column(
                        children: [
                          if (!memory || peek || (r?.passed ?? false))
                            Text(s.glyph, style: cherokeeStyle(40, color: scheme.primary))
                          else
                            Text(
                              '?',
                              style: TextStyle(fontSize: 40, color: scheme.primary, fontWeight: FontWeight.w800),
                            ),
                          Text(
                            '"${s.roman}"',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            count == 0 ? 'Not practiced yet' : 'Written $count time${count == 1 ? '' : 's'}',
                            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(onPressed: () => _go(1), icon: const Icon(Icons.chevron_right)),
                  ],
                ),
                const SizedBox(height: 16),
                TracePad(
                  key: pad,
                  glyph: s.glyph,
                  showGuide: !memory || peek,
                  onInk: () => setState(() => result = null),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => pad.currentState?.undo(),
                      icon: const Icon(Icons.undo),
                      label: const Text('Undo'),
                    ),
                    TextButton.icon(
                      onPressed: () => pad.currentState?.clear(),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Clear'),
                    ),
                    if (memory)
                      TextButton.icon(
                        onPressed: () => setState(() => peek = !peek),
                        icon: Icon(peek ? Icons.visibility_off : Icons.visibility),
                        label: Text(peek ? 'Hide' : 'Peek'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (r != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      r.passed
                          ? '${'★' * r.stars}${'☆' * (3 - r.stars)}  Well written! +${memory ? 3 : 2} XP'
                          : (r.coverage < 0.6
                                ? 'Try to cover the whole letter.'
                                : 'Stay closer to the letter\'s shape.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: r.passed ? AppColors.good : AppColors.bad,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                if (r?.passed ?? false)
                  FilledButton(onPressed: () => _go(1), child: const Text('NEXT LETTER'))
                else
                  FilledButton(onPressed: _check, child: const Text('CHECK')),
                const SizedBox(height: 16),
                Text(
                  'Tip: there is no single official stroke order for the syllabary. Write top to bottom and '
                  'left to right, the way you would print English letters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
