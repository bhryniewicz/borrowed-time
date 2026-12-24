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


def both(a, pts, v=255):
    """Kształt i jego lustrzane odbicie."""
    for k in (-1, 1):
        a.poly([(CX + k * x, y) for x, y in pts], v)


def demon(a):
    c = s.curve
    # rogi: z boku czoła na zewnątrz i w górę, czubki do środka; karby u nasady
    both(a, c((120, 158), (250, 190), (330, 120), (262, -62)) + c((262, -62), (440, 60), (420, 270), (176, 262)))
    for x0, y0, x1, y1 in ((226, 118, 262, 268), (286, 92, 344, 236)):
        a.line((CX + x0, y0), (CX + x1, y1), 15, 0)
        a.line((CX - x0, y0), (CX - x1, y1), 15, 0)
    # czaszka: sklepienie, skronie, kości policzkowe, szczęka
    side = (c((0, 96), (120, 92), (196, 150), (196, 262)) + [(182, 306), (214, 352), (196, 420), (140, 452), (128, 520)])
    a.poly([(CX + x, y) for x, y in side] + [(CX - x, y) for x, y in side[::-1]])
    # brwi i oczodoły skośne, gniewne
    both(a, [(34, 306), (62, 262), (164, 232), (170, 300), (138, 344), (62, 348)], 0)
    both(a, [(82, 304), (128, 288), (120, 318), (94, 324)])  # źrenice-żar
    a.poly([(CX, 160), (CX + 13, 216), (CX, 262), (CX - 13, 216)], 0)  # szczelina czoła
    a.poly([(CX, 352), (CX + 36, 428), (CX + 9, 414), (CX, 428), (CX - 9, 414), (CX - 36, 428)], 0)  # nos
    # zęby: równy rząd, kły dłuższe od reszty, pod spodem żuchwa
    a.rect(CX - 128, 508, CX + 128, 524, 0)
    for x in (-96, -56, -19, 19, 56, 96):
        w, y = (22, 622) if abs(x) == 96 else (16, 574)
        a.poly([(CX + x - w, 524), (CX + x + w, 524), (CX + x + w * 0.55, y - 14), (CX + x, y), (CX + x - w * 0.55, y - 14)])
    both(a, [(150, 470), (178, 452), (168, 640), (96, 716), (0, 716), (0, 664), (74, 660), (132, 604)])


def boss_down():
    a = s.Art()
    base = s.Art()
    demon(base)
    a.paste(base, 0, 0, 0, (CX, 350))
    y = 436  # środek krzyża
    for x0, y0, x1, y1 in ((120, 180, 1280, 692), (1280, 180, 120, 692)):
        a.line((x0, y0), (x1, y1), 142, 0)
    a.line((120, 180), (1280, 692), 74, w2=92)
    a.line((1280, 180), (120, 692), 112, 0)  # druga belka przechodzi nad pierwszą
    a.line((1280, 180), (120, 692), 74, w2=92)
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
