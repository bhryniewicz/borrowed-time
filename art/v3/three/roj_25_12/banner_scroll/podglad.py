"""python3 podglad.py <zrzut gry 1920×1080> <katalog> – makieta + arkusz kontrolny (napisy tylko w podglądzie)."""
import sys, json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
R = Path(__file__).resolve().parents[5]; A = R / "assets/sprites/v3/roj"; O = Path(sys.argv[2])
o = lambda n: Image.open(A / f"banner_scroll{n}.png").convert("RGBA")
ft = lambda n, s: ImageFont.truetype(str(R / "assets/fonts" / n), s)
CX = 702; SEQ = [("normal", "done"), ("normal", "done"), ("normal", "now"), ("normal", "next"), ("miniboss", "next"), ("boss", "next")]
W = [o(f"_wave_{k}_{s}") for k, s in SEQ]
shot = Image.open(sys.argv[1]).convert("RGBA")
shot.paste(shot.crop((830, 0, 1090, 52)), (572, 0))              # zasłania dzisiejszy pasek fal na zrzucie
big, sm = o("_big"), o("_small")
def with_waves(s, dx=0):
    s = s.copy(); L = Image.new("RGBA", s.size)
    for i, w in enumerate(W): L.alpha_composite(w, (68 + 104 * i + 28 - dx, 24)) if 68 + 104 * i + 28 - dx >= 0 else None
    m = Image.new("L", s.size); m.paste(255, (60, 0, 700, 96)); s.paste(Image.alpha_composite(s, L), (0, 0), m); return s
b = big.copy(); d = ImageDraw.Draw(b)
d.text((450, 126), "PIĘTRO TRZECIE", font=ft("BTSilkscreenPL.ttf", 48), fill="#1b1a1d", anchor="mm")
d.text((450, 197), "KRYPTA DŁUŻNIKÓW", font=ft("BTSilkscreenPL.ttf", 24), fill="#3a1416", anchor="mm")
view = shot.copy(); view.alpha_composite(b, (CX - 450, 360)); view.alpha_composite(with_waves(sm), (CX - 380, 6)); view.save(O / "podglad.png")
mo, sh = o("_morph"), o("_shift")
S = Image.new("RGBA", (1840, 1480 + 420), "#1b1a1d")
for i in range(8): S.alpha_composite(mo.crop((i * 900, 0, i * 900 + 900, 360)), (10 + i % 2 * 910, 5 + i // 2 * 365))
off = [0, 8, 28, 56, 84, 100]
for i in range(6): S.alpha_composite(with_waves(sh.crop((i * 760, 0, i * 760 + 760, 96)), off[i]), (10 + i % 2 * 780, 1475 + i // 2 * 105))
x = 10
for k in ("normal", "miniboss", "boss"):
    for s in ("done", "now", "next"):
        bg = Image.new("RGBA", (108, 100), "#b99a83"); bg.alpha_composite(o(f"_wave_{k}_{s}").resize((96, 96), 0), (6, 2)); S.paste(bg, (x, 1795)); x += 114
S.save(O / "arkusz.png")
