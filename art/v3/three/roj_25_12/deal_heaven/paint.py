#!/usr/bin/env python3
"""Rendery świateł (*.f32) -> ilustracja malowana. python3 paint.py <raw> <katalog wyniku> [rep booth seal]
Pędzel (strokes) z bg3d_a/paint.py; mieszanie świateł = pokrętła nastroju w rep()/booth()/seal()."""
import sys
import cv2, numpy as np
from numba import njit
from PIL import Image
RAW, OUT = sys.argv[1], sys.argv[2]; WHAT = sys.argv[3:] or ['rep', 'booth', 'seal']
A3 = lambda *c: np.array(c, np.float32)
HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
VOID = HEX('#1b1a1d')
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4).astype(np.float32)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-6, None) ** (1 / 2.4) - .055).astype(np.float32)
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
lum = lambda a: a @ A3(.3, .5, .2)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def fbm(w, h, sx, sy, o=4, seed=0):
    g = np.random.default_rng(seed); r = np.zeros((h, w), np.float32); a = 1.0
    for i in range(o):
        r += a * cv2.resize(g.random((int(h / sy * 2 ** i) + 3, int(w / sx * 2 ** i) + 3)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); a *= .5
    return (r - r.min()) / (r.max() - r.min())

@njit(cache=True, fastmath=True)
def strokes(cv, hm, src, err, ang, xs, ys, wd, ln, thr, br, jit):
    h, w = err.shape; cnt = 0
    for i in range(len(xs)):
        x, y = xs[i], ys[i]; ix, iy = int(x), int(y)
        if err[iy, ix] < thr: continue
        cnt += 1; a = ang[iy, ix] + jit[i, 0] * .35; ca, sa = np.cos(a), np.sin(a); rw = wd * (.75 + .5 * jit[i, 1]); rl = ln * (.6 + .8 * jit[i, 2]); bend = (jit[i, 3] - .5) * .5 / rl
        R = int(rl + rw + 2); v = 1 + (jit[i, 4] - .5) * .16; tc = 1 + (jit[i, 5] - .5) * .05; bi = int(jit[i, 1] * 997)
        c0, c1, c2 = src[iy, ix, 0] * v * tc, src[iy, ix, 1] * v, src[iy, ix, 2] * v / tc
        for yy in range(max(0, iy - R), min(h, iy + R + 1)):
            for xx in range(max(0, ix - R), min(w, ix + R + 1)):
                dx, dy = xx - x, yy - y; u = dx * ca + dy * sa; q = -dx * sa + dy * ca + bend * u * u
                e = abs(q) / rw; t = abs(u) / rl
                if e > 1.15 or t > 1.1: continue
                b = br[(int((q / rw + 1.2) * 14) + bi) % 512]
                k = min(1., max(0., (1 - e) * rw + .5)) * min(1., max(0., (1 - t * t - .35 * b * (u > 0)) * 3.)) * (.62 + .38 * b)
                if k <= 0: continue
                vv = .95 + .1 * b
                cv[yy, xx, 0] += (c0 * vv - cv[yy, xx, 0]) * k; cv[yy, xx, 1] += (c1 * vv - cv[yy, xx, 1]) * k; cv[yy, xx, 2] += (c2 * vv - cv[yy, xx, 2]) * k
                hm[yy, xx] += (b * (1 - e * .5) - hm[yy, xx]) * k
    return cnt

def layers(g, names, w, h):
    r = {n: np.fromfile(f'{RAW}/{g}_{n}.f32', np.float32).reshape(h, w, 3)[::-1].copy() for n in names}
    a = np.clip(r['depth'][:, :, 1], 0, 1); r['a'] = a; r['z'] = r['depth'][:, :, 0] / np.maximum(a, .05); return r

def ink(r, k=1.0, seed=1):
    """Kontur jak piórko: skoki głębi + załamania normalnych, lekko drżący i przerywany."""
    z, a, n = r['z'], r['a'], r['normal']; h, w = z.shape; e = np.zeros((h, w), np.float32)
    for ax in (0, 1): e = np.maximum(e, step(.05, .22, np.abs(z - np.roll(z, 1, ax))) * (a > .5)); e = np.maximum(e, .55 * step(.40, .95, np.linalg.norm(n - np.roll(n, 1, ax), axis=2)) * (a > .9))
    e = blur(e, .7) * 1.5; Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    e = cv2.remap(e, X + (fbm(w, h, 40, 40, 2, seed) - .5) * 2.4, Y + (fbm(w, h, 40, 40, 2, seed + 1) - .5) * 2.4, cv2.INTER_LINEAR)
    return np.clip(e, 0, 1) * (.45 + .75 * fbm(w, h, 60, 60, 3, seed + 2)) * k

def brush(s, seed=3, sizes=((22, 62, 0, 1.6), (11, 34, .010, 1.7), (5.5, 18, .020, 1.7), (2.8, 10, .032, 1.5), (1.5, 6, .055, 1.4)), detail=.5, drift_k=1.1, relief=.13):
    h, w = s.shape[:2]; rng = np.random.default_rng(seed); s = np.clip(s, 0, 1).astype(np.float32)
    L = blur(np.log(lum(s) + .02), 1.5); gx, gy = cv2.Sobel(L, 5, 1, 0), cv2.Sobel(L, 5, 0, 1)
    Jx, Jy, Jm = blur(gx * gx - gy * gy, 5), blur(2 * gx * gy, 5), blur(gx * gx + gy * gy, 5); bias = .10 * Jm.mean(); dr = (fbm(w, h, 300, 160, 3, 31) - .5) * drift_k
    ang = (np.arctan2(Jy - bias * np.sin(2 * dr), Jx - bias * np.cos(2 * dr)) * .5 + np.pi / 2).astype(np.float32)
    br = cv2.GaussianBlur(rng.random((1, 512)).astype(np.float32), (0, 0), 1.0); br = ((br - br.min()) / (br.max() - br.min()))[0]
    can = (blur(s, 30) * .9).astype(np.float32); hm = np.zeros((h, w), np.float32)
    for wd, ln, thr, dens in sizes:
        src = blur(s, wd * .42).astype(np.float32); err = blur(np.abs(src - can).max(2) / (.35 + 1.6 * lum(src)), max(1, wd * .4)).astype(np.float32)
        if thr == 0: err[:] = 1
        m = int(w * h / (wd * ln * 1.6) * dens); strokes(can, hm, src, err, ang, rng.random(m) * (w - 1), rng.random(m) * (h - 1), wd, ln, thr, br, rng.random((m, 6)))
    p = can + (s - blur(s, 2.2)) * detail; d = hm - blur(hm, 1.6)
    p = p * (1 + np.clip(d - np.roll(d, 1, 0), -.5, .5) * relief)[..., None]
    v = p.max(2, keepdims=True) + 1e-5; q = np.sqrt(np.clip(v, 1e-5, 4)) * 24; f = q - np.floor(q); q = (np.floor(q) + step(.25, .75, f)) / 24; p = p * (.55 + .45 * q * q / v)
    cnv = blur(rng.random((h, w)).astype(np.float32), .8); return np.clip(p * (1 + (cnv - .5) * .09)[..., None], 0, 1)

def fill(c, a, it=40):
    """Kolor wyciągnięty poza sylwetkę, żeby pędzel nie ciągnął czerni na brzeg."""
    k = np.clip(a, 0, 1)[..., None]; out = c * 1.0; acc, w = c * 1.0, k * 1.0
    for s in (2, 5, 12, 30, 80): b, bw = blur(c, s), blur(k[..., 0], s)[..., None]; out = np.where(k > .98, out, np.where(bw > .02, b / np.maximum(bw, .02), out)) if s == 2 else np.where((k > .98) | (done > 0), out, b / np.maximum(bw, .02)); done = (bw > .02).astype(np.float32) if s == 2 else np.maximum(done, bw > .02)
    return out

def cut(p, a, seed=9, line=1.7):
    """RGBA: malowany środek + ciemny kontur VOID na zewnątrz sylwetki, brzeg minimalnie nierówny."""
    h, w = a.shape; Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    a = cv2.remap(a, X + (fbm(w, h, 26, 26, 2, seed) - .5) * 1.8, Y + (fbm(w, h, 26, 26, 2, seed + 1) - .5) * 1.8, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    a = step(.15, .85, a); big = cv2.dilate(a, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))); big = np.clip(blur(big, .8), 0, 1) * (line > 0); al = np.maximum(a, big)
    c = p * a[..., None] + VOID * .75 * (1 - a[..., None]); return np.dstack([c, al])

