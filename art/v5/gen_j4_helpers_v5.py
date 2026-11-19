#!/usr/bin/env python3
"""Karta HELPERS prawego panelu Piwnicy (J4) z pomocników v5 (paczka autora `borrowed-time-pomocnicy-v5`, 19.11.2026).

Kompozycja jak dotychczasowa `j4_cat_helpers` (gen_j4p.py): Kat po lewej, Spowiednik po prawej, popiersia (od czubka
kaptura do pasa), ciemne tło karty. Źródło: `assets/sprites/v3/helpers/hd/helper-{executioner,confessor}-hd(-reduced).png`
(403×738 / 366×738 – grafiki autora, tu tylko zmniejszone i złożone; poza kartą nie są modyfikowane).
Wynik: `assets/sprites/v3/j4/j4_cat_helpers.png` i `_reduced.png` 276×234 (display_scale 0.5 → 138×117 na ekranie,
filtr liniowy – zmniejszenie niecałkowite). Chrome karty (ramka, nazwa, linia stanu) rysuje CategoryCard.

Użycie: python3 art/v5/gen_j4_helpers_v5.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HD = os.path.join(ROOT, "assets/sprites/v3/helpers/hd")
OUT = os.path.join(ROOT, "assets/sprites/v3/j4")

W, H = 276, 234
BG = (20, 19, 23, 255)  # tło kart J4 (jak w pozostałych j4_cat_*)
CROP_H = 430  # popiersie: wiersze 0..CROP_H obrazu HD (kaptur → pas / księga)
SCALE = 234 / CROP_H * 0.98
# (plik, x lewej krawędzi na karcie, y górnej krawędzi) – Spowiednik rysowany pierwszy, Kat na wierzchu
PLACE = {
    "confessor": (118, 6),
    "executioner": (-26, 2),
}


def figure(name: str, reduced: bool) -> Image.Image:
    suf = "-reduced" if reduced and name == "executioner" else ""
    im = Image.open(os.path.join(HD, f"helper-{name}-hd{suf}.png")).convert("RGBA")
    im = im.crop((0, 0, im.width, CROP_H))
    return im.resize((round(im.width * SCALE), round(CROP_H * SCALE)), Image.LANCZOS)


def card(reduced: bool) -> Image.Image:
    out = Image.new("RGBA", (W, H), BG)
    for name in ("confessor", "executioner"):
        x, y = PLACE[name]
        out.alpha_composite(figure(name, reduced), (max(0, x), y), (max(0, -x), 0))
    return out


def main() -> None:
    for reduced in (False, True):
        path = os.path.join(OUT, "j4_cat_helpers%s.png" % ("_reduced" if reduced else ""))
        card(reduced).save(path)
        print("zapisano", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
