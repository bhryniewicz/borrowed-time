#!/usr/bin/env python3
"""Rendery świateł (r_*.png) -> namalowane tło i znak studia. python3 paint.py <katalog rob.> <katalog wyniku>"""
import sys
import cv2, numpy as np
from numba import njit
O, OUT = sys.argv[1], sys.argv[2]
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4).astype(np.float32)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-6, None) ** (1 / 2.4) - .055).astype(np.float32)
lum = lambda a: a @ np.array([.3, .5, .2], np.float32)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def fbm(W, H, sx, sy, o=4, seed=0):
    g = np.random.default_rng(seed); r = np.zeros((H, W), np.float32); a = 1.0
    for i in range(o):
        r += a * cv2.resize(g.random((int(H / sy * 2 ** i) + 3, int(W / sx * 2 ** i) + 3)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC); a *= .5
    return (r - r.min()) / (r.max() - r.min())

@njit(cache=True, fastmath=True)
def strokes(cv, hm, src, err, ang, xs, ys, wd, ln, thr, br, jit):
    h, w = err.shape
    for i in range(len(xs)):
        x, y = xs[i], ys[i]; ix, iy = int(x), int(y)
        if err[iy, ix] < thr: continue
        a = ang[iy, ix] + (jit[i, 0] - .5) * .5; ca, sa = np.cos(a), np.sin(a); rw = wd * (.75 + .5 * jit[i, 1]); rl = ln * (.6 + .8 * jit[i, 2]); bend = (jit[i, 3] - .5) * .6 / rl
        R = int(rl + rw + 2); v = 1 + (jit[i, 4] - .5) * .2; tc = 1 + (jit[i, 5] - .5) * .07; bi = int(jit[i, 1] * 997)
        c0, c1, c2 = src[iy, ix, 0] * v * tc, src[iy, ix, 1] * v, src[iy, ix, 2] * v / tc
        for yy in range(max(0, iy - R), min(h, iy + R + 1)):
            for xx in range(max(0, ix - R), min(w, ix + R + 1)):
                dx, dy = xx - x, yy - y; u = dx * ca + dy * sa; q = -dx * sa + dy * ca + bend * u * u
                e = abs(q) / rw; t = abs(u) / rl
                if e > 1.15 or t > 1.1: continue
                b = br[(int((q / rw + 1.2) * 14) + bi) % 512]
                k = min(1., max(0., (1 - e) * rw + .5)) * min(1., max(0., (1 - t * t - .35 * b * (u > 0)) * 3.)) * (.62 + .38 * b)
                if k <= 0: continue
                vv = .94 + .12 * b
                cv[yy, xx, 0] += (c0 * vv - cv[yy, xx, 0]) * k; cv[yy, xx, 1] += (c1 * vv - cv[yy, xx, 1]) * k; cv[yy, xx, 2] += (c2 * vv - cv[yy, xx, 2]) * k
                hm[yy, xx] += (b * (1 - e * .5) - hm[yy, xx]) * k

def paint(s, ids, calm=None, detail=.45, passes=((24, 66, 0, 1.6), (12, 36, .012, 1.7), (6, 19, .022, 1.7), (3, 11, .034, 1.5), (1.6, 6.5, .055, 1.4)), ink=.6, seed=3):
    """Pędzel warstwami od grubego do cienkiego + tusz na granicach brył + grzbiety farby + kilkanaście tonów."""
    H, W = s.shape[:2]; rng = np.random.default_rng(seed); Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
    L = blur(np.log(lum(s) + .02), 1.5); gx, gy = cv2.Sobel(L, 5, 1, 0), cv2.Sobel(L, 5, 0, 1)
    Jx, Jy, Jm = blur(gx * gx - gy * gy, 7), blur(2 * gx * gy, 7), blur(gx * gx + gy * gy, 7); bias = .1 * Jm.mean(); drift = (fbm(W, H, 300, 160, 3, 31) - .5) * 1.4
    ang = (np.arctan2(Jy - bias * np.sin(2 * drift), Jx - bias * np.cos(2 * drift)) * .5 + np.pi / 2).astype(np.float32)
    br = cv2.GaussianBlur(rng.random((1, 512)).astype(np.float32), (0, 0), 1.0); br = ((br - br.min()) / (br.max() - br.min()))[0]
    can, hm = (blur(s, 30) * .9).astype(np.float32), np.zeros((H, W), np.float32)
    for wd, ln, thr, dens in passes:
        src = blur(s, wd * .42); err = blur(np.abs(src - can).max(2) / (.35 + 1.6 * lum(src)), max(1, wd * .4)).astype(np.float32)
        if thr == 0: err[:] = 1
        elif calm is not None: err *= 1 - calm * .6
        m = int(W * H / (wd * ln * 1.6) * dens); strokes(can, hm, src, err, ang, rng.random(m) * (W - 1), rng.random(m) * (H - 1), wd, ln, thr, br, rng.random((m, 6)))
    det = detail if calm is None else (detail * (1 - .7 * calm))[..., None]; p = np.clip(can + (s - blur(s, 2.2)) * det, 0, 1)
    r = hm - blur(hm, 1.6); p *= (1 + np.clip(r - np.roll(r, 1, 0), -.5, .5) * .16)[..., None]
    E = np.zeros((H, W), np.float32); ids = cv2.medianBlur(ids.astype(np.float32), 5)     # bez kropek na stykach brył
    for ax in (0, 1): E = np.maximum(E, (np.abs(ids - np.roll(ids, 1, ax)).max(2) > .01).astype(np.float32))
    wx, wy = (fbm(W, H, 45, 45, 2, 41) - .5) * 5, (fbm(W, H, 45, 45, 2, 42) - .5) * 5; wide = blur(E, 1.9) * 2.2; E = blur(E, .8) * 1.3; n = fbm(W, H, 80, 80, 3, 43)
    E = cv2.remap(E * (1 - n) + wide * n, X + wx, Y + wy, cv2.INTER_LINEAR) * (.40 + 1.0 * step(.3, .75, fbm(W, H, 70, 70, 3, 44))); p *= (1 - ink * np.clip(E, 0, 1))[..., None]
    v = p.max(2, keepdims=True) + 1e-5; q = np.sqrt(v) * 24; f = q - np.floor(q); q = (np.floor(q) + step(.25, .75, f)) / 24; p = p * (.5 + .5 * q * q / v)
    return np.clip(p * (1 + (blur(rng.random((H, W)).astype(np.float32), .8) - .5) * .12)[..., None], 0, 1)

def save(name, rgb, a=None):
    b = (np.clip(rgb, 0, 1)[:, :, ::-1] * 255 + .5).astype(np.uint8)
    cv2.imwrite(f'{OUT}/{name}.png', b if a is None else np.dstack([b, (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)]), [cv2.IMWRITE_PNG_COMPRESSION, 9])

def background():
    W, H = 1920, 1080; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); FX, FY = 960, 612
    small = lambda a: cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA); raw = lambda k: cv2.imread(f'{O}/r_{k}.png')[:, :, ::-1].astype(np.float32) / 255
    amb, key, fill, green = (small(lin(raw(k))) for k in ('amb', 'key', 'fill', 'green')); z = small(raw('depth')[:, :, 0]) * 5 - 3; ids = small(raw('id'))
    d = np.hypot(X - FX, (Y - FY) * 1.05); near = np.exp(-(d / 290) ** 2)[..., None]; far = np.exp(-(d / 540) ** 2)[..., None]
    warm = np.array([1.0, .50, .44], np.float32) * near + np.array([.95, .30, .33], np.float32) * (1 - near)     # różowe przy knocie, dalej ciemna czerwień
    sign = ((X > 445) & (X < 1475) & (Y > 262) & (Y < 535)).astype(np.float32); sign = blur(sign, 2)
    falloff = (.20 + .80 * far) * (.72 + .28 * np.maximum(near, sign[..., None])); c = amb * np.array([.080, .094, .108], np.float32) * (.55 + .45 * step(60, 500, Y))[..., None]
    c += (key * .85 + fill * 1.25) * warm * falloff * (1 + .75 * sign[..., None]); c += green * np.array([.07, .20, .08], np.float32)
    hole = (np.abs(X - 960) < 56) & (np.abs(Y - 914) < 30); bars = lum(small(raw('amb'))) > .06
    c = np.where((hole & ~bars)[..., None], np.array([.030, .095, .034], np.float32) * (.25 + 1.0 * step(886, 946, Y) * (.6 + .8 * fbm(W, H, 40, 24, 2, 61)))[..., None], c)
    ao = np.clip(1 - np.clip(blur(z, 12) - z, 0, .5) * 1.1, .4, 1); c *= ao[..., None]
    n = fbm(W, H, 420, 130, 5, 21); fog = np.clip(n - .22, 0, 1) * (.6 + .9 * step(560, 1080, Y)) * (1 - .8 * sign) + .5 * step(930, 1100, Y) * n
    fc = np.array([.017, .017, .024], np.float32) + np.exp(-(d / 520) ** 2)[..., None] * np.array([.055, .012, .015], np.float32)
    fog = np.clip(fog, 0, 1); c = c * (1 - .8 * fog)[..., None] + fc * fog[..., None] * 1.1
    c += (np.exp(-(d / 62) ** 2) * .22 + np.exp(-(d / 190) ** 2) * .075)[..., None] * np.array([1, .20, .19], np.float32)     # stała poświata płomienia
    c *= (1 - .80 * step(.38, 1.05, np.hypot((X - 960) / 1080, (Y - 560) / 700)))[..., None]
    s = np.clip(srgb(c * 1.15), 0, 1); s = np.clip(s * .97 + np.array([.043, .040, .050], np.float32), 0, 1)
    calm = blur(((X > 480) & (X < 1440) & (Y > 285) & (Y < 515)).astype(np.float32), 14)     # pole na nazwę: spokojniejszy pędzel
    s = s * (1 - .45 * calm[..., None]) + blur(s, 9) * .45 * calm[..., None]
    reach = .12 + .58 * step(.02, .16, blur(lum(s), 24)); p = paint(s.astype(np.float32), ids, calm, ink=reach); save('studio_b_bg', p); return p

