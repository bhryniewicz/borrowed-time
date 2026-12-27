#!/usr/bin/env python3
"""Trzy znaki klasy na karcie postaci (27.12.2026, ROBOCZE): malarstwo znaków kamieni (../char_glyphs/pack.py) na bryłach
z marks.js. Zdobyty – w kolorach, `_off` – niezdobyty: blady odcisk w odcieniu papieru.

    THREE_DIR=<…>/node_modules/three node ../char_glyphs/render.mjs /tmp/raw char_marks
    python3 pack.py /tmp/raw            # assets/ui/char_select/mark_{clean,nimbus,sulphur}[_off].png, 84×84
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "char_glyphs"))
import pack as G  # noqa: E402

K = G.K
ROWEK = [K.GLEB, K.CIEMNY]
KOSC = G.RAMPA
CZERWIEN = ["#35141a", "#561619", "#7c1a1c", "#a8302c", "#c4483c"]
NIEBIESKI = ["#1f2a42", "#28426c", "#33609c", "#4f86c4", "#86b3dc"]
ZAR = ["#a8302c", "#d3c6b1", "#efe5d3"]
G.MATERIALY.update({
    "clean": {1: (KOSC, 0.12), 3: (ROWEK, 0.0), 4: (CZERWIEN, 0.0), 5: (CZERWIEN, 0.18)},
    "nimbus": {1: (NIEBIESKI, 0.0), 2: (NIEBIESKI, -0.16), 3: (["#1b2338", "#1f2a42"], 0.0), 4: (KOSC, 0.06), 5: (KOSC, 0.1),
               6: (KOSC, 0.22)},
    "sulphur": {1: (CZERWIEN, 0.0), 2: (CZERWIEN, -0.2), 3: (["#22131a", "#35141a"], 0.0), 4: (KOSC, -0.08), 5: (ZAR, 0.1)},
})
G.KREW.update({"clean": [], "nimbus": [], "sulphur": [(20, 24, 4, 5)]})
G.KREW_TON.update({k: (K.KREW, K.KREW_BLIK) for k in ("clean", "nimbus", "sulphur")})
G.RYSY.update({"clean": [], "nimbus": [(30, 40, 33, 38), (52, 66, 55, 63)], "sulphur": [(28, 44, 31, 42), (52, 68, 55, 65)]})
CIEMNE, PAPIER = np.array([128, 104, 106], np.float32), np.array([214, 196, 194], np.float32)  # blady odcisk na papierze


def zgaszony(im: Image.Image) -> Image.Image:
    a = np.asarray(im, np.float32)
    t = (a[..., :3] @ [0.3, 0.59, 0.11] / 255)[..., None] ** 0.8
    return Image.fromarray(np.dstack([CIEMNE + (PAPIER - CIEMNE) * t, a[..., 3] * 0.85]).astype(np.uint8))


for kind, seed in (("clean", 21), ("nimbus", 22), ("sulphur", 23)):
    im = G.maluj(kind, seed)
    im.save(G.OUT / f"mark_{kind}.png")
    zgaszony(im).save(G.OUT / f"mark_{kind}_off.png")
    print("mark", kind, im.getbbox())
