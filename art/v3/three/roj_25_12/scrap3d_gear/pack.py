#!/usr/bin/env python3
"""python3 pack.py KATALOG_RENDERU [podglad.png] – render toon -> komórki (większość w komórce) -> tokeny palety.
Duża 22×20 komórek po 5 px w płótnie 144×112 (jak icon_scrap), mała 12×12; „brak" = szarość + kreska."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, OLD = ROOT / "assets/sprites/v3/roj", ROOT / "assets/sprites/v3/cellar"
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
KEY = {"V": "void", "d": "void-2", "p": "panel", "a": "ash-light", "k": "flesh-dark", "f": "flesh", "b": "bone-shade",
       "B": "bone", "1": "scab-dark", "2": "scab", "3": "blood", "4": "alarm"}
GREY = {"k": "a", "f": "a", "b": "k", "B": "k", "1": "p", "2": "p", "3": "a", "4": "k"}
RAMP = {1: "pakfbB", 2: "122334", 3: "VVVVVV"}   # materiał -> 6 stopni światła
# ręczne poprawki po renderze: {odmiana: {(x, y): znak}} – blik na emalii, dziura w konturze piasty
TOUCH = {"1": {(9, 7): "B", (14, 9): "f"}, "2": {(8, 5): "4", (7, 6): "4", (8, 6): "B", (7, 7): "4", (7, 8): "4"}}


def cells(raw, w, h):
    a = np.asarray(Image.open(raw).convert("RGBA")).astype(int)
    n = a.shape[1] // w
    c = np.full((h, w), ".")
    for y in range(h):
        for x in range(w):
            q = a[y * n:(y + 1) * n, x * n:(x + 1) * n].reshape(-1, 4)
            q = q[q[:, 3] > 0]
            if len(q) < .5 * n * n:
                continue
            m = np.round(q[:, 0] / 16).astype(int) * 8 + np.round(q[:, 1] / 32).astype(int)
            cnt = np.bincount(m, minlength=64).astype(float)
            cnt[8 + 5] *= 1.5                    # jasna krawędź fazy ma przetrwać pikselizację
            i = int(cnt.argmax())
            c[y, x] = RAMP[i // 8][i % 8]
    return c


def shift(a, dx, dy):
    h, w = a.shape
    o = np.zeros_like(a)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def ring(on):
    return (shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)) & ~on


def none(c, w):
    o = np.array([[GREY.get(k, k) for k in r] for r in c])
    h, n = c.shape
    y, x = np.mgrid[0:h, 0:n]
    d = np.round(x - (n - 1) * (h - 1 - y) / (h - 1)).astype(int)
    if w == 1:
        o[(abs(d) == 1) & (o != ".")] = "V"
    line = (d >= -(w - 1)) & (d < w)
    if w > 1:
        o[ring(line)] = "V"
    o[line] = "f"
    return o


def img(c, cell=1, full=False):
    a = np.zeros((*c.shape, 4), np.uint8)
    for k, t in KEY.items():
        a[c == k] = (*(int(TOK[t][i:i + 2], 16) for i in (1, 3, 5)), 255)
    im = Image.fromarray(a).resize((c.shape[1] * cell, c.shape[0] * cell), 0)
    if full:
        o = Image.new("RGBA", (144, 112))
        o.paste(im, (17, 6))
        return o
    return im


def preview(icons, path):
    shot = Image.open(SHOT).convert("RGBA").crop((1512, 700, 1812, 800))
    clean = shot.copy()
    clean.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))
    bg = Image.new("RGBA", (2090, 2 * 640), TOK["void-2"])
    for i, (n, (b, bn, s, sn)) in enumerate(icons.items()):
        y = i * 640 + 8
        pan = clean.copy()
        pan.alpha_composite(img(b, 2), (228, 14))
        bg.paste(pan, (8, y))
        bg.paste(pan.resize((1200, 400), 0), (320, y))
        for j, im in enumerate((Image.open(OLD / "icon_coin_s.png").convert("RGBA"), Image.open(OLD / "icon_soul_s.png").convert("RGBA"), img(s), img(sn))):
            bg.alpha_composite(im.resize((24, 24), 0), (8 + j * 74, y + 130))
            bg.alpha_composite(im.resize((72, 72), 0), (8 + j * 74, y + 165))
        for j, c in enumerate((b, bn)):         # plik 144×112 ×1 i komórki ×10 (= plik ×2)
            bg.alpha_composite(img(c, 5, True), (8 + j * 150, y + 260))
            bg.alpha_composite(img(c, 10), (320 + j * 240, y + 415))
        for j, c in enumerate((s, sn)):
            bg.alpha_composite(img(c, 16), (820 + j * 210, y + 415))
        bg.alpha_composite(img(b, 5, True).resize((576, 448), 0), (1500, y - 8))
    bg.save(path)


if __name__ == "__main__":
    raw, icons = Path(sys.argv[1]), {}
    for n in "12":
        big, sm = cells(raw / n / "raw_000.png", 22, 20), cells(raw / f"{n}s" / "raw_000.png", 12, 12)
        for c, key in ((big, n), (sm, n + "s")):
            c[ring(c != ".")] = "V"
            for (x, y), k in TOUCH.get(key, {}).items():
                c[y, x] = k
            print("\n".join("".join(r) for r in c), "\n")
        icons[n] = (big, none(big, 2), sm, none(sm, 1))
        for c, suf in zip(icons[n], ("", "_none", "_s", "_none_s")):
            im = img(c) if c.shape[0] == 12 else img(c, 5, True)
            im.save(OUT / f"scrap3d_gear_{n}{suf}.png", optimize=True)
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
