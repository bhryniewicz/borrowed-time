#!/usr/bin/env python3
"""Znaki na wspólny bęben (StoneDrum) w losowaniu „wszystko albo nic” (GambleDraw) – komórka = 1 px pliku = 3 px ekranu,
tylko tokeny palety: python3 art/v3/gen_gamble_signs.py → assets/ui/gamble_signs/*.png, każdy 48×48
  waived.png – kajdany z zerwanym łańcuchem (kara umorzona, jak odcisk `stamp_waived`),
  double.png – mała rogata czaszka i obok duże czerwone ×2 (podwójna kara, jak `stamp_double`; czaszka do wymiany),
  times2.png – ×2 (premia razy dwa).
Przegrana premii to wykuty X samego bębna (StoneDrum.CROSS), bez znaku. Cień pod znakiem dokłada shader bębna.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import gen_stamp_signs as st

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/gamble_signs"
P = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N = 48

CUFF = """
....................1..
................1....1.
.................1....1
......................1
.............1111....1.
............11..11.....
............1....1..1..
........111.11..11.....
.......11.111111.......
.......1....1..........
.......11..11..........
.....1111111111........
.....1111111111........
.....1111..1111........
...11111111111111......
..111111111111111111...
.111111........111111..
.11111..........11111..
11111............11111.
1111..............1111.
1111..............1111.
1111..............1111.
1111..............1111.
1111..............1111.
11111............11111.
.11111..........11111..
.111111........111111..
..11111111..11111111...
...1111111..1111111....
.....11111..11111......
"""


def grid(s, k=1):
    rows = s.split()
    w = max(map(len, rows))
    return np.kron(np.array([[c in "1#" for c in r.ljust(w, ".")] for r in rows]), np.ones((k, k), bool))


def shift(m, dx, dy):
    out = np.zeros_like(m)
    h, w = m.shape
    out[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = m[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
    return out


def put(c, m, x, y, fill, light, dark):
    """Płaski znak: obrys `void`, światło z lewej-góry, cień z prawej-dołu."""
    f = np.zeros((N, N), bool)
    f[y:y + m.shape[0], x:x + m.shape[1]] = m
    g = f.copy()
    for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        g |= shift(f, *d)
    for mask, t in ((g, "void"), (f, fill), (f & ~shift(f, -1, -1), dark), (f & ~shift(f, 1, 1), light)):
        c[mask] = P[t] + (255,)


def save(name, *signs):
    c = np.zeros((N, N, 4), np.uint8)
    for m, x, y, *tones in signs:
        put(c, m, N // 2 - m.shape[1] // 2 if x is None else x, N // 2 - m.shape[0] // 2 if y is None else y, *tones)
    Image.fromarray(c).save(OUT / f"{name}.png", optimize=True)


def skull(w):
    a = st.Art()
    st.skull(a, 700, 400)
    im = a.done()
    return np.asarray(im.resize((w, round(im.height * w / im.width)), Image.BOX)) > 118


def times2(w=42, h=30, q=8):
    """Duże „×2” z kresek o grubości 6 komórek."""
    im = Image.new("L", (w * q, h * q), 0)
    d = ImageDraw.Draw(im)

    def line(*pts):
        d.line([(x * q, y * q) for x, y in pts], fill=255, width=6 * q)

    line((1, 13), (17, 29))
    line((17, 13), (1, 29))
    d.arc([21 * q, 0, 41 * q, 20 * q], 180, 400, fill=255, width=6 * q)
    line((38.5, 13), (24, 28))
    d.rectangle([21 * q, 24.5 * q, 41 * q, h * q], fill=255)
    return np.asarray(im.resize((w, h), Image.BOX)) > 127


def times2_tall(w=26, h=26, q=8):
    """Wysokie „×2” obok czaszki: węższe, kreski po 4,5 komórki."""
    im = Image.new("L", (w * q, h * q), 0)
    d = ImageDraw.Draw(im)
    t = round(4.5 * q)
    for a, b in (((1, 12), (10, 23)), ((10, 12), (1, 23))):
        d.line([(a[0] * q, a[1] * q), (b[0] * q, b[1] * q)], fill=255, width=t)
    d.arc([12 * q, 0, 26 * q, 14 * q], 180, 395, fill=255, width=t)
    d.line([(24 * q, 10 * q), (14 * q, 23 * q)], fill=255, width=t)
    d.rectangle([12 * q, 21.5 * q, 26 * q, h * q], fill=255)
    return np.asarray(im.resize((w, h), Image.BOX)) > 127


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    half = grid(CUFF)
    save("waived", (np.hstack([half, half[:, ::-1]]), None, None, "grace", "grace", "grace-dark"))
    red = ("blood", "alarm", "scab")
    save("double", (skull(18), 1, None, *red), (times2_tall(), 21, None, *red))
    save("times2", (times2(), None, None, "bone", "bone", "flesh"))
