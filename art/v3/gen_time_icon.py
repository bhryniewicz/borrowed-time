#!/usr/bin/env python3
"""Ikona czasu na papierze druków: zegarek tuż za liczbą „+1:00” (Dział Umów; autor 24.12.2026 – czas = zegarek).

Pięć propozycji o wysokości cyfr (50 px na ekranie z uszkiem, plik ×2 – ostry też w 4K). W grze GAME, reszta tylko na planszę.
Użycie: python3 art/v3/gen_time_icon.py game          → assets/ui/form/form_time_icon.png
        python3 art/v3/gen_time_icon.py <katalog>     → time_<a–e>.png
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import gen_stamp_signs as st
import gen_undevil_stamp as g

H = 100  # px pliku
BLACK = (0.0, 0.0, 0.0)
GAME = "a"  # wybór autora 24.12.2026: kreska piórkiem, 12 godzin, lekko przekrzywiony
TILT = 10  # stopnie, w prawo


def hands(a, x, y, r, v, k=1.0):
    """Godzina czwarta, jak na symbolu czasu z bębna; grubo – ikona ma niecałe 40 px tarczy."""
    p = lambda deg, q: (x + math.sin(math.radians(deg)) * r * q, y - math.cos(math.radians(deg)) * r * q)
    a.line(p(180, 0.12), p(0, 0.60), r * 0.15 * k, v, r * 0.11 * k)
    a.line(p(300, 0.12), p(120, 0.46), r * 0.19 * k, v, r * 0.14 * k)
    a.disc(x, y, r * 0.13 * k, v)


def ticks(a, x, y, r, v, n, q0, q1, w):
    for i in range(n):
        t = 2 * math.pi * i / n
        d = (math.sin(t), -math.cos(t))
        a.line((x + d[0] * r * q0, y + d[1] * r * q0), (x + d[0] * r * q1, y + d[1] * r * q1), r * w, v)


def crown(a, x, y, r):
    a.rect(x - r * 0.20, y - r * 1.24, x + r * 0.20, y - r * 0.96)
    a.ring(x, y - r * 1.42, r * 0.23, r * 0.13)


def drawn():  # a: kreska piórkiem – jasna tarcza z dwunastoma godzinami, łańcuszek, całość przekrzywiona
    a = st.Art()
    x, y, r = 700, 420, 230
    a.ring(x, y, r * 0.92, r * 0.13)
    ticks(a, x, y, r, 255, 12, 0.79, 0.66, 0.06)
    ticks(a, x, y, r, 255, 4, 0.79, 0.60, 0.10)
    hands(a, x, y, r, 255, 0.78)
    crown(a, x, y, r)
    c = [(x + r * u, y + r * v) for u, v in ((0.25, -1.46), (0.95, -1.66), (1.42, -1.10), (1.36, -0.55), (1.62, -0.02))]
    q = np.array(st.curve(*c, n=300))
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
    for i in range(6):
        m, h = s[-1] * (i + 0.5) / 6, s[-1] / 6 * (0.60 if i % 2 else 0.50)
        u, v = [(np.interp(k, s, q[:, 0]), np.interp(k, s, q[:, 1])) for k in (m - h, m + h)]
        if i % 2:
            st.link(a, u, v, r * 0.17)
        else:
            a.line(u, v, r * 0.11)
    a.im = a.im.rotate(-TILT, Image.BICUBIC, center=(x * st.S, y * st.S))
    return a


def solid():  # b, c: pełna tarcza, wskazówki wycięte
    a = st.Art()
    x, y, r = 700, 420, 230
    a.disc(x, y, r)
    a.ring(x, y, r * 0.80, r * 0.08, v=0)
    ticks(a, x, y, r, 0, 4, 0.66, 0.50, 0.10)
    hands(a, x, y, r, 0)
    crown(a, x, y, r)
    return a


def wall():  # d: zegar biurowy z karty kontrolnej – bez koronki, 12 kresek
    a = st.Art()
    x, y, r = 700, 350, 300
    a.ring(x, y, r * 0.93, r * 0.14)
    ticks(a, x, y, r, 255, 12, 0.80, 0.68, 0.055)
    ticks(a, x, y, r, 255, 4, 0.80, 0.60, 0.10)
    hands(a, x, y, r, 255, 0.85)
    return a


def ink(pic, col, seed, wear):
    """Odcisk na płótnie o wysokości H; tusz i ubytki jak na stemplach, lżej (znak ma niecałe 50 px)."""
    im = pic.done()
    w = round(im.width * (H - 4) / im.height) + 4
    keep, g.sign_mask = g.sign_mask, lambda W, h, box: st.fit(pic, W, h, box)
    rgb, a = g.imprint(w, H, (2, 2, w - 2, H - 2), False, seed, col, wear)
    g.sign_mask = keep
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


PIX = """
.......####.......
......#bbbb#......
......#b##b#......
......#bbbb#......
.......#ss#.......
.....########.....
...##bbbbbbbb##...
..#bbssssssssff#..
..#bs########sf#..
.#bs#wwwwwwww#sf#.
.#bs#wwww#www#sf#.
#bs#wwwww#wwww#sf#
#bs#wrwww#wwww#sf#
#bs#wwrww#wwww#sf#
#bs#wwwrw#wwww#sf#
#bs#wwwww##www#sf#
#bs#wwwwwww##w#sf#
.#bs#wwwwwwww#sf#.
.#bs#wwwwwwww#sf#.
..#bs########sf#..
..#ffssssssssff#..
...##ffffffff##...
.....########.....
""".split()


def pixel():  # e: symbol czasu z bębna w pikselach interfejsu (paleta)
    import json
    pal = json.loads((g.ROOT / "assets/palette/palette.json").read_text())
    col = {k: v for k, v in find_colors(pal)}
    m = {"#": "void", "b": "bone-shade", "s": "flesh", "f": "flesh-dark", "w": "bone", "r": "blood"}
    im = Image.new("RGBA", (len(PIX[0]), len(PIX)), (0, 0, 0, 0))
    for y, row in enumerate(PIX):
        for x, c in enumerate(row):
            if c != ".":
                h = col[m[c]].lstrip("#")
                im.putpixel((x, y), tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im.resize((im.width * 4, im.height * 4), Image.NEAREST)


def find_colors(o, name=""):
    if isinstance(o, dict):
        for k, v in o.items():
            yield from find_colors(v, k)
        if isinstance(o.get("name"), str) and isinstance(o.get("hex", o.get("value")), str):
            yield o["name"], o.get("hex", o.get("value"))
    elif isinstance(o, list):
        for v in o:
            yield from find_colors(v)
    elif isinstance(o, str) and o.startswith("#") and len(o) == 7:
        yield name, o


ICONS = {
    "a": lambda: ink(drawn(), BLACK, 61, 0.15),
    "b": lambda: ink(solid(), BLACK, 47, 0.25),
    "c": lambda: ink(solid(), g.INK, 47, 0.45),
    "d": lambda: ink(wall(), BLACK, 90, 0.15),
    "e": pixel,
}


if __name__ == "__main__":
    if sys.argv[1] == "game":
        ICONS[GAME]().save(g.ROOT / "assets/ui/form/form_time_icon.png", optimize=True)
        sys.exit()
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for q, fn in ICONS.items():
        im = fn()
        im.save(out / f"time_{q}.png", optimize=True)
        print(q, im.size)
