# Pronunciation audio

`real/` holds recordings of fluent Cherokee speakers, copied by `tool/audio/import_real_audio.py`
from the CherokeeLanguage audio collection (https://github.com/CherokeeLanguage/cherokee-audio-data).
`real/SOURCES.md` lists the speaker, source and license of each clip (mostly CC BY-NC 4.0: free,
non-commercial use with credit).

The other clips are a computer voice made by `tool/audio/generate_audio.py` with the open-source
Piper voice "en-us-lessac-low" (trained on the Blizzard 2013 Lessac data, which is licensed for non-commercial use). Its settings were picked
by `tool/audio/tune_voice.py`, which compares the voice with the real recordings. Tone is not right
in these clips.

To replace a computer-voice clip with a real recording, put a recording (any format ffmpeg reads, saved as .wav with the same file name) in
`real/` and rerun `generate_audio.py`.
