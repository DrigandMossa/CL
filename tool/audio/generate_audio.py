#!/usr/bin/env python3
"""Generate synthetic pronunciation audio for the app.

There is no openly licensed set of Cherokee recordings we could bundle, so this
script makes an APPROXIMATE computer voice for every syllable, word and phrase
used in the app. It is a stand-in until a fluent speaker records real audio.

How it works: each syllabary character is turned into IPA sounds from the
standard romanization (see SOUNDS below), and an open-source Piper voice
(Brazilian Portuguese "edresson", CC BY 4.0; Portuguese has the same five
vowels as Cherokee plus a "h" sound) speaks those sounds directly.

Real recordings: put an MP3 in assets/audio/real/ with the same file name as
the synthetic one (the hex code points of the text, e.g. 13a0.wav for Ꭰ) and
rerun this script; real files always win and are marked as real in the app.

Usage:
  pip install piper-tts onnxruntime
  # voice: https://github.com/rhasspy/piper/releases/download/v0.0.2/voice-pt-br-edresson-low.tar.gz
  python3 tool/audio/generate_audio.py --voice path/to/pt-br-edresson-low.onnx
"""
import argparse
import io
import json
import re
import subprocess
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets' / 'audio'
REAL = OUT / 'real'

ROMAN = [
    'a', 'e', 'i', 'o', 'u', 'v',
    'ga', 'ka', 'ge', 'gi', 'go', 'gu', 'gv',
    'ha', 'he', 'hi', 'ho', 'hu', 'hv',
    'la', 'le', 'li', 'lo', 'lu', 'lv',
    'ma', 'me', 'mi', 'mo', 'mu',
    'na', 'hna', 'nah', 'ne', 'ni', 'no', 'nu', 'nv',
    'qua', 'que', 'qui', 'quo', 'quu', 'quv',
    'sa', 's', 'se', 'si', 'so', 'su', 'sv',
    'da', 'ta', 'de', 'te', 'di', 'ti', 'do', 'du', 'dv',
    'dla', 'tla', 'tle', 'tli', 'tlo', 'tlu', 'tlv',
    'tsa', 'tse', 'tsi', 'tso', 'tsu', 'tsv',
    'wa', 'we', 'wi', 'wo', 'wu', 'wv',
    'ya', 'ye', 'yi', 'yo', 'yu', 'yv',
]
GLYPH_ROMAN = {chr(0x13A0 + i): r for i, r in enumerate(ROMAN)}

# Consonant onsets as IPA symbols the voice knows.
CONS = {
    '': [], 'g': ['ɡ'], 'k': ['k'], 'h': ['h'], 'hn': ['h', 'n'], 'l': ['l'], 'm': ['m'],
    'n': ['n'], 'qu': ['k', 'w'], 's': ['s'], 'd': ['d'], 't': ['t'], 'dl': ['d', 'l'],
    'tl': ['t', 'l'], 'ts': ['t', 'ʃ'], 'w': ['w'], 'y': ['j'],
}
# At the start of a word the voice turns d, g and dʒ into a long hum (or says the consonant twice)
# before the vowel. Cherokee d, g and j are voiceless there anyway, so use the voiceless sounds.
WORD_START = {'g': ['k'], 'd': ['t'], 'dl': ['t', 'l']}
# Settings chosen by tool/audio/tune_voice.py, which compares the voice with real Cherokee
# recordings: long vowels, v as a plain "uh" (adding ng sounded less like the speakers). tl is t+l: this English voice says nothing at all for ɬ.
VOWELS = {'a': ['a', 'ː'], 'e': ['e', 'ː'], 'i': ['i', 'ː'], 'o': ['o', 'ː'], 'u': ['u', 'ː'], 'v': ['ʌ', 'ː']}
# Real speakers are slow and clear. Piper garbles consonants when its own length_scale is
# raised (a vowel sneaks in first, or the consonant is said twice), so the voice speaks at its
# normal pace and ffmpeg's atempo slows the result down without changing the pitch.
WORD_TEMPO, SYLLABLE_TEMPO = 0.75, 0.65
TAKES = 8


def syllable_ipa(roman, word_start=False):
    if roman == 's':
        return ['s']
    if roman == 'nah':
        return ['n', 'a', 'h']
    cons, vowel = roman[:-1], roman[-1]
    return (WORD_START.get(cons, CONS[cons]) if word_start else CONS[cons]) + VOWELS[vowel]


def _frames(audio, sr):
    import numpy as np
    h = int(sr * 0.01)
    frames = [audio[i:i + h] for i in range(0, len(audio) - h, h)]
    level = [20 * np.log10(np.sqrt(np.mean(f ** 2)) + 1e-9) for f in frames]
    zc = [np.mean(np.abs(np.diff(np.sign(f)))) / 2 * sr / 1000 for f in frames]  # kHz
    return h, level, zc


# First sounds that start with a burst or hiss (high zero-crossing rate).
OBSTRUENTS = ('g', 'k', 'd', 't', 'ts', 'dl', 'tl', 'qu', 's')


