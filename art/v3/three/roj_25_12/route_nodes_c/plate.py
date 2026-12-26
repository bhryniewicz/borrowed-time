#!/usr/bin/env python3
"""python3 plate.py – z gotowych PNG kompletu: tabliczka piętra bez symbolu i lampki oraz pieczątka „zaliczone”."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
WIDTH = 432  # px pliku (×2)
EDGE = 40  # brzeg z narożnikiem
STRIP = (36, 54)  # kolumny belki bez lampki
INNER = (46, 134)  # rzędy szyby
GLASS = (41, 41, 46)


def plate():
    src = np.array(Image.open(OUT / "route_nodes_c_battle_locked.png").convert("RGBA"))
    out = np.zeros((src.shape[0], WIDTH, 4), np.uint8)
    out[:, :EDGE], out[:, -EDGE:] = src[:, :EDGE], src[:, -EDGE:]
    strip = src[:, STRIP[0]:STRIP[1]]
    strip = np.concatenate([strip, strip[:, ::-1]], 1)
    mid = WIDTH - 2 * EDGE
    out[:, EDGE:-EDGE] = np.tile(strip, (1, mid // strip.shape[1] + 1, 1))[:, :mid]
    y0, y1 = INNER
    grad = np.linspace(.62, 1.0, y1 - y0)[:, None, None] * np.array(GLASS)
    out[y0:y1, EDGE - 8:-(EDGE - 8), :3] = grad.astype(np.uint8)
    Image.fromarray(out).save(OUT / "route_nodes_c_plate.png")


def check():
    k = 8
    im = Image.new("RGBA", (48 * k, 48 * k))
    d = ImageDraw.Draw(im)
    d.ellipse([3 * k, 3 * k, 45 * k, 45 * k], fill=TOK["void-deep"])
    d.ellipse([7 * k, 7 * k, 41 * k, 41 * k], fill=TOK["grace-dark"])
    d.ellipse([10 * k, 8 * k, 38 * k, 34 * k], fill=TOK["grace"])
    pts = [(15, 24), (22, 31), (34, 16)]
    for w, c in ((11, TOK["void-deep"]), (6, TOK["bone"])):
        d.line([(x * k, y * k) for x, y in pts], fill=c, width=w * k, joint="curve")
        for x, y in pts:
            d.ellipse([(x - w / 2) * k, (y - w / 2) * k, (x + w / 2) * k, (y + w / 2) * k], fill=c)
    im.resize((48, 48), Image.LANCZOS).save(OUT / "route_nodes_c_check.png")


plate()
check()
