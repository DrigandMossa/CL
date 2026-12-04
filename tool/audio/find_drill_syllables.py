"""Finds single Cherokee syllables in the "See Say Write" syllable drills.

In the drills the speaker reads a row of syllables ("Gv̄. Gō. Tē. Tā.") with a pause after each
one. When the number of pauses matches the number of syllables in the transcription, each
stretch of speech is one syllable, so it can be cut out cleanly. This prints every such piece
as a real_sources.json entry (with start/end in seconds), one line per piece, for picking.
The picks in real_sources.json were the pieces the app's pronunciation checker liked best.

    python3 tool/audio/find_drill_syllables.py /tmp/cad > drill_pieces.jsonl
"""
import json, re, subprocess, sys, unicodedata
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from generate_audio import GLYPH_ROMAN

# How the drills spell each syllable, compared with the app's romanization.
SPELLING = {'qu': 'gw', 'ts': 'j', 'tl': 'dl'}


def drill_spelling(roman):
    for a, b in SPELLING.items():
        if roman.startswith(a):
            return b + roman[len(a):]
    return roman


SYLLABLE = {}
for glyph, roman in GLYPH_ROMAN.items():
    SYLLABLE.setdefault(drill_spelling(roman), glyph)
SYLLABLE['dla'] = 'Ꮬ'
for v in 'eiouv':  # the speaker also says the tl row with an "hl" sound (Hlī, Hlv̄)
    SYLLABLE['hl' + v] = SYLLABLE['dl' + v]


def plain(word):
    s = unicodedata.normalize('NFD', word.lower())
    return re.sub(r'[^a-z]', '', ''.join(c for c in s if not unicodedata.combining(c)))


def speech_stretches(path):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', str(path), '-ac', '1', '-ar', '16000', '-f', 's16le', '-'],
                         capture_output=True, check=True).stdout
    a = np.frombuffer(raw, '<i2').astype(np.float64)
    level = np.array([20 * np.log10(np.sqrt(np.mean(a[i:i + 160] ** 2)) + 1e-9) for i in range(0, len(a) - 160, 160)])
    on = level > level.max() - 35
    runs, start = [], None
    for i, v in enumerate(on):
        if v and start is None:
            start = i
        if not v and start is not None:
            runs.append([start, i])
            start = None
    if start is not None:
        runs.append([start, len(on)])
    merged = []
    for r in runs:  # gaps under 150 ms are inside a syllable
        if merged and r[0] - merged[-1][1] < 15:
            merged[-1][1] = r[1]
        else:
            merged.append(r)
    return [r for r in merged if r[1] - r[0] >= 8], len(level)


def main(src):
    src = Path(src)
    for line in open(src / 'see-say-write' / 'all.txt', encoding='utf-8'):
        f = line.rstrip('\n').split('|')
        if f[2] != 'chr':
            continue
        words = [plain(w) for w in f[6].split('.') if plain(w)]
        glyphs = [SYLLABLE.get(w) for w in words]
        if not words or not all(glyphs):
            continue
        mp3 = src / 'see-say-write' / 'mp3' / (Path(f[3]).stem + '.mp3')
        runs, n = speech_stretches(mp3)
        if len(runs) != len(glyphs):
            continue
        for k, (r, glyph) in enumerate(zip(runs, glyphs)):
            lo = max(0, r[0] - 6) if k == 0 else max(r[0] - 6, (runs[k - 1][1] + r[0]) // 2)
            hi = min(n, r[1] + 10) if k == len(runs) - 1 else min(r[1] + 10, (r[1] + runs[k + 1][0]) // 2)
            print(json.dumps({glyph: {'dataset': 'see-say-write', 'file': f'see-say-write/mp3/{mp3.name}',
                                      'license': 'CC BY-NC 4.0', 'speaker': f[1], 'transcription': GLYPH_ROMAN[glyph],
                                      'start': lo / 100, 'end': hi / 100}}, ensure_ascii=False), flush=True)


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '/tmp/cad')