def clean_take(audio, sr, onset, single):
    """Trims the hum the voice sometimes puts before a first consonant and scores the take
    (lower is better): a missing consonant, leftover hum, or a second attack (the sound said twice)."""
    h, level, zc = _frames(audio, sr)
    top = max(level)
    start = next(i for i, e in enumerate(level) if e > top - 35)
    penalty = 0
    if onset in OBSTRUENTS:
        burst = next((i for i in range(start, min(start + 20, len(zc))) if zc[i] > 2), None)
        if burst is None:
            penalty += 10
        elif burst - start >= 2:
            audio = audio[(burst - 1) * h:]
            h, level, zc = _frames(audio, sr)
            start = next(i for i, e in enumerate(level) if e > top - 35)
    if single:
        peak = level[start]
        for j in range(start, min(start + 30, len(level))):
            peak = max(peak, level[j])
            if peak >= top - 10 and peak - level[j] >= 8 and max(level[j + 1:] or [0]) >= top - 6:
                penalty += 5
                break
    return audio, penalty


def text_ipa(text, slow=False):
    words = []
    for w in text.split():
        sylls = [syllable_ipa(GLYPH_ROMAN[c], i == 0) for i, c in enumerate(c for c in w if c in GLYPH_ROMAN)]
        if not sylls:
            continue
        ph = ['ˈ'] + [p for s in sylls for p in (s + ([','] if slow else []))]
        words.append(ph)
    out = []
    for i, w in enumerate(words):
        if i:
            out += [' ']
        out += w
    return out + ['.']


def key(text):
    return '_'.join(f'{ord(c):x}' for c in text.replace(' ', ' '))


def collect_texts():
    texts = set(GLYPH_ROMAN)  # every single character
    run = re.compile('[Ꭰ-Ᏼ]+(?: [Ꭰ-Ᏼ]+)*')
    for f in (ROOT / 'lib').rglob('*.dart'):
        if f.name in ('strokes.dart', 'audio_manifest.dart'):
            continue
        src = f.read_text()
        for m in run.finditer(src):
            texts.add(m.group(0))
            for w in m.group(0).split():
                texts.add(w)
    return sorted(texts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--voice', required=True)
    args = ap.parse_args()
    import numpy as np
    from piper import PiperVoice
    voice = PiperVoice.load(args.voice)
    OUT.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for text in collect_texts():
        name = key(text).replace('_20_', '_')
        target = OUT / f'{name}.wav'
        real = REAL / f'{name}.wav'
        if real.exists():
            manifest[text] = {'file': f'audio/real/{name}.wav', 'real': True}
            continue
        parts = [REAL / f"{key(w)}.wav" for w in text.split()]
        if len(parts) > 1 and all(p.exists() for p in parts):
            # Every word has a real recording: join them with short pauses.
            inputs = [x for p in parts for x in ('-i', str(p))]
            chain = ''.join(f'[{i}:a]apad=pad_dur=0.25[a{i}];' for i in range(len(parts)))
            chain += ''.join(f'[a{i}]' for i in range(len(parts))) + f'concat=n={len(parts)}:v=0:a=1[out]'
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *inputs, '-filter_complex', chain, '-map', '[out]',
                            '-ac', '1', '-ar', '22050', '-c:a', 'pcm_s16le', str(real)], check=True)
            manifest[text] = {'file': f'audio/real/{name}.wav', 'real': True}
            continue
        ph = text_ipa(text)
        ids = voice.phonemes_to_ids(ph)
        # Normal pace here; atempo below slows it for learners.
        from piper.config import SynthesisConfig
        # The voice varies from take to take, so make a few and keep the cleanest.
        roman = GLYPH_ROMAN.get(text[0], '')
        onset = 's' if roman == 's' else roman[:-1]
        takes = [clean_take(np.asarray(voice.phoneme_ids_to_audio(ids, SynthesisConfig(length_scale=1.0))),
                            voice.config.sample_rate, onset, len(text) == 1) for _ in range(TAKES)]
        audio, penalty = min(takes, key=lambda t: t[1])
        if penalty:
            print(f'{text}: best take still has issues (score {penalty})')
        buf = io.BytesIO()
        with wave.open(buf, 'wb') as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(voice.config.sample_rate)
            wf.writeframes((np.clip(audio, -1, 1) * 32767).astype('<i2').tobytes())
        subprocess.run(
            ['ffmpeg', '-y', '-loglevel', 'error', '-i', 'pipe:0', '-af',
             'silenceremove=start_periods=1:start_threshold=-45dB,'
             f'atempo={WORD_TEMPO if len(text) > 1 else SYLLABLE_TEMPO},apad=pad_dur=0.15',
             '-ac', '1', '-ar', '22050', '-c:a', 'pcm_s16le', str(target)],
            input=buf.getvalue(), check=True)
        manifest[text] = {'file': f'audio/{name}.wav', 'real': False}
    lines = ['// GENERATED by tool/audio/generate_audio.py. Do not edit by hand.', '//',
             '// Cherokee text -> (asset path, recorded by a real speaker?).',
             '// Synthetic entries are an approximate computer voice, not a fluent speaker.', '',
             'const audioClips = <String, (String, bool)>{']
    for t, v in sorted(manifest.items()):
        lines.append(f"  '{t}': ('{v['file']}', {str(v['real']).lower()}),")
    lines.append('};\n')
    (ROOT / 'lib' / 'data' / 'audio_manifest.dart').write_text('\n'.join(lines))
    # Drop clips nothing refers to any more, so the app doesn't ship them.
    used = {OUT / m['file'].removeprefix('audio/') for m in manifest.values()}
    for f in [*OUT.glob('*.wav'), *REAL.glob('*.wav')]:
        if f not in used:
            f.unlink()
    print(f'{len(manifest)} clips ({sum(v["real"] for v in manifest.values())} real)')


if __name__ == '__main__':
    main()
