#!/usr/bin/env python3
"""STEMPEL POKONANEGO BOSSA (BossEndStamp, 24.12.2026 – ROBOCZE): rogata czaszka demona przekreślona DWA RAZY (krzyż
z dwóch belek). Ten sam odcisk, ramka i tusz co reszta stempli bez słów (gen_stamp_signs.py, kierunek A, ciemne tło).
Krzyż przecina czaszkę pod oczodołami, żeby rogi, oczy i zęby zostały czytelne.

Użycie: python3 art/v3/gen_boss_stamp.py [plik wyjściowy] && godot --headless --import
        domyślnie assets/ui/stamp/stamp_boss_down.png (960×474)
"""
import sys

import numpy as np
from PIL import Image

import gen_stamp_signs as s
import gen_undevil_stamp as g

SEED = 85
WEAR = 0.6
CX = 700


def at(x, y):
    """Układ rysunku czaszki → płótno (cała wysokość piktogramu)."""
    return CX + x * 1.32, 8 + (y + 62) * 1.0


def both(a, pts, v=255):
    """Kształt i jego lustrzane odbicie."""
    for k in (-1, 1):
        a.poly([at(k * x, y) for x, y in pts], v)


def demon(a):
    c = s.curve
    # rogi: z boku czoła na zewnątrz i w górę, czubki do środka; karby u nasady
    both(a, c((110, 150), (240, 190), (312, 110), (236, -62)) + c((236, -62), (436, 50), (420, 280), (170, 270)))
    for x0, y0, x1, y1 in ((222, 112, 250, 280), (276, 84, 330, 250)):
        for k in (-1, 1):
            a.line(at(k * x0, y0), at(k * x1, y1), 17, 0)
    # czaszka: sklepienie, skronie, kości policzkowe, szczęka
    side = c((0, 92), (120, 88), (196, 146), (196, 262)) + [(180, 316), (212, 372), (190, 446), (142, 478), (134, 540)]
    a.poly([at(x, y) for x, y in side] + [at(-x, y) for x, y in side[::-1]])
    both(a, [(26, 286), (44, 232), (166, 172), (174, 244), (146, 300), (56, 326)], 0)  # oczodoły skośne, gniewne
    both(a, [(72, 272), (136, 236), (126, 278), (88, 294)])  # żar w oczach
    a.poly([at(0, 128), at(11, 176), at(0, 222), at(-11, 176)], 0)  # szczelina czoła
    both(a, [(5, 398), (30, 446), (24, 462), (5, 452)], 0)  # nos
    a.rect(*at(-134, 508), *at(134, 520), 0)
    for x in (-108, -66, -22, 22, 66, 108):  # zęby: równy rząd, kły dłuższe
        w, y = (22, 638) if abs(x) == 108 else (17, 584)
        a.poly([at(x - w, 520), at(x + w, 520), at(x + w * 0.6, y - 26), at(x, y), at(x - w * 0.6, y - 26)])


def boss_down():
    a = s.Art()
    demon(a)
    p, q = (90, 262), (1310, 694)
    r, t = (1310, 262), (90, 694)
    for u, v in ((p, q), (r, t)):
        a.line(u, v, 100, 0)
    a.line(p, q, 58, w2=74)
    a.line(r, t, 96, 0)  # druga belka przechodzi nad pierwszą
    a.line(r, t, 58, w2=74)
    return a


def render(w=960, h=474):
    old = g.sign_mask
    g.sign_mask = lambda W, H, box: s.mask_a(boss_down, W, H, box)
    rgb, a = g.imprint(w, h, (7, 7, w - 7, h - 7), True, SEED, g.INK_DARK, WEAR)
    g.sign_mask = old
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else g.OUT / "stamp_boss_down.png"
    render().save(out, optimize=True)
    print(out)