def save(x, name):
    Image.fromarray((np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{OUT}/{name}', optimize=True); print(name, x.shape[1::-1])

def rep():
    fr = []
    for m in (0, 1):
        r = layers(f'm{m}', ('amb', 'key', 'volt', 'lamp', 'fill', 'emit', 'normal', 'depth'), 520, 640); k = (1.0, .22)[m]
        Y, X = np.mgrid[0:640, 0:520].astype(np.float32)
        back = step(17.35, 17.75, r['z']); c = r['amb'] * A3(.125, .125, .19) + r['key'] * A3(.95, .88, .90) + r['volt'] * A3(.10, .34, .85) * .70 + r['fill'] * A3(.05, .035, .075) + r['lamp'] * A3(.70, .88, 1.15) * .55 * k + r['emit'] * (1.05 if m == 0 else .9)
        zb = blur(np.where(r['a'] > .5, r['z'], 18.5), 9); ao = 1 - .5 * np.clip((r['z'] - zb) / .35, 0, 1); c *= (ao * (1 - .52 * back))[..., None]   # zagłębienia i skrzydła ciemniejsze
        nx = blur(r['normal'], 1.2)[..., 0] * 2 - 1; c *= (1.10 - .62 * step(-.05, .85, nx) * (r['a'] > .5))[..., None]                  # cień po prawej
        q = lum(c); c *= np.clip((q + .01) / (blur(q, 7) + .01), .35, 1.8)[..., None] ** (1.1 * back + .25)[..., None]        # rysunek piór
        c *= (.42 + .58 * step(640, 330, Y))[..., None]                                            # ku ladzie gaśnie
        s = srgb(np.clip(c, 0, 4) / (1 + .22 * np.clip(c, 0, 4))); s = (s - .02) * 1.03
        s = fill(s, r['a']); s = s * (1 - .74 * ink(r, 1.15, 5))[..., None]
        p = brush(s, 3, ((14, 40, 0, 1.8), (7, 22, .010, 2.0), (3.6, 13, .016, 2.2), (2.0, 8, .024, 2.0), (1.2, 5, .036, 1.8)), .85, relief=.06)
        # poświata świetlówki
        g = blur(np.clip(lum(r['emit']), 0, 1), 9) + .8 * blur(np.clip(lum(r['emit']), 0, 1), 26); p = 1 - (1 - np.clip(p, 0, 1)) * (1 - np.clip(g[..., None] * A3(.42, .66, 1.0) * (.55 if m == 0 else .22), 0, 1))
        o = cut(p, r['a'], 9); sh = blur(np.roll(r['a'], 9, 0), 6) * step(610, 618, Y) * step(639, 626, Y) * .62               # cień rękawów na blacie
        o[..., :3] = np.where((o[..., 3:] < sh[..., None]), VOID * .6, o[..., :3]); o[..., 3] = np.maximum(o[..., 3], sh)
        t = np.clip((Y - 622) / 17, 0, 1); o[..., :3] *= (1 - .75 * t ** 2 * (Y > 622))[..., None]; o[..., 3] *= step(1.06, .94, np.hypot((X - 258) / 62, t * .98)) * (Y > 622) + (Y <= 622)   # dłonie zaokrąglone u dołu kadru
        fr.append(o)
    save(np.concatenate(fr, 1), 'deal_heaven_rep.png')

def booth():
    W, H = 1400, 1080; r = layers('b', ('amb', 'key', 'volt', 'disc', 'far', 'emit', 'normal', 'depth'), W, H); Y, X = np.mgrid[0:H, 0:W].astype(np.float32); z = r['z']
    n = fbm(W, H, 420, 160, 5, 21); n2 = fbm(W, H, 160, 60, 4, 44)
    kiosk = step(790, 660, X)                                                                    # biel stoiska / mrok lochu
    c = r['amb'] * A3(.10, .098, .145) * (.55 + .45 * kiosk)[..., None] + r['key'] * A3(.37, .325, .32) * (.35 + .65 * kiosk)[..., None] + r['volt'] * A3(.13, .42, 1.0) * .22 + r['disc'] * A3(.34, .52, .88) * .26 + r['far'] * A3(.55, .72, 1.0) * .26 + r['emit'] * A3(.80, .92, 1.0) * np.where((X > 170) & (X < 545), .40, .85)[..., None]
    deep = step(24.5, 27.5, z); c *= (1 - .62 * deep * (X > 900))[..., None]
    c *= (.50 + .50 * step(-60, 260, Y))[..., None] * (1 - .35 * step(980, 1090, Y))[..., None]
    c *= (1 - .52 * np.exp(-(((X - 310) / 230) ** 2 + ((Y - 700) / 230) ** 2)))[..., None]         # spokojniej za tułowiem
    # mgła: ławica przy posadzce, wypływa spod lady na prawo + zimny dym wokół tarczy
    wv = fbm(W, H, 230, 120, 4, 77); low = step(880, 1100, Y + 190 * (wv - .45)) * (.12 + .88 * step(690, 860, X)); fog = np.clip(low * (.25 + .95 * step(.25, .75, wv)), 0, .9)
    c = c * (1 - .42 * fog)[..., None] + (fog * (.35 + .65 * step(1420, 700, X)))[..., None] * A3(.048, .070, .125)
    far = np.clip(n - .38, 0, 1) * step(23.5, 26, z) * step(620, 760, X); c += far[..., None] * A3(.020, .028, .055) * step(1400, 700, X)[..., None]
    puff = lambda x, y, sx, sy: np.exp(-(((X - x) / sx) ** 2 + ((Y - y) / sy) ** 2))
    c += ((puff(310, 395, 210, 210) * .055 + puff(-32 + 0, 480, 70, 330) * .05 + puff(652, 480, 80, 330) * .06) * (.5 + n))[..., None] * A3(.42, .68, 1.15)
    for x, y in ((860, 255), (1290, 220)): c += (puff(x, y, 120, 120) * .035 + puff(x, y, 48, 48) * .10)[..., None] * A3(.55, .78, 1.1)
    s = srgb(c / (1 + .30 * c)); s = s * (1 - .55 * ink(r, 1, 5))[..., None]
    s = s * .985 + A3(.030, .024, .040)                                                           # fioletowa czerń jak w Dziale Umów
    p = brush(s, 4, detail=.42)
    fade = step(1398, 1130, X + 46 * (n2 - .5) * step(1130, 1260, X)); save(np.dstack([p, fade]), 'deal_heaven_booth.png')

def seal():
    fr = []
    for i in range(3):
        r = layers(f'f{i}', ('amb', 'key', 'fill', 'emit', 'normal', 'depth'), 240, 240)
        hb = blur(np.where(r['a'] > .5, -r['z'], -60.1), 7); cav = 1 - np.clip((hb + r['z']) / .07, -.55, 1) * (.50 if i != 1 else .12) * (r['a'] > .9); c = (r['amb'] * A3(.34, .33, .42) + r['key'] * A3(1.0, .92, .88)) * cav[..., None] + r['fill'] * A3(.10, .16, .30); s = srgb(c / (1 + .18 * c)); s = fill(s, r['a']) * (1 - .5 * ink(r, 1, 5))[..., None]
        p = brush(s, 3, ((9, 26, 0, 1.8), (4.5, 14, .010, 2.0), (2.4, 9, .016, 2.2), (1.3, 5, .024, 2.2)), .7); q = cut(p, r['a'], 9)
        fr.append(q)
    save(np.concatenate(fr, 1), 'deal_heaven_seal.png')

for w in WHAT: globals()[w]()
