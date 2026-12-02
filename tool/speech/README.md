# Pronunciation checker

"Say it out loud" exercises are checked on the device, with no internet connection.

## How it works

1. The recording (16 kHz WAV) is downsampled to 8 kHz and turned into MFCC features
   (`lib/speech/features.dart`, a port of the Allosaurus front end).
2. A multilingual phone recogniser turns the features into phone probabilities every 30 ms
   (`lib/speech/phone_net.dart`). The network is Allosaurus `uni2005`
   (Li et al. 2020, *Universal Phone Recognition with a Multilingual Allophone System*),
   trained on recorded human speech in about 2,000 languages. Its output is cut down to
   63 phones and grouped into 20 Cherokee sound classes (a, e, i, o, u, v, g, k, d, t, h, l, m,
   n, s, w, y, ts/j, tl, glottal stop).
3. The checker scores how well the expected word explains the recording (CTC likelihood)
   and compares that with other Cherokee words or syllables. The recording passes when the
   expected text is among the best 8 of about 70 words (best 12 of 85 for a single syllable) (`lib/speech/recognizer.dart`).

`assets/speech/phones.bin` is built by `export_model.py` (see the docstring there).
The weights are stored as int8 (11 MB).

## Limits

- It is tested on real fluent speakers, but not yet on learners, who will make different mistakes.
- g/k and d/t are grouped loosely on purpose, and tone and vowel length are not checked.
- To improve it properly, record fluent speakers saying the course words (even 20 to 30
  minutes helps) and fine-tune the recogniser on them.

## License

Allosaurus and its pretrained models are released under GPL-3.0. Shipping this model
inside the app means the app should also be distributed under GPL-3.0-compatible terms.
If that is a problem, remove `assets/speech/` and the checker falls back to self-checking.

## Test results on real Cherokee speech

Recordings of fluent speakers from the CherokeeLanguage audio collection (Cherokee Nation word
list, "We Are Learning Cherokee", "See Say Write"):

| Task | Correct item ranked first | Correct accepted (pass rule) |
| --- | --- | --- |
| Words (123 clips, about 70 candidates, pass = top 8) | 76% | 97% |
| Single syllables (143 clips, 85 candidates, pass = top 12) | 11% | 61% |

## Test results (synthetic voices, 6 voices x 2 speeds)

| Task | Correct item ranked first | Correct accepted (pass rule) | Wrong item accepted |
| --- | --- | --- | --- |
| Words (70 candidates, pass = top 8) | 47% | about 78% | about 10% |
| Single syllables (85 candidates, pass = top 12) | 15% | about 51% | about 14% |

The test voices are non-Cherokee text-to-speech voices reading Cherokee sounds, which is a
hard and unnatural test; one of them (Portuguese) scored far below the rest.
