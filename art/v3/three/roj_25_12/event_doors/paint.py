#!/usr/bin/env python3
"""Rendery świateł (*.f32) -> malowane drzwi. python3 paint.py <raw_heaven> <raw_hell> <katalog wyniku> [heaven hell]
Pędzel, kontur i wycięcie jak w deal_heaven/paint.py; nastrój obu firm = słownik MIX."""
import sys
import cv2, numpy as np
from numba import njit
from PIL import Image
RAWS, OUT = {'heaven': sys.argv[1], 'hell': sys.argv[2]}, sys.argv[3]; WHAT = sys.argv[4:] or ['heaven', 'hell']; RAW = ''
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

W, H = 924, 850
BOX = (246, 40, 678, 640)      # skrzydło wycięte do otworu (x0, y0, x1, y1) – SideDealDoors.LEAF
MIX = {  # amb, key, a (świetlówki / latarnie), emit
    'heaven': (A3(.112, .106, .142), A3(.70, .63, .61), A3(.20, .44, .92) * .40, A3(.80, .92, 1.0)),
    'hell': (A3(.115, .072, .088), A3(.62, .42, .36), A3(1.0, .26, .10) * .80, A3(1.0, .62, .42))}

def tone(r, m, k=1.0):
    a, b, c, e = MIX[m]; s = r['amb'] * a + r['key'] * b * k + r['a_'] * c + r['emit'] * e
    zb = blur(np.where(r['a'] > .5, r['z'], 20), 8); s *= (1 - .45 * np.clip((r['z'] - zb) / .30, 0, 1))[..., None]
    s = srgb(s / (1 + .28 * s)); s = fill(s, r['a']); return s * (1 - .72 * ink(r, 1.05, 5))[..., None]

def get(g):
    n = ('amb', 'key', 'a', 'emit', 'normal', 'depth'); q = {k: np.fromfile(f'{RAW}/{g}_{k}.f32', np.float32).reshape(H, W, 3)[::-1].copy() for k in n}
    q['a_'] = q.pop('a'); a = np.clip(q['depth'][:, :, 1], 0, 1); q['a'] = a; q['z'] = q['depth'][:, :, 0] / np.maximum(a, .05); return q

FINE = ((14, 40, 0, 1.8), (7, 22, .010, 2.0), (3.6, 13, .016, 2.2), (2.0, 8, .024, 2.0), (1.2, 5, .036, 1.8))

def glowing(p, r, m, k=1.0):
    e = np.clip(lum(r['emit']), 0, 1); g = blur(e, 10) * .8 + blur(e, 34) * .9; col = A3(.42, .66, 1.0) if m == 'heaven' else A3(1.0, .36, .14)
    return 1 - (1 - np.clip(p, 0, 1)) * (1 - np.clip(g[..., None] * col * .55 * k, 0, 1))

def door(m):
    global RAW; RAW = RAWS[m]; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); f = get('f'); hole = 1 - f['a']
    s = tone(f, m); s *= (.62 + .38 * step(-20, 230, Y))[..., None] * (1 - .45 * step(690, 850, Y))[..., None]
    s *= (1 - .38 * np.clip(np.hypot((X - W / 2) / 560, (Y - 380) / 560), 0, 1) ** 2)[..., None]
    p = glowing(brush(s, 4, FINE, .6, relief=.08), f, m)
    fog = step(560, 850, Y + 120 * (fbm(W, H, 240, 110, 4, 7) - .5)) * (.2 + .8 * fbm(W, H, 260, 90, 4, 12)) * .5; col = A3(.17, .21, .34) if m == 'heaven' else A3(.25, .11, .12)
    p = p * (1 - fog)[..., None] + col * fog[..., None]
    a = step(.15, .85, f['a']); save(np.dstack([p, a]), f'deal_{m}_door_frame.png')
    x0, y0, x1, y1 = BOX; fr = []
    sh = blur(1 - hole, 16)                                                    # cień futryny na skrzydle
    for i in range(5):
        r = get(f'd{i}'); d = tone(r, m, (1, .86, .62, .40, .30)[i]) * (1 - .75 * np.clip(sh, 0, 1) ** 1.3)[..., None]
        d = glowing(brush(d, 3, FINE, .75, relief=.07), r, m, .8); fr.append(cut(d, r['a'], 9)[y0:y1, x0:x1])
    save(np.concatenate(fr, 1), f'deal_{m}_door_leaf.png')
    if m == 'hell':
        r = get('k'); a, b, c, e = MIX['heaven']; s = r['amb'] * A3(.15, .14, .17) + r['key'] * A3(.62, .56, .56); s = srgb(s / (1 + .3 * s)); s = fill(s, r['a']) * (1 - .6 * ink(r, 1, 5))[..., None]
        save(cut(brush(s, 3, FINE, .8), r['a'], 9)[300:640, 182:742], 'deal_door_lock.png')

for w in WHAT: door(w)
