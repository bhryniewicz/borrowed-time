#!/usr/bin/env python3
"""MAGAZYN i progi z zegarem Alembiku – pixel art w tokenach palety, piksel = 3×3 px ekranu (Grafik, 23.12.2026 –
ROBOCZE).

Wyjście (assets/ui/alembic_store/), alfa 0/255, tylko tokeny:
  store_tile.png    120×156 (40×52) – wariant A: osobna kamienna tabliczka jak pole automatu: nisza na symbol,
                    pod nią wykute pole na liczbę,
  store_lintel.png  648×36 (216×12) – wariant A: kamienna listwa z napisem nad rzędem tabliczek,
  store_shelf.png   648×228 (216×76) – wariant B: regał z pięcioma ostrołukowymi wnękami, półką i mosiężnymi plakietkami,
  store_hang.png    186×102 (62×34) – wariant C: tabliczka wisząca (symbol z lewej, liczba z prawej, ucha na łańcuchy),
  store_board.png   186×39 (62×13) – wariant C: górna tabliczka z napisem,
  store_link.png    15×24 (5×8) – ogniwo łańcucha,
  still_sill.png    240×54 (80×18) – kamienny próg wnęki naczynia z okienkiem zegara (jak zegar pod automatem).
Rozmiary = AlembicStore, AlembicTimer. Użycie: python3 art/v3/gen_alembic_store.py
"""
import os

import numpy as np

import gen_machine_slots as slots
from gen_machine_slots import BAYER, Px

slots.OUT = os.path.join(slots.ROOT, "assets/ui/alembic_store")
NICHES, STEP, FIRST = 5, 42, 5


