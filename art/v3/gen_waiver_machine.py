#!/usr/bin/env python3
"""Maszynka losująca Działu Umów (CreditWaiverDraw) – pixel art w rodzinie bębna Alembiku: komórka = 3 px ekranu,
tylko tokeny palety, bez przezroczystości częściowej. python3 art/v3/gen_waiver_machine.py → assets/ui/waiver_machine/
  cabinet.png     kamienna szafa 180×230 z otworem okna bębna 90×110 (WINDOW),
  drum_field.png  dwa pola 100×70 na bęben (tabliczka z gen_drum_field.py): rozpięte kajdany | rogata czaszka ×2 –
                  te same znaki co odciski `stamp_waived` i `stamp_double`; zawija je alembic_distill_drum.gdshader,
  lever.png       wajcha, 3 klatki 26×86 (góra, środek, dół), pawl.png – zapadka 26×13, sworzeń w (19, 6).
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent / "three/alembic_distill"))
import gen_drum_field as df
import gen_stamp_signs as st

OUT = df.ROOT / "assets/ui/waiver_machine"
P = df.P
W, H, CX = 180, 230, 90
WINDOW = (45, 66, 135, 176)  # otwór okna bębna
PLATE = (27, 188, 153, 203)  # tabliczka z karą


class Sheet:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = np.zeros((h, w, 4), np.uint8)

    def mask(self, fn):
        im = Image.new("L", (self.w, self.h), 0)
        fn(ImageDraw.Draw(im))
        return np.asarray(im) > 0

    def poly(self, pts):
        return self.mask(lambda d: d.polygon([tuple(p) for p in pts], fill=255))

    def rect(self, x0, y0, x1, y1, cut=0):
        """Prostokąt [x0, x1) × [y0, y1) ze ściętymi schodkowo rogami."""
        y, x = np.mgrid[0:self.h, 0:self.w]
        dx, dy = np.minimum(x - x0, x1 - 1 - x), np.minimum(y - y0, y1 - 1 - y)
        return (dx >= 0) & (dy >= 0) & (dx + dy >= cut)

    def fill(self, m, tone):
        self.c[m] = P[tone] + (255,)

    def block(self, m, tone="panel", light="ash-light", dark="wall-seam", deep="void-2", w=1, line="void-deep"):
        """Bryła: ciemny obrys, światło z lewej-góry, cień z prawej-dołu."""
        grown = m.copy()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            grown |= df.shift(m, dx, dy)
        self.fill(grown & ~m, line)
        self.fill(m, tone)
        for k in range(w + 1, 0, -1):
            self.fill(m & ~df.shift(m, -k, -k), deep if k == 1 else dark)
        for k in range(w, 0, -1):
            self.fill(m & ~df.shift(m, k, k), light)

    def spots(self, m, items):
        for x, y, w, h, t in items:
            self.fill(m & self.rect(x, y, x + w, y + h), t)

    def save(self, name):
        Image.fromarray(self.c).save(OUT / name, optimize=True)
        print(name, self.w, self.h)


def sign(art, w):
    """Piktogram stempla na siatce komórek: maska o szerokości w."""
    im = art.done()
    im = im.resize((w, round(im.height * w / im.width)), Image.BOX)
    return np.asarray(im) > 118


def put(c, m, x, y, fill, lo, hi):
    """Znak wykuty w kamieniu i wypełniony farbą: górna-lewa krawędź w cieniu, pod dolną-prawą światło."""
    full = np.zeros(c.shape[:2], bool)
    full[y:y + m.shape[0], x:x + m.shape[1]] = m
    c[df.shift(full, 1, 1) & ~full] = P["ash-light"]
    c[full] = P[fill]
    c[full & ~df.shift(full, 1, 1)] = P[lo]
    c[full & ~df.shift(full, -1, -1) & df.shift(full, 1, 1)] = P[hi]


CUFF = """
....................1.....
................1....1....
.................1....1...
......................1...
.............1111....1....
............11..11........
............1....1..1.....
........111.11..11........
.......11.111111..........
.......1....1.............
.......11..11.............
.....1111111111...........
.....1111111111...........
.....1111..1111...........
...11111111111111.........
..111111111111111111......
.111111........111111.....
.11111..........11111.....
11111............11111....
1111..............1111....
1111..............1111....
1111..............1111....
1111..............1111....
1111..............1111....
11111............11111....
.11111..........11111.....
.111111........111111.....
..11111111..11111111......
...1111111..1111111.......
.....11111..11111.........
"""


def cuffs():
    """Kajdany z zerwanym łańcuchem na siatce komórek: połowa z wzoru, druga w odbiciu, w środku iskry pęknięcia."""
    rows = [r.ljust(26, ".") for r in CUFF.split()]
    half = np.array([[ch == "1" for ch in r] for r in rows])
    return np.hstack([half, half[:, ::-1]])


def skull():
    a = st.Art()
    st.skull(a, 700, 400)
    return a


TWO = ["......####.", ".....#....#", "1...1.....#", ".1.1.....#.", "..1....##..", ".1.1..#....", "1...1#.....", ".....######"]


def times_two():
    """„×2” z siatki – litera musi trafić w komórki."""
    m = np.array([[ch != "." for ch in r] for r in TWO])
    return np.kron(m, np.ones((2, 2), bool))


def drum():
    win, lose = df.field(False), df.field(False)
    m = cuffs()
    put(win, m, 50 - m.shape[1] // 2, 35 - m.shape[0] // 2, "grace", "grace-dark", "grace")
    m = sign(skull(), 34)
    t = times_two()
    top = 35 - (m.shape[0] + 2 + t.shape[0]) // 2
    put(lose, m, 50 - m.shape[1] // 2, top, "blood", "scab", "alarm")
    full = np.zeros(lose.shape[:2], bool)
    full[top + m.shape[0] + 2:, 50 - t.shape[1] // 2:][:t.shape[0], :t.shape[1]] = t
    lose[df.shift(full, 1, 1)] = P["void"]
    lose[full] = P["bone"]
    Image.fromarray(np.hstack([win, lose])).save(OUT / "drum_field.png", optimize=True)


def gothic(x, y0, y1, r, k=1.35):
    """Ostrołuk: środek x, wierzchołek y0, dół y1, pół szerokości r."""
    pts = []
    h = r * k
    for i in range(13):
        t = i / 12
        pts.append((x - r * (1 - t) ** 0.62 if t < 1 else x, y0 + h * (1 - t)))
    left = pts
    right = [(2 * x - px, py) for px, py in reversed(left)]
    return [(x - r, y1)] + left + right + [(x + r, y1)]


def pillar(s, x0):
    x1, xc = x0 + 22, x0 + 11
    s.block(s.poly([(xc, 24), (xc + 1, 24), (x1 - 4, 64), (x0 + 3, 64)]))  # iglica
    s.fill(s.rect(xc + 1, 30, xc + 2, 62), "wall-seam")
    s.block(s.rect(x0 + 1, 63, x1 - 1, 68))
    s.block(s.rect(x0 + 2, 74, x1 - 2, 180), "wall-seam", "panel", "void-2")
    s.block(s.rect(x0, 68, x1, 75, 2))
    s.block(s.rect(x0, 174, x1, 182, 2))
    # okno działu: zimna zieleń za kratą
    s.block(s.poly(gothic(xc, 82, 164, 7)), "void-deep", "void-deep", "ash-light", "ash-light")
    pane = s.poly(gothic(xc, 85, 162, 5))
    s.fill(pane, "grace-dark")
    s.fill(pane & s.rect(xc - 5, 92, xc, 128), "grace")
    s.fill(pane & s.rect(xc - 5, 146, xc + 7, 163), "scab-dark")
    s.fill(pane & s.rect(xc - 5, 138, xc + 7, 146) & (np.indices(pane.shape).sum(0) % 2 == 0), "scab-dark")
    s.fill(s.rect(xc, 84, xc + 1, 163), "void-deep")
    for y in (102, 120, 138, 154):
        s.fill(s.rect(xc - 6, y, xc + 7, y + 1) & s.poly(gothic(xc, 83, 163, 6)), "void-deep")


def stamp_tool(s, x, y):
    """Stempel działu w łuku: rączka, talerz i świeży tusz."""
    for m, t in ((s.mask(lambda d: d.ellipse([x - 5, y, x + 5, y + 9], fill=255)), "blood"),
                 (s.rect(x - 2, y + 8, x + 3, y + 17), "blood"),
                 (s.poly([(x - 3, y + 17), (x + 3, y + 17), (x + 9, y + 23), (x - 9, y + 23)]), "blood"),
                 (s.rect(x - 11, y + 23, x + 12, y + 27), "blood"), (s.rect(x - 9, y + 29, x + 10, y + 31), "scab")):
        s.fill(df.shift(m, 1, 1), "ash-light")
        s.fill(m, t)
        s.fill(m & ~df.shift(m, 1, 1), "scab")
    s.fill(s.rect(x - 3, y + 3, x - 1, y + 5), "alarm")


def cabinet():
    s = Sheet(W, H)
    # korpus i cokół
    s.block(s.rect(12, 62, 168, 210), "wall-seam", "panel", "void-2")
    s.block(s.rect(7, 208, 173, 217, 2), w=1)
    s.block(s.rect(1, 216, 179, 229, 3), w=2)
    s.spots(s.rect(4, 220, 175, 226), [(14, 220, 18, 3, "wall-seam"), (20, 223, 9, 2, "wall-seam"),
            (66, 222, 14, 3, "wall-seam"), (134, 219, 12, 3, "ash-light"), (150, 223, 16, 3, "wall-seam")])
    for x in (60, 119):
        s.fill(s.rect(x, 217, x + 1, 229), "void")
    # łuk: klińce, w środku płyta ze stemplem
    s.block(s.poly(gothic(CX, 2, 64, 51, 1.0)), w=2)
    s.fill(s.poly(gothic(CX, 11, 64, 42, 1.0)), "void-deep")
    inner = s.poly(gothic(CX, 13, 62, 40, 1.0))
    s.fill(inner, "scab-deep")
    s.fill(inner & ~df.shift(inner, 2, 2), "iron-shadow")
    ring = s.poly(gothic(CX, 2, 64, 51, 1.0)) & ~s.poly(gothic(CX, 11, 64, 42, 1.0))
    for a in (-66, -44, -24, 24, 44, 66):
        t = math.radians(a)
        s.fill(ring & s.mask(lambda d: d.line([(CX, 72), (CX + 90 * math.sin(t), 72 - 90 * math.cos(t))], fill=255)), "void")
    s.block(s.poly([(CX, 0), (CX + 8, 9), (CX + 5, 17), (CX - 5, 17), (CX - 8, 9)]))  # zwornik
    s.block(s.mask(lambda d: d.ellipse([CX - 21, 20, CX + 21, 62], fill=255)), "panel", "ash-light")
    stamp_tool(s, CX, 25)
    for x in (14, 144):
        pillar(s, x)
    # rama okna: żelazo na kamieniu, nity
    x0, y0, x1, y1 = WINDOW
    s.block(s.rect(x0 - 7, y0 - 7, x1 + 7, y1 + 7, 11), w=2)
    s.fill(s.rect(x0 - 2, y0 - 2, x1 + 2, y1 + 2, 9), "void-deep")
    s.spots(s.rect(x0 - 5, y0 - 5, x1 + 5, y1 + 5) & ~s.rect(x0 - 2, y0 - 2, x1 + 2, y1 + 2, 9),
            [(60, 62, 16, 2, "wall-seam"), (102, 178, 20, 2, "wall-seam"), (40, 96, 2, 14, "wall-seam"),
             (138, 138, 2, 12, "wall-seam"), (112, 61, 10, 1, "wall-seam")])
    for x, y in ((x0 + 3, y0 - 4), (x1 - 5, y0 - 4), (x0 + 3, y1 + 2), (x1 - 5, y1 + 2)):
        s.fill(s.rect(x - 1, y - 1, x + 3, y + 3), "void")
        s.fill(s.rect(x, y, x + 2, y + 2), "flesh-dark")
        s.fill(s.rect(x, y, x + 1, y + 1), "flesh")
    s.c[s.rect(x0, y0, x1, y1, 8)] = 0
    # tabliczka z karą
    px0, py0, px1, py1 = PLATE
    s.block(s.rect(px0 - 3, py0 - 3, px1 + 3, py1 + 3, 2))
    s.fill(s.rect(px0, py0, px1, py1), "void-deep")
    s.fill(s.rect(px0, py0, px1, py0 + 1), "ink")
    # gniazdo wajchy na prawym boku
    s.block(s.rect(169, 122, 178, 146, 2), "wall-seam", "ash-light")
    s.save("cabinet.png")


def lever():
    """Oś (6, 48) – w gnieździe szafy; gałka w tuszu działu."""
    s = Sheet(26 * 3, 86)
    for i, (dx, dy) in enumerate(((11, -36), (14, 2), (11, 32))):
        x, y = 26 * i + 5, 46
        a, b = (x, y), (x + dx, y + dy)
        arm = s.mask(lambda d: d.line([a, b], fill=255, width=3))
        s.block(arm, "panel", "ash-light", "wall-seam", "wall-seam")
        s.block(s.mask(lambda d: d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=255)), "wall-seam", "ash-light")
        s.block(s.mask(lambda d: d.ellipse([b[0] - 5, b[1] - 5, b[0] + 5, b[1] + 5], fill=255)), "blood", "blood", "scab",
                "scab")
        s.fill(s.rect(b[0] - 3, b[1] - 3, b[0] - 1, b[1] - 1), "alarm")
    s.save("lever.png")


def pawl():
    s = Sheet(26, 13)
    m = s.poly([(1, 6), (15, 1), (22, 1), (24, 4), (24, 8), (22, 11), (15, 11)])
    s.block(m, "flesh-dark", "flesh", "scab", "scab-dark", line="void")
    s.fill(s.rect(17, 4, 22, 9), "void")
    s.fill(s.rect(18, 5, 20, 7), "ash-light")
    s.save("pawl.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    cabinet()
    drum()
    lever()
    pawl()
