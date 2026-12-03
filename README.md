# Tsalagi Steps · ᏣᎳᎩ

A gamified Cherokee language learning app for **Android** and **Windows**, built with Flutter.

## What's inside

- **Syllabary:** all 85 characters (U+13A0–U+13F4), taught row by row, with a pronunciation hint for each and a full tappable chart.
- **Writing:** trace each letter with a finger or mouse; the app scores how well your strokes cover the letter. Numbered arrows show where each stroke starts, which way it goes and in what order, and "Show me" animates the letter being written. A "write from memory" mode hides the guide.
- **Look-alike letters:** browse and practice the 30 characters that look like English letters (Ꭰ looks like D but says "a") separately from the 55 uniquely Cherokee ones.
- **Vocabulary:** greetings, numbers 1–10, people and family, animals, colors, nature and food (about 60 words).
- **Grammar:** how the syllabary works, pronoun prefixes on verbs (tsi-/ha-/ga-), possession (agi-/tsa-/u-), plurals with ani-, and question endings.
- **Sound:** a speaker button on every letter, word and phrase, plus "What do you hear?" listening questions. 95 of the 170 clips (40 letters and most words) are real recordings of fluent speakers; the rest use a computer voice tuned against those recordings (see below).
- **Speaking:** optional "Say it out loud" exercises: hear the word, record yourself, and the built-in pronunciation checker tells you whether it sounded like the right word and what sounds it heard. It runs offline on the device. A miss gives you another try without losing a heart. See `tool/speech/README.md` for how it works and its limits.
- **Lesson settings:** turn listening exercises, speaking exercises and automatic sound on or off (the sliders icon on the Learn screen, or the Progress tab). Speaking is off by default because it uses the microphone.
- **Lessons:** multiple choice, match the pairs, spell-the-word with syllable tiles, and tracing. Wrong answers come back at the end of the lesson.
- **Motivation:** XP, a daily goal, day streaks, hearts per lesson, perfect-lesson count, and a 7-day XP chart. Progress is saved on the device.

## Downloads

Every push to `main` runs [`.github/workflows/build.yml`](.github/workflows/build.yml), which tests the app and builds:

- `TsalagiSteps.apk` (Android)
- `TsalagiSteps-windows.zip` (unzip and run `TsalagiSteps.exe`)

Both are attached to a GitHub Release named "Tsalagi Steps build N" (see the Releases page).

The APK is signed with a debug key, which is fine for installing directly. Publishing to Google Play needs a release keystore; see https://docs.flutter.dev/deployment/android.

## Building yourself

Install Flutter 3.50 or newer, then:

```sh
flutter pub get
flutter test
flutter run                     # on a connected phone or desktop
flutter build apk --release     # Android, on any OS with the Android SDK
flutter build windows --release # Windows, must be run on Windows
```

## Code map

| Path | What it holds |
| --- | --- |
| `lib/data/syllabary.dart` | The 85 characters, chart rows, pronunciation hints |
| `lib/data/vocab.dart` | Vocabulary lists |
| `lib/data/grammar.dart` | Grammar lesson cards and questions |
| `lib/data/course.dart` | Units, lessons and the exercise generator |
| `lib/state/progress.dart` | XP, streaks, unlocked lessons, saved on device |
| `lib/widgets/trace_pad.dart` | Letter tracing, scoring and stroke arrows |
| `lib/data/strokes.dart` | Suggested stroke paths for all 85 characters |
| `lib/speech/` | Offline pronunciation checker (features, phone network, scoring) |
| `lib/screens/` | Learn path, lessons, syllabary chart, practice, progress |

To add a lesson, add words to `vocab.dart` (or a grammar function to `grammar.dart`) and add a `Lesson` to a `Unit` in `course.dart`.

## Content review needed

The course content was written from common Cherokee teaching materials and **has not been reviewed by a first-language speaker**. Before sharing widely:

1. Have a fluent speaker or a Cherokee Nation / EBCI / UKB language program check every word, spelling and grammar note. Dialects differ (e.g. Oklahoma vs. North Carolina), and tone and vowel length are not written in the syllabary.
2. **Audio.** Real recordings come from the [CherokeeLanguage audio collection](https://github.com/CherokeeLanguage/cherokee-audio-data) (`tool/audio/import_real_audio.py`, sources in `assets/audio/real/SOURCES.md`). They are CC BY-NC 4.0, so the app must stay free and non-commercial with credit. 45 letters and about 30 words still use a computer voice (Piper "lessac", chosen and tuned by `tool/audio/tune_voice.py` to sound closest to the real speakers: slower, long vowels, plain "uh" for v, ɬ for tl). Tone is still not right in those. Recording the missing letters with a fluent speaker would finish the job: drop WAV files into `assets/audio/real/` and rerun `generate_audio.py`.
3. **Pronunciation checker.** It uses a multilingual phone recognizer trained on human speech in about 2,000 languages, limited to Cherokee sounds, but it has only been tested on synthetic voices. Recordings of fluent speakers would let it be tested and fine-tuned properly.
4. Stroke order: there is no single official stroke order for the syllabary. The arrows are drawn by hand in `tool/strokes/src.txt` (built into `lib/data/strokes.dart` by `tool/strokes/build_strokes.py`) following common printing habits: top to bottom, left to right, downstrokes first, round letters counterclockwise. `test/stroke_audit_test.dart` checks with the real font that every arrow stays on its letter and can save overlay images for review. A teacher should still confirm the order. Tracing is scored on shape, not order.

## Credits

- Real recordings: fluent Cherokee speakers via the CherokeeLanguage audio collection (Cherokee Nation word list and "We Are Learning Cherokee", "See Say Write" and conversation lessons), CC BY-NC 4.0.
- Pronunciation checking uses a trimmed copy of the [Allosaurus](https://github.com/xinjli/allosaurus) `uni2005` phone recognizer (GPL-3.0). See `assets/speech/NOTICE.txt`.

- Cherokee text is shown with [Noto Sans Cherokee](https://fonts.google.com/noto/specimen/Noto+Sans+Cherokee), SIL Open Font License 1.1.
- The syllabary was created by Sequoyah (ᏍᏏᏉᏯ) around 1821.
