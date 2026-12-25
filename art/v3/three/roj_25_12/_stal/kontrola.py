#!/usr/bin/env python3
"""python3 kontrola.py <katalog z wersją sprzed zmiany> – alfa bez zmian, 0 px złota, ile różowego metalu zostało, stal w plikach."""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
import numpy as np
from PIL import Image
from przemaluj import BUILD, C, FAM, SRC, frame, load

is_ = lambda a, c: (np.abs(a[..., :3] - C[c]).max(-1) < 1.5) & (a[..., 3] > 0)
bad = gold = n = steel = pink0 = pink1 = 0
for p in sorted(Path(sys.argv[1]).glob("*.png")):
    if p.name.startswith("cards_"):
        continue
    a, b = load(p), load((BUILD if p.name.startswith("glyph") else SRC) / p.name)
    n += 1
    if a.shape != b.shape or (a[..., 3] != b[..., 3]).any():
        bad += 1; print("ALFA", p.name)
    gold += int((is_(b, "gold") | is_(b, "gold-dark")).sum())
    steel += int((is_(b, "steel") | is_(b, "steel-dark")).sum())
    tid = next((t for f in FAM.values() for t in f if p.name.startswith(f"trap_v3_{t}")), None)
    if tid:                                                    # róż metalu = piksele, które reguła uznaje za metal, poza tonami stali
        for x in range(0, a.shape[1], 240):
            m = frame(a[:, x:x + 240], tid)[1]
            f = b[:, x:x + 240]
            pink0 += int((m & (a[:, x:x + 240, 0] - a[:, x:x + 240, 1] > 4)).sum())
            pink1 += int((m & (f[..., 0] - f[..., 1] > 4) & (f[..., 0] < 200) & ~(is_(f, "scab") | is_(f, "blood") | is_(f, "alarm"))).sum())
print(f"{n} plików; alfa zmieniona: {bad}; złoto: {gold} px; stal: {steel} px; różowy metal pułapek: {pink0} -> {pink1} px")
