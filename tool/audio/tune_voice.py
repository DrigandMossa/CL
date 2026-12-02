"""Searches Piper voices and phoneme settings for the one whose output sounds closest to real
Cherokee recordings (DTW distance between phone-posterior sequences from the Allosaurus model).

Env: CHEROKEE_AUDIO_DATA (clone of CherokeeLanguage/cherokee-audio-data), PIPER_VOICES (folder of
<voice>.onnx files), ALLOSAURUS_SRC and ALLOSAURUS_MODEL (see tool/speech/README.md). Results go to tune_voice.log;
copy the best settings into generate_audio.py."""
from pathlib import Path
import sys, json, random, subprocess, pickle, os, time, itertools, numpy as np, numba
sys.path.insert(0, str(Path(__file__).parents[1] / 'speech')); sys.path.insert(0, str(Path(__file__).parent))
import allo_numpy as allo, generate_audio as g
from piper import PiperVoice
from piper.config import SynthesisConfig
R = os.environ.get('CHEROKEE_AUDIO_DATA', '/tmp/cad') + '/'
CACHE = '/tmp/tune_real.pkl'
VOICES = os.environ.get('PIPER_VOICES', '/tmp/tts') + '/'

def load(path):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', path, '-ac', '1', '-ar', '16000', '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, '<i2').astype(np.float32) / 32768

def post(a, sr):
    z = allo.logits(allo.features(a, sr)); z = z - z.max(1, keepdims=True); p = np.exp(z); p /= p.sum(1, keepdims=True)
    return np.sqrt(p).astype(np.float64)

@numba.njit(cache=False)
def dtw(a, b):
    n, m = a.shape[0], b.shape[0]
    D = np.full((n + 1, m + 1), 1e18); L = np.zeros((n + 1, m + 1)); D[0, 0] = 0
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            s = 0.0
            for k in range(a.shape[1]): s += a[i - 1, k] * b[j - 1, k]
            c = -np.log(max(s, 1e-9))
            best = D[i - 1, j - 1]; l = L[i - 1, j - 1]
            if D[i - 1, j] < best: best = D[i - 1, j]; l = L[i - 1, j]
            if D[i, j - 1] < best: best = D[i, j - 1]; l = L[i, j - 1]
            D[i, j] = best + c; L[i, j] = l + 1
    return D[n, m] / L[n, m]

if not os.path.exists(CACHE):
    m = {t: [('see-say-write', '', R + v['file'], '')] for t, v in json.load(open(Path(__file__).parent / 'real_sources.json')).items() if v['dataset'] == 'see-say-write'}
    items = []
    for t, c in m.items():
        if len(t) == 1:
            for x in [x for x in c if x[0] == 'see-say-write'][:2]: items.append((t, x[2]))
    rows = [l.rstrip('\n').split('|') for l in open(R + 'cno/cno-web-syl.txt', encoding='utf-8')]
    rows = [(r[0].strip(), R + 'cno/cno_cwl/' + r[1]) for r in rows if len(r) >= 2]
    rows = [r for r in rows if 2 <= len(r[0]) <= 4 and all(ch in g.GLYPH_ROMAN for ch in r[0]) and os.path.exists(r[1])]
    random.seed(1); items += random.sample(rows, 100)
    real = [(t, f, post(load(f), 16000)) for t, f in items]
    pickle.dump(real, open(CACHE, 'wb'))
real = pickle.load(open(CACHE, 'rb'))

BASE = dict(a='a', e='e', i='i', o='o', u='u', v='ʌ ŋ', g='ɡ', k='k', d='d', t='t', j='d ʒ', tl='t ɬ', dl='d ɬ', qu='k w', h='h', ls=1.2, long='')
def ipa(text, c):
    out = ['ˈ']
    for ch in text:
        r = g.GLYPH_ROMAN[ch]
        if r == 's': out += ['s']; continue
        if r == 'nah': out += ['n', c['a'], 'h']; continue
        cons, vow = r[:-1], r[-1]
        cm = {'': '', 'g': c['g'], 'k': c['k'], 'h': c['h'], 'hn': 'h n', 'l': 'l', 'm': 'm', 'n': 'n', 'qu': c['qu'], 's': 's',
              'd': c['d'], 't': c['t'], 'dl': c['dl'], 'tl': c['tl'], 'ts': c['j'], 'w': 'w', 'y': 'j'}[cons]
        vs = c[vow].split()
        out += cm.split() + vs[:1] + ([c['long']] if c['long'] else []) + vs[1:]
    return out + ['.']

voices = {}
def score(vn, c):
    v = voices.setdefault(vn, PiperVoice.load(VOICES + vn + '.onnx'))
    ds = []
    for t, f, P in real:
        a = np.asarray(v.phoneme_ids_to_audio(v.phonemes_to_ids(ipa(t, c)), SynthesisConfig(length_scale=c['ls'])), np.float32)
        ds.append(dtw(post(a, v.config.sample_rate), P))
    return float(np.mean(ds))

OPTS = dict(v=['ʌ ŋ', 'ʌ', 'ə ŋ', 'ɐ ŋ', 'ɔ ŋ', 'ʌ n', 'ə'], g=['ɡ', 'k'], k=['k', 'k h'], d=['d', 't'], t=['t', 't h'],
            j=['d ʒ', 't ʃ', 't s', 'd z'], tl=['t ɬ', 't l', 'k l', 'ɬ'], dl=['d ɬ', 'd l', 't ɬ', 'ɡ l'], qu=['k w', 'ɡ w'],
            e=['e', 'ɛ'], o=['o', 'ɔ'], a=['a', 'ɐ'], h=['h', 'x'], ls=[1.0, 1.2, 1.4, 1.6], long=['', 'ː'])
if __name__ == '__main__':
    log = open('tune_voice.log', 'a')
    def P(*a): print(*a, file=log, flush=True)
    names = ['pt-br-edresson-low', 'es-carlfm-x-low', 'it-riccardo_fasol-x-low', 'en-us-lessac-low', 'de-thorsten-low', 'fr-siwis-low']
    base = {vn: score(vn, BASE) for vn in names}
    P('base', base)
    for vn in sorted(base, key=base.get)[:2]:
        c = dict(BASE); best = base[vn]
        for rnd in range(2):
            changed = False
            for k, opts in OPTS.items():
                for o in opts:
                    if o == c[k]: continue
                    s = score(vn, dict(c, **{k: o}))
                    if s < best - 1e-4: best, c, changed = s, dict(c, **{k: o}), True; P(vn, 'improve', k, o, round(s, 4))
            if not changed: break
        P('BEST', vn, round(best, 4), json.dumps(c, ensure_ascii=False))
