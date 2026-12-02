# Tsalagi Steps · ᏣᎳᎩ

A gamified Cherokee language learning app for **Android** and **Windows**, built with Flutter.

## What's inside

- **Syllabary:** all 85 characters (U+13A0–U+13F4), taught row by row, with a pronunciation hint for each and a full tappable chart.
- **Writing:** trace each letter with a finger or mouse; the app scores how well your strokes cover the letter. Numbered arrows show where each stroke starts, which way it goes and in what order, and "Show me" animates the letter being written. A "write from memory" mode hides the guide.
- **Look-alike letters:** browse and practice the 30 characters that look like English letters (Ꭰ looks like D but says "a") separately from the 55 uniquely Cherokee ones.
- **Vocabulary:** greetings, numbers 1–10, people and family, animals, colors, nature and food (about 60 words).
- **Grammar:** how the syllabary works, pronoun prefixes on verbs (tsi-/ha-/ga-), possession (agi-/tsa-/u-), plurals with ani-, and question endings.
- **Sound:** a speaker button on every letter, word and phrase, plus "What do you hear?" listening questions. The audio is an approximate computer voice for now (see below).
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
2. **Record audio.** No openly licensed set of Cherokee recordings could be found, so the app's sound is a computer voice made by `tool/audio/generate_audio.py` (an open-source Portuguese Piper voice reading each syllable's sounds). It gets the consonants and vowels roughly right, but not tone, vowel length or the nasal "v". Recordings by a fluent speaker would make the biggest difference: drop MP3s into `assets/audio/real/` with the same file names and rerun the script (see `assets/audio/README.md`).
3. **Pronunciation checker.** It uses a multilingual phone recognizer trained on human speech in about 2,000 languages, limited to Cherokee sounds, but it has only been tested on synthetic voices. Recordings of fluent speakers would let it be tested and fine-tuned properly.
4. Stroke order: there is no single official stroke order for the syllabary. The arrows in `lib/data/strokes.dart` were drawn by hand following common printing habits (top to bottom, left to right, downstrokes first) and should be checked by a teacher. Tracing is scored on shape, not order.

## Credits

- Pronunciation checking uses a trimmed copy of the [Allosaurus](https://github.com/xinjli/allosaurus) `uni2005` phone recognizer (GPL-3.0). See `assets/speech/NOTICE.txt`.

- Cherokee text is shown with [Noto Sans Cherokee](https://fonts.google.com/noto/specimen/Noto+Sans+Cherokee), SIL Open Font License 1.1.
- The syllabary was created by Sequoyah (ᏍᏏᏉᏯ) around 1821.
