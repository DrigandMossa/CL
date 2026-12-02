import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../data/audio_manifest.dart';

/// Plays pronunciation clips bundled in assets/audio.
///
/// Most clips are an approximate computer voice (see tool/audio). Clips
/// recorded by a fluent speaker are marked `real` in [audioClips].
class Sound {
  Sound._();

  /// Turned off in widget tests, where there is no audio plugin.
  static bool enabled = true;

  static AudioPlayer? _player;

  static bool has(String text) => audioClips.containsKey(text.trim());

  static bool isReal(String text) => audioClips[text.trim()]?.$2 ?? false;

  static Future<void> play(String text) async {
    final clip = audioClips[text.trim()];
    if (!enabled || clip == null) return;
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
  const SpeakButton(this.text, {super.key, this.size = 28, this.filled = false});

  final String text;
  final double size;
  final bool filled;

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
          : IconButton(onPressed: () => Sound.play(text), icon: icon, color: scheme.secondary),
    );
  }
}
