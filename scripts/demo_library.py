#!/usr/bin/env python3
"""Ukazkova knihovna pro snimky na GitHubu: puvodni obaly z docs/demo a kratke
vygenerovane skladby. Vysledek je v assets/test (stejne misto jako u testu)."""
import os, shutil, subprocess, sys, wave
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
FF = sys.argv[1] if len(sys.argv) > 1 else 'ffmpeg'
OUT = 'assets/test'
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
R = 44100

def song(path, bpm, root, prog, seed, secs=36):
    n = R * secs; t = np.arange(n) / R; beat = 60 / bpm; rng = np.random.default_rng(seed); out = np.zeros((n, 2))
    note = lambda m: 440 * 2 ** ((m - 69) / 12)
    since = lambda step, off=0.0: np.mod(t + off, step)
    k = since(beat); out += (np.sin(2 * np.pi * (48 * k + 9 * (1 - np.exp(-k * 28)))) * np.exp(-k * 7) * 0.75)[:, None]
    s = since(2 * beat, beat); out += (rng.normal(0, 1, n) * np.exp(-s * 16) * 0.17)[:, None]
    h = since(beat / 2, beat / 4); hat = np.diff(rng.normal(0, 1, n + 1)) * np.exp(-h * 55) * 0.07; out[:, 0] += hat; out[:, 1] += hat * 0.6
    bar = (t // (4 * beat)).astype(int); chord = np.array(prog)[bar % len(prog)]
    bf = note(root - 12 + chord); e = since(beat / 2)
    out += ((2 * np.mod(np.cumsum(bf) / R, 1) - 1) * np.exp(-e * 5) * 0.26)[:, None]
    step = (t // (beat / 4)).astype(int); arp = np.array([0, 7, 12, 16, 19, 16, 12, 7])[step % 8]; a = since(beat / 4)
    f = note(root + 12 + chord + arp); ph = np.cumsum(f) / R; sq = np.sign(np.sin(2 * np.pi * ph)) * np.exp(-a * 9) * 0.11
    pan = 0.5 + 0.45 * np.sin(2 * np.pi * t / 7); out[:, 0] += sq * pan; out[:, 1] += sq * (1 - pan)
    for i in (0, 4, 7, 11): out += (np.sin(2 * np.pi * np.cumsum(note(root + 12 + chord + i)) / R) * 0.05 * (0.6 + 0.4 * np.sin(2 * np.pi * t / (4 * beat))))[:, None]
    out *= (0.75 + 0.25 * np.sin(2 * np.pi * t / 13))[:, None]; out = np.tanh(out * 1.1)
    with wave.open(path, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((out * 30000).astype('<i2').tobytes())

def enc(wav, name, title, artist, cover, album='Nightwave'):
    c = [FF, '-v', 'error', '-y', '-i', wav] + (['-i', f'docs/demo/{cover}.jpg', '-map', '0', '-map', '1', '-c:v', 'copy', '-disposition:v', 'attached_pic'] if cover else [])
    subprocess.run(c + ['-c:a', 'libmp3lame', '-b:a', '160k', '-id3v2_version', '3', '-metadata', f'title={title}', '-metadata', f'artist={artist}', '-metadata', f'album={album}', f'{OUT}/{name}.mp3'], check=True)

NAZVY = {
    'cs': [('Neonové pobřeží', 'Live mix, hodina na pláži po setmění'), ('Noční město', 'Elektronika mezi mrakodrapy'), ('Půlnoční moře', 'Chillout'),
           ('Disko 80', 'Italo a synthpop'), ('Ranní hory', 'Pomalé probuzení')],
    'en': [('Neon Coast', 'Live mix, an hour on the beach after dark'), ('Night City', 'Electronica between skyscrapers'), ('Midnight Sea', 'Chillout'),
           ('Disco 80', 'Italo and synthpop'), ('Morning Mountains', 'Slow awakening')],
}
os.makedirs('build', exist_ok=True)
for i, (bpm, root, prog, cover) in enumerate([
    (104, 45, [0, -4, 3, -2], 'neonove_pobrezi'), (112, 43, [0, 3, -2, -4], 'nocni_mesto'), (92, 47, [0, -5, -3, 2], 'pulnocni_more'),
    (120, 45, [0, 5, 3, -2], 'disko_80'), (88, 50, [0, -3, 5, 2], 'ranni_hory')]):
    song('build/demo.wav', bpm, root, prog, i)
    for lang, n in NAZVY.items(): enc('build/demo.wav', f'{lang}_s{i + 1}', *n[i], cover)
song('build/demo.wav', 70, 50, [0, -3], 9, 24); enc('build/demo.wav', 'k', '', '', None)
song('build/demo.wav', 60, 62, [0], 11, 3); enc('build/demo.wav', 'ident', '', '', None)
for lang in NAZVY:
    for c in ('vlna_mix', 'tichy_les', 'cesta_k_saturnu'):
        shutil.copy(f'docs/demo/{c}.jpg' if lang == 'cs' else f'docs/demo/en/{c}.jpg', f'{OUT}/{lang}_{c}.jpg')
print(sorted(os.listdir(OUT)))
