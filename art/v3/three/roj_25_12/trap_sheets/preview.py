#!/usr/bin/env python3
"""python3 preview.py <katalog> → podglad.png: panel w grze (makieta 1:1) dla czterech rodzin i arkusze."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parents[5]
G, D = R / "assets/sprites/v3/roj", Path(sys.argv[1])
TRAP = {"mech": "relic_mill", "tesla": "sacred_light", "ecto": "ecto_still", "seal": "seal_generator"}
FT = R / "assets/fonts/SpecialElite-Regular.ttf"


def panel(f, text=True):
    im = Image.new("RGB", (1401, 1080), "#0d0c0f")
    im.paste(Image.open(G / f"trap_sheets_stage_{f}.png"), (-130, 0))
    im = Image.blend(im, Image.new("RGB", im.size, "#0d0c0f"), .26)              # MachinePanel.DIM
    t = Image.open(G / f"trap_{TRAP[f]}.png").convert("RGBA").resize((480, 480), Image.NEAREST)
    im.paste(t, (416 - 240, 764 - 472), t)
    s = Image.open(G / f"trap_sheets_{f}.png")
    im.paste(Image.new("RGB", s.size, "#1b1a1d"), (841, 31), s.getchannel("A").point(lambda v: int(v * .6)))
    im.paste(s, (833, 21), s)
    d = ImageDraw.Draw(im)
    if text:
        w = lambda x, y, q, c, px: d.text((833 + x, 21 + y), q, fill=c, font=ImageFont.truetype(str(FT), px))
        w(36, 34, "UNDEVIL INC.", "#f3d8d8", 16); d.text((833 + 510, 55), "KARTA MASZYNY M-02", fill="#f3d8d8", font=ImageFont.truetype(str(FT), 16), anchor="ra")
        w(236, 100, "TRAP NAME", "#000000", 36); w(236, 180, "FAMILY", "#ac1717", 24); w(236, 216, "TIER I", "#2a1517", 24)
        w(36, 300, "Description line of the trap,", "#2a1517", 21); w(36, 324, "second line.", "#2a1517", 21)
        for k in range(6):
            w(36 + k % 2 * 249, 388 + k // 2 * 53, "Parameter", "#2a1517", 17); w(36 + k % 2 * 249, 408 + k // 2 * 53, "18", "#000000", 24)
        w(36, 562, "CRYSTAL SOCKET", "#000000", 22)
        q = 833 + 273, 21 + 698
        d.regular_polygon((*q, 92), 8, fill="#24232a", outline="#4b4a5a", width=12)
        w(190, 806, "EMPTY SOCKET", "#000000", 22); w(36, 932, "DISMANTLING", "#000000", 22)
    return im


out = Image.new("RGB", (1401 * 2, 1080 * 2 + 1050), "#1b1a1d")
for i, f in enumerate(TRAP):
    p = panel(f)
    out.paste(p, (i % 2 * 1401, i // 2 * 1080))
    s = Image.open(G / f"trap_sheets_{f}.png")
    out.paste(s, (100 + i * 560, 2170), s)
for i, f in enumerate(TRAP):
    s = Image.open(G / f"trap_sheets_{f}.png")
    out.paste(s.crop((388, 564, 518, 668)).resize((260, 208), 0), (2380, 2190 + i * 250))
    out.paste(s.crop((206, 14, 268, 74)).resize((124, 120), 0), (2650, 2190 + i * 250))
out.save(D / "podglad.png", optimize=True)
