#!/usr/bin/env python3
"""Grafiki DZIENNIKA (zakładka prawego panelu, 28.12.2026; scripts/ui/journal/) – ROBOCZE (`placeholder`).

  assets/sprites/v3/journal/journal-bg.png  1401×1080 tło: kancelaria autora z menu (src/menu_biuro_autor.webp, ta sama
                                            malowana seria co Maszyny i Alembik) w kadrze na pisarzy; zieleń okien
                                            przechodzi w stare złoto – barwę Dziennika
  assets/ui/journal/sheet_{1,2}.png         600×846 arkusz statystyk (papier i pasek firmy, blade linijki)
  assets/ui/journal/card_{1,2,3}.png        140×232 kartoteka stwora (na zdjęcie, nazwę i liczbę zabitych)
  assets/sprites/v3/journal/glyph_{stats,creatures}.png  84×84 ikony kategorii w stylu glifów Maszyn
Uruchom: python3 art/v3/gen_journal.py [tlo druki glify]
"""
import colorsys
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import firm_sheet as fs
import gen_machine_permits as mp
import gen_share_track as st

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
UI, ART = ROOT / "assets/ui/journal", ROOT / "assets/sprites/v3/journal"
FIELD = (1401, 1080)
CROP_X = 84  # lewa krawędź kadru w skali 1080 px: pisarz z kartą na osi pola
GOLD_HUE = 0.105  # barwa `gold`
SHEET, CARD = (600, 846), (140, 232)  # = StatsView.SHEET, CreatureCard.SIZE


def save(img, path):
    img.save(path, optimize=True)
    print(path.relative_to(ROOT), img.size)


def tlo():
    src = np.asarray(Image.open(HERE / "src/menu_biuro_autor.webp").convert("RGB")).astype(np.float32)
    k = FIELD[1] / src.shape[0]
    big = cv2.resize(src, (round(src.shape[1] * k), FIELD[1]), interpolation=cv2.INTER_CUBIC)
    a = np.clip(big[:, CROP_X:CROP_X + FIELD[0]] / 255, 0, 1)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    green = np.clip((g - np.maximum(r, b)) / np.maximum(g, 1e-3) * 8, 0, 1)[..., None]
    v = a.max(-1)
    sat = np.clip((v - a.min(-1)) / np.maximum(v, 1e-3), 0, 1) * 1.05
    tone = np.array(colorsys.hsv_to_rgb(GOLD_HUE, 1, 1), np.float32)
    gold = v[..., None] * 1.22 * (1 - sat[..., None] * (1 - tone))
    save(Image.fromarray((np.clip(a * (1 - green) + gold * green, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB"),
         ART / "journal-bg.png")


def druki():
    w, h = SHEET
    for n in (1, 2):
        save(fs.torn(fs.paper(w, h, 4100 + n * 37), 40 + n), UI / f"sheet_{n}.png")
    for n in (1, 2, 3):
        save(st.edged(st.bare(*CARD, 4300 + n * 41), 4400 + n * 13, 1.4), UI / f"card_{n}.png")


def stats():
    """Słupki od najniższego do najwyższego na podstawie; najwyższy – zwycięzca – krwisty."""
    g = mp.Ink(64, 64, mp.K84)
    g.rect(6, 54, 52, 6, "flesh")
    g.rect(6, 58, 52, 2, "flesh-dark")
    for x, y, tok, side in ((10, 36, "bone-shade", "flesh"), (24.5, 23, "bone-shade", "flesh"), (39, 7, "alarm", "scab")):
        g.rect(x, y, 12, 53 - y, tok)
        g.rect(x + 8.5, y, 3.5, 53 - y, side)
        g.rect(x, y, 12, 2.4, "bone" if tok != "alarm" else "bone-shade")
    return mp.shaded(g.im, 61)


def creatures():
    """Łeb demona: rogi, brwi, świecące oczy, kły."""
    g = mp.Ink(64, 64, mp.K84)
    for s in (1, -1):
        f = lambda p, s=s: [(x if s > 0 else 64 - x, y) for x, y in p]
        g.poly(f([(20, 27), (11, 23), (5.5, 14), (7, 3), (12, 10), (17, 15), (26, 19)]), "bone-shade")
        g.poly(f([(20, 27), (11, 23), (7.5, 17), (15, 20), (25, 23)]), "flesh-dark")
        g.poly(f([(15, 34), (4, 29), (9, 41), (16, 43)]), "scab")
    head = g.poly([(17, 24), (25, 18), (39, 18), (47, 24), (50, 35), (46, 47), (38, 58), (32, 61), (26, 58), (18, 47),
                   (14, 35)], "alarm")
    g.poly([(47, 24), (50, 35), (46, 47), (38, 58), (32, 61), (41, 46), (43, 32)], "scab", head)
    for s in (1, -1):
        f = lambda p, s=s: [(x if s > 0 else 64 - x, y) for x, y in p]
        g.poly(f([(17, 28), (30, 35), (29, 41), (21, 39)]), "void")
        g.poly(f([(21, 33.4), (28.5, 36.6), (27.5, 39), (23, 37.6)]), "bone")
    g.poly([(30, 42), (34, 42), (35, 46), (32, 47.5), (29, 46)], "void")
    g.poly([(22, 48), (32, 51), (42, 48), (37, 56), (27, 56)], "void")
    for x in (25, 36.4):
        g.poly([(x, 49), (x + 3.4, 50), (x + 1.8, 55)], "bone")
    return mp.shaded(g.im, 67)


def glify():
    for name, fn in (("stats", stats), ("creatures", creatures)):
        save(fn(), ART / f"glyph_{name}.png")


if __name__ == "__main__":
    for what in sys.argv[1:] or ("tlo", "druki", "glify"):
        {"tlo": tlo, "druki": druki, "glify": glify}[what]()
