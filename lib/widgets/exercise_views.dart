import 'dart:math';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../data/syllabary.dart';
import '../data/vocab.dart';
import '../models/exercise.dart';
import '../speech/recognizer.dart';
import '../state/progress.dart';
import '../theme.dart';
import 'speaker.dart';
import 'trace_pad.dart';

/// Common interface the lesson screen uses to check any exercise.
abstract class ExerciseViewState<T extends StatefulWidget> extends State<T> {
  bool get ready;
  Future<bool> evaluate();

  /// Shown under "Correct answer" when the learner gets it wrong.
  String? get correction => null;

  /// Extra teaching note shown after checking.
  String? get note => null;

  /// Set once checked; views stop accepting input.
  bool locked = false;
}

Widget buildExerciseView(Exercise e, GlobalKey key, VoidCallback onChanged) => switch (e) {
  InfoCard() => InfoCardView(key: key, card: e),
  Choice() => ChoiceView(key: key, ex: e, onChanged: onChanged),
  MatchPairs() => MatchView(key: key, ex: e, onChanged: onChanged),
  BuildWord() => BuildWordView(key: key, ex: e, onChanged: onChanged),
  TraceTask() => TraceView(key: key, ex: e, onChanged: onChanged),
  SpeakTask() => SpeakView(key: key, ex: e, onChanged: onChanged),
};

class _Prompt extends StatelessWidget {
  const _Prompt(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Text(text, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
  );
}

// ---------------------------------------------------------------- Info card

class InfoCardView extends StatefulWidget {
  const InfoCardView({super.key, required this.card});
  final InfoCard card;
  @override
  State<InfoCardView> createState() => _InfoCardViewState();
}

class _InfoCardViewState extends ExerciseViewState<InfoCardView> {
  @override
  void initState() {
    super.initState();
    final big = widget.card.big;
    if (widget.card.isNew && big != null) Sound.autoPlay(big.split('\n').first);
  }

  @override
  bool get ready => true;
  @override
  Future<bool> evaluate() async => true;

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final scheme = Theme.of(context).colorScheme;
    final lines = c.big?.split('\n') ?? const [];
    final bigSize = lines.length > 1 ? 44.0 : (c.big != null && c.big!.runes.length > 4 ? 56.0 : 110.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (c.isNew)
              Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(20)),
                child: const Text(
                  'NEW',
                  style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 12),
                ),
              ),
            Expanded(
              child: Text(
                c.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (c.big != null)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                for (final l in lines)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          l,
                          textAlign: TextAlign.center,
                          style: cherokeeStyle(bigSize, color: scheme.onPrimaryContainer),
                        ),
                      ),
                      if (Sound.has(l)) ...[
                        const SizedBox(width: 8),
                        SpeakButton(l, size: lines.length > 1 ? 26 : 32, filled: lines.length == 1),
                      ],
                    ],
                  ),
                if (c.subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    c.subtitle!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        if (c.body != null) ...[
          const SizedBox(height: 20),
          Text(c.body!, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
          ListenChips(c.body!),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- Choice

class ChoiceView extends StatefulWidget {
  const ChoiceView({super.key, required this.ex, required this.onChanged});
  final Choice ex;
  final VoidCallback onChanged;
  @override
  State<ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends ExerciseViewState<ChoiceView> {
  @override
  void initState() {
    super.initState();
    final listen = widget.ex.listen;
    if (listen != null) Sound.play(listen);
  }

  int? selected;

  @override
  bool get ready => selected != null;
  @override
  Future<bool> evaluate() async => selected == widget.ex.correct;
  @override
  String? get correction => widget.ex.options[widget.ex.correct];
  @override
  String? get note => widget.ex.note;

  /// True when the learner must pick a symbol by its sound (heard, or written in Latin letters).
  bool get _soundIsTheQuestion => widget.ex.listen != null || (widget.ex.big != null && !widget.ex.bigIsCherokee);

  @override
  Widget build(BuildContext context) {
    final ex = widget.ex;
    final scheme = Theme.of(context).colorScheme;
    Widget option(int i) {
      final isSel = selected == i;
      final showRight = locked && i == ex.correct;
      final showWrong = locked && isSel && i != ex.correct;
      final border = showRight
          ? AppColors.good
          : showWrong
          ? AppColors.bad
          : isSel
          ? scheme.secondary
          : scheme.outlineVariant;
      return Material(
        color: isSel ? scheme.secondaryContainer.withValues(alpha: 0.6) : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border, width: isSel || showRight ? 3 : 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: locked
              ? null
              : () {
                  setState(() => selected = i);
                  widget.onChanged();
                },
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: ex.cherokeeOptions ? 10 : 18),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    ex.options[i],
                    textAlign: ex.cherokeeOptions ? TextAlign.center : TextAlign.start,
                    style: ex.cherokeeOptions
                        ? cherokeeStyle(ex.options[i].runes.length > 2 ? 34 : 48)
                        : Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              // Listening would give the answer away in sound exercises, so there it appears after checking.
              if (ex.cherokeeOptions && Sound.has(ex.options[i]) && (locked || !_soundIsTheQuestion))
                Positioned(top: 4, right: 4, child: SpeakButton(ex.options[i], size: 20, compact: true)),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Prompt(ex.prompt),
        if (ex.listen != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Center(
              child: SizedBox(
                width: 96,
                height: 96,
                child: IconButton.filled(
                  onPressed: () => Sound.play(ex.listen!),
                  icon: const Icon(Icons.volume_up_rounded, size: 48),
                  tooltip: 'Play again',
                ),
              ),
            ),
          ),
        if (ex.big != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    ex.big!,
                    textAlign: TextAlign.center,
                    style: ex.bigIsCherokee
                        ? cherokeeStyle(ex.big!.runes.length > 3 ? 56 : 96, color: scheme.primary)
                        : Theme.of(context).textTheme.displayMedium
                              ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800),
                  ),
                ),
                if (ex.bigIsCherokee && Sound.has(ex.big!)) ...[
                  const SizedBox(width: 8),
                  SpeakButton(ex.big!, size: 30, filled: true),
                ],
              ],
            ),
          ),
        if (ex.cherokeeOptions)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [for (var i = 0; i < ex.options.length; i++) option(i)],
          )
        else
          for (var i = 0; i < ex.options.length; i++)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: option(i)),
      ],
    );
  }
}

