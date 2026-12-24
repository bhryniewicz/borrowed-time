#!/usr/bin/env python3
"""Symbole pól wielkiego bębna bonusu (ReelBonusDrum) – autor 25.12.2026: „tylko symbole, nic więcej”.
Gruby piksel jak symbole automatu (3 px na komórkę, tylko tokeny, obrys `void` 1 komórka), ale szersze: pole bębna ma
218×110 px. Bryły cieniowane z wypukłości (światło z lewej-góry), twarze i drobiazgi z map znaków.
W grze zestaw docelowy (autor 24.12.2026): zestaw b, ale Czas = zegarek z zestawu a (odchodzimy od klepsydr).
  zestaw a (dosłowny): kielich, sakwa, zegarek na łańcuchu, zwój z lakiem, czaszka w koronie
  zestaw b (urząd/makabra): serce w imadle, teczka z klamrą-czaszką, klepsydra w kajdanach, rysunek przybity nożem,
                            rogaty Szef pod krawatem
Wyjście: assets/ui/reels/drum/sym_<nagroda>.png i wpisy `reel_drum_<nagroda>` w data/assets.json.
Użycie (z katalogu repo): python3 art/v3/gen_drum_symbols.py [--manifest] ; potem godot --headless --import
Odtworzenie zestawu do porównań: python3 art/v3/gen_drum_symbols.py --zestaw=a|b --out=<katalog poza assets/>"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/reels/drum"
PX = 3
TOK = {t["name"]: t["value"] for t in
       json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
KEYS = {"V": "void", "X": "void-deep", "W": "wall-seam", "A": "panel", "a": "ash-light", "f": "flesh-dark",
        "F": "flesh", "b": "bone-shade", "B": "bone", "R": "alarm", "r": "blood", "D": "scab", "S": "scab-dark"}
RIGHT = str.maketrans("BbFarR", "bFfADr")  # prawa połowa odbitych map o ton ciemniej

BONE = "fFbBB"
CLOTH = "fFFbbB"
STEEL = "WAaafFb"
DARK = "XWAAa"
RED = "SDrrR"
LEATHER = "SDDff"


class Art:
    def __init__(self, w: int, h: int):
        self.c = np.full((h, w), ".")

    def mask(self, draw) -> np.ndarray:
        """Kształt rysowany z nadpróbkowaniem ×8 (współrzędne w komórkach) → komórki zakryte w połowie."""
        h, w = self.c.shape
        im = Image.new("L", (w * 8, h * 8), 0)
        draw(ImageDraw.Draw(im))
        return np.asarray(im.resize((w, h), Image.BOX)) >= 128

    def ell(self, x, y, rx, ry):
        return self.mask(lambda d: d.ellipse([(x - rx) * 8, (y - ry) * 8, (x + rx) * 8, (y + ry) * 8], fill=255))

    def poly(self, *pts):
        return self.mask(lambda d: d.polygon([(x * 8, y * 8) for x, y in pts], fill=255))

    def box(self, x0, y0, x1, y1):
        m = np.zeros(self.c.shape, bool)
        m[y0:y1, x0:x1] = True
        return m

    def line(self, pts, w):
        return self.mask(lambda d: d.line([(x * 8, y * 8) for x, y in pts], fill=255, width=round(w * 8), joint="curve"))

    def fill(self, m, key):
        self.c[m] = key

    def solid(self, m, ramp, bulge=3.0, outline=True):
        """Wypukła bryła: normalna z odległości od brzegu, ton z rampy (ciemny → jasny)."""
        if outline:
            self.fill(nd.binary_dilation(m, np.ones((3, 3))) & ~m & (self.c != "."), "V")
        p = np.pad(m, 1)
        d = np.minimum(nd.distance_transform_edt(p), bulge)
        z = np.sqrt(np.maximum(0, bulge ** 2 - (bulge - d) ** 2))
        z = nd.gaussian_filter(z, 0.7)
        gy, gx = np.gradient(z)
        lit = ((gx * 0.6 + gy * 0.8 + 0.55) / np.sqrt(gx ** 2 + gy ** 2 + 1))[1:-1, 1:-1]
        i = np.clip(np.round((lit + 0.35) / 1.35 * (len(ramp) - 1)), 0, len(ramp) - 1).astype(int)
        self.c[m] = np.array(list(ramp))[i][m]

    def put(self, x, y, text, mirror=False, back=False):
        """Mapa znaków; `.` = przezroczyste. mirror: lewa połowa ze środkową kolumną."""
        rr = text.strip("\n").split("\n")
        if mirror:
            rr = [r + r[-2::-1].translate(RIGHT) for r in rr]
        assert len({len(r) for r in rr}) == 1, [(r, len(r)) for r in rr]
        for j, r in enumerate(rr):
            for i, k in enumerate(r):
                if k != "." and not (back and self.c[y + j, x + i] != "."):
                    self.c[y + j, x + i] = k

    def chain(self, pts, step=3):
        """Łańcuch: na przemian ogniwo z boku i na wprost, co `step` komórek wzdłuż łamanej."""
        path = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, round(np.hypot(x1 - x0, y1 - y0) / step))
            path += [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n)]
        path.append(pts[-1])
        m = np.zeros(self.c.shape, bool)
        for x, y in path:
            m |= self.box(round(x) - 1, round(y) - 1, round(x) + 2, round(y) + 2)
        self.fill(nd.binary_dilation(m, np.ones((3, 3))) & (self.c != "."), "V")
        for i, (x, y) in enumerate(path):
            self.put(round(x) - 1, round(y) - 1, "bbF\nbVf\nFff" if i % 2 == 0 else ".F.\nbFf\n.f.")

    def image(self) -> Image.Image:
        """Kadr do rysunku, obrys `void`, ×3; równe marginesy, żeby środek PNG był środkiem rysunku."""
        ys, xs = np.where(self.c != ".")
        c = np.pad(self.c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 1, constant_values=".")
        a = c != "."
        out = np.zeros(c.shape + (4,), np.uint8)
        rgb = lambda k: tuple(int(TOK[KEYS[k]][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
        out[nd.binary_dilation(a, np.ones((3, 3)))] = rgb("V")
        for k in KEYS:
            out[c == k] = rgb(k)
        im = Image.fromarray(out, "RGBA")
        return im.resize((im.width * PX, im.height * PX), Image.NEAREST)


SKULL = """
......bBBBB
....bBBBBBB
...bBBBBBBB
..bBBBBBBBB
..BBBBBBBBB
.bBBBBBBBBB
.bBBBBBBBBB
.bBFVVVFBBB
.bBVVVVVFBB
.FBVVRRVFBF
.FbVVRRVbFV
..FFVVVFbVV
...FbFFbbbF
....VbBbbbb
....FVBVBVB
.....FbVbVb
......FfFfF
"""


def cup():
    a = Art(34, 30)
    stem = a.poly((15, 17), (19, 17), (18.5, 21), (19, 24), (15, 24), (15.5, 21))
    a.solid(a.poly((9, 27), (12, 24), (22, 24), (25, 27)) | a.box(9, 26, 25, 28), STEEL)
    a.solid(stem, STEEL)
    a.solid(a.ell(17, 21, 3.4, 1.7), STEEL)
    bowl = a.box(6, 5, 28, 9) | a.ell(17, 9, 11, 9.4) & ~a.box(0, 0, 34, 5)
    a.solid(bowl, STEEL, 5)
    a.fill(a.ell(17, 5, 11, 3.2), "b")  # brzeg
    a.fill(a.ell(17.4, 5.2, 10.2, 2.4), "F")
    a.fill(a.ell(17, 5, 9.6, 2.2), "D")
    a.fill(a.ell(17, 5.3, 9.0, 1.7), "r")
    a.fill(a.ell(14, 5, 3.6, 0.8), "R")
    for x, w, y in ((7, 3, 15), (12, 2, 11), (18, 3, 17), (25, 2, 12)):  # przelewa się po ściankach
        m = a.box(x, 6, x + w, y) | a.ell(x + w / 2, y, w / 2 + 0.6, 1.6)
        a.fill(m & (a.c != "."), "r")
        a.fill(a.box(x, 7, x + 1, y) & (a.c != "."), "R")
        a.fill(a.box(x + w - 1, 8, x + w, y + 1) & m, "D")
    a.put(20, 20, "r\nR\nr")
    return a


def sack():
    a = Art(36, 30)
    body = a.ell(18, 19, 13, 9.5) | a.poly((13, 9), (23, 9), (28, 15), (8, 15)) | a.box(8, 24, 28, 28)
    a.solid(body, CLOTH, 6)
    a.solid(a.poly((10, 1), (14, 3), (18, 1), (22, 3), (26, 1), (23, 8), (13, 8)), CLOTH, 2.5)
    a.fill(a.box(12, 7, 24, 9), "r")
    a.fill(a.box(12, 7, 17, 8), "R")
    a.fill(a.box(12, 9, 24, 10) & body, "f")
    a.put(23, 8, "rR..\nVrR.\n.VrD\n..DD\n..D.")
    # znak firmy: czaszka wypalona stemplem
    a.put(12, 12, """
