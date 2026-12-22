"""python sound.py <folder with recorded scenes> <out.wav> <cross fade s> scene... : music of every world and sound effects at the recorded moments"""
import json, sys, wave
import numpy as np
from synth import R, bp, lp, make, noise, song, wet
D, OUT, XF, SC = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4:]
# ---------- time line ----------
F, at = [], 0.
for s in SC: L = [json.loads(x) for x in open(f'{D}/{s}.jsonl')]; F.append((s, at, L)); at += len(L) / 30 - XF
T = at + XF; N = int(T * R) + R; fx = np.zeros(N); lo = {'wind': np.zeros((int(T * 30) + 2, 2)), 'rumble': np.zeros((int(T * 30) + 2, 2))}
memo = {}
for s, a, L in F:
    for i, f in enumerate(L):
        for q in f.get('s') or []:
            n, p, v = q[0].split(':'); p, v = float(p), float(v); k = (n, round(p, 2))
            if k not in memo: memo[k] = make(n, k[1])
            b = memo[k]; o = int((a + i / 30) * R); m = min(len(b), N - o); fx[o:o + m] += b[:m] * v * .5
        for n, v, p in f.get('l') or []: j = int((a + i / 30) * 30); lo[n][j] = np.maximum(lo[n][j], (v, p))
for n, c in lo.items():  # wind and rumble of the trips follow the recorded loudness
    v = np.interp(np.arange(N) / R * 30, np.arange(len(c)), np.convolve(c[:, 0], np.ones(5) / 5, 'same')); w = noise(N / R)[:N]
    w = np.pad(w, (0, N - len(w))); hi = lp(w, 1500) - lp(w, 250); low = lp(w, 160) * 3
    fx += (hi * .55 if n == 'wind' else low * .8 + hi * .1) * v * .7
marks = [(0., 1)]
for s, a, L in F:
    if s.endswith('_trip'): marks.append((a + len(L) / 30 * .55, int(s[0])))
    if s.startswith('99'): marks.append((a, 1))
marks.append((T + 1, 0)); mu = np.zeros(N); H = 1.4
for (a, w), (b, _) in zip(marks, marks[1:]):
    s, e = max(0, a - H), min(N / R, b + H); x = song(w, s, e); t = s + np.arange(len(x)) / R; g = (np.clip((t - s) / (2 * H), 0, 1) if a else np.minimum(1, t / 1.5)) * np.clip((e - t) / (2 * H), 0, 1)
    i = int(s * R); m = min(len(x), N - i); mu[i:i + m] += (x * np.sin(g * np.pi / 2))[:m]
trip = np.interp(np.arange(N) / R * 30, np.arange(len(lo['wind'])), np.maximum(lo['wind'][:, 0], lo['rumble'][:, 0])); trip = np.clip(trip / (trip.max() + 1e-9), 0, 1)
a = wet(mu, 2.4, .35) * (1 - .45 * trip); b = wet(fx, 1.2, .18); d = int(.011 * R)
out = np.stack([a * 1.5 + b, np.roll(a, d) * 1.5 + b], 1)[:int(T * R)]; t = np.arange(len(out)) / R; out *= np.clip((T - t) / 2, 0, 1)[:, None]
out = np.tanh(out / np.percentile(np.abs(out), 99.7) * .75); w = wave.open(OUT, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((out * 30000).astype('<i2').tobytes())
print(f'{T:.1f} s, music rms {np.sqrt((a**2).mean()):.3f}, effects peak {np.abs(b).max():.2f}, changes', [(round(x), y) for x, y in marks])
