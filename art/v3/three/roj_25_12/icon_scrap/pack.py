#!/usr/bin/env python3
"""python3 pack.py [podglad.png] -> assets/sprites/v3/roj/icon_scrap_{a..d}{,_s,_none,_none_s}.png

Duża: mapa 22×20 komórek (komórka 5 px, płótno 144×112 – jak dzisiejszy icon_scrap), mała: 12×12. Tylko tokeny palety, alfa 0/255, kontur 1 komórka `void`.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
OLD = ROOT / "assets/sprites/v3/cellar"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
W, H, CELL, AT, CANVAS = 22, 20, 5, (17, 6), (144, 112)
KEY = {"V": "void", "d": "void-2", "p": "panel", "a": "ash-light", "k": "flesh-dark", "f": "flesh",
       "b": "bone-shade", "B": "bone", "o": "gold-dark", "O": "gold"}
GREY = {"d": "p", "p": "p", "a": "a", "k": "a", "f": "a", "b": "k", "B": "k", "o": "p", "O": "a"}
# części dużych ikon: światło z lewej-góry
COG = """
.....bbb.....
.bb..bfa..aa.
.bbbbbaaaaaa.
..bbffaaaaa..
..bfaaaaaaa..
bbbaaVVVaaaaa
bfaaVVVVVaaap
baaaaVVVaaapp
..aaaaaaaap..
..aaaaaaapp..
.baaaaaapppp.
.aa..aap..pp.
.....app....."""
BRASS = """
.O.OO.o.
OOOooooo
.OoVVoo.
OOVVVVoo
OoVVVVoo
.ooVVoo.
oooooooo
.o.oo.o."""
BOLT = """
bbbbaa
bBfaap
bfaaap
.bfap.
.pppp.
.bfap.
.pppp.
.bfap.
.pppp.
.bfap."""
NUT = """
..bbb..
.bBffa.
bbfVfaa
bfVVVap
ffaVapp
.faapp.
..ppp.."""
PLATE = """
.bbbbbbbbb..........
bbffffaaaab.........
bfBpaaaaBpb.........
bfpVaaaapVab........
bfaaaaaaaaab......bb
bfaaaaaaaaabppp.bbaa
.bfaaaaaaaaabpppbaap
.bfaaaaaaaaabppppap.
.bfaaaaaaaaabpppp...
.bfaaaaaaaaaabaVppp.
..bfBpaaaaBpabpVppaa
..bapVaaaapVabppppp.
..bbaaaaaaaaabpp.pp.
....aabaaaaap......."""
SPRING = """
..OOOOo
OOO...o
o...ooo
OOOoo..
o...ooo
OOOOo..
o...ooo
OOOoo..
o...ooo
OOOoo.."""
WHEEL = """
.......bba.......
..bb...bfa...aa..
.bbbb.bbaaa.aaaa.
..bbbbbfaaaaaaa..
...bbfaaaaaaaa...
...bfaaaaaaaaa...
.bbbaaaaaaaaaapp.
bbfaaaaaaaaaaaaap
bfaaaaaaaaaaaaapp
baaaaaaaaaaaaappp
..aaaaaaaaaaaap..
...aaaaaaaaaap...
...aaaaaaaaapp...
..aaaaaaaapppppp.
.baaa.aaapp.pppp.
..aa...aap...pp..
.......app......."""
CUT = [10, 10, 11, 11, 10, 9, 8, 9, 10, 9, 8, 7, 8, 9, 8, 7, 6]     # przełom: pierwsza kolumna prawej połowy
AXLE = """
.OOOo.
OOoooo
OoVVoo
OoVVoo
oooooo
.oooo."""
KEYW = """
bb..ba
bb..ba
bb..ba
bBbfaa
.bfaa.
..ba..
..ba..
..ba..
..ba.."""
COGLET = """
.b.b.a.
bbbaaaa
.bVVVa.
bbVVVap
.aVVVp.
aaaappp
.a.p.p."""
PIPE = """
.OOOOo
OOoooo
Oooooo
Ooo...
Ooo...
Ooo...
Ooo...
Ooo..."""
BUCKET = """
bbbbbbbbbbbbbbbbbbaa
bfaaaaaaaaaaaaaaaapp
VVVVVVVVVVVVVVVVVVVV
.bfaaaaaaaaaaaaaapp.
.OOOOoooooooooooooo.
.OooVooooooooooVooo.
..bfaaaaaaaaaaaapp..
..bfaaaaaaaaaaaapp..
...baaaaaaaaaappp...
...aaaaaaaapppppp..."""


def cells(s):
    return np.array([list(r) for r in s.strip("\n").split("\n")])


def stamp(c, part, x, y):
    """Część z własnym konturem na wierzchu tego, co już leży."""
    p = np.full((part.shape[0] + 2, part.shape[1] + 2), ".")
    p[1:-1, 1:-1] = part
    p = outline(p)
    v = c[y:y + p.shape[0], x:x + p.shape[1]]
    v[p != "."] = p[p != "."]


def big(name):
    c = np.full((H, W), ".")
    if name == "a":
        for p, x, y in ((BOLT, 14, 0), (COG, 0, 0), (BRASS, 12, 10), (NUT, 1, 11)):
            stamp(c, cells(p), x, y)
    elif name == "b":
        stamp(c, cells(SPRING), 11, 0)
        stamp(c, cells(PLATE), 0, 4)
    elif name == "c":
        w = cells(WHEEL)
        x = np.arange(17)
        left, right = w.copy(), w.copy()
        for y, k in enumerate(CUT):
            left[y, x >= k] = "."
            right[y, x < k] = "."
            if right[y, k] != ".":
                right[y, k] = "b"                              # świeży przełom łapie światło
        stamp(c, right, 3, 1)
        stamp(c, left, 0, 0)
        stamp(c, cells(AXLE), 7, 6)
    else:
        for p, x, y in ((KEYW, 1, 0), (PIPE, 14, 0), (COGLET, 7, 2), (BUCKET, 0, 8)):
            stamp(c, cells(p), x, y)
    return c


SMALL = {
    "a": """
