#!/usr/bin/env python3
"""python3 plate.py – pieczątka „zaliczone”."""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}


def check():
    k = 8
    im = Image.new("RGBA", (48 * k, 48 * k))
    d = ImageDraw.Draw(im)
    d.ellipse([1 * k, 1 * k, 47 * k, 47 * k], fill=TOK["void-deep"])
    d.ellipse([4 * k, 4 * k, 44 * k, 44 * k], fill=TOK["grace"])
    d.ellipse([7 * k, 7 * k, 41 * k, 41 * k], fill=TOK["void"])
    d.ellipse([8 * k, 8 * k, 40 * k, 40 * k], fill=TOK["grace-dark"])
    pts = [(13, 24), (21, 33), (37, 13)]                                  # ptaszek szerszy niż środek pieczątki
    for w, c in ((13, TOK["void-deep"]), (7.4, TOK["bone"])):
        d.line([(x * k, y * k) for x, y in pts], fill=c, width=int(w * k), joint="curve")
        for x, y in pts:
            d.ellipse([(x - w / 2) * k, (y - w / 2) * k, (x + w / 2) * k, (y + w / 2) * k], fill=c)
    im.resize((48, 48), Image.LANCZOS).save(OUT / "route_nodes_c_check.png")


check()
