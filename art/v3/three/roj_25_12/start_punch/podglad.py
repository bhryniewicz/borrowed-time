"""python3 podglad.py <katalog roboczy> <zrzut 1920x1080>: podglad.png (stany ×1, ×2, taśma, makiety). Napis tylko tutaj."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
A, W = ROOT / "assets/sprites/v3/roj", Path(sys.argv[1])
F = lambda s: ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), s)
im = {k: Image.open(A / f"start_punch_{k}.png") for k in ("idle", "hover", "press", "locked")}
N = 260
press = [im["press"].crop((i * N, 0, i * N + N, N)) for i in range(im["press"].width // N)]
FIELD = (28, 192, 204, 40)


def text(b, t="ZACZNIJ FALĘ", col="#f3d8d8"):
    b = b.copy()
    d = ImageDraw.Draw(b)
    d.fontmode = "1"
    x, y, w, h = FIELD
    s = 24 if d.textlength(t, F(24)) <= w - 8 else 16
    for o, c in ((2, "#0d0c0f"), (0, col)):
        d.text((x + w // 2 + o, y + h // 2 + o), t, c, F(s), anchor="mm")
    return b


S = [("idle", text(im["idle"])), ("hover", text(im["hover"])), ("locked", text(im["locked"], "FALA TRWA", "#b18b8b")), ("bez napisu", im["idle"])]
B = Image.new("RGBA", (2140, 3560), "#1b1a1d")
d = ImageDraw.Draw(B)
cap = lambda x, y, t: d.text((x, y), t, "#b18b8b", F(16))
for k, (n, f) in enumerate(S):
    cap(20 + k * 300, 8, n + " ×1"); B.alpha_composite(f, (20 + k * 300, 30))
for k, (n, f) in enumerate(S[:3]):
    cap(20 + k * 560, 300, n + " ×2"); B.alpha_composite(f.resize((520, 520), 0), (20 + k * 560, 325))
cap(20, 860, "press: 8 klatek, uderzenie = 2")
for k, f in enumerate(press):
    B.alpha_composite(text(f), (10 + k * 265, 885))
game = Image.open(sys.argv[2]).convert("RGBA")
for k, (n, pos) in enumerate((("lewa część pola gry", (170, 790)), ("prawy panel, zakrywa trzy kafle", (1532, 818)))):
    m = game.copy(); m.alpha_composite(S[0][1], pos)
    y = 1180 + k * 1110
    cap(20, y, "MAKIETA na prawdziwym zrzucie gry 1920×1080 – " + n)
    B.paste(m, (20, y + 24))
B.convert("RGB").save(W / "podglad.png")
