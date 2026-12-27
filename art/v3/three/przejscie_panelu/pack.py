#!/usr/bin/env python3
"""Wrota przejścia: przebiegi three.js → farba (drabina tonów jak ../panel_bojowy_a/pack.py) → skrzydła, światła, ciecz, koło.
python3 pack.py <surowe> <robocze> <wyjscie>"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

RAW, WORK, OUT = map(Path, sys.argv[1:4])
W, H, S, CX, CY = 519, 1080, 2, 259, 405
SHADOW = 18  # cień skrzydła poza szwem (px)
CELL = 290  # szerokość klatki skrzydła
STEEL, DARK, CABLE, RED, GLOW, CORE, CERAM, RECESS, GLASS, COPPER, BRASS, ENAMEL, ECTO = range(1, 14)
C = lambda *h: np.array([[int(x[i:i + 2], 16) for i in (0, 2, 4)] for x in h], float)
STONE = np.array([(13, 12, 15), (20, 19, 23), (27, 26, 29), (32, 31, 36), (36, 35, 42), (44, 43, 55), (53, 52, 65), (75, 74, 90),
                  (92, 94, 115), (116, 119, 138), (169, 173, 184)], float)
REDS = np.array([(20, 12, 15), (43, 18, 24), (70, 20, 26), (110, 23, 25), (140, 23, 24), (172, 23, 23), (205, 60, 56)], float)
VOLT = np.array([(14, 17, 26), (22, 36, 62), (39, 82, 144), (62, 120, 188), (85, 159, 232), (160, 205, 246), (232, 244, 255)], float)
# mosiądz i miedź przygaszone: w grze złoto mają tylko monety
BRONZE = C("100d0f", "1b1618", "282022", "352b2b", "443734", "57463f", "6d5849", "866d59", "a2866d", "bfa58a", "dcc9b0")
COPP = C("110c0e", "20161a", "331f22", "4a2a2a", "633833", "7f4a3e", "9c604e", "b87a64", "d09a84", "e4bda9", "f0d6c6")
BONE = C("1b1a1d", "35302f", "524947", "71655f", "93857a", "b3a596", "cbbfae", "ddd2c2", "eae2d4", "f3ece0", "f8f3ea")
ECT = C("0d1712", "12261b", "1a3d29", "25593a", "357a4d", "4d9b62", "72bd7f", "a3dba6", "d8f4d2")
LADDER = {STEEL: STONE, DARK: STONE, CABLE: STONE, CERAM: STONE, CORE: STONE, RECESS: STONE, GLOW: STONE, ECTO: STONE, 0: STONE,
          RED: REDS, COPPER: COPP, BRASS: BRONZE, ENAMEL: BONE}
TONES = {STEEL: (2.3, 5.9, 2.8), DARK: (1.4, 4.2, .8), CABLE: (.6, 5.4, 2.4), CERAM: (2.4, 6.4, 2.6), RED: (.5, 4.8, 1.6),
         COPPER: (1.0, 5.6, 2.6), BRASS: (1.5, 5.6, 3.0), ENAMEL: (2.2, 3.7, .8), CORE: (.7, 3.2, 3.0)}


def noise(sc, seed, shape=(H, W), wrap=False):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(shape), sc, mode="wrap" if wrap else "reflect")
    return n / n.std()


GRAIN = noise(.8, 1) * .5 + noise(2.6, 2) * .35 + noise(9, 3) * .3
CHIP = noise(1.6, 4)
STAIN = noise(14, 6)


def ramp(cols, t, hard=.82):
    t = np.clip(t, 0, len(cols) - 1.001)
    i = t.astype(int)
    f = np.clip((t - i - hard / 2) / (1 - hard), 0, 1)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


def load(n, k, box):
    x0, y0, x1, y1 = box
    return np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA").crop((x0 * S, y0 * S, x1 * S, y1 * S))).astype(np.float32)


def down(a):
    return a.reshape(a.shape[0] // S, S, a.shape[1] // S, S, *a.shape[2:]).mean((1, 3))


def shade(n, box=(0, 0, W, H), with_g=None):
    """Bryły → ton, maski i emisje (0..1). `with_g` – przebieg szkła (stały)."""
    N, I, Z = (load(n, k, box) for k in "niz")
    G = load(with_g, "g", box) if with_g else np.zeros_like(N)
    on = N[..., 3] > 0
    mat = np.where(on, np.rint(I[..., 0] / 16).astype(int), 0)
    obj = np.where(on, I[..., 1].astype(int), 0)
    v = N[..., :3] / 127.5 - 1
    z = Z[..., 0] / 255 * 200 * on
    lit = np.clip(-.52 * v[..., 0] + .66 * v[..., 1] + .54 * v[..., 2], 0, 1)
    spec = np.clip(-.36 * v[..., 0] + .46 * v[..., 1] + .81 * v[..., 2], 0, 1) ** 26
    occ = np.clip((nd.uniform_filter(z, 13) - z) / 12, 0, 1) * .75 + np.clip((nd.uniform_filter(z, 41) - z) / 26, 0, 1) * .45
    cast = np.zeros_like(z)
    for k in range(2, 17, 2):
        sh = nd.shift(z, (k, int(k * .6)), order=0, mode="nearest") - z
        cast = np.maximum(cast, np.clip((sh - k * .9) / 4, 0, 1))
    t = np.zeros_like(z)
    for m, (a, b, c) in TONES.items():
        q = mat == m
        t[q] = (a + b * lit ** 1.25 + c * spec)[q]
    t *= 1 - .5 * np.clip(occ, 0, 1)
    t *= 1 - .52 * cast
    e = np.zeros_like(on)
    for ax in (0, 1):
        dz = np.abs(np.diff(z, axis=ax))
        q = (dz > 4.2) | ((np.diff(obj, axis=ax) != 0) & (dz > 1.4))
        s0, s1 = [slice(None)] * 2, [slice(None)] * 2
        s0[ax], s1[ax] = slice(0, -1), slice(1, None)
        e[tuple(s0)] |= q
        e[tuple(s1)] |= q
    flat = (mat == GLOW) | (mat == ECTO)
    t[e & ~flat] *= .3
    t = np.where(mat == RECESS, .9 * (1 - .75 * np.clip(occ + cast, 0, 1)), t)
    t = np.where(flat, .7, t)
    solid = on & ~flat & (mat != RECESS)
    g = G[..., 3] > 0
    gv = np.where(g[..., None], G[..., :3] / 127.5 - 1, 0)
    side = np.where(np.abs(gv[..., 1]) > np.abs(gv[..., 0]) + .3, gv[..., 1], gv[..., 0])  # rura pozioma / pionowa
    horiz = g & (I[..., 1] == 5)
    side = np.where(horiz, -gv[..., 1], gv[..., 0])
    front = (mat == STEEL) | (mat == BRASS)
    rim = np.clip(1 - gv[..., 2], 0, 1) ** 2.2 * g
    st = np.exp(-((side + .58) / .085) ** 2) + np.exp(-((side - .72) / .07) ** 2) * .45 + np.exp(-((side + .3) / .03) ** 2) * .3
    glass = (rim * 2.6 + st * 3.4 * g) * ~front
    o = dict(t=down(t * on), a=down(on.astype(float)), solid=down(solid.astype(float)), z=down(z), glass=down(glass),
             volt=down((flat & (obj == 2)).astype(float)), ecto=down((g & (mat == ECTO)).astype(float)), side=down(side * g),
             horiz=down(horiz.astype(float)) > .5, tank=down((g & ~horiz).astype(float)) > .5,
             core=down((mat == CORE).astype(float)))
    for m in (RED, COPPER, BRASS, ENAMEL, STEEL):
        o[m] = down((mat == m).astype(float)) > .5
    o["dial"] = down((obj == 7).astype(float))
    return o


def light(img, src, E, col, strength=1.0, wide=(5, 16)):
    """Światło źródła E na farbie: tint + poświata, w stopniach."""
    hal = sum(nd.gaussian_filter(E, s) * k for s, k in zip(wide, (.85, 1.2))) * strength
    hq = np.clip(np.rint(np.clip(hal + GRAIN[:E.shape[0], :E.shape[1]] * .015, 0, 1.1) * 16) / 16, 0, 1.1)[..., None]
    n = col / col.max()
    return img * (1 + hq * n * 1.9) + hq * col * .42


def over(A, B, k=90.0):
    """Nakładka RGBA: na obrazie A daje B; alfa skaluje siłę światła."""
    d = B - A
    a = np.clip(np.abs(d).max(-1) / k, 0, 1)
    # kolor musi się mieścić w 0..255
    need = np.where(d > 0, d / np.maximum(255 - A, 1), -d / np.maximum(A, 1)).max(-1)
    a = np.clip(np.maximum(a, need), 0, 1)
    a[np.abs(d).max(-1) < 1.2] = 0
    rgb = A + d / np.maximum(a, .004)[..., None]
    return Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).round().astype(np.uint8), "RGBA")


def paint(q):
    a = q["a"][..., None]
    t = q["t"] / np.maximum(q["a"], .01)
    t = t + GRAIN * np.where(t > 1.5, .55, .2) + STAIN * np.where(q[BRASS] | q[COPPER], .3, .12)
    t = np.rint(t * 2) / 2
    col = ramp(STONE, t)
    for m in (RED, COPPER, BRASS):
        col[q[m]] = ramp(LADDER[m], t)[q[m]]
    edge = q[STEEL] & (t > 6.6) & (CHIP > 1.35)
    col[edge] = np.array([127, 98, 98])
    col[q[BRASS] & (t < 5) & (CHIP > 1.9)] *= .55
    gm = np.clip(q["glass"] / 10, 0, 1)[..., None]
    col = col * (1 - gm) + np.array([150, 170, 190]) * gm
    return col, a[..., 0]


def seam_mask():
    """Lewe skrzydło (1) wzdłuż zębatego szwu."""
    k = 4
    im = Image.new("L", (W * k, H * k))
    pts = [((259.5 + o) * k, y * k) for y, o in json.loads((RAW / "data.json").read_text())["SEAM"]]
    ImageDraw.Draw(im).polygon([(0, 0), *pts, (0, H * k)], fill=255)
    return np.asarray(im.resize((W, H), Image.BOX)).astype(float) / 255


def fluid(q):
    """Ektoplazma w szkle: smugi i bąble, pełne napełnienie (gra odcina poziom)."""
    v = np.clip(.5 + .2 * noise((9, 4), 20) + .13 * noise((5, 2.4), 22), 0, 1)
    rad = 1 - np.clip(np.abs(q["side"]), 0, 1) ** 2 * .8
    t = 1.2 + 5.2 * v * np.sqrt(rad) + 1.3 * np.exp(-((v - .6) / .05) ** 2)
    Y, X = np.mgrid[0:H, 0:W]
    R = np.random.default_rng(8)
    for _ in range(54):
        x, y, r = R.choice([163, 259, 356]) + R.uniform(-24, 24), R.uniform(350, 850), R.uniform(1.4, 3.8)
        d = np.hypot(X - x, Y - y)
        t = np.where(d < r + .8, np.where(d > r - .7, t + 1.9, t - .8), t)
        t = np.where(np.hypot(X - x + r * .4, Y - y + r * .4) < .8, 8, t)
    col = ramp(ECT, np.rint(t * 2) / 2)
    g = np.clip(q["glass"] / 9, 0, 1)[..., None]
    return col * (1 - g * .8) + np.array([214, 244, 220]) * g * .8, np.clip(q["ecto"] * 1.02, 0, 1)


def rgba(col, a):
    return Image.fromarray(np.dstack([col, a * 255]).clip(0, 255).round().astype(np.uint8), "RGBA")


def cut(im, m):
    b = np.asarray(im).astype(float)
    b[..., 3] *= m
    return Image.fromarray(b.round().astype(np.uint8), "RGBA")


def save(im, name):
    p = OUT / f"battle_swap_{name}.png"
    im.save(p, optimize=True)
    print(p.name, im.size, p.stat().st_size // 1024, "KB", flush=True)


def main():
    q = shade("door", with_g="door")
    img, _ = paint(q)
    Y, X = np.mgrid[0:H, 0:W]
    left = seam_mask()
    # szczelina szwu i cień krawędzi
    d = np.minimum(nd.distance_transform_edt(left > .5), 99) + np.minimum(nd.distance_transform_edt(left <= .5), 99)
    img *= (1 - .75 * np.exp(-(np.clip(d - 1, 0, None) / 1.3) ** 2))[..., None]
    # prąd: kule, toroidy, szczelina wokół szkła
    E = np.clip(q["volt"], 0, 1) * .9
    for s in (-1, 1):
        E += np.exp(-(((X - 259.5 - s * 17) / 11.) ** 2 + ((Y - 134) / 11.) ** 2)) * .7
        E += np.exp(-(((X - 259.5 - s * 58) / 11.) ** 2 + ((Y - 134) / 34.) ** 2)) * .4
        E += np.exp(-(((X - 259.5 - s * 15) / 9.) ** 2 + ((Y - 906) / 9.) ** 2)) * .7
    E += np.exp(-((np.hypot(X - 259.5, Y - CY) - 119) / 7.) ** 2) * .35
    B = light(img, None, E, VOLT[4], 1.25)
    k = np.clip(q["volt"], 0, 1)[..., None]
    volt = over(img, B * (1 - k) + VOLT[5] * k)
    # ektoplazma: ciecz osobno, poświata na metalu osobno
    col, em = fluid(q)
    B = light(img, None, em * .5, ECT[5], .85, (6, 22))
    glow = over(img, B * (1 - em[..., None]) + img * em[..., None])
    liquid = rgba(col, em)
    for n, m, x0 in (("l", left, 0), ("r", 1 - left, W - CELL)):
        inside = nd.distance_transform_edt(m < .5)
        sh = np.clip(1 - inside / SHADOW, 0, 1) ** 1.6 * .62 * (m < .5)
        a = np.maximum(m, sh)
        base = rgba(img * (m / np.maximum(a, .01))[..., None], a)
        o = Image.new("RGBA", (CELL * 4, H))
        for i, im in enumerate((base, cut(volt, m), cut(glow, m), cut(liquid, m))):
            o.paste(im.crop((x0, 0, x0 + CELL, H)), (i * CELL, 0))
        save(o, f"door_{n}")
    # koło zamka
    q = shade("gear")
    col, a = paint(q)
    ink = np.clip(nd.gaussian_filter(nd.binary_dilation(a > .4, iterations=1).astype(float), .5) * 1.3, 0, 1)
    al = np.maximum(a, ink)
    save(rgba(col * a[..., None] + STONE[0] * (1 - a[..., None]), al).crop((259 - 108, CY - 108, 259 + 109, CY + 109)), "gear")
    # podgląd
    p = Image.new("RGBA", (W * 2 + 20, H), (60, 20, 20, 255))
    L, R_, G = (Image.open(OUT / f"battle_swap_{n}.png") for n in ("door_l", "door_r", "gear"))
    for off, gap, lay in ((0, 0, (0,)), (W + 20, 0, (0, 2, 3, 1))):
        for i in lay:
            for im, x in ((L, off - gap), (R_, off + W - CELL + gap)):
                c = im.crop((i * CELL, 0, (i + 1) * CELL, H))
                p.alpha_composite(c, (max(0, x), 0))
        p.alpha_composite(G, (off + 151, CY - 108))
    p.convert("RGB").save(WORK / "still.png")


if __name__ == "__main__":
    main()
