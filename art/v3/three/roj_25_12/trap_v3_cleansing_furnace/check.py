#!/usr/bin/env python3
"""python3 check.py <katalog podglądu> – złoto = 0, alfa identyczna z pierwszą wersją; zapisuje podglad.png."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROJ = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
N = "cleansing_furnace"
FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"
old, new = ([Image.open(ROJ / f).convert("RGBA") for f in fs] for fs in (
    (f"trap_{N}.png", f"anim_trap_{N}_idle.png", f"anim_trap_{N}_work.png"), (f"trap_v3_{N}.png", f"trap_v3_{N}_idle.png", f"trap_v3_{N}_work.png")))
for nm, a, b in zip(("spoczynek", "idle", "work"), old, new):
    a, b = np.asarray(a).astype(int), np.asarray(b).astype(int)
    on = b[..., 3] > 0
    r, g, bl = (b[..., i] for i in range(3))
    gold = sum(int((on & (b[..., :3] == c).all(-1)).sum()) for c in ((0xc7, 0x9f, 0x52), (0x7f, 0x5f, 0x30)))
    print(nm, b.shape, "| złoto:", gold, "| żółtawe tony (r>=g>b+25):", int((on & (g > bl + 25) & (r >= g)).sum()), "| różna alfa:", int((a[..., 3] != b[..., 3]).sum()),
          "| niebieskie:", int((on & (bl > r + 30) & (bl > g + 20)).sum()), "| zielone:", int((on & (g > r + 20) & (g > bl + 15)).sum()))
fl = Image.open(FLOOR).convert("RGBA").crop((560, 930, 1080, 1075))
o = Image.new("RGBA", (1920, 1020), (0x1b, 0x1a, 0x1d, 255))
for y in range(0, 520, 145):
    o.paste(fl, (0, y)); o.paste(fl, (520, y))
o.paste((0x1b, 0x1a, 0x1d, 255), (0, 510, 1920, 1020))
f = lambda s, i: s.crop((240 * i, 0, 240 * i + 240, 240))
for x, im in enumerate((old[0], new[0], f(old[2], 3), f(new[2], 3))):
    o.alpha_composite(im, (10 + 255 * x, 5))
    o.alpha_composite(im.resize((120, 120), Image.LANCZOS), (60 + 255 * x, 300))
o.paste(new[0].crop((0, 0, 240, 240)).resize((480, 480), Image.NEAREST), (1050, 10), new[0].resize((480, 480), Image.NEAREST))
o.alpha_composite(new[1].resize((720, 120), Image.LANCZOS).crop((0, 0, 360, 120)), (1540, 100))
o.alpha_composite(old[2], (0, 520)); o.alpha_composite(new[2], (0, 770))
o.save(Path(sys.argv[1]) / "podglad.png")
