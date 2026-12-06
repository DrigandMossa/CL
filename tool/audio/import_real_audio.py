"""Copies real Cherokee recordings into assets/audio/real/.

The clips come from the CherokeeLanguage audio collection
(https://github.com/CherokeeLanguage/cherokee-audio-data): fluent speakers recorded for the
Cherokee Nation word list, "We Are Learning Cherokee", "See Say Write" and the
"Walc/WWACC" conversation lessons. `real_sources.json` says which clip is used for which
app text; clips were matched by syllabary spelling or romanization and checked with the
app's pronunciation checker. Single syllables missing from the collection are cut out of the
"See Say Write" syllable drills, where the speaker reads a row of syllables with pauses between
them (`start`/`end` in seconds; found by tool/audio/find_drill_syllables.py).

    git clone --depth 1 https://github.com/CherokeeLanguage/cherokee-audio-data /tmp/cad
    python3 tool/audio/import_real_audio.py /tmp/cad
    python3 tool/audio/generate_audio.py --voice <voice.onnx>   # rebuilds the manifest
"""
import json, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from generate_audio import REAL, key

HERE = Path(__file__).parent
DATASETS = {
    'cno-syllabary': 'Cherokee Nation word list (cherokee.org), via CherokeeLanguage/cherokee-audio-data',
    'walc-1': '"We Are Learning Cherokee", Cherokee Nation, via CherokeeLanguage/cherokee-audio-data',
    'see-say-write': '"See Say Write" Cherokee lessons, via CherokeeLanguage/cherokee-audio-data',
    'wwacc': 'Cherokee conversation lessons (wwacc), via CherokeeLanguage/cherokee-audio-data',
    'durbin-feeling-tones': 'Durbin Feeling tone elicitation (2002), via CherokeeLanguage/cherokee-audio-data',
}


def main(src):
    src = Path(src)
    sources = json.loads((HERE / 'real_sources.json').read_text())
    REAL.mkdir(parents=True, exist_ok=True)
    lines = ['# Real recordings', '',
             'Recorded by fluent Cherokee speakers. Licensed CC BY-NC 4.0 (free, non-commercial use with credit) '
             'unless marked otherwise; the Cherokee Nation confirmed its language materials are free for '
             'non-profit use. Source collection: https://github.com/CherokeeLanguage/cherokee-audio-data', '',
             '| Text | File | Speaker | Source | License |', '| --- | --- | --- | --- | --- |']
    for text, s in sorted(sources.items()):
        name = key(text).replace('_20_', '_')
        out = REAL / f'{name}.wav'
        # Pieces cut from a longer recording (a syllable drill, or one word of a sentence) have start/end in seconds.
        cut = ['-ss', str(s['start']), '-to', str(s['end'])] if 'start' in s else []
        fade = 'afade=t=in:d=0.01,areverse,afade=t=in:d=0.03,areverse,' if cut else ''
        subprocess.run(
            ['ffmpeg', '-y', '-loglevel', 'error', *cut, '-i', str(src / s['file']), '-af',
             fade + 'silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.05,'
             'areverse,silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.1,areverse,'
             'loudnorm=I=-18:TP=-2,apad=pad_dur=0.15',
             '-ac', '1', '-ar', '22050', '-c:a', 'pcm_s16le', str(out)], check=True)
        where = DATASETS[s['dataset']] + (f" (cut from {Path(s['file']).name}, {s['start']}-{s['end']} s)" if cut else '')
        lines.append(f"| {text} | {name}.wav | {s['speaker']} | {where} | {s['license']} |")
    (REAL / 'SOURCES.md').write_text('\n'.join(lines) + '\n')
    print(f'{len(sources)} real clips written to {REAL}')


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '/tmp/cad')
