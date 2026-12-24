#!/usr/bin/env python3
"""STEMPLE BEZ SŁÓW: jeden znak na znaczenie dla wszystkich języków. W grze kierunek A (wybór autora 24.12.2026).

Tusz, przetarcia, brzeg i ramka: `gen_undevil_stamp.imprint` (ten sam odcisk co znak firmy), zawsze czerwony `INK`.
  A  prostokątna ramka 2,06:1, piktogram szablonowy, pod nim podwójna linia,
  B  okrągły: pierścień „UNDEVIL INC.” dookoła, piktogram w środku,
  C  znak firmy w ramce 2,06:1 + wymienna pełna kratka z krótkim kodem (wycięty w tuszu).
B i C – odrzucone, zostają do porównania. Zatwierdzone = `undevil_stamp` (gen_undevil_stamp.py).
Użycie: python3 art/v3/gen_stamp_signs.py game                 → assets/ui/stamp/stamp_<znaczenie>.png
        python3 art/v3/gen_stamp_signs.py <katalog wyjściowy>  → odciski A, B i C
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


def double():  # rogata czaszka ×2
    a = Art()
    skull(a, 400, 400)
    a.text("×2", (740, 90, 1340, 650), track=30)
    return a


def double_round():  # to samo w pionie: same rogi i liczba
    a = Art()
    a.text("×2", (360, 260, 1040, 690), track=30)
    for s in (-1, 1):
        a.poly(curve((700 + s * 40, 150), (700 + s * 230, 170), (700 + s * 300, 100), (700 + s * 270, 10)) +
               curve((700 + s * 270, 10), (700 + s * 410, 90), (700 + s * 370, 225), (700 + s * 40, 215)))
    return a


def record():  # korona z rogami
    a = Art()
    a.poly([(330, 500)] + curve((330, 500), (300, 330), (250, 240), (170, 150)) + curve((170, 150), (330, 190), (440, 250), (510, 350)) +
           [(700, 60), (890, 350)] + curve((890, 350), (960, 250), (1070, 190), (1230, 150)) +
           curve((1230, 150), (1150, 240), (1100, 330), (1070, 500)))
    a.poly([(700, 250), (752, 340), (700, 430), (648, 340)], 0)
    a.rect(330, 536, 1070, 640)
    for x in (470, 700, 930):
        a.disc(x, 588, 26, 0)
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


def hourglass(a, x, k=1.0, v=255):
    p = lambda dx, dy: (x + dx * k, 350 + dy * k)
    a.poly([p(-190, -300), p(190, -300), p(190, -232), p(-190, -232)], v)
    a.poly([p(-190, 300), p(190, 300), p(190, 232), p(-190, 232)], v)
    for s in (-1, 1):
        a.poly([p(-146, s * 208)] + [p(*q) for q in curve((-146, s * 208), (-140, s * 90), (-30, s * 60), (-16, 0))] +
               [p(*q) for q in curve((16, 0), (30, s * 60), (140, s * 90), (146, s * 208))], v)
    a.poly([p(-104, -186), p(104, -186), p(76, -118), p(-76, -118)], 255 - v)
    a.poly([p(0, 74), p(70, 164), p(-70, 164)], 255 - v)


def extended():  # klepsydra i strzałki „dalej” (bez krzyża/plusa – czytałby się jak apteczka)
    a = Art()
    hourglass(a, 420, 1.08)
    for x in (690, 930):
        a.poly([(x, 110), (x + 130, 110), (x + 310, 350), (x + 130, 590), (x, 590), (x + 180, 350)])
    return a


def glass_round():
    a = Art()
    hourglass(a, 700)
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
    ("record", "7. REKORD", "REKORD / BEST", record, record),
    ("abandoned", "8. PORZUCONE", "PORZUCONE / ABANDONED", abandoned, c_exit),
    ("forfeit", "9. PREMIA PRZEPADŁA", "UMORZONO / WRITTEN OFF (premia)", forfeit, forfeit),
    ("extended", "10. PRZEDŁUŻENIE", "ZMIANA PRZEDŁUŻONA", extended, glass_round),
]


ROUND = {"waived": c_cuff, "paid": sack_only, "double": double_round, "extended": glass_round}  # B: znaki o zwartym obrysie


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
DARK = ("control", "extended")
SEEDS = {"double": 85, "forfeit": 85}  # układ przetarć, który nie zjada znaku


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


def game():
    """Kierunek A do gry: na papierze 480×237, na ciemnym tle (środek ekranu) 960×474 tuszem logo z menu."""
    for s in SIGNS[1:]:
        dark = s[0] in DARK
        w, h = (960, 474) if dark else (480, 237)
        im = render("A", s[0], h, g.INK_DARK if dark else g.INK, w)
        im.save(g.OUT / f"stamp_{s[0]}.png", optimize=True)
        print(f"stamp_{s[0]}.png")


if __name__ == "__main__":
    if sys.argv[1] == "game":
        game()
        sys.exit()
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for kind in "ABC":
        for s in SIGNS:
            render(kind, s[0]).save(out / f"{kind}_{s[0]}.png", optimize=True)
    print("ok", out)
