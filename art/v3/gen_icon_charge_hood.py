#!/usr/bin/env python3
"""Ikona ładunku mocy klasy: czarny kaptur z pustką (jeden dla wszystkich klas), piksele, tylko tokeny palety.

Użycie: python3 art/v3/gen_icon_charge_hood.py && godot --headless --import
assets/ui/form/icon_charge_hood.png, 20×22 px, pokazywana w skali całkowitej (karta ×2).
"""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
# o obrys, h światło z lewej-góry, c tkanina, d cień, r rąbek, V pustka
HOOD = """
.........oo.........
........ohho........
.......ohccdo.......
......ohcccddo......
.....ohcccccddo.....
....ohcccrrccddo....
...ohcccrVVrccddo...
...ohccrVVVVrcddo...
..ohccrVVVVVVrcddo..
..ohcrVVVVVVVVrcdo..
..ohcrVVVVVVVVrcdo..
..ohcrVVVVVVVVrcdo..
..ohcrVVVVVVVVrcdo..
..ohccrVVVVVVrcddo..
...ohcrVVVVVVrcdo...
...oodcrVVVVrcdoo...
..ohcoodrrrrdoocdo..
.ohccccoooooocccddo.
.ohccdcccccccchhddo.
ohccdcccccchhhccdcdo
ohcdccchhhhccccccddo
oooooooooooooooooooo
"""
CLOTH = {"o": "void-deep", "h": "ash-light", "c": "void-2", "d": "void", "r": "ash-light", "V": "ink"}


def main():
    tok = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
    rgb = lambda n: tuple(int(tok[n][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    im = Image.new("RGBA", (20, 22))
    for y, row in enumerate(HOOD.split()):
        assert len(row) == 20, y
        for x, ch in enumerate(row):
            if ch != ".":
                im.putpixel((x, y), rgb(CLOTH[ch]))
    im.save(ROOT / "assets/ui/form/icon_charge_hood.png", optimize=True)


if __name__ == "__main__":
    main()
