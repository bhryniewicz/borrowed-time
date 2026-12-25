#!/usr/bin/env python3
"""python3 podglad.py <zrzut spoczynek> <zrzut walki> <kat. roju> – podglad.png i podglad.gif"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SP = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
R = Path(sys.argv[3])
O = R / "reel_pipes_sides"
calm, bat = (Image.open(p).convert("RGBA").crop((1401, 0, 1920, 1080)) for p in sys.argv[1:3])
L = lambda n: Image.open(SP / f"reel_pipes_sides_{n}.png").convert("RGBA")
over = Image.alpha_composite(bat, L("battle"))
a = np.asarray(L("battle"))[..., 3]
print("krycie %% panelu: rury %.1f, z cieniem i parą %.1f" % ((a == 255).mean() * 100, (a > 0).mean() * 100))
o = Image.new("RGB", (519 * 2 + 20 + 560 + 20 + 270, 1080), "#0d0c0e")
o.paste(bat.convert("RGB"), (0, 0)), o.paste(over.convert("RGB"), (529, 0))
o.paste(over.crop((239, 0, 519, 268)).resize((560, 536), 0).convert("RGB"), (1068, 0))
o.paste(over.crop((239, 812, 519, 1080)).resize((560, 536), 0).convert("RGB"), (1068, 544))
for k, n in enumerate(("boiler", "organ", "press")):
    m = Image.new("RGBA", (519, 1080), "#1b1a1d")
    m.alpha_composite(Image.open(SP / f"reel_casing_{n}_battle.png").convert("RGBA").crop((0, 0, 519, 1080)))
    o.paste(m.convert("RGB").resize((170, 354), Image.LANCZOS), (1690, k * 363))
o.save(O / "podglad.png")
fr = lambda n, c: [L(n).crop((519 * i, 0, 519 * i + 519, 1080)) for i in range(c)]
seq = [(bat, 500)] + [(Image.alpha_composite(bat, f), 90) for f in fr("in", 8)] + [(Image.alpha_composite(bat, f), 130) for f in fr("loop", 6) * 3]
q = over.convert("RGB").quantize(128)
g = [s.convert("RGB").quantize(palette=q, dither=0) for s, _ in seq]
g[0].save(O / "podglad.gif", save_all=True, append_images=g[1:], duration=[t for _, t in seq], loop=0, optimize=True)
print("gif", (O / "podglad.gif").stat().st_size)
lp = [np.asarray(f) for f in fr("loop", 6)]
ys, xs = np.where(np.any([np.any(lp[0] != f, 2) for f in lp[1:]], 0))
print("pętla: zmienione px", len(ys)); [print("  y", y, (ys // 90 == y // 90).sum()) for y in range(0, 1080, 90)]
