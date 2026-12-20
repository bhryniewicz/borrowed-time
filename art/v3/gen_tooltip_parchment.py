#!/usr/bin/env python3
"""Szeroki, niski papirus opisu towaru u dołu sklepu (20.12.2026, autor: „tooltip na dole ekranu, na takim ala
papirusie, ale szeroki, nie wysoki”). Wariant poziomy papirusu menu pauzy (gen_pause_parchment.py): ten sam
czysty pergamin `bone` (brzegi 2 px `bone-shade`, dither w 3. px), postrzępiony GÓRNY i DOLNY brzeg z obrysem void,
drążki PIONOWE scab/blood po lewej i prawej z gałkami-czaszkami bone na końcach, narożniki ramki treści scab.
Tylko tokeny palety, alfa 0/255.

  assets/ui/menu/tooltip_parchment.png – 128×64 natywnie (id tooltip_parchment), na ekranie ×2 jako NinePatch:
  marginesy patch 22 (lewy/prawy – drążki + narożniki) i 16 (góra/dół); środek rozciągany.

Użycie: python3 art/v3/gen_tooltip_parchment.py
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets/ui/menu/tooltip_parchment.png")
W, H = 128, 64


def tokens():
    t = json.load(open(os.path.join(ROOT, "assets/palette/tokens.json")))
    return {x["name"]: tuple(int(x["value"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
            for x in t["color"]["tokens"] if x["value"].startswith("#") and len(x["value"]) == 7}


P = tokens()
rng = np.random.default_rng(23)


def main():
    im = np.zeros((H, W, 4), np.uint8)
    yy, xx = np.mgrid[0:H, 0:W]
    lft, rgt = 9, W - 10  # wewnętrzne krawędzie drążków
    # postrzępiony górny i dolny brzeg: odchylenie 0–2 px, zmienne co kilka kolumn
    jt = np.repeat(rng.integers(0, 3, W // 3 + 1), 3)[:W]
    jb = np.repeat(rng.integers(0, 3, W // 3 + 1), 3)[:W]
    top = 4 + jt
    bot = H - 5 - jb
    body = (xx >= lft) & (xx <= rgt) & (yy >= top[None, :]) & (yy <= bot[None, :])
    im[body] = P["bone"]
    edge = np.minimum(np.minimum(yy - top[None, :], bot[None, :] - yy), np.minimum(xx - lft, rgt - xx))
    checker = ((xx + yy) % 2 == 0)
    im[body & (edge <= 1)] = P["bone-shade"]
    im[body & (edge == 2) & checker] = P["bone-shade"]
    specks = body & (edge >= 3) & (edge < 6) & (rng.random((H, W)) < 0.03)
    im[specks] = P["bone-shade"]
    for x in range(lft, rgt + 1):  # obrys góry/dołu
        im[top[x] - 1, x] = P["void"]
        im[bot[x] + 1, x] = P["void"]
        im[top[x], x] = P["flesh-dark"]
        im[bot[x], x] = P["flesh-dark"]
    im[:, lft][body[:, lft]] = P["flesh-dark"]
    im[:, rgt][body[:, rgt]] = P["flesh-dark"]

    # narożniki ramki treści (scab, ramiona 6 px)
    ins_x, ins_y, arm = 14, 9, 6
    for cx, cy, sx, sy in ((ins_x, ins_y, 1, 1), (W - 1 - ins_x, ins_y, -1, 1), (ins_x, H - 1 - ins_y, 1, -1),
                           (W - 1 - ins_x, H - 1 - ins_y, -1, -1)):
        for i in range(arm):
            im[cy, cx + sx * i] = P["scab"]
            im[cy + sy * i, cx] = P["scab"]

    # drążki pionowe: 7 px szerokości (światło z lewej): void / scab / blood / scab / scab-dark / scab-deep / void
    def rod(x0):
        y0, y1 = 6, H - 6
        for i, c in enumerate(("void", "scab", "blood", "scab", "scab-dark", "scab-deep", "void")):
            im[y0:y1, x0 + i] = P[c]
        for cy in (5, H - 6):  # gałki-czaszki 9×9 (pionowo – twarz prosto)
            cx = x0 + 3
            for dy in range(-4, 5):
                for dx in range(-4, 5):
                    d = dx * dx + dy * dy
                    if 0 <= cy + dy < H and d <= 18:
                        im[cy + dy, cx + dx] = P["void"]
                    if 0 <= cy + dy < H and d <= 10:
                        im[cy + dy, cx + dx] = P["bone-shade"] if dx + dy > 0 else P["bone"]
            im[cy, cx - 2:cx] = P["void"]
            im[cy, cx + 1:cx + 3] = P["void"]
            im[cy + 2, cx - 1:cx + 2] = P["flesh-dark"]

    rod(2)
    rod(W - 9)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(im, "RGBA").save(OUT)
    Image.fromarray(im, "RGBA").resize((W * 4, H * 4), Image.NEAREST).save(
        os.path.join(ROOT, "art/previews/tooltip_parchment.png"))
    print("tooltip_parchment", W, H)


if __name__ == "__main__":
    main()
