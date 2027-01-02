#!/usr/bin/env python3
"""Ilustracje Utylizatora i Czyściciela od autora (01.01.2027) → ekrany `char_screen_butcher` / `char_screen_penitent`.

    python3 art/v3/char_screen_autor3.py [katalog_wyjściowy]

Wejście (bez zmian): art/v3/postacie_zrodla/. Kadr 16:9 dobrany tak, żeby wylot lufy i detektor w dłoni
trafiły w te same miejsca co na poprzednich ilustracjach – taśmy przejść `char_enter_3d_*` i gaz w spoczynku
(CharEnterFx.GAS) zostają bez zmian. Barwa tylko globalnie, w Lab: krzywa jasności, chłodny fiolet w cieniach, zieleń
do ektoplazmy gry (w Utylizatorze przygaszona – autor 2.01.2027: „mocno nasycone”), a w Utylizatorze czerwień tła →
bordo i fiolet (maska po odcieniu i nasyceniu; żar w oknach i zbiorniku zostaje czerwony). Kształtów nie ruszamy."""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/postacie_zrodla"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/sprites/characters/screen"
W, H = 1920, 1080

# crop: lewy, górny róg i szerokość w pikselach oryginału; curve: L wejścia → L wyjścia
# shadow: dodatek (a, b) w cieniu, niknie do L 30; green: obrót odcienia (°), nasycenie ×, jasność ×
# red: odcień docelowy (°), siła obrotu, nasycenie ×, jasność × (tło; żar powyżej C 43–62 zostaje)
CFG = {
    "butcher": {
        "src": "char_screen_butcher_autor3.png", "crop": (90, 90, 1512),
        "curve": ((0, 4.5, 11.3, 21.5, 40, 71, 100), (0, 6.3, 12.3, 21.5, 37, 62, 90)),
        "shadow": (0.0, -1.2), "green": (6, 0.62, 0.87), "red": (346, 0.9, 0.54, 0.95)},
    "penitent": {
        "src": "char_screen_penitent_autor3.png", "crop": (0, 28, 1587),
        "curve": ((0, 5, 9.3, 16.5, 26.2, 44, 70, 100), (0, 6.5, 11.3, 20, 31, 50, 74, 100)),
        "shadow": (2.2, -1.8), "green": (0, 1.05, 1.0), "red": None},
}


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grade(rgb, c):
    lab = cv2.cvtColor(rgb.astype(np.float32) / 255, cv2.COLOR_RGB2LAB)
    lum, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
    chroma, hue = np.hypot(a, b), np.degrees(np.arctan2(b, a)) % 360
    lum2 = np.interp(lum, *c["curve"]).astype(np.float32)
    near = lambda h, r0, r1: 1 - ss(r0, r1, np.abs((hue - h + 180) % 360 - 180))
    turn, sat = np.zeros_like(a), np.ones_like(a)
    green = near(140, 30, 55) * ss(4, 12, chroma)
    turn += green * c["green"][0]
    sat *= 1 + green * (c["green"][1] - 1)
    lum2 *= 1 + green * (c["green"][2] - 1)
    if c["red"]:
        target, pull, s, dark = c["red"]
        red = near(20, 38, 62) * ss(3, 10, chroma)
        back = red * (1 - ss(43, 62, chroma))
        turn += back * pull * ((target - hue + 180) % 360 - 180)
        sat *= 1 + back * (s - 1)
        lum2 *= 1 + back * (dark - 1)
        fire = red - back
        lum2 += fire * (lum - lum2)  # żar bez przyciemniania – inaczej wychodzi z gamy i różowieje
    shade = (1 - ss(8, 30, lum)) * (1 - green)
    r, h = chroma * sat, np.radians(hue + turn)
    out = np.dstack([lum2, r * np.cos(h) + shade * c["shadow"][0], r * np.sin(h) + shade * c["shadow"][1]])
    return np.clip(cv2.cvtColor(out.astype(np.float32), cv2.COLOR_LAB2RGB) * 255, 0, 255)


def main():
    for who, c in CFG.items():
        x, y, w = c["crop"]
        im = Image.open(SRC / c["src"]).convert("RGB")
        im = im.resize((W, H), Image.LANCZOS, box=(x, y, x + w, y + w * 9 / 16))
        rgb = grade(np.asarray(im), c)
        rgb += np.random.default_rng(1).uniform(-0.5, 0.5, rgb.shape)  # bez pasów po krzywej na ciemnych tonach
        part = OUT / f".{who}.part"
        Image.fromarray(np.uint8(np.clip(rgb + 0.5, 0, 255))).save(part, "PNG", optimize=True)
        part.replace(OUT / f"char_screen_{who}.png")


if __name__ == "__main__":
    main()
