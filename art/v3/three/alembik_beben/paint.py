#!/usr/bin/env python3
"""Farba na podmalówce bębna destylacji (parts.js → render.mjs) → assets/sprites/v3/roj/alembic_drum_*.png.

Użycie: python3 paint.py <katalog raw> [pipes] (z `pipes` tylko kształtki rur). Plamy pędzla (Kuwahara), paleta panelu, kontur tuszem, zadrapania i patyna.
Symbole kryształów: zatwierdzony rysunek ikon 64×64 wygładzony i domalowany, bez zmiany kształtu.
Wyjście 2 × ekran (display_scale 0.5).
"""
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/sprites/v3/roj"
RAW = Path(sys.argv[1])
SYM = 216  # komórka symbolu (px pliku)
CRYSTALS = {"quartz": "resources/crystalQuartz", "garnet": "cellar/icon_crystal_garnet", "amethyst": "resources/crystalAmethyst",
            "onyx": "resources/crystalOnyx", "opal": "resources/crystalOpal"}
RNG = np.random.default_rng(24)


def kuwahara(img, r):
    """Uogólniona Kuwahara: 8 wycinków, waga odwrotna do wariancji – miękkie plamy, ostre krawędzie."""
    lum = img @ np.array([.1, .6, .3], np.float32)
    n = 2 * r + 1
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    ang, dist = np.arctan2(y, x), np.hypot(x, y)
    num, den = np.zeros_like(img), np.zeros(img.shape[:2], np.float32)
    for k in range(8):
        d = np.abs((ang - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi)
        ker = np.exp(-(d / .42) ** 2) * (dist <= r) * np.exp(-(dist / r) ** 2)
        ker[r, r] = 1
        ker = (ker / ker.sum()).astype(np.float32).reshape(n, n)
        m, ml = cv2.filter2D(img, -1, ker), cv2.filter2D(lum, -1, ker)
        w = 1 / (1e-5 + np.maximum(0, cv2.filter2D(lum * lum, -1, ker) - ml * ml)) ** 2
        num += m * w[..., None]
        den += w
    return num / den[..., None]


def noise(shape, scale, stretch=1.0):
    h, w = shape
    g = RNG.random((max(2, int(h / scale) + 2), max(2, int(w / scale / stretch) + 2))).astype(np.float32)
    return cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)


