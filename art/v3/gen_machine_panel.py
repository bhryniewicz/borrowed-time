#!/usr/bin/env python3
"""Części PANELU MASZYNY – pixel art w tokenach palety (Grafik, 23.12.2026 – ROBOCZE).

Wyjście (assets/ui/machines/panel/), alfa 0/255, tylko tokeny:
  mpanel_socket.png        176×176 (44×44 ×4) – otwarta oprawa kryształu: żelazny kołnierz ze śrubami, ciemne gniazdo,
  mpanel_claw.png          40×48 (10×12 ×4) – łapa oprawy (górna; pozostałe trzy to obroty co 90°),
  mpanel_arm.png           240×48 (60×12 ×4) – ramię łączące oprawę z Maszyną,
  mpanel_tray.png          804×216 (268×72 ×3) – zasobnik kryształów: żelazna szuflada, pięć przegródek i tabliczka.
Rozmiary = MachinePanelSockets / MachinePanelTray. Użycie: python3 art/v3/gen_machine_panel.py
"""
import os

import numpy as np

import gen_machine_slots as slots
from gen_machine_slots import BAYER, Px

slots.OUT = os.path.join(slots.ROOT, "assets/ui/machines/panel")


def octo(n, r, cx, cy):
    """Maska ośmiokąta o promieniu `r` na siatce n×n."""
    y, x = np.mgrid[0:n, 0:n]
    dx, dy = np.abs(x + 0.5 - cx), np.abs(y + 0.5 - cy)
    return (np.maximum(dx, dy) <= r) & (dx + dy <= r * 1.42)


def paint(g, mask, tok):
    g.a[mask] = (*slots.PAL[tok], 255)


def bolt(g, x, y):
    g.r(x - 1, y - 1, 4, 4, "void")
    g.r(x, y, 2, 2, "flesh-dark")
    g.p(x, y, "bone-shade")


def flange(seed):
    """Kołnierz: światło z lewej-góry, cień z prawej-dołu, wyszczerbienia."""
    n = 44
    g = Px(n, n, seed)
    paint(g, octo(n, 22, 22, 22), "void")
    body = octo(n, 21, 22, 22)
    paint(g, body, "panel")
    y, x = np.mgrid[0:n, 0:n]
    rim = body & ~octo(n, 19, 22, 22)
    paint(g, rim & (x + y < 40), "ash-light")
    paint(g, rim & (x + y > 48), "iron-shadow")
    for _ in range(60):
        px, py = g.rng.integers(2, 42, 2)
        if body[py, px]:
            g.p(px, py, "wall-seam" if g.rng.random() < 0.7 else "ash-light")
    for bx, by in ((7, 7), (35, 7), (7, 35), (35, 35)):
        bolt(g, bx, by)
    return g


def socket():
    g = flange(3)
    n = 44
    y, x = np.mgrid[0:n, 0:n]
    ring = octo(n, 17, 22, 22)
    paint(g, ring, "void")
    lip = octo(n, 16, 22, 22)
    paint(g, lip & (x + y < 44), "iron-shadow")
    paint(g, lip & (x + y >= 44), "ash-light")
    hole = octo(n, 15, 22, 22)
    v = 1.1 - np.hypot(x - 23, y - 25) / 15.0  # odrobina światła na dnie
    lvl = np.clip(np.floor(v * 1.8 + np.tile(BAYER, (11, 11))), 0, 2).astype(int)
    for i, tok in enumerate(("ink", "void-deep", "void")):
        paint(g, hole & (lvl == i), tok)
    for a, b in ((22, 13), (22, 31), (13, 22), (31, 22)):  # styki na dnie
        g.r(a - 1, b - 1, 2, 2, "scab-dark")
    g.save("mpanel_socket", 4)