...DDDDD...
..DDDDDDD..
.DDDDDDDDD.
.D..DDD..D.
.D..DDD..D.
.DDDD.DDDD.
..DDD.DDD..
...DDDDD...
...D.D.D...
""")
    a.put(6, 17, "F\nf\nf")
    a.put(27, 18, "f\nf\nF")
    return a


def watch():
    a = Art(44, 30)
    a.chain([(18, 3), (24, 2), (30, 3), (34, 7), (36, 12), (34, 17), (37, 22), (40, 26)])
    a.solid(a.ell(15, 3.4, 3.4, 3.2) & ~a.ell(15, 3.4, 1.4, 1.3), STEEL + "B", 1.6)
    a.solid(a.box(13, 5, 18, 8), STEEL)
    a.solid(a.ell(15.5, 18, 11.5, 11), STEEL + "B", 3)
    a.fill(a.ell(15.5, 18, 8.9, 8.4), "V")
    a.fill(a.ell(15.5, 18, 8.0, 7.5), "b")
    a.fill(a.ell(14.8, 17.2, 7.0, 6.4), "B")
    for x, y in ((15, 11), (15, 24), (8, 17), (22, 17)):
        a.fill(a.box(x, y, x + 1, y + 1), "D")
    a.fill(a.line([(15.5, 18.5), (15.5, 12.5)], 1.2), "V")
    a.fill(a.line([(15.5, 18), (20, 21.5)], 1.5), "V")
    a.fill(a.line([(15.5, 18), (10.5, 14)], 1.0), "r")
    a.put(14, 17, "VV\nVV")
    a.put(20, 12, "f.\n.f\nf.")  # pęknięte szkło
    return a


def scroll():
    a = Art(46, 30)
    a.solid(a.poly((7, 9), (39, 5), (40, 20), (8, 24)), "FbBBB", 2)
    # rysunek techniczny na środku: linie i koło zębate
    for y in (12, 15, 18):
        a.fill(a.line([(11, y - 0.6), (17, y - 1.4)], 0.9), "f")
    for y in (10, 13):
        a.fill(a.line([(29, y - 1.8), (35, y - 2.6)], 0.9), "f")
    gear = a.ell(23, 13.5, 4.6, 4.6)
    for dx, dy in ((0, 5), (5, 0), (3.6, 3.6), (3.6, -3.6)):
        gear |= a.line([(23 - dx, 13.5 - dy), (23 + dx, 13.5 + dy)], 1.6)
    a.fill(gear & ~a.ell(23, 13.5, 1.7, 1.7), "a")
    for y, x0 in ((0, 3), (20, 5)):  # wałki u góry i u dołu, lekko skręcone
        a.solid(a.poly((x0, y + 5), (x0 + 38, y + 0.5), (x0 + 38, y + 5.5), (x0, y + 10)) , CLOTH, 2.6)
        for x, dy in ((x0 + 0.5, 7.4), (x0 + 37.8, 3)):
            a.solid(a.ell(x, y + dy, 2.2, 3.1), BONE, 2)
            a.fill(a.ell(x, y + dy, 0.8, 1.2), "D")
    # pieczęć lakowa z tasiemką
    a.solid(a.poly((31, 20), (35, 20), (35, 29), (33, 27), (31, 29)), "SDDr", 1)
    x, y = np.meshgrid(np.arange(46) + 0.5 - 33, np.arange(30) + 0.5 - 17)
    r, t = np.hypot(x, y), np.arctan2(y, x)
    a.solid(r < 5.6 + 0.6 * np.cos(7 * t), RED, 2.4)
    a.fill(r < 3.3, "D")
    a.put(31, 15, ".RR.\nRSSr\nrRrr\n.rr.")
    return a


def king():
    a = Art(43, 30)
    for x0, x1 in ((4, 38), (39, 5)):  # skrzyżowane piszczele za czaszką
        y0, y1 = 12, 26
        a.solid(a.line([(x0, y0), (x1, y1)], 3.0), BONE, 2)
        for x, y, q in ((x0, y0, -1), (x1, y1, 1)):
            a.solid(a.ell(x, y - 1.9, 2.4, 2.2) | a.ell(x + q * (1 if x0 < x1 else -1) * 0.4, y + 1.9, 2.4, 2.2), BONE, 2)
    b = Art(43, 30)
    b.put(11, 11, SKULL, True)
    a.fill(nd.binary_dilation(b.c != ".", np.ones((3, 3))), "V")
    a.put(11, 11, SKULL, True)
    a.put(10, 0, """
