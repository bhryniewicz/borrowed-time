"""python3 podglad.py <katalog> <kadr gry 1920×1080> – podglad.png, taśmy na dwóch tłach i podglad.gif."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import pack as K

d, shot = Path(sys.argv[1]), Image.open(sys.argv[2]).convert("RGB")
T = lambda n: Image.open(K.OUT / f"ui_wave_reward_{n}.png").convert("RGBA")
cut = lambda im, n: [im.crop((i * im.width // n, 0, (i + 1) * im.width // n, im.height)) for i in range(n)]
c = lambda n: tuple(int(v) for v in K.C[n])
SL, IN, CO, ST = T("slip"), cut(T("in"), 6), cut(T("coin"), 8), cut(T("stamp"), 5)
fonts = K.ROOT / "assets/fonts"
SK = str(next(fonts.glob("BTSilkscreen*.ttf")))
PX = str(next(iter(sorted(fonts.rglob("Pixelify*.ttf"))), SK))


def filled(base, ox=0, oy=0, done=True):
    im = base.copy(); q = ImageDraw.Draw(im); q.fontmode = "1"
    for k, s, f, n, col, an in (("naglowek", "FALA 7 – WYPŁATA", SK, 16, "scab-deep", "lm"), ("kwota_opis", "Zapłata za falę", PX, 20, "scab-deep", "lm"), ("kwota", "1 240", SK, 16, "scab-deep", "rm"),
                                ("premia_opis", "Zapas czasu 12 s", PX, 20, "scab-deep", "lm"), ("premia", "+180", SK, 16, "scab-deep", "rm"), ("suma", "1 420", SK, 32, "scab", "mm")):
        x0, y0, x1, y1 = [v * 2 for v in K.F[k]]
        q.text((ox + {"l": x0 + 4, "r": x1 - 6, "m": (x0 + x1) // 2}[an[0]], oy + (y0 + y1) // 2 + 1), s, font=ImageFont.truetype(f, n), fill=c(col), anchor=an)
    return im


def stamped(base, i, ox=0, oy=0):
    im = base.copy(); a, b = K.F["stempel"][:2]
    im.alpha_composite(ST[i], (ox + (a - K.IX) * 2, oy + (b - K.IY) * 2)) if oy + (b - K.IY) * 2 >= 0 else im.alpha_composite(ST[i].crop((0, (K.IY - b) * 2, 192, 200)), (ox + (a - K.IX) * 2, oy))
    if i == 4:
        q = ImageDraw.Draw(im); q.fontmode = "1"
        q.text((ox + (a + 37) * 2, oy + (b + 22) * 2 + 1), "WYPŁACONO", font=ImageFont.truetype(SK, 16), fill=c("blood"), anchor="mm")
    return im


fl = shot.crop((560, 330, 1360, 830))
W = 2480
sh = Image.new("RGBA", (W, 2560), (*c("void"), 255))
floor = lambda w, h: fl.resize((w, w * 500 // 800), Image.NEAREST).crop((0, 0, w, h)).convert("RGBA")
sh.paste(floor(1240, 460), (1240, 0)); sh.paste(floor(W, 320), (0, 1360)); sh.paste(floor(W, 220), (0, 1930))
end = stamped(filled(SL), 4)
for x in (0, 1240):
    for j, im in enumerate((SL, filled(SL), end)):
        sh.alpha_composite(im, (x + 20 + j * 400, 20))
    for j in (0, 3, 6, 7):
        sh.alpha_composite(CO[j], (x + 20 + j * 100, 250))
    sh.alpha_composite(ST[4], (x + 940, 240))
sh.alpha_composite(SL.resize((1080, 600), 0), (20, 480)); sh.alpha_composite(end.resize((1080, 600), 0), (1130, 480))
for i, f in enumerate(IN):
    sh.alpha_composite(f, (10 + i * 412, 1060)); sh.alpha_composite(f, (10 + i * 412, 1370))
for i, f in enumerate(CO):
    sh.alpha_composite(f, (10 + i * 170, 1750)); sh.alpha_composite(f, (10 + i * 170, 1940))
for i in range(5):
    sh.alpha_composite(ST[i], (1400 + i * 205, 1720)); sh.alpha_composite(ST[i], (1400 + i * 205, 1935))
for i, f in enumerate((CO[0], CO[3])):
    sh.alpha_composite(f.resize((400, 400), 0), (10 + i * 420, 2155))
for i, f in enumerate((1, 2, 4)):
    sh.alpha_composite(ST[f].resize((384, 400), 0), (900 + i * 400, 2155))
sh.convert("RGB").save(d / "podglad.png")
sh.crop((0, 0, W, 460)).convert("RGB").save(d / "a.png"); sh.crop((0, 480, W, 1070)).convert("RGB").save(d / "b.png")
sh.crop((0, 1060, W, 1680)).convert("RGB").save(d / "c.png"); sh.crop((0, 1720, W, 2560)).convert("RGB").save(d / "d.png")

seq, ms = [], []
for t in range(44):                                     # całe zdarzenie na posadzce, 12 kl./s
    b = floor(660, 340)
    if t < 6: p = IN[t]
    else: p = IN[5]
    if t >= 8:
        p = filled(p, 24, K.REST * 2)
    if t >= 24:
        p = stamped(p, min(t - 24, 4), 24, K.REST * 2)
    b.alpha_composite(p, (10, 20)); b.alpha_composite(CO[t % 8 if 8 <= t < 24 else 0], (450, 130))
    seq.append(b.convert("RGB")); ms.append(700 if t == 43 else 80)
seq[0].save(d / "podglad.gif", save_all=True, append_images=seq[1:], duration=ms, loop=0)
for n, fr in (("in", IN), ("coin", CO)):                # ile pikseli różni się między klatkami
    a = [np.asarray(f).astype(int) for f in fr]
    print(n, [int((np.abs(a[i] - a[i - 1]).max(-1) > 0).sum()) // 4 for i in range(1, len(a))])
