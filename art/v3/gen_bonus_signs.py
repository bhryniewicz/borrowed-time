#!/usr/bin/env python3
"""ZNAKI STEMPLA WEJŚCIA W BONUS (25.12.2026; w grze tylko `drum`, reszta to odrzucone propozycje) – rodzina A z gen_stamp_signs.py: ramka 2,06:1 + piktogram, bez słów.

  drum    wielki bęben: jedno okno z odciskiem firmy (symbol bonusu; do 31.12.2026 czaszka) między dwiema wskazówkami (dokładnie to, w co zamienia się automat),
  crown   czaszka w koronie z rogami (rekord × czaszki, które wyzwalają bonus),
  sack    worek ze znakiem zapytania (nieznana nagroda),
  three   trzy czaszki, środkowa największa (układ, który wyzwala bonus).
Wyjście: assets/ui/bonus_entry/bonus_stamp_<znak>.png (960×474, tusz na ciemne tło), sam znak bez ramki
  bonus_mark_drum.png (700×420) i maska do pieczęci lakowej art/v3/three/bonus_entry/seal_mask.png.
Odcisk z gry (BonusStampInk) – nazwę i linie rysuje gra, więc tekst jest z tr():
  bonus_stamp_plate.png    ramka i bęben, dolny pas wolny,
  bonus_stamp_ink.png      ta sama farba na całym polu (ton, przetarcia, ubytki) – pod napis i linie.
Użycie: python3 art/v3/gen_bonus_signs.py [--all | --word]   (bez opcji dawny odcisk bez nazwy, --word – te dwa pliki używane w grze)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import gen_stamp_signs as s
import gen_undevil_stamp as g

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/bonus_entry"


def face(a, x, y, k=1.0, v=255):
    """Czaszka: szeroka kopuła z pęknięciem, okrągłe oczodoły ścięte brwią, kości policzkowe, krótka szczęka."""
    p = lambda dx, dy: (x + dx * k, y + dy * k)
    c = lambda *q: s.curve(*[p(*t) for t in q], n=40)
    a.poly(c((-200, 40), (-270, -300), (270, -300), (200, 40)) + [p(216, 78), p(150, 132), p(136, 216), p(-136, 216),
                                                                 p(-150, 132), p(-216, 78)], v)
    for q in (-1, 1):
        a.disc(*p(q * 94, 18), 64 * k, 255 - v, 60 * k)
        a.poly([p(q * 8, -14), p(q * 176, -66), p(q * 160, -92), p(q * 20, -70)], v)  # brew
    for dx in (-84, -28, 28, 84):
        a.rect(*p(dx - 9, 164), *p(dx + 9, 222), 255 - v)
    a.poly([p(0, 62), p(30, 122), p(0, 110), p(-30, 122)], 255 - v)
    a.poly([p(40, -226), p(66, -176), p(48, -150), p(84, -104), p(34, -146), p(50, -176)], 255 - v)


def firm(a, x, y, deg=7.0):
    """Symbol bonusu z bębna (od 01.01.2027): odcisk UNDEVIL INC. w ramce, lekko ukośny – wycięty w tuszu."""
    b = s.Art()
    b.rect(x - 316, y - 168, x + 316, y + 168)
    b.rect(x - 290, y - 142, x + 290, y + 142, 0)
    b.text("UNDEVIL", (x - 268, y - 120, x + 268, y + 22))
    b.rect(x - 268, y + 48, x + 44, y + 80)
    b.rect(x - 268, y + 98, x + 44, y + 116)
    b.text("INC.", (x + 68, y + 46, x + 268, y + 118))
    a.im.paste(0, mask=b.im.rotate(deg, Image.BICUBIC, center=(x * s.S, y * s.S)))
    a.d = s.ImageDraw.Draw(a.im)


def drum(skull=False):
    a = s.Art()
    # bęben z boku: dwie tarcze, między nimi trzy pola – środkowe pełne z wyciętą czaszką, skrajne ścięte
    for q in (-1, 1):
        x = 700 + q * 400
        a.poly(s.curve((x - q * 46, 20), (x + q * 74, 170), (x + q * 74, 530), (x - q * 46, 680)) +
               [(x - q * 96, 680), (x - q * 96, 20)])
        a.poly([(x + q * 250, 235), (x + q * 250, 465), (x + q * 80, 350)])  # wskazówka
    a.poly([(352, 40), (1048, 40), (1064, 104), (336, 104)])
    a.poly([(352, 660), (1048, 660), (1064, 596), (336, 596)])
    a.rect(330, 132, 1070, 568)
    if not skull:
        firm(a, 700, 350, 0.0)  # na dużym stemplu znak równo (autor 01.01.2027); ukos tylko na bębnach
        return a
    face(a, 700, 344, 0.86, 0)  # dawny znak (do 31.12.2026)
    for q in (-1, 1):
        a.poly([(700 + q * 272, 290), (700 + q * 312, 350), (700 + q * 272, 410), (700 + q * 232, 350)], 0)
    return a


def crown():
    a = s.Art()
    face(a, 700, 446, 1.04)
    c = s.Art()
    c.poly([(330, 500)] + s.curve((330, 500), (300, 330), (250, 240), (170, 150)) +
           s.curve((170, 150), (330, 190), (440, 250), (510, 350)) + [(700, 60), (890, 350)] +
           s.curve((890, 350), (960, 250), (1070, 190), (1230, 150)) + s.curve((1230, 150), (1150, 240), (1100, 330), (1070, 500)))
    c.poly([(700, 250), (752, 340), (700, 430), (648, 340)], 0)
    c.rect(330, 536, 1070, 640)
    k = 0.60
    im = c.im.resize((round(c.im.width * k), round(c.im.height * k)), Image.LANCZOS)
    ox, oy = round(700 * s.S - im.width / 2), round(-34 * s.S)
    a.d.rectangle([0, 0, a.im.width, 366 * s.S * 0.90], fill=0)
    a.im.paste(255, (ox, oy), im)
    return a


def sack():
    a = s.Art()
    s.sack(a)
    a.poly([(700, 280), (806, 430), (700, 580), (594, 430)], 255)
    a.text("?", (610, 262, 790, 616), 0)
    for x, top in ((120, 3), (1040, 4)):
        for i in range(top):
            a.rect(x + (i % 2) * 24, 574 - i * 112, x + 216 + (i % 2) * 24, 660 - i * 112)
    return a


def three():
    a = s.Art()
    face(a, 260, 420, 0.86)
    face(a, 1140, 420, 0.86)
    face(a, 700, 350, 1.34)
    return a


SIGNS = {"drum": drum, "crown": crown, "sack": sack, "three": three}


def to_im(rgb, al):
    return Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def plate():
    # pole znaku: y 67…407 px pliku; bęben (188 px wysokości) dokładnie w osi odcisku, nad linią z nazwą
    g.sign_mask = lambda W, H, q: s.fit(drum(), W, H, (W * 0.1, H * 0.196, W * 0.9, H * 0.593))
    rgb, al = g.imprint(960, 474, (7, 7, 953, 467), True, 85, g.INK_DARK, 0.7)
    rgb2, al2 = g.imprint(960, 474, (7, 7, 953, 467), True, 85, g.INK_DARK, 0.1)  # w oknie bębna prawie bez przetarć:
    y, x = np.mgrid[0:474, 0:960]  # plama nie może zjeść liter firmy
    k = np.clip(np.minimum(np.minimum(x - 372, 588 - x), np.minimum(y - 112, 262 - y)) / 14, 0, 1)
    al = np.asarray(al) * (1 - k) + np.asarray(al2) * k
    k = k[..., None]
    to_im(np.asarray(rgb) * (1 - k) + np.asarray(rgb2) * k, al).save(OUT / "bonus_stamp_plate.png", optimize=True)
    print("plate")


def word_parts():
    plate()
    g.sign_mask = lambda W, H, q: np.ones((H, W), np.float32)
    to_im(*g.imprint(960, 474, (7, 7, 953, 467), True, 85, g.INK_DARK, 0.7)).save(OUT / "bonus_stamp_ink.png", optimize=True)
    print("ink")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    if "--word" in sys.argv:
        word_parts()
        return
    every = "--all" in sys.argv
    for n, pic in (SIGNS if every else {"drum": SIGNS["drum"]}).items():
        g.sign_mask = lambda W, H, box, p=pic: s.mask_a(p, W, H, box)
        to_im(*g.imprint(960, 474, (7, 7, 953, 467), True, 85, g.INK_DARK, 0.7)).save(OUT / f"bonus_stamp_{n}.png", optimize=True)
        print(n)
    if not every:
        return
    g.sign_mask = lambda W, H, box: s.fit(drum(), W, H, box)  # wariant C: wypalony bęben bez ramki
    to_im(*g.imprint(700, 420, (20, 20, 680, 400), False, 85, g.INK_DARK, 0.7)).save(OUT / "bonus_mark_drum.png", optimize=True)
    m = s.fit(crown(), 1024, 1024, (212, 212, 812, 812))
    Image.fromarray((m * 255).astype(np.uint8)).save(ROOT / "art/v3/three/bonus_entry/seal_mask.png")


if __name__ == "__main__":
    main()
