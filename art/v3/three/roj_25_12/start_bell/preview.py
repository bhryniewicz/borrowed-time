#!/usr/bin/env python3
"""python3 preview.py <katalog podglądu> <zrzut gry 1920×1080> → podglad.png (stany ×1/×2, taśma, makiety a/b) i podglad.gif"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
D = ROOT / "assets/sprites/v3/roj"
dst, shot = Path(sys.argv[1]), Image.open(sys.argv[2]).convert("RGB")
font = lambda s: ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), s)
im = {k: Image.open(D / f"start_bell_{k}.png") for k in ("idle", "hover", "locked", "press")}


def text(d, xy, s, size, fill, **kw):
    d.fontmode = "1"
    d.text(xy, s, font=font(size), fill=fill, **kw)


def label(a, fill="#1b1a1d"):                             # napis dokłada gra; tu tylko przymiarka w polu 154×60 od (16, 220)
    a = a.copy()
    for i, s in enumerate(("ZACZNIJ", "FALĘ")):
        text(ImageDraw.Draw(a), (93, 233 + i * 25), s, 24, fill, anchor="mm")
    return a


out = Image.new("RGB", (1920, 3530), "#1b1a1d")
d = ImageDraw.Draw(out)
for i, k in enumerate(("idle", "hover", "locked")):
    a = im[k]
    out.paste(a, (10 + i * 260, 30), a)
    b = a.resize((480, 600), Image.NEAREST)
    out.paste(b, (i * 490 + 10, 370), b)
    text(d, (10 + i * 260, 6), k, 16, "#b18b8b")
t = label(im["idle"])
out.paste(t, (800, 30), t)
text(d, (800, 6), "idle + napis z gry (przymiarka)", 16, "#b18b8b")
text(d, (10, 346), "x2", 16, "#b18b8b")
text(d, (10, 990), "press: 8 klatek, uderzenie w klatce 2 (liczone od 0)", 16, "#b18b8b")
out.paste(im["press"], (0, 1015), im["press"])
for i, (x, y, s) in enumerate(((212, 10, "a) ściana pola gry - prawdziwy zrzut, dzwon wklejony"), (1556, 778, "b) panel boczny - prawdziwy zrzut, dzwon zasłania sloty na dole"))):
    f = shot.copy()
    f.paste(t, (x, y), t)
    f.save(dst / f"makieta_{'ab'[i]}.png")
    text(d, (10, 1326 + i * 1105), s, 16, "#b18b8b")
    out.paste(f, (0, 1346 + i * 1105))
out.save(dst / "podglad.png")
fr = []
for i in [0] * 4 + list(range(8)):
    b = Image.new("RGB", (240, 300), "#1b1a1d")
    a = im["press"].crop((i * 240, 0, i * 240 + 240, 300)) if len(fr) > 3 else im["idle"]
    b.paste(a, (0, 0), a)
    fr.append(b.resize((480, 600), Image.NEAREST))
fr[0].save(dst / "podglad.gif", save_all=True, append_images=fr[1:], duration=90, loop=0)
