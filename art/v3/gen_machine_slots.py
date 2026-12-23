#!/usr/bin/env python3
"""Gniazda ekranu MASZYNY – pixel art w tokenach palety (Grafik, 22.12.2026 – ROBOCZE).

Wyjście (assets/ui/machines/slots/), alfa 0/255, tylko tokeny:
  slot_kind_{lit,dark}.png     186×165 (62×55 ×3, na ekranie ×4/3) – wnęka rodzaju Maszyny: kamienne węgary, ścięte nadproże, półka;
                               `lit` – w środku pada światło (Maszyna dostępna), `dark` – ciemno,
  slot_kind_bars.png           186×165 – krata z kłódką na wnękę bez schematu,
  slot_floor_{1,2,4}.png       84 / 170 / 342×100 (×2) – gniazdo Piwnicy zajęte przez Maszynę na 1, 2 albo 4 miejsca,
  slot_floor_empty.png         84×100 – wolne gniazdo: ciemny dół z płytą i czterema kotwami,
  slot_floor_sealed.png        84×100 – gniazdo jeszcze niedostępne: zamurowane, spięte klamrą,
  slot_lintel.png              780×30 (×2) – żelazna belka nagłówka rzędu.
Rozmiary = MachinesScreen (KIND, CELL). Użycie: python3 art/v3/gen_machine_slots.py
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixelize_palette import ROOT, _palette  # noqa: E402

OUT = os.path.join(ROOT, "assets/ui/machines/slots")
_n, _c, _r = _palette()
PAL = dict(zip(_n, (tuple(int(v) for v in c) for c in _c)))
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


class Px:
    def __init__(self, w, h, seed):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        self.rng = np.random.default_rng(seed)

    def r(self, x, y, w, h, tok):
        x0, y0 = max(0, x), max(0, y)
        self.a[y0:max(y0, y + h), x0:max(x0, x + w)] = (0, 0, 0, 0) if tok is None else (*PAL[tok], 255)

    def p(self, x, y, tok):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*PAL[tok], 255)

    def block(self, x, y, w, h, face="panel", hi="ash-light", lo="void-2"):
        """Kamień: spoina `void`, światło z góry-lewej, wyszczerbienia."""
        self.r(x, y, w, h, "void")
        self.r(x, y, w - 1, h - 1, face)
        self.r(x, y, w - 1, 1, hi)
        self.r(x, y, 1, h - 1, hi)
        self.r(x + 1, y + h - 2, w - 2, 1, lo)
        self.r(x + w - 2, y + 1, 1, h - 2, lo)
        for _ in range(max(1, w * h // 34)):
            cx, cy = x + self.rng.integers(1, max(2, w - 2)), y + self.rng.integers(1, max(2, h - 2))
            self.p(cx, cy, lo if self.rng.random() < 0.7 else hi)
        if self.rng.random() < 0.6:
            self.p(x, y, "void")
        if self.rng.random() < 0.4:
            self.p(x + w - 2, y + h - 2, "void")

    def chamfer(self, n):
        for i in range(n):
            for k in range(n - i):
                for x, y in ((k, i), (self.w - 1 - k, i), (k, self.h - 1 - i), (self.w - 1 - k, self.h - 1 - i)):
                    self.a[y, x] = 0
        solid = self.a[..., 3] > 0
        pad = np.pad(solid, 1)
        inner = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
        self.a[solid & ~inner] = (*PAL["void"], 255)

    def hollow(self, x, y, w, h, cut, lit, spot=None):
        """Wnętrze wnęki: cień pod nadprożem, światło ditherem ku dołowi; `cut` – ścięte górne rogi."""
        cx = x + (w - 1) / 2.0
        for j in range(h):
            for i in range(w):
                if min(i, w - 1 - i) + j < cut:
                    continue
                v = 0.0
                if lit:
                    half = (spot or w * 0.30) + j * 0.26
                    v = np.clip(1.25 - abs(x + i - cx) / half, 0, 1) * (0.55 + 0.45 * j / h)
                    v = v * 2.6 - (1.0 if j < 3 else 0.0)
                else:
                    v = 0.55 * j / h
                lvl = int(np.clip(np.floor(v + BAYER[(y + j) % 4, (x + i) % 4] * 0.999), 0, 3))
                self.p(x + i, y + j, ("void-deep", "void", "void-2", "wall-seam")[lvl])
        for i in range(w):  # krawędź cienia pod nadprożem
            j = max(0, cut - min(i, w - 1 - i))
            self.p(x + i, y + j, "ink")
        self.r(x, y + cut, 1, h - cut, "ink")

    def save(self, name, k):
        os.makedirs(OUT, exist_ok=True)
        im = Image.fromarray(self.a, "RGBA")
        im.resize((self.w * k, self.h * k), Image.NEAREST).save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, self.w * k, self.h * k)


def jamb(g, x, w, y0, y1, step):
    y, i = y0, 0
    while y < y1:
        h = min(step + (i % 2) * 3, y1 - y)
        if y1 - y - h < 4:
            h = y1 - y
        g.block(x, y, w, h, "panel" if i % 2 == 0 else "wall-seam", "ash-light" if i % 2 == 0 else "panel")
        y += h
        i += 1


def sill(g, y, h):
    """Żelazna półka z nitami; pas koloru rodziny rysuje gra (wgłębienie `ink`)."""
    g.r(0, y, g.w, h, "iron-shadow")
    g.r(0, y, g.w, 1, "ash-light")
    g.r(0, y + h - 1, g.w, 1, "void")
    g.r(5, y + 2, g.w - 10, 2, "ink")
    for x in (2, g.w - 3):
        g.p(x, y + 2, "flesh-dark")
        g.p(x, y + 3, "void")


def kind(lit):
    g = Px(62, 55, 7)
    jamb(g, 0, 8, 7, 49, 9)
    jamb(g, 54, 8, 7, 49, 10)
    x = 0
    for i, w in enumerate((14, 12, 10, 12, 14)):  # nadproże ze zwornikiem
        g.block(x, 0, w, 7, "panel" if i != 2 else "ash-light", "ash-light" if i != 2 else "flesh-dark")
        x += w
    g.r(8, 7, 46, 42, "panel")
    g.hollow(8, 6, 46, 43, 6, lit)
    for i in range(6):  # ścięte rogi nadproża – jaśniejszy skos
        g.p(8 + i, 6 + 5 - i, "ash-light")
        g.p(53 - i, 6 + 5 - i, "wall-seam")
    sill(g, 49, 6)
    g.chamfer(3)
    g.save("slot_kind_lit" if lit else "slot_kind_dark", 3)


LOCK = ["....vvvvvv....", "...vffffddv...", "..vfdvvvvddv..", "..vfv....vdv..", "..vfv....vdv..", "..vfv....vdv..",
        "vvvvvvvvvvvvvv", "vsssssssssssdv", "vsffffffffffdv", "vsffffvvffffdv", "vsffffvvffffdv", "vsfffffvfffvdv",
        "vsfffffvffffdv", "vsffffffffffdv", "vddddddddddddv", "vvvvvvvvvvvvvv"]


def bars():
    """Krata i mała kłódka u dołu – sylwetka Maszyny zostaje widoczna między prętami."""
    g = Px(62, 55, 9)
    for x in range(12, 52, 9):
        g.r(x - 1, 7, 4, 42, "void")
        g.r(x, 7, 2, 42, "panel")
        g.r(x, 7, 1, 42, "ash-light")
    for y in (13, 42):
        g.r(8, y - 1, 46, 5, "void")
        g.r(8, y, 46, 3, "panel")
        g.r(8, y, 46, 1, "ash-light")
        for x in range(12, 52, 9):
            g.p(x, y + 1, "flesh-dark")
    key = {"v": "void", "f": "flesh", "d": "flesh-dark", "s": "bone-shade"}
    for j, row in enumerate(LOCK):
        for i, ch in enumerate(row):
            if ch in key:
                g.p(24 + i, 29 + j, key[ch])
    g.save("slot_kind_bars", 3)


def floor_frame(cells, seed):
    w = cells * 42 + cells - 1
    g = Px(w, 50, seed)
    jamb(g, 0, 4, 3, 45, 9)
    jamb(g, w - 4, 4, 3, 45, 10)
    n = max(3, w // 16)
    xs = [round(i * w / n) for i in range(n + 1)]
    for i in range(n):
        g.block(xs[i], 0, xs[i + 1] - xs[i], 4, "panel" if i % 2 == 0 else "wall-seam", "ash-light")
    return g


def floor_used(cells):
    g = floor_frame(cells, 20 + cells)
    g.hollow(4, 3, g.w - 8, 42, 3, True, 12 + 0.22 * g.w)
    sill(g, 44, 6)
    for c in range(1, cells):  # granice miejsc na półce – tyle gniazd zajmuje
        x = c * 43 - 1
        g.r(x - 1, 44, 2, 6, "void")
        for y in range(6, 42, 5):
            g.r(x - 1, y, 1, 2, "void-2")
    g.chamfer(2)
    g.save(f"slot_floor_{cells}", 2)


def floor_empty():
    g = floor_frame(1, 31)
    g.hollow(4, 3, 34, 42, 3, False)
    # płyta montażowa z kotwami w perspektywie, na niej pusty obrys Maszyny
    g.r(7, 36, 28, 8, "void")
    g.r(8, 36, 26, 7, "panel")
    g.r(8, 36, 26, 1, "ash-light")
    g.r(12, 38, 18, 3, "ink")
    for x in (9, 31):
        for y in (37, 41):
            g.r(x, y, 2, 1, "flesh")
    for x in range(10, 32, 4):  # przerywany obrys – „tu stanie Maszyna”
        g.r(x, 12, 2, 1, "flesh-dark")
    for y in range(12, 34, 4):
        g.r(10, y, 1, 2, "flesh-dark")
        g.r(31, y, 1, 2, "flesh-dark")
    sill(g, 44, 6)
    g.chamfer(2)
    g.save("slot_floor_empty", 2)


def floor_sealed():
    g = Px(42, 50, 41)
    y, i = 0, 0
    while y < 50:
        h = min(10, 50 - y)
        x = -(i % 2) * 8
        while x < 42:
            w = 16
            x0, x1 = max(0, x), min(42, x + w)
            if x1 - x0 > 3:
                g.block(x0, y, x1 - x0, h, "void-2", "wall-seam", "void")
            x += w
        y += h
        i += 1
    for d in range(-1, 3):  # klamra na krzyż
        for t in range(4, 38):
            tok = "void" if d in (-1, 2) else ("panel" if d == 0 else "iron-shadow")
            yy = 5 + int(t * 0.95)
            g.p(t, yy + d, tok)
            g.p(41 - t, yy + d, tok)
    g.r(16, 20, 10, 11, "void")
    g.r(17, 21, 8, 9, "panel")
    g.r(17, 21, 8, 1, "ash-light")
    g.r(17, 21, 1, 9, "ash-light")
    g.r(19, 23, 3, 3, "void")
    g.r(20, 25, 1, 3, "void")
    g.chamfer(2)
    g.save("slot_floor_sealed", 2)


def lintel():
    g = Px(390, 15, 51)
    g.r(0, 0, 390, 15, "void")
    g.r(1, 1, 388, 13, "void-2")
    g.r(1, 1, 388, 1, "ash-light")
    g.r(1, 12, 388, 2, "iron-shadow")
    for x in (1, 379):
        g.r(x, 1, 10, 13, "iron-shadow")
        g.r(x, 1, 10, 1, "ash-light")
        g.r(x, 1, 1, 13, "ash-light")
        g.r(x + 4, 6, 3, 3, "flesh-dark")
        g.p(x + 4, 6, "bone-shade")
    for _ in range(160):
        g.p(int(g.rng.integers(12, 378)), int(g.rng.integers(3, 12)), "void" if g.rng.random() < 0.7 else "wall-seam")
    g.save("slot_lintel", 2)


if __name__ == "__main__":
    kind(True)
    kind(False)
    bars()
    for n in (1, 2, 4):
        floor_used(n)
    floor_empty()
    floor_sealed()
    lintel()