def load(name):
    im = cv2.imread(str(RAW / f"{name}_000.png"), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    return im[..., :3], im[..., 3]


def fill(rgb, a):
    """Kolor pod brzegiem, żeby filtr nie wciągał czerni tła."""
    m = (a > .6).astype(np.uint8)
    if m.all():
        return rgb
    _, lab = cv2.distanceTransformWithLabels(1 - m, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    src = np.zeros((lab.max() + 1, 3), np.float32)
    src[lab[m > 0]] = rgb[m > 0]
    return src[lab]


def paint(rgb, a, ink=.75, r=6, patina=.5):
    base = fill(rgb, a)
    p = kuwahara(kuwahara(base, r), max(2, r // 2))
    h, w = p.shape[:2]
    lum = p @ np.array([.1, .6, .3], np.float32)
    green = np.clip((p[..., 1] - np.maximum(p[..., 0], p[..., 2])) * 6, 0, 1)
    warm = np.clip((p[..., 2] - p[..., 0]) * 5, 0, 1) * (1 - green)
    red = np.clip((p[..., 2] - p[..., 1] * 2.2) * 4, 0, 1)
    copper = warm * (1 - red)
    # metal panelu: chłodna szarość; miedź przygaszona, w zagłębieniach zielona patyna
    grey = (1 - np.clip(warm + green, 0, 1))[..., None]
    p = p * (1 - grey * .55) + (lum[..., None] * np.array([1.14, .98, 1.0], np.float32)) * grey * .55
    p = p * (1 - copper[..., None] * .16)
    pat = np.clip((noise((h, w), 38) - .5) * 5, 0, 1) * copper * np.clip(1 - lum * 2.0, 0, 1) * patina
    p = p * (1 - pat[..., None]) + np.array([.34, .40, .25], np.float32) * (lum[..., None] * 1.6 + .03) * pat[..., None]
    p = np.clip((p - .5) * 1.06 + .5, 0, 1)
    # smugi pędzla i ubytki farby na gładkich płaszczyznach
    solid = (1 - green * .8)[..., None]
    p *= 1 + ((noise((h, w), 4, 7) - .5) * .20 + (noise((h, w), 60) - .5) * .26)[..., None] * solid
    chip = np.clip((noise((h, w), 9, 2) - .80) * 9, 0, 1) * np.clip((noise((h, w), 70) - .45) * 4, 0, 1)
    p += (chip * .055)[..., None] * solid
    dry = np.clip((noise((h, w), 26) - .42) * 3.2, 0, 1) * red  # zaschnięta krew
    p = p * (1 - .58 * dry[..., None])
    p += (np.clip((lum - .20) * 3, 0, 1) * red * (1 - dry))[..., None] * np.array([.05, .06, .10], np.float32)
    # kontur: ciemna krecha tam, gdzie skacze ton
    g = cv2.GaussianBlur(base @ np.array([.1, .6, .3], np.float32), (0, 0), 1.6)
    dog = np.clip((cv2.GaussianBlur(g, (0, 0), 3.2) - g) * 17 / (.12 + g), 0, 1)
    p *= (1 - ink * .62 * dog)[..., None]
    return np.dstack([np.clip(p, 0, 1), a])


def half(im):
    pre = im.copy()
    pre[..., :3] *= pre[..., 3:]
    s = cv2.resize(pre, (im.shape[1] // 2, im.shape[0] // 2), interpolation=cv2.INTER_AREA)
    a = s[..., 3:]
    s[..., :3] = np.where(a > 1e-3, s[..., :3] / np.maximum(a, 1e-3), 0)
    b = cv2.GaussianBlur(s[..., :3], (0, 0), 1.0)
    s[..., :3] = np.clip(s[..., :3] + (s[..., :3] - b) * .45, 0, 1)
    return s


def outline(im, px, dark=.09):
    """Obrys tuszem dookoła bryły."""
    a = im[..., 3]
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * px + 1,) * 2)
    big = cv2.GaussianBlur(cv2.dilate(a, k), (0, 0), .7)
    out = np.empty_like(im)
    na = a + big * (1 - a)
    out[..., :3] = (im[..., :3] * a[..., None] + np.array([.114, .102, .106]) * dark / .1 * (big * (1 - a))[..., None]) / np.maximum(na, 1e-3)[..., None]
    out[..., 3] = na
    return out


def save(name, im):
    f = OUT / f"alembic_drum_{name}.png"
    cv2.imwrite(str(f), (np.clip(im, 0, 1) * 255 + .5).astype(np.uint8))
    print(f.name, im.shape[1], im.shape[0], f.stat().st_size // 1024, "kB")


def crystal(path):
    """Rysunek 64×64 → gładkie kontury plam (głos większości w rosnącej skali), cieniowanie w plamie, światło."""
    im = cv2.imread(str(ROOT / f"assets/sprites/v3/{path}.png"), cv2.IMREAD_UNCHANGED)[::2, ::2]
    col = im.reshape(-1, 4)
    keys, idx = np.unique(col, axis=0, return_inverse=True)
    idx = idx.reshape(im.shape[:2]).astype(np.int32)
    k, best, lab = 12, None, None
    for i in range(len(keys)):  # każda plama osobno: rozmyta maska, wygrywa najmocniejsza
        m = cv2.resize((idx == i).astype(np.float32), None, fx=k, fy=k, interpolation=cv2.INTER_NEAREST)
        m = cv2.GaussianBlur(m, (0, 0), k * .62)
        if best is None:
            best, lab = m, np.zeros(m.shape, np.int32)
        else:
            lab[m > best] = i
            best = np.maximum(best, m)
    c = keys[lab].astype(np.float32) / 255
    a = (c[..., 3] > .5).astype(np.float32)
    rgb = fill(c[..., :3], a)
    soft = cv2.GaussianBlur(rgb, (0, 0), 7)
    rgb = kuwahara(rgb * .62 + soft * .38, 9)
    h, w = a.shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) / h
    rgb *= (1.13 - .30 * (x * .4 + y * .6) + (noise((h, w), 10, 5) - .5) * .12)[..., None]
    hi = np.clip(cv2.GaussianBlur((rgb.min(2) > .62).astype(np.float32), (0, 0), 14) - .05, 0, 1)
    rgb += hi[..., None] * .10
    a = cv2.GaussianBlur(a, (0, 0), 2.5)
    pre = np.dstack([rgb * a[..., None], a])
    s = cv2.resize(pre, (192, 192), interpolation=cv2.INTER_AREA)
    s[..., :3] = np.where(s[..., 3:] > 1e-3, s[..., :3] / np.maximum(s[..., 3:], 1e-3), 0)
    pad = (SYM - 192) // 2
    return cv2.copyMakeBorder(np.clip(s, 0, 1), pad, pad, pad, pad, cv2.BORDER_CONSTANT)


def glass():
    """Szyba okna 252×280 px (×2): dwa pasma odblasku, para i krople przy uszczelce, rysy."""
    w, h = 508, 564
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    d = x + y * .55
    a = np.zeros((h, w), np.float32)
    for c, s, k in [(150, 26, .075), (205, 9, .055), (520, 40, .04)]:
        a += k * (1 / (1 + np.exp(np.clip((np.abs(d - c + noise((h, w), 90) * 12) - s) / 3, -40, 40))))
    a *= .55 + .45 * np.clip(1 - y / h * 1.2, 0, 1)
    ex, ey = np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)
    e = np.minimum(np.minimum(ex, ey), (ex + ey - 54) * .707)
    fog = np.clip(1 - e / 58, 0, 1) ** 2 * np.clip(noise((h, w), 26) * 1.5 - .35, 0, 1)
    col = np.full((h, w, 3), (.88, .86, .92), np.float32)
    t = np.clip(fog * .20 / np.maximum(a + fog * .20, 1e-3), 0, 1)[..., None]
    col = col * (1 - t) + np.array([.48, .72, .50], np.float32) * t
    a += fog * .20
    for _ in range(46):  # krople
        side = RNG.integers(0, 4)
        r = RNG.uniform(1.6, 5.2)
        u, v = RNG.uniform(.06, .94), RNG.uniform(10, 46)
        cx, cy = [(u * w, v), (u * w, h - v), (v, u * h), (w - v, u * h)][side]
        dd = np.hypot(x - cx, (y - cy) * .85) / r
        body = np.clip((1 - dd) * r, 0, 1)
        lit = np.clip((dd * .9 + ((x - cx) + (y - cy)) / r * .35), 0, 1)
        hl = np.clip(1 - np.hypot(x - cx + r * .35, y - cy + r * .35) / (r * .38), 0, 1)
        dc = np.array([.30, .52, .32]) * (.45 + .8 * lit)[..., None] + hl[..., None]
        col = col * (1 - body[..., None]) + dc * body[..., None]
        a = np.maximum(a, body * (.42 + .5 * hl))
    return np.dstack([np.clip(col, 0, 1), np.clip(a, 0, 1) * np.clip(e, 0, 1)])


def pipes():
    im = half(paint(*load("pipes"), r=5, patina=.6))
    save("pipes", outline(im, 2))


def main():
    if sys.argv[2:] == ["pipes"]:
        return pipes()
    fr = paint(*load("frame"))
    save("frame", outline(half(fr), 2))
    tiles = []
    for n in ("plate", "cross"):
        rgb, a = load(n)
        tiles.append(half(paint(rgb, np.ones_like(a), patina=.7))[..., :3])
    for n, t in zip(("field", "field_x"), tiles):
        save(n, t)
    rgb, a = load("ring")
    m = np.vstack([rgb[-40:], rgb, rgb[:40]])  # zapas, żeby pasek się zamykał
    save("ring", half(paint(m, np.ones(m.shape[:2], np.float32), r=5)[40:-40])[..., :3])
    for n in ("gear", "pinion", "pawl"):
        im = half(paint(*load(n), r=4))
        im[..., :3] *= .66 if n == "gear" else .9  # koła liczone z lampą na wprost
        save(n, outline(im, 2))
    save("glass", glass())
    for k, p in CRYSTALS.items():
        save(f"sym_{k}", crystal(p))
    pipes()


main()
