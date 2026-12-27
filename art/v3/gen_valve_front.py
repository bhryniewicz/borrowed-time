#!/usr/bin/env python3
"""Ikona Zaworów OD FRONTU (27.12.2026, autor) – koło zaworu na wprost, szprychy i stalowa nakrętka w środku.

python3 -B art/v3/gen_valve_front.py            # podmienia pliki ikony Zaworów (OUT)
python3 -B art/v3/gen_valve_front.py <plik.png> # tylko plansza podglądu odmian

Duża: siatka 22×22 komórek (jak symbole automatu), piksele tylko z tokenów palety, alfa 0/255.
Mała 12×12 rysowana ręcznie (SMALL).
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CELLAR = ROOT / "assets/sprites/v3/cellar"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
KEY = {"V": "void", "p": "panel", "a": "ash-light", "k": "flesh-dark", "f": "flesh", "b": "bone-shade", "B": "bone",
       "s": "scab", "r": "blood", "R": "alarm"}
GREY = {"s": "p", "r": "a", "R": "k", "b": "k", "f": "a", "k": "p", "a": "p"}  # stan „brak”
N = 22
#        liczba szprych, obrót (°), głębokość wcięć obręczy, liczba garbów, faza garbów (°)
SHAPES = {"plus": (4, 0, 0.0, 8, 0), "iks": (4, 45, 0.0, 8, 0), "plus_g": (4, 0, 1.0, 8, 0), "iks_g": (4, 45, 1.0, 8, 0),
          "piec": (5, -90, 0.0, 5, 0), "piec_g": (5, -90, 1.2, 5, -90), "iks_4g": (4, 45, 1.3, 4, 45)}
PICK = "plus_g"
NUT = ["VVVV", "VbfV", "VfkV", "VVVV"]
SMALL = """
....RRrr....
..RRrrrrrr..
.Rr..rr..rr.
.R...rr...r.
Rr...rr...rs
Rrrrrbfrrrrs
rrrrrfkrrrss
rr...rr...rs
.r...rr...s.
.rr..rr..rs.
..rrrrrsss..
....ssss....""".split()


def big(shape):
    n, rot, dip, lobes, ph = SHAPES[shape]
    c = np.full((N, N), ".")
    for y in range(N):
        for x in range(N):
            dx, dy = x + 0.5 - N / 2, y + 0.5 - N / 2
            r, a = math.hypot(dx, dy), math.atan2(dy, dx)
            out = 10.1 - dip * (0.5 - 0.5 * math.cos(lobes * (a - math.radians(ph))))
            if 6.6 < r <= out:                                   # obręcz: wałek oświetlony z lewej-góry
                lit = -(dx + dy) / (r * 1.414) * (1 if r > 8.2 else -0.75)
                c[y, x] = "R" if lit > 0.55 else "s" if lit < -0.5 else "r"
            elif r <= 6.6:
                for i in range(n):
                    b = math.radians(rot + 360 * i / n)
                    along, side = dx * math.cos(b) + dy * math.sin(b), -dx * math.sin(b) + dy * math.cos(b)
                    if along > 0 and abs(side) < 1.15:
                        c[y, x] = "r"
                if r <= 3.3:                                      # piasta
                    c[y, x] = "R" if dx + dy < -2.5 else "s" if dx + dy > 2.5 else "r"
    for j, row in enumerate(NUT):
        for i, k in enumerate(row):
            if (i, j) not in ((0, 0), (3, 0), (0, 3), (3, 3)):
                c[N // 2 - 2 + j, N // 2 - 2 + i] = k
    on = c != "."
    c[near(on) & ~on] = "V"
    return c


def near(m):
    p = np.pad(m, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def none(c, w):
    """Stan „brak”: szare koło, ukośna kreska."""
    o = np.array([[GREY.get(k, k) for k in r] for r in c])
    n = c.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    d = x + y - (n - 1)
    s = (d >= -(w - 1)) & (d < w)
    o[near(s) & ~s & (o != ".")] = "V"
    o[s] = "f"
    return o


def img(c, cell=1, canvas=None):
    a = np.zeros((*c.shape, 4), np.uint8)
    for k, t in KEY.items():
        a[c == k] = (*(int(TOK[t][i:i + 2], 16) for i in (1, 3, 5)), 255)
    im = Image.fromarray(a).resize((c.shape[1] * cell, c.shape[0] * cell), 0)
    if not canvas:
        return im
    o = Image.new("RGBA", canvas)
    o.paste(im, ((canvas[0] - im.width) // 2, (canvas[1] - im.height) // 2))
    return o


def preview(path):
    bg = Image.new("RGBA", (len(SHAPES) * 240 + 260, 330), TOK["void-2"])
    for i, k in enumerate(SHAPES):
        bg.alpha_composite(img(big(k), 10), (i * 240 + 10, 10))
        bg.alpha_composite(img(big(k), 2), (i * 240 + 90, 250))
    small = np.array([list(r) for r in SMALL])
    bg.alpha_composite(img(small, 18), (len(SHAPES) * 240 + 10, 10))
    bg.alpha_composite(img(small, 2), (len(SHAPES) * 240 + 90, 250))
    bg.save(path)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        preview(sys.argv[1])
        sys.exit()
    b, s = big(PICK), np.array([list(r) for r in SMALL])
    out = {CELLAR / "icon_scrap.png": img(b, 5, (144, 112)), CELLAR / "icon_scrap_none.png": img(none(b, 2), 5, (144, 112)),
           CELLAR / "icon_scrap_s.png": img(s), CELLAR / "icon_scrap_none_s.png": img(none(s, 1)),
           ROOT / "assets/ui/reels/sym_scrap.png": img(b, 3, (84, 84))}
    for f, im in out.items():
        im.save(f, optimize=True)
