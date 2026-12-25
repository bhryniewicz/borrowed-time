"""python3 podglad.py <katalog> <kadr gry> – podglad.png i podglad.gif."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import pack as K

d, shot = Path(sys.argv[1]), Image.open(sys.argv[2]).convert("RGBA")
T = lambda n: Image.open(K.OUT / f"wave_reward_v2_{n}.png").convert("RGBA")
cut = lambda im, n: [im.crop((i * im.width // n, 0, (i + 1) * im.width // n, im.height)) for i in range(n)]
SL, IN, ST = T("slip"), cut(T("in"), 6), cut(T("stamp"), 5)
SK = ImageFont.truetype(str(K.ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 16)
P = (608, 64)                                            # dzisiejsze miejsce karteczki na kadrze
old = shot.crop((600, 56, 804, 128))
clean = shot.copy(); clean.paste(shot.crop((600, 128, 804, 134)).resize((204, 72)), (600, 56))
ico = lambda p, s: Image.open(K.ROOT / p).convert("RGBA").resize((s, s), Image.LANCZOS)
BL, SC = ico("assets/sprites/v3/cellar/icon_blood.png", 12), ico("assets/sprites/v3/cellar/icon_scrap.png", 12)
paid = Image.open(K.ROOT / "assets/ui/stamp/stamp_paid.png").convert("RGBA").crop((100, 22, 380, 178)); paid = paid.resize((40, 22), Image.LANCZOS)


def filled(im, ox=0, oy=0):
    im = im.copy(); q = ImageDraw.Draw(im); q.fontmode = "1"
    void = tuple(int(v) for v in K.C["void"])
    for k, parts in (("kwota", (("+150", BL), ("+5", SC))), ("premia", (("+12", BL),)), ("suma", (("162", BL), ("5", SC)))):
        x, y, w, h = K.F[k]; x += ox + 2; y += oy
        for t, i in parts:
            top = q.textbbox((0, 0), "0", font=SK)[1]     # wielkie litery i cyfry: 10 px w polu 12
            q.text((x, y + 1 - top), t, font=SK, fill=void); x += int(q.textlength(t, font=SK))
            im.alpha_composite(i, (x, y)); x += 16
    return im


def stamped(im, i, ox=0, oy=0, sign=True):
    im = im.copy(); x, y = ox + K.ODCISK[0] - K.IX, oy + K.ODCISK[1] - K.IY
    f = ST[i]
    im.alpha_composite(f.crop((0, max(-y, 0), 84, 100)), (x, max(y, 0)))
    if i == 4 and sign:
        im.alpha_composite(paid, (ox + K.ODCISK[0] + 10, oy + K.ODCISK[1] + 5))
    return im


sh = Image.new("RGBA", (1500, 1500), (27, 26, 29, 255))
game = clean.crop((480, 0, 980, 300))
a = shot.crop((480, 0, 980, 300)); b = game.copy(); b.alpha_composite(IN[5], (P[0] - 480 - K.RX, P[1] - K.RY)); b = stamped(filled(b, 128, 64), 4, 128, 64)
for i, im in enumerate((a, b, game)):
    sh.paste(im, (i * 500, 0))
c = SL; sh.alpha_composite(c, (1010, 80)); sh.alpha_composite(filled(SL), (1240, 80))
sh.alpha_composite(SL.resize((752, 224), 0), (0, 310)); sh.alpha_composite(stamped(filled(SL), 4).resize((740, 221), 0), (757, 310))
for i, f in enumerate(IN):
    sh.alpha_composite(f.resize((424, f.height * 2), 0), (10 + i % 3 * 500, 545 + i // 3 * 155))
fl = shot.crop((560, 330, 1360, 830)).resize((1500, 938)).crop((0, 0, 1500, 640)); sh.paste(fl, (0, 860))
for i, f in enumerate(ST):
    sh.alpha_composite(f, (10 + i * 95, 870)); sh.alpha_composite(f.resize((294, 350), 0), (4 + i * 298, 980))
sh.crop((0, 0, 1500, 1340)).convert("RGB").save(d / "podglad.png")
seq, ms = [], []
for t in range(34):
    f = game.copy(); o = (P[0] - 480, P[1])
    f.alpha_composite(IN[min(t, 5)], (o[0] - K.RX, o[1] - K.RY))
    if t >= 6: f = filled(f, *o)
    if t >= 12: f = stamped(f, min(t - 12, 4), *o)
    seq.append(f.crop((60, 0, 400, 200)).resize((1020, 600), 0).convert("RGB")); ms.append(900 if t == 33 else 80)
seq[0].save(d / "podglad.gif", save_all=True, append_images=seq[1:], duration=ms, loop=0)
