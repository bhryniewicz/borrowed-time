#!/usr/bin/env python3
"""python3 pack.py <katalog_surowych> <podglad.png> -> assets/sprites/v3/roj/scrap3d_trap_{1,2}{,_none,_s,_none_s}.png

Komórka = 48×48 px renderu: materiał większością głosów, światło ze średniej -> 3-4 tony (toon), kontur 1 komórka `void`.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, OLD = ROOT / "assets/sprites/v3/roj", ROOT / "assets/sprites/v3/cellar"
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
KEY = {"V": "void", "p": "panel", "a": "ash-light", "k": "flesh-dark", "f": "flesh", "b": "bone-shade", "B": "bone",
       "o": "gold-dark", "O": "gold", "s": "scab", "r": "blood", "R": "alarm"}
GREY = {"p": "p", "a": "p", "k": "a", "f": "a", "b": "k", "B": "k", "o": "p", "O": "a", "s": "p", "r": "a", "R": "k"}
# materiał -> (progi światła, tony od cienia do blasku)
RAMP = {1: ((.22, .60, .80), "pafb"), 2: ((.12, .45, .72), "kfbB"), 3: ((.2, .85), "oOb"), 4: ((), "o"),
        5: ((.25, .75), "srR"), 6: ((), "V"), 7: ((), "b"), 8: ((), "f")}
# ręczne poprawki po renderze – tylko ostrza zębów (wiersz -> komórki)
FIX = {
    "1": {2: "VfffV....VVV......V.V.",
          3: "VfappVVV.VBV.VVV.VaVaV",
          4: "VfaapVBV.VBkVVBVVbabpV",
          6: ".VaapaBkVBBkVVBkbbapV.",
          7: ".VaaaaBkkBBkkBBkbaapV.",
          8: "..VaaaaakBBkkkbaaVpV.."},
    "2": {4: "..VbaaapppBBkkaaaaaV..",
          5: ".VbaapfbkVVBkkaaaaaV..",
          6: "VbbaapffkkVBkkVaaappV.",
          7: "VbaapVffkkVBkV.VapVV..",
          8: "VbappVVVfkVBkV..VVfV..",
          9: "VaapbbbVVVVkV....VfV..",
          10: "VaapbbbbV..V....VVfV.."},
    "1_s": {3: "VfpVBVVBVbaV", 4: "VfaVBkVBkapV", 5: "VaaaBkBBkapV"},
}


def shift(a, dx, dy, fill=0):
    h, w = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def near(m):
    return shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)


def cells(raw, kind):
    a = np.asarray(Image.open(raw).convert("RGBA")).astype(int)
    h, w = a.shape[0] // 48, a.shape[1] // 48
    c, lay = np.full((h, w), "."), np.zeros((h, w), int)
    for y in range(h):
        for x in range(w):
            q = a[y * 48 + 4:y * 48 + 44, x * 48 + 4:x * 48 + 44].reshape(-1, 4)
            q = q[q[:, 3] > 127]
            if len(q) < 1600 * .45:
                continue
            m = np.round(q[:, 0] / 25.5).astype(int)
            k = np.bincount(m).argmax()
            q = q[m == k]
            t, ramp = RAMP[k]
            c[y, x] = ramp[int(np.searchsorted(t, np.median(q[:, 2]) / 255))]
            lay[y, x] = np.bincount(np.round(q[:, 1] / 25.5).astype(int)).argmax()
    edge = np.zeros_like(lay, bool)
    for l in range(2, lay.max() + 1):                      # kontur bryły leżącej wyżej
        edge |= near(lay == l) & (lay < l) & (lay > 0)
    c[edge] = "V"
    on = c != "."
    on[[0, -1]] = False
    on[:, [0, -1]] = False
    c[~on] = "."
    c[near(on) & ~on] = "V"
    for y, r in FIX.get(kind, {}).items():
        c[y] = list(r)
    return c


def none(c, w):
    o = np.array([[GREY.get(k, k) for k in r] for r in c])
    h, n = c.shape
    y, x = np.mgrid[0:h, 0:n]
    d = np.round(x - (n - 1) * (h - 1 - y) / (h - 1)).astype(int)
    o[(abs(d) <= w) & (o != ".")] = "V"
    o[(d >= -(w - 1)) & (d < w)] = "f"
    if w > 1:
        o[near(o == "f") & (o != "f")] = "V"
    return o


def img(c, cell=1, canvas=None, at=(0, 0)):
    a = np.zeros((*c.shape, 4), np.uint8)
    for k, t in KEY.items():
        a[c == k] = (*(int(TOK[t][i:i + 2], 16) for i in (1, 3, 5)), 255)
    im = Image.fromarray(a).resize((c.shape[1] * cell, c.shape[0] * cell), 0)
    if canvas:
        o = Image.new("RGBA", canvas)
        o.paste(im, at)
        return o
    return im


def preview(icons, path):
    shot = Image.open(SHOT).convert("RGBA").crop((1512, 700, 1812, 800))
    pan0 = shot.copy()
    pan0.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))
    bg = Image.new("RGBA", (1500, 900), TOK["void-2"])
    olds = [Image.open(OLD / f"icon_{n}_s.png").convert("RGBA") for n in ("coin", "soul")]
    for i, (n, (b, bn, s, sn)) in enumerate(icons.items()):
        y = 10 + i * 440
        pan = pan0.copy()
        pan.alpha_composite(img(b, 2), (228, 14))
        bg.paste(pan, (10, y))                              # panel walut ×1 i ×4 (wycinek)
        bg.paste(pan.resize((1200, 400), 0).crop((60, 0, 1200, 400)).resize((855, 300), 0), (325, y))
        for j, im in enumerate(olds + [img(s), img(sn)]):   # małe obok monety i duszka: ×1, ×4
            bg.alpha_composite(im, (10 + j * 34, y + 115))
            bg.alpha_composite(im.resize((48, 48), 0), (10 + j * 62, y + 140))
        for j, c in enumerate((b, bn)):                     # duże: jak w panelu (44 px), ×4 tego i plik 144×112
            bg.alpha_composite(img(c, 2), (10 + j * 60, y + 205))
            bg.alpha_composite(img(c, 5, (144, 112), (17, 6)), (1190 + j * 150, y))
            bg.alpha_composite(img(c, 8 if j == 0 else 5), (1190 + j * 182, y + 125))
    bg.save(path)


if __name__ == "__main__":
    raw, icons = Path(sys.argv[1]), {}
    for n in "12":
        b, s = cells(raw / f"raw_{n}.png", n), cells(raw / f"raw_{n}_s.png", n + "_s")
        icons[n] = (b, none(b, 2), s, none(s, 1))
        for c, suf in zip(icons[n], ("", "_none", "_s", "_none_s")):
            im = img(c) if len(c) == 12 else img(c, 5, (144, 112), (17, 6))
            im.save(OUT / f"scrap3d_trap_{n}{suf}.png", optimize=True)
        for c in (b, s):
            print("\n".join("".join(r) for r in c), "\n")
    preview(icons, sys.argv[2])
