#!/usr/bin/env python3
"""python3 repair_tag.py [katalog] – kamienna tabliczka ceny naprawy nad Maszyną (30.12.2026, autor: „jak górny panel drogi”).

Ta sama farba co pasek trasy (rampy, szum, tony i zmniejszanie z pack.py), bryła z pola wysokości zamiast three.js:
rama ze ściętymi rogami, wgłębione lico, światło z lewej-góry, cień na ścianie. Dwie płytki 9-patch w ×2:
`route_tag.png` – spoczynek, `route_tag_hot.png` – najechana (jasna otoczka jak okienko bieżącego węzła).
"""
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage as nd

from pack import C, IRON, OUT, RAIL, S, blend, down, noise, tone

W, H, PAD, CUT, RIM = 50, 34, 6, 5.5, 3.2  # px gry (wąska rama: znak i cena mają od niej odstęp)


def inside(xx, yy, x0, y0, x1, y1, cut):
    """Odległość od brzegu ośmiokąta (px gry, dodatnia w środku)."""
    qx, qy = np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy)
    return np.minimum(np.minimum(qx, qy), (qx + qy - cut) / 2 ** .5)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def plate(hot):
    h, w = (H + 2 * PAD) * S, (W + 2 * PAD) * S
    yy, xx = (np.mgrid[0:h, 0:w] + .5) / S - PAD
    big, small = noise(h, w, 40, 5) - .5, noise(h, w, 10, 9) - .5
    d = inside(xx, yy, 0, 0, W, H, CUT) + big * .7                        # lekko nierówny brzeg
    face = inside(xx, yy, RIM, RIM, W - RIM, H - RIM, CUT * .72)
    z = 2.0 * smooth(.6, 2.4, d) - 1.6 * smooth(-.6, .8, face)            # fazy ramy i zagłębienie lica
    gy, gx = np.gradient(nd.gaussian_filter(z, .35 * S) * S)
    lit = np.clip(.5 + gx * .32 + gy * .46, 0, 1)
    drop = smooth(2.6, 0, inside(xx, yy, RIM, RIM, W - RIM, H - RIM, CUT * .72)) * (yy < H * .5 + 2) * smooth(H * .6, 4, yy)
    rgb = tone(IRON, np.clip(lit * 1.3 + big * .26 + small * .1 + .06 * hot, 0, 1))
    inner = tone(RAIL, np.clip(.62 + big * .5 + small * .16 - drop * .5 + .12 * hot, 0, 1))
    rgb = np.where((face > 0)[..., None], inner, rgb)
    edge = smooth(2.6, 1.4, d) * smooth(.9, 1.4, d) * (lit > .62)         # blik na krawędzi od światła: stal i kość
    rgb = blend(rgb, C["steel"], edge * .55)
    rgb = blend(rgb, C["flesh-dark"], edge * np.clip(.15 + big * 2.2, 0, .8))
    for x, y in ((7, 3), (W - 7, 3), (7, H - 3), (W - 7, H - 3)):  # nity jak przy okienkach
        r = np.hypot(xx - x, yy - y)
        rgb = blend(rgb, C["void-deep"], smooth(1.45, 1.15, r))
        rgb = blend(rgb, tone(IRON, np.clip(.72 - (xx - x) * .22 - (yy - y) * .3, 0, 1)), smooth(1.0, .75, r))
    if hot:                                                               # jasna otoczka jak u bieżącego węzła
        rgb = blend(rgb, C["bone"], np.exp(-((d - 2.0) / .75) ** 2) * .95)
        rgb = blend(rgb, C["bone-shade"], .3 * np.exp(-np.maximum(d - 2, 0) / 2.2) * (face <= 0))
    rgb = blend(rgb, C["void-deep"], np.exp(-(face / .55) ** 2) * .92)    # kontur lica
    rgb = blend(rgb, C["void-deep"], smooth(1.5, .9, d))                  # kontur bryły
    a = smooth(-.12, .12, d)
    low = inside(xx - 1.2, yy - 2.2, 0, 0, W, H, CUT)
    shade = .62 * smooth(-3.2, .8, low)
    al = a + (1 - a) * shade
    rgb = blend(rgb, C["void-deep"], 1 - a / np.maximum(al, 1e-4))
    return down(rgb, al)


out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
for n, hot in (("route_tag", 0), ("route_tag_hot", 1)):
    im = plate(hot)
    im.save(out / f"{n}.png", optimize=True)
    print(n, im.size)
