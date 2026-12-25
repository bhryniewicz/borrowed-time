#!/usr/bin/env python3
"""python3 podglad.py <katalog roboczy z ref.png (panel bitewny 519×1080)> – podglad.png i podglad.gif"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parents[5]
D, O = Path(sys.argv[1]), R / "assets/sprites/v3/roj"
F = ImageFont.truetype(str(R / "assets/fonts/PixelifySans-Variable.ttf"), 22)
ref, W, H = Image.open(D / "ref.png").convert("RGBA"), 519, 1080


def on(im):
    a = ref.copy()
    a.alpha_composite(im)
    return a.convert("RGB")


new = on(Image.open(O / "reel_pipes_ring_battle.png"))
C = Image.new("RGB", (2230, 1130), "#1b1a1d")
d = ImageDraw.Draw(C)
t = lambda x, y, s: d.text((x, y), s, fill="#d8b5b5", font=F)
t(10, 8, "dziś (bitewny)"); C.paste(ref.convert("RGB"), (0, 40))
t(545, 8, "z rurami"); C.paste(new, (535, 40))
t(1080, 8, "x2: trójnik, wziernik | zawór, wajcha")
C.paste(new.crop((20, 500, 180, 740)).resize((320, 480), 0), (1070, 40))
C.paste(new.crop((349, 500, 519, 740)).resize((340, 480), 0), (1400, 40))
t(1080, 545, "x2: wejście z muru | powrót do muru")
C.paste(new.crop((0, 215, 160, 480)).resize((320, 530), 0), (1070, 580))
C.paste(new.crop((349, 215, 519, 480)).resize((340, 530), 0), (1400, 580))
t(1770, 8, "odrzucone (kontrola)")
for k, n in enumerate(("boiler", "organ", "press")):
    im = Image.open(O / f"reel_casing_{n}_battle.png").convert("RGBA")
    im = Image.alpha_composite(Image.new("RGBA", im.size, "#1b1a1d"), im).convert("RGB")
    im.thumbnail((210, 440), Image.LANCZOS)
    C.paste(im, (1770 + (k % 2) * 225, 40 + (k // 2) * 460))
C.save(D / "podglad.png", optimize=True)
seq = []
for f, n, ms in (("in", 8, 90), ("loop", 6, 110)):
    tape = Image.open(O / f"reel_pipes_ring_{f}.png")
    for _ in range(1 if f == "in" else 3):
        seq += [(on(tape.crop((W * i, 0, W * i + W, H))), ms) for i in range(n)]
seq = [(ref.convert("RGB"), 600)] + seq
pal = new.quantize(200, dither=0)
fr = [a.crop((0, 200, W, 830)).quantize(palette=pal, dither=0) for a, _ in seq]
fr[0].save(D / "podglad.gif", save_all=True, append_images=fr[1:], duration=[m for _, m in seq], loop=0, optimize=True)
