#!/usr/bin/env python3
"""Rendery świateł (r_*.png) -> wersja malowana i pikselowa. python3 paint.py <katalog roboczy> <katalog wyniku> [--sam-kadr]"""
import sys
import cv2, numpy as np
from numba import njit
O, OUT = sys.argv[1], sys.argv[2]; W, H = 1548, 1080
REF = __file__.rsplit('/art/', 1)[0] + '/assets/sprites/v3/cellar/cellar_floor_v4.png'
rng = np.random.default_rng(3)
raw = lambda k: cv2.imread(f'{O}/r_{k}.png')[:, :, ::-1].astype(np.float32) / 255
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-6, None) ** (1 / 2.4) - .055)
small = lambda a: cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA)
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
Y, Xp = np.mgrid[0:H, 0:W].astype(np.float32)
def fbm(sx, sy, o=4, seed=0):
    g = np.random.default_rng(seed); r = np.zeros((H, W), np.float32); a = 1.0
    for i in range(o):
        r += a * cv2.resize(g.random((int(H / sy * 2 ** i) + 3, int(W / sx * 2 ** i) + 3)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC); a *= .5
    return (r - r.min()) / (r.max() - r.min())
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

# ---------- światła (pokrętła nastroju) ----------
amb, green, red, mir = (small(lin(raw(k)).astype(np.float32)) for k in ('amb', 'green', 'red', 'mirror'))
dep = raw('depth'); z = small(np.round(dep[:, :, 0] * 255) + dep[:, :, 1]) / 255 * 24 - 6; hgt = small(dep[:, :, 2]) * 5
idr = raw('id'); lum = lambda a: a @ np.array([.3, .5, .2], np.float32)
floorz = step(.2, .9, z) * (hgt < .12)
deep = np.exp(np.minimum(z + .15, 0) * .50)                               # głąb łuków tonie w mroku
ao = np.clip(1 - np.clip(blur(z, 9) - z, 0, .5) * 1.3 * (z < .8), .35, 1) * (1 - .45 * np.exp(-((z - .5) / .55) ** 2) * (hgt < .3))
wallk = np.where(z < .75, .50 + .14 * step(120, 330, Y), .60)
cool = fbm(420, 200, 3, 5)
c = amb * .74 * (wallk * deep * ao * (.72 + .5 * cool))[..., None] * np.array([.88, .93, .98], np.float32)
g = green * np.array([1.0, 1.0, .95], np.float32); c += g * (.62 - .13 * floorz)[..., None] * ao[..., None] * (.10 + .90 * step(.12, .95, deep))[..., None]
r = red * np.array([.95, 1.0, 1.25], np.float32); c += r * (.52 - .24 * floorz)[..., None]
flame = (lum(amb) > .3) & (amb[..., 0] > amb[..., 2] * 2.2)
# ---------- kałuże: odbicie ze sceny lustrzanej ----------
wob = (fbm(60, 9, 3, 8) - .5) * 14; m2 = cv2.remap(mir, Xp + wob, Y + wob * .4, cv2.INTER_LINEAR); m2 = cv2.GaussianBlur(m2, (0, 0), 1.2, sigmaY=5)
import json
geo = json.load(open(f'{O}/geo.json')); f0 = 82 * 44
prj = lambda x, zz: (740 + x * f0 / (44 - zz), 330 + 18.3 * f0 * (1 / (44 - zz) - 1 / 44))
pm = np.zeros((H, W), np.float32)
for p in geo['puddles']: cv2.fillPoly(pm, [np.array([prj(*q) for q in p], np.float32).round().astype(np.int32)], 1.0)
pm = np.clip(blur(pm, 2.0) * 1.1 + (fbm(26, 12, 2, 9) - .5) * .9 * (blur(pm, 7) > .04), 0, 1); pm = blur(step(.35, .6, pm), 1.0) * (hgt < .14)
rim = np.clip(blur(pm, 1.6) - blur(pm, 4), 0, 1) * 2
m2 = m2 / (1 + 7 * lum(m2))[..., None]; refl = m2 * np.array([.62, .55, .72], np.float32) + np.array([.010, .010, .017], np.float32) + (g + r * .4) * .22
c = c * (1 - .85 * pm[..., None]) + refl * (.85 * pm)[..., None]; c += (rim * (.010 + lum(c) * .7))[..., None] * np.array([.9, .95, 1.1], np.float32)
# ---------- mgła, poświaty, winieta ----------
def glow(x, y, sx, sy, col, k): return np.exp(-(((Xp - x) / sx) ** 2 + ((Y - y) / sy) ** 2))[..., None] * np.array(col, np.float32) * k
n = fbm(330, 90, 5, 21); mist = np.clip(n - .42, 0, 1) * 1.7
edge = np.clip(1.15 * np.exp(-(Xp / 190) ** 2) * step(480, 760, Y) + 1.0 * np.exp(-((Xp - 1500) / 260) ** 2) * step(350, 520, Y) + .5 * np.exp(-((Y - 400) / 55) ** 2) * step(560, 760, Xp) + .5 * step(960, 1090, Y), 0, 1.2)
c = c * (1 - .55 * mist * edge)[..., None] + (mist * edge)[..., None] * np.array([.030, .027, .052], np.float32)
c += glow(140, 230, 95, 150, (.35, 1, .5), .012) + glow(230, 385, 190, 60, (.4, 1, .45), .012) * (n + .3)[..., None]
for x, y, s, k in ((688, 235, 85, .05), (1392, 235, 75, .045), (1250, 150, 110, .06), (1240, 390, 150, .008)): c += glow(x, y, s, s, (1, .13, .13), k)
vig = 1 - .42 * step(.70, 1.25, np.hypot((Xp - 720) / 860, (Y - 560) / 640)); c *= (vig * (.55 + .45 * step(-40, 130, Y)))[..., None]
# spokojna podłoga pod pułapkami: mniej kontrastu w środku pola
s = np.clip(srgb(c), 0, 1).astype(np.float32); calm = (floorz * step(400, 520, Y))[..., None] * (.20 + .42 * fbm(380, 170, 3, 77))[..., None]
s = s * (1 - calm) + (blur(s, 16) * .96) * calm
s = np.clip(s, 0, 1).astype(np.float32)
cv2.imwrite(f'{O}/kadr.png', (s[:, :, ::-1] * 255).astype(np.uint8))

# ---------- pędzel ----------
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
L = blur(np.log(lum(s) + .02), 1.5); gx, gy = cv2.Sobel(L, 5, 1, 0), cv2.Sobel(L, 5, 0, 1)
Jx, Jy, Jm = blur(gx * gx - gy * gy, 7), blur(2 * gx * gy, 7), blur(gx * gx + gy * gy, 7)
bias = .10 * Jm.mean(); drift = (fbm(300, 160, 3, 31) - .5) * 1.1            # gdzie brak krawędzi – pędzel idzie prawie poziomo
ang = (np.arctan2(Jy - bias * np.sin(2 * drift), Jx - bias * np.cos(2 * drift)) * .5 + np.pi / 2).astype(np.float32)
br = cv2.GaussianBlur(rng.random((1, 512)).astype(np.float32), (0, 0), 1.0); br = (br - br.min()) / (br.max() - br.min()); br = br[0]
can = (blur(s, 30) * .9).astype(np.float32); hm = np.zeros((H, W), np.float32)
for wd, ln, thr, dens in ((22, 62, 0, 1.6), (11, 34, .010, 1.7), (5.5, 18, .020, 1.7), (2.8, 10, .032, 1.5), (1.5, 6, .055, 1.4)):
    src = blur(s, wd * .42); src = src.astype(np.float32); ref = np.abs(src - can); err = blur(ref.max(2) / (.35 + 1.6 * lum(src)), max(1, wd * .4)).astype(np.float32)
    if thr == 0: err[:] = 1
    m = int(W * H / (wd * ln * 1.6) * dens); xs, ys = rng.random(m) * (W - 1), rng.random(m) * (H - 1)
    print(wd, m, strokes(can, hm, src, err, ang, xs, ys, wd, ln, thr, br, rng.random((m, 6))))
p = can
det = (s - blur(s, 2.2)); p = p + det * (.62 * (1 - floorz) + .22 * floorz)[..., None]; p = np.clip(p, 0, 1)     # rekwizyty dostają drobny pędzel
# grzbiety farby + lekko odręczny kontur z mapy kamieni
p *= (1 + np.clip((hm - blur(hm, 1.6)) - np.roll(hm - blur(hm, 1.6), 1, 0), -.5, .5) * .13)[..., None]
E = np.zeros(idr.shape[:2], np.float32); k = idr.shape[1] // W
for ax in (0, 1): E = np.maximum(E, (np.abs(idr - np.roll(idr, 1, ax)).max(2) > .01).astype(np.float32))
E = small(blur(E, k * .75)); wx, wy = (fbm(45, 45, 2, 41) - .5) * 4, (fbm(45, 45, 2, 42) - .5) * 4
E = cv2.remap(E, Xp + wx, Y + wy, cv2.INTER_LINEAR) * (.35 + .9 * fbm(70, 70, 3, 43)); E = np.clip(E * 1.3, 0, 1) * (1 - .72 * floorz) * np.clip(deep, .2, 1)
p *= (1 - .5 * E)[..., None]
# miękka posteryzacja jasności (ograniczona liczba tonów), płótno
v = p.max(2, keepdims=True) + 1e-5; n_t = 26.; q = np.sqrt(v) * n_t; f = q - np.floor(q); q = (np.floor(q) + step(.25, .75, f)) / n_t; p = p * (.45 + .55 * q * q / v)
cnv = blur(rng.random((H, W)).astype(np.float32), .8); weave = np.sin(Xp * 2.1) * .5 + np.sin(Y * 2.1) * .5
p *= (1 + (cnv - .5) * .10 + weave * .008)[..., None]
p = np.clip(p, 0, 1); cv2.imwrite(f'{OUT}/bg3d_a.png', (p[:, :, ::-1] * 255 + .5).astype(np.uint8))

# ---------- wersja pikselowa: siatka 258×180 (×6), paleta z dzisiejszego tła ----------
ref = cv2.imread(REF)[:, :, ::-1]; lab = lambda a: cv2.cvtColor(a.astype(np.float32), cv2.COLOR_RGB2LAB)
sm = cv2.resize(ref, (258, 180), interpolation=cv2.INTER_AREA).astype(np.float32) / 255; F = lab(sm).reshape(-1, 3)
wgt = F[np.r_[np.arange(len(F)), np.repeat(np.where(np.hypot(F[:, 1], F[:, 2]) > 14)[0], 6)]]
base = s * (1 - .35 * E)[..., None]; d = cv2.resize(base.astype(np.float32), (258, 180), interpolation=cv2.INTER_AREA); d = np.clip(d + (d - blur(d, 1.2)) * .35, 0, 1)
D = lab(d); cv2.setRNGSeed(5)
mixs = np.r_[wgt, D.reshape(-1, 3)[::3]].astype(np.float32); _, _, pal = cv2.kmeans(mixs, 48, None, (3, 60, .1), 3, cv2.KMEANS_PP_CENTERS)
w3 = np.array([1.5, 1, 1], np.float32); q = pal[np.argmin((((D[:, :, None] - pal) * w3) ** 2).sum(-1), -1)]
q = cv2.cvtColor(q.astype(np.float32), cv2.COLOR_LAB2RGB); q = np.repeat(np.repeat(q, 6, 0), 6, 1)
cv2.imwrite(f'{OUT}/bg3d_a_pix.png', (np.clip(q, 0, 1)[:, :, ::-1] * 255 + .5).astype(np.uint8))
R = ref.astype(np.float32) / 255
for nm, a in (('dzis', R), ('mal', p), ('pix', q)): print(nm, 'ściana', (a[:330, :1400].mean((0, 1)) * 255).round(1), 'podłoga', (a[430:940, 150:1400].mean((0, 1)) * 255).round(1), 'odch', (lum(a[430:940, 420:1400]).std() * 255).round(1))
