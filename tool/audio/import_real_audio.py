"""Copies real Cherokee recordings into assets/audio/real/.

The clips come from the CherokeeLanguage audio collection
(https://github.com/CherokeeLanguage/cherokee-audio-data): fluent speakers recorded for the
Cherokee Nation word list, "We Are Learning Cherokee", "See Say Write" and the
"Walc/WWACC" conversation lessons. `real_sources.json` says which clip is used for which
app text; clips were matched by syllabary spelling or romanization and checked with the
app's pronunciation checker.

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
        subprocess.run(
            ['ffmpeg', '-y', '-loglevel', 'error', '-i', str(src / s['file']), '-af',
             'silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.05,'
             'areverse,silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.1,areverse,'
             'loudnorm=I=-18:TP=-2,apad=pad_dur=0.15',
             '-ac', '1', '-ar', '22050', '-c:a', 'pcm_s16le', str(out)], check=True)
        lines.append(f"| {text} | {name}.wav | {s['speaker']} | {DATASETS[s['dataset']]} | {s['license']} |")
    (REAL / 'SOURCES.md').write_text('\n'.join(lines) + '\n')
    print(f'{len(sources)} real clips written to {REAL}')


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '/tmp/cad')
