"""Podgląd: python3 podglad.py <kadr gry> <katalog wyjścia> (z katalogu repo)."""
import math
import sys

from PIL import Image

R = "assets/sprites/v3/roj/"
BG = Image.open(sys.argv[1]).convert("RGBA")


def tape(name, w):
    im = Image.open(R + name + ".png").convert("RGBA")
    return [im.crop((x, 0, x + w, im.height)) for x in range(0, im.width, w)]


Z, S, F, A = (tape("fx_hits_tesla_" + n, w) for n, w in (("zap", 160), ("slowtime", 96), ("fear", 96), ("arc", 160)))
BR, IM, HX = (tape(n, 160) for n in ("mob_brute_idle", "mob_imp_idle", "mob_hexer_idle"))
BH = tape("mob_brute_hit", 160)
T = [tape("anim_trap_" + n, 240) for n in ("penance_clock_work_volt", "fear_condenser_work_volt")]


def top(im):
    return im.getchannel("A").getbbox()[1]


def scene(t):
    """640x360: stwory z efektami, pod nimi łuk między dwiema pułapkami (120 px)."""
    im = BG.crop((560, 250, 1200, 610)).copy()
    im.alpha_composite(BH[min(t % 8, 3)] if t % 8 < 6 else BR[t % 6], (30, 10))
    if t % 8 < 6:
        im.alpha_composite(Z[t % 8], (30, 10))
    for mob, fx, x in ((IM, S, 230), (HX, F, 420)):
        im.alpha_composite(mob[t % 6], (x, 50))
        im.alpha_composite(fx[t % len(fx)], (x + 32, max(0, 50 + top(mob[0]) - (78 if fx is S else 96))))
    for k, x in enumerate((60, 408)):
        im.alpha_composite(T[k][t % 8].resize((120, 120), Image.LANCZOS), (x, 228))
    for k in range(2):
        im.alpha_composite(A[t % 6], (120 + k * 160, 208))
    return im


cv = Image.new("RGBA", (1960, 1740), "#1b1a1d")
y = 10
for tp in (Z, S, F, A):                                   # 1:1
    for i, fr in enumerate(tp):
        cv.alpha_composite(fr, (10 + i * (fr.width + 4), y))
    y += tp[0].height + 6
cv.alpha_composite(scene(1), (1290, 10))
for tp, xs in ((S, 0), (F, 0)):                           # x2, wszystkie klatki
    for i, fr in enumerate(tp):
        cv.alpha_composite(fr.resize((192, 192), 0), (10 + i * 196, y))
    y += 196
for i in range(3):                                        # x3
    cv.alpha_composite(Z[i + 1].resize((480, 480), 0), (10 + i * 484, y))
big = Image.new("RGBA", (480, 64))
[big.alpha_composite(A[0], (i * 160, 0)) for i in range(3)]
cv.alpha_composite(big.resize((960, 128), 0), (10, y + 490))
cv.alpha_composite(big.transpose(Image.FLIP_TOP_BOTTOM).resize((480, 64), 0), (980, y + 490))
cv.crop((0, 0, 1960, y + 630)).convert("RGB").save(sys.argv[2] + "/podglad.png")
scene(2).resize((1920, 1080), 0).convert("RGB").save(sys.argv[2] + "/scena_x3.png")
fr = [scene(t).resize((1280, 720), 0).convert("RGB") for t in range(24)]    # 24 = wspólna pętla wszystkich taśm
pal = fr[1].quantize(128)
fr = [im.quantize(palette=pal, dither=0) for im in fr]
fr[0].save(sys.argv[2] + "/podglad.gif", save_all=True, append_images=fr[1:], duration=90, loop=0, optimize=True)
