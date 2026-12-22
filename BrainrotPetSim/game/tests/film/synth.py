"""synthesised music of the five worlds and every sound effect of the game. python synth.py <folder>: saves them as files for uploading to Roblox"""
import json, sys, wave
import numpy as np
R = 44100; rng = np.random.default_rng(3)
def env(n, a, d): t = np.arange(n) / R; return np.minimum(1, t / a) * np.exp(-t / d)
def lp(x, f):  # soft low-pass in the frequency domain
    X = np.fft.rfft(x); w = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(X / (1 + (w / f) ** 4), len(x))
def bp(x, lo, hi): return lp(x, hi) - lp(x, lo)
def tone(f, s, a, d, h=(1,)): n = int(s * R); t = np.arange(n) / R; return sum(g * np.sin(2 * np.pi * f * (k + 1) * t) * np.exp(-t * k * 1.5 / d) for k, g in enumerate(h)) * env(n, a, d)
def noise(s): return rng.standard_normal(int(s * R))
def sweep(f0, f1, s, d): n = int(s * R); t = np.arange(n) / n; return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** t) / R) * env(n, .003, d)
def pad_(a, b): n = max(len(a), len(b)); return np.pad(a, (0, n - len(a))) + np.pad(b, (0, n - len(b)))
def seq(*x):
    o = np.zeros(1)
    for at, s in x: o = pad_(o, np.concatenate([np.zeros(int(at * R)), s]))
    return o
def bell(f, d=.5): return tone(f, d * 4, .003, d, (1, .35, .12, .2)) * .6
def make(n, p):
    if n == 'click': return tone(900 * p, .06, .001, .015, (1, .4)) * .5
    if n == 'tick': return tone(1500 * p, .05, .001, .012, (1, .3)) * .35
    if n == 'coin': return seq((0, bell(1320 * p, .09)), (.06, bell(1980 * p, .16))) * .5
    if n == 'buy': return seq(*[(i * .07, bell(f * p, .22)) for i, f in enumerate((784, 988, 1319))]) * .7
    if n in ('hit', 'crit'): k = 1.6 if n == 'crit' else 1; return pad_(bp(noise(.12), 300, 2500 * p) * env(int(.12 * R), .001, .03) * .8, sweep(320 * p, 90, .14, .05)) * .5 * k
    if n == 'crack': return pad_(bp(noise(.16), 700, 5000 * p) * env(int(.16 * R), .001, .025) * 1.2, tone(210 * p, .12, .001, .03)) * .8
    if n == 'boom': return pad_(sweep(130 * p, 34, 1.2, .35) * 1.2, lp(noise(1.2), 700) * env(int(1.2 * R), .002, .25) * 1.6)
    if n == 'whoosh': m = int(.7 * R); t = np.arange(m) / m; return bp(noise(.7), 300 * p, 2400 * p) * np.sin(np.pi * t) ** 2 * .8
    if n == 'jump': return sweep(240 * p, 760 * p, .28, .13) * .6
    if n == 'ice': return seq(*[(i * .045, bell(f * p, .2)) for i, f in enumerate((2637, 3136, 2093, 3520))]) * .5
    if n == 'chime': return bell(880 * p, .7) * .7
    if n == 'reveal': return seq(*[(i * .09, bell(f * p, .4)) for i, f in enumerate((523, 659, 784, 1047))]) * .75
    if n == 'rare': return seq(*[(i * .1, bell(f * p, .6)) for i, f in enumerate((523, 659, 784, 1047, 1319, 1568))]) * .85
    if n == 'splash': return bp(noise(.8), 400, 4000) * env(int(.8 * R), .01, .2)
    return np.zeros(1)
# ---------- music: world = (bpm, chords as midi notes, brightness, plucks, drums) ----------
C = lambda *x: [list(map(int, c.split())) for c in x]
W = {1: (92, C('48 60 64 67 71', '43 59 62 67 71', '45 60 64 69 72', '41 57 60 65 72'), 1700, .5, 1), 2: (76, C('45 57 60 64 71', '41 57 60 64 69', '48 55 60 64 67', '43 55 59 62 69'), 1100, .4, .5),
     3: (84, C('52 59 64 68 71', '49 61 64 68 71', '45 57 61 64 71', '47 59 63 66 71'), 2200, .55, .5), 4: (88, C('38 53 57 62 65', '34 53 58 62 65', '43 55 58 62 67', '33 52 57 61 64'), 800, .35, 1.3), 5: (80, C('41 57 60 64 67', '43 55 59 62 67', '45 57 60 64 71', '36 55 60 64 67'), 2000, .65, .4)}
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def song(w, t0, t1):
    bpm, ch, br, pl, dr = W[w]; b = 60 / bpm; n = int((t1 - t0) * R); o = np.zeros(n + 8 * R); k = 0
    def add(t, x, g): i = int(t * R); m = min(len(x), len(o) - i); (o.__setitem__(slice(i, i + m), o[i:i + m] + x[:m] * g) if m > 0 else 0)
    pads = []
    for c in ch:
        m = int(b * 4.6 * R); t = np.arange(m) / R; x = np.zeros(m)
        for q in c[1:]:
            for d in (-.06, .05): x += sum(np.sin(2 * np.pi * hz(q + d) * h * t + rng.random() * 6) / h ** 1.6 for h in range(1, 6))
        pads.append(lp(x, br) * np.minimum(1, np.minimum(t / (b * .8), (m / R - t) / (b * .8))) * .035)
    kick, hat = sweep(120, 42, .3, .1), bp(noise(.06), 5000, 12000) * env(int(.06 * R), .001, .015)
    pat = [1, 3, 2, 4, 3, 2, 4, 3]
    while k * b * 4 < t1 - t0:
        c, t = ch[k % 4], k * b * 4; add(t, pads[k % 4], 1)
        for i in (0, 1.5, 2, 3.5): add(t + i * b, tone(hz(c[0]), b * 1.2, .008, .35, (1, .3, .1)), .16)
        for i in range(8):
            if k % 8 > 5 and i % 2: continue
            add(t + i * b / 2, tone(hz(c[pat[(i + k) % 8]] + 12), 1.6, .003, .32, (1, .3, .12, .05)), .085 * pl * (1.2 if i % 4 == 0 else .85))
        if k >= 2:
            for i in range(4): add(t + i * b, kick, .16 * dr * (i % 2 == 0)); add(t + (i + .5) * b, hat, .05 * dr)
        k += 1
    return o[:n]
def wet(x, s, g): i = noise(s) * np.exp(-np.arange(int(s * R)) / R / (s / 5)); i = lp(i, 3500); i /= np.sqrt((i ** 2).sum()); m = len(x) + len(i); return x + g * np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(i, m), m)[:len(x)]
if __name__ == '__main__':
    import subprocess
    def save(x, f, peak):
        x = np.stack([x, np.roll(x, int(.011 * R)) if len(x) > R * 20 else x], 1); x = (x / np.abs(x).max() * peak * 32767).astype('<i2')
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', f], input=x.tobytes(), check=True)
    out = sys.argv[1]
    for n in 'click coin hit crit crack reveal rare buy whoosh boom splash jump chime tick ice'.split(): save(wet(np.pad(make(n, 1), (0, R // 3)), 1.2, .15), f'{out}/{n}.ogg', .8)
    for w in W:  # 32 bars; the second pass is kept, so the end runs into the beginning without a click
        L = 32 * 4 * 60 / W[w][0]; x = song(w, 0, 2 * L); m = int(L * R); save(wet(x, 2.4, .35)[m:2 * m], f'{out}/music_world{w}.ogg', .7)
