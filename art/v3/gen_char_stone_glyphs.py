#!/usr/bin/env python3
"""Glify postaci na kamieniach ekranu wyboru postaci (21.12.2026, ROBOCZE – placeholder do ComfyUI / ręki autora).

Pięć symboli (pracownik – klucz, rzeźnik – tasak, mnich – krzyż, hazardzista – trzy karty, zegarmistrz – zegar)
i znak zapytania zablokowanej postaci. Styl jak symbole bębnów automatu (assets/ui/reels/sym_*.png): gruby pixel
art, obrys `ink`, światło z lewej-góry (blik na krawędzi od światła, cień po przeciwnej), ziarno kamienia, tylko
tokeny palety (rampy materiałów). Kształty rysowane wielokątami w siatce 240 → próbkowane do GRID px → ×SCALE.

Wyjście: assets/ui/char_select/glyph_<id>.png (GRID·SCALE px, alfa 0/255).
Użycie: python3 art/v3/gen_char_stone_glyphs.py
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/char_select"
TOKENS = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
          if t["value"].startswith("#")}
GRID = 28
SCALE = 3
HI = 240  # płótno rysunku (px), próbkowane do GRID

# rampy materiałów: [cień, ciemny, środek, jasny, blik]
RAMPS = {
    "iron": ["void-deep", "iron-shadow", "panel", "ash-light", "flesh-dark"],
    "steel": ["iron-shadow", "panel", "ash-light", "flesh", "bone-shade"],
    "bone": ["void-2", "flesh-dark", "flesh", "bone-shade", "bone"],
    "wood": ["void-deep", "scab-deep", "scab-dark", "flesh-dark", "flesh"],
    "relic": ["void-deep", "scab-dark", "flesh-dark", "flesh", "bone-shade"],
    "blood": ["scab-deep", "scab", "scab", "blood", "blood"],
    "ink": ["ink", "void-deep", "void-deep", "iron-shadow", "iron-shadow"],
    "unknown": ["void-2", "panel", "ash-light", "flesh-dark", "flesh"],
}


def rgb(name: str) -> tuple:
    v = TOKENS[name].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))


def canvas() -> tuple:
    im = Image.new("L", (HI, HI), 0)
    return im, ImageDraw.Draw(im)


def rot(pts: list, ang: float, c: tuple) -> list:
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + (x - c[0]) * ca - (y - c[1]) * sa, c[1] + (x - c[0]) * sa + (y - c[1]) * ca) for x, y in pts]


def rect(x0: float, y0: float, x1: float, y1: float) -> list:
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def sample(im: Image.Image) -> np.ndarray:
    return np.asarray(im.resize((GRID, GRID), Image.BOX)).astype(np.float32) / 255.0 > 0.45


def dilate(m: np.ndarray) -> np.ndarray:
    pad = np.pad(m, 1)
    out = np.zeros_like(m)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            out |= pad[1 + dy:1 + dy + GRID, 1 + dx:1 + dx + GRID]
    return out


# --- kształty: lista warstw (maska bool GRID×GRID, rampa); późniejsza warstwa przykrywa wcześniejszą ---

def key() -> list:
    im, d = canvas()
    d.ellipse((22, 18, 130, 126), fill=255)
    hole, dh = canvas()
    dh.ellipse((52, 48, 100, 96), fill=255)
    shaft = rot(rect(100, 56, 236, 90), 45, (100, 72))
    d.polygon(shaft, fill=255)
    for t, ln in ((0.6, 44), (0.86, 56)):
        bx = 100 + (236 - 100) * t
        d.polygon(rot(rect(bx - 13, 90, bx + 13, 90 + ln), 45, (100, 72)), fill=255)
    m = sample(im) & ~sample(hole)
    return [(m, "steel")]


def cleaver() -> list:
    blade, d = canvas()
    d.polygon([(52, 30), (200, 30), (206, 40), (206, 150), (44, 150), (44, 40)], fill=255)
    hole, dh = canvas()
    dh.ellipse((170, 46, 192, 68), fill=255)
    handle, dh2 = canvas()
    dh2.polygon([(96, 150), (128, 150), (132, 228), (92, 228)], fill=255)
    splash, ds = canvas()
    for (x, y, r) in ((70, 120, 20), (100, 134, 14), (58, 96, 10), (128, 128, 9)):
        ds.ellipse((x - r, y - r, x + r, y + r), fill=255)
    ds.polygon([(60, 140), (78, 140), (70, 176)], fill=255)  # kropla spod ostrza
    b = sample(blade) & ~sample(hole)
    return [(b, "steel"), (sample(handle), "wood"), (sample(splash) & (b | sample(splash)), "blood")]


def cross() -> list:
    im, d = canvas()
    d.polygon(rect(102, 12, 138, 228), fill=255)
    d.polygon(rect(48, 62, 192, 96), fill=255)
    for (x, y) in ((120, 12), (48, 79), (192, 79)):  # zgrubienia końców ramion
        d.ellipse((x - 22, y - 22, x + 22, y + 22), fill=255)
    return [(sample(im), "relic")]


def cards() -> list:
    out = []
    base = rect(84, 40, 156, 150)
    for ang, dx in ((-24, -30), (0, 0), (24, 30)):
        im, d = canvas()
        pts = [(x + dx, y + 20 + abs(dx) * 0.4) for x, y in base]
        d.polygon(rot(pts, ang, (120 + dx, 200)), fill=255)
        out.append((sample(im), "bone"))
    for i in range(len(out) - 1):  # szczelina 1 px między kartami – obrys `ink` oddziela karty
        up = np.zeros_like(out[i][0])
        for j in range(i + 1, len(out)):
            up |= dilate(out[j][0])
        out[i] = (out[i][0] & ~up, out[i][1])
    pip, dp = canvas()
    dp.polygon([(150, 104), (164, 124), (150, 144), (136, 124)], fill=255)  # karo na wierzchniej karcie
    out.append((sample(pip), "blood"))
    return out


def clock() -> list:
    rim, d = canvas()
    d.ellipse((24, 28, 216, 220), fill=255)
    d.polygon(rect(104, 6, 136, 34), fill=255)  # koronka
    face, df = canvas()
    df.ellipse((50, 54, 190, 194), fill=255)
    hands, dh = canvas()
    dh.polygon(rot(rect(112, 72, 128, 130), 0, (120, 124)), fill=255)
    dh.polygon(rot(rect(112, 92, 128, 132), 118, (120, 124)), fill=255)
    for k in range(12):
        tick = rot(rect(116, 58, 124, 72), k * 30, (120, 124))
        dh.polygon(tick, fill=255)
    f = sample(face)
    return [(sample(rim), "iron"), (f, "bone"), (sample(hands) & f, "ink")]


def unknown() -> list:
    im, d = canvas()
    d.arc((50, 14, 190, 130), 180, 410, fill=255, width=40)
    d.polygon([(132, 112), (156, 128), (138, 168), (104, 168), (104, 140)], fill=255)
    d.ellipse((98, 186, 142, 228), fill=255)
    return [(sample(im), "unknown")]


GLYPHS = {"condemned": key, "butcher": cleaver, "penitent": cross, "gambler": cards, "clockmaker": clock,
          "unknown": unknown}


def shade(layers: list, seed: int) -> Image.Image:
    rnd = random.Random(seed)
    union = np.zeros((GRID, GRID), bool)
    mat = np.full((GRID, GRID), -1)
    for i, (m, _r) in enumerate(layers):
        union |= m
        mat[m] = i
    # obrys 1 px `ink` (8-sąsiedztwo) dookoła sylwetki
    pad = np.pad(union, 1)
    ring = np.zeros_like(union)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ring |= pad[1 + dy:1 + dy + GRID, 1 + dx:1 + dx + GRID]
    ring &= ~union
    img = np.zeros((GRID, GRID, 4), np.uint8)
    for y in range(GRID):
        for x in range(GRID):
            if ring[y, x]:
                img[y, x] = (*rgb("ink"), 255)
                continue
            i = mat[y, x]
            if i < 0:
                continue
            same = layers[i][0]

            def inside(xx: int, yy: int) -> bool:
                return 0 <= xx < GRID and 0 <= yy < GRID and bool(same[yy, xx]) and mat[yy, xx] == i
            lvl = 2
            if not inside(x - 1, y - 1) or not inside(x, y - 1):
                lvl = 3  # krawędź od światła (lewa-góra)
                if not inside(x - 1, y) and not inside(x, y - 1):
                    lvl = 4
            elif not inside(x + 1, y + 1) or not inside(x, y + 1):
                lvl = 1  # krawędź cienia (prawy-dół)
                if not inside(x + 1, y) and not inside(x, y + 1):
                    lvl = 0
            r = rnd.random()  # ziarno kamienia
            if lvl == 2 and r < 0.16:
                lvl = 1
            elif lvl == 2 and r > 0.92:
                lvl = 3
            img[y, x] = (*rgb(RAMPS[layers[i][1]][lvl]), 255)
    im = Image.fromarray(img, "RGBA")
    return im.resize((GRID * SCALE, GRID * SCALE), Image.NEAREST)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for k, (gid, fn) in enumerate(GLYPHS.items()):
        shade(fn(), 1000 + k).save(OUT / f"glyph_{gid}.png")
        print("glyph", gid)


if __name__ == "__main__":
    main()
