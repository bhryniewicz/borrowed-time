#!/usr/bin/env python3
"""Znaki dwóch klas na kamieniach wyboru postaci (26.12.2026, ROBOCZE): Rzeźnik – krótkie działo z obłokiem gazu,
Pokutnik – ręczny detektor (skrzynka ze wskaźnikiem i anteną). Technika jak pozostałe znaki
(art/v3/src/char_glyphs_dokladne_wzorzec.png: klucz, karty, zegarek): kość i stal w ciepłych beżach, ciemna kreska
wewnątrz, światło z lewej-góry, plamy krwi; rysunek na drobnej siatce pikseli (×2) zmniejszony do 84 px.

Wyjście: assets/ui/char_select/glyph_{butcher,penitent}.png (84×84, alfa).
Użycie: python3 art/v3/gen_char_stone_glyphs_klasy.py [katalog wyjścia]
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/ui/char_select"
SIZE = 84
GRID = SIZE * 2  # siatka „pikseli” rysunku
SS = 8  # nadpróbkowanie: jednostka (px glifu) → px płótna

# kolory pobrane ze wzorca (klucz, karty, zegarek)
LINE = "#1f1e25"
BLIK = "#efe5d3"
JASNY = "#d3c6b1"
SRODEK = "#b1a390"
CIEN = "#85786b"
CIEMNY = "#574e49"
GLEB = "#37333a"
KREW = "#7c1a1c"
KREW_BLIK = "#a8302c"
DREWNO = "#8b7667"
DREWNO_J = "#a89280"
DREWNO_C = "#5f5047"
GAZ = ["#626a5b", "#8a9080", "#b0b39c", "#d2d2bb"]  # obłok z ilustracji Rzeźnika, przygaszony do beżów zestawu
# kłęby obłoku (x, y, promień): od wylotu ku lewej-górze
KLEBY = [(33, 27, 6), (28, 21, 6.5), (24, 28, 6), (20, 18, 8), (13, 13, 6), (26, 11, 5.5), (11, 23, 5), (18, 32, 4.5),
         (7.5, 31, 2.2), (7, 9, 2)]


class Plotno:
    """Rysunek w jednostkach px glifu, w układzie obróconym o `ang` stopni wokół `c`."""

    def __init__(self) -> None:
        self.im = Image.new("RGBA", (SIZE * SS, SIZE * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.uklad(0, (0, 0))

    def uklad(self, ang: float, c: tuple, skala: float = 1.0) -> None:
        a = math.radians(ang)
        self.ca, self.sa, self.c = math.cos(a) * skala, math.sin(a) * skala, c

    def p(self, x: float, y: float) -> tuple:
        return ((self.c[0] + x * self.ca - y * self.sa) * SS, (self.c[1] + x * self.sa + y * self.ca) * SS)

    def linia(self, pts: list, kol: str, w: float) -> None:
        q = [self.p(*k) for k in pts]
        self.d.line(q, fill=kol, width=round(w * SS), joint="curve")
        r = w * SS / 2
        for x, y in q:
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=kol)

    def wielokat(self, pts: list, kol: str, obrys: float = 0.0) -> None:
        self.d.polygon([self.p(*k) for k in pts], fill=kol)
        if obrys:
            self.linia(pts + pts[:1], LINE, obrys)

    def rect(self, x0: float, y0: float, x1: float, y1: float, kol: str, obrys: float = 0.0, r: float = 0.0) -> None:
        pts = []
        for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
            for k in range(7 if r else 1):
                a = math.radians(a0 + k * 15)
                pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        self.wielokat(pts, kol, obrys)

    def kolo(self, x: float, y: float, r: float, kol: str, obrys: float = 0.0, ry: float = 0.0) -> None:
        ry = ry or r
        self.wielokat([(x + r * math.cos(k * math.tau / 40), y + ry * math.sin(k * math.tau / 40))
                       for k in range(40)], kol, obrys)

    def walec(self, x0: float, x1: float, y0: float, y1: float, obrys: float = 1.2) -> None:
        """Walec wzdłuż osi x: blik u góry, cień u dołu."""
        h = y1 - y0
        self.rect(x0, y0, x1, y1, SRODEK)
        for a, b, k in ((0.0, 0.14, JASNY), (0.14, 0.32, BLIK), (0.32, 0.5, JASNY), (0.68, 0.86, CIEN),
                        (0.86, 1.0, CIEMNY)):
            self.rect(x0, y0 + a * h, x1, y0 + b * h, k)
        self.linia([(x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)], LINE, obrys)

    def sruba(self, x: float, y: float, r: float = 1.5) -> None:
        self.kolo(x, y, r + 0.6, LINE)
        self.kolo(x, y, r, JASNY)
        self.kolo(x - 0.3, y - 0.3, r * 0.5, BLIK)

    def gotowe(self, seed: int) -> Image.Image:
        g = self.im.resize((GRID, GRID), Image.NEAREST)  # twarde piksele rysunku
        rnd = random.Random(seed)
        px = g.load()
        for y in range(GRID):  # ziarno: ciche przetarcia jak we wzorcu
            for x in range(GRID):
                r, gg, b, a = px[x, y]
                if a and r > 100 and rnd.random() < 0.10:
                    k = rnd.choice((0.9, 0.94, 1.05))
                    px[x, y] = (min(255, int(r * k)), min(255, int(gg * k)), min(255, int(b * k)), a)
        # zmniejszenie z alfą wstępnie mnożoną
        return g.convert("RGBa").resize((SIZE, SIZE), Image.BOX).convert("RGBA")


def szum(rng: np.random.Generator, n: int, oczko: int) -> np.ndarray:
    """Gładki szum n×n o wartościach około -1…1."""
    m = Image.fromarray(rng.uniform(-1, 1, (oczko, oczko)).astype(np.float32))
    return np.asarray(m.resize((n, n), Image.BICUBIC))


def oblok(c: Plotno, seed: int) -> None:
    """Obłok gazu: zlane kłęby (gładkie maksimum), rwany brzeg, światło z lewej-góry w 4 skokowych tonach."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:GRID, 0:GRID] / 2.0
    x = x + szum(rng, GRID, 14) * 1.5 + szum(rng, GRID, 34) * 0.8  # zawirowania
    y = y + szum(rng, GRID, 14) * 1.5 + szum(rng, GRID, 34) * 0.8
    pole = np.zeros_like(x)
    for kx, ky, r in KLEBY:
        pole += np.exp(3.2 * (1.0 - ((x - kx) ** 2 + (y - ky) ** 2) / (r * r)))
    h = np.log(pole + 1e-9) / 3.2  # > 0 wewnątrz
    maska = h > 0
    gy, gx = np.gradient(np.sqrt(np.clip(h, 0, None)) * 9.0)
    swiatlo = (0.62 * gx + 0.78 * gy + 0.55) / np.sqrt(gx ** 2 + gy ** 2 + 1.0) + szum(rng, GRID, 22) * 0.16
    ton = np.digitize(swiatlo, (0.32, 0.66, 0.92))
    obraz = np.zeros((GRID, GRID, 4), np.uint8)
    for k, kol in enumerate(GAZ):
        obraz[maska & (ton == k)] = (*ImageColor.getrgb(kol), 255)
    otok = np.pad(maska, 1)
    otok = (otok[:-2, 1:-1] | otok[2:, 1:-1] | otok[1:-1, :-2] | otok[1:-1, 2:]) & ~maska
    obraz[otok] = (*ImageColor.getrgb(LINE), 255)
    c.im.alpha_composite(Image.fromarray(obraz).resize(c.im.size, Image.NEAREST))


