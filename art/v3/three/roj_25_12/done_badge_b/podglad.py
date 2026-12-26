#!/usr/bin/env python3
"""podglad.py KATALOG_PNG ZRZUT WYNIK – duże, 1:1 na ciemnym tle i na papierze, wklejka w ekran wyboru klasy."""
import sys
from pathlib import Path
from PIL import Image
D, shot, out = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
L = lambda n: Image.open(D / f"done_badge_b_{n}.png").convert("RGBA")
c = Image.new("RGB", (1500, 1330), "#1b1a1d")
scr = Image.open(shot).convert("RGB") if Path(shot).exists() else None
paper = scr.crop((62, 490, 612, 524)).resize((740, 440), 3) if scr else Image.new("RGB", (740, 440), "#e6d9d6")
c.paste(paper, (750, 0))
def put(im, x, y, k=1, f=Image.NEAREST):
    im = im.resize((im.width * k, im.height * k), f) if k > 1 else im
    c.paste(im, (x, y), im)
for ox in (0, 750):
    for i, n in enumerate(("empty", "1", "2")):
        put(L(n), ox + 10 + i * 205, 10, 2, Image.LANCZOS)          # duże
        put(L(n + "_s"), ox + 20 + i * 62, 240)                      # 1:1 docelowe
        put(L(n), ox + 220 + i * 104, 240)                           # 1:1 ×2
    if (D / "done_badge_b_2_gain_s.png").exists():
        put(L("2_gain_s"), ox + 20, 370)
if (D / "done_badge_b_2_gain.png").exists():
    put(L("2_gain"), 0, 450, 2, Image.LANCZOS)
if scr:
    s = scr.copy()
    clean = s.crop((90, 497, 560, 522)).resize((470, 62), 3)
    s.paste(clean, (90, 750))
    for i, n in enumerate(("1", "2", "empty", "2", "1", "empty")):
        im = L(n + "_s"); s.paste(im, (121 + 76 * i, 752), im)
    w = s.crop((30, 520, 640, 840))
    c.paste(w, (0, 680)); c.paste(s.crop((110, 740, 580, 812)).resize((1410, 216), 0), (0, 1020))
    c.paste(s.crop((640, 900, 1290, 1060)), (640, 700))
c.save(out)
