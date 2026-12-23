#!/usr/bin/env python3
"""Znaki bębna destylacji: `sym_win` (alembik) i `sym_lose` (krzyż z rozbitą kolbą i dymem).

Siatka 48×48 komórek (na ekranie komórka 3 px), tylko tokeny palety, obrys `void`, światło z lewej góry.
Użycie: python3 gen_symbols.py  →  assets/ui/alembic_distill/sym_*.png (1 px = 1 komórka), potem godot --import.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/alembic_distill"
PAL = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N = 48
Y, X = np.mgrid[0:N, 0:N] + .5


class Art:
    def __init__(self):
        self.im = np.zeros((N, N, 4), np.uint8)

    def put(self, mask, tok):
        self.im[mask] = (*PAL[tok], 255)

    def solid(self):
        return self.im[..., 3] > 0

    def outline(self, tok="void"):
        s = np.pad(self.solid(), 1)
        ring = (s[:-2, 1:-1] | s[2:, 1:-1] | s[1:-1, :-2] | s[1:-1, 2:]) & ~self.solid()
        self.put(ring, tok)

    def save(self, name):
        OUT.mkdir(parents=True, exist_ok=True)
        Image.fromarray(self.im).save(OUT / f"{name}.png")


def circ(cx, cy, r, sq=1.0):
    return (X - cx) ** 2 + ((Y - cy) * sq) ** 2 < r * r


def box(x0, y0, x1, y1):
    return (X > x0) & (X < x1) & (Y > y0) & (Y < y1)


def bar(x0, y0, x1, y1, w):
    dx, dy = x1 - x0, y1 - y0
    ln = np.hypot(dx, dy)
    u = ((X - x0) * dx + (Y - y0) * dy) / ln
    v = ((X - x0) * dy - (Y - y0) * dx) / ln
    return (u > 0) & (u < ln) & (np.abs(v) < w / 2), v / (w / 2), u / ln


def pipe_mask(w):
    """Rura: łuk z szyi w prawo i w dół do odbieralnika."""
    cx, cy, r = 27, 19, 11.0
    d = np.hypot(X - cx, Y - cy)
    arc = (np.abs(d - r) < w / 2) & (Y < cy) & (X > cx - 1)
    down = (np.abs(X - (cx + r)) < w / 2) & (Y >= cy) & (Y < 28)
    into = box(18, cy - r - w / 2, cx, cy - r + w / 2)
    return arc | down | into, d - r


def win():
    a = Art()
    # palenisko: ruszt i nogi
    a.put(box(3, 42, 45, 46), "ash-light")
    a.put(box(3, 42, 45, 43), "flesh-dark")
    a.put(box(3, 45, 45, 46), "panel")
    for x in (5, 38):
        a.put(box(x, 46, x + 5, 47), "panel")
    # rura
    m, v = pipe_mask(5)
    a.put(m, "flesh-dark")
    m2, _ = pipe_mask(3)
    a.put(m2, "grace")
    a.put(m & (v > 1.4) & (Y < 19) & (X > 27), "bone-shade")
    a.put(m & (X > 39.5) & (Y >= 19), "scab")
    # szyja z kołnierzem
    a.put(box(12, 4, 22, 24), "flesh-dark")
    a.put(box(13, 4, 21, 24), "grace-dark")
    a.put(box(14, 6, 16, 22), "bone")
    a.put(box(10, 1, 24, 5), "ash-light")
    a.put(box(10, 1, 24, 2), "flesh")
    a.put(box(10, 1, 13, 5), "flesh")
    # bańka
    a.put(circ(17, 31, 13.9), "flesh-dark")
    a.put(circ(17, 31, 12.2), "void")
    liq = circ(17, 31, 11.6)
    a.put(liq & (Y > 23), "grace")
    a.put(liq & (Y > 23) & ~circ(14.5, 28.5, 12.2), "grace-dark")
    a.put(liq & (Y > 23) & (Y < 25), "bone-shade")
    a.put(liq & (Y > 24) & (Y < 25) & (X > 12) & (X < 22), "bone")
    shine = circ(17, 31, 10) & ~circ(19.2, 32.4, 10.2) & (Y > 25.5) & (Y < 36)
    a.put(shine, "bone")
    for x, y in ((20, 29), (14, 33), (23, 34), (18, 37), (21, 25)):
        a.put(box(x, y, x + 2, y + 2), "bone-shade")
    a.put(box(20, 29, 21, 30) | box(23, 34, 24, 35), "bone")
    # odbieralnik
    a.put(box(34, 26, 42, 29), "ash-light")
    a.put(box(34, 26, 42, 27), "flesh")
    a.put(circ(38, 35, 6.9), "flesh-dark")
    a.put(circ(38, 35, 5.4), "grace")
    a.put(circ(38, 35, 5.4) & ~circ(36.6, 33.6, 5.6), "grace-dark")
    a.put(box(34, 32, 35, 36) | box(35, 31, 36, 33), "bone")
    # błysk wygranej
    for x, y in ((29, 24), (45, 20)):
        a.put(box(x - 1, y - 2, x, y + 3) | box(x - 3, y, x + 2, y + 1), "bone")
    a.outline()
    a.outline()
    return a


def lose():
    a = Art()
    rng = np.random.default_rng(4)
    # rozbita kolba w tle: ciemne szkło z wyrwą
    b = circ(24, 29, 16)
    jag = 22 + 3 * np.abs(((X * .35) % 2) - 1) * 2 - (np.abs(X - 24) < 3) * -3
    b &= (Y > jag)
    a.put(b, "flesh-dark")
    a.put(circ(24, 29, 14.4) & (Y > jag + 1), "panel")
    a.put(circ(24, 29, 14.4) & (Y > jag + 1) & ~circ(21, 26, 14.6), "void-2")
    a.put(box(8, 44, 40, 46), "ash-light")
    a.put(box(8, 45, 40, 46), "panel")
    # odłamki
    for x, y, s in ((6, 14, 3), (42, 13, 3), (3, 27, 2), (44, 30, 2), (10, 6, 2)):
        a.put((np.abs(X - x) + np.abs(Y - y) < s) & (X + Y > x + y - s * .6), "flesh-dark")
        a.put((np.abs(X - x) + np.abs(Y - y) < s) & (X + Y <= x + y - s * .6), "bone-shade")
    # dym
    for x, y, r in ((24, 4, 3.6), (28, 7, 3.2), (20, 8, 3.0)):
        a.put(circ(x, y, r), "ash-light")
        a.put(circ(x - .8, y - .8, r - 1.4), "flesh-dark")
    a.outline()
    # krzyż: dwie sztaby, wyszczerbione, ze światłem od góry
    cross = Art()
    for x0, y0, x1, y1 in ((8, 41, 40, 9), (8, 9, 40, 41)):
        m, v, u = bar(x0, y0, x1, y1, 10)
        up = -v if x0 < x1 and y0 > y1 else v
        n = np.sin(X * 1.7) * np.cos(Y * 1.3)
        cross.put(m, "blood")
        cross.put(m & (up > .45), "alarm")
        cross.put(m & (up < -.5), "scab")
        cross.put(m & (up > .74) & (n > -.35), "bone-shade")
        nick = m & (np.abs(v) > .72) & (rng.random((N, N)) < .10)
        cross.im[nick] = 0
    solid = cross.solid()
    ring = Art()
    ring.im = cross.im.copy()
    ring.outline()
    ring.outline()
    a.im[ring.solid()] = ring.im[ring.solid()]
    assert solid.any()
    return a


if __name__ == "__main__":
    win().save("sym_win")
    lose().save("sym_lose")
