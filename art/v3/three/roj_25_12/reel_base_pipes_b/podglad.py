"""python3 podglad.py <katalog roboczy> – podglad.png i podglad.gif na prawdziwym zrzucie panelu"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
D = Path(sys.argv[1]); SP = D.parents[1]; A = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
W, H = 519, 1080
ref = Image.open(SP / "poprawki/pole_v4/c_przerwa.png").convert("RGBA").crop((1401, 0, 1920, H))
put = lambda o: Image.alpha_composite(ref, o)
cut = lambda n: (lambda t: [t.crop((i * W, 0, i * W + W, H)) for i in range(t.width // W)])(Image.open(A / n))
base, spin, win = cut("reel_base_pipes_b.png")[0], cut("reel_base_pipes_b_spin.png"), cut("reel_base_pipes_b_win.png")
new = put(base)
c = Image.new("RGB", (2 * W + 1080 + 60, H + 40 + 500), "#1b1a1d"); d = ImageDraw.Draw(c); f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 18)
def lab(x, y, t): d.text((x, y), t, "#d8b5b5", f)
lab(8, 8, "dziś"); c.paste(ref.convert("RGB"), (0, 36)); lab(W + 28, 8, "z nakładką ×1"); c.paste(new.convert("RGB"), (W + 20, 36))
x = 2 * W + 40
lab(x, 8, "zbliżenia ×2: spoczynek / wygrana (kl. 3)")
for k, im in enumerate((new, put(win[3]))):
    z = im.crop((0, 555, W, 815)); c.paste(z.resize((W * 2, 520), 0).convert("RGB"), (x, 36 + 535 * k))
for k, n in enumerate(("boiler", "organ", "press")):
    im = Image.open(SP / f"roj/reel_casing_{n}/podglad.png").convert("RGB"); im = im.resize((int(im.width * 400 / im.height), 400))
    px = sum((792, 792, 0)[:k]); lab(8 + px, H + 46, f"ODRZUCONA: {n}"); c.paste(im, (px, H + 76))
c.save(D / "podglad.png")
b = (0, 540, W, 830); g = []; dur = []
for _ in range(3):
    for s in spin: g.append(put(s)); dur.append(100)
for s in win + [base]: g.append(put(s)); dur.append(90)
dur[-1] = 700
g = [i.convert("RGB").crop((0, 400, W, 1000)) for i in g]
pal = Image.new("RGB", (W, 1800)); [pal.paste(i, (0, 600 * k)) for k, i in enumerate((g[0], g[3], g[21]))]; pal = pal.quantize(255, dither=0)
g = [i.quantize(palette=pal, dither=0) for i in g]
g[0].save(D / "podglad.gif", save_all=True, append_images=g[1:], duration=dur, loop=0)
sh = Image.new("RGB", (W * 4 , 200 * 4))
for k, i in enumerate(spin + [base] * 2 + win): sh.paste(put(i).crop((0, 540, W, 740)).convert("RGB"), (W * (k % 4), 200 * (k // 4)))
sh.save(D / "klatki.png")
