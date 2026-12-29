#!/usr/bin/env python3
"""Kamienne wrota: przebiegi three.js → farba panelu bojowego (../panel_bojowy_a2/pack.py) → skrzydła, światła, ciecz, koło.
python3 pack.py <surowe> <robocze> <wyjscie>"""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

SPEC = importlib.util.spec_from_file_location("panel_a2", Path(__file__).resolve().parent.parent / "panel_bojowy_a2/pack.py")
P = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(P)
P.NUMS[:] = 0  # na wrotach bez cyfr
P.CHIP -= .9  # duże, spokojne kamienie: mniej odprysków i plam niż na tarczy
P.GRAIN *= .6
P.STAIN *= .5
P.TONES[P.BLOCK], P.TONES[P.BRICK] = (1.8, 7.2, 0), (1.5, 5.0, 0)
RAW, WORK, OUT = P.RAW, P.WORK, P.OUT
W, H, CX, CY = P.W, P.H, 259, 405
SHADOW = 18  # cień skrzydła poza szwem (px)
CELL = 290  # szerokość klatki skrzydła
BLACK = np.zeros((H, W, 3)) + P.STONE[0]


def seam_mask():
    """Lewe skrzydło (1) wzdłuż szwu."""
    k = 4
    im = Image.new("L", (W * k, H * k))
    pts = [((259.5 + o) * k, y * k) for y, o in json.loads((RAW / "data.json").read_text())["SEAM"]]
    ImageDraw.Draw(im).polygon([(0, 0), *pts, (0, H * k)], fill=255)
    return np.asarray(im.resize((W, H), Image.BOX)).astype(float) / 255


def fluid(q):
    """Ektoplazma: szerokie smugi jak w bańkach panelu, pełne napełnienie (gra odcina poziom)."""
    v = P.noise((13, 6), 20) * .7 + P.noise((26, 9), 22) * .5
    s = np.clip(q["side"], -1, 1)
    t = 4.4 + 1.1 * v - 1.3 * s ** 2 - .3 * s
    col = P.ramp(P.ECT, np.rint(t * 1.6) / 1.6)
    g = np.clip(q["glass"] / 11, 0, 1)[..., None]
    return col * (1 - g * .6) + P.ECT[7] * g * .6, np.clip(q["ecto"] * 1.05, 0, 1)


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
    q = P.shade("door", with_g="door")
    img = P.paint(q, BLACK)
    Y, X = np.mgrid[0:H, 0:W]
    left = seam_mask()
    # szczelina szwu
    d = np.minimum(nd.distance_transform_edt(left > .5), 99) + np.minimum(nd.distance_transform_edt(left <= .5), 99)
    img *= (1 - .8 * np.exp(-(np.clip(d - 1, 0, None) / 1.8) ** 2))[..., None]
    # prąd (zielony): szczelina wokół koła zamka, gałki sztab i sam szew
    slot = np.clip(q["volt"], 0, 1)
    E = slot * .9 + np.exp(-(np.clip(d - 1, 0, None) / 2.5) ** 2) * (np.abs(Y - CY) > 150) * .22
    for s in (-1, 1):
        for y in (134, 906):
            E += np.exp(-(((X - 259.5 - s * 18) / 12.) ** 2 + ((Y - y) / 12.) ** 2)) * .7
    k = slot[..., None]
    volt = P.over(img, P.light(img, None, E, P.GLO[4], 1.2) * (1 - k) + P.ramp(P.GLO, 4 + P.GRAIN * 1.2) * k)
    col, em = fluid(q)
    B = P.light(img, None, em * .8, P.GLO[3], 1.0, (6, 22))
    glow = P.over(img, B * (1 - em[..., None]) + img * em[..., None])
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
    q = P.shade("gear")
    a = q["a"]
    col = P.paint({**q, "a": np.where(a > .02, 1.0, 0), "solid": q["solid"] * 0}, BLACK)
    ink = np.clip(nd.gaussian_filter(nd.binary_dilation(a > .4, iterations=2).astype(float), .5) * 1.3, 0, 1)
    save(rgba(col * a[..., None] + P.STONE[0] * (1 - a[..., None]), np.maximum(a, ink)).crop((CX - 108, CY - 108, CX + 109, CY + 109)), "gear")
    # podgląd
    p = Image.new("RGBA", (W * 2 + 20, H), (60, 20, 20, 255))
    L, R_, G = (Image.open(OUT / f"battle_swap_{n}.png") for n in ("door_l", "door_r", "gear"))
    for off, lay in ((0, (0,)), (W + 20, (0, 2, 3, 1))):
        for i in lay:
            for im, x in ((L, off), (R_, off + W - CELL)):
                p.alpha_composite(im.crop((i * CELL, 0, (i + 1) * CELL, H)), (x, 0))
        p.alpha_composite(G, (off + 151, CY - 108))
    p.convert("RGB").save(WORK / "still.png")


if __name__ == "__main__":
    main()
