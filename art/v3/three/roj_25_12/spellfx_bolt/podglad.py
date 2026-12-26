"""Podgląd w kadrze gry 1:1: python3 podglad.py <kadr> <katalog wyjścia>. Czyta fx_fragment.json, liczy czasy jak bolt.gd."""
import json
import sys
from pathlib import Path

from PIL import Image

OUT = Path(sys.argv[2])
CFG = json.loads((OUT / "fx_fragment.json").read_text())
T, P = CFG["tapes"], CFG["params"]
bg = Image.open(sys.argv[1]).convert("RGBA")
IM = {k: Image.open(v["file"].replace("res://", "")).convert("RGBA") for k, v in T.items()}
MOB = [Image.open(f"assets/sprites/v3/roj/mob_{m}.png").convert("RGBA") for m in ("imp", "brute", "wraith", "hexer")]
CH, CELLS = (1469, 900), [(1560, 297), (1760, 512)]
FEET = [(380, 452), (560, 446), (770, 454), (980, 448)]


def put(im, k, t, at, flip=False, loop=False):
    c = T[k]
    f = int(t * c["fps"])
    if t < 0 or (f >= c["frames"] and not loop):
        return
    f %= c["frames"]
    w, h, cols = c["frame_w"], c["frame_h"], c.get("cols", c["frames"])
    fr = IM[k].crop((f % cols * w, f // cols * h, f % cols * w + w, f // cols * h + h))
    ax, ay = c["anchor"]
    if flip:
        fr, ax = fr.transpose(Image.FLIP_LEFT_RIGHT), w - ax
    im.alpha_composite(Image.new("RGBA", im.size), (0, 0))
    lay = Image.new("RGBA", im.size)
    lay.paste(fr, (round(at[0] - ax), round(at[1] - ay)))
    im.alpha_composite(lay)


def shot(t):
    im = bg.copy()
    hits = [P["cast_s"] + P["fly_s"] + i * P["gap_s"] for i in range(len(FEET))]
    land = T["strike"]["hit_frame"] / T["strike"]["fps"]
    for i, (x, y) in enumerate(FEET):
        if t < hits[i] + land + .1:
            m = MOB[i].crop((0, 0, MOB[i].height, MOB[i].height))
            im.alpha_composite(m, (x - m.width // 2, y - m.height))
    fl = t - hits[0] - land
    if 0 <= fl < .18:
        im.alpha_composite(Image.new("RGBA", (1401, 1080), (75, 74, 90, int(255 * P["flash_a"] * (1 - fl / .18)))))
    for i, (x, y) in enumerate(FEET):
        put(im, "scorch", t - hits[i] - land, (x, y))
    for i, (x, y) in enumerate(FEET):
        put(im, "strike2" if i % 2 else "strike", t - hits[i], (x, y - 46), i % 4 > 1)
    for c in CELLS:
        put(im, "cell", t, c)
    put(im, "cast", t, CH)
    mid = (sum(x for x, _ in FEET) / len(FEET), P["sky_y"])
    u = (t - P["cast_s"]) / P["fly_s"]
    if 0 <= u < 1:
        m = ((CH[0] + mid[0]) / 2, (CH[1] + mid[1]) / 2 - P["arc"])
        pos = [round(((1 - u) ** 2 * CH[i] + 2 * u * (1 - u) * m[i] + u * u * mid[i]) / 2) * 2 for i in (0, 1)]
        put(im, "fly", t - P["cast_s"], pos, loop=True)
    put(im, "burst", t - hits[0], mid)
    return im.convert("RGB")


TS = [.12, .24, .42, .56, .70, .76, .90, 1.10]
S = [shot(t) for t in TS]
a = Image.new("RGB", (1920 * 2, 1080 * 4))
for i, s in enumerate(S):
    a.paste(s, (i % 2 * 1920, i // 2 * 1080))
a.resize((1920, 2160), Image.LANCZOS).save(OUT / "podglad_calosc.png")
z = Image.new("RGB", (1100 * 2, 560 * 2))                # 1:1: linia stworów
for i, s in enumerate((S[3], S[4], S[5], S[6])):
    z.paste(s.crop((180, 0, 1280, 560)), (i % 2 * 1100, i // 2 * 560))
z.save(OUT / "podglad.png")
p = Image.new("RGB", (518 * 4, 860))                     # 1:1: automat
for i, t in enumerate((.06, .17, .24, .31)):
    p.paste(shot(t).crop((1402, 220, 1920, 1080)), (i * 518, 0))
p.save(OUT / "podglad_automat.png")
g = [shot(i / 20).resize((960, 540), Image.NEAREST).quantize(96, dither=0) for i in range(30)]
g[0].save(OUT / "podglad.gif", save_all=True, append_images=g[1:], duration=50, loop=0, optimize=True)
