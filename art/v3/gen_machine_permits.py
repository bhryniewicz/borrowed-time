#!/usr/bin/env python3
"""Spis MASZYN v3 (autor 27.12.2026: Maszyny to dokumenty, kategorie to kamienie wyboru postaci) – ROBOCZE.

Wyjście (assets/ui/machines/build/):
  permit_{1..4}.png            druk B-nn 268×452: papier rodziny druków, pasek, wydarte okno na zdjęcie, kreska, pole
                               stempla; bez tekstów i cienia (współrzędne = scripts/ui/machine_permit.gd)
  permit_hall_{verdict,trial,penance}.png   pusta hala pod zdjęciem (gen_machine_sheet.hall)
  glyph_{verdict,trial,penance}.png  ikony kategorii 84×84 w skali i barwach glifów postaci (assets/ui/char_select/)
  permit_lock.png              kłódka na zdjęciu Maszyny bez schematu
Wyjście (assets/ui/stamp/): build_permit_plate_{a,b}.png – odcisk „POZWOLENIE NA BUDOWĘ” 480×237 bez słów (słowa z tr()
  wbija gra: BuildPermitStamp), build_permit_ink.png – farba pod słowa.
Użycie: python3 art/v3/gen_machine_permits.py [papier|glify|stempel …]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import gen_fate_decree as fd
import gen_level_orders as lo
import gen_machine_sheet as ms
import gen_stamp_signs as gs
import gen_undevil_stamp as us
import gen_work_form as wf
from pixelize_palette import _palette

OUT = Path(__file__).resolve().parents[2] / "assets/ui/machines/build"
STAMPS = OUT.parents[1] / "stamp"
_n, _c, _r = _palette()
PAL = dict(zip(_n, (tuple(int(v) for v in c) for c in _c)))

# --- druk -------------------------------------------------------------------------------------------------------------

W, H = 268, 452  # = MachinePermit.SIZE
PHOTO = (24, 52, 246, 200)  # = MachinePermit.PHOTO
FIELD = (28, 322, 242, 426)  # = MachinePermit.FIELD
RULE_Y = 312


class Sheet(ms.Sheet):
    BAND = (18, 42)
    TEX = 760  # plamy w skali większych druków

    def __init__(self, seed):
        super(ms.Sheet, self).__init__(W, seed, False)
        self.HT, self.HB = H, -60


def papers():
    wf.XM = 16
    fd.PHOTO = PHOTO

    def marks(d):
        d.rectangle([wf.XM + 6, RULE_Y, W - 22, RULE_Y + 1], fill=wf.PRINT + (190,))
        wf.Form._dashes(d, *FIELD)

    for n in range(1, 5):
        seed = 1300 + n * 29
        paper = Sheet(seed).paper(H)
        ms.worn(paper, marks, seed + 9)
        fd.window(paper, seed + 11)
        lo.torn_ends(paper, seed % 97 + 10, 0.5).save(OUT / f"permit_{n}.png", optimize=True)
    for fam, (seed, tint) in ms.SETS.items():
        w, h = PHOTO[2] - PHOTO[0], PHOTO[3] - PHOTO[1]
        rgb = np.clip(ms.hall(w, h, seed + 5, tint) * 1.15, 0, 1)
        Image.fromarray((rgb * 255 + 0.5).astype(np.uint8), "RGB").save(OUT / f"permit_hall_{fam}.png", optimize=True)


# --- ikony ------------------------------------------------------------------------------------------------------------

SS = 8


class Ink:
    """Kształty w jednostkach rysunku sprowadzone do siatki pikseli (`k` pikseli na jednostkę) bez wygładzania."""

    def __init__(self, w, h, k=1.0):
        self.w, self.h, self.k = round(w * k), round(h * k), k
        self.im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))

    def _put(self, fn, tok, clip):
        m = Image.new("L", (self.w * SS, self.h * SS), 0)
        fn(ImageDraw.Draw(m), SS * self.k)
        small = np.asarray(m.resize((self.w, self.h), Image.BOX)) > 127
        a = np.asarray(self.im).copy()
        if clip is not None:
            small = small & clip
        a[small] = 0 if tok is None else (*PAL[tok], 255)
        self.im = Image.fromarray(a, "RGBA")
        return small

    def poly(self, pts, tok, clip=None):
        return self._put(lambda d, s: d.polygon([(x * s, y * s) for x, y in pts], fill=255), tok, clip)

    def oval(self, x0, y0, x1, y1, tok, clip=None):
        return self._put(lambda d, s: d.ellipse([v * s for v in (x0, y0, x1, y1)], fill=255), tok, clip)

    def ring(self, x0, y0, x1, y1, w, tok, a0=0, a1=360, clip=None):
        return self._put(lambda d, s: d.arc([v * s for v in (x0, y0, x1, y1)], a0, a1, fill=255, width=int(w * s)),
                         tok, clip)

    def line(self, pts, w, tok, clip=None):
        return self._put(lambda d, s: d.line([(x * s, y * s) for x, y in pts], fill=255, width=int(w * s),
                                             joint="curve"), tok, clip)

    def rect(self, x, y, w, h, tok, clip=None):
        return self.poly([(x, y), (x + w - 0.1, y), (x + w - 0.1, y + h - 0.1), (x, y + h - 0.1)], tok, clip)


def outlined(im, col=None):
    a = np.asarray(im).copy()
    solid = a[..., 3] > 127
    a[~solid] = 0
    a[solid, 3] = 255
    p = np.pad(solid, 1)
    near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    a[near & ~solid] = (*(col or PAL["void"]), 255)
    return Image.fromarray(a, "RGBA")


# token → (rampa, ton 0…1); rampy zdjęte z glifów postaci (tasak, klucz, krzyż)
TONE = {"void": ("b", 0.0), "void-2": ("b", 0.16), "flesh-dark": ("b", 0.44), "flesh": ("b", 0.60), "bone-shade": ("b", 0.76),
        "bone": ("b", 0.92), "scab-dark": ("r", 0.25), "scab": ("r", 0.45), "blood": ("r", 0.68), "alarm": ("r", 1.0),
        "grace-dark": ("g", 0.45), "grace": ("g", 0.80)}
RAMP = {"b": [(8, 9, 16), (47, 42, 45), (94, 88, 84), (140, 121, 106), (176, 162, 144), (206, 194, 176), (228, 218, 202)],
        "r": [(26, 6, 10), (84, 14, 18), (132, 22, 24), (172, 34, 32)],
        "g": [(18, 40, 28), (52, 96, 58), (92, 152, 96), (140, 200, 140)]}
OUTLINE = (17, 18, 27)


def shaded(im, seed, soft=2.2):
    """Płaski rysunek w tokenach → bryła jak na glifach postaci: światło z lewej-góry, ziarno, obrys."""
    a = np.asarray(im)
    solid = a[..., 3] > 127
    h, w = solid.shape
    tone, kind = np.zeros((h, w), np.float32), np.full((h, w), "b")
    for tok, (ramp, t) in TONE.items():
        m = solid & (a[..., :3] == PAL[tok]).all(-1)
        tone[m], kind[m] = t, ramp
    face = np.where(solid & (tone > 0.05), 1.0, 0.0).astype(np.float32)
    bump = cv2.GaussianBlur(face, (0, 0), soft) * 0.7 + cv2.GaussianBlur(tone, (0, 0), 1.0) * 0.5
    gx, gy = cv2.Sobel(bump, cv2.CV_32F, 1, 0) / 4, cv2.Sobel(bump, cv2.CV_32F, 0, 1) / 4
    n = us.fbm(w, h, 9, seed) - 0.5 + (us.noise(w, h, 1.5, seed + 3) - 0.5) * 0.45
    t = np.clip(tone + (gx + gy) * 0.85 * face + n * 0.26 * face, 0, 1)
    out = np.zeros((h, w, 4), np.uint8)
    for key, ramp in RAMP.items():
        r = np.array(ramp, np.float32)
        xs = np.linspace(0, 1, len(r))
        rgb = np.dstack([np.interp(t, xs, r[:, i]) for i in range(3)])
        m = solid & (kind == key)
        out[m, :3] = rgb[m]
    out[solid, 3] = 255
    return outlined(Image.fromarray(out, "RGBA"), OUTLINE)


K84 = 84 / 64  # rysunki w siatce 64 jednostek → glif 84 px


def verdict():
    """Czaszka: szeroki czerep, oczodoły, zęby; pęknięcie i krew jak na tasaku rzeźnika."""
    g = Ink(64, 64, K84)
    head = g.oval(10, 5, 54, 45, "bone-shade")
    head |= g.poly([(11, 26), (53, 26), (52, 40), (46, 46), (44, 57), (39, 60.5), (25, 60.5), (20, 57), (18, 46), (12, 40)],
                   "bone-shade")
    g.oval(13, 7, 44, 32, "bone", head)
    g.poly([(12, 34), (18, 43), (19, 48), (14, 42)], "flesh", head)
    g.poly([(52, 34), (46, 43), (45, 50), (50, 42)], "flesh-dark", head)
    g.poly([(48, 14), (54, 26), (52, 38), (47, 30)], "flesh", head)
    for pts in ([(15, 28), (22, 24.5), (29, 28), (29, 35), (24, 40), (17, 38)], [(49, 28), (42, 24.5), (35, 28), (35, 35), (40, 40), (47, 38)]):
        g.poly(pts, "void")
    g.poly([(32, 36), (35.4, 44), (32.6, 45), (32, 43.6), (31.4, 45), (28.6, 44)], "void")
    g.line([(21, 48.6), (43, 48.6)], 1.2, "void-2")
    g.line([(20.5, 54.4), (43.5, 54.4)], 1.4, "void")
    for x in (24, 28, 32, 36, 40):
        g.line([(x, 49), (x, 59)], 1.0, "void-2")
    g.line([(38, 6), (36, 12), (39.5, 15), (37.5, 21)], 1.0, "void-2")
    for x, y0, y1 in ((43, 39, 46), (46, 38.5, 42.5)):
        g.line([(x, y0), (x, y1)], 1.8, "blood", head)
    return shaded(g.im, 21)


def trial():
    """Waga: na niższej szali kropla krwi, na wyższej dusza."""
    g = Ink(64, 64, K84)
    g.poly([(16, 61), (48, 61), (45, 55), (19, 55)], "flesh")
    g.rect(16, 59.4, 32, 1.8, "flesh-dark")
    g.poly([(25, 55), (39, 55), (35, 47), (29, 47)], "flesh")
    g.rect(29.6, 12, 4.8, 38, "bone-shade")
    g.oval(27.5, 28, 36.5, 35, "flesh")
    lx, ly, rx, ry = 11.5, 20.5, 52.5, 13.0
    g.line([(lx, ly), (32, 15), (rx, ry)], 3.8, "bone-shade")
    g.oval(27.4, 9.5, 36.6, 19, "flesh")
    g.poly([(32, 1.5), (34.8, 7), (32, 11), (29.2, 7)], "bone-shade")
    for cx, cy, drop in ((lx, ly, True), (rx, ry, False)):
        foot = cy + 23
        for s in (-9, 9):
            g.line([(cx, cy + 1), (cx + s, foot)], 1.1, "flesh")
        g.oval(cx - 2.4, cy - 2.4, cx + 2.4, cy + 2.4, "bone")
        if drop:
            g.poly([(cx, foot - 15), (cx + 4.8, foot - 5), (cx - 4.8, foot - 5)], "blood")
            g.oval(cx - 5.2, foot - 9.6, cx + 5.2, foot + 0.5, "blood")
            g.oval(cx - 3.2, foot - 6.6, cx - 0.8, foot - 3, "alarm")
        else:
            g.oval(cx - 5.2, foot - 15.5, cx + 5.2, foot - 5, "grace")
            g.rect(cx - 5.2, foot - 10, 10.4, 9, "grace")
            g.rect(cx - 3.2, foot - 11.5, 2.2, 3.2, "void")
            g.rect(cx + 1, foot - 11.5, 2.2, 3.2, "void")
        pan = g.poly([(cx - 11, foot), (cx + 11, foot), (cx + 6, foot + 7), (cx - 6, foot + 7)], "flesh")
        g.rect(cx - 11, foot, 22, 1.4, "bone")
        g.poly([(cx - 6, foot + 7), (cx + 6, foot + 7), (cx + 8, foot + 4), (cx - 8, foot + 4)], "flesh-dark", pan)
    return shaded(g.im, 22, 1.6)


def penance():
    """Dłonie złożone do modlitwy, za nimi zielona aureola."""
    g = Ink(64, 64, K84)
    g.oval(9, 5, 55, 51, "grace-dark")
    g.oval(10.6, 6.6, 53.4, 49.4, "grace")
    g.oval(14, 10, 50, 46, "grace-dark")
    g.oval(15.4, 11.4, 48.6, 44.6, None)
    im = shaded(g.im, 23, 1.4)
    h = Ink(64, 64, K84)
    left = [(31.6, 5), (29.5, 4.5), (27.4, 7), (25, 16), (22.4, 26), (19.6, 33), (19, 40), (21.4, 45), (15.5, 53), (23.5, 61),
            (31.6, 50)]
    lm = h.poly(left, "bone-shade")
    h.poly([(31.6, 5), (29.5, 4.5), (27.4, 7), (25, 16), (22.4, 26), (19.6, 33), (22.5, 34), (26, 26), (28.5, 15), (31.6, 8)],
           "bone", lm)
    h.poly([(31.6, 40), (31.6, 52), (23.5, 61), (20.5, 56), (27, 49)], "flesh", lm)
    rm = h.poly([(64 - x, y) for x, y in left], "flesh")
    h.poly([(32.4, 5), (34.5, 4.5), (36.4, 9), (38.4, 18), (40.4, 27), (37.5, 28), (35, 19), (32.4, 11)], "bone-shade", rm)
    h.poly([(44, 33), (45, 40), (42.6, 45), (48.5, 53), (40.5, 61), (37, 56), (41, 50), (38.5, 44), (41, 38)], "flesh-dark", rm)
    h.line([(32, 5), (32, 50)], 1.0, "void")
    for s in (-1, 1):  # palce, kciuki, mankiety habitu
        t = "flesh-dark" if s < 0 else "void-2"
        h.line([(32 + s * 3.0, 16), (32 + s * 4.6, 32)], 0.9, t)
        h.line([(32 + s * 5.8, 20), (32 + s * 8.2, 33)], 0.9, t)
        h.poly([(32 + s * 0.8, 28), (32 + s * 3.2, 30), (32 + s * 7.8, 41), (32 + s * 5.6, 44), (32 + s * 0.8, 38)],
               "bone" if s < 0 else "bone-shade")
        h.line([(32 + s * 3.4, 29.5), (32 + s * 8.4, 41), (32 + s * 5.8, 44.4)], 0.9, t)
        cuff = [(32 + s * 17, 51.5), (32 + s * 8, 61.5), (32 + s * 11, 63.5), (32 + s * 20, 53.5)]
        h.poly(cuff, "scab" if s < 0 else "scab-dark")
    im.alpha_composite(shaded(h.im, 24))
    return im


def lock():
    g = Ink(44, 54, 0.5)
    for w, t, d in ((8, "flesh-dark", 0), (4.6, "flesh", 1.2)):
        g.ring(9 + d, 3 + d, 35 - d, 33 - d, w, t, 180, 360)
    for x in (9, 27):
        g.rect(x, 17, 8, 12, "flesh-dark")
        g.rect(x + 1.4, 17, 4.6, 12, "flesh")
    g.rect(3, 26, 38, 26, "flesh")
    g.rect(3, 26, 38, 2.6, "bone")
    g.rect(3, 26, 2.6, 26, "bone-shade")
    g.rect(3, 48, 38, 4, "flesh-dark")
    g.rect(38, 28, 3, 24, "flesh-dark")
    g.rect(18, 34, 8, 6, "void")
    g.rect(20, 40, 4, 6, "void")
    im = outlined(g.im)
    return im.resize((im.width * 2, im.height * 2), Image.NEAREST)


def glyphs():
    for name, fn in (("glyph_verdict", verdict), ("glyph_trial", trial), ("glyph_penance", penance), ("permit_lock", lock)):
        im = fn()
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)


# --- stempel ----------------------------------------------------------------------------------------------------------

SW, SH = 480, 237


def crane():
    """Budowa: szubieniczny żuraw z hakiem nad kołem zębatym."""
    a = gs.Art()
    a.rect(300, 20, 378, 640)  # maszt
    a.rect(200, 628, 900, 700)  # ława
    a.rect(300, 20, 830, 98)  # ramię
    a.line((378, 300), (560, 98), 54)
    a.line((700, 98), (700, 190), 24)  # lina
    a.ring(700, 228, 42, 26, -200, 90)
    cx, cy, r = 690, 452, 126
    for i in range(8):
        t = np.pi / 4 * i + np.pi / 8
        a.line((cx, cy), (cx + (r + 42) * np.cos(t), cy + (r + 42) * np.sin(t)), 68)
    a.disc(cx, cy, r)
    a.disc(cx, cy, 54, 0)
    return a


def hammer():
    """Młot kowalski w poprzek koła zębatego."""
    a = gs.Art()
    cx, cy, r = 700, 390, 210
    for i in range(10):
        t = np.pi / 5 * i
        a.line((cx, cy), (cx + (r + 62) * np.cos(t), cy + (r + 62) * np.sin(t)), 84)
    a.disc(cx, cy, r)
    a.disc(cx, cy, 122, 0)
    a.line((420, 670), (900, 190), 118, 0)
    a.line((420, 670), (900, 190), 66)
    for w, v in ((250, 0), (200, 255)):
        a.line((776 - (w - 200) * 0.4, 66 - (w - 200) * 0.4), (1024 + (w - 200) * 0.4, 314 + (w - 200) * 0.4), w, v)
    return a


def imprint(mask, frame, seed, wear=0.8):
    was = us.sign_mask
    us.sign_mask = mask
    rgb, a = us.imprint(SW, SH, (4, 4, SW - 4, SH - 4), frame, seed, us.INK, wear)
    us.sign_mask = was
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def plate_a(w, h, box):  # żuraw z lewej, słowa z prawej, pod nimi podwójna linia
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    m = gs.fit(crane(), w, h, (x0, y0 + bh * 0.02, x0 + bw * 0.33, y1))
    return np.maximum(m, gs.rules(w, h, x0 + bw * 0.37, x1, y0, bh, ((0.86, 0.925), (0.96, 0.99))))


def plate_b(w, h, box):  # znak na środku, słowa jednym wierszem na dole
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    m = gs.fit(hammer(), w, h, (x0, y0 - bh * 0.03, x1, y0 + bh * 0.64))
    for a, b in ((0.0, 0.30), (0.70, 1.0)):
        m = np.maximum(m, gs.rules(w, h, x0 + bw * a, x0 + bw * b, y0, bh, ((0.30, 0.37), (0.41, 0.44))))
    return m


def stamps():
    imprint(plate_a, True, 311).save(STAMPS / "build_permit_plate_a.png", optimize=True)
    imprint(plate_b, True, 331).save(STAMPS / "build_permit_plate_b.png", optimize=True)
    imprint(lambda w, h, box: np.ones((h, w), np.float32), False, 351, 0.7).save(STAMPS / "build_permit_ink.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for part in sys.argv[1:] or ["papier", "glify", "stempel"]:
        {"papier": papers, "glify": glyphs, "stempel": stamps}[part]()
