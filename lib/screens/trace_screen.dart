import 'package:material_ui/material_ui.dart';

import '../data/syllabary.dart';
import '../state/progress.dart';
import '../theme.dart';
import '../widgets/speaker.dart';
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
  late List<Syllable> list = widget.only ?? syllabary;
  late LetterGroup? group = widget.only == null ? LetterGroup.all : null;
  late int i = widget.start == null ? 0 : list.indexOf(widget.start!).clamp(0, list.length - 1);
  late bool memory = widget.fromMemory;
  bool arrows = true;

  void _setGroup(LetterGroup? g) => setState(() {
    group = g;
    list = g?.letters ?? widget.only ?? syllabary;
    i = 0;
    pad = GlobalKey();
    result = null;
    peek = false;
  });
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
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (widget.only != null)
                      ChoiceChip(
                        label: Text('My letters (${widget.only!.length})'),
                        selected: group == null,
                        onSelected: (_) => _setGroup(null),
                      ),
                    for (final g in LetterGroup.values)
                      ChoiceChip(
                        label: Text('${g.label} (${g.letters.length})'),
                        selected: group == g,
                        onSelected: (_) => _setGroup(g),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '"${s.roman}"',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              SpeakButton(s.glyph, size: 24),
                            ],
                          ),
                          if (s.looksEnglish)
                            Text(
                              'Looks like "${s.lookalike}" but says "${s.roman}"',
                              style: const TextStyle(color: AppColors.clay, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          Text(
                            '${i + 1} of ${list.length}  ·  '
                            '${count == 0 ? 'not practiced yet' : 'written $count time${count == 1 ? '' : 's'}'}',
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
                  showArrows: arrows,
                  onInk: () => setState(() => result = null),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        if (memory) setState(() => peek = true);
                        pad.currentState?.playDemo();
                      },
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('Show me'),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => arrows = !arrows),
                      icon: Icon(arrows ? Icons.near_me : Icons.near_me_disabled_outlined),
                      label: Text(arrows ? 'Hide arrows' : 'Arrows'),
                    ),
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
                  'Follow the numbered arrows: start at dot 1 and go the way the arrows point. '
                  'There is no single official stroke order for the syllabary; these follow the usual '
                  'habit of writing top to bottom and left to right.',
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
