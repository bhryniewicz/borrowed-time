#!/usr/bin/env python3
"""python3 -B pack.py <katalog renderów> <podglad.png> -> assets/sprites/v3/roj/scrap_valve_<id>{,_s,_none,_none_s}.png

Render (materiał + ton, 32 px na komórkę) -> w komórce wygrywa dominujący materiał i jego dominujący ton -> token palety.
Duża 28×22 komórek po 5 px na płótnie 144×112 (w panelu ×0,4 = komórka 2 px jak moneta), mała 12×12 rysowana ręcznie z tych samych ujęć (MALE) – w tej wielkości render się zlewa.
RETUSZ = jawne ręczne poprawki komórek.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
OUT, OLD = ROOT / "assets/sprites/v3/roj", ROOT / "assets/sprites/v3/cellar"
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
KEY = {"V": "void", "p": "panel", "a": "ash-light", "k": "flesh-dark", "f": "flesh", "b": "bone-shade", "s": "scab", "r": "blood", "R": "alarm"}
RAMP = {2: "srR", 3: "pab"}                                    # materiał -> cień, średni, jasny
GREY = {"s": "p", "r": "a", "R": "k", "b": "k", "f": "a", "a": "p", "p": "p"}
IDS = ["a1", "a2", "a3", "b1", "b2", "b3", "c1", "c2", "d1", "d2"]
_HUB = [(12, 7, "RRR"), (11, 10, "RRRRr"), (11, 11, "srrrs"), (12, 12, "sss")]
RETUSZ = {
    "a2": _HUB + [(16, 10, "r"), (9, 16, "R"), (11, 16, "R")],
    "b2": _HUB + [(16, 10, "a"), (11, 16, "b")],
    "c1": [(2, 6, ".V"), (24, 6, "V.")],
    "d1": [(17, 2, "V."), (18, 3, "pV"), (22, 9, "b"), (6, 16, "V"), (7, 15, "VV"), (9, 14, "V")],      # wyszczerbione końce i pęknięcie
}                                                   # id -> [(kolumna, wiersz, znaki; spacja = zostaw)]

_A1 = """....RRrr.... ..RRrrrrrr.. .Rrr....rrr. .rrrr..rrrr. Rr..rrrr..rs rr...rr...rs rr...rr...rs rr..rrrr..rs .rrrr..rrrs. .rrr....rrs. ..rrrrrrss.. ....ssss...."""
_A2 = """............ .....RRRRr.. ...RRrrrrRr. ..Rr..r..Rrs .Rr..rr..rrs Rr.rrrrrr.rs Rr.rrrrrr.rs Rrr..rr..rs. Rrr..r..rs.. .rrrrrrss... ..rsss...... ............"""
_A3 = """....RRrr.... ..RRrrrrrr.. .Rrr.rr.rrr. .rr..rr..rr. Rr...rr...rs rr..rrrr..rs rr..rrrr..rs rrrrr..rrrrs .rrr....rrs. .rrr....rrs. ..rrrrrrss.. ....ssss...."""


def iron(t, hub=None):
    """Czerwone koło -> żelazne: blik po lewej-górze szerszy; hub = (x0, y0, x1, y1) zostaje czerwony."""
    o = []
    for y, row in enumerate(t.split()):
        o.append("".join(k if k == "." or (hub and hub[0] <= x < hub[2] and hub[1] <= y < hub[3])
                         else "p" if k == "s" else "b" if k == "R" or x + y < 9 else "a" for x, k in enumerate(row)))
    return " ".join(o)


MALE = {
    "a1": _A1, "a2": _A2, "a3": _A3, "b1": iron(_A1, (4, 4, 8, 8)), "b2": iron(_A2, (4, 4, 8, 8)), "b3": iron(_A3, (4, 5, 8, 7)),
    "c1": """..RRrrrrrr.. .Rr..rr..rr. Rr..rrrr..rs .rr..rr..rs. ..rrrrrrss.. .....ba..... .....ba..... .bb..ba..ba. .bbbbbbbbba. .baaaaaaaap. .ba......ap. ............""",
    "c2": """..RRrr...... .Rr..rr..... Rr.rr.rs.... r.rrrr.s.... r.rrrr.s.... Rr.rr.rs.... .rr..rs..... ..rsss...... ..bba.....b. ..bbbbbbbba. ...baaaaaaa. .....pppp.a.""",
    "d1": iron("....RRr..... ..RRrrr..... .Rrr........ .rrrr..r.... Rr..rrrr.... rr...rr...rs rr...rr...rs rr..rrrr..rs .rrrr..rrrs. .rrr....rrs. ..rrrrrrss.. ....ssss...."),
    "d2": """............ ......bbba.. .....bb..aa. ..RRrrV...aa .Rr..rrV..aa Rr.rr.rsV.aa r.rrrr.sV.ap r.rrrr.sVaa. Rr.rr.rsap.. .rr..rs..... ..rsss...... ............""",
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
            if len(on) < 0.48 * S * S:
                c[y, x] = "V" if dark + len(on) > 0.5 * S * S else "."
                continue
            m = np.bincount(on[:, 0]).argmax()
            c[y, x] = RAMP[m][np.bincount(np.round(on[on[:, 0] == m][:, 1] / 60).astype(int), minlength=3).argmax()]
    return c


def near(m):
    p = np.pad(m, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def finish(c, n):
    for x, y, s in RETUSZ.get(n, []):
        for i, k in enumerate(s):
            if k != " ":
                c[y, x + i] = k
    if c.shape[0] > 12:
        on = (c != ".") & (c != "V")
        c[near(on) & (c == ".")] = "V"
    return c


def none(c, w):
    o = np.array([[GREY.get(k, k) for k in r] for r in c])
    h, n = c.shape
    y, x = np.mgrid[0:h, 0:n]
    d = (x - (n - 1) / 2) + (y - (h - 1) / 2)
    m = min(n, h) / 2
    lim = abs(x - (n - 1) / 2) <= m
    s = (d >= -(w - 1)) & (d < w) & lim
    o[near(s) & ~s & (o != ".")] = "V"
    o[s] = "f"
    return o


def img(c, cell=1, canvas=None, at=(2, 1)):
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
    shot = Image.open(SHOT).convert("RGBA").crop((1512, 696, 1812, 806))
    shot.paste(shot.crop((214, 8, 284, 9)).resize((70, 62), 0), (214, 9))
    cw, ch = 620, 590
    bg = Image.new("RGBA", (cw * 5, ch * 2), TOK["void-2"])
    d = ImageDraw.Draw(bg)
    for i, n in enumerate(IDS):
        x, y = (i % 5) * cw + 10, (i // 5) * ch + 6
        big, bn, sm, sn = icons[n]
        full, fnone = (img(c, 5, (144, 112)) for c in (big, bn))
        d.text((x, y), n.upper(), fill=TOK["bone"], font_size=22)
        d.rectangle((x + 40, y, x + 40 + 448, y + 330), fill=TOK["void"])
        bg.alpha_composite(full.resize((432, 336), 0).crop((0, 0, 432, 330)), (x + 44, y))
        pan = shot.copy()
        pan.alpha_composite(full.resize((58, 45), 0), (1730 - 1512 + 4, 713 - 696))
        bg.paste(pan.resize((600, 220), 0), (x, y + 340))
        for j, c in enumerate((sm, sn)):
            bg.alpha_composite(img(c, 6), (x + 500, y + 4 + j * 80))
        for j, f in enumerate(("icon_coin_s.png", "icon_soul_s.png")):
            bg.alpha_composite(Image.open(OLD / f).convert("RGBA").resize((72, 72), 0), (x + 500, y + 170 + j * 80))
    bg.save(path)


if __name__ == "__main__":
    icons = {}
    for n in IDS:
        b, s = finish(cells(Path(sys.argv[1]) / f"{n}_0.png"), n), np.array([list(r) for r in MALE[n].split()])
        assert b.shape == (22, 28) and s.shape == (12, 12)
        icons[n] = (b, none(b, 2), s, none(s, 1))
        for c, suf in zip(icons[n], ("", "_none", "_s", "_none_s")):
            (img(c) if c.shape[0] == 12 else img(c, 5, (144, 112))).save(OUT / f"scrap_valve_{n}{suf}.png", optimize=True)
        if "-v" in sys.argv:
            print(n + "\n" + "\n".join("%2d " % i + "".join(r) + ("   " + "".join(s[i]) if i < 12 else "") for i, r in enumerate(b)))
    preview(icons, sys.argv[2])
