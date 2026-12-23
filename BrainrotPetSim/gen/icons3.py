"""UI icons: small faceted solids seen from a corner, one tone per face, thick navy outline, white glints that run along the edges from a corner.
python gen/icons3.py [names] -> out/icons/<name>.png, out/icons_atlas.png, out/icons_atlas.json; then gen/atlas.py packs them for the game"""
import sys, os, json, math, numpy as np
from concurrent.futures import ProcessPoolExecutor
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt, shift
R = 1400; INK = np.array([11, 13, 62.]); A = np.array
def rx(a): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return A([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return A([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return A([[c, -s, 0], [s, c, 0], [0, 0, 1]])
RED, PINK, ORANGE, GOLD, YEL = (255, 44, 70), (255, 66, 150), (255, 128, 18), (255, 178, 10), (255, 206, 40)
GREEN, TEAL, CYAN, BLUE, VIO = (58, 206, 44), (12, 200, 184), (40, 196, 255), (34, 124, 255), (150, 62, 255)
WHITE, STEEL, BROWN, DARK, PAPER = (246, 246, 255), (164, 184, 222), (176, 88, 34), (40, 36, 78), (255, 236, 196)
LIGHT = A([-.42, .74, .52]); LIGHT /= np.linalg.norm(LIGHT)
def mix(a, b, k): return A(a, float) * (1 - k) + A(b, float) * k
def tone(c, t):  # t 0..1, 0.56 = the colour itself; dark sides go deeper and colder, lit sides warmer
    c = A(c, float)
    if t < .56: k = (.56 - t) / .56; return mix(c, c * (A([.80, .40, .30]) if c[0] > 200 and c[1] > 110 and c[2] < 90 else A([.52, .28, .62])) + A([10, 0, 22]), k)
    k = (t - .56) / .44; return mix(c, np.minimum(c * 1.15 + 18, 255) * .76 + A([255, 255, 235]) * .24, k)
class Icon:
    def __init__(s, roll=0):
        s.V = rz(roll) @ rx(17) @ ry(-26)  # one and the same camera for every icon
        s.F = []; s.G = []; s.P = None; s.M = np.eye(3); s.T = np.zeros(3); s.n = 0
    def at(s, pos=(0, 0, 0), M=None): s.T = A(pos, float); s.M = np.eye(3) if M is None else M; return s
    def loft(s, rings, col, caps=(True, True), capcol=None, flat=None):
        """side walls between equal rings (counter-clockwise seen from the far end), col = colour or f(step, side)"""
        s.n += 1; W = [(A([p for p in r], float) @ s.M.T + s.T) @ s.V.T for r in rings]; n = len(W[0]); c = col if callable(col) else lambda k, i: col
        for k in range(len(W) - 1):
            for i in range(n):
                j = (i + 1) % n; q = [W[k][i], W[k][j], W[k + 1][j], W[k + 1][i]]; q = [p for m, p in enumerate(q) if np.linalg.norm(p - q[m - 1]) > 1e-6]
                if len(q) < 3: continue
                nr = np.cross(q[1] - q[0], q[2] - q[0])
                if len(q) == 4 and abs(np.dot(nr / (np.linalg.norm(nr) + 1e-9), q[3] - q[0])) > .004: s.F += [(A(q[:3]), c(k, i), s.n, flat), (A([q[0], q[2], q[3]]), c(k, i), s.n, flat)]
                else: s.F.append((A(q), c(k, i), s.n, flat))
        cc = c(len(W) - 2, 0) if capcol is None else capcol
        if caps[0]: s.F.append((W[0][::-1], c(0, 0), s.n, flat))
        if caps[1]: s.F.append((W[-1], cc, s.n, flat))
        return W
    def ext(s, poly, z0, z1, col, bev=0, front=None, bevcol=None, flat=None):
        P = A(poly, float); r = [np.c_[P, np.full(len(P), z0)], np.c_[P, np.full(len(P), z1 - bev)]]
        if bev: r.append(np.c_[inset(P, bev), np.full(len(P), z1)])
        return s.loft(r, (lambda k, i: bevcol if k == 1 and bevcol is not None else col), capcol=front, flat=flat)
    def lathe(s, prof, n, col, ph=.5, caps=(True, True), capcol=None, sx=1):
        a = [(i + ph) * 2 * math.pi / n for i in range(n)]
        return s.loft([[(r * math.cos(t) * sx, y, -r * math.sin(t)) for t in a] for r, y in prof], col, caps, capcol)
    def disc(s, prof, n, col, ph=.5, capcol=None):  # axis towards the viewer, prof = (radius, z)
        a = [(i + ph) * 2 * math.pi / n for i in range(n)]
        return s.loft([[(r * math.cos(t), r * math.sin(t), z) for t in a] for r, z in prof], col, capcol=capcol)
    def box(s, a, b, col, bev=0): (x0, y0, z0), (x1, y1, z1) = a, b; return s.ext([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, col, bev)
    # glints
    def star(s, W, k, d, L=.36, only=None):
        """white star on the corner of ring k that is the furthest in screen direction d; its rays run along the edges"""
        r = W[k]; i = int(np.argmax(r[:, 0] * d[0] + r[:, 1] * d[1])); v = r[i]; n = len(r); N = [r[i - 1], r[(i + 1) % n]] + [W[q][i] for q in (k - 1, k + 1) if 0 <= q < len(W)]
        if only: N = [N[q] for q in only]
        s.G.append(('s', v, [v + (p - v) / (np.linalg.norm(p - v) + 1e-9) * min(L, np.linalg.norm(p - v) * .8) for p in N if np.linalg.norm(p - v) > .02]))
    def arc(s, W, k, a0, a1, w=.09, shrink=.97):
        """white crescent along a round ring between two screen angles"""
        r = W[k]; c = r.mean(0); P = [c + (p - c) * shrink for p in r]; an = [math.degrees(math.atan2(p[1] - c[1], p[0] - c[0])) % 360 for p in r]
        I = sorted([i for i in range(len(r)) if (an[i] - a0) % 360 <= (a1 - a0) % 360], key=lambda i: (an[i] - a0) % 360)
        if len(I) > 2: s.G.append(('a', c, [P[i] for i in I], w))
    def hl(s, x, y, r, w=.12): v = s.V @ A([x, y, 0.]); s.G.append(('a', v, [v + A([r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), .5]) for a in range(110, 200, 10)], w))
    def gem(s, x, y, z, k, col=CYAN):
        s.at((x, y, z)); W = s.lathe([(.01, -.95 * k), (.98 * k, .22 * k), (.6 * k, .66 * k)], 8, lambda q, i: mix(col, (120, 232, 255), .4) if q == 1 else (mix(col, (20, 90, 255), .35) if i % 2 else col), ph=.2, capcol=mix(col, WHITE, .42)); s.at(); return W
    def draw(s):
        allp = np.concatenate([f[0] for f in s.F]); lo, hi = allp.min(0), allp.max(0); k = R * .80 / max(hi[0] - lo[0], hi[1] - lo[1]); c = (lo + hi) / 2
        X = lambda p: np.stack([(p[..., 0] - c[0]) * k + R / 2, R / 2 - (p[..., 1] - c[1]) * k], -1)
        Z = np.full((R, R), -1e9); C = np.zeros((R, R, 3)); I = np.zeros((R, R), int); yy, xx = np.mgrid[0:R, 0:R]
        for q, col, pid, flat in s.F:
            nr = sum(np.cross(q[i - 1], q[i]) for i in range(len(q))); nr = nr / (np.linalg.norm(nr) + 1e-12)
            if nr[2] < .012: continue
            P = X(q); x0, y0 = np.floor(P.min(0)).astype(int) - 1; x1, y1 = np.ceil(P.max(0)).astype(int) + 2; im = Image.new('1', (x1 - x0, y1 - y0)); ImageDraw.Draw(im).polygon([(a - x0, b - y0) for a, b in P], fill=1)
            m = np.array(im); wx = (xx[y0:y1, x0:x1] - R / 2) / k + c[0]; wy = (R / 2 - yy[y0:y1, x0:x1]) / k + c[1]; z = q[0][2] - (nr[0] * (wx - q[0][0]) + nr[1] * (wy - q[0][1])) / nr[2]
            z = np.clip(z, q[:, 2].min(), q[:, 2].max()); m &= z > Z[y0:y1, x0:x1] + 1e-5
            t = .5 + .5 * float(nr @ LIGHT); t = np.clip((t - .30) / .66, 0, 1); 
            if flat: t = flat
            # every face is a little lighter towards the light, big ones have a pale slanted band
            sz = max(hi[0] - lo[0], hi[1] - lo[1]); g = ((wy - q[:, 1].mean()) * .8 - (wx - q[:, 0].mean()) * .6) / sz; big = np.linalg.norm(q.max(0)[:2] - q.min(0)[:2]) > .42 * sz
            v = t + g * .30
            if big: u = ((wx - c[0]) * .82 - (wy - c[1]) * .57) / sz; v = v + .075 * (((u > -.17) & (u < -.02)) | ((u > .035) & (u < .085)))
            v = np.clip(v, 0, 1)[m]; lv = np.linspace(0, 1, 33); T = A([tone(col, a) for a in lv]); C[y0:y1, x0:x1][m] = np.stack([np.interp(v, lv, T[:, h]) for h in range(3)], -1); Z[y0:y1, x0:x1][m] = z[m]; I[y0:y1, x0:x1][m] = pid
            if s.P and s.P[0] == pid:
                im = Image.new('1', (R, R)); [ImageDraw.Draw(im).polygon([tuple(p) for p in X(A(w, float))], fill=1) for w in s.P[1]]; m2 = m & np.array(im)[y0:y1, x0:x1]; v2 = v[m2[m]]; T = A([tone(s.P[2], a) for a in lv]); C[y0:y1, x0:x1][m2] = np.stack([np.interp(v2, lv, T[:, h]) for h in range(3)], -1)
        on = I > 0
        # a part casts a short shadow on what is behind it, plus a fine dark line around it
        sh = np.zeros((R, R), bool)
        for q in range(4, 27, 4): a = np.roll(Z, (q, q // 2), (0, 1)); b = np.roll(I, (q, q // 2), (0, 1)); sh |= on & (b > 0) & (b != I) & (a > Z + .015)
        C[sh] = C[sh] * A([.62, .54, .70])
        ln = np.zeros((R, R), bool)
        for dy, dx in ((0, 5), (5, 0), (0, -5), (-5, 0), (4, 4), (-4, 4), (4, -4), (-4, -4)): a = np.roll(Z, (dy, dx), (0, 1)); b = np.roll(I, (dy, dx), (0, 1)); ln |= on & (b > 0) & (b != I) & (a > Z)
        C[ln] = C[ln] * .30 + INK * .55
        g = Image.new('L', (R, R)); D = ImageDraw.Draw(g)
        for q in s.G:
            if q[0] == 's':
                v = X(q[1]); E = sorted([X(p) for p in q[2]], key=lambda p: math.atan2(p[1] - v[1], p[0] - v[0])); P = []
                for i, a in enumerate(E):
                    b = E[(i + 1) % len(E)]; an = (math.atan2(b[1] - v[1], b[0] - v[0]) - math.atan2(a[1] - v[1], a[0] - v[0])) % (2 * math.pi)
                    if an > math.pi or len(E) < 2: P += [tuple(a), tuple(v)]; continue
                    h = v + ((a + b) / 2 - v) * .30; P += [tuple((1 - t) ** 2 * a + 2 * t * (1 - t) * h + t * t * b) for t in np.linspace(0, 1, 16)]
                D.polygon(P, fill=255)
            else:
                P = A(q[2]); n = len(P); c0 = q[1]; tt = np.linspace(0, n - 1, 40); O = np.stack([np.interp(tt, range(n), P[:, h]) for h in range(3)], -1); In = [p + (c0 - p) / np.linalg.norm(c0 - p) * q[3] * math.sin(math.pi * i / 39) ** .8 for i, p in enumerate(O)]
                D.polygon([tuple(X(p)) for p in O] + [tuple(X(p)) for p in In[::-1]], fill=255)
        g = (np.array(g) > 0) & on; C[g] = (255, 255, 255)
        d = edt(~on); al = d < R * .040; C[~on] = INK
        out = np.dstack([C, al * 255.]); out[..., :3] *= al[..., None]; q = R // 700; o = out.reshape(R // q, q, R // q, q, 4).mean((1, 3)); a = o[..., 3:] / 255; o[..., :3] = np.where(a > 0, o[..., :3] / np.maximum(a, 1e-6), INK)
        im = Image.fromarray(np.clip(o, 0, 255).astype('u1'), 'RGBA'); b = im.getchannel('A').point(lambda v: 255 * (v > 20)).getbbox(); w = max(b[2] - b[0], b[3] - b[1]) + 2; x, y = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
        return im, (x - w / 2, y - w / 2, x + w / 2, y + w / 2)
def inset(P, b):
    n = len(P); o = []
    for i in range(n):
        e1, e2 = P[i] - P[i - 1], P[(i + 1) % n] - P[i]; e1, e2 = e1 / np.linalg.norm(e1), e2 / np.linalg.norm(e2); a, c = A([-e1[1], e1[0]]), A([-e2[1], e2[0]]); o.append(P[i] + b * (a + c) / max(1 + a @ c, .35))
    return A(o)
def rrect(x0, y0, x1, y1, c): return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
def starp(r, q=.5, n=5, x=0, y=0, a=90): return [(x + (r if i % 2 == 0 else r * q) * math.cos(math.radians(a + i * 180 / n)), y + (r if i % 2 == 0 else r * q) * math.sin(math.radians(a + i * 180 / n))) for i in range(2 * n)]
def cshape(r0, r1, a0, a1, n, x=0, y=0, sx=1):
    t = [math.radians(a0 + (a1 - a0) * i / n) for i in range(n + 1)]; return [(x + r1 * math.cos(a) * sx, y + r1 * math.sin(a)) for a in t] + [(x + r0 * math.cos(a) * sx, y + r0 * math.sin(a)) for a in t[::-1]]
def ell(x, y, a, b, n, rot=0): c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot)); return [(x + a * math.cos(t) * c - b * math.sin(t) * s, y + a * math.cos(t) * s + b * math.sin(t) * c) for t in [(i + .5) * 2 * math.pi / n for i in range(n)]]
def rect(y, a, b, z=0): return [(-a, y, b + z), (a, y, b + z), (a, y, -b + z), (-a, y, -b + z)]
HEART = [(0, -1), (.52, -.5), (.94, 0), (1.02, .38), (.82, .74), (.46, .84), (.16, .70), (0, .46), (-.16, .70), (-.46, .84), (-.82, .74), (-1.02, .38), (-.94, 0), (-.52, -.5)]
UL, UR, DN, UP = (-1, .7), (1, .8), (.1, -1), (0, 1)

def Heart():
    s = Icon(); W = s.ext(HEART, -.36, .36, RED, .24, bevcol=mix(RED, PINK, .3)); s.arc(W, 2, 100, 190, .11, .86); return s
def Coin():
    s = Icon(); W = s.disc([(1, -.17), (1, .17), (.80, .17), (.76, .09)], 14, lambda k, i: ORANGE if k == 2 else GOLD, capcol=YEL); q = s.ext(starp(.52, .52), .09, .22, ORANGE, .04, front=GOLD); s.arc(W, 1, 90, 215, .12); return s
def Rebirth():
    s = Icon(); P = A(starp(1.05, .54)); W = s.loft([np.c_[P, np.full(10, -.3)], np.c_[P, np.full(10, .12)], np.zeros((10, 3)) + (0, 0, .5)], lambda k, i: VIO, caps=(True, False)); s.star(W, 1, UP, .4); return s
def Gem():
    s = Icon(); W = s.gem(0, 0, 0, 1); s.star(W, 2, (-.6, -1), .42); return s
def GemPile():
    s = Icon()
    for x, y, z, k in ((-.62, -.1, -.1, .66), (.64, -.14, -.05, .62), (0, .62, -.5, .66), (.02, -.42, .55, .74)): W = s.gem(x, y, z, k)
    s.star(W, 2, (-.6, -1), .3); return s
def chest(col, open_=None):
    s = Icon(); w, h, d = 1.0, .62, .66
    B = s.loft([rect(-.62, w * .94, d * .94), rect(.06, w, d)], col); G = s.loft([rect(.02, w + .06, d + .06), rect(.2, w + .06, d + .06)], GOLD)
    P = [(d * math.cos(a), .2 + d * .92 * math.sin(a)) for a in [i * math.pi / 5 for i in range(6)]]; M = ry(90)
    def lid(x0, x1, k, c): return s.at((0, 0, 0), M).ext([(p[0] * k, .2 + (p[1] - .2) * k) for p in P], x0, x1, c)
    L = lid(-w, w, 1, col)
    for x in (-.62, .62): lid(x - .14, x + .14, 1.09, GOLD); s.at(); s.loft([[(x - .14, -.66, d * 1.0), (x + .14, -.66, d * 1.0), (x + .14, -.66, 0), (x - .14, -.66, 0)], [(x - .14, .04, d * 1.08), (x + .14, .04, d * 1.08), (x + .14, .04, 0), (x - .14, .04, 0)]], GOLD)
    s.at(); K = s.ext(rrect(-.2, -.2, .2, .3, .07), d, d + .17, YEL, .04); s.ext(rrect(-.05, -.1, .05, .16, .02), d + .17, d + .175, DARK)
    v = [A(p) @ s.V.T for p in ((w, .06 - .0, d), (w, -.5, d), (0, .06, d), (w, .06, -d))]; s.star(G, 1, DN, .3); return s
def Chest(): return chest(BROWN)
def GemChest():
    s = chest(VIO)
    for x, y, z, k in ((-.72, -.5, .95, .36), (.62, -.52, 1.0, .40)): W = s.gem(x, y, z, k)
    return s
def Backpack():
    s = Icon(); s.ext(cshape(.2, .34, 0, 180, 6, 0, .88), -.16, .02, mix(BLUE, DARK, .3))
    for x in (-1, 1): s.ext(rrect(min(x * .7, x * 1.0), -.78, max(x * .7, x * 1.0), .02, .09), -.26, .26, mix(BLUE, DARK, .22), .06)
    W = s.ext([(-.62, -.95), (.62, -.95), (.8, -.75), (.8, .5), (.56, .88), (.24, 1.0), (-.24, 1.0), (-.56, .88), (-.8, .5), (-.8, -.75)], -.42, .40, BLUE, .14)
    F = s.ext([(-.7, .1), (-.5, -.04), (.5, -.04), (.7, .1), (.7, .5), (.48, .8), (.2, .9), (-.2, .9), (-.48, .8), (-.7, .5)], .36, .54, mix(BLUE, CYAN, .55), .08); Q = s.ext(rrect(-.52, -.8, .52, -.16, .14), .36, .64, mix(BLUE, CYAN, .3), .08)
    s.box((-.11, -.3, .5), (.11, .2, .72), GOLD, .03); s.star(F, 2, UL, .34, (0, 1)); return s
def Bolt():
    s = Icon(); W = s.ext([(-.62, -1.12), (.70, .16), (.10, .20), (.52, 1.1), (-.22, 1.1), (-.62, -.08), (-.06, -.12)], -.26, .26, GOLD, .09, front=YEL); s.star(W, 2, (-1, .6), .4); return s
def Book():
    s = Icon(); c = TEAL; s.box((-.66, -.86, -.2), (.66, .86, .2), PAPER); s.box((-.78, -.95, -.32), (.78, .95, -.2), c); s.box((-.78, -.95, -.2), (-.64, .95, .2), c)
    for z in (-.1, 0, .1): s.box((.655, -.86, z - .012), (.665, .86, z + .012), (226, 178, 120)); s.box((-.64, .855, z - .012), (.66, .865, z + .012), (226, 178, 120))
    s.ext([(.1, -1.36), (.25, -1.2), (.4, -1.36), (.4, -.8), (.1, -.8)], -.05, .05, RED)
    W = s.box((-.78, -.95, .2), (.78, .95, .34), c); s.box((-.6, -.95, .34), (-.5, .95, .36), mix(c, DARK, .3)); q = s.ext(starp(.46, .52, x=.12, y=.12), .34, .46, GOLD, .05, front=YEL); s.box((-.16, -.66, .34), (.42, -.52, .38), GOLD); s.star(W, 1, UL, .46); return s
def Boot():
    s = Icon(); d = .34
    P = [(-.62, -.62), (.86, -.62), (.94, -.38), (.72, -.12), (.26, .02), (.14, .3), (.14, .66), (-.62, .66)]; W = s.ext(P, -d, d, BLUE, .1); s.ext(rrect(-.7, -.9, 1.02, -.6, .06), -d - .07, d + .07, WHITE, .04); C = s.ext(rrect(-.72, .6, .24, .94, .06), -d - .08, d + .08, WHITE, .05); s.ext(rrect(-.5, .925, .04, .945, .005), -.24, .24, DARK)
    for i, (x, y, l, a) in enumerate(((-.5, -.12, .5, 158), (-.52, .06, .68, 150), (-.5, .26, .86, 142))): e = [(p[0] * 1, p[1]) for p in ((0, -.13), (l * .7, -.12), (l, .06), (l * .6, .15), (0, .15))]; c_, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); w = s.ext([(x + p * c_ - q * s_, y + p * s_ + q * c_) for p, q in e], d + .02 + i * .04, d + .14 + i * .04, WHITE, .03)
    s.box((-.1, .06, d), (.22, .14, d + .06), YEL); s.box((-.1, .26, d), (.16, .34, d + .06), YEL); s.star(W, 2, (1, -.2), .34, (0, 1)); return s
def Cart():
    s = Icon(); c = ORANGE
    W = s.loft([rect(-.82, .62, .50), rect(-.38, .72, .60), rect(-.38, .76, .64), rect(-.28, .77, .65), rect(-.28, .74, .62), rect(.02, .80, .68), rect(.02, .95, .82), rect(.32, .99, .86), rect(.32, .82, .70), rect(-.2, .74, .62)], lambda k, i: GOLD if k in (6, 7) else (mix(c, DARK, .45) if k == 8 else c), capcol=mix(c, DARK, .6))
    for x, z, r, col in ((-.36, -.24, .40, PINK), (.40, -.26, .40, GREEN), (.02, .30, .40, VIO)): s.at((x, .26, z)); e = s.lathe([(r * .5, -r), (r, -.12), (r * .92, .18), (r * .55, .46), (.01, .6)], 8, col)
    s.at(); H = s.ext([(.93, .1), (.93, .68), (.62, 1.0), (-.62, 1.0), (-.93, .68), (-.93, .1), (-.79, .1), (-.79, .62), (-.55, .85), (.55, .85), (.79, .62), (.79, .1)], -.09, .09, (110, 176, 232)); s.star(W, 7, DN, .44); return s
def Clock():
    s = Icon()
    for x in (-1, 1): s.at((x * .62, .86, 0), rz(-x * 36)); b = s.lathe([(.32, -.08), (.30, .1), (.16, .24), (.01, .27)], 8, GOLD); s.at((x * .52, -.92, 0), rz(x * 28)).box((-.1, -.24, -.12), (.1, .1, .12), ORANGE)
    s.at(); s.box((-.07, .98, -.07), (.07, 1.2, .07), ORANGE); W = s.disc([(1, -.24), (1, .2), (.78, .24), (.75, .14)], 14, lambda k, i: ORANGE if k == 2 else RED, capcol=WHITE)
    for i in range(12): a = math.radians(i * 30); r = .62; s.at((r * math.cos(a), r * math.sin(a), .14), rz(i * 30)).box((-.07, -.03, 0), (.05, .03, .02), DARK)
    s.at((0, 0, .15)).ext([(-.05, -.08), (.05, -.08), (.045, .52), (-.045, .52)], 0, .05, DARK); s.at((0, 0, .15), rz(-112)).ext([(-.06, -.08), (.06, -.08), (.05, .38), (-.05, .38)], .02, .07, DARK); s.at((0, 0, .15)).disc([(.1, 0), (.1, .1)], 8, GOLD); s.at(); s.arc(W, 1, 105, 195, .12); return s
def Clover():
    s = Icon(); s.ext([(-.06, -.1), (.2, -1.2), (.42, -1.14), (.1, -.05)], -.14, .1, mix(GREEN, DARK, .25), .04)
    W0 = None
    for i in range(4): s.at((.0, .0, 0), rz(45 + i * 90)); W = s.ext([(p[0] * .54, .60 + p[1] * .52) for p in HEART], -.22, .22, GREEN, .12); W0 = W if i == 0 else W0; s.at()
    s.disc([(.13, .1), (.13, .26)], 6, YEL); s.at((.0, .0, 0), rz(45)); s.arc(W0, 2, 95, 190, .09, .84); return s
def Crown():
    s = Icon(); n = 10; r = .95; an = [(i + .0) * 2 * math.pi / n for i in range(n)]
    ring = lambda q, y: [(q * math.cos(a), y if not callable(y) else y(i), -q * math.sin(a)) for i, a in enumerate(an)]; top = lambda i: .72 if i % 2 == 0 else .06
    s.lathe([(.82, -.3), (.74, .12), (.4, .34), (.01, .4)], 10, (214, 30, 80), 0); W = s.loft([ring(r * .92, -.5), ring(r, -.2), [(p[0] * (1.16 if i % 2 == 0 else 1.0), p[1], p[2] * (1.16 if i % 2 == 0 else 1.0)) for i, p in enumerate(ring(r, top))], [(p[0] * (1.06 if i % 2 == 0 else .9), p[1], p[2] * (1.06 if i % 2 == 0 else .9)) for i, p in enumerate(ring(r, top))], ring(r * .88, -.2)], lambda k, i: ORANGE if k == 0 else (mix(GOLD, DARK, .35) if k == 3 else GOLD), caps=(True, False)); B = s.loft([ring(1.0, -.62), ring(1.02, -.3), ring(.9, -.3)], ORANGE, caps=(True, False))
    for i in range(0, n, 2): a = an[i]; s.at((r * 1.13 * math.cos(a), .82, -r * 1.13 * math.sin(a))); s.lathe([(.08, -.17), (.17, -.05), (.17, .06), (.07, .17)], 6, (RED, CYAN, GREEN, CYAN, RED)[i // 2])
    for i, c in ((6, CYAN), (7, RED), (8, GREEN)): a = an[i] + math.pi / n; s.at((1.0 * math.cos(a), -.46, -1.0 * math.sin(a)), ry(90 + math.degrees(a))); s.disc([(.12, -.05), (.12, .02), (.06, .07)], 6, c)
    s.at(); s.arc(B, 1, 195, 255, -.09, 1); return s
def Gear():
    s = Icon(); P = []
    for i in range(8):
        for d, r in ((-17, .76), (-11, 1.04), (11, 1.04), (17, .76)): a = math.radians(i * 45 + d); P.append((r * math.cos(a), r * math.sin(a)))
    W = s.ext(P, -.24, .22, STEEL, .07); Q = s.disc([(.56, .2), (.54, .32), (.36, .32), (.34, .24)], 12, lambda k, i: (90, 104, 160) if k == 2 else mix(STEEL, WHITE, .35), capcol=DARK); s.F += []; s.star(W, 2, UL, .3, (0, 1)); return s
def Gift():
    s = Icon(); W = s.loft([rect(-.86, .76, .76), rect(.16, .80, .80)], PINK)
    for a, b in ((.17, .82), (.82, .17)): s.loft([rect(-.88, a * .97, b * .97), rect(.16, a, b)], GOLD)
    L = s.loft([rect(.10, .92, .92), rect(.40, .92, .92)], mix(PINK, WHITE, .12))
    for a, b in ((.19, .945), (.945, .19)): s.loft([rect(.08, a, b), rect(.425, a, b)], GOLD)
    for x in (-1, 1): s.at((0, .42, 0), ry(40)); q = s.ext([(x * p, y) for p, y in ((.02, .0), (.34, .02), (.72, .14), (.78, .42), (.58, .6), (.3, .46))][::x], -.17, .17, GOLD, .05); s.ext([(x * p, y) for p, y in ((.28, .16), (.54, .22), (.58, .36), (.46, .42))][::x], .17, .18, mix(ORANGE, DARK, .3)); s.at()
    s.at((0, .42, 0)); s.lathe([(.14, 0), (.2, .12), (.2, .24), (.12, .34)], 6, YEL); s.at(); s.star(L, 1, DN, .46); return s
def Globe():
    s = Icon(); LAND = [[(-.62, .52), (-.38, .70), (-.02, .74), (.10, .52), (-.08, .40), (-.06, .22), (-.26, .14), (-.34, -.04), (-.50, .08), (-.70, .16)], [(-.24, -.08), (.02, -.02), (.16, -.20), (.06, -.44), (-.06, -.72), (-.20, -.50), (-.34, -.26)], [(.34, .60), (.70, .40), (.80, .04), (.62, -.10), (.60, -.40), (.44, -.52), (.36, -.22), (.22, -.02), (.26, .26), (.44, .34)]]
    s.lathe([(.62, -1.28), (.62, -1.12), (.42, -1.02), (.14, -.98), (.12, -.7)], 8, lambda k, i: BROWN if k < 2 else GOLD); s.at((0, 0, 0), rz(-20)); H = s.ext(cshape(.86, 1.02, -92, 92, 10), -.09, .09, GOLD)
    for y in (-.9, .9): s.box((-.05, y - .12, -.05), (.05, y + .12, .05), ORANGE)
    W = s.lathe([(.80 * math.cos(math.radians(a)) + 1e-4, .80 * math.sin(math.radians(a))) for a in (-90, -62, -36, -12, 12, 36, 62, 90)], 12, (24, 160, 255), 0, caps=(False, False)); s.P = (s.n, LAND, GREEN); s.at(); s.hl(0, 0, .67); return s
def Lock():
    s = Icon(); s.ext(cshape(.36, .60, -6, 186, 8, 0, .42), -.13, .13, STEEL, .04); s.box((-.6, 0, -.13), (-.36, .42, .13), STEEL, .04); s.box((.36, 0, -.13), (.6, .42, .13), STEEL, .04)
    W = s.ext(rrect(-.86, -1.0, .86, .26, .14), -.38, .38, GOLD, .10); s.ext(rrect(-.56, -.76, .56, .04, .12), .37, .42, ORANGE, .02, front=YEL); s.ext(ell(0, -.24, .17, .17, 8), .4, .44, DARK); s.ext([(-.14, -.62), (.14, -.62), (.07, -.3), (-.07, -.3)], .4, .44, DARK); s.star(W, 2, UL, .34); return s
def Magnet():
    s = Icon(); W = s.ext(cshape(.38, .98, 180, 360, 10, 0, -.1), -.28, .28, RED, .09)
    for x in (-1, 1): a, b = sorted((x * .38, x * .98)); q = s.box((a, -.1, -.28), (b, .42, .28), RED, .09); t = s.box((a, .42, -.29), (b, .92, .29), WHITE, .09)
    s.arc(W, 1, 190, 250, .11, .95); return s
def Paw():
    s = Icon(); c = ORANGE; W = s.ext([(-.36, -.94), (0, -.88), (.36, -.94), (.68, -.8), (.74, -.46), (.5, -.1), (.24, .14), (-.24, .14), (-.5, -.1), (-.74, -.46), (-.68, -.8)], -.3, .3, c, .15, front=mix(c, YEL, .35))
    for x, y, a, b, r in ((-.86, .16, .23, .32, 26), (-.34, .62, .25, .36, 8), (.34, .62, .25, .36, -8), (.86, .16, .23, .32, -26)): q = s.ext(ell(x, y, a, b, 8, r), -.24, .24, c, .11, front=mix(c, YEL, .35))
    s.star(W, 2, UL, .34, (0, 1)); return s
def potion(c):
    s = Icon(); g = (176, 214, 255); W = s.lathe([(.36, -1), (.78, -.72), (.92, -.3), (.88, .0), (.62, .34), (.28, .5), (.26, .74)], 8, lambda k, i: c if k < 3 else g); s.lathe([(.34, .66), (.34, .82)], 8, GOLD); K = s.lathe([(.22, .8), (.27, 1.16)], 8, BROWN)
    f = A([[-.12, -.42, 1.2], [.16, -.62, 1.2], [.22, -.3, 1.2]])
    for (x, y, _), r in zip(f, (.12, .09, .07)): s.at((x, y, .86)); s.disc([(r, 0), (r * .6, .04)], 6, mix(c, WHITE, .5))
    s.at(); s.hl(0, -.32, .72); return s
def PotionCoins(): return potion(GOLD)
def PotionDamage(): return potion(RED)
def PotionLuck(): return potion(GREEN)
def PotionSpeed(): return potion(BLUE)
def Sword():
    s = Icon(-42); w = .25; P = A([(-w, -.1), (w, -.1), (w, 1.22), (0, 1.62), (-w, 1.22)]); C = A([(0, -.1), (0, -.1), (0, 1.2), (0, 1.62), (0, 1.2)]); Zc = A([.17, .17, .17, .02, .17]); W = s.loft([np.c_[P, np.full(5, -.02)], np.c_[P, np.full(5, .02)], np.c_[C, Zc]], (206, 220, 250), caps=(True, False))
    q = s.ext([(-.62, -.14), (-.5, -.3), (.5, -.3), (.62, -.14), (.56, .1), (.36, -.04), (-.36, -.04), (-.56, .1)], -.17, .2, GOLD, .06); s.lathe([(.12, -.78), (.12, -.28)], 6, BROWN)
    for y in (-.66, -.5): s.lathe([(.145, y), (.145, y + .07)], 6, ORANGE)
    s.at((0, -.92, 0)); s.disc([(.2, -.14), (.2, .14), (.1, .2)], 6, GOLD); s.disc([(.09, .2), (.05, .25)], 6, RED); s.at((0, 0, .2)).disc([(.11, -.2), (.09, .02), (.04, .06)], 6, RED); s.at(); s.star(W, 1, (.6, 1), .5, (0, 1)); return s
def Ticket():
    s = Icon(); P = []
    for cx, cy, a0 in ((-1.1, -.66, 1), (1.1, -.66, 2), (1.1, .66, 3), (-1.1, .66, 4)): P.append((cx, cy)); P += [(1.1 - .22 * math.cos(math.radians(t)), .22 * math.sin(math.radians(t))) for t in (-90, -45, 0, 45, 90)] if a0 == 2 else [(-1.1 + .22 * math.cos(math.radians(t)), .22 * math.sin(math.radians(t))) for t in (90, 45, 0, -45, -90)] if a0 == 4 else []
    W = s.ext(P, -.16, .14, RED, .05); s.ext(rrect(-.68, -.46, .68, .46, .08), .13, .18, PAPER); q = s.ext(starp(.38, .52), .18, .30, GOLD, .05, front=YEL); s.star(W, 2, UL, .36); return s
def Trophy():
    s = Icon()
    for x in (-1, 1): h = s.ext([(p[0], p[1]) for p in cshape(.30, .46, -72 if x > 0 else 108, 72 if x > 0 else 252, 8, x * .66, .46)], -.09, .09, ORANGE, .03)
    s.loft([rect(-1.16, .60, .60), rect(-.84, .54, .54)], (110, 60, 40)); s.box((-.26, -1.08, .57), (.26, -.92, .61), GOLD); s.lathe([(.36, -.84), (.3, -.74), (.13, -.6), (.13, -.4), (.28, -.28)], 10, ORANGE)
    W = s.lathe([(.24, -.34), (.56, -.06), (.74, .42), (.80, .84), (.90, .84), (.92, 1.02), (.76, 1.02), (.62, .5)], 10, lambda k, i: mix(ORANGE, DARK, .4) if k == 6 else (YEL if k in (4, 5) else GOLD), capcol=mix(ORANGE, DARK, .5)); s.at((-.0, .38, .70), rx(-10)); q = s.ext(starp(.28, .52), 0, .1, WHITE, .03); s.at(); s.star(W, 5, (-.75, -.75), .32); return s
def Wheel():
    s = Icon(); s.ext([(-.78, -1.34), (.78, -1.34), (.3, -.5), (-.3, -.5)], -.2, .0, mix(BLUE, DARK, .3), .05); W = s.disc([(1, -.18), (1, .2), (.86, .24), (.84, .16)], 16, lambda k, i: ORANGE if k == 2 else GOLD, capcol=ORANGE); C = (RED, YEL, GREEN, CYAN, BLUE, VIO, PINK, ORANGE)
    for i in range(8): a = [math.radians(i * 45 + d) for d in (0, 22.5, 45)]; s.ext([(0, 0)] + [(.85 * math.cos(t), .85 * math.sin(t)) for t in a], .1, .17, C[i])
    for i in range(8): a = math.radians(i * 45); s.at((.93 * math.cos(a), .93 * math.sin(a), .22)); s.disc([(.05, 0), (.03, .04)], 6, WHITE)
    s.at(); h = s.disc([(.22, .16), (.22, .3), (.14, .36)], 8, WHITE); q = s.ext([(0, .62), (.2, 1.14), (.1, 1.26), (-.1, 1.26), (-.2, 1.14)], .24, .42, RED, .05); s.arc(W, 1, 90, 215, .12, .955); return s
# ---- shop: every offer has its own picture
def coinat(s, pos, M=None, k=1., star=True):
    m = (np.eye(3) if M is None else M) * k; s.at(pos, m); W = s.disc([(1, -.17), (1, .17), (.80, .17), (.76, .09)], 14, lambda q, i: ORANGE if q == 2 else GOLD, capcol=YEL)
    if star: s.ext(starp(.52, .52), .09, .22, ORANGE, .04, front=GOLD)
    s.at(); return W
FLAT = rx(-90)
def stack(s, x, z, n, k=.5, y=-.9):
    for i in range(n): W = coinat(s, (x + .03 * math.sin(i * 2.3), y + i * .36 * k, z + .03 * math.cos(i * 3.1)), FLAT @ rz(i * 25), k, i == n - 1)
    return W
def spark(s, x, y, z, k=.2, col=WHITE): s.at((x, y, z)); s.ext([(0, k), (k * .22, k * .22), (k, 0), (k * .22, -k * .22), (0, -k), (-k * .22, -k * .22), (-k, 0), (-k * .22, k * .22)][::-1], 0, .04, col); s.at()
def sack(s, col, tie):
    W = s.lathe([(.62, -.98), (.98, -.72), (1.06, -.3), (.9, .12), (.56, .42), (.3, .56)], 10, col); s.lathe([(.34, .5), (.38, .6), (.34, .7)], 10, tie); s.lathe([(.28, .68), (.52, 1.02), (.40, 1.0), (.2, .8)], 10, lambda k, i: mix(col, DARK, .4) if k == 2 else col, caps=(True, True), capcol=mix(col, DARK, .5)); return W
def openchest(s, col, band=GOLD):
    w, d = 1.0, .66; B = s.loft([rect(-.8, w * .94, d * .94), rect(-.06, w, d)], col, capcol=mix(col, DARK, .6)); G = s.loft([rect(-.12, w + .06, d + .06), rect(.06, w + .06, d + .06), rect(.06, w - .1, d - .1)], band)
    P = [(d * math.cos(a), d * .92 * math.sin(a)) for a in [i * math.pi / 5 for i in range(6)]]; T = rx(-62); hinge = A([0, .08, -d])
    def lid(x0, x1, k, c): M = T @ ry(90); s.at(hinge + T @ A([0, 0, d]), M); s.ext([(p[0] * k, p[1] * k) for p in P], x0, x1, c); s.at()
    lid(-w, w, 1, col)
    for x in (-.62, .62): lid(x - .14, x + .14, 1.09, band); s.loft([[(x - .14, -.84, d), (x + .14, -.84, d), (x + .14, -.84, 0), (x - .14, -.84, 0)], [(x - .14, -.1, d * 1.08), (x + .14, -.1, d * 1.08), (x + .14, -.1, 0), (x - .14, -.1, 0)]], band)
    s.ext(rrect(-.18, -.42, .18, .04, .07), d + .02, d + .19, YEL, .04); s.ext(rrect(-.05, -.32, .05, -.1, .02), d + .19, d + .195, DARK); s.star(G, 1, DN, .3); return B
def CoinFew():
    s = Icon(); stack(s, -.5, -.1, 2, .62); stack(s, .62, .1, 1, .62); W = coinat(s, (.12, .22, -.1), rz(-12), .82); s.arc(W, 1, 90, 200, .12); return s
def CoinStack():
    s = Icon(); stack(s, -.72, -.15, 5, .55); stack(s, .02, -.55, 8, .55); stack(s, .74, -.1, 3, .55); W = stack(s, .05, .55, 2, .55); coinat(s, (.95, -.5, .72), rz(14) @ ry(-10), .42); spark(s, -.75, .62, .5); return s
def CoinBag():
    s = Icon(); W = sack(s, mix(BROWN, ORANGE, .35), GOLD); s.at((0, -.3, .98), rx(4)); s.ext(starp(.44, .52), -.1, .12, GOLD, .05, front=YEL); s.at(); coinat(s, (-.98, -.66, .62), rz(10) @ ry(12), .40); stack(s, .98, .62, 2, .40, -.95); coinat(s, (.2, -.84, 1.18), FLAT, .36); s.hl(-.05, -.3, .86); return s
def CoinChest():
    s = Icon(); openchest(s, BROWN); r = np.random.default_rng(4)
    for x, z, y in ((-.62, -.2, .1), (0, -.3, .2), (.62, -.2, .1), (-.35, .16, .2), (.36, .14, .2), (0, 0, .42)): coinat(s, (x, y, z), rx(-58 + r.integers(-14, 14)) @ rz(r.integers(-30, 30)), .40)
    coinat(s, (-.98, -.66, .92), rz(8), .32); coinat(s, (.72, -.9, 1.1), FLAT, .34); spark(s, -1.0, .55, .6, .22); return s
def bar3(s, x, y, z): s.at((x, y, z)); W = s.loft([rect(0, .46, .30), rect(.30, .36, .21)], GOLD, capcol=YEL); s.at(); return W
def CoinKing():
    s = Icon()
    for z in (-.36, .34):
        for x in (-.98, 0, .98): bar3(s, x, -1.05, z)
    for x in (-.5, .5): bar3(s, x, -.73, 0); W = bar3(s, x, -.73, .5)
    W = coinat(s, (0, .28, .05), None, .86); s.arc(W, 1, 90, 215, .12)
    n = 10; an = [i * 2 * math.pi / n for i in range(n)]; ring = lambda q, y: [(q * math.cos(a), 1.12 + (y[i % 2] if isinstance(y, tuple) else y), .05 - q * math.sin(a)) for i, a in enumerate(an)]
    s.loft([ring(.44, -.06), ring(.5, .12), ring(.6, (.56, .2)), ring(.52, (.54, .2)), ring(.42, .1)], lambda k, i: mix(GOLD, DARK, .35) if k == 3 else (ORANGE if k == 0 else GOLD), caps=(True, False))
    for i in range(0, n, 2): s.at((.62 * math.cos(an[i]), 1.72, .05 - .62 * math.sin(an[i]))); s.lathe([(.04, -.1), (.1, 0), (.04, .1)], 6, (RED, CYAN, GREEN, CYAN, RED)[i // 2])
    s.at(); s.gem(-1.0, -.62, .92, .34); s.gem(1.02, -.62, .92, .34, PINK); coinat(s, (.32, -.92, 1.12), FLAT, .30); spark(s, -1.05, .72, .4, .24); spark(s, 1.15, .85, .4, .18); return s
def GemFew():
    s = Icon(); s.gem(-.62, -.3, 0, .62); s.gem(.66, -.34, .1, .58); W = s.gem(.02, .34, -.3, .8); s.star(W, 2, (-.6, -1), .3); return s
def GemStack():
    s = Icon()
    for x, y, z, k in ((-1.02, -.5, -.1, .56), (1.02, -.5, -.1, .56), (0, -.42, -.4, .6), (-.52, .34, -.3, .62), (.54, .34, -.3, .62), (0, 1.0, -.4, .6), (-.5, -.62, .55, .58), (.52, -.62, .55, .58)): W = s.gem(x, y, z, k)
    s.star(W, 2, (-.6, -1), .26); return s
def GemBag():
    s = Icon(); sack(s, VIO, GOLD); s.gem(0, -.24, 1.02, .5); s.gem(-1.0, -.7, .6, .40); s.gem(1.0, -.72, .6, .40, PINK); s.gem(.62, -.86, 1.1, .3, GREEN); s.hl(-.05, -.3, .86); return s
def GemChestOpen():
    s = Icon(); openchest(s, BLUE)
    for x, y, z, k, c in ((-.6, .2, -.1, .42, CYAN), (.6, .2, -.1, .42, PINK), (0, .52, -.25, .52, CYAN), (-.3, .22, .28, .36, VIO), (.32, .22, .28, .36, GREEN)): s.gem(x, y, z, k, c)
    s.gem(-.92, -.66, .98, .34); s.gem(.86, -.7, 1.0, .3, PINK); spark(s, -1.0, .62, .6, .22); return s
def GemKing():
    s = Icon()
    def shard(x, z, h, r, tilt, col): s.at((x, -.8, z), rz(tilt)); W = s.lathe([(r * .7, 0), (r, h * .3), (r * .92, h * .72), (.01, h)], 6, lambda q, i: mix(col, WHITE, .3) if q == 2 else (mix(col, DARK, .12) if i % 2 else col)); s.at(); return W
    s.lathe([(1.06, -1.08), (1.16, -.9), (1.02, -.74)], 12, GOLD); s.lathe([(1.0, -.76), (.8, -.6)], 12, ORANGE)
    shard(-.78, -.1, 1.75, .30, 30, VIO); shard(.80, -.1, 1.75, .30, -30, PINK); shard(-.46, -.4, 2.35, .30, 16, PINK); shard(.5, -.4, 2.35, .30, -16, VIO); shard(-.74, .4, .8, .22, 36, GREEN); shard(.76, .4, .8, .22, -36, GREEN)
    W = s.gem(0, .30, .42, .92); s.star(W, 2, (-.6, -1), .4); spark(s, -.1, 1.55, .3, .24); spark(s, -1.35, .2, .5, .18); return s
def StarterPack():
    s = Icon(); s.loft([rect(-.9, .84, .7), rect(.02, .9, .76), rect(.02, .8, .66)], lambda k, i: RED, capcol=mix(RED, DARK, .6)); s.loft([rect(-.92, .2, .72), rect(.03, .2, .78)], GOLD); s.loft([rect(-.92, .86, .18), rect(.03, .92, .18)], GOLD); s.at((0, -.1, 0)); s.loft([rect(-.02, .98, .84), rect(.16, .98, .84), rect(.16, .82, .68)], mix(RED, PINK, .5)); s.at()
    W = coinat(s, (-.46, .42, .1), rz(16), .52); s.gem(.52, .42, .16, .52)
    s.at((.02, .86, -.36), np.eye(3) * .72); s.lathe([(.36, -1), (.78, -.72), (.92, -.3), (.88, .0), (.62, .34), (.28, .5), (.26, .74)], 8, lambda k, i: GREEN if k < 3 else (176, 214, 255)); s.lathe([(.34, .66), (.34, .82)], 8, GOLD); s.lathe([(.22, .8), (.27, 1.16)], 8, BROWN); s.at()
    s.ext(starp(.34, .52, x=0, y=-.44), .8, .98, GOLD, .05, front=YEL); spark(s, -.95, 1.15, .4, .2); spark(s, .98, 1.35, .4, .18); return s
def PassCoins():
    s = Icon(); coinat(s, (.42, .34, -.42), None, .86); W = coinat(s, (-.3, -.24, .2), None, .92); s.arc(W, 1, 90, 215, .12); return s
def PassGems():
    s = Icon(); s.gem(.46, .36, -.5, .86, PINK); W = s.gem(-.3, -.16, .3, .95); s.star(W, 2, (-.6, -1), .38); return s
def PassLuck():
    s = Icon(); W = s.ext(cshape(.62, 1.06, -58, 238, 14), -.2, .16, GOLD, .08)
    for a in (-20, 12, 52, 90, 128, 168, 200): s.at((.84 * math.cos(math.radians(a)), .84 * math.sin(math.radians(a)), .15)); s.disc([(.075, 0), (.06, .03)], 6, mix(ORANGE, DARK, .4))
    s.at()
    for i in range(4): s.at((0, -.1, .1), rz(45 + i * 90)); q = s.ext([(p[0] * .34, .40 + p[1] * .34) for p in HEART], -.14, .14, GREEN, .07)
    s.at((0, -.1, .1)); s.ext([(-.05, -.1), (.12, -.9), (.27, -.86), (.06, -.05)], -.1, .06, mix(GREEN, DARK, .25), .03); s.disc([(.1, .1), (.1, .2)], 6, YEL); s.at(); s.star(W, 2, (-.2, 1), .3, (0, 1)); return s
def blade(s, a, z, x=0):
    s.at((x, -.1, z), rz(a)); w = .2; P = A([(-w, -.3), (w, -.3), (w, 1.0), (0, 1.32), (-w, 1.0)]); C = A([(0, -.3), (0, -.3), (0, 1.0), (0, 1.32), (0, 1.0)]); Zc = A([.15, .15, .15, .02, .15]); W = s.loft([np.c_[P, np.full(5, -.02)], np.c_[P, np.full(5, .02)], np.c_[C, Zc]], (206, 220, 250), caps=(True, False))
    s.ext([(-.5, -.34), (-.4, -.48), (.4, -.48), (.5, -.34), (.44, -.16), (-.44, -.16)], -.15, .18, GOLD, .05); s.lathe([(.1, -.9), (.1, -.46)], 6, BROWN); s.at((x, -.1, z), rz(a)); s.ext(ell(0, -1.0, .16, .16, 6), -.14, .14, GOLD, .04); s.at(); return W
def PassDamage():
    s = Icon(); blade(s, -42, -.2); W = blade(s, 42, .14); s.star(W, 1, (-.6, 1), .4, (0, 1)); s.at((0, .06, .36)); s.ext([(0, -.52), (.4, -.2), (.42, .34), (0, .5), (-.42, .34), (-.4, -.2)], -.12, .14, RED, .07, front=mix(RED, ORANGE, .3)); s.ext(starp(.24, .52, y=.04), .14, .2, YEL, .02); s.at(); return s
def PassSlots():
    s = Paw(); s.G = []; s.at((.78, -.72, .5)); W = s.ext([(-.16, -.48), (.16, -.48), (.16, -.16), (.48, -.16), (.48, .16), (.16, .16), (.16, .48), (-.16, .48), (-.16, .16), (-.48, .16), (-.48, -.16), (-.16, -.16)], -.12, .14, GREEN, .06); s.at(); return s
def eggat(s, pos, k, col, spot, tilt=0):
    s.at(pos, rz(tilt) * k); W = s.lathe([(.3, -.98), (.66, -.72), (.82, -.28), (.76, .2), (.56, .64), (.3, .92), (.01, 1.02)], 12, col)
    for a, y, r in ((-62, -.3, .2), (-118, .1, .18), (-88, .52, .13), (-40, .28, .13)): t = math.radians(a); q = {-.3: .80, .1: .75, .52: .6, .28: .7}[y]; s.at(A(pos) + (rz(tilt) * k) @ A([q * math.cos(t), y, -q * math.sin(t)]), (rz(tilt) @ ry(90 + a)) * k); s.disc([(r, -.05), (r * .9, .05)], 7, spot)
    s.at(); return W
def PassTriple():
    s = Icon(); eggat(s, (-.7, -.1, -.3), .82, CYAN, WHITE, 12); eggat(s, (.7, -.1, -.3), .82, PINK, YEL, -12); W = eggat(s, (0, -.2, .45), .95, YEL, ORANGE); s.hl(-.12, .12, .52, .1); return s
def PassFast():
    s = Icon(); eggat(s, (.12, .1, -.1), 1.05, VIO, PINK, -10); s.at((-.34, -.34, .95), np.eye(3) * .62); W = s.ext([(-.62, -1.12), (.70, .16), (.10, .20), (.52, 1.1), (-.22, 1.1), (-.62, -.08), (-.06, -.12)], -.26, .26, GOLD, .09, front=YEL); s.at()
    for i, y in enumerate((.42, .02, -.42)): s.box((-1.5 + .12 * i, y - .05, -.1), (-.98 + .12 * i, y + .05, .0), WHITE)
    return s
def PassVIP():
    s = Icon()
    for x in (-1, 1): s.ext([(x * p, y) for p, y in ((.06, -.3), (.66, -.42), (.86, -1.3), (.5, -1.12), (.26, -1.42))][::x], -.14, .0, RED if x < 0 else mix(RED, DARK, .2), .04)
    P = [(r * math.cos(math.radians(i * 15)), .1 + r * math.sin(math.radians(i * 15))) for i in range(24) for r in ((1.0 if i % 2 else .88),)]; W = s.ext(P, -.1, .16, VIO, .06); s.at((0, .1, 0)); s.disc([(.7, .1), (.7, .24), (.58, .24), (.56, .18)], 14, lambda k, i: ORANGE if k == 2 else GOLD, capcol=mix(VIO, DARK, .2)); s.ext([(-.40, -.26), (.40, -.26), (.48, .26), (.2, .02), (0, .38), (-.2, .02), (-.48, .26)], .18, .32, YEL, .04); s.at(); s.arc(W, 1, 100, 190, .1); return s
def withpot(c, f):
    s = potion(c); s.G = []; f(s); s.at(); s.hl(0, -.32, .72); return s
def BoostLuck():
    def f(s):
        for i in range(4): s.at((.62, -.62, 1.0), rz(45 + i * 90)); s.ext([(p[0] * .30, .34 + p[1] * .30) for p in HEART], -.12, .12, mix(GREEN, YEL, .2), .06)
        s.at((.62, -.62, 1.0)); s.disc([(.1, .08), (.1, .18)], 6, YEL)
    return withpot(GREEN, f)
def BoostCoins(): return withpot(GOLD, lambda s: coinat(s, (.62, -.6, 1.0), None, .56))
def BoostPower():
    def f(s): s.at((.6, -.5, 1.0), np.eye(3) * .62); s.ext([(-.62, -1.12), (.70, .16), (.10, .20), (.52, 1.1), (-.22, 1.1), (-.62, -.08), (-.06, -.12)], -.2, .2, GOLD, .09, front=YEL)
    return withpot(RED, f)
def BoostParty():
    s = Icon()
    for x, y, z, k, c, a in ((-1.0, .1, -.4, .72, RED, 14), (1.0, .1, -.4, .72, BLUE, -14), (-.48, -.2, .4, .8, GREEN, 5), (.5, -.2, .4, .8, GOLD, -5)):
        M = rz(a) * k; s.at((x, y, z), M); s.lathe([(.36, -1), (.78, -.72), (.92, -.3), (.88, .0), (.62, .34), (.28, .5), (.26, .74)], 8, lambda q, i: c if q < 3 else (176, 214, 255)); s.lathe([(.34, .66), (.34, .82)], 8, GOLD); s.lathe([(.22, .8), (.27, 1.16)], 8, BROWN)
    s.at(); spark(s, .05, 1.15, .5, .26, YEL); return s
def hexa(r, a=90): return [(r * math.cos(math.radians(a + i * 60)), r * math.sin(math.radians(a + i * 60))) for i in range(6)]
def Robux():
    s = Icon(); s.V = np.eye(3); s.ext(hexa(1.08), -.1, .0, WHITE, flat=.72); s.ext(hexa(.82), .0, .1, (70, 84, 120), flat=.45); s.ext(hexa(.66), .1, .2, WHITE, flat=.72); s.ext(rrect(-.24, -.24, .24, .24, .03), .2, .3, (70, 84, 120), flat=.45); return s
def Plus(): # fat and soft like in a cartoon: round ends, round inner corners
    s = Icon(); s.V = np.eye(3); w, r, q = .4, .3, .13; arc = lambda x, y, R, a, b, n: [(x + R * math.cos(math.radians(a + (b - a) * i / n)), y + R * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]; P = []
    for k in range(4):
        c, d = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)); P += [(x * c - y * d, x * d + y * c) for x, y in arc(1 - r, -w + r, r, -90, 0, 7) + arc(1 - r, w - r, r, 0, 90, 7) + arc(w + q, w + q, q, 270, 180, 4)]
    s.ext(P, -.2, .16, GREEN, flat=.56); s.ext(ell(-.14, .74, .14, .075, 12, 20), .16, .18, WHITE, flat=.8); return s
# ---- windows of the presents
def Calendar():
    s = Icon(); s.ext(rrect(-.92, -.98, .92, .84, .14), -.26, .10, mix(BLUE, DARK, .3), .05); W = s.ext(rrect(-.84, -.90, .84, .5, .1), .08, .24, WHITE, .05); H = s.ext(rrect(-.92, .34, .92, .90, .14), -.24, .32, RED, .09)
    for x in (-.46, .46): s.ext(rrect(x - .11, .68, x + .11, 1.16, .08), .1, .46, GOLD, .05)
    for i in range(6):
        x, y = (-.5, 0, .5)[i % 3], (.08, -.52)[i // 3]
        if i == 4: continue
        s.ext(rrect(x - .17, y - .17, x + .17, y + .17, .05), .24, .30, mix(BLUE, CYAN, .5), .03)
    s.ext(starp(.36, .54, x=0, y=-.5), .24, .42, GOLD, .05, front=YEL); s.star(H, 2, UL, .4, (0, 1)); return s
def Scroll():
    s = Icon(-8); W = s.ext(rrect(-.70, -.86, .70, .86, .06), -.08, .10, PAPER, .03)
    for y in (.86, -.86):
        s.at((0, y, .02), ry(90)); R_ = s.ext(ell(0, 0, .24, .24, 10), -.86, .86, mix(ORANGE, PAPER, .45)); s.at()
        for x in (-1, 1): s.at((x * .93, y, .02), ry(90)); s.ext(ell(0, 0, .17, .17, 8), -.09, .09, RED); s.at()
    for i, y in enumerate((.42, .0, -.42)):
        s.ext(rrect(-.54, y - .14, -.26, y + .14, .05), .10, .16, WHITE if i == 2 else GREEN, .03); s.ext(rrect(-.12, y - .07, .54, y + .07, .05), .10, .14, (150, 96, 54))
        if i < 2: s.ext([(-.50, y + .02), (-.42, y - .09), (-.40, y - .09), (-.20, y + .15), (-.26, y + .2), (-.41, y + .02), (-.45, y + .07)], .16, .22, WHITE)
    s.star(W, 2, UL, .3, (0, 1)); return s
def Medal():
    s = Icon()
    for x, c in ((-1, BLUE), (1, RED)): s.at((x * .34, .62, -.06), rz(x * -24)); s.ext([(-.27, -.62), (.27, -.62), (.27, .62), (-.27, .62)], -.08, .08, c, .03); s.ext([(-.08, -.62), (.08, -.62), (.08, .62), (-.08, .62)], .08, .10, WHITE); s.at()
    s.at((0, -.36, 0)); W = s.disc([(.80, -.16), (.80, .18), (.63, .18), (.60, .11)], 14, lambda k, i: ORANGE if k == 2 else GOLD, capcol=YEL); q = s.ext(starp(.44, .54), .11, .28, WHITE, .05); s.at(); s.arc(W, 1, 95, 205, .11); return s
def Check():
    s = Icon(); s.V = np.eye(3); W = s.ext([(-.36, -.78), (1.02, .56), (.66, .92), (-.36, -.08), (-.72, .28), (-1.06, -.08)], -.2, .16, GREEN, .07, front=(96, 232, 70)); s.star(W, 2, UL, .24, (0, 1)); return s
N = "Heart Coin Rebirth Gem GemPile GemChest Chest Backpack Bolt Book Boot Cart Clock Clover Crown Gear Gift Globe Lock Magnet Paw PotionCoins PotionDamage PotionLuck PotionSpeed Sword Ticket Trophy Wheel CoinFew CoinStack CoinBag CoinChest CoinKing GemFew GemStack GemBag GemChestOpen GemKing StarterPack PassCoins PassGems PassLuck PassDamage PassSlots PassTriple PassFast PassVIP BoostLuck BoostCoins BoostPower BoostParty Robux Plus Calendar Scroll Medal Check".split()
def one(n):
    im, b = globals()[n]().draw(); f = lambda q: im.convert('RGBa').resize((q, q), Image.LANCZOS, box=(max(b[0], 0), max(b[1], 0), min(b[2], im.width), min(b[3], im.height))).convert('RGBA'); f(256).save(f'out/icons/{n}.png'); return n, f(336), f(124), f(60)
if __name__ == '__main__':
    os.makedirs('out/icons', exist_ok=True); L = sys.argv[1:] or N
    with ProcessPoolExecutor(4) as ex: D = {q[0]: q[1:] for q in ex.map(one, L)}
    BIG = math.ceil(len(N) / 9)
    if L == N:  # first sheets: big pictures, 9 on each; the last ones: middle and small copies of 32 each (see atlas.py and client/Art.luau)
        S = [Image.new('RGBA', (1024, 1024)) for _ in range(BIG + math.ceil(len(N) / 32))]
        for i, n in enumerate(N):
            S[i // 9].paste(D[n][0], (i % 9 % 3 * 341 + 2, i % 9 // 3 * 341 + 2)); q = i % 32; S[BIG + i // 32].paste(D[n][1], (q % 8 * 128 + 2, q // 8 * 128 + 2)); S[BIG + i // 32].paste(D[n][2], (q % 16 * 64 + 2, 512 + q // 16 * 64 + 2))
        for i, x in enumerate(S): x.save(f'out/icons_atlas{i + 1}.png')
        json.dump(N, open('out/icons_atlas.json', 'w')); Image.open('out/icons/Cart.png').save('out/icons/Shop.png')
    p = Image.new('RGB', (1960, 280 * math.ceil(len(L) / 7)), (44, 128, 236))
    for i, n in enumerate(L): a = Image.open(f'out/icons/{n}.png'); p.paste(a, (i % 7 * 280 + 12, i // 7 * 280 + 12), a)
    p.save('preview/icons.jpg', quality=95)