def dzialo() -> Image.Image:
    """Rzeźnik: krótkie działo lufą w lewo-górę, z wylotu bucha obłok gazu."""
    c = Plotno()
    oblok(c, 3)
    # działo: oś x wzdłuż lufy, wylot przy x = 0
    c.uklad(38, (32, 30))
    # rękojeść i spust (pod korpusem)
    c.wielokat([(31, 8), (40, 8), (38, 26), (29.5, 25)], DREWNO, 1.3)
    c.wielokat([(31.8, 9), (34, 9), (32.4, 24.4), (30.4, 24.2)], DREWNO_J)
    c.wielokat([(38, 9), (39.4, 9), (37.4, 25), (35.6, 25)], DREWNO_C)
    c.linia([(22, 10), (22, 16), (30, 17)], LINE, 3.0)
    c.linia([(22, 10), (22, 16), (30, 17)], SRODEK, 1.4)
    # zbiornik gazu na górze korpusu
    c.rect(20, -17, 42, -9, SRODEK, 1.3, 3.8)
    c.rect(21.5, -16, 40.5, -13.8, BLIK, 0, 1)
    c.rect(22, -11.4, 40.5, -10, CIEN)
    c.linia([(27, -16.4), (27, -9.6)], LINE, 1.0)
    c.linia([(36, -16.4), (36, -9.6)], LINE, 1.0)
    # przewód od zbiornika do lufy
    c.linia([(20, -13), (14, -14), (12, -8)], LINE, 3.4)
    c.linia([(20, -13), (14, -14), (12, -8)], JASNY, 1.6)
    # korpus i lufa
    c.walec(5, 20, -7.5, 7.5)
    c.linia([(6, 1.0), (19, 1.0)], CIEMNY, 0.8)
    c.walec(18, 43, -10, 10)
    c.walec(43, 47, -7, 7)
    c.walec(11, 15, -9, 9)
    # szeroki wylot
    c.walec(0, 6, -11, 11)
    c.kolo(0, 0, 3.6, SRODEK, 1.3, 11)
    c.kolo(-0.2, 0, 2.2, GLEB, 0.8, 8.4)
    # okienko z krwią na korpusie, śruby
    c.rect(23, -4, 35, 3, LINE, 0, 1)
    c.rect(24.4, -2.7, 33.6, 1.8, KREW)
    c.rect(24.8, -2.6, 28, -1.4, KREW_BLIK)
    c.linia([(21, 5.5), (28, 6)], CIEMNY, 0.7)
    c.linia([(30, -7.4), (34, -6.4), (35, -7.6)], CIEN, 0.8)
    c.sruba(39.5, -5)
    c.sruba(39.5, 5)
    # zacieki krwi
    c.wielokat([(1.6, 6), (5.6, 5), (5.6, 10.6), (3.6, 10.6)], KREW)
    c.wielokat([(12, 5.6), (14.4, 6.6), (14.4, 8.6), (12, 8.6)], KREW)
    return c.gotowe(7)


