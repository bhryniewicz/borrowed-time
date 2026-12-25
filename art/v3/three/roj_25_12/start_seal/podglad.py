"""python3 podglad.py <katalog roboczy> <zrzut 1920x1080>: podglad.png (stany ×1, ×2, makieta) + podglad.gif"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
A, W = ROOT / "assets/sprites/v3/roj", Path(sys.argv[1])
F = lambda s, n="BTSilkscreenPL": ImageFont.truetype(str(ROOT / f"assets/fonts/{n}.ttf"), s)
im = {k: Image.open(A / f"start_seal_{k}.png") for k in ("idle", "hover", "press", "locked")}
w, h = im["idle"].size
press = [im["press"].crop((i * w, 0, i * w + w, h)) for i in range(im["press"].width // w)]
VOID = (27, 26, 29, 255)


def text(b, top="ZACZNIJ", bot="FALĘ", col="#3a1416"):
    """Napis z gry w pustym polu: środek (116, 99) px od lewego-górnego rogu płótna."""
    b = b.copy()
    d = ImageDraw.Draw(b)
    d.fontmode = "1"
    d.text((116, 86), top, col, F(24), anchor="mm")
    d.text((116, 112), bot, col, F(24), anchor="mm")
    return b


def mock(btn, active):
    s = Image.open(sys.argv[2]).convert("RGBA")
    d = ImageDraw.Draw(s)
    d.fontmode = "1"
    cx, x0, x1, y0, y1 = 702, 462, 942, 4, 58
    d.rectangle((x0, y0, x1, y1), fill="#3a1416", outline="#1b1a1d", width=2)
    for i in range(6):                                                # SCHEMAT sześciu fal
        x = x0 + 40 + i * 80
        if i < 5:
            d.rectangle((x + 20, 30, x + 60, 32), fill="#8a6a6c")
        d.regular_polygon((x, 31, 17 if i in (2, 5) else 13), 4, 45 if i in (2, 5) else 0, fill="#ac1717" if i == active else "#24232a", outline="#d8b5b5")
        d.text((x + 1, 31), str(i + 1), "#f3d8d8", F(16), anchor="mm")
    s.alpha_composite(btn, (cx - w // 2, y1 + 1))
    return s


S = [("IDLE", im["idle"]), ("HOVER", im["hover"]), ("LOCKED", im["locked"])]
B = Image.new("RGBA", (1980, 3560), VOID)
d = ImageDraw.Draw(B)
y = 20
for i, (n, f) in enumerate(S):
    d.text((20 + i * 340, y), n + " ×1 (napis z gry)", "#d8b5b5", F(16))
    B.alpha_composite(text(f, col="#3a1416" if n != "LOCKED" else "#1b1a1d"), (20 + i * 340, y + 24))
y += 200
for i, (n, f) in enumerate(S):
    B.alpha_composite(f.resize((w * 2, h * 2), 0), (10 + i * 655, y))
y += 340
d.text((20, y), "PRESS: 8 klatek, hit = 2", "#d8b5b5", F(16))
for i, f in enumerate(press):
    B.alpha_composite(f, (20 + i % 4 * 340, y + 24 + i // 4 * 170))
y += 380
for t, btn, a in (("MAKIETA: prawdziwy zrzut gry, pasek fal = SCHEMAT; hover", text(im["hover"]), 0), ("w trakcie fali", text(im["locked"], "FALA 1", "TRWA", "#1b1a1d"), 0)):
    d.text((20, y), t, "#d8b5b5", F(16))
    m = mock(btn, a)
    if a == 0 and "hover" in t:
        B.alpha_composite(m, (20, y + 24)); y += 1130
        m.crop((300, 0, 1100, 340)).resize((1600, 680), 0).save(W / "makieta_x2.png")
    else:
        B.alpha_composite(m.crop((0, 0, 1920, 700)), (20, y + 24)); y += 740
B.crop((0, 0, 1980, y)).convert("RGB").save(W / "podglad.png")
g = []
for f in [im["idle"]] + [im["hover"]] + press + [im["locked"]]:
    b = Image.new("RGBA", (w, h), VOID); b.alpha_composite(text(f)); g.append(b.convert("RGB").resize((w * 2, h * 2), 0))
g[0].save(W / "podglad.gif", save_all=True, append_images=g[1:], duration=[700, 500, 90, 50, 80, 120, 70, 70, 250, 300, 900], loop=0)
