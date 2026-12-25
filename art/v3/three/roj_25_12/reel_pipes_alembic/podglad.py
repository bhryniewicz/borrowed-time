#!/usr/bin/env python3
"""python3 podglad.py <katalog z base.png i rej/> – podglad.png i podglad.gif na zrzucie z gry."""
import sys
from pathlib import Path
from PIL import Image
S, ROOT = Path(sys.argv[1]), Path(__file__).resolve().parents[5]
A = ROOT / "assets/sprites/v3/roj"
base = Image.open(S / "base.png").convert("RGBA")
def on(o):
    b = base.copy(); b.alpha_composite(o); return b
fr = lambda n: (lambda t: [t.crop((i * 519, 0, i * 519 + 519, 1080)) for i in range(t.width // 519)])(Image.open(A / f"reel_pipes_alembic_{n}.png").convert("RGBA"))
b = on(Image.open(A / "reel_pipes_alembic_battle.png"))
im = Image.new("RGB", (519 * 2 + 480 + 210 + 50, 1100), "#1b1a1d")
im.paste(base, (10, 10)); im.paste(b, (539, 10))
for (x, y, ww, hh), yy in (((0, 0, 235, 270), 10), ((0, 565, 160, 260), 560)):
    im.paste(b.crop((x, y, x + ww, y + hh)).resize((ww * 2, hh * 2), 0), (1068, yy))
im.paste(b.crop((370, 580, 450, 820)).resize((160, 480), 0), (1395, 560))
for i, n in enumerate(("boiler", "organ", "press")):
    p = A / f"reel_casing_{n}_battle.png"
    r = base.copy(); r.alpha_composite(Image.open(p).convert("RGBA").crop((0, 0, 519, 1080)))
    im.paste(r.resize((170, 354), Image.LANCZOS), (1590, 10 + i * 363))
im.save(S / "podglad.png")
seq = [base.copy()] + [on(f) for f in fr("in")] + [on(f) for f in fr("loop")] * 2
P = [f.convert("RGB").quantize(160, dither=0) for f in seq]
P[0].save(S / "podglad.gif", save_all=True, append_images=P[1:], duration=[500] + [90] * 8 + [120] * 12, loop=0, optimize=False)
print((S / "podglad.gif").stat().st_size >> 10, "KB")
k = Image.new("RGB", (260 * 8, 540))
for i, f in enumerate(fr("in")):
    k.paste(on(f).convert("RGB").resize((260, 540), Image.LANCZOS), (i * 260, 0))
k.save(S / "podglad_wejscie.png")
