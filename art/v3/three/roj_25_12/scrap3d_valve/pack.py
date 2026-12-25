#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [podglad.png] -> assets/sprites/v3/roj/scrap3d_valve_{1,2}{,_s,_none,_none_s}.png

Render (nr materiału + ton, 32 px na komórkę) -> głosowanie w komórce -> tokeny palety -> kontur `void`.
Duża 22×20 komórek po 5 px na płótnie 144×112 (kadr `icon_scrap`), mała 12×12. RETUSZ = ręczne poprawki komórek.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, OLD = ROOT / "assets/sprites/v3/roj", ROOT / "assets/sprites/v3/cellar"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
KEY = {"V": "void", "p": "panel", "a": "ash-light", "k": "flesh-dark", "f": "flesh", "b": "bone-shade", "B": "bone",
       "o": "gold-dark", "O": "gold", "s": "scab", "r": "blood", "R": "alarm"}
RAMP = {2: "srRb", 3: "pafb", 4: "ooOB"}                      # materiał -> tony od cienia do bliku
GREY = {"s": "p", "r": "a", "R": "k", "b": "k", "B": "k", "f": "a", "a": "a", "o": "p", "O": "a"}
# ręczny retusz po renderze: (kolumna, wiersz, znaki w prawo; spacja = zostaw)
RETUSZ = {
    "1": [(9, 10, "VOoV"), (10, 11, "Oo"), (5, 11, "pV"), (5, 12, "pO"), (2, 13, "f  poV"), (2, 14, "f  pV"), (2, 15, "f  pV"),
          (2, 16, "f  pO"), (5, 17, "poV"), (4, 18, "pV"), (4, 19, "."), (17, 13, "..."), (18, 15, "VV."), (20, 16, "a"), (18, 17, "...")],
    "2": [(3, 1, "ffaaV."), (2, 2, "ffaaVOo"), (1, 3, "ffaaVaa"), (1, 4, "faaVa"), (1, 5, "aaVO"), (1, 6, "apV"), (1, 7, "pVo"), (2, 8, "."),
          (17, 14, "ffaa"), (17, 15, "affV"), (15, 16, "paafff"), (14, 17, "paaaV."), (15, 18, "paaa")],
    "1s": [(5, 7, "Oo"), (2, 8, "aV aa"), (2, 9, "aV"), (2, 10, "pV"), (10, 8, "."), (10, 9, "a"), (9, 10, ".")],
    "2s": [],
}


def cells(path, S=32):
    a = np.asarray(Image.open(path).convert("RGBA"))
    h, w = a.shape[0] // S, a.shape[1] // S
    c = np.full((h, w), ".")
    for y in range(h):
        for x in range(w):
            q = a[y * S:(y + 1) * S, x * S:(x + 1) * S].reshape(-1, 4)
            on = q[(q[:, 3] > 0) & (q[:, 0] > 1)]
            dark = ((q[:, 3] > 0) & (q[:, 0] == 1)).sum()
            if len(on) < 0.42 * S * S:                        # kreska konturu wygrywa z resztką bryły
                c[y, x] = "V" if dark + len(on) > 0.5 * S * S else "."
                continue
            m = np.bincount(on[:, 0]).argmax()
            t = np.bincount(np.round(on[on[:, 0] == m][:, 1] / 60).astype(int), minlength=4)
            c[y, x] = RAMP[m][3 if t[3] > 0.45 * t.sum() else t.argmax()]
    return c


def shift(a, dx, dy):
    h, w = a.shape
    o = np.zeros_like(a)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def near(m):
    return shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)


def finish(c, n):
    for x, y, s in RETUSZ[n]:
        for i, k in enumerate(s):
            if k != " ":
                c[y, x + i] = k
    rim = np.ones_like(c, bool)
    rim[1:-1, 1:-1] = False
    c[rim & (c != ".")] = "V"                                  # skrajne komórki tylko na kontur
    on = (c != ".") & (c != "V")
    c[(c == "V") & ~near(on)] = "."
    c[near(on) & (c == ".")] = "V"
    return c


def none(c, w):
    o = np.array([[GREY.get(k, k) for k in r] for r in c])
    h, n = c.shape
    y, x = np.mgrid[0:h, 0:n]
    d = np.round(x - (n - 1) * (h - 1 - y) / (h - 1)).astype(int)
    o[(abs(d) <= w) & (o != ".")] = "V"
    s = (d >= -(w - 1)) & (d < w)
    if w > 1:
        o[near(s) & ~s] = "V"
    o[s] = "f"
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
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA").crop((1512, 700, 1812, 800))
    clean = shot.copy()
    clean.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))
    bg = Image.new("RGBA", (1920, 2 * 660), TOK["void-2"])
    for i, (b, bn, s, sn) in enumerate(icons):
        y = i * 660 + 10
        pan = clean.copy()
        pan.alpha_composite(img(b, 2), (228, 14))
        bg.paste(pan, (10, y))
        bg.paste(pan.resize((1200, 400), 0), (330, y))
        x = 20
        for f in ("icon_coin_s.png", "icon_soul_s.png", None):          # ceny: małe ×2 i ×8
            im = Image.open(OLD / f).convert("RGBA") if f else img(s)
            bg.alpha_composite(im.resize((24, 24), 0), (x, y + 140))
            bg.alpha_composite(im.resize((96, 96), 0), (x, y + 190))
            x += 100
        x = 1560
        for c in (b, bn):                                               # pełny plik ×1 i komórki ×8
            bg.alpha_composite(img(c, 5, (144, 112), (17, 6)), (x, y))
            x += 160
        full = [img(c, 5, (144, 112), (17, 6)).resize((576, 448), 0).crop((40, 0, 536, 448)) for c in (b, bn)]
        bg.alpha_composite(full[0].resize((248, 224), 0), (330, y + 415))
        bg.alpha_composite(full[1].resize((248, 224), 0), (600, y + 415))
        for j, c in enumerate((s, sn)):
            bg.alpha_composite(img(c), (900 + j * 180, y + 420))
            bg.alpha_composite(img(c, 12), (900 + j * 180, y + 450))
        bg.alpha_composite(full[0], (1400, y + 180))
    bg.save(path)


if __name__ == "__main__":
    icons = []
    for n in "12":
        b, s = (finish(cells(Path(sys.argv[1]) / f"{k}_0.png"), k) for k in (n, n + "s"))
        assert b.shape == (20, 22) and s.shape == (12, 12)
        icons.append((b, none(b, 2), s, none(s, 1)))
        for c, suf in zip(icons[-1], ("", "_none", "_s", "_none_s")):
            (img(c) if c.shape[0] == 12 else img(c, 5, (144, 112), (17, 6))).save(OUT / f"scrap3d_valve_{n}{suf}.png", optimize=True)
        print("\n".join("%2d " % i + "".join(r) for i, r in enumerate(b)) + "\n\n" + "\n".join("%2d " % i + "".join(r) for i, r in enumerate(s)))
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