..bb.aa...
b.bbaa.a..
.bfaaaa...
bbaVVaap..
bfaVVaap..
.aaaaVVVV.
a.aaVOOoVV
..aaVOVVoV
....VoVVoV
....VVooV.""",
    "b": """
......OOOo
.....O..oo
bbbb.OOoo.
bBaab..ooo
baaaabOOo.
baaaabpVV.
.baaabppaa
.bVaabpVp.
.baaabppp.
..aaapp...""",
    "c": """
..bb......
b.bbaV....
.bfaaVaa.a
bbaaVaaap.
bfaOOoaapp
.aaOVoapp.
b.aoooaapp
..aaVaap..
....Vapp.p
......pp..""",
    "d": """
b.ba..OOOo
b.ba..Oooo
bbaaVbVOo.
.baVbaaVo.
.baVaVaVo.
bbbbbbbbaa
VVVVVVVVVV
.OOoooooo.
.bfaaaapp.
..aaaapp..""",
}


def shift(a, dx, dy, fill=0):
    h, w = a.shape[:2]
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def outline(c):
    on = c != "."
    n = shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)
    c[n & ~on] = "V"
    return c


def small(name):
    c = np.full((12, 12), ".")
    c[1:11, 1:11] = np.array([list(r) for r in SMALL[name].strip("\n").split("\n")])
    return outline(c)


def none(c, w):
    """„Brak”: szarość + kreska `flesh` z obrysem, od lewego dołu do prawej góry (jak coinNone / soulNone)."""
    o = np.array([[GREY.get(k, k) for k in r] for r in c])
    h, n = c.shape
    y, x = np.mgrid[0:h, 0:n]
    d = np.round(x - (n - 1) * (h - 1 - y) / (h - 1)).astype(int)
    o[(abs(d) <= w) & (o != ".")] = "V"
    o[(d >= -(w - 1)) & (d < w)] = "f"
    if w > 1:
        s = o == "f"
        o[(shift(s, 1, 0) | shift(s, -1, 0) | shift(s, 0, 1) | shift(s, 0, -1)) & ~s] = "V"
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
    """Wiersz na wariant (ostatni: dzisiejsza): panel walut ×1 i ×4, duża 44 px i ×4, brak, małe ×2 i ×8."""
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA").crop((1512, 700, 1812, 800))
    clean = shot.copy()
    clean.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))   # tło bez starej ikony
    bg = Image.new("RGBA", (1880, 5 * 330), TOK["void-2"])
    for i, (n, (b, bn, s, sn)) in enumerate(icons.items()):
        y = i * 330 + 5
        pan = shot.copy() if n == "old" else clean.copy()
        if n != "old":
            pan.alpha_composite(img(b, 2), (228, 14))
        bg.paste(pan, (5, y))
        bg.paste(pan.resize((900, 300), 0), (315, y))
        x = 1230
        for c in (b, bn):
            if c is not None:
                bg.alpha_composite(img(c, 2), (x, y))
                bg.alpha_composite(img(c, 8), (x, y + 50))
            x += 185
        for c in (s, sn):
            if c is not None:
                bg.alpha_composite(img(c, 2), (x, y))
                bg.alpha_composite(img(c, 8), (x, y + 50))
            x += 105
    # małe w cenie obok monety i Dusz
    for i, (n, (_, _, s, _)) in enumerate(icons.items()):
        x, y = 20, i * 330 + 125
        for im in (Image.open(OLD / "icon_coin_s.png").convert("RGBA"), Image.open(OLD / "icon_soul_s.png").convert("RGBA"), img(s)):
            bg.alpha_composite(im.resize((24, 24), 0), (x, y))
            bg.alpha_composite(im.resize((72, 72), 0), (x, y + 40))
            x += 90
    bg.save(path)


def read(f, cell, box):
    a = np.asarray(Image.open(OLD / f).convert("RGBA").crop(box))[cell // 2::cell, cell // 2::cell]
    inv = {TOK[t].lower(): k for k, t in KEY.items()}
    for t, k in (("alarm", "1"), ("blood", "2"), ("scab", "3")):
        KEY[k] = t
        inv[TOK[t].lower()] = k
    return np.array([["." if p[3] == 0 else inv["#%02x%02x%02x" % tuple(p[:3])] for p in r] for r in a])


if __name__ == "__main__":
    icons = {}
    for n in "abcd":
        b, s = big(n), small(n)
        icons[n] = (b, none(b, 2), s, none(s, 1))
        for c, suf in zip(icons[n], ("", "_none", "_s", "_none_s")):
            im = img(c) if c.shape[0] == 12 else img(c, CELL, CANVAS, AT)
            assert set(np.unique(np.asarray(im)[..., 3])) <= {0, 255}
            im.save(OUT / f"icon_scrap_{n}{suf}.png", optimize=True)
    if len(sys.argv) > 1:
        icons["old"] = (read("icon_scrap.png", 5, (17, 6, 127, 106)), None, read("icon_scrap_s.png", 1, (0, 0, 12, 12)), None)
        preview(icons, sys.argv[1])
