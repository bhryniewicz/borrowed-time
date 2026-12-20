#!/usr/bin/env python3
"""Ikona menu w prawym górnym rogu prawego panelu – „hamburger” (19.12.2026, autor: „zamiast klepsydry normalne
3 kreski”). Pixel art UI (Nearest, skala 1, alfa 0/255, tylko tokeny palety), ten sam styl co dotychczasowa ikona:
okrągła żelazna ramka z czterema nitami (światło z lewej-góry), w środku trzy poziome kreski z cieniem 1 px.

Taśma 3 klatek 44×44 (na ekranie 44×44, bez skalowania):
  0 – spoczynek: kreski `bone-shade`, wnętrze `void-deep`
  1 – najechanie: kreski `bone`, wnętrze `void-2`, wewnętrzna obwódka `scab`
  2 – wciśnięta / menu otwarte: zawartość niżej o 1 px, kreski `bone`, obwódka `blood`, wnętrze `scab-deep`

  assets/ui/menu/hud_menu_button.png  – 132×44 (id hud_menu_button, frames 3)

Użycie: python3 art/v3/gen_hud_menu_icon.py
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets/ui/menu/hud_menu_button.png")
N = 44


def tokens():
    t = json.load(open(os.path.join(ROOT, "assets/palette/tokens.json")))
    out = {}
    for x in t["color"]["tokens"]:
        v = x["value"]
        if v.startswith("#"):
            out[x["name"]] = tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    return out


P = tokens()


def frame(state):
    im = np.zeros((N, N, 4), np.uint8)
    yy, xx = np.mgrid[0:N, 0:N]
    c = (N - 1) / 2.0
    dx, dy = xx - c, yy - c
    d = np.hypot(dx, dy)
    lit = (dx + dy) < 0  # lewa-góra oświetlona
    inner = {0: "void-deep", 1: "void-2", 2: "scab-deep"}[state]
    rim = {0: "iron-shadow", 1: "scab", 2: "blood"}[state]

    im[d <= 21.2] = P["void"]                                  # obrys zewnętrzny
    ring = (d <= 20.6) & (d > 17.0)
    im[ring & lit] = P["ash-light"]                            # żelazo w świetle
    im[ring & ~lit] = P["panel"]                               # żelazo w cieniu
    im[(d <= 20.6) & (d > 19.6) & ~lit] = P["iron-shadow"]     # dolna krawędź ramy
    im[(d <= 17.0) & (d > 16.0)] = P["void"]                   # obrys wnętrza
    im[(d <= 16.0) & (d > 15.0)] = P[rim]                      # wewnętrzna obwódka
    im[d <= 15.0] = P[inner]

    # cztery nity na ramie (2×2 + cień)
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        rx = int(round(c + sx * 13.1))
        ry = int(round(c + sy * 13.1))
        im[ry:ry + 2, rx:rx + 2] = P["bone-shade"]
        im[ry + 1, rx + 1] = P["flesh-dark"]

    # trzy kreski: 20×3, odstęp 4 (razem 17 px), cień 1 px `void` pod spodem i z prawej
    bar = "bone-shade" if state == 0 else "bone"
    w, h, gap = 20, 3, 4
    x0 = (N - w) // 2
    y0 = (N - (3 * h + 2 * gap)) // 2 + (1 if state == 2 else 0)
    for i in range(3):
        y = y0 + i * (h + gap)
        im[y + 1:y + h + 1, x0 + 1:x0 + w + 1] = P["void"]
        im[y:y + h, x0:x0 + w] = P[bar]
        im[y, x0:x0 + w] = P["bone"] if state else P["bone-shade"]
        im[y + h - 1, x0:x0 + w] = P["flesh"] if state == 0 else P["bone-shade"]
    return im


def main():
    strip = np.concatenate([frame(s) for s in range(3)], axis=1)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(strip, "RGBA").save(OUT)
    print("hud_menu_button", strip.shape[1], strip.shape[0])


if __name__ == "__main__":
    main()
