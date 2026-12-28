#!/usr/bin/env python3
"""Dźwignia bojowa: przebiegi three.js → farba (drabiny tonów panelu, miękkie plamy, ciemny kontur) → battle_lever_*.png.
python3 pack.py <surowe> <wyjście>"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAW, OUT = map(Path, sys.argv[1:3])
X0, Y0, W, H, S, FR = 400, 360, 119, 250, 4, 24
AX, AY, BX = 468 - X0, 522 - Y0, 467 - X0
STEEL, DARK, RED, RECESS, BONE = range(1, 6)
C = lambda *h: np.array([[int(x[i:i + 2], 16) for i in (0, 2, 4)] for x in h], float)
STONE = np.array([(13, 12, 15), (20, 19, 23), (27, 26, 29), (32, 31, 36), (36, 35, 42), (44, 43, 55), (53, 52, 65), (75, 74, 90),
                  (92, 94, 115), (116, 119, 138), (169, 173, 184)], float)
REDS = np.array([(20, 12, 15), (43, 18, 24), (70, 20, 26), (98, 24, 27), (126, 27, 28), (156, 33, 31), (190, 62, 54), (216, 112, 96)], float)
BONES = C("1b1a1d", "35302f", "524947", "71655f", "93857a", "b3a596", "cbbfae", "ddd2c2", "eae2d4")
ECT = C("0d1712", "12261b", "1a3d29", "25593a", "357a4d", "4d9b62", "72bd7f", "a3dba6", "d8f4d2")
TONES = {STEEL: (2.4, 5.2, 2.4), DARK: (1.2, 3.6, .8), RED: (.9, 4.9, 1.4), BONE: (1.6, 5.2, 1.0), RECESS: (.4, .2, 0)}
LADDER = {RED: REDS, BONE: BONES}


def noise(sc, seed, shape=(H, W)):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(shape), sc)
    return n / n.std()


GRAIN, STAIN, CHIP = noise(.9, 1) * .35 + noise(2.8, 2) * .5, noise(9, 3), noise(1.5, 4)


def ramp(cols, t, hard=.6):
    t = np.clip(t, 0, len(cols) - 1.001)
    i = t.astype(int)
    f = np.clip((t - i - hard / 2) / (1 - hard), 0, 1)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


down = lambda a: a.reshape(H, S, W, S, *a.shape[2:]).mean((1, 3))


def paint(n, grain=None, spin=0.0):
    N, I, Z = (np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(float) for k in "niz")
    on = N[..., 3] > 0
    mat, obj = np.where(on, np.rint(I[..., 0] / 16), 0).astype(int), np.where(on, I[..., 1], 0)
    v, z = N[..., :3] / 127.5 - 1, Z[..., 0] / 255 * 100 * on
    lit = np.clip(-.5 * v[..., 0] + .66 * v[..., 1] + .56 * v[..., 2], 0, 1)
    spec = np.clip(-.36 * v[..., 0] + .46 * v[..., 1] + .81 * v[..., 2], 0, 1) ** 22
    occ = np.clip((nd.uniform_filter(z, 25) - z) / 14, 0, 1) * .8 + np.clip((nd.uniform_filter(z, 81) - z) / 26, 0, 1) * .4
    cast = np.zeros_like(z)
    for k in range(4, 41, 6):
        cast = np.maximum(cast, np.clip((nd.shift(z, (k, int(k * .6)), order=0) - z - k * .45) / 5, 0, 1))
    t = np.zeros_like(z)
    for m, (a, b, c) in TONES.items():
        t[mat == m] = (a + b * lit ** 1.2 + c * spec)[mat == m]
    t *= (1 - .5 * np.clip(occ, 0, 1)) * (1 - .5 * nd.gaussian_filter(cast, 3))
    e = np.zeros_like(on)
    for ax in (0, 1):
        dz = np.abs(np.diff(z, axis=ax))
        q = ((np.diff(obj, axis=ax) != 0) & (dz > 1.2)) | (dz > 6)
        for sl in (slice(0, -1), slice(1, None)):
            s = [slice(None)] * 2
            s[ax] = sl
            e[tuple(s)] |= q
    t[nd.binary_dilation(e, iterations=1)] *= .35
    a = down(on.astype(float))
    t = down(t * on) / np.maximum(a, .01)
    g, st, ch = GRAIN, STAIN, CHIP
    if spin:  # plamy farby jadą z kołem
        th = np.radians(spin)
        yy, xx = np.mgrid[0:H, 0:W].astype(float)
        dx, dy = xx - AX, yy - AY
        at = [AY - dx * np.sin(th) + dy * np.cos(th), AX + dx * np.cos(th) + dy * np.sin(th)]
        g, st, ch = (nd.map_coordinates(q, at, order=1, mode="reflect") for q in (g, st, ch))
    t = t + g * np.where(t > 1.2, .42, .12) + st * .22
    t = np.rint(t * 2) / 2
    m1 = np.stack([down((mat == m).astype(float)) for m in range(1, 6)]).argmax(0) + 1
    col = ramp(STONE, t)
    for m, lad in LADDER.items():
        col[m1 == m] = ramp(lad, t)[m1 == m]
    chip = (m1 == STEEL) & (t > 5.5) & (ch > 1.5)
    col[chip] = col[chip] * .55 + np.array([127, 92, 90]) * .45
    worn = (m1 == RED) & (t > 2.5) & (ch > 1.45)  # starta czerwień: metal pod farbą
    col[worn] = ramp(STONE, t + 1.5)[worn]
    # kontur jak w panelu: ciemna obwódka i miękki cień pod spodem
    rim = nd.grey_dilation(a, footprint=np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], bool))
    sh = nd.gaussian_filter(nd.shift(a, (5, 3), order=1), 3) * .62
    A = np.maximum(a, np.maximum(rim * .92, sh))
    k = np.clip(a / np.maximum(A, .01), 0, 1)[..., None]
    return np.dstack([col * k + STONE[0] * .6 * (1 - k), A * 255])


def over(b, t):
    a, c = t[..., 3:] / 255, b[..., 3:] / 255
    o = a + c * (1 - a)
    return np.dstack([(t[..., :3] * a + b[..., :3] * c * (1 - a)) / np.maximum(o, .001), o * 255])


def save(n, im):
    im = np.clip(np.rint(im), 0, 255).astype(np.uint8)
    im[im[..., 3] == 0] = 0
    Image.fromarray(im, "RGBA").save(OUT / f"battle_lever_{n}.png", optimize=True)
    print(n, im.shape[1], im.shape[0])


yy, xx = np.mgrid[0:H, 0:W].astype(float)
# ---- a: korba
base = paint("a_base")
r = np.hypot(xx - AX - 3, yy - AY - 6)
ring = np.exp(-((r - 39) / 7.) ** 2) * .62 * (base[..., 3] / 255)  # cień koła na obudowie
base[..., :3] = base[..., :3] * (1 - ring[..., None]) + STONE[0] * .6 * ring[..., None]
save("a_base", base)
R = 56
sheet = np.zeros((R * 2 * 4, R * 2 * 6, 4))
for i in range(FR):
    w = paint(f"a_wheel#{i}", spin=-i * 360 / FR)
    pad = np.zeros((H + 40, W + 40, 4))
    pad[20:20 + H, 20:20 + W] = w
    c = pad[AY + 20 - R:AY + 20 + R, AX + 20 - R:AX + 20 + R]
    y, x = divmod(i, 6)
    sheet[y * R * 2:(y + 1) * R * 2, x * R * 2:(x + 1) * R * 2] = c
save("a_wheel", sheet)


def lens(rad, on):
    """Wizjer w piaście: szkło z ektoplazmą albo puste."""
    n = 40
    y, x = np.mgrid[0:n, 0:n] - (n - 1) / 2
    d = np.hypot(x, y)
    m = np.clip(rad + .5 - d, 0, 1)
    sw = noise(3, 9, (n, n))
    t = (4.6 - (d / rad) ** 2 * 2.6 + sw * .7 - (x + y) / rad * .5) if on else 1.1 + (x + y) / rad * .7 + sw * .15
    col = ramp(ECT if on else STONE, np.rint(t * 2) / 2)
    hl = np.exp(-(((x + 5) / 4.) ** 2 + ((y + 6.5) / 2.2) ** 2) ** 2) * (.75 if on else .3)
    col = col * (1 - hl[..., None]) + np.array([225, 244, 226]) * hl[..., None]
    return np.dstack([col, m * 255])


save("a_lens", np.hstack([lens(14, False), lens(14, True)]))
# ---- b: pompa
save("b_back", paint("b_back"))
save("b_move", paint("b_move"))
f = paint("b_front")
tube = (np.abs(xx - BX) < 20) & (yy > 466 - Y0) & (yy < 550 - Y0)
s = (xx - BX) / 20
gl = (np.exp(-((s + .58) / .12) ** 2) * .30 + np.exp(-((s - .7) / .08) ** 2) * .16 + np.clip(np.abs(s) - .8, 0, 1) * 1.1) * tube
g = np.dstack([np.full((H, W), 150.), np.full((H, W), 176.), np.full((H, W), 172.), gl * 255])
save("b_front", over(g, f))
n = 96  # słup ektoplazmy: pętla w pionie
rg = np.random.default_rng(5)
v = nd.gaussian_filter(rg.standard_normal((n, 38)), (9, 3.4), mode=("wrap", "reflect"))
v /= v.std()
x = (np.arange(38) - 18.5) / 19
t = 3.3 + v * .95 - np.abs(x) ** 3 * 1.7
save("b_ecto", np.dstack([ramp(ECT, np.rint(t * 2) / 2), np.full((n, 38), 246.)]))


def ghost():
    """Duszek w cylindrze i w wizjerze: jasna plama z ogonem, oczy i usta."""
    k, w, h = 8, 26, 32
    y, x = np.mgrid[0:h * k, 0:w * k] / k
    x -= 13
    head = np.hypot(x / 8.4, (y - 11) / 8.6) < 1
    wave = np.sin(y * .5) * (y - 14).clip(0) * .12
    tail = (y >= 11) & (np.abs(x - wave) < 8.4 * np.clip(1 - ((y - 11).clip(0) / 19) ** 1.6, 0, 1))
    arms = (np.hypot((np.abs(x) - 8.6) / 2.6, (y - 16.5) / 2.2) < 1)
    m = head | tail | arms
    t = 6.9 - (y - 6) * .17 - x * .09
    face = (np.hypot((np.abs(x) - 3.1) / 1.7, (y - 10.5) / 2.3) < 1) | (np.hypot(x / 1.7, (y - 16) / 2.1) < 1)
    c = ramp(ECT, t)
    c[face] = ECT[0]
    a = m.astype(float)
    cm = (c * a[..., None]).reshape(h, k, w, k, 3).mean((1, 3))
    a = a.reshape(h, k, w, k).mean((1, 3))
    rgb = cm / np.maximum(a, .01)[..., None]
    A = np.maximum(a, nd.gaussian_filter(a, 1.2) * .55) * np.clip(1.25 - np.arange(h) / h * .7, 0, 1)[:, None]
    q = np.clip(a / np.maximum(A, .01), 0, 1)[..., None]
    return np.dstack([rgb * q + ECT[2] * (1 - q), A * 240])


save("ghost", ghost())
# poświata (biała alfa ×zieleń): okrągła do wizjera, podłużna do cylindra
for nm, w, h, ex, ey in (("a_glow", 104, 104, 1, 1), ("b_glow", 96, 160, 1, 1.75)):
    y, x = np.mgrid[0:h, 0:w]
    d = np.hypot((x - w / 2 + .5) / ex, (y - h / 2 + .5) / ey) / (w / 2)
    a = np.clip(1 - d, 0, 1) ** 2.2
    a = np.rint(a * 14) / 14
    save(nm, np.dstack([np.full((h, w), 92.), np.full((h, w), 196.), np.full((h, w), 122.), a * 150]))