def mark():
    im = cv2.imread(f'{O}/r_m_lit.png', cv2.IMREAD_UNCHANGED).astype(np.float32) / 255; W, H = 640, 800; im = cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA)
    a = im[:, :, 3]; s = im[:, :, 2::-1] / np.maximum(a, .02)[..., None]; ids = cv2.resize(cv2.imread(f'{O}/r_m_id.png')[:, :, ::-1].astype(np.float32) / 255, (W, H), interpolation=cv2.INTER_AREA)
    Y, X = np.mgrid[0:H, 0:W].astype(np.float32); d = np.hypot(X - 322, Y - 372); inn = np.exp(-(d / 210) ** 2)[..., None]; c = lin(np.clip(s, 0, 1))
    c = c * .52 * np.array([.95, .93, 1.0], np.float32) * (1 - .3 * step(300, 800, Y))[..., None]; c = c * (1 + .5 * inn) + inn * np.array([.035, .003, .005], np.float32) + np.exp(-(d / 70) ** 2)[..., None] * np.array([.20, .022, .024], np.float32)
    g = np.clip(srgb(c), 0, 1); m = a > .5; g[~m] = np.array([.08, .075, .09], np.float32)
    p = paint(g.astype(np.float32), ids, None, .4, ((16, 44, 0, 1.6), (8, 24, .012, 1.8), (4, 13, .022, 1.8), (2.2, 8, .035, 1.5)), .75, 5)
    from tape import flame                                        # ten sam płomień co w taśmie (klatka pętli)
    f = flame(6, 260, 312, 1.55); y0, x0 = 432 - int(312 * .845), 322 - 130; fa = f[:, :, 3:]; q = p[y0:y0 + 312, x0:x0 + 260]; q[:] = q * (1 - fa) + f[:, :, :3] * fa
    wob = lambda sd: (fbm(W, H, 40, 40, 2, sd) - .5) * 5
    aa = cv2.remap(cv2.dilate(a, np.ones((5, 5))), X + wob(51), Y + wob(52), cv2.INTER_LINEAR); edge = np.clip(aa - cv2.remap(cv2.erode(a, np.ones((3, 3))), X + wob(51), Y + wob(52), cv2.INTER_LINEAR), 0, 1)
    p = p * (1 - .85 * edge)[..., None] + np.array([.051, .047, .059], np.float32) * (.85 * edge)[..., None]                       # nierówny obrys tuszem
    ys, xs = np.where(aa > .02); y0, y1, x0, x1 = ys.min() - 4, ys.max() + 5, xs.min() - 4, xs.max() + 5; save('studio_b_mark', p[max(y0, 0):y1, max(x0, 0):x1], blur(aa, .7)[max(y0, 0):y1, max(x0, 0):x1])

if __name__ == '__main__': background(); mark()