def stone(g, x, y, w, h, wear=26):
    """Płyta: lico `panel`, światło z góry-lewej, cień z dołu-prawej, spękania i przetarcia."""
    g.r(x, y, w, h, "panel")
    g.r(x, y, w, 1, "ash-light")
    g.r(x, y, 1, h, "ash-light")
    g.r(x, y + h - 1, w, 1, "iron-shadow")
    g.r(x + w - 1, y, 1, h, "iron-shadow")
    for _ in range(w * h // wear):
        px, py = x + int(g.rng.integers(1, w - 1)), y + int(g.rng.integers(1, h - 1))
        g.p(px, py, "wall-seam" if g.rng.random() < 0.8 else "ash-light")
    for _ in range(max(1, w // 40)):  # rysa schodzi od górnej krawędzi
        px = x + int(g.rng.integers(4, w - 4))
        for j in range(int(g.rng.integers(2, 5))):
            g.p(px, y + j, "void-2")
            px += int(g.rng.integers(-1, 2))


def recess(g, x, y, w, h, cut=2, cols=("void", "void-2", "wall-seam")):
    """Zagłębienie: cień pod górną krawędzią i z lewej, jaśniejsze dno ku dołowi (dither), blik na dolnej wardze."""
    for j in range(h):
        for i in range(w):
            if min(i, w - 1 - i) + min(j, h - 1 - j) < cut:
                continue
            v = 0.35 + 1.5 * j / h + (0.45 if abs(i - w / 2) < w * 0.3 else 0.0)
            lvl = int(np.clip(np.floor(v + BAYER[j % 4, i % 4] * 0.9), 0, 2))
            if j < 2 or i == 0:
                lvl = 0
            g.p(x + i, y + j, cols[lvl])
    g.r(x + cut, y + h, w - 2 * cut, 1, "ash-light")
    g.r(x + w, y + cut, 1, h - 2 * cut, "ash-light")


def tile():
    g = Px(40, 52, 5)
    g.r(0, 0, 40, 52, "void")
    stone(g, 1, 1, 38, 50)
    recess(g, 3, 3, 34, 34, 3)
    recess(g, 5, 40, 30, 9, 1, ("void-deep", "void", "void"))
    for x, y in ((2, 2), (37, 2), (2, 49), (37, 49)):
        g.p(x, y, "flesh-dark")
    g.chamfer(3)
    g.save("store_tile", 3)


def lintel():
    g = Px(216, 12, 9)
    g.r(0, 0, 216, 12, "void")
    stone(g, 1, 1, 214, 10)
    for x in (4, 209):
        g.r(x, 4, 3, 3, "void")
        g.r(x, 4, 2, 2, "flesh-dark")
        g.p(x, 4, "bone-shade")
    g.chamfer(2)
    g.save("store_lintel", 3)


def arch(w, h):
    """Maska ostrołukowej wnęki."""
    y, x = np.mgrid[0:h, 0:w]
    c, r = (w - 1) / 2.0, w * 0.70
    head = (np.hypot(x - (c - (r - w / 2)), y - h * 0.58) <= r) & (np.hypot(x - (c + (r - w / 2)), y - h * 0.58) <= r)
    return np.where(y < h * 0.58, head, True)


def shelf():
    w, h = 216, 76
    g = Px(w, h, 31)
    g.r(0, 0, w, h, "void")
    stone(g, 1, 1, w - 2, 10)  # gzyms z napisem
    stone(g, 3, 12, w - 6, 45)
    nw, nh = 36, 41
    m = arch(nw, nh)
    for n in range(NICHES):
        x = FIRST + STEP * n + 1
        y = 14
        for j in range(nh):
            for i in range(nw):
                if not m[j, i]:
                    continue
                edge = not (0 < i < nw - 1 and j > 0 and m[j - 1, i] and m[j, i - 1] and m[j, i + 1])
                if edge:  # ościeże: z lewej w cieniu, z prawej łapie światło
                    g.p(x + i, y + j, "iron-shadow" if i < nw * 0.55 else "ash-light")
                    continue
                v = 0.1 + 1.5 * j / nh + (0.5 if abs(i - nw / 2) < 8 + j * 0.2 else 0.0)
                g.p(x + i, y + j, ("void-deep", "void", "void-2")[int(np.clip(v + BAYER[j % 4, i % 4] * 0.9, 0, 2))])
        if n:  # filar między wnękami
            g.r(x - 4, 26, 1, 30, "iron-shadow")
            g.r(x - 3, 26, 1, 30, "ash-light")
    g.r(0, 55, w, 21, "void")  # półka: blat i czoło
    g.r(1, 55, w - 2, 2, "ash-light")
    for x in range(1, w - 1):
        if g.rng.random() < 0.35:
            g.p(x, 55, "flesh-dark")
    g.r(1, 57, w - 2, 1, "iron-shadow")
    stone(g, 1, 58, w - 2, 17)
    for n in range(NICHES):  # mosiężna plakietka
        x = FIRST + STEP * n + 4
        g.r(x, 60, 30, 13, "void")
        g.r(x + 1, 61, 28, 11, "flesh-dark")
        g.r(x + 1, 61, 28, 1, "flesh")
        g.r(x + 1, 61, 1, 11, "flesh")
        g.r(x + 3, 63, 24, 7, "scab-deep")
        g.r(x + 3, 62, 24, 1, "scab-dark")
        g.r(x + 2, 71, 27, 1, "scab-dark")
        for bx, by in ((x + 1, 61), (x + 28, 61), (x + 1, 71), (x + 28, 71)):
            g.p(bx, by, "bone-shade")
    g.chamfer(2)
    g.save("store_shelf", 3)


def hang():
    g = Px(62, 34, 14)
    g.r(0, 0, 62, 34, "void")
    stone(g, 1, 1, 60, 32)
    recess(g, 2, 1, 34, 31, 3)
    recess(g, 39, 10, 19, 14, 1, ("void-deep", "void", "void"))
    for y0 in (1, 28):
        for x in (43, 53):
            g.r(x - 1, y0, 5, 4, "void")
            g.r(x, y0 + 1, 3, 2, "flesh-dark")
            g.p(x, y0 + 1, "bone-shade")
    g.chamfer(3)
    g.save("store_hang", 3)


def board():
    g = Px(62, 13, 17)
    g.r(0, 0, 62, 13, "void")
    stone(g, 1, 1, 60, 11)
    g.chamfer(2)
    g.save("store_board", 3)


def link():
    g = Px(5, 8, 1)
    g.r(0, 0, 5, 6, "void")
    g.r(1, 1, 3, 4, "flesh-dark")
    g.r(1, 1, 1, 4, "bone-shade")
    g.r(2, 2, 1, 2, "void")
    g.r(1, 5, 3, 3, "void")
    g.r(2, 5, 1, 3, "ash-light")
    g.save("store_link", 3)


def sill():
    g = Px(80, 18, 23)
    g.r(0, 0, 80, 18, "void")
    stone(g, 1, 1, 78, 5)  # blat progu – na nim stoi naczynie
    g.r(4, 6, 72, 1, "iron-shadow")
    stone(g, 4, 7, 72, 10)
    g.r(0, 6, 4, 12, None)
    g.r(76, 6, 4, 12, None)
    for j in range(15):  # okienko zegara: ścięte rogi, ciemne wnętrze, żelazna ramka
        for i in range(44):
            d = min(i, 43 - i) + min(j, 14 - j)
            b = min(i, 43 - i, j, 14 - j)
            if d < 3:
                continue
            tok = "void" if b == 0 or d == 3 else ("ash-light" if b == 1 or d == 4 else "void-deep")
            if b == 2 and tok == "void-deep":
                tok = "ink"
            g.p(18 + i, 2 + j, tok)
    for x in (9, 68):
        g.r(x, 10, 4, 4, "void")
        g.r(x + 1, 11, 2, 2, "flesh-dark")
        g.p(x + 1, 11, "bone-shade")
    g.chamfer(1)
    g.save("still_sill", 3)


if __name__ == "__main__":
    os.makedirs(slots.OUT, exist_ok=True)
    tile()
    lintel()
    shelf()
    hang()
    board()
    link()
    sill()
