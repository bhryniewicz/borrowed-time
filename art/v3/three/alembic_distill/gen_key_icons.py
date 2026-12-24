#!/usr/bin/env python3
"""Ikony klawiszy maszyny destylacji: bierz (dłoń z kryształem) i destyluj (alembik). Warianty: `store`, `leave`.

Siatka 36×24 komórek (na ekranie 2 px), tylko tokeny palety, obrys `void`, światło z lewej góry.
Użycie: python3 gen_key_icons.py [katalog wariantów]  →  assets/ui/alembic_distill/ico_*.png, potem godot --import.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/alembic_distill"
PAL = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
W, H = 36, 24
KEY = {"#": "void", "o": "bone", "s": "bone-shade", "f": "flesh", "d": "flesh-dark", "a": "ash-light",
       "g": "grace", "G": "grace-dark", "b": "scab", "r": "alarm", "R": "blood", "p": "panel"}

# światło kryształu jasne, cień ciemny; palec wskazujący i kciuk zamknięte na krysztale, z lewej mankiet
CRYSTAL = """
....ss....
..ssgggg..
.ssggggGG.
ssssgggGGG
GGGgggGGGG
.sGGggGGG.
.ssGGgGGG.
..sGGgGG..
...sGgG...
....GG....
"""
HAND = """
......................ooo.
...................ooooos.
.................ooooosss.
pp.............oooosss....
aapp.....oooooooooss......
aaapooooooooosooooo.......
aaaposssooooosooooooooo...
aaaposssooosssooooooooos..
aaapossssoosdddddddsssss..
aaaposssssoosssoooooo.....
aaaposssssssooooooooos....
aaapossssssssddddsssss....
aaapddssssssssooooos......
aapp..dddsssssssssss......
pp.......ddddddddd........
"""
TRAY = """
aa..................pp
aa..................pp
aaa................ppp
.aaaaaaaaaaaaaaaaaapp.
..pppppppppppppppppp..
"""
ARROW = """
...oooo...
...ooos...
...ooos...
oooooossss
.ooooosss.
..ooosss..
...ooss...
....os....
"""
STILL = """
..aaaaa.....................
..ddddd.....................
..dossddddddddddddd.........
..dossssssssssssssddd.......
..dosdddddddddddssssdd......
..dosd..........dddssdd.....
..dosd..............dsd.....
.ddosdd.............dsd.....
ddooosdd...........aaaaa....
dooogssddd.........ddddd....
doogggggsd.........dossd....
dooggogggd........ddossdd...
dogggggggd.......ddoggssdd..
dogggogGGd.......doggggGsd..
ddggGGGGdd.......dggGGGGGd..
.dddGGddd........ddgGGGGdd..
..dddddd..........ddddddd...
aaaaaaaaaa.......aaaaaaaaa..
"""


def grid(txt):
    rows = txt.strip("\n").split("\n")
    w = max(map(len, rows))
    im = np.zeros((len(rows), w, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                im[y, x] = (*PAL[KEY[c]], 255)
    return im


def compose(*parts):
    """(napis, x, y) – każda część z własnym obrysem `void`."""
    im = np.zeros((H, W, 4), np.uint8)
    for txt, x, y in parts:
        g = grid(txt)
        lay = np.zeros((H + 2, W + 2, 4), np.uint8)
        lay[y + 1:y + 1 + g.shape[0], x + 1:x + 1 + g.shape[1]] = g
        s = lay[..., 3] > 0
        ring = np.zeros_like(s)
        ring[1:-1, 1:-1] = (s[:-2, 1:-1] | s[2:, 1:-1] | s[1:-1, :-2] | s[1:-1, 2:]) & ~s[1:-1, 1:-1]
        lay[ring] = (*PAL["void"], 255)
        lay = lay[1:-1, 1:-1]
        im[lay[..., 3] > 0] = lay[lay[..., 3] > 0]
    return im


def cross():
    y, x = np.mgrid[0:H, 0:W] + .5
    im = np.zeros((H, W, 4), np.uint8)
    u, v = x - 18, y - 12
    in_box = (np.abs(u) < 9) & (np.abs(v) < 9)
    m = in_box & ((np.abs(u - v) < 4) | (np.abs(u + v) < 4))
    im[m] = (*PAL["blood"], 255)
    im[m & (np.pad(m, ((1, 0), (0, 0)))[:-1] == 0)] = (*PAL["alarm"], 255)
    im[m & (np.pad(m, ((0, 1), (0, 0)))[1:] == 0)] = (*PAL["scab"], 255)
    p = np.pad(m, 1)
    im[(p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m] = (*PAL["void"], 255)
    return im


ICONS = {
    "ico_take": lambda: compose((CRYSTAL, 24, 5), (HAND, 1, 5)),
    "ico_go": lambda: compose((STILL, 4, 3)),
    "ico_store": lambda: compose((TRAY, 7, 18), (CRYSTAL, 7, 6), (ARROW, 19, 8)),
    "ico_leave": cross,
}

if __name__ == "__main__":
    extra = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    for name, mk in ICONS.items():
        used = name in ("ico_take", "ico_go")
        if used or extra:
            Image.fromarray(mk()).save((OUT if used else extra) / f"{name}.png")
