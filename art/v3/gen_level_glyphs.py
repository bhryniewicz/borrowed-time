#!/usr/bin/env python3
"""Glify poziomów trudności na kamieniach ekranu wyboru poziomu (21.12.2026, ROBOCZE – placeholder).

1 / 2 / 3 czaszki (poziom 1…3) i kłódka (poziom zablokowany). Ten sam styl i ten sam kod cieniowania co glify
postaci (gen_char_stone_glyphs.py): pixel art 28 px ×3, obrys `ink`, światło z lewej-góry, tylko tokeny palety.

Wyjście: assets/ui/level_select/glyph_level_<1|2|3|locked>.png (84×84, alfa 0/255).
Użycie: python3 art/v3/gen_level_glyphs.py
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_char_stone_glyphs as G  # noqa: E402

OUT = G.ROOT / "assets/ui/level_select"


def skull_into(d, d_hole, cx: float, cy: float, k: float) -> None:
    """Czaszka o środku (cx, cy) i skali k (1 = cała tablica 240)."""
    def sc(x0, y0, x1, y1):
        return (cx + (x0 - 120) * k, cy + (y0 - 120) * k, cx + (x1 - 120) * k, cy + (y1 - 120) * k)
    d.ellipse(sc(36, 20, 204, 176), fill=255)
    d.rectangle(sc(76, 140, 164, 214), fill=255)
    for ex in (62, 130):
        d_hole.ellipse(sc(ex, 88, ex + 48, 140), fill=255)
    d_hole.polygon([(cx, cy + 22 * k), (cx - 12 * k, cy + 48 * k), (cx + 12 * k, cy + 48 * k)], fill=255)
    for tx in (102, 130):
        d_hole.rectangle(sc(tx, 182, tx + 8, 214), fill=255)


def skulls(n: int) -> list:
    im, d = G.canvas()
    hole, dh = G.canvas()
    spots = {1: [(120, 120, 0.92)], 2: [(70, 128, 0.5), (170, 128, 0.5)],
             3: [(120, 64, 0.46), (66, 170, 0.46), (174, 170, 0.46)]}[n]
    for cx, cy, k in spots:
        skull_into(d, dh, cx, cy, k)
    return [(G.sample(im) & ~G.sample(hole), "bone")]


def padlock() -> list:
    shackle, d = G.canvas()
    d.arc((66, 16, 174, 132), 180, 360, fill=255, width=26)
    d.rectangle((66, 72, 92, 112), fill=255)
    d.rectangle((148, 72, 174, 112), fill=255)
    body, db = G.canvas()
    db.rectangle((40, 104, 200, 226), fill=255)
    hole, dh = G.canvas()
    dh.ellipse((104, 134, 136, 166), fill=255)
    dh.rectangle((112, 156, 128, 196), fill=255)
    b = G.sample(body)
    return [(G.sample(shackle) & ~b, "steel"), (b & ~G.sample(hole), "iron")]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for k, (gid, layers) in enumerate((("1", skulls(1)), ("2", skulls(2)), ("3", skulls(3)),
                                       ("locked", padlock()))):
        assert any(np.any(m) for m, _ in layers)
        G.shade(layers, 2000 + k).save(OUT / f"glyph_level_{gid}.png")
        print("glyph level", gid)


if __name__ == "__main__":
    main()
