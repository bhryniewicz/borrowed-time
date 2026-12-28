#!/usr/bin/env python3
"""Grafiki DZIENNIKA (zakładka prawego panelu, 28.12.2026; scripts/ui/journal/) – ROBOCZE (`placeholder`).

  assets/sprites/v3/journal/journal-bg.png  1401×1080 tło: kancelaria autora z menu (src/menu_biuro_autor.webp, ta sama
                                            malowana seria co Maszyny i Alembik) w kadrze na pisarzy; zieleń okien
                                            przechodzi w stare złoto – barwę Dziennika
  assets/ui/journal/sheet_{1,2}.png         600×716 arkusz statystyk (papier i pasek firmy, blade linijki)
  assets/ui/journal/card_{1,2,3}.png        140×232 kartoteka stwora (na zdjęcie, nazwę i liczbę zabitych)
  assets/sprites/v3/journal/glyph_{stats,creatures}.png  84×84 ikony kategorii w stylu glifów Maszyn
                                            (stats – „glify”, creatures – „diablik”)
Uruchom: python3 art/v3/gen_journal.py [tlo druki glify diablik]
"""
import colorsys
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import firm_sheet as fs
import gen_icons_painted as ip
import gen_machine_permits as mp
import gen_share_track as st

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
UI, ART = ROOT / "assets/ui/journal", ROOT / "assets/sprites/v3/journal"
FIELD = (1401, 1080)
CROP_X = 84  # lewa krawędź kadru w skali 1080 px: pisarz z kartą na osi pola
GOLD_HUE = 0.105  # barwa `gold`
SHEET, CARD = (600, 716), (140, 232)  # = StatsSheet.SIZE, CreatureCard.SIZE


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
    """Cały diablik (29.12.2026): podmalówka three.js (three/icons_painted/journal.js) → pędzel i tony jak na malowanych
    ikonach → materiał i ziarno glifów Maszyn, jak STATYSTYKI. Wymaga THREE_DIR (patrz gen_icons_painted.py)."""
    ip.RAMPS["red_matt"] = ip.RAMPS["red"][:-1]  # bez białych blików
    with tempfile.TemporaryDirectory() as raw:
        subprocess.run(["node", str(ip.SRC / "render.mjs"), "journal", raw, "creatures"], check=True,
                       env={**os.environ, "THREE_DIR": ip.three_dir()})
        im = ip.finish(Path(raw), {"icon": "creatures", "canvas": [84, 84], "box": [82, 82], "ink": 0.9,
                                   "ramps": {"dark": "ink", "red": "red_matt"}})
    a = np.asarray(im).copy()
    void, deep = ((a[..., :3] == ip.TOK[t]).all(-1) for t in ("void", "scab-deep"))
    a[deep, :3] = ip.TOK["scab-dark"]
    bare = cv2.dilate((a[..., 3] == 0).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    a[bare & void] = 0  # obrys dokłada `shaded`
    return mp.shaded(Image.fromarray(a, "RGBA"), 67, 1.2)


def glify():
    save(stats(), ART / "glyph_stats.png")


def diablik():
    save(creatures(), ART / "glyph_creatures.png")


if __name__ == "__main__":
    for what in sys.argv[1:] or ("tlo", "druki", "glify", "diablik"):
        {"tlo": tlo, "druki": druki, "glify": glify, "diablik": diablik}[what]()
