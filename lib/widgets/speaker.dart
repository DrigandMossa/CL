import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../data/audio_manifest.dart';
import 'windows_sound.dart';

/// Plays pronunciation clips bundled in assets/audio.
///
/// Most clips are an approximate computer voice (see tool/audio). Clips
/// recorded by a fluent speaker are marked `real` in [audioClips].
class Sound {
  Sound._();

  /// Turned off in widget tests, where there is no audio plugin.
  static bool enabled = true;

  /// Whether new cards play by themselves (wired to the learner's setting).
  static bool Function() autoplayEnabled = () => true;

  static AudioPlayer? _player;

  /// Plays [text] only if automatic playback is on.
  static Future<void> autoPlay(String text) => autoplayEnabled() ? play(text) : Future.value();

  /// Plays a file recorded on this device.
  static Future<void> playFile(String path) async {
    if (!enabled) return;
    if (Platform.isWindows) {
      try {
        if (WindowsSound.playBytes(await File(path).readAsBytes())) return;
      } catch (e) {
        debugPrint('PlaySound failed for $path: $e');
      }
    }
    try {
      final p = _player ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.stop();
      await p.play(DeviceFileSource(path));
    } catch (e) {
      debugPrint('Could not play $path: $e');
    }
  }

  static bool has(String text) => audioClips.containsKey(text.trim());

  static bool isReal(String text) => audioClips[text.trim()]?.$2 ?? false;

  /// Every clip requested, in order (for tests: sound must only play when asked for).
  static final List<String> played = [];

  static Future<void> play(String text) async {
    played.add(text.trim());
    final clip = audioClips[text.trim()];
    if (!enabled || clip == null) return;
    if (Platform.isWindows) {
      try {
        final data = await rootBundle.load('assets/${clip.$1}');
        if (WindowsSound.playBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes))) return;
      } catch (e) {
        debugPrint('PlaySound failed for ${clip.$1}: $e');
      }
    }
    try {
      final p = _player ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.stop();
      await p.play(AssetSource(clip.$1));
    } catch (e) {
      debugPrint('Could not play ${clip.$1}: $e');
    }
  }
}

/// A round speaker button that says [text] aloud. Renders nothing if there is
/// no clip for [text].
class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, {super.key, this.size = 28, this.filled = false, this.compact = false});

  final String text;
  final double size;
  final bool filled;

  /// Small, padding-free version for tight spots such as tiles.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!Sound.has(text)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final real = Sound.isReal(text);
    final icon = Icon(Icons.volume_up_rounded, size: size);
    return Tooltip(
      message: real ? 'Listen' : 'Listen (computer voice, approximate)',
      child: filled
          ? IconButton.filled(
              onPressed: () => Sound.play(text),
              icon: icon,
              style: IconButton.styleFrom(backgroundColor: scheme.secondary, foregroundColor: scheme.onSecondary),
            )
          : IconButton(
              onPressed: () => Sound.play(text),
              icon: icon,
              color: scheme.secondary,
              padding: compact ? EdgeInsets.zero : null,
              visualDensity: compact ? VisualDensity.compact : null,
              constraints: compact ? BoxConstraints.tight(Size.square(size + 8)) : null,
            ),
    );
  }
}

final _cherokeeRun = RegExp('[Ꭰ-Ᏼ]+(?: [Ꭰ-Ᏼ]+)*');

/// The Cherokee words and phrases in [text], in order, without repeats.
List<String> cherokeeRuns(String text) => {for (final m in _cherokeeRun.allMatches(text)) m.group(0)!}.toList();

/// A row of small "listen" chips, one for each Cherokee word or phrase found in [text].
/// Used under paragraphs that mention Cherokee words inline.
class ListenChips extends StatelessWidget {
  const ListenChips(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final runs = cherokeeRuns(text).where(Sound.has).toList();
    if (runs.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final r in runs)
            ActionChip(
              avatar: Icon(Icons.volume_up_rounded, size: 18, color: scheme.secondary),
              label: Text(r, style: const TextStyle(fontFamily: 'NotoSansCherokee', fontSize: 16)),
              tooltip: 'Listen',
              onPressed: () => Sound.play(r),
            ),
        ],
      ),
    );
  }
}
