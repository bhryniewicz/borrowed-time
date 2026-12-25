#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – siatka 80x80, tony z tokenów, obrys void, x2, taśmy 160 px + podgląd png/gif."""
import json, re, sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
SPR = REPO / "assets/sprites/v3/roj"
FLOOR = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png")
SETS = {"crush": 8, "grind": 8, "stun": 6}
SS = 10
TOK = {n: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for n, v in
       re.findall(r'"name": "([\w-]+)",\s*"value": "(#\w{6})"', (REPO / "assets/palette/tokens.json").read_text())}
# materiał: progi jasności -> token
RAMP = {
    1: [(.40, "ash-light"), (.66, "flesh-dark"), (.90, "flesh"), (9, "bone-shade")],
    2: [(.26, "flesh-dark"), (.46, "flesh"), (.72, "bone-shade"), (9, "bone")],
    3: [(.55, "panel"), (.90, "ash-light"), (9, "flesh")],
    4: [(.34, "gold-dark"), (.84, "gold"), (9, "bone")],
    5: [(.75, "bone-shade"), (9, "bone")],
}
BAYER = np.array([[0, .5], [.75, .25]]) - .375


def cells(name, i):
    a = np.asarray(Image.open(RAW / f"{name}_{i}.png").convert("RGBA")).astype(float)
    n = a.shape[0] // SS
    c = a.reshape(n, SS, n, SS, 4).swapaxes(1, 2).reshape(n, n, -1, 4)
    code = np.where(c[..., 3] > 127, np.rint(c[..., 1] / 255 * 8), 0).astype(int)
    out, solid = np.zeros((n, n, 4), np.uint8), np.zeros((n, n), bool)
    for y in range(n):
        for x in range(n):
            cnt = np.bincount(code[y, x], minlength=8)
            if cnt[1:].sum() < 45:
                continue
            k = 1 + int(cnt[1:].argmax())
            lum = c[y, x, code[y, x] == k, 0].mean() / 255 + (BAYER[y % 2, x % 2] * .07 if k == 1 else 0)
            out[y, x] = (*TOK[next(t for m, t in RAMP[k] if lum < m)], 255)
            solid[y, x] = k in (2, 3, 4)
    full = out[..., 3] > 0
    q = np.pad(solid, 1).astype(int)
    near = sum(np.roll(q, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1))[1:-1, 1:-1]
    p = np.pad(solid & (near >= 4), 1)  # obrys tylko na bryłach, nie na pojedynczych okruchach
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~full
    out[ring] = (*TOK["void"], 255)
    return Image.fromarray(out).resize((n * 2, n * 2), Image.NEAREST)


fr = {k: [cells(k, i) for i in range(n)] for k, n in SETS.items()}
for k, f in fr.items():
    t = Image.new("RGBA", (160 * len(f), 160))
    for i, im in enumerate(f):
        t.paste(im, (160 * i, 0))
        b = im.getbbox()
        print(k, i, b, "DOTYKA BRZEGU" if b and (b[0] == 0 or b[1] == 0 or b[2] == 160) else "")
    t.save(SPR / f"fx_hits_mech_{k}.png")

# podgląd: stwory z roju na posadzce; stun przesunięty tak, by środek okręgu (80,30) stał nad głową
floor = Image.open(FLOOR).convert("RGBA")
tile = floor.crop((330, 560, 490, 720))
HEAD = {"mob_imp": (84, 60), "mob_brute": (92, 28), "mob_shieldbearer": (78, 34), "mob_wraith": (92, 22)}


def mob(n, hit, i):
    s = Image.open(SPR / f"{n}_{'hit' if hit else 'idle'}.png").convert("RGBA")
    i = min(i, 3) if hit else i % 6
    return s.crop((160 * i, 0, 160 * i + 160, 160))


def comp(k, i, n, bg):
    g = Image.new("RGBA", (160, 200), (0x1b, 0x1a, 0x1d, 255))
    if bg:
        g.paste(tile.resize((160, 200)), (0, 0))
    g.alpha_composite(mob(n, k != "stun" and i > 0, i - 1 if k != "stun" else i), (0, 40))
    f = fr[k][i % len(fr[k])]
    if k == "stun":
        hx, hy = HEAD[n]
        c = Image.new("RGBA", (160, 200)); c.paste(f, (hx - 80, 40 + hy - 30 - 8)); g.alpha_composite(c)
    else:
        g.alpha_composite(f, (0, 40))
    return g


MOBS = {"crush": ("mob_brute", "mob_imp"), "grind": ("mob_shieldbearer", "mob_imp"), "stun": ("mob_brute", "mob_wraith")}
sh = Image.new("RGBA", (1280, 3 * 360 + 3 * 480), (0x1b, 0x1a, 0x1d, 255))
for r, k in enumerate(fr):
    for i, f in enumerate(fr[k]):
        sh.alpha_composite(f, (160 * i, r * 360))
        sh.paste(comp(k, i, MOBS[k][i % 2], True), (160 * i, r * 360 + 160))
    for c, i in enumerate((1, 3)):
        sh.paste(comp(k, i, MOBS[k][0], True).crop((0, 40, 160, 200)).resize((480, 480), 0), (c * 490, 1080 + r * 480))
sh.convert("RGB").save(PRE / "podglad.png")
gif = []
for i in range(24):
    g = Image.new("RGBA", (960, 200))
    for c, (k, j) in enumerate((k, j) for k in fr for j in (0, 1)):
        n = len(fr[k])
        t = i % 12 if k != "stun" else i
        im = comp(k, t, MOBS[k][j], True) if t < n or k == "stun" else None
        if im is None:
            im = Image.new("RGBA", (160, 200)); im.paste(tile.resize((160, 200)), (0, 0)); im.alpha_composite(mob(MOBS[k][j], 0, 0), (0, 40))
        g.paste(im, (160 * c, 0))
    gif.append(g.convert("RGB").quantize(64, dither=0))
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=90, loop=0)
