#!/usr/bin/env python3
"""Papirus menu pauzy (20.12.2026, autor: „menu powinno być na papirusie”). Pixel art UI w stylu papirusów wyboru
ofiar (assets/anim/reels_scrolls/scroll_*.png – tylko wzór): pergamin jednolity `bone` (brzegi 2 px `bone-shade`,
bez plam – czytelność tekstu), postrzępione boki z obrysem void, drążki scab-dark z gałkami-czaszkami bone na górze
i dole, narożniki ramki scab. Tylko tokeny palety, alfa 0/255.

  assets/ui/menu/pause_parchment.png – 264×260 natywnie (id pause_parchment), na ekranie ×2 jako NinePatch:
  marginesy patch 24 (góra/dół, drążki + narożniki) i 18 (boki); środek rozciągany (TILE_FIT).

Użycie: python3 art/v3/gen_pause_parchment.py
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets/ui/menu/pause_parchment.png")
W, H = 264, 260


def tokens():
    t = json.load(open(os.path.join(ROOT, "assets/palette/tokens.json")))
    return {x["name"]: tuple(int(x["value"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
            for x in t["color"]["tokens"] if x["value"].startswith("#")}


P = tokens()
rng = np.random.default_rng(19)


def main():
    im = np.zeros((H, W, 4), np.uint8)
    yy, xx = np.mgrid[0:H, 0:W]
    top, bot = 9, H - 10
    # postrzępione boki: odchylenie 0–2 px, zmienne co kilka wierszy
    jl = np.repeat(rng.integers(0, 3, H // 3 + 1), 3)[:H]
    jr = np.repeat(rng.integers(0, 3, H // 3 + 1), 3)[:H]
    left = 8 + jl
    right = W - 9 - jr
    body = (yy >= top) & (yy <= bot) & (xx >= left[:, None]) & (xx <= right[:, None])

    # 20.12.2026 (autor: „nie musi być brudny – tylko jasny kolor”): jednolity `bone`, przy samych brzegach 2 px
    # `bone-shade` (z ditherem w 3. px) i drobne kropki tylko w pasie 6 px przy krawędzi; środek czysty.
    im[body] = P["bone"]
    edge = np.minimum(np.minimum(xx - left[:, None], right[:, None] - xx), np.minimum(yy - top, bot - yy))
    checker = ((xx + yy) % 2 == 0)
    im[body & (edge <= 1)] = P["bone-shade"]
    im[body & (edge == 2) & checker] = P["bone-shade"]
    specks = body & (edge >= 3) & (edge < 6) & (rng.random((H, W)) < 0.03)
    im[specks] = P["bone-shade"]

    # obrys boków: void na zewnątrz krawędzi, flesh-dark w środku przy krawędzi
    for y in range(top, bot + 1):
        im[y, left[y] - 1] = P["void"]
        im[y, right[y] + 1] = P["void"]
        im[y, left[y]] = P["flesh-dark"]
        im[y, right[y]] = P["flesh-dark"]
    # cień pod drążkiem i nad dolnym
    im[top, left[top]:right[top] + 1] = P["flesh-dark"]
    im[bot, left[bot]:right[bot] + 1] = P["flesh-dark"]

    # narożniki ramki treści (scab, 1 px, ramiona 8 px), wcięte 12 px
    ins_x, ins_y, arm = 16, 16, 8
    for cx, cy, sx, sy in ((ins_x, ins_y, 1, 1), (W - 1 - ins_x, ins_y, -1, 1), (ins_x, H - 1 - ins_y, 1, -1),
                           (W - 1 - ins_x, H - 1 - ins_y, -1, -1)):
        for i in range(arm):
            im[cy, cx + sx * i] = P["scab"]
            im[cy + sy * i, cx] = P["scab"]

    # drążki: od x 3 do W-4, 5 px wysokości: void / scab-dark / scab / scab-dark / void
    def rod(y0):
        x0, x1 = 7, W - 8
        for i, c in enumerate(("void", "scab", "blood", "scab", "scab-dark", "scab-deep", "void")):
            im[y0 + i, x0:x1] = P[c]
        for cx in (5, W - 6):  # gałki-czaszki 9×9
            cy = y0 + 3
            for dy in range(-4, 5):
                for dx in range(-4, 5):
                    d = dx * dx + dy * dy
                    if d <= 18:
                        im[cy + dy, cx + dx] = P["void"]
                    if d <= 10:
                        im[cy + dy, cx + dx] = P["bone-shade"] if dx + dy > 0 else P["bone"]
            im[cy, cx - 2:cx] = P["void"]
            im[cy, cx + 1:cx + 3] = P["void"]
            im[cy + 2, cx - 1:cx + 2] = P["flesh-dark"]

    rod(2)
    rod(H - 9)
    # dwa zacieki krwi spod górnego drążka (lewy róg)
    for x, ln in ((14, 9), (17, 5)):
        im[10:10 + ln, x] = P["blood"]
        im[10 + ln, x] = P["scab"]

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(im, "RGBA").save(OUT)
    print("pause_parchment", W, H)


if __name__ == "__main__":
    main()