// ---------------------------------------------------------------- Match pairs

class MatchView extends StatefulWidget {
  const MatchView({super.key, required this.ex, required this.onChanged});
  final MatchPairs ex;
  final VoidCallback onChanged;
  @override
  State<MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends ExerciseViewState<MatchView> {
  late final List<int> left = List.generate(widget.ex.pairs.length, (i) => i)..shuffle();
  late final List<int> right = List.generate(widget.ex.pairs.length, (i) => i)..shuffle();
  final Set<int> matched = {};
  int? selLeft, selRight;
  int? wrongLeft, wrongRight;

  @override
  bool get ready => matched.length == widget.ex.pairs.length;
  @override
  Future<bool> evaluate() async => true;

  void _tap(bool isLeft, int pair) {
    if (locked || matched.contains(pair)) return;
    setState(() {
      wrongLeft = wrongRight = null;
      if (isLeft) {
        selLeft = pair;
      } else {
        selRight = pair;
      }
      if (selLeft != null && selRight != null) {
        if (selLeft == selRight) {
          matched.add(selLeft!);
        } else {
          wrongLeft = selLeft;
          wrongRight = selRight;
        }
        selLeft = selRight = null;
      }
    });
    widget.onChanged();
  }

  Widget _tile(bool isLeft, int pair) {
    final scheme = Theme.of(context).colorScheme;
    final text = isLeft ? widget.ex.pairs[pair].$1 : widget.ex.pairs[pair].$2;
    final done = matched.contains(pair);
    final sel = isLeft ? selLeft == pair : selRight == pair;
    final wrong = isLeft ? wrongLeft == pair : wrongRight == pair;
    final color = done
        ? AppColors.good
        : wrong
        ? AppColors.bad
        : sel
        ? scheme.secondary
        : scheme.outlineVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: done ? 0.45 : 1,
        child: Material(
          color: sel ? scheme.secondaryContainer.withValues(alpha: 0.6) : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: color, width: sel ? 3 : 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _tap(isLeft, pair),
            child: SizedBox(
              height: 64,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          text,
                          textAlign: TextAlign.center,
                          style: isLeft
                              ? cherokeeStyle(text.runes.length > 3 ? 22 : 32)
                              : Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (isLeft && Sound.has(text)) SpeakButton(text, size: 20, compact: true),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Prompt(widget.ex.prompt),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Column(children: [for (final i in left) _tile(true, i)])),
            const SizedBox(width: 12),
            Expanded(child: Column(children: [for (final i in right) _tile(false, i)])),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Build a word

class BuildWordView extends StatefulWidget {
  const BuildWordView({super.key, required this.ex, required this.onChanged});
  final BuildWord ex;
  final VoidCallback onChanged;
  @override
  State<BuildWordView> createState() => _BuildWordViewState();
}

class _BuildWordViewState extends ExerciseViewState<BuildWordView> {
  final List<int> chosen = [];

  @override
  bool get ready => chosen.isNotEmpty;
  @override
  Future<bool> evaluate() async {
    final got = [for (final i in chosen) widget.ex.tiles[i]];
    return got.join() == widget.ex.answer.join();
  }

  @override
  String? get correction => '${widget.ex.answer.join()} (${widget.ex.roman})';

  Widget _tile(String glyph, VoidCallback? onTap, {bool ghost = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: ghost ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: locked ? null : onTap,
        child: SizedBox(
          width: 64,
          height: 74,
          child: ghost
              ? null
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(glyph, style: cherokeeStyle(32)),
                    Text(byGlyph[glyph]?.roman ?? '', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.ex;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Prompt('Spell this word in syllabary'),
        Text(
          '"${ex.english}"',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800),
        ),
        Row(
          children: [
            Text(ex.roman, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant)),
            // Hearing the word before answering would give the spelling away.
            if (locked && Sound.has(ex.answer.join())) SpeakButton(ex.answer.join(), size: 24),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant, width: 2)),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in chosen)
                _tile(ex.tiles[i], () {
                  setState(() => chosen.remove(i));
                  widget.onChanged();
                }),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < ex.tiles.length; i++)
              chosen.contains(i)
                  ? _tile(ex.tiles[i], null, ghost: true)
                  : _tile(ex.tiles[i], () {
                      setState(() => chosen.add(i));
                      widget.onChanged();
                    }),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Trace

class TraceView extends StatefulWidget {
  const TraceView({super.key, required this.ex, required this.onChanged});
  final TraceTask ex;
  final VoidCallback onChanged;
  @override
  State<TraceView> createState() => _TraceViewState();
}

class _TraceViewState extends ExerciseViewState<TraceView> {
  final pad = GlobalKey<TracePadState>();
  TraceResult? result;

  @override
  bool get ready => pad.currentState?.hasInk ?? false;

  @override
  Future<bool> evaluate() async {
    final r = await pad.currentState!.score();
    setState(() => result = r);
    if (r.passed && mounted) {
      ProgressScope.of(context).recordTrace(widget.ex.glyph, earnedXp: 0);
    }
    return r.passed;
  }

  @override
  String? get note {
    final r = result;
    if (r == null) return null;
    if (r.passed) return '${'★' * r.stars}${'☆' * (3 - r.stars)}  Nice writing!';
    if (r.coverage < 0.6) return 'Cover more of the gray letter. Make sure to draw every part.';
    return 'Stay closer to the gray letter.';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _Prompt('Trace "${widget.ex.roman}"')),
            SpeakButton(widget.ex.glyph, size: 26),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Start at dot 1 and follow the arrows.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Center(
            child: TracePad(
              key: pad,
              glyph: widget.ex.glyph,
              onInk: () {
                setState(() {});
                widget.onChanged();
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: locked ? null : () => pad.currentState?.playDemo(),
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Show me'),
            ),
            TextButton.icon(
              onPressed: locked ? null : () => pad.currentState?.undo(),
              icon: const Icon(Icons.undo),
              label: const Text('Undo'),
            ),
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: locked ? null : () => pad.currentState?.clear(),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Small helper used by screens: a random sample.
List<T> sample<T>(List<T> list, int n, [Random? rnd]) => (list.toList()..shuffle(rnd)).take(n).toList();

// ---------------------------------------------------------------- Speak

class SpeakView extends StatefulWidget {
  const SpeakView({super.key, required this.ex, required this.onChanged});
  final SpeakTask ex;
  final VoidCallback onChanged;
  @override
  State<SpeakView> createState() => _SpeakViewState();
}

class _SpeakViewState extends ExerciseViewState<SpeakView> {
  AudioRecorder? _rec;
  bool recording = false;
  String? mine;
  bool skipped = false;
  String? problem;
  bool checkingSpeech = false;
  SpeechCheck? heard;

  @override
  void initState() {
    super.initState();
    Sound.autoPlay(widget.ex.text);
  }

  /// Other Cherokee texts the recording is compared against.
  List<String> get _others {
    final t = widget.ex.text;
    if (t.runes.length == 1) return [for (final s in syllabary) s.glyph];
    return [for (final w in allWords) w.cherokee];
  }

  Future<void> _score(String path) async {
    setState(() {
      checkingSpeech = true;
      heard = null;
    });
    SpeechCheck? r;
    try {
      // Thresholds tuned on test voices: about 3 in 4 correct words pass and 1 in 10 wrong ones do.
      // Single syllables are harder to tell apart, so they get more room.
      final single = widget.ex.text.runes.length == 1;
      r = await CherokeeSpeech.check(path, widget.ex.text, _others, passRank: single ? 12 : 8);
    } catch (_) {
      r = null; // Recognizer unavailable: fall back to listening and comparing.
    }
    if (!mounted) return;
    setState(() {
      checkingSpeech = false;
      heard = r;
    });
    widget.onChanged();
  }

  @override
  void dispose() {
    _rec?.dispose();
    super.dispose();
  }

  @override
  bool get ready => (mine != null && !checkingSpeech) || skipped;

  @override
  Future<bool> evaluate() async => skipped || (heard?.passed ?? true);

  @override
  String? get note {
    if (skipped) return 'Skipped. You can turn speaking exercises off in Lesson settings.';
    final h = heard;
    if (h == null) return 'Compare your recording with the voice. Say it again until it feels natural.';
    if (h.tooQuiet) return "I couldn't hear you. Hold the device closer and speak up, or tap CAN'T SPEAK NOW.";
    final what = h.heard.isEmpty ? '' : ' I heard something like "${h.heard}".';
    return h.passed
        ? 'That sounded like "${widget.ex.roman}".$what'
        : 'That sounded closer to another word.$what Listen to the voice and try again.';
  }

  Future<void> _toggle() async {
    if (locked) return;
    try {
      final rec = _rec ??= AudioRecorder();
      if (recording) {
        final path = await rec.stop();
        setState(() {
          recording = false;
          mine = path;
        });
        widget.onChanged();
        if (path != null) {
          Sound.playFile(path);
          _score(path);
        }
        return;
      }
      if (!await rec.hasPermission()) {
        setState(() => problem = 'Microphone access is off. Allow it in your device settings, or skip for now.');
        return;
      }
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}${Platform.pathSeparator}tsalagi_say.wav';
      await rec.start(const RecordConfig(encoder: AudioEncoder.wav, numChannels: 1, sampleRate: 16000), path: path);
      setState(() {
        recording = true;
        problem = null;
        heard = null;
      });
    } catch (e) {
      setState(() {
        recording = false;
        problem = 'Could not use the microphone on this device. You can skip this one.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.ex;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Prompt('Say it out loud'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                ex.text,
                textAlign: TextAlign.center,
                style: cherokeeStyle(ex.text.runes.length > 3 ? 52 : 88, color: scheme.primary),
              ),
            ),
            const SizedBox(width: 8),
            SpeakButton(ex.text, size: 30, filled: true),
          ],
        ),
        Text(
          ex.english == null ? ex.roman : '${ex.roman}  ·  "${ex.english}"',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 28),
        Center(
          child: SizedBox(
            width: 96,
            height: 96,
            child: IconButton.filled(
              onPressed: locked || skipped ? null : _toggle,
              style: IconButton.styleFrom(backgroundColor: recording ? AppColors.bad : scheme.primary),
              icon: Icon(recording ? Icons.stop_rounded : Icons.mic_rounded, size: 48),
              tooltip: recording ? 'Stop' : 'Record yourself',
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          recording
              ? 'Recording… tap to stop'
              : checkingSpeech
              ? 'Checking your pronunciation…'
              : (mine == null ? 'Tap the microphone and say it' : 'Tap again to re-record'),
          textAlign: TextAlign.center,
          style: TextStyle(color: recording ? AppColors.bad : scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
        ),
        if (mine != null && !recording)
          Center(
            child: TextButton.icon(
              onPressed: () => Sound.playFile(mine!),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play my recording'),
            ),
          ),
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              problem!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.bad),
            ),
          ),
        const SizedBox(height: 8),
        if (!locked && mine == null)
          Center(
            child: TextButton(
              onPressed: () {
                setState(() => skipped = true);
                widget.onChanged();
              },
              child: const Text("CAN'T SPEAK NOW"),
            ),
          ),
      ],
    );
  }
}
