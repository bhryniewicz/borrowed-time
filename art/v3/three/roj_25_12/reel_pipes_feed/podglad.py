#!/usr/bin/env python3
"""python3 podglad.py <scratch z ref_battle.png i ref_calm.png>"""
import sys
from pathlib import Path
from PIL import Image

S, O = Path(sys.argv[1]), Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
ref, W, H = Image.open(S / "ref_battle.png").convert("RGBA"), 519, 1080
g = lambda n: Image.open(O / f"{n}.png").convert("RGBA")
new = Image.alpha_composite(ref, g("reel_pipes_feed_battle"))
im = Image.new("RGB", (W * 2 + 20 + 1040 + 20 + 270, H), "#0d0c0f")
im.paste(ref, (0, 0)); im.paste(new, (W + 10, 0))
im.paste(new.crop((0, 590, 519, 860)).resize((1038, 540), 0), (W * 2 + 20, 0))
im.paste(new.crop((0, 800, 519, 1065)).resize((1038, 530), 0), (W * 2 + 20, 550))
for i, k in enumerate(("boiler", "organ", "press")):
    b = Image.new("RGBA", (W, H), "#1b1a1d"); b.alpha_composite(g(f"reel_casing_{k}_battle"))
    im.paste(b.resize((170, 354), Image.LANCZOS), (W * 2 + 20 + 1050 + 40, i * 363))
im.save(S / "podglad.png")
z = Image.new("RGB", (1560, 1500))
z.paste(new.crop((50, 590, 245, 760)).resize((780, 680), 0), (0, 0)); z.paste(new.crop((315, 590, 510, 760)).resize((780, 680), 0), (780, 0))
z.paste(new.crop((0, 780, 390, 980)).resize((1560, 800), 0), (0, 690)); z.save(S / "zoom.png")
def cells(n, k):
    t = g(n); return [Image.alpha_composite(ref, t.crop((W * i, 0, W * (i + 1), H))).convert("RGB") for i in range(k)]
a, l = cells("reel_pipes_feed_in", 8), cells("reel_pipes_feed_loop", 6)
sh = Image.new("RGB", (W * 4, 720))
for i, f in enumerate(a): sh.paste(f.crop((0, 560, W, 920)), (i % 4 * W, i // 4 * 360))
sh.save(S / "podglad_wejscie.png")
seq = [ref.convert("RGB")] + a + l[1:] + l * 3
q = new.convert("RGB").quantize(200, dither=0)
seq = [f.quantize(palette=q, dither=0) for f in seq]
seq[0].save(S / "podglad.gif", save_all=True, append_images=seq[1:], duration=[700] + [100] * (len(seq) - 1), loop=0)
print("gif", (S / "podglad.gif").stat().st_size // 1024, "KB")
