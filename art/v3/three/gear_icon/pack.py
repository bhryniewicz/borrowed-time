#!/usr/bin/env python3
"""Ikona „Wykazu wyposażenia” – propozycje: python3 pack.py <render render.mjs> <katalog wyjścia>

Rysunek wspólny z ikonami zakładek i destylacji (../alembic_distill/pack_icons.py: kontur `void-deep` 2 px na zewnątrz,
1 px między częściami, tony schodkami, brzeg od światła). Wynik: <ikona>.png 288×96 – spoczynek, najechana, pusta.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "alembic_distill"))
import pack_icons as pi  # noqa: E402

KINDS = ["briefcase", "binder", "toolbox", "satchel"]
# 3 i 4 – w pack_icons.lines() para bez kontura między sobą (krzyż leży płasko na pieczęci)
MATS = {3: "seal", 4: "cross", 20: "skin", 21: "flap", 22: "strap", 23: "metal", 24: "dark", 25: "seal", 27: "tag",
        28: "seam", 29: "cloth"}
N = [None, None]
# [cień, półcień, światło, brzeg od światła, –]
REST = {"skin": ["wall-seam", "panel", "ash-light", "flesh-dark", None], "flap": ["panel", "ash-light", "ash-light", "flesh", None],
        "strap": ["void-2", "wall-seam", "panel", "ash-light", None], "metal": ["ash-light", "flesh-dark", "flesh", "bone-shade", None],
        "dark": ["void"] * 3 + N, "seal": ["scab", "blood", "blood", "alarm", None], "cross": ["scab-deep"] * 3 + N,
        "tag": ["flesh"] * 3 + ["bone-shade", None], "seam": ["panel"] * 3 + N, "cloth": ["panel", "flesh-dark", "flesh-dark", "flesh", None]}
LIT = {"skin": ["ash-light", "flesh", "bone-shade", "bone-shade", None], "flap": ["flesh", "bone-shade", "bone-shade", "bone", None],
       "strap": ["wall-seam", "panel", "ash-light", "flesh", None], "metal": ["flesh", "bone-shade", "bone", "bone", None],
       "dark": ["void"] * 3 + N, "seal": ["blood", "alarm", "alarm", "alarm", None], "cross": ["scab-deep"] * 3 + N,
       "tag": ["bone"] * 3 + N, "seam": ["flesh-dark"] * 3 + N, "cloth": ["flesh-dark", "flesh", "bone-shade", "bone", None]}
OFF = {"skin": ["void-2", "wall-seam", "wall-seam", None, None], "flap": ["wall-seam", "panel", "panel", None, None],
       "strap": ["void", "pause-stripe", "void-2", None, None], "metal": ["wall-seam", "panel", "ash-light", None, None],
       "dark": ["void-deep"] * 3 + N, "seal": ["void-2", "scab-dark", "scab-dark", None, None], "cross": ["void"] * 3 + N,
       "tag": ["panel"] * 3 + N, "seam": ["void-2"] * 3 + N, "cloth": ["pause-stripe", "wall-seam", "wall-seam", None, None]}

if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    pi.W = pi.H = 96
    pi.PARTS = {k: MATS for k in KINDS}
    for k in KINDS:
        c = pi.cells(raw, k, 0)
        Image.fromarray(np.concatenate([pi.ink(k, *c, m) for m in (REST, LIT, OFF)], 1)).save(out / f"{k}.png", optimize=True)
