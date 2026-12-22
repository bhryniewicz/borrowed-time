#!/usr/bin/env python3
"""Kłódka ekranu wyboru poziomu: zamknięty Krąg i zablokowany poziom (21.12.2026, ROBOCZE – placeholder).

Ten sam styl i ten sam kod cieniowania co glify
postaci (gen_char_stone_glyphs.py): pixel art 28 px ×3, obrys `ink`, światło z lewej-góry, tylko tokeny palety.

Wyjście (assets/ui/level_select/, alfa 0/255):
  glyph_level_locked.png 84×84,
  glyph_level_open.png   84×96 – ta sama kłódka otwarta: pałąk wyżej o LIFT, prawe ramię wisi poza korpusem.
Użycie: python3 art/v3/gen_level_glyphs.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from PIL import Image  # noqa: E402

import gen_char_stone_glyphs as G  # noqa: E402

OUT = G.ROOT / "assets/ui/level_select"
PX = 3  # piksel rysunku
LIFT = 4  # o tyle pikseli rysunku wyskakuje pałąk
BODY = 11  # pierwszy wiersz korpusu
LEFT = (7, 12)  # kolumny lewego ramienia pałąka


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


def opened(lock: Image.Image) -> Image.Image:
    """Otwarta z gotowej zamkniętej: pałąk zostaje u góry, korpus schodzi o LIFT, lewe ramię się wydłuża."""
    w, h = lock.size
    out = Image.new("RGBA", (w, h + LIFT * PX), (0, 0, 0, 0))
    out.paste(lock.crop((0, 0, w, BODY * PX)))
    out.paste(lock.crop((0, BODY * PX, w, h)), (0, (BODY + LIFT) * PX))
    x0, x1 = LEFT[0] * PX, LEFT[1] * PX
    leg = lock.crop((x0, 9 * PX, x1, 10 * PX))
    for row in range(BODY, BODY + LIFT):
        out.paste(leg, (x0, row * PX))
    ink = lock.getpixel((x0, 9 * PX))
    out.paste(ink, (x1, BODY * PX, w, (BODY + 1) * PX))  # domknięcie prawego ramienia
    out.paste((0, 0, 0, 0), (x1, BODY * PX, 16 * PX, (BODY + 1) * PX))
    out.paste((0, 0, 0, 0), (21 * PX, BODY * PX, w, (BODY + 1) * PX))
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    lock = G.shade(padlock(), 2003)
    lock.save(OUT / "glyph_level_locked.png")
    opened(lock).save(OUT / "glyph_level_open.png")
    print("glyph level locked")


if __name__ == "__main__":
    main()
