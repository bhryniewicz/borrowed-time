#!/usr/bin/env python3
"""Kamienie rodzin pułapek: python3 pack.py <render> → assets/ui/machines/build/glyph_{mech,tesla,ecto,seal}.png

Ten sam rysunek co ikony destylacji (../alembic_distill/pack_icons.py: komórka = większość pikseli rendera ×8, schodki
światła, jasny brzeg z lewej-góry, kontur `void-deep` 2 px), kość jak dzisiejsze glify kategorii i jeden kolor akcentu.
Tylko tokeny. `glyph_seal_locked.png` – pieczęć zgaszona, na niej kłódka (`permit_lock`).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "alembic_distill"))
import pack_icons as pi  # noqa: E402

pi.W = pi.H = 84
OUT = pi.ROOT / "assets/ui/machines/build"
B = {"bone": ["flesh-dark", "flesh", "bone-shade", "bone", None], "iron": ["wall-seam", "panel", "ash-light", "flesh", None],
     "steel": ["panel", "ash-light", "flesh-dark", "bone", None],
     "wood": ["scab-deep", "scab-dark", "flesh-dark", "flesh", None], "tin": ["ash-light", "flesh-dark", "flesh", "bone", None], "bolt": ["volt", "volt", "volt", "bone", None],
     "coil": ["volt-dark", "volt-dark", "volt", None, None], "green": ["grace-dark", "grace", "grace", "bone-shade", None],
     "dark": ["void"] * 3 + [None, None], "well": ["iron-shadow", "void-2", "void-2", None, None],
     "red": ["blood", "alarm", "alarm", None, None], "blood": ["blood"] * 3 + [None, None]}
O = {"bone": ["void-2", "wall-seam", "panel", "ash-light", None], "iron": ["iron-shadow", "void-2", "wall-seam", None, None],
     "well": ["void-deep"] * 3 + [None, None], "red": ["scab-deep", "scab-dark", "scab-dark", None, None]}
PARTS = {"mech": {1: "bone", 2: "iron", 3: "wood", 4: "steel", 5: "steel", 6: "tin", 7: "blood", 8: "steel"},
         "tesla": {1: "iron", 2: "dark", 3: "coil", 4: "bone", 5: "bolt", 6: "bone", 7: "coil"},
         "ecto": {1: "bone", 2: "bone", 3: "iron", 4: "dark", 5: "green", 6: "dark"},
         "seal": {1: "bone", 2: "well", 3: "bone", 4: "red", 5: "iron"}}


def glyph(raw, kind, mats):
    return Image.fromarray(pi.ink(kind, *pi.cells(raw, kind, 0), mats), "RGBA")


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else OUT
    for k in PARTS:                                  # cells() czyta <rodzaj>_id_000.png
        for p in ("id", "nrm"):
            Image.open(raw / f"{k}_{p}.png").save(raw / f"{k}_{p}_000.png")
        pi.PARTS[k] = PARTS[k]
        glyph(raw, k, B).save(out / f"glyph_{k}.png", optimize=True)
    off = glyph(raw, "seal", O)
    lock = Image.open(OUT / "permit_lock.png").convert("RGBA")
    off.alpha_composite(lock, ((84 - lock.width) // 2, (84 - lock.height) // 2))
    off.save(out / "glyph_seal_locked.png", optimize=True)
    if out == OUT:
        sys.path.insert(0, str(pi.ROOT / "art/v3"))
        from cut_traps_25_12 import write_entries
        name = {"mech": "koło zębate i młot", "tesla": "cewka i błyskawica", "ecto": "duch w latarni", "seal": "matryca z sigilem",
                "seal_locked": "matryca zgaszona, kłódka (rodzina przed zakupem w Sklepie)"}
        write_entries(pi.ROOT / "data/assets.json", [
            {"id": f"mbuild_glyph_{k}", "file": f"assets/ui/machines/build/glyph_{k}.png", "size": [84, 84], "scale": 1,
             "frames": 1, "category": "Ekrany", "status": "placeholder", "source": "art/v3/three/trap_families (three.js, 25.12.2026)",
             "note": f"Glif rodziny pułapek na kamieniu (MachineFamilyStones): {v}.", "filter": "nearest"} for k, v in name.items()])