...........R
..........Rr
B.........rD
Bb...B....Bb
Bab..Bb..Bba
Baab.Bab.Baa
BaabBaabBaaa
BaaaBaaaaaaa
BbbbbbbbbbbR
BaRraaRraaRr
bffffffffffD
.VVVVVVVVVVV
""", True)
    return a


def vise():
    a = Art(46, 30)
    # śruba i korba po prawej
    a.solid(a.box(33, 13, 44, 17), STEEL, 2)
    for x in (37, 40):
        a.fill(a.box(x, 13, x + 1, 17), "V")
    a.solid(a.box(42, 7, 45, 23), STEEL + "B", 1.6)
    # szyna pod spodem
    a.solid(a.box(4, 25, 38, 29), STEEL, 2)
    heart = a.ell(16.5, 10, 6, 6) | a.ell(24.5, 10, 6, 6) | a.poly((11, 12), (30, 12), (28, 18), (21, 25), (13, 18))
    # aorta
    a.solid(a.poly((17, 0), (21, 0), (22, 7), (17, 7)), RED, 2)
    a.solid(a.poly((23, 2), (27, 0), (28, 3), (25, 7), (22, 7)), RED, 2)
    a.fill(a.box(18, 0, 20, 1), "S")
    a.solid(heart, RED, 6)
    a.fill(a.line([(21, 7), (19.5, 12), (21.5, 16), (20, 21)], 1.1) & heart, "D")
    a.fill(a.line([(20, 13), (16, 16)], 1.0) & heart, "D")
    a.fill(a.line([(21.4, 15), (25, 18)], 1.0) & heart, "S")
    a.put(13, 7, ".BB\nBB.\nB..")
    # szczęki
    for x0, x1, tooth in ((4, 11, 11), (30, 36, 29)):
        a.solid(a.box(x0, 5, x1, 27), STEEL + "B", 2.4)
        for y in range(7, 23, 3):
            a.fill(a.box(tooth, y, tooth + 1, y + 2), "b" if tooth == 11 else "F")
    a.put(6, 15, "XX\nXX")
    a.put(32, 15, "XX\nXX")
    for x, y in ((14, 21), (25, 22)):  # krew kapie na szynę
        a.put(x, y, "Rr\nrr\nrD\nrD")
    a.put(17, 25, "rrrrrrr\n.rDDr..\n..D....")
    return a


def case():
    a = Art(42, 30)
    a.solid(a.line([(15, 8), (15, 3), (27, 3), (27, 8)], 2.6), STEEL + "B", 1.4)
    body = a.poly((3, 7), (39, 7), (41, 9), (41, 27), (39, 29), (3, 29), (1, 27), (1, 9))
    a.solid(body, "SSDDfF", 2.5)
    a.fill(a.box(2, 17, 40, 18), "V")
    a.fill(a.box(3, 18, 39, 19), "S")
    for x in range(4, 38, 2):  # szew
        a.fill(a.box(x, 9, x + 1, 10) | a.box(x, 26, x + 1, 27), "F")
    for x in (8, 31):  # paski
        a.solid(a.box(x, 7, x + 3, 29), "fFb", 1.2)
        a.put(x - 1, 14, "BBBbb\nBVVVF\nbVBVF\nbVVVF\nbFFFf")
    corner = "BBBb\nBbF.\nBF..\nb..."
    a.put(1, 7, corner)
    a.put(37, 7, "\n".join(r[::-1] for r in corner.split("\n")))
    a.put(1, 25, "\n".join(corner.split("\n")[::-1]))
    a.put(37, 25, "\n".join(r[::-1] for r in corner.split("\n")[::-1]))
    # klamra: czaszka
    a.fill(a.ell(21, 17.5, 7, 7.2), "V")
    a.put(15, 11, """
