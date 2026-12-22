#!/usr/bin/env python3
"""Druczek opisu towaru w sklepie (autor 23.12.2026: zamiast papirusu mały dokument firmowy – pasek, nazwa, opis).
ROBOCZE, proceduralnie. Papier, perforacja i czerwień nadruku jak w drukach UNDEVIL INC. (gen_work_form.py);
bez pieczątki, pól i podpisu. Papier = ilustracja (filtr liniowy), teksty rysuje gra (ShopItemNote).

Wynik: assets/ui/shop/shop_note_wide.png (620×198, 3 linijki opisu – pod kamieniem towaru),
       assets/ui/shop/shop_note_tall.png (430×254, 5 linijek – stałe miejsce na ścianie).
Geometria (linijka 28 px, pasek, marginesy) = stałe w scripts/ui/shop_item_note.gd.

Uruchom: python3 art/v3/gen_shop_note.py
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/v3/makiety"))
import papirus_c_formularz as pc  # noqa: E402
import papirus_wspolne as pw  # noqa: E402

OUT = ROOT / "assets/ui/shop"
ROW = 28
HEAD = 92  # od góry pliku do pierwszej linijki opisu
FOOT = 22
EDGE = 6  # rąbek perforacji
X0, X1 = 24, 20  # marginesy nadruku
BAR = (20, 47)
NAME_RULE = 82  # podwójna kreska pod nazwą


def note(w, rows, seed):
    h = HEAD + rows * ROW + FOOT
    rgb = pw.paper_rgb(h, w, h, seed, **pc.PAPER, stain_k=0.5, fib_k=0.55, blot=(34.0, 40.0))
    m = pw.mask_from_edges(h, w, pw.edge_profile(h, h, seed + 1, 0.8, 0.4) + 3,
                           pw.edge_profile(h, h, seed + 2, 0.8, 0.4) + 3)
    x, yy = np.arange(w), np.arange(h)[:, None] + 0.5
    rng = np.random.default_rng(seed + 3)
    top = EDGE + 1.2 * np.abs(np.sin(x * math.pi / 12)) + rng.random(w) * 1.2
    bot = h - EDGE - 1.2 * np.abs(np.sin(x * math.pi / 12 + 1)) - rng.random(w) * 1.2
    m *= np.clip(yy - top[None, :], 0, 1) * np.clip(bot[None, :] - yy, 0, 1)
    for hy in (EDGE + 1, h - EDGE - 1):
        for hx in range(6, w, 12):
            m *= np.clip(np.hypot(x[None, :] - hx, yy - hy) - 3.2, 0, 1)
    rgb = pw.edge_darken(rgb, m, (170, 140, 128), 22.0, 0.22)
    rgb = pw.edge_darken(rgb, m, (120, 92, 84), 2.0, 0.4, rim=0.45, rim_col=(110, 84, 78))
    img = pw.to_rgba(rgb, m)
    ink = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ink)
    x0, x1 = X0, w - X1
    d.rectangle([x0, BAR[0], x1, BAR[1]], fill=pc.PRINT + (235,))
    d.rectangle([x0, NAME_RULE, x1, NAME_RULE + 1], fill=pc.PRINT + (210,))
    d.rectangle([x0, NAME_RULE + 4, x1, NAME_RULE + 4], fill=pc.PRINT + (150,))
    for i in range(1, rows + 1):
        d.line([(x0, HEAD + i * ROW - 3), (x1, HEAD + i * ROW - 3)], fill=pc.RULE + (120,), width=1)
    a = np.asarray(ink.getchannel("A")).astype(float)
    ink.putalpha(Image.fromarray((a * (0.72 + 0.4 * pw.pnoise(h, w, 0.8, seed + 7))).clip(0, 255).astype(np.uint8)))
    img.alpha_composite(ink)
    return img


if __name__ == "__main__":
    note(620, 3, 231).save(OUT / "shop_note_wide.png", optimize=True)
    note(430, 5, 247).save(OUT / "shop_note_tall.png", optimize=True)
