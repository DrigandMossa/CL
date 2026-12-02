/// The kinds of steps a lesson is made of.
library;

sealed class Exercise {
  const Exercise();
}

/// A teaching card. No answer needed.
class InfoCard extends Exercise {
  const InfoCard({required this.title, this.big, this.subtitle, this.body, this.isNew = false});
  final String title;
  final String? big;
  final String? subtitle;
  final String? body;

  /// Shows a "New" badge (used to introduce a syllable or word).
  final bool isNew;
}

/// Pick one option.
class Choice extends Exercise {
  const Choice({
    required this.prompt,
    required this.options,
    required this.correct,
    this.big,
    this.bigIsCherokee = true,
    this.cherokeeOptions = false,
    this.note,
    this.listen,
  });
  final String prompt;

  /// Cherokee text to play aloud as the question ("What do you hear?").
  final String? listen;
  final String? big;
  final bool bigIsCherokee;
  final List<String> options;
  final int correct;
  final bool cherokeeOptions;

  /// Shown after answering.
  final String? note;
}

/// Tap matching pairs: left is Cherokee, right is the meaning or sound.
class MatchPairs extends Exercise {
  const MatchPairs({required this.pairs, this.prompt = 'Tap the matching pairs'});
  final String prompt;
  final List<(String, String)> pairs;
}

/// Spell a word by tapping syllable tiles in order.
class BuildWord extends Exercise {
  const BuildWord({required this.english, required this.answer, required this.tiles, required this.roman});
  final String english;
  final String roman;
  final List<String> answer;
  final List<String> tiles;
}

/// Trace a syllabary character with a finger or mouse.
class TraceTask extends Exercise {
  const TraceTask({required this.glyph, required this.roman});
  final String glyph;
  final String roman;
}

/// Say a syllable, word or phrase out loud after hearing it.
///
/// There is no speech recognizer for Cherokee, so the learner records
/// themselves, compares with the model clip, and checks it off.
class SpeakTask extends Exercise {
  const SpeakTask({required this.text, required this.roman, this.english});
  final String text;
  final String roman;
  final String? english;
}
