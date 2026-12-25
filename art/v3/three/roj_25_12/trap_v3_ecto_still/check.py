#!/usr/bin/env python3
"""python3 check.py <plansza 1920×1080> <katalog podglądu> – złoto, alfa i kolory wobec pierwszej wersji + podglad.png."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
A = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"; S = 240
im = {}
for s in ("", "_idle", "_work"):
    im[s] = [Image.open(A / f"{n}{s}.png").convert("RGBA") for n in ("anim_trap_ecto_still" if s else "trap_ecto_still", "trap_v3_ecto_still")]
    o, n = (np.asarray(p).astype(int) for p in im[s]); vis = n[..., 3] > 0; R, G, B = n[..., 0], n[..., 1], n[..., 2]
    gold = sum(int(((n[..., :3] == g).all(-1) & vis).sum()) for g in ((199, 159, 82), (127, 95, 48)))
    yel = lambda a: int(((a[..., 3] > 0) & (a[..., 1] - a[..., 2] > 12) & (a[..., 0] >= a[..., 1])).sum())
    print(s or "sprite", n.shape[1::-1], "gold/gold-dark:", gold, "| żółte tony:", yel(o), "->", yel(n), "| różnice alfy w klatkach:",
          [int((o[:, i:i + S, 3] != n[:, i:i + S, 3]).sum()) for i in range(0, n.shape[1], S)], "| niebieskie:", int((vis & (B - R > 40)).sum()), "zielone:", int((vis & (G - R > 15) & (G - B > 10)).sum()))
print("idle[0] = sprite:", (np.asarray(im[""][1]) == np.asarray(im["_idle"][1])[:, :S]).all())
fl = Image.open(sys.argv[1]).convert("RGBA").crop((20, 580, 440, 840)); w = Image.new("RGBA", (1920, 1290), "#1b1a1d")
for k in (0, 1):
    bg = fl.copy(); bg.alpha_composite(im[""][k], (10, 10))
    for y, t in ((5, im[""][k]), (130, im["_work"][k].crop((S * 5, 0, S * 6, S)))): bg.alpha_composite(t.resize((120, 120), Image.LANCZOS), (270, y))
    w.paste(bg.resize((840, 520), 0), (850 * k, 0)); w.alpha_composite(im["_work"][k], (0, 530 + 250 * k))
w.alpha_composite(im["_idle"][1], (0, 1040)); w.convert("RGB").save(f"{sys.argv[2]}/podglad.png")