def detektor() -> Image.Image:
    """Pokutnik: skrzynka z tarczą wskaźnika, anteną i rękojeścią."""
    c = Plotno()
    c.uklad(14, (44, 46), 0.86)
    # antena teleskopowa
    for a, b, w in (((-11, -18), (-13, -27), 4.0), ((-13, -27), (-14.4, -34), 2.8)):
        c.linia([a, b], LINE, w + 1.8)
        c.linia([a, b], SRODEK, w)
        c.linia([(a[0] - w * 0.2, a[1]), (b[0] - w * 0.2, b[1])], BLIK, w * 0.4)
    c.kolo(-14.8, -36, 3.1, KREW, 1.2)
    c.kolo(-15.6, -36.8, 1.1, "#c4584c")
    # fale sygnału
    for r in (7.5, 11.5):
        for a0 in (-35, 145):
            c.linia([(-14.8 + r * math.cos(math.radians(a0 + k * 10)), -36 + r * math.sin(math.radians(a0 + k * 10)))
                     for k in range(8)], GAZ[2] if r < 9 else GAZ[1], 1.5)
    # rękojeść
    c.rect(-7, 16, 7, 35, DREWNO, 1.4, 3)
    c.rect(-5.8, 17, -2.6, 33, DREWNO_J, 0, 1)
    c.rect(3.4, 17, 6, 33.4, DREWNO_C, 0, 1)
    for y in (22, 26, 30):
        c.linia([(-6, y), (6, y)], LINE, 1.0)
    # skrzynka: bok (grubość) i przód
    c.rect(-18, -16, 23, 21, CIEMNY, 1.4, 3)
    c.rect(-21, -19, 20, 18, SRODEK, 1.4, 3)
    c.linia([(-18.6, -17.4), (17.6, -17.4)], BLIK, 1.4)
    c.linia([(-19.4, -16), (-19.4, 15)], JASNY, 1.4)
    c.linia([(-17, 16.6), (17.6, 16.6)], CIEN, 1.2)
    c.linia([(18.6, -15), (18.6, 15)], CIEN, 1.2)
    # tarcza wskaźnika
    c.rect(-15.5, -14, 14.5, 5.5, LINE, 0, 2)
    c.rect(-14, -12.6, 13, 4.2, BLIK, 0, 1.4)
    c.rect(-14, 1.6, 13, 4.2, JASNY, 0, 1.2)
    for k in range(7):
        a = math.radians(-155 + k * 21.7)
        r0, r1 = 11.2, 13.8
        kol = KREW if k > 4 else LINE
        c.linia([(-0.5 + r0 * math.cos(a), 3 + r0 * math.sin(a)), (-0.5 + r1 * math.cos(a), 3 + r1 * math.sin(a))],
                kol, 1.5)
    c.linia([(-0.5, 3), (6.2, -7.4)], KREW, 1.8)
    c.kolo(-0.5, 3, 2.4, LINE)
    # pokrętła i kontrolka
    c.kolo(-11, 11.3, 3.6, JASNY, 1.2)
    c.linia([(-11, 11.3), (-12.8, 9)], LINE, 1.1)
    c.kolo(0, 11.3, 2.8, KREW, 1.2)
    c.kolo(-0.8, 10.5, 1.0, "#c4584c")
    for x in (7.5, 11, 14.5):
        c.linia([(x, 9), (x, 13.8)], LINE, 1.4)
    # zadrapania, wgniecenia i krew
    c.linia([(-18, 1), (-17, 6)], CIEMNY, 0.9)
    c.linia([(16, -17.6), (16.8, -12), (15.6, -9)], CIEMNY, 0.9)
    c.linia([(-13, 1.4), (-10, -3), (-10.6, -6)], CIEN, 0.8)
    c.wielokat([(-20, 18), (-20.8, 13), (-17.6, 15.6), (-16, 18)], CIEN)
    c.wielokat([(5, -12.6), (13, -12.6), (13, -9), (10, -11)], JASNY)
    c.wielokat([(14, 18), (20, 12), (20, 16.4), (18, 18)], KREW)
    return c.gotowe(11)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for gid, fn in (("butcher", dzialo), ("penitent", detektor)):
        im = fn()
        im.save(OUT / f"glyph_{gid}.png")
        print("glyph", gid, im.getbbox())


if __name__ == "__main__":
    main()
