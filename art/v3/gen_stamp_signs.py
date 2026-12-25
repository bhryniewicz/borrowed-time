#!/usr/bin/env python3
"""STEMPLE BEZ SŁÓW: jeden znak na znaczenie dla wszystkich języków. W grze kierunek A (wybór autora 24.12.2026).

Tusz, przetarcia, brzeg i ramka: `gen_undevil_stamp.imprint` (ten sam odcisk co znak firmy), zawsze czerwony `INK`.
  A  prostokątna ramka 2,06:1, piktogram szablonowy, pod nim podwójna linia,
  B  okrągły: pierścień „UNDEVIL INC.” dookoła, piktogram w środku,
  C  znak firmy w ramce 2,06:1 + wymienna pełna kratka z krótkim kodem (wycięty w tuszu).
B i C – odrzucone, zostają do porównania. Zatwierdzone = `undevil_stamp` (gen_undevil_stamp.py).
Użycie: python3 art/v3/gen_stamp_signs.py game [znaczenie …]    → assets/ui/stamp/stamp_<znaczenie>.png
        python3 art/v3/gen_stamp_signs.py <katalog wyjściowy>  → odciski A, B i C
`stamp_control` na papierze (kartka z karą): osobny plik `stamp_control_paper`. Dział umów (przedłużenie terminu) ma
trzy propozycje: `staff_seal`, `staff_folder`, `staff_sign` – w grze ta z CreditHourSeal.STAMP.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import gen_undevil_stamp as g

FONT = "BlackOpsOne-Regular.ttf"
UW, UH, S = 1400, 700, 2  # płótno piktogramu (jednostki) i nadpróbkowanie


class Art:
    """Maska piktogramu: dodawanie i wycinanie kształtów w jednostkach płótna."""

    def __init__(self):
        self.im = Image.new("L", (UW * S, UH * S), 0)
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, v=255):
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=v)

    def rect(self, x0, y0, x1, y1, v=255):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], v)

    def disc(self, x, y, rx, v=255, ry=None):
        ry = ry or rx
        self.d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=v)

    def line(self, a, b, w, v=255, w2=None):
        w2 = w if w2 is None else w2
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy)
        px, py = -dy / n, dx / n
        self.poly([(a[0] + px * w / 2, a[1] + py * w / 2), (b[0] + px * w2 / 2, b[1] + py * w2 / 2),
                   (b[0] - px * w2 / 2, b[1] - py * w2 / 2), (a[0] - px * w / 2, a[1] - py * w / 2)], v)

    def ring(self, x, y, r, w, a0=0, a1=360, v=255):
        """Łuk obręczy; kąty jak w PIL (0 = prawo, rośnie w dół)."""
        t = np.radians(np.linspace(a0, a1, 90))
        out = [(x + (r + w / 2) * math.cos(q), y + (r + w / 2) * math.sin(q)) for q in t]
        inn = [(x + (r - w / 2) * math.cos(q), y + (r - w / 2) * math.sin(q)) for q in t[::-1]]
        self.poly(out + inn, v)

    def text(self, t, box, v=255, track=0):
        m = Image.fromarray((g._text(t, FONT, [q * S for q in box], UW * S, UH * S, track) * 255).astype(np.uint8))
        self.im.paste(v, mask=m)
        self.d = ImageDraw.Draw(self.im)

    def paste(self, other, dx, dy, deg, center):
        o = other.im.rotate(deg, Image.BICUBIC, center=(center[0] * S, center[1] * S), translate=(dx * S, dy * S))
        self.im.paste(255, mask=o)
        self.d = ImageDraw.Draw(self.im)

    def done(self):
        return self.im.crop(self.im.getbbox())


def curve(*pts, n=24):
    """Krzywa Béziera dowolnego stopnia."""
    out = []
    for t in np.linspace(0, 1, n):
        p = np.array(pts, float)
        while len(p) > 1:
            p = p[:-1] * (1 - t) + p[1:] * t
        out.append(tuple(p[0]))
    return out


# ------------------------------------------------------------------ piktogramy

def denied():  # skreślenie: dwie belki, jedna przechodzi nad drugą
    a = Art()
    a.line((210, 130), (1190, 570), 150, w2=190)
    a.line((1200, 110), (200, 590), 262, 0, 230)
    a.line((1200, 110), (200, 590), 190, w2=156)
    return a


def control():  # kontroler: melonik i prostokątne okulary (symbol z bębna)
    a = Art()
    a.poly([(470, 330)] + curve((470, 330), (455, 60), (560, 40), (700, 40), n=20) +
           curve((700, 40), (840, 40), (945, 60), (930, 330), n=20))
    a.rect(440, 246, 960, 268, 0)
    a.poly(curve((270, 300), (330, 400), (520, 330), (700, 330)) + curve((700, 330), (880, 330), (1070, 400), (1130, 300)) +
           curve((1130, 300), (1110, 470), (900, 440), (700, 440)) + curve((700, 440), (500, 440), (290, 470), (270, 300)))
    for x in (430, 740):
        a.rect(x, 490, x + 230, 640)
        a.rect(x + 78, 532, x + 152, 598, 0)
    a.rect(650, 530, 750, 566)
    return a


def cuff(a, x, y, s, r=190, w=84):
    """Otwarta obręcz: dół stały, górna szczęka odchylona na zawiasie po stronie `s` (-1 lewo, 1 prawo)."""
    a.ring(x, y, r, w, 0, 180)
    jaw = Art()
    jaw.ring(x, y, r, w, 180, 360)
    hx = x + s * r
    a.rect(hx - w / 2 - 6, y - 26, hx + w / 2 + 6, y - 12, 0)
    a.paste(jaw, 0, -14, -s * 62, (hx, y - 14))
    a.disc(hx, y - 8, 66)
    a.disc(hx, y - 8, 24, 0)
    a.rect(x - s * r - w / 2 - 14, y - 30, x - s * r + w / 2 + 14, y + 40)  # zamek


def waived():  # rozpięte kajdany, łańcuch zerwany w środku
    a = Art()
    for s in (-1, 1):
        cuff(a, 700 + s * 330, 460, s)
        a.ring(700 + s * 92, 520, 40, 28)
        a.line((700 + s * 14, 430), (700 + s * 44, 340), 30)
        a.line((700 + s * 14, 610), (700 + s * 44, 690), 30)
    return a


def sack(a):
    a.poly(curve((640, 210), (410, 320), (380, 660), (560, 660)) + [(840, 660)] +
           curve((840, 660), (1020, 660), (990, 320), (760, 210)))
    a.poly([(640, 176), (560, 40), (650, 84), (700, 36), (750, 84), (840, 40), (760, 176)])
    a.poly([(700, 296), (790, 430), (700, 564), (610, 430)], 0)


def sack_only():
    a = Art()
    sack(a)
    return a


def paid():  # worek i dwa słupki monet
    a = Art()
    sack(a)
    for x, top in ((130, 3), (1030, 4)):
        for i in range(top):
            a.rect(x + (i % 2) * 24, 574 - i * 112, x + 216 + (i % 2) * 24, 660 - i * 112)
    return a


def skull(a, x, y):
    a.poly(curve((x - 200, y - 10), (x - 230, y - 300), (x + 230, y - 300), (x + 200, y - 10), n=40) +
           [(x + 176, y + 90), (x + 116, y + 110), (x + 108, y + 250), (x - 108, y + 250), (x - 116, y + 110), (x - 176, y + 90)])
    for s in (-1, 1):
        a.poly([(x + s * 34, y + 10), (x + s * 150, y - 42), (x + s * 142, y + 50), (x + s * 60, y + 66)], 0)
        a.poly(curve((x + s * 118, y - 208), (x + s * 230, y - 210), (x + s * 250, y - 290), (x + s * 214, y - 372)) +
               curve((x + s * 214, y - 372), (x + s * 320, y - 270), (x + s * 290, y - 140), (x + s * 186, y - 110)))
        a.rect(x + s * 40 - 9, y + 160, x + s * 40 + 9, y + 250, 0)
    a.poly([(x, y + 66), (x + 28, y + 122), (x - 28, y + 122)], 0)


def double():  # mniejsza rogata czaszka i obok duże ×2 (tak samo na bębnie; autor 24.12.2026)
    a, b = Art(), Art()
    skull(b, 700, 400)
    im = b.done()
    h = 440 * S
    im = im.resize((round(im.width * h / im.height), h), Image.LANCZOS)
    a.im.paste(im, (70 * S, 180 * S))
    a.d = ImageDraw.Draw(a.im)
    a.text("×2", (70 + im.width // S + 60, 80, 1240, 720), track=30)
    return a


def double_round():  # to samo w pionie: same rogi i liczba
    a = Art()
    a.text("×2", (360, 260, 1040, 690), track=30)
    for s in (-1, 1):
        a.poly(curve((700 + s * 40, 150), (700 + s * 230, 170), (700 + s * 300, 100), (700 + s * 270, 10)) +
               curve((700 + s * 270, 10), (700 + s * 410, 90), (700 + s * 370, 225), (700 + s * 40, 215)))
    return a


def abandoned():  # druk rozdarty na dwie części
    cut = [(760, 0), (660, 130), (750, 240), (640, 350), (740, 460), (650, 570), (700, 700)]
    page = Art()
    page.rect(250, 60, 1150, 640)
    page.rect(296, 106, 1104, 594, 0)
    page.rect(350, 160, 1050, 250)
    for y in (314, 416):
        page.rect(350, y, 1050, y + 48)
    page.rect(820, 500, 1050, 550)
    a = Art()
    for s in (-1, 1):
        half = Art()
        half.im.paste(page.im)
        for p, q in zip(cut, cut[1:]):  # brzeg rozdarcia obwiedziony jak ramka kartki
            half.line((p[0] + s * 22, p[1]), (q[0] + s * 22, q[1]), 44)
        far = 0 if s > 0 else UW
        half.poly([(far, 0)] + cut + [(far, UH)], 0)
        half.rect(0, 0, UW, 60, 0)
        half.rect(0, 640, UW, UH, 0)
        a.paste(half, s * 66, 0, -s * 6, (700, 350))
    return a


def forfeit():  # moneta pęknięta na pół
    c = Art()
    c.disc(700, 350, 310)
    c.ring(700, 350, 256, 24, v=0)
    a = Art()
    cut = [(740, -10), (660, 150), (760, 270), (640, 400), (740, 520), (690, 710)]
    for s in (-1, 1):
        half = Art()
        half.im.paste(c.im)
        half.poly([(0 if s > 0 else UW, 0)] + cut + [(0 if s > 0 else UW, UH)], 0)
        a.paste(half, s * 30, 0, -s * 7, (700, 640))
    return a


def watch(a, x, y, r, chain=True):
    """Zegarek kieszonkowy jak symbol czasu na bębnie (reel_drum_big_sand): koronka, pałąk, godzina czwarta, łańcuszek.
    W grze czas = zegarek, nie klepsydra (autor 24.12.2026)."""
    p = lambda dx, dy: (x + dx * r, y + dy * r)
    a.disc(x, y, r)
    a.ring(x, y, r * 0.80, r * 0.085, v=0)  # szczelina koperta / tarcza
    for i in range(12):
        t = math.radians(i * 30)
        d = (math.sin(t), -math.cos(t))
        big = i % 3 == 0
        a.line(p(d[0] * 0.68, d[1] * 0.68), p(d[0] * (0.50 if big else 0.59), d[1] * (0.50 if big else 0.59)),
               r * (0.085 if big else 0.05), 0)
    a.line(p(0, 0.08), p(0, -0.47), r * 0.10, 0, r * 0.075)  # minutowa
    t = math.radians(120)
    a.line(p(-0.06 * math.sin(t), 0.06 * math.cos(t)), p(0.40 * math.sin(t), -0.40 * math.cos(t)), r * 0.15, 0, r * 0.11)
    a.disc(x, y, r * 0.10, 0)
    a.rect(x - r * 0.17, y - r * 1.20, x + r * 0.17, y - r * 1.05)  # koronka
    a.ring(x, y - r * 1.40, r * 0.19, r * 0.095)  # pałąk
    if chain:  # ogniwa na przemian: płaskie (z dziurą) i bokiem
        path = curve(p(-0.27, -1.44), p(-0.95, -1.62), p(-1.42, -1.15), p(-1.38, -0.50), p(-1.62, 0.05), p(-1.52, 0.52), n=400)
        q = np.array(path)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
        n = 11
        for i in range(n):
            m, h = s[-1] * (i + 0.5) / n, s[-1] / n * (0.62 if i % 2 == 0 else 0.44)
            u, v = [(np.interp(k, s, q[:, 0]), np.interp(k, s, q[:, 1])) for k in (m - h, m + h)]
            if i % 2 == 0:
                a.line(u, v, r * 0.07)
            else:
                link(a, u, v, r * 0.105)


def link(a, u, v, w):
    """Płaskie ogniwo: wydłużone oczko z dziurą."""
    dx, dy = v[0] - u[0], v[1] - u[1]
    n = math.hypot(dx, dy)
    ux, uy, cx, cy = dx / n, dy / n, (u[0] + v[0]) / 2, (u[1] + v[1]) / 2
    t = np.linspace(0, 2 * math.pi, 40)
    for k, val in ((1.0, 255), (0.48, 0)):
        rx, ry = n * 0.5 - w * (1 - k) * 0.9 + w * 0.25, w * k
        a.poly([(cx + ux * rx * math.cos(q) - uy * ry * math.sin(q), cy + uy * rx * math.cos(q) + ux * ry * math.sin(q)) for q in t], val)


def overtime():  # zegarek i strzałki „dalej” (bez krzyża/plusa – czytałby się jak apteczka)
    a = Art()
    watch(a, 560, 430, 236)
    for x in (850, 1070):
        a.poly([(x, 215), (x + 116, 215), (x + 276, 430), (x + 116, 645), (x, 645), (x + 160, 430)])
    return a


def watch_round():
    a = Art()
    watch(a, 700, 430, 236, chain=False)
    return a


# --- dział umów: podbija urząd, nie firma-gracz (przedłużenie terminu)

def stroke(a, pts, w, v=255):
    """Linia o stałej grubości i okrągłych końcach."""
    for p, q in zip(pts, pts[1:]):
        if math.hypot(q[0] - p[0], q[1] - p[1]) > 0.5:
            a.line(p, q, w, v)
        a.disc(q[0], q[1], w / 2, v)
    a.disc(pts[0][0], pts[0][1], w / 2, v)


def arc(x, y, r, a0, a1, n=30):
    return [(x + r * math.cos(t), y + r * math.sin(t)) for t in np.radians(np.linspace(a0, a1, n))]


def clip(a, x, y, h, w, v=255):
    """Spinacz biurowy, pionowy: trzy łuki jednego drutu; (x, y) – środek, h – wysokość."""
    r1, r2, r3 = h * 0.19, h * 0.155, h * 0.12
    top, bot = y - h / 2, y + h / 2
    stroke(a, [(x - r1, y + h * 0.18), (x - r1, top + r1)] + arc(x, top + r1, r1, 180, 360) +
           [(x + r1, bot - r2)] + arc(x + r1 - r2, bot - r2, r2, 0, 180) +
           [(x + r1 - 2 * r2, top + h * 0.30)] + arc(x + r1 - 2 * r2 + r3 * 0.72, top + h * 0.30, r3 * 0.72, 180, 360) +
           [(x + r1 - 2 * r2 + r3 * 1.44, bot - h * 0.30)], w, v)


def seal(a, x, y, r, tails=True):
    """Pieczęć urzędowa: ząbkowany brzeg, wycięty pierścień, w środku rogata czaszka, pod spodem wstęgi."""
    if tails:
        for s in (-1, 1):
            a.poly([(x + s * r * 0.10, y + r * 0.5), (x + s * r * 0.78, y + r * 0.5), (x + s * r * 1.02, y + r * 1.72),
                    (x + s * r * 0.66, y + r * 1.50), (x + s * r * 0.42, y + r * 1.80)])
        a.disc(x, y, r * 1.16, 0)
    n = 16
    a.poly([(x + r * k * math.cos(t), y + r * k * math.sin(t))
            for i in range(n) for t, k in ((2 * math.pi * i / n, 1.06), (2 * math.pi * (i + 0.5) / n, 0.90))])
    a.ring(x, y, r * 0.74, r * 0.09, v=0)
    m = Art()
    skull(m, 700, 400)
    im = m.done()
    k = r * 0.98 / im.height
    im = im.resize((round(im.width * k * S), round(im.height * k * S)), Image.LANCZOS)
    a.im.paste(0, (round(x * S - im.width / 2), round(y * S - im.height / 2)), im)
    a.d = ImageDraw.Draw(a.im)


def staff_seal():  # spinacz i pieczęć ze wstęgami
    a = Art()
    seal(a, 830, 270, 240)
    c = Art()
    clip(c, 700, 350, 620, 42)
    a.paste(c, -330, -10, 14, (700, 350))
    return a


def staff_folder():  # sama teczka: wystające kartki, pełna przednia okładka z wierszami (autor: bez drugiej pieczęci)
    a = Art()
    a.poly([(180, 150), (210, 90), (500, 90), (540, 150), (540, 660), (180, 660)])  # grzbiet z zakładką
    for x0, y0, x1 in ((330, 40, 1010), (290, 104, 1050)):  # kartki
        a.rect(x0 - 16, y0 - 16, x1 + 16, 660, 0)
        a.rect(x0, y0, x1, 660)
        a.rect(x0 + 24, y0 + 24, x1 - 24, 660, 0)
    a.poly([(150, 190), (1100, 190), (1160, 660), (210, 660)], 0)
    a.poly([(168, 208), (1086, 208), (1140, 660), (222, 660)])
    for y, x1 in ((330, 800), (420, 670), (510, 730)):  # wiersze na okładce
        a.rect(300, y, x1, y + 34, 0)
    return a


def staff_sign():  # data z datownika i zawijas podpisu przez nią
    a = Art()
    a.rect(560, 40, 1330, 330)
    a.rect(596, 76, 1294, 294, 0)
    for i in range(3):
        a.text("13", (636 + i * 222, 108, 636 + i * 222 + 174, 262), track=20)
        if i:
            a.rect(636 + i * 222 - 36, 172, 636 + i * 222 - 12, 198)
    path = (curve((130, 520), (200, 60), (420, -60), (400, 220)) + curve((400, 220), (380, 480), (180, 700), (170, 560)) +
            curve((170, 560), (170, 420), (430, 330), (500, 420)) + curve((500, 420), (560, 520), (420, 640), (470, 560)) +
            curve((470, 560), (560, 400), (640, 400), (630, 500)) + curve((630, 500), (620, 610), (740, 580), (800, 500)) +
            curve((800, 500), (860, 430), (850, 620), (960, 560)) + curve((960, 560), (1060, 500), (1140, 520), (1290, 440)))
    stroke(a, path, 78, 0)
    stroke(a, path, 40)
    stroke(a, curve((250, 670), (560, 610), (900, 640), (1180, 640)), 20)
    return a


# ------------------------------------------------------------------ kody do kratki C (krótkie, na pełnym polu)

def c_text(t, w, h=520):
    a = Art()
    a.text(t, (700 - w / 2, 350 - h / 2, 700 + w / 2, 350 + h / 2), track=20)
    return a


def c_check():
    a = Art()
    a.poly([(430, 370), (530, 290), (640, 420), (890, 90), (980, 170), (650, 610)])
    return a


def c_eye():  # oko w trójkącie nie zmieści się w kratce – samo oko
    a = Art()
    a.poly(curve((380, 350), (540, 60), (860, 60), (1020, 350)) + curve((1020, 350), (860, 640), (540, 640), (380, 350)))
    a.disc(700, 350, 140, 0)
    a.poly([(700, 235), (742, 350), (700, 465), (658, 350)])
    return a


def c_cuff():  # jedna otwarta obręcz
    a = Art()
    cuff(a, 760, 460, -1)
    return a


def c_exit():  # drzwi i strzałka na zewnątrz
    a = Art()
    a.poly([(400, 60), (760, 60), (760, 170), (690, 170), (690, 130), (470, 130), (470, 570), (690, 570), (690, 530), (760, 530),
            (760, 640), (400, 640)])
    a.poly([(560, 300), (840, 300), (840, 190), (1040, 350), (840, 510), (840, 400), (560, 400)])
    return a


# id: (podpis, napisy z gry, piktogram, kod C)
SIGNS = [
    ("approved", "1. ZATWIERDZONE", "znak firmy / ZATWIERDZONO", None, c_check),
    ("denied", "2. ODRZUCONE", "ZERWANE · ODRZUCONO / DENIED", denied, lambda: c_text("X", 480)),
    ("control", "3. KONTROLA", "KONTROLA / AUDIT", control, c_eye),
    ("waived", "4. UMORZONO", "UMORZONO / WAIVED (kara)", waived, c_cuff),
    ("paid", "5. WYPŁACONO", "WYPŁACONO / PAID OUT", paid, sack_only),
    ("double", "6. PODWÓJNA KARA", "KARA X2 / FEE X2", double, lambda: c_text("×2", 620)),
    ("abandoned", "8. PORZUCONE", "PORZUCONE / ABANDONED", abandoned, c_exit),
    ("forfeit", "9. PREMIA PRZEPADŁA", "UMORZONO / WRITTEN OFF (premia)", forfeit, forfeit),
    ("overtime", "10. NADGODZINY", "ZMIANA PRZEDŁUŻONA", overtime, watch_round),
    ("staff_seal", "11. DZIAŁ UMÓW 1", "spinacz i pieczęć", staff_seal, staff_seal),
    ("staff_folder", "11. DZIAŁ UMÓW 2", "teczka", staff_folder, staff_folder),
    ("staff_sign", "11. DZIAŁ UMÓW 3", "podpis i datownik", staff_sign, staff_sign),
]


ROUND = {"waived": c_cuff, "paid": sack_only, "double": double_round, "overtime": watch_round}  # B: znaki o zwartym obrysie


# ------------------------------------------------------------------ układy

def fit(art, W, H, box):
    """Piktogram wpisany w box z zachowaniem proporcji (maska 0..1 na płótnie W×H)."""
    im = art.done()
    x0, y0, x1, y1 = box
    k = min((x1 - x0) / im.width, (y1 - y0) / im.height)
    w, h = round(im.width * k), round(im.height * k)
    out = Image.new("L", (W, H), 0)
    out.paste(im.resize((w, h), Image.LANCZOS), (round((x0 + x1 - w) / 2), round((y0 + y1 - h) / 2)))
    return np.asarray(out, np.float32) / 255


def rules(W, H, x0, x1, y0, h, bands):
    m = np.zeros((H, W), np.float32)
    for t, b in bands:
        m = np.maximum(m, g._poly([(x0, y0 + h * t), (x1, y0 + h * t), (x1, y0 + h * b), (x0, y0 + h * b)], W, H))
    return m


def mask_a(pic, W, H, box):
    x0, y0, x1, y1 = box
    h = y1 - y0
    m = fit(pic(), W, H, (x0, y0 - h * 0.04, x1, y0 + h * 0.83))
    return np.maximum(m, rules(W, H, x0, x1, y0, h, ((0.885, 0.945), (0.975, 1.0))))


def arc_text(W, H, cx, cy, r, th, txt, a0, a1):
    """Napis po łuku od kąta a0 do a1 (stopnie, zgodnie z zegarem, 0 = góra), stopami do środka."""
    f = ImageFont.truetype(str(g.FONTS / FONT), 400)
    adv = [f.getlength(c) + 34 for c in txt]
    tot, pos = sum(adv), 0.0
    out = Image.new("L", (W, H), 0)
    top, bot = f.getbbox("U")[1], f.getbbox("U")[3]
    for c, ad in zip(txt, adv):
        if c != " ":
            cell = Image.new("L", (int(ad) + 40, bot - top + 40), 0)
            ImageDraw.Draw(cell).text((20, 20 - top), c, font=f, fill=255)
            k = th / (bot - top)
            arc = math.radians(a1 - a0) * r * ad / tot
            cell = cell.resize((max(1, round(cell.width * arc / ad * 0.97)), round(cell.height * k)), Image.LANCZOS)
            ang = a0 + (a1 - a0) * (pos + ad / 2) / tot
            cell = cell.rotate(-ang, Image.BICUBIC, expand=True)
            t = math.radians(ang)
            x, y = cx + r * math.sin(t), cy - r * math.cos(t)
            layer = Image.new("L", (W, H), 0)
            layer.paste(cell, (round(x - cell.width / 2), round(y - cell.height / 2)))
            out = Image.fromarray(np.maximum(np.asarray(out), np.asarray(layer)))
        pos += ad
    return np.asarray(out, np.float32) / 255


def mask_b(pic, W, H, box):
    x0, y0, x1, y1 = box
    cx, cy, R = (x0 + x1) / 2, (y0 + y1) / 2, (y1 - y0) / 2
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.hypot(xx - cx, yy - cy) / R
    m = ((d < 1) & (d > 0.945) | (d < 0.915) & (d > 0.895) | (d < 0.69) & (d > 0.665)).astype(np.float32)
    for a in (-90, 90):
        m = np.maximum(m, arc_text(W, H, cx, cy, R * 0.79, R * 0.145, "UNDEVIL INC.", a - 78, a + 78))
    for s in (-1, 1):  # romby rozdzielające powtórzenia
        q = R * 0.055
        c = cy + s * R * 0.79
        m = np.maximum(m, g._poly([(cx, c - q * 1.4), (cx + q, c), (cx, c + q * 1.4), (cx - q, c)], W, H))
    if pic is None:
        return np.maximum(m, SIGN(W, H, (cx - R * 0.52, cy - R * 0.24, cx + R * 0.52, cy + R * 0.24)))
    return np.maximum(m, fit(pic(), W, H, (cx - R * 0.56, cy - R * 0.45, cx + R * 0.56, cy + R * 0.45)))


def mask_c(code, W, H, box):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    cell = h * 0.92
    m = SIGN(W, H, (x0, y0, x1 - cell - h * 0.10, y1))
    m = np.maximum(m, g._poly([(x1 - cell, y0), (x1, y0), (x1, y1), (x1 - cell, y1)], W, H))
    p = h * 0.12
    return np.clip(m - fit(code(), W, H, (x1 - cell + p, y0 + p, x1 - p, y1 - p)), 0, 1)


SIGN = g.sign_mask
DARK = ("control", "overtime")
PAPER = ("control",)  # z ciemnego tła, ale używane też na papierze – drugi plik `_paper`
SEEDS = {"double": 85, "forfeit": 85, "abandoned": 180, "overtime": 218}  # układ przetarć, który nie zjada znaku


def render(kind, sign, h=474, ink=g.INK, w=0):
    """Odcisk RGBA; h – wysokość px (A i C 2,06:1, B okrągły)."""
    i = [s[0] for s in SIGNS].index(sign)
    _, _, _, pic, code = SIGNS[i]
    w = w or h if kind == "B" else w or round((h - 14) * 2.06) + 14
    if kind == "A" and pic is None:
        g.sign_mask = SIGN
    else:
        fn, arg = {"A": (mask_a, pic), "B": (mask_b, ROUND.get(sign, pic)), "C": (mask_c, code)}[kind]
        g.sign_mask = lambda W, H, box: fn(arg, W, H, box)
    seed = 41 if kind == "A" and pic is None else SEEDS.get(sign, 47 + i * 19)
    rgb, a = g.imprint(w, h, (7, 7, w - 7, h - 7), kind != "B", seed, ink, 1.0 if pic is None and kind == "A" else 0.8)
    g.sign_mask = SIGN
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def game(only=()):
    """Kierunek A do gry: na papierze 480×237, na ciemnym tle (środek ekranu) 960×474 tuszem logo z menu."""
    for s in SIGNS[1:]:
        if only and s[0] not in only:
            continue
        dark = s[0] in DARK
        for paper in ([False, True] if s[0] in PAPER else [not dark]):
            w, h = (480, 237) if paper else (960, 474)
            name = f"stamp_{s[0]}{'_paper' if paper and dark else ''}.png"
            render("A", s[0], h, g.INK if paper else g.INK_DARK, w).save(g.OUT / name, optimize=True)
            print(name)


if __name__ == "__main__":
    if sys.argv[1] == "game":
        game(sys.argv[2:])
        sys.exit()
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for kind in "ABC":
        for s in SIGNS:
            render(kind, s[0]).save(out / f"{kind}_{s[0]}.png", optimize=True)
    print("ok", out)