def claw():
    """Łapa zaciskająca się od góry: trzon w kołnierzu, hak nad kamieniem."""
    g = Px(10, 12, 8)
    g.r(1, 0, 8, 7, "void")
    g.r(2, 0, 6, 6, "ash-light")
    g.r(2, 0, 1, 6, "flesh-dark")
    g.r(6, 0, 2, 6, "panel")
    g.r(2, 7, 6, 3, "void")
    g.r(3, 6, 4, 3, "flesh-dark")
    g.r(3, 6, 1, 3, "flesh")
    g.r(3, 10, 4, 1, "void")
    g.r(4, 9, 2, 1, "bone-shade")
    g.r(4, 2, 2, 2, "void")
    g.save("mpanel_claw", 4)


def arm():
    g = Px(60, 12, 12)
    g.r(0, 1, 60, 10, "void")
    g.r(0, 2, 60, 8, "panel")
    g.r(0, 2, 60, 1, "ash-light")
    g.r(0, 3, 60, 1, "flesh-dark")
    g.r(0, 8, 60, 2, "iron-shadow")
    for x in (4, 28, 50):
        g.r(x, 0, 6, 12, "void")
        g.r(x + 1, 1, 4, 10, "ash-light")
        g.r(x + 1, 1, 1, 10, "flesh-dark")
        g.r(x + 4, 2, 1, 9, "panel")
    for _ in range(26):
        g.p(int(g.rng.integers(0, 60)), int(g.rng.integers(4, 8)), "scab-dark" if g.rng.random() < 0.4 else "wall-seam")
    g.save("mpanel_arm", 4)


CELLS = 5  # po jednej na rodzaj kryształu
CELL, CELL_X, CELL_Y, CELL_H = 32, 5, 17, 50  # przegródka: szerokość z przegrodą, początek, wysokość
PLATE_X = CELL_X + CELL * CELLS + 3


def tray():
    w, h = 268, 72
    g = Px(w, h, 21)
    g.r(0, 0, w, h, "void")
    g.r(1, 1, w - 2, h - 2, "panel")
    for _ in range(420):
        g.p(int(g.rng.integers(2, w - 2)), int(g.rng.integers(2, h - 2)),
            "wall-seam" if g.rng.random() < 0.75 else "ash-light")
    g.r(1, 1, w - 2, 1, "ash-light")
    g.r(1, 1, 1, h - 2, "ash-light")
    g.r(1, h - 3, w - 2, 2, "iron-shadow")
    g.r(w - 3, 2, 2, h - 3, "iron-shadow")
    g.r(4, 3, w - 8, 11, "void")  # listwa z napisem
    g.r(5, 4, w - 10, 9, "void-2")
    g.r(5, 12, w - 10, 1, "iron-shadow")
    for i in range(CELLS):
        x = CELL_X + CELL * i
        g.r(x, CELL_Y - 1, CELL - 2, CELL_H + 1, "void")
        for j in range(CELL_H - 1):
            for k in range(CELL - 4):
                v = 0.9 * j / CELL_H + (0.4 if abs(k - (CELL - 4) // 2) < 8 else 0.0)
                lvl = int(np.clip(np.floor(v + BAYER[j % 4, k % 4] * 0.99), 0, 2))
                g.p(x + 1 + k, CELL_Y + j, ("void-deep", "void", "void-2")[lvl])
        g.r(x + 1, CELL_Y, CELL - 4, 2, "ink")
        g.r(x + 1, CELL_Y, 1, CELL_H - 1, "ink")
    g.r(PLATE_X - 1, CELL_Y - 1, w - PLATE_X - 4, CELL_H + 1, "void")  # tabliczka z opisem
    g.r(PLATE_X, CELL_Y, w - PLATE_X - 6, CELL_H - 1, "void-2")
    g.r(PLATE_X, CELL_Y, w - PLATE_X - 6, 1, "wall-seam")
    for x, y in ((7, 7), (w - 10, 7)):
        g.r(x, y, 3, 3, "flesh-dark")
        g.p(x, y, "bone-shade")
    g.chamfer(2)
    g.save("mpanel_tray", 3)


if __name__ == "__main__":
    socket()
    claw()
    arm()
    tray()
