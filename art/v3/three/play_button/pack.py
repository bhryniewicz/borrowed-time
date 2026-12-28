#!/usr/bin/env python3
"""Tabliczka czasu z przyciskiem PLAY (27.12.2026). Klawisz: malowanie przebiegów three.js (twarde stopnie tonów, ziarno, kontur,
cienie jak ../panel_bojowy_b/pack.py). Tabliczka i mur pod nią: piksele ramy v6 (side-panel-top-wall.png).
python3 pack.py <surowe> <katalog wyników>
play_button.png – komórki 84x70: zwykły, najechany, wciśnięty, niedostępny, rozświetlony (szczyt pulsu)
play_next.png   – te same komórki ze strzałką: przejście do następnej sali (28.12.2026)
play_plate.png  – tabliczka wycięta z ramy; play_wall.png – mur bez tabliczki"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
RAW, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H, S = 84, 70, 4
STONE, IRON, RED, BONE, RECESS = range(1, 6)
A = lambda *x: np.array(x, float)  # noqa: E731
RAMP = {
    STONE: A((13, 12, 15), (21, 20, 24), (28, 27, 32), (35, 34, 41), (43, 42, 52), (53, 52, 65), (68, 66, 82), (88, 87, 106)),
    IRON: A((12, 11, 14), (22, 21, 26), (34, 32, 39), (50, 47, 57), (70, 65, 77), (95, 88, 102), (128, 118, 132), (168, 156, 166)),
    RED: A((22, 10, 14), (44, 14, 20), (74, 18, 24), (108, 22, 26), (142, 28, 29), (172, 44, 40), (200, 78, 68), (226, 130, 116)),
    BONE: A((46, 32, 36), (82, 62, 66), (122, 96, 98), (160, 132, 130), (194, 166, 162), (220, 194, 188), (238, 216, 210), (250, 236, 230)),
    RECESS: A((9, 8, 10), (12, 11, 14), (16, 15, 18)),
}
TONE = {STONE: (1.0, 4.4, .6), IRON: (1.0, 4.2, 2.6), RED: (1.2, 4.2, 2.2), BONE: (1.8, 4.4, 1.2), RECESS: (.3, .8, 0)}
EMBER = A(232, 96, 60)


def noise(sc, seed):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal((H, W)), sc)
    return n / n.std()


GRAIN = noise(.7, 1) * .4 + noise(2.2, 2) * .42 + noise((.8, 4), 3) * .25
CHIP = noise(1.2, 4)
u8 = lambda a: np.clip(np.rint(a), 0, 255).astype(np.uint8)  # noqa: E731


def ramp(cols, t, hard=.7):
    t = np.clip(t, 0, len(cols) - 1.001)
    i = t.astype(int)
    f = np.clip((t - i - hard / 2) / (1 - hard), 0, 1)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


def down(a):
    return a.reshape(H, S, W, S, *a.shape[2:]).mean((1, 3))


def surface(n):
    N, I, Z = (np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(float) for k in "niz")
    on = N[..., 3] > 0
    mat = np.where(on, np.rint(I[..., 0] / 16).astype(int), 0)
    v, z = N[..., :3] / 127.5 - 1, Z[..., 0] / 255 * 50 * on
    lit = np.clip(-.5 * v[..., 0] + .68 * v[..., 1] + .54 * v[..., 2], 0, 1)
    spec = np.clip(-.34 * v[..., 0] + .5 * v[..., 1] + .8 * v[..., 2], 0, 1) ** 22
    occ = np.clip((nd.uniform_filter(z, 21) - z) / 9, 0, 1)
    cast = np.zeros_like(z)
    for k in range(3, 34, 3):
        cast = np.maximum(cast, np.clip((np.roll(np.roll(z, k, 0), k // 2, 1) - z - k * .28) / 3, 0, 1))
    t = np.zeros_like(z)
    for m, (a, b, c) in TONE.items():
        q = mat == m
        t[q] = (a + b * lit ** 1.5 + c * spec)[q]
    t *= (1 - .5 * occ) * (1 - .55 * cast)
    ob = I[..., 1].astype(int)
    e = np.zeros_like(on)
    for ax in (0, 1):
        for d in (1, 2):
            e |= (np.roll(ob, d, ax) != ob) & (np.roll(z, d, ax) > z)
    t[e] *= .35
    mix = np.stack([down((mat == m).astype(float)) for m in range(6)], -1)
    return down(t), mix, down(on.astype(float))


def paint(n, look):
    t, mix, al = surface(n)
    boost = {"hover": .6, "down": -.35, "lit": .95}.get(look, 0.)
    img = np.zeros((H, W, 3))
    for m, cols in RAMP.items():
        g = GRAIN * {STONE: .62, IRON: .5, RED: .28, BONE: .22, RECESS: .2}[m]
        k = t + g
        if m == IRON:
            k = np.where(CHIP > 1.7, k - .8, k)
        if m in (RED, BONE):
            k = k + (-1.0 if look == "off" else boost)
        c = ramp(cols, np.rint(k * 2) / 2)
        if m == IRON:  # rdza jak na osadzie wajchy
            q = np.clip((CHIP * -1 - .9) * .5, 0, .4)[..., None]
            c = c * (1 - q) + c * A(1.35, .86, .72) * q
        if look == "off" and m in (RED, BONE):  # zgaszony klawisz: żelazo z resztką barwy
            c = c * .3 + ramp(RAMP[IRON], k * (.72 if m == RED else .95)) * .7
        img += c * mix[..., m:m + 1]
    img /= np.maximum(mix[..., 1:].sum(-1), .01)[..., None]
    if look in ("hover", "lit"):  # żar spod klawisza na żelazie i kamieniu
        key = np.clip(mix[..., RED] + mix[..., BONE], 0, 1)
        halo = np.clip(nd.gaussian_filter(key, 3.4) * 1.25, 0, 1) * (1 - key)
        halo = np.rint(halo * 10) / 10 * (.62 if look == "lit" else .3)
        img = img + (EMBER * .75 + img * .5) * halo[..., None]
    out = np.dstack([img, (al > .5) * 255])
    a = al > .5
    out[a & ~nd.binary_erosion(a)] = (12, 11, 14, 255)
    return Image.fromarray(u8(out), "RGBA")


def strip(k):
    o = Image.new("RGBA", (W * 5, H))
    for i, (n, look) in enumerate(((k + "0", ""), (k + "0", "hover"), (k + "1", "down"), (k + "0", "off"), (k + "0", "lit"))):
        o.paste(paint(n, look), (i * W, 0))
    return o


def plate_and_wall():
    src = np.asarray(Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGBA")).copy()
    x0, y0, x1, y1 = 157, 609, 362, 674
    p = src[y0:y1, x0:x1].copy()
    yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
    c = np.minimum(xx, x1 - x0 - 1 - xx) + np.minimum(yy, y1 - y0 - 1 - yy)
    p[c < 7, 3] = 0
    rim = (c >= 7) & (c < 9) | (np.minimum(xx, x1 - x0 - 1 - xx) < 1)
    p[rim & (p[..., 3] > 0), :3] = (14, 13, 16)
    wall = src[604:674, 116:404].copy()
    bit = wall[:, 1:38]
    for i, x in enumerate(range(38, 252, 37)):
        w = min(37, 252 - x)
        wall[:, x:x + w] = (bit[:, ::-1] if i % 2 == 0 else bit)[:, :w]
    return Image.fromarray(p, "RGBA"), Image.fromarray(wall, "RGBA")


OUT.mkdir(parents=True, exist_ok=True)
pl, wa = plate_and_wall()
for name, im in (("play_button", strip("s")), ("play_next", strip("a")), ("play_plate", pl), ("play_wall", wa)):
    im.save(OUT / f"{name}.png", optimize=True)
    print(name, im.size)
