#!/usr/bin/env python3
"""Drobne grafiki walki pętli piętra (25.12.2026, ROBOCZE):
* `assets/ui/side_panel/battle/stake.png` – kamienna płytka stawki kręcenia (BattleStakes), klatki: zwykła, wskazana,
  wybrana (rozżarzona); 35×13 komórek po 3 px, światło z góry.
Ikona naprawy (`icon_repair`): art/v3/three/ikona_naprawy/.
Tylko tokeny palety. Użycie (z katalogu repo): python3 art/v3/gen_battle_hud.py ; potem godot --headless --import"""
import random

from PIL import Image

import gen_symbols_pixel as gs

W, H, PX = 35, 13, 3


def col(tok: str) -> tuple:
    return gs.rgb(gs.TOK[tok]) + (255,)


def plate(kind: str) -> Image.Image:
    rnd = random.Random(7)
    face, worn, top, rim, low = {
        "off": ("wall-seam", "void-2", "ash-light", "panel", "iron-shadow"),
        "hot": ("panel", "wall-seam", "flesh-dark", "ash-light", "iron-shadow"),
        "on": ("scab-dark", "scab-deep", "alarm", "blood", "scab"),
    }[kind]
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            edge = min(x, W - 1 - x, y, H - 1 - y)
            corner = min(x, W - 1 - x) + min(y, H - 1 - y)
            if corner < 1:
                continue
            t = "void" if edge == 0 or corner < 2 else None
            if t is None and (edge == 1 or corner == 2):
                t = top if y <= 1 else (low if y >= H - 2 else rim)
                if kind != "on" and rnd.random() < 0.12:  # wyszczerbienia
                    t = low
            if t is None:
                t = worn if rnd.random() < 0.13 else face
            im.putpixel((x, y), col(t))
    return im


sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
for i, k in enumerate(("off", "hot", "on")):
    sheet.paste(plate(k), (W * i, 0))
sheet.resize((W * 3 * PX, H * PX), Image.NEAREST).save("assets/ui/side_panel/battle/stake.png")
