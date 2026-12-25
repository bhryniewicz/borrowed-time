#!/usr/bin/env python3
"""python3 pack.py <raw> [podglad.png] -> assets/sprites/v3/roj/scrap3d_nut_{1,2}{,_none,_s,_none_s}.png

Render (32 px na komórkę) -> komórka bierze NAJCZĘSTSZĄ część i ton (głosowanie, nie średnia – stąd brak rozmycia),
kontur `void` 1 komórka na zewnątrz i na styku części (po stronie dalszej), potem ręczne poprawki FIX.
Kadr jak icon_scrap: duża 22×20 komórek po 5 px na 144×112, mała 12×12. Alfa 0/255, tylko tokeny.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, OLD = ROOT / "assets/sprites/v3/roj", ROOT / "assets/sprites/v3/cellar"
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
IRON = ["panel", "ash-light", "flesh-dark", "bone-shade", "bone"]
RED = ["scab-dark", "scab", "blood", "blood", "alarm"]
GREY = {"bone": "flesh-dark", "bone-shade": "flesh-dark", "flesh-dark": "ash-light", "ash-light": "ash-light", "panel": "panel",
        "alarm": "ash-light", "blood": "ash-light", "scab": "panel", "scab-dark": "panel"}
FIX = {   # ręczne poprawki komórek: nacięcie na czole śruby, zbędne ząbki konturu
    "1": [(9, 4, "bone-shade"), *((x, 17 - x, "panel") for x in range(7, 12)), (17, 10, "blood")],
    "1_s": [(5, 3, "bone-shade"), (10, 5, "blood"), (10, 6, "blood"), (9, 6, "blood"), (3, 9, "bone-shade"), (3, 10, "scab-dark"), (4, 10, "scab-dark")],
}
PX = 32


def near(a):
    p = np.pad(a, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def cells(raw, name):
    a = np.asarray(Image.open(raw / f"{name}.png").convert("RGBA")).astype(int)
    h, w = a.shape[0] // PX, a.shape[1] // PX
    part, depth, col = np.zeros((h, w), int), np.zeros((h, w)), np.full((h, w), None, object)
    for y in range(h):
        for x in range(w):
            c = a[y * PX:(y + 1) * PX, x * PX:(x + 1) * PX].reshape(-1, 4)
            c = c[c[:, 3] > 0]
            if len(c) < PX * PX * 0.5:
                continue
            ids = np.bincount(c[:, 0]).argmax()
            c = c[c[:, 0] == ids]
            t = np.bincount(np.round(c[:, 1] / 63.75).astype(int)).argmax()
            part[y, x], depth[y, x] = ids % 128, c[:, 2].mean()
            col[y, x] = (RED if ids >= 128 else IRON)[t]
    on = part > 0
    edge = near(on) & ~on
    for (dy, dx) in ((0, 1), (0, -1), (1, 0), (-1, 0)):          # styk części: kontur na dalszej
        q, z = np.roll(part, (dy, dx), (0, 1)), np.roll(depth, (dy, dx), (0, 1))
        edge |= on & (q > 0) & (q != part) & (z > depth)
    col[edge] = "void"
    for x, y, t in FIX.get(name, []):
        col[y, x] = t
    return col


def none(c, w):
    """„Brak”: szarość + kreska `flesh` z obrysem, jak icon_scrap/coinNone."""
    o = np.array([[GREY.get(k, k) for k in r] for r in c], object)
    h, n = c.shape
    y, x = np.mgrid[0:h, 0:n]
    d = np.round(x - (n - 1) * (h - 1 - y) / (h - 1)).astype(int)
    o[(abs(d) <= w) & (o != None)] = "void"                       # noqa: E711
    s = (d >= -(w - 1)) & (d < w)
    if w > 1:
        o[near(s) & ~s] = "void"
    o[s] = "flesh"
    return o


def img(c, cell=1):
    a = np.array([[(0, 0, 0, 0) if t is None else (*bytes.fromhex(TOK[t][1:]), 255) for t in r] for r in c], np.uint8)
    im = Image.fromarray(a).resize((c.shape[1] * cell, c.shape[0] * cell), 0)
    if cell == 5:
        o = Image.new("RGBA", (144, 112))
        o.paste(im, (17, 6))
        return o
    return im


def preview(icons, path):
    """Wiersz na odmianę: panel walut ×1 i ×4, pliki ×1 i ×4 (duża, brak), małe ×1 i ×4 obok monety i duszka."""
    shot = Image.open(SHOT).convert("RGBA").crop((1512, 700, 1812, 800))
    clean = shot.copy()
    clean.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))
    bg = Image.new("RGBA", (2790, len(icons) * 580), TOK["void-2"])
    for i, ic in enumerate(icons.values()):
        y = i * 580 + 10
        pan = clean.copy()
        pan.alpha_composite(ic[0].crop((17, 6, 127, 106)).resize((44, 40), 0), (228, 14))
        bg.paste(pan, (10, y))
        bg.paste(pan.resize((1200, 400), 0), (330, y))
        for k in (0, 1):
            bg.alpha_composite(ic[k], (10 + k * 150, y + 115))
            bg.alpha_composite(ic[k].resize((576, 448), 0), (1550 + k * 610, y))
        x = 330
        for im in (Image.open(OLD / "icon_coin_s.png"), Image.open(OLD / "icon_soul_s.png"), ic[2], ic[3]):
            im = im.convert("RGBA")
            bg.alpha_composite(im, (x, y + 420))
            bg.alpha_composite(im.resize((24, 24), 0), (x + 20, y + 420))
            bg.alpha_composite(im.resize((96, 96), 0), (x + 60, y + 420))
            x += 190
    bg.save(path)


if __name__ == "__main__":
    raw, icons = Path(sys.argv[1]), {}
    for n in "12":
        b, s = cells(raw, n), cells(raw, n + "_s")
        icons[n] = [img(b, 5), img(none(b, 2), 5), img(s), img(none(s, 1))]
        for im, suf in zip(icons[n], ("", "_none", "_s", "_none_s")):
            im.save(OUT / f"scrap3d_nut_{n}{suf}.png", optimize=True)
            print(n + suf, im.size, im.getbbox())
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
