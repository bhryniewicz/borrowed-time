#!/usr/bin/env python3
"""Samouczek (27.12.2026, ROBOCZE): flamaster prowadzącej i czysty druk na tekst punktów.

Flamaster: technika znaków na kamieniach wyboru postaci (gen_char_stone_glyphs_klasy.py) – kość i stal w ciepłych
beżach skokowymi tonami, ciemna kreska, światło z lewej-góry, plamy krwi, ziarno. Leży poziomo, końcówka z lewej.
Druk: papier i bordowy pasek pozostałych druków (gen_char_forms.sheet), 9-patch.

Wyjście: assets/sprites/v3/roj/tut_marker.png, tut_marker_tray.png (rynienka na flamaster), assets/ui/form/form_tutorial.png, form_tutorial_slim.png
Użycie: python3 art/v3/tut_marker/gen.py [katalog wyjścia]
"""
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/v3"))
_args, sys.argv = sys.argv[1:], sys.argv[:1]
import gen_char_forms as cf  # noqa: E402
import gen_char_stone_glyphs_klasy as K  # noqa: E402

OUT = Path(_args[0]) if _args else None
W, H = 172, 38  # „piksele” rysunku; w grze ×2
RAMPA = [K.GLEB, K.CIEMNY, K.CIEN, K.SRODEK, K.JASNY, K.BLIK]
CZERW = ["#2a1517", "#4a1417", "#6e1719", "#8c1c1c", "#ac2a26", "#d0604f"]
FILC = ["#3a1416", "#6e1719", "#8f1718", "#ac1717", "#c7302a", "#dc6a58"]
OS = 19.0  # oś walca
# profil: (x0, x1, promień z lewej, promień z prawej, rampa, przesunięcie tonu)
CZESCI = [
    (3, 15, 1.6, 5.6, FILC, 0.0),  # ścięty filc
    (15, 19, 6.0, 6.4, RAMPA, -0.22),  # tulejka filcu
    (19, 30, 8.4, 11.6, RAMPA, 0.02),  # stożek
    (30, 37, 12.4, 12.4, RAMPA, -0.16),  # pierścień
    (37, 62, 13.0, 13.0, RAMPA, 0.04),  # chwyt
    (62, 118, 13.6, 13.6, CZERW, 0.0),  # etykieta
    (118, 134, 13.0, 13.0, RAMPA, 0.04),  # korpus
    (134, 139, 14.6, 14.6, CZERW, -0.10),  # brzeg skuwki
    (139, 161, 14.2, 13.4, CZERW, 0.02),  # skuwka na końcu
    (161, 166, 12.2, 9.0, CZERW, -0.14),
]


def marker() -> Image.Image:
    rng, rnd = np.random.default_rng(4), random.Random(4)
    szum = lambda a, b: np.asarray(Image.fromarray(rng.uniform(-1, 1, (b, a)).astype(np.float32)).resize(
        (W, H), Image.BICUBIC))
    plamy = szum(30, 7)
    im = np.zeros((H, W, 4), np.uint8)
    kto = np.zeros((H, W), int)
    linia = ImageColor.getrgb(K.LINE)
    for nr, (x0, x1, ra, rb, rampa, przes) in enumerate(CZESCI, 1):
        for x in range(x0, x1):
            r = ra + (rb - ra) * (x + 0.5 - x0) / (x1 - x0)
            gora, dol = OS - r, OS + r
            if nr == 1:  # ścięcie filcu: dolna krawędź dochodzi do czubka
                gora, dol = max(OS - 5.6, OS + 2.6 - (x - x0) * 1.9), OS + 5.6 - max(0, 1.4 - (x - x0))
            for y in range(H):
                if not gora <= y + 0.5 <= dol:
                    continue
                v = (y + 0.5 - (gora + dol) / 2) / max(0.6, (dol - gora) / 2)
                s = 0.86 - 0.95 * abs(v + 0.42) ** 1.25 + (0.10 if v > 0.86 else 0)  # odbicie od spodu
                s += przes + plamy[y, x] * 0.05
                t = int(np.clip(s * 6 + (0.24 if (x + y) % 2 else 0), 0, 5))  # lekki dither na granicach tonów
                im[y, x] = (*ImageColor.getrgb(rampa[t]), 255)
                kto[y, x] = nr

    def kropka(x: int, y: int, kol: str, tylko: tuple = ()) -> None:
        if 0 <= x < W and 0 <= y < H and kto[y, x] and (not tylko or kto[y, x] in tylko):
            im[y, x] = (*ImageColor.getrgb(kol), 255)

    # karby chwytu: łuk rowka i blik za nim
    for x in range(41, 60, 4):
        for y in range(H):
            b = round(1.6 * (1 - ((y - OS) / 13.0) ** 2))
            kropka(x - b, y, K.LINE, (5,))
            kropka(x - b + 1, y, K.BLIK if y < OS - 2 else K.CIEN, (5,))
    # etykieta: kościane paski na brzegach, w środku tarcza z rogatym znakiem i kreski druku
    for x in (64, 65, 114, 115):
        for y in range(H):
            kropka(x, y, K.JASNY if y < 17 else (K.SRODEK if y < 26 else K.CIEMNY), (6,))
    d = Image.new("L", (W * 8, H * 8), 0)
    p = ImageDraw.Draw(d)
    e = lambda q: [(a * 8, b * 8) for a, b in q]
    p.ellipse((71 * 8, 11 * 8, 85 * 8, 25 * 8), fill=1)
    p.polygon(e([(73.4, 13), (75.8, 15.4), (80.2, 15.4), (82.6, 13), (82, 18.6), (78, 23.4), (74, 18.6)]), fill=2)
    for k, dl in enumerate((22, 16, 20)):
        p.rectangle((89 * 8, (12 + k * 4) * 8, (89 + dl) * 8 - 1, (13 + k * 4 + (k == 0)) * 8 - 1), fill=3)
    z = np.asarray(d)[4::8, 4::8]
    for y, x in zip(*np.nonzero(z)):
        kropka(x, y, {1: K.JASNY if y < 21 else K.SRODEK, 2: K.LINE, 3: K.JASNY}[int(z[y, x])], (6,))
    for x, y in ((76, 17), (80, 17)):
        kropka(x, y, "#c4584c")
    # klips skuwki
    for x in range(124, 158):
        for y, kol in ((8, K.LINE), (9, K.BLIK), (10, K.JASNY), (11, K.CIEN), (12, K.LINE)):
            kropka(x, y, K.LINE if x in (124, 157) else kol)
    for y in range(8, 14):
        kropka(153, y, K.LINE)
        kropka(149, y, K.LINE)
    # tusz na tulejce, zacieki, rysy i wgniecenia
    for x, y0, y1 in ((19, 18, 27), (20, 20, 29), (21, 21, 26), (22, 22, 31), (23, 23, 28), (24, 23, 25), (17, 19, 25),
                      (47, 25, 31), (48, 24, 32), (49, 26, 32), (50, 27, 31), (127, 22, 32), (128, 21, 30), (129, 24, 32)):
        for y in range(y0, y1):
            kropka(x, y, K.KREW_BLIK if y == y0 else K.KREW, (2, 3, 5, 7))
    for x0, y0, dx, dy, n in ((94, 26, 1, 0, 9), (100, 27, 1, 0, 8), (121, 17, 1, 1, 5), (142, 21, 2, 1, 6),
                              (69, 28, 1, 0, 4), (107, 8, 1, 1, 4), (28, 12, 1, 1, 3)):
        for i in range(n):
            kropka(x0 + i * dx, y0 + i * dy, K.CIEMNY if kto[min(H - 1, y0 + i * dy), x0 + i * dx] != 6 else CZERW[4])
    # ziarno
    for y in range(H):
        for x in range(W):
            if kto[y, x] and rnd.random() < 0.10:
                im[y, x, :3] = np.clip(im[y, x, :3] * rnd.choice((0.9, 0.94, 1.06)), 0, 255)
    # kreska między częściami i obrys
    for y in range(H):
        for x in range(1, W):
            if kto[y, x] and kto[y, x - 1] and kto[y, x] != kto[y, x - 1]:
                im[y, x] = (*linia, 255)
    m = np.pad(kto > 0, 1)
    ob = (m[:-2, 1:-1] | m[2:, 1:-1] | m[1:-1, :-2] | m[1:-1, 2:]) & (kto == 0)
    im[ob] = (*linia, 255)
    return Image.fromarray(im).resize((W * 2, H * 2), Image.NEAREST)


