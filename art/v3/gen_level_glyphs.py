#!/usr/bin/env python3
"""Kłódka ekranu wyboru poziomu: zamknięty Krąg i zablokowany poziom (21.12.2026, ROBOCZE – placeholder).

Ten sam styl i ten sam kod cieniowania co glify
postaci (gen_char_stone_glyphs.py): pixel art 28 px ×3, obrys `ink`, światło z lewej-góry, tylko tokeny palety.

Wyjście: assets/ui/level_select/glyph_level_locked.png (84×84, alfa 0/255).
Użycie: python3 art/v3/gen_level_glyphs.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_char_stone_glyphs as G  # noqa: E402

OUT = G.ROOT / "assets/ui/level_select"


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
    G.shade(padlock(), 2003).save(OUT / "glyph_level_locked.png")
    print("glyph level locked")


if __name__ == "__main__":
    main()
