"""python3 real.py <folder with recorded scenes> <scene> <out.wav> <folder for downloads> : the sound of a recorded scene made of the same Roblox recordings, regions, speeds and volumes as in the game"""
import json, os, re, subprocess, sys, wave, numpy as np
D, SC, OUT, DL = sys.argv[1:5]; R = 44100; H = os.path.dirname(os.path.abspath(__file__)); FX = open(H + '/../../src/client/Fx.luau').read(); CO = open(H + '/../../src/shared/Config.luau').read()
b = FX[FX.index('local BASE'):FX.index('local group')]; BASE = {n: [float(x) for x in v.split(',')] for n, v in re.findall(r'(\w+) = \{ (\d[^}]*?) \}', b)}
memo = {}
def pcm(i):
    i = int(i)
    if i not in memo:
        f = f'{DL}/{i}.bin'
        if not os.path.exists(f): subprocess.run(['curl', '-sL', '--compressed', '-m', '30', '-o', f, f'https://assetdelivery.roblox.com/v1/asset/?id={i}'], check=True)
        memo[i] = np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-ac', '2', '-ar', str(R), '-f', 's16le', '-'], capture_output=True, check=True).stdout, '<i2').reshape(-1, 2) / 32768
    return memo[i]
def cut(n): q = BASE[n]; x = pcm(q[0]); return x[int(q[3] * R):int(q[4] * R)] if len(q) > 3 else x
def at(x, p): i = p.astype(int) % len(x); j = (i + 1) % len(x); f = (p % 1)[:, None]; return x[i] * (1 - f) + x[j] * f
L = [json.loads(l) for l in open(f'{D}/{SC}.jsonl')]; N = int(len(L) / 30 * R); mix = np.zeros((N, 2)); loops = {}; count = {}
for i, f in enumerate(L):
    o = int(i / 30 * R)
    for q in f.get('s') or []:
        k = str(q[0]).split(':'); n = k[0]
        if n not in BASE: continue
        p, v = (float(k[1]), float(k[2])) if len(k) > 2 else (1, 1); x = cut(n); s = BASE[n][1] * p; y = at(x, np.arange(int((len(x) - 1) / s)) * s) * BASE[n][2] * v; y[-300:] *= np.linspace(1, 0, 300)[:, None] if len(y) > 300 else 1; m = min(len(y), N - o); mix[o:o + m] += y[:m]; count[n] = count.get(n, 0) + 1
    for n, v, p in f.get('l') or []: loops.setdefault(n, np.zeros((len(L) + 1, 2)))[i] = (v, p)
t = np.arange(N) / R * 30
for n, c in loops.items():
    c[:, 1] = np.where(c[:, 1] > 0, c[:, 1], np.nan); g = np.isfinite(c[:, 1]); c[:, 1] = np.interp(np.arange(len(c)), np.flatnonzero(g), c[g, 1]); v, p = np.interp(t, np.arange(len(c)), c[:, 0]), np.interp(t, np.arange(len(c)), c[:, 1]); mix += at(cut(n), np.cumsum(p * BASE[n][1])) * (v * BASE[n][2])[:, None]
# music: softer during the trip, like in the game
ids = {k: int(v) for k, v in re.findall(r'(\w+) = (\d{8,})', CO[CO.index('Music = {'):])}; vol = {k: float(v) for k, v in re.findall(r'(W\w*) = ([\d.]+)', CO[CO.index('MusicVolume = {'):])}; w = int(SC[0]) if SC[0].isdigit() else 0
if w:
    trip = [any(q[0] == 'rumble' for q in f.get('l') or []) for f in L]; a, b = trip.index(True), len(trip) - trip[::-1].index(True)
    for k, lv in ((f'W{w - 1}', np.clip(1 - (t - a) / 30 * .9, 0, 1)), (f'W{w}', np.clip((t - b) / 30 * .55, 0, 1))): mix += at(pcm(ids[k]), np.arange(N) + 20. * R) * (lv ** 2 * (3 - 2 * lv) * vol[k] * .98)[:, None]
else: # any other scene: the music of one world (5th argument), softer while something hums
    k = 'W' + (sys.argv[5] if len(sys.argv) > 5 else '1'); soft = np.convolve([.35 if f.get('l') else 1. for f in L], np.ones(24) / 24, 'same'); mix += at(pcm(ids[k]), np.arange(N) + 20. * R) * (np.interp(t, np.arange(len(L)), soft) * vol[k] * .98)[:, None]
mix = np.tanh(mix * .8); w = wave.open(OUT, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((mix * 32000).astype('<i2').tobytes())
print(f'{N / R:.1f} s', count, list(loops), 'peak', round(float(np.abs(mix).max()), 2), 'rms per second', [round(float(np.sqrt((mix[k * R:(k + 1) * R] ** 2).mean())), 3) for k in range(N // R)])