def rynienka() -> Image.Image:
    """Żelazna rynienka pod flamaster: jasny brzeg u góry, ciemne wnętrze, dwa uchwyty z nitami."""
    w, h = 194, 42
    rng = np.random.default_rng(12)
    zel = ["#141317", "#1b1a1d", "#24232a", "#353441", "#4b4a5a", "#74778a"]
    szum = np.asarray(Image.fromarray(rng.uniform(-1, 1, (9, 40)).astype(np.float32)).resize((w, h), Image.BICUBIC))
    ton = np.full((h, w), 1.4)
    ton[10:27, 5:-5] = 0.6  # wnętrze
    ton[7:10, 3:-3] = 3.6
    ton[27:36, 3:-3] = np.linspace(4.3, 2.2, 9)[:, None]  # przednia listwa
    maska = np.zeros((h, w), bool)
    maska[7:36, 3:-3] = True
    for x0 in (0, w - 20):
        maska[3:40, x0:x0 + 20] = True
        ton[3:40, x0:x0 + 20] = np.linspace(4.0, 2.0, 37)[:, None]
        ton[3:5, x0:x0 + 20] = 4.8
        ton[3:40, x0:x0 + 2] += 0.6
        for cy in (10, 32):
            y, x = np.mgrid[0:h, 0:w]
            r = np.hypot(x - x0 - 9.5, y - cy)
            ton[r < 3.6] = 0.4
            ton[r < 2.6] = 4.0
            ton[np.hypot(x - x0 - 8.8, y - cy + 0.8) < 1.3] = 5.4
    t = np.clip((ton + szum * 0.7 + (np.indices((h, w)).sum(0) % 2) * 0.3).astype(int), 0, 5)
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = np.array([ImageColor.getrgb(k) for k in zel], np.uint8)[t]
    im[..., 3] = maska * 255
    m = np.pad(maska, 1)
    im[maska & ~(m[:-2, 1:-1] & m[2:, 1:-1] & m[1:-1, :-2] & m[1:-1, 2:]), :3] = 0
    return Image.fromarray(im).resize((w * 2, h * 2), Image.NEAREST)


def druk(w: int, h: int, ziarno: int, pasek: tuple) -> Image.Image:
    return cf.sheet(w, h, ziarno, lambda d: None, band=pasek, wear=0.24)


def main() -> None:
    a, b = (OUT, OUT) if OUT else (ROOT / "assets/sprites/v3/roj", ROOT / "assets/ui/form")
    marker().save(a / "tut_marker.png", optimize=True)
    rynienka().save(a / "tut_marker_tray.png", optimize=True)
    druk(540, 240, 31, (18, 46)).save(b / "form_tutorial.png", optimize=True)
    druk(260, 300, 37, (18, 46)).save(b / "form_tutorial_slim.png", optimize=True)


if __name__ == "__main__":
    main()
