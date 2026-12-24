#!/usr/bin/env python3
"""Pole bębna destylacji (pixel art, autor 24.12.2026: kamień „bardziej pikselowy, bez szczegółów”):
python3 gen_drum_field.py → assets/ui/alembic_distill/drum_field.png

Dwa pola 100×70 obok siebie (komórka = 3 px ekranu): zwykła tabliczka i ta sama z wykutym X. Pole = tabliczka 60×62
na ciemnym podkładzie, po bokach szyny z kołkami zapadki (3 na pole), na złączu pól prosta listwa. Tylko tokeny palety;
na bębnie zawija je shaders/alembic_distill_drum.gdshader, kryształ dokłada gra.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
W, H = 100, 70
TW, TH = 60, 62  # tabliczka
CUT = 5  # schodkowo ścięty róg
P = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
## płaskie plamy na kamieniu: (x, y, szer., wys., ton) – kilka dużych, bez szumu
SPOTS = [(5, 6, 15, 4, "wall-seam"), (8, 10, 8, 3, "wall-seam"), (45, 20, 10, 4, "wall-seam"),
         (49, 24, 6, 4, "wall-seam"), (6, 42, 6, 9, "wall-seam"), (12, 47, 10, 6, "wall-seam"),
         (38, 51, 14, 4, "wall-seam"), (44, 7, 9, 3, "ash-light"), (47, 10, 6, 2, "ash-light"),
         (5, 24, 4, 7, "ash-light"), (49, 41, 6, 3, "ash-light"), (24, 55, 7, 2, "ash-light")]
NICKS = [(16, 0, 5), (40, TH - 1, 6)]  # wyszczerbienia krawędzi: x, wiersz, szerokość


def tile_mask(grow=0):
    y, x = np.mgrid[0:H, 0:W]
    dx = np.minimum(x - (W - TW) // 2, (W + TW) // 2 - 1 - x) + grow
    dy = np.minimum(y - (H - TH) // 2, (H + TH) // 2 - 1 - y) + grow
    return (dx >= 0) & (dy >= 0) & (dx + dy >= CUT + grow)


def shift(m, dx, dy):
    return np.roll(np.roll(m, dy, 0), dx, 1)


def field(cross):
    c = np.zeros((H, W, 3), np.uint8)
    c[:] = P["void-deep"]
    for x0 in (13, 84):  # szyna z kołkami
        c[:, x0:x0 + 3] = P["wall-seam"]
        c[:, x0] = P["ash-light"]
        for i in range(3):
            y = int((i + .5) * H / 3)
            c[y - 2:y + 2, x0 - 1:x0 + 4] = P["void"]
            c[y - 1:y + 1, x0:x0 + 3] = P["flesh-dark"]
            c[y - 1, x0:x0 + 3] = P["flesh"]
    for y, t in ((H - 3, "void"), (H - 2, "ash-light"), (H - 1, "panel"), (0, "panel"), (1, "wall-seam"), (2, "void")):  # listwa na złączu
        c[y, 10:90] = P[t]
    m = tile_mask()
    c[tile_mask(1)] = P["void"]
    c[m] = P["panel"]
    ox, oy = (W - TW) // 2, (H - TH) // 2
    for x, y, w, h, t in SPOTS:
        c[oy + y:oy + y + h, ox + x:ox + x + w] = P[t]
    for k in (1, 2):
        c[m & ~shift(m, -k, -k)] = P["void-2" if k == 1 else "wall-seam"]
    c[m & ~shift(m, 1, 1)] = P["ash-light"]  # krawędź od światła na 2 komórki, od cienia wyżej
    c[m & ~shift(m, 2, 2) & tile_mask(-1)] = P["ash-light"]
    for x, y, w in NICKS:
        c[oy + y, ox + x:ox + x + w] = P["void"]
    if cross:
        y, x = np.mgrid[0:H, 0:W]
        u, v = np.abs(x - (W - 1) / 2), np.abs(y - (H - 1) / 2)
        x_m = (np.abs(u - v) <= 4) & (np.maximum(u, v) <= 17)
        c[shift(x_m, 1, 1)] = P["ash-light"]  # bruzda: dolna krawędź łapie światło, górna w cieniu
        c[x_m] = P["scab"]
        c[x_m & shift(x_m, -1, -1) & shift(x_m, 0, -2)] = P["blood"]
        c[x_m & ~shift(x_m, 1, 1)] = P["scab-deep"]
    return c


if __name__ == "__main__":
    im = Image.fromarray(np.hstack([field(False), field(True)]))
    im.save(ROOT / "assets/ui/alembic_distill/drum_field.png", optimize=True)
    print(im.size, len(im.getcolors()))
