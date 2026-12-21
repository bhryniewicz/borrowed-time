#!/usr/bin/env python3
"""Makieta Alembiku (c): przycisk ZBIERZ przy gotowej przegrodzie (Grafik, 21.12.2026) – tylko obraz.

Zamiast pływającego napisu – rzecz z ilustracji, którą się „rusza”:
  C1 Dźwignia – kuta dźwignia wychodzi z cokołu lady pod przegrodą, obok wykuty napis ZBIERZ; najechanie –
     dźwignia pochyla się w stronę gracza, rowki napisu jaśnieją (`bone`).
  C2 Pieczęć do zerwania – pasek pergaminu w poprzek otworu przegrody, przylepiony dwiema lakowymi pieczęciami,
     ZBIERZ napisane tuszem; najechanie – pasek naciąga się (rysa w środkowej pieczęci, róg odkleja się).
  C3 Mosiężna tabliczka – śniedziejąca tabliczka przykręcona do cokołu pod przegrodą, ZBIERZ wyryte; najechanie –
     tabliczka wypolerowana (jaśniejszy metal), litery `bone`, wysunięta o 2 px z twardym cieniem.
Gotowa przegroda: słój A1 (gotowe) – żeby ocenić całość.

Uruchom: python3 art/v3/makiety/alembik_c_zbierz.py <src> <out>
Wynik: <out>/c_arkusz.png, c_C1_ekran.png, c_C1_ekran_hover.png … C3
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import alembik_wspolne as W  # noqa: E402
import alembik_a_naczynie as A  # noqa: E402

T = W.TOK
OUT = (12, 11, 14)
IRON = (58, 56, 68)
PLINTH_Y = 956  # górna krawędź cokołu pod przegrodami (px ekranu)


def carve(img, xy, s, size, fill, groove=(10, 9, 12), lip=(84, 80, 94)):
    x, y = xy
    W.text(img, (x - 1, y - 1), s, size, groove)
    W.text(img, (x + 1, y + 1), s, size, lip)
    W.text(img, (x, y), s, size, fill)


# ------------------------------------------------------------------ C1 dźwignia
def c1(screen, key, hot):
    import math
    x, y, w, h = W.SLOT[key]
    cx = x + w / 2
    ink = W.Ink(84, 84, B=4, seed=31)
    px, py = 10.5, 15.5  # oś (bloki)
    ang = math.radians(-20 if hot else -48)  # od pionu; w lewo – spoczynek, najechanie – w stronę pionu
    ex, ey = px + math.sin(ang) * 10.5, py - math.cos(ang) * 10.5
    base = ink.rrect(px - 4.2, py - 2.8, px + 4.2, py + 3.2, 0.8)
    ink.paint(ink.outline(base, 0.6), OUT, 0.9)
    ink.paint(base, ink.shade(IRON, 0.45, 1.0, cx=px, cy=py, rx=5, ry=4))
    arm = ink.line([(px, py), (ex, ey)], 1.4)
    knob = ink.ellipse(ex, ey, 1.9, 1.9)
    ink.paint(ink.outline(np.clip(arm + knob, 0, 1), 0.6), OUT, 0.9)
    ink.paint(arm, ink.shade((72, 70, 84), 0.5, 1.1, cx=px, cy=py, rx=10, ry=10))
    ink.paint(knob, ink.shade((104, 30, 30), 0.5, 1.1, cx=ex, cy=ey, rx=1.9, ry=1.9))  # gałka – stara krew
    ink.paint(ink.ellipse(px, py, 1.1, 1.1), (110, 106, 120))
    im, G = ink.render()
    lx = round(cx - 104)
    ly = round(PLINTH_Y + 18 - py * 4)
    screen.alpha_composite(im, (lx, ly))
    carve(screen, (round(cx + 24), PLINTH_Y + 18), "ZBIERZ", 24, T["bone"] if hot else T["flesh"])
    return screen


# ------------------------------------------------------------------ C2 pieczęć do zerwania
def c2(screen, key, hot):
    x, y, w, h = W.SLOT[key]
    ink = W.Ink(w + 24, 72, B=4, seed=32)
    lw = ink.lw
    yy = 8.0
    sag = 1.4 if not hot else 0.4
    top = [(1.5 + i * (lw - 3) / 12, yy + sag * np.sin(np.pi * i / 12) - 2.6) for i in range(13)]
    bot = [(p[0], p[1] + 5.4) for p in top][::-1]
    if hot:  # prawy róg odkleja się
        top[-1] = (top[-1][0] - 0.5, top[-1][1] - 1.6)
    strip = ink.poly(top + bot)
    ink.paint(ink.shift(strip, 0.0, 1.5), (0, 0, 0), 0.45)
    ink.paint(ink.outline(strip, 0.6), OUT, 0.8)
    ink.paint(strip, ink.vgrad((142, 118, 100), (92, 72, 64), yy - 3, yy + 3))
    ink.paint(strip * (np.abs(ink.Y - (yy + 2.4)) < 0.4), (60, 48, 48), 0.5)
    ink.paint(strip * ink.soft(lw / 2, yy + 3, lw / 2, 4, 1.0), A.RIM, 0.35)  # zieleń z dołu przegrody
    for sx, crack in ((4.0, False), (lw - 4.0, hot)):
        c = (sx, yy + 0.2)
        seal = ink.ellipse(c[0], c[1], 3.3, 3.1)
        ink.paint(ink.outline(seal, 0.6), OUT, 0.9)
        ink.paint(seal, ink.shade((120, 22, 24), 0.45, 1.05, cx=c[0], cy=c[1], rx=3.4, ry=3.2))
        ink.paint(ink.ring(c[0], c[1], 2.1, 2.1, 0.5), (66, 14, 16), 0.8)
        if crack:
            ink.paint(ink.line([(c[0] - 2.8, c[1] - 1.5), (c[0] - 0.5, c[1] + 0.3), (c[0] + 0.6, c[1] - 0.8),
                                (c[0] + 2.9, c[1] + 1.4)], 0.4), (20, 4, 6), 0.95)
    im, G = ink.render()
    sx0 = round(x - 12)
    sy0 = round(y + h - 74)
    screen.alpha_composite(im, (sx0, sy0))
    tx = round(x + w / 2)
    ty = round(sy0 + yy * 4 + sag * 4 * 0.9)
    W.text(screen, (tx, ty), "ZBIERZ", 24, T["bone"] if hot else T["void"],
           outline=T["void"] if hot else None, ow=2)
    return screen


# ------------------------------------------------------------------ C3 mosiężna tabliczka
def c3(screen, key, hot):
    x, y, w, h = W.SLOT[key]
    cx = x + w / 2
    pw, ph = 160, 44
    ink = W.Ink(pw + 16, ph + 16, B=4, seed=33)
    L, Tt, R, Bm = 2, 2, (pw + 8) / 4, (ph + 8) / 4
    plate = ink.rrect(L, Tt, R, Bm, 0.8)
    metal = (148, 122, 86) if not hot else (174, 148, 104)
    ink.paint(ink.shift(plate, 1.2, 1.2), (0, 0, 0), 0.7 if hot else 0.4)
    ink.paint(ink.outline(plate, 0.6), OUT, 0.9)
    ink.paint(plate, ink.shade(metal, 0.5, 1.05, cx=(L + R) / 2, cy=Tt, rx=(R - L), ry=(Bm - Tt) * 1.3))
    ink.paint(np.clip(plate - ink.shift(plate, -0.7, -0.7), 0, 1), (44, 34, 28), 0.7)
    ink.paint(np.clip(plate - ink.shift(plate, 0.7, 0.7), 0, 1), np.asarray(metal) * 1.4, 0.6)
    # śniedź (przygaszona zieleń – patyna, nie łaska) i nity
    if not hot:
        ink.paint(ink.soft(L + 4, Bm - 1.2, 6, 2.5, 1.2) * plate, (64, 78, 62), 0.7)
        ink.paint(ink.soft(R - 6, Tt + 1.5, 5, 2.0, 1.2) * plate, (64, 78, 62), 0.55)
    for nx, ny in ((L + 1.8, Tt + 1.8), (R - 1.8, Tt + 1.8), (L + 1.8, Bm - 1.8), (R - 1.8, Bm - 1.8)):
        ink.paint(ink.ellipse(nx, ny, 0.8, 0.8), (40, 32, 28))
        ink.paint(ink.ellipse(nx - 0.2, ny - 0.2, 0.4, 0.4), np.asarray(metal) * 1.35)
    im, G = ink.render()
    lift = -2 if hot else 0
    ox, oy = round(cx - im.width / 2), round(PLINTH_Y - 6 + lift)
    screen.alpha_composite(im, (ox, oy))
    carve(screen, (round(cx), oy + im.height // 2 + 1), "ZBIERZ", 24, T["bone"] if hot else (34, 24, 20),
          groove=(24, 16, 14), lip=(196, 170, 126) if hot else (172, 146, 106))
    return screen


DESIGNS = {"C1": ("DŹWIGNIA", c1), "C2": ("PIECZĘĆ DO ZERWANIA", c2), "C3": ("MOSIĘŻNA TABLICZKA", c3)}


def screen_for(src, kind, hot):
    scr = W.base_screen(src, {"l": "work", "c": "work", "r": "empty"})
    scr = A.place(scr, "c", "A1", 0.6, False)
    scr = A.place(scr, "l", "A1", 1.0, True)
    return DESIGNS[kind][1](scr, "l", hot)


def main(src, out):
    os.makedirs(out, exist_ok=True)
    cells = []
    for kind, (name, _) in DESIGNS.items():
        for hot, lab in ((False, "ZWYKŁY"), (True, "NAJECHANIE")):
            scr = screen_for(src, kind, hot)
            cells.append(("%s %s · %s" % (kind, name, lab), W.zoom(scr, (226, 700, 514, 1010), 2)))
        screen_for(src, kind, False).convert("RGB").save(os.path.join(out, "c_%s_ekran.png" % kind))
        screen_for(src, kind, True).convert("RGB").save(os.path.join(out, "c_%s_ekran_hover.png" % kind))
    W.sheet(cells, 2, "(C) ZBIERZ PRZY GOTOWEJ PRZEGRODZIE · ×2").convert("RGB").save(
        os.path.join(out, "c_arkusz.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