..bBBBB
.bBBBBB
bBBBBBB
bBBBBBB
BVVVBBB
BVRVBBV
bVVVFFV
.bBbbbb
..FBbBb
..VBVBV
..FbVbV
...FFfF
""", True)
    return a


def shackled():
    a = Art(44, 30)
    glass = a.poly((13, 4), (31, 4), (31, 9), (24, 15), (31, 21), (31, 26), (13, 26), (13, 21), (20, 15), (13, 9))
    a.fill(a.box(11, 3, 33, 27), "X")
    a.fill(glass, "W")
    a.fill(a.poly((14, 6), (30, 6), (30, 9), (23, 15), (21, 15), (14, 9)), "r")
    a.fill(a.poly((14, 6), (20, 6), (21.6, 15), (21, 15), (14, 9)), "R")
    a.fill(a.poly((22, 18), (30, 24), (30, 26), (14, 26), (14, 24)), "r")
    a.fill(a.poly((22, 18), (21, 26), (14, 26), (14, 24)), "R")
    a.fill(nd.binary_dilation(glass) & ~glass & a.box(12, 4, 32, 26), "a")
    for x in (10, 32):
        a.solid(a.box(x, 3, x + 2, 27), BONE, 1.2)
    for y in (0, 26):
        a.solid(a.box(8, y, 36, y + 4), BONE, 2)
    a.chain([(5, 18), (10, 16), (16, 15), (28, 15), (34, 16), (39, 18)])  # łańcuch przez przewężenie
    for x in (4, 40):  # kajdany
        ring = a.ell(x, 23, 4.2, 4.6) & ~a.ell(x, 23, 1.9, 2.3)
        a.solid(ring, STEEL + "B", 1.8)
    return a


def nailed():
    a = Art(44, 30)
    sheet = a.poly((3, 6), (38, 3), (41, 25), (33, 29), (6, 28))
    a.solid(sheet, "FbBBB", 1.6)
    a.solid(a.poly((41, 25), (33, 29), (34, 23)), "fF", 1.2)  # zawinięty róg
    for x0, y0, x1, y1 in ((6, 10, 14, 9.3), (6, 13, 12, 12.5), (7, 22, 15, 22), (7, 25, 17, 25), (30, 8, 36, 7.4),
                           (31, 11, 37, 10.4)):
        a.fill(a.line([(x0, y0), (x1, y1)], 1.0), "F")
    gear = a.ell(22, 17, 7.6, 7.6)
    for i in range(4):
        t = i * np.pi / 4 + 0.39
        gear |= a.line([(22 - 9.4 * np.cos(t), 17 - 9.4 * np.sin(t)), (22 + 9.4 * np.cos(t), 17 + 9.4 * np.sin(t))], 2.6)
    a.fill(gear & sheet, "a")
    a.fill(a.ell(22, 17, 5.2, 5.2) & ~a.ell(22, 17, 3.0, 3.0), "b")
    # krew spod ostrza
    a.fill(a.ell(23, 19, 4, 2.6) | a.box(21, 19, 23, 27) | a.box(25, 19, 26, 24), "r")
    a.fill(a.box(21, 20, 22, 26), "R")
    # nóż wbity z prawej-góry
    a.solid(a.poly((29.5, 6), (35.5, 11), (23.0, 20.5)), "aFbBB", 2.5)
    a.solid(a.line([(28.5, 5), (37, 12)], 2.6), STEEL + "B", 1.4)
    a.solid(a.line([(34, 7.4), (40.5, 1.6)], 3.8), RED, 2)
    a.solid(a.ell(40.6, 1.9, 2.2, 2.0), BONE, 1.4)
    return a


def boss():
    a = Art(45, 30)
    for q in (-1, 1):
        x = lambda v: 22.5 + q * v
        a.solid(a.poly((x(6), 9), (x(12), 8), (x(16), 5), (x(17), 0), (x(20.5), 5), (x(19), 10), (x(14), 14), (x(7), 15)),
                "WAaafFb", 3.4)
        for k in (10, 13, 16):
            a.fill(a.line([(x(k), 7), (x(k + 1.5), 13)], 0.9) & (a.c != "."), "A")
    # kołnierzyk i krawat
    a.solid(a.poly((12, 21), (33, 21), (37, 29), (8, 29)), DARK, 3)
    a.solid(a.poly((16, 20), (22.5, 24), (18, 29), (13, 23)), BONE, 1.5)
    a.solid(a.poly((29, 20), (22.5, 24), (27, 29), (32, 23)), "ffFb", 1.5)
    a.solid(a.poly((20.5, 22), (24.5, 22), (23.8, 25), (26, 30), (19, 30), (21.2, 25)), RED, 2)
    b = Art(45, 30)
    b.put(12, 5, SKULL, True)
    a.fill(nd.binary_dilation(b.c != ".", np.ones((3, 3))), "V")
    a.put(12, 5, SKULL, True)
    a.put(14, 10, "VV.....\n.VVV...\n...VVV.")  # ściągnięte brwi
    a.put(24, 10, ".....VV\n...VVV.\n.VVV...")
    return a


SETS = {
    "a": {"big_blood": (cup, "blood", "kielich przelewający się krwią"),
          "big_souls": (sack, "bone", "sakwa ze stemplem firmy"),
          "big_sand": (watch, "flesh", "zegarek kieszonkowy na łańcuchu"),
          "schematic": (scroll, "bone-shade", "zwój z rysunkiem i pieczęcią lakową"),
          "jackpot": (king, "alarm", "czaszka w koronie")},
    "b": {"big_blood": (vise, "blood", "serce w imadle"),
          "big_souls": (case, "bone", "teczka z klamrą-czaszką"),
          "big_sand": (shackled, "flesh", "klepsydra w kajdanach"),
          "schematic": (nailed, "bone-shade", "rysunek maszyny przybity nożem"),
          "jackpot": (boss, "alarm", "rogaty Szef pod krawatem")},
}
GAME = {**SETS["b"], "big_sand": SETS["a"]["big_sand"]}


def manifest(rows: list) -> None:
    """Dopisuje/odświeża tylko wpisy reel_drum_* – reszta pliku co do bajtu bez zmian."""
    p = ROOT / "data/assets.json"
    s = p.read_text()
    for e in rows:
        body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
        at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
        if at:
            s = s[:at.start()] + body + s[at.end():]
        else:
            anchor = re.search(r'    \{\n      "id": "reel_sym_big_blood"', s).start()
            s = s[:anchor] + body + ",\n" + s[anchor:]
    json.loads(s)
    p.write_text(s)


if __name__ == "__main__":
    opt = dict((a.lstrip("-").split("=", 1) + [""])[:2] for a in sys.argv[1:])
    if "zestaw" in opt:
        OUT = Path(opt["out"])
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for sid, (f, accent, what) in (SETS[opt["zestaw"]] if "zestaw" in opt else GAME).items():
        im = f().image()
        name = f"sym_{sid}.png"
        im.save(OUT / name)
        print(name, im.size)
        rows.append({"id": f"reel_drum_{sid}", "file": f"assets/ui/reels/drum/{name}", "size": list(im.size),
                     "scale": 1, "frames": 1, "category": "Ekrany", "status": "placeholder",
                     "source": "generator art/v3/gen_drum_symbols.py", "accent": accent,
                     "note": f"pole wielkiego bębna bonusu: {what}. accent = token barwy błysku"})
    if "manifest" in opt and "zestaw" not in opt:
        manifest(rows)
