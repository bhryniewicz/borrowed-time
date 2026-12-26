#!/usr/bin/env python3
"""pack.py <surowe> <katalog podglądu> – komórki, tony z tokenów, obrys, taśmy PNG + podgląd na kadrze gry."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SS = 6
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
# nazwa: (pierwsza klatka, liczba, klocek, kotwica)
TAPES = {"level": (0, 6, 1, (-22, 72)), "cast": (6, 10, 2, (96, 180)), "pour": (16, 10, 2, (0, 66)),
         "patch": (26, 12, 2, (80, 152)), "steam": (38, 10, 2, (96, 156))}


def mix(a, b, t):
    return TOK[a] * (1 - t) + TOK[b] * t


GOO = [(.3, mix("void-2", "grace-dark", .6)), (.5, TOK["grace-dark"]), (.72, mix("grace-dark", "grace", .65)), (.88, TOK["grace"]),
       (.965, mix("grace", "bone", .4)), (9, TOK["bone"])]
STEAM = [(.32, mix("panel", "grace-dark", .5)), (.5, mix("ash-light", "grace-dark", .45)), (.71, mix("steel-dark", "grace", .42)),
         (.88, mix("steel", "grace", .36)), (9, mix("steel", "bone", .6))]
GLOW = [(.7, mix("grace", "bone", .6)), (9, TOK["bone"])]
LIQ = [(.42, mix("void-2", "grace-dark", .55)), (.58, TOK["grace-dark"]), (.74, mix("grace-dark", "grace", .5)), (9, TOK["grace"])]
GLASS = [(.5, TOK["void"]), (.7, mix("void", "grace-dark", .16)), (9, mix("void", "grace-dark", .26))]
BLOT = np.random.default_rng(4).random((40, 40))
RAMP = {1: GOO, 2: STEAM, 3: GLOW, 5: LIQ, 6: GLASS, 7: [(.7, TOK["grace"]), (.84, mix("grace", "bone", .5)), (9, TOK["bone"])]}


def sh(a, dx, dy, fill=False):
    o = np.roll(a, (dy, dx), (0, 1))
    if dy > 0: o[:dy] = fill
    if dy < 0: o[dy:] = fill
    if dx > 0: o[:, :dx] = fill
    if dx < 0: o[:, dx:] = fill
    return o


def near8(m):
    return sum(sh(m.astype(int), dx, dy, 0) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - m


def frame(name, i):
    a = np.asarray(Image.open(RAW / f"f{i}.png").convert("RGBA")).astype(float) / 255
    px = TAPES[name][2]
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    kind = np.where(c[..., 3] > .5, np.round(c[..., 1] * 8), 0).astype(int)
    n = np.stack([(kind == k).mean(-1) for k in range(8)], -1)
    n[..., 3] *= 1.6                                                         # cienkie światło w szwie nie ginie w siatce
    on = (n[..., 1:].sum(-1) >= .5)
    who = np.where(on, n[..., 1:].argmax(-1) + 1, 0)
    rgb = np.zeros((h, w, 3))
    for y, x in zip(*np.nonzero(who)):
        m = kind[y, x] == who[y, x]
        lum = c[y, x, m, 0].mean() if m.any() else .6
        if who[y, x] == 5:
            lum += (BLOT[y // 3, x // 3] - .6) * .34                          # stałe plamy jak w płynie pułapki
        rgb[y, x] = next(col for t, col in RAMP.get(who[y, x], GOO) if lum < t)
    if name == "level":
        for x in (2, 19):                                                    # wąskie okna przy prętach (kratki 84 i 101 pułapki)
            for y in range(3, 45):
                wet = (who[y, 5:17] == 5).any()
                who[y, x], rgb[y, x] = (5, LIQ[0][1]) if wet else (6, GLASS[2][1])
        solid = np.isin(who, (5, 6, 7))
        liq = np.isin(who, (5, 7))
        top = liq & sh(who == 6, 0, 1)                                       # lustro cieczy: jasna kreska
        rgb[top] = mix("grace", "bone", .45)
        inner = solid & sh(solid, 2, 0) & ~sh(solid, 4, 0)                   # refleks z lewej jak w kolbie pułapki
        rgb[inner & (who == 6)] = mix("ash-light", "grace-dark", .35)
        rgb[inner & (who == 5)] = TOK["grace"]
    else:
        solid = who > 0
        solid &= ~((near8(solid) <= 1) & (who != 3))
    out = np.zeros((h, w, 4), np.uint8)
    out[solid, :3] = np.round(rgb[solid])
    out[solid, 3] = 255
    if name != "level":
        out[solid & (who == 2), 3] = 210 if name != 'steam' or i < 45 else 160                                     # para lekko prześwituje
        big = solid & (near8(solid) >= 3)
        ring = (sh(big, 1, 0) | sh(big, -1, 0) | sh(big, 0, 1) | sh(big, 0, -1)) & ~solid
        out[ring] = (*TOK["void"].astype(int), 255)
    return Image.fromarray(out).resize((w * px, h * px), Image.NEAREST)


FR = {}
for name, (start, n, px, _) in TAPES.items():
    FR[name] = [frame(name, start + k) for k in range(n)]
    w, h = FR[name][0].size
    strip = Image.new("RGBA", (w * n, h))
    for k, im in enumerate(FR[name]):
        strip.paste(im, (w * k, 0))
    strip.save(OUT / f"ability_ecto_still_{name}.png", optimize=True)
    a = np.asarray(strip).astype(int)
    v = a[..., 3] > 0
    gold = int((v & (a[..., 0] > a[..., 2] + 15) & (a[..., 1] > a[..., 2] + 6) & (a[..., 0] >= a[..., 1])).sum())
    e = [int((np.asarray(im)[[0, -1], :, 3] > 0).sum() + (np.asarray(im)[:, [0, -1], 3] > 0).sum()) for im in FR[name]]
    print(name, (w, h), n, "złote px", gold, "barw", len(np.unique(a[v][:, :3], axis=0)), "px na krawędzi", e)

# --- podgląd: trzy pułapki co 203 px, środkowa odpala; lewa uszkodzona, prawa zepsuta
BG = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
W, H = 680, 300
floor = BG.crop((380, 580, 380 + W, 580 + H))
half = lambda p: Image.open(OUT / p).convert("RGBA").crop((0, 0, 240, 240)).resize((120, 120), Image.NEAREST)
SELF, DMG, BRK = half("trap_v3_ecto_still.png"), half("trap_states_ecto_mist_compressor_damaged.png"), half("trap_states_ecto_soul_separator_broken.png")
MIST, SOUL = half("trap_v3_mist_compressor.png"), half("trap_v3_soul_separator.png")
F = [(137, 250), (340, 250), (543, 250)]


def at(im, name, k, pos, flip=False, hold=False):
    n = TAPES[name][1]
    if k < 0 or (k >= n and not hold):
        return
    f, (ax, ay) = FR[name][min(k, n - 1)], TAPES[name][3]
    if flip:
        f, ax = f.transpose(Image.FLIP_LEFT_RIGHT), f.width - ax
    x, y = pos[0] - ax, pos[1] - ay
    im.alpha_composite(f.crop((max(0, -x), max(0, -y), f.width, f.height)), (max(0, x), max(0, y)))


def scene(t):
    """t w klatkach 14 kl./s; t < 0: ładowanie kolby (po jednym poziomie)."""
    im = floor.copy()
    jolt = (0, -2, 2, -2, 0)[t - 7] if 7 <= t < 12 else 0
    for tr, (x, y), dx in ((MIST if t >= 11 else DMG, F[0], 0), (SELF, F[1], 0), (SOUL if t >= 9 else BRK, F[2], jolt)):
        im.alpha_composite(tr, (x - 60 + dx, y - 118))
    at(im, "level", 6 + t if t < 0 else max(0, 5 - t), F[1])
    p = (F[1][0] + 20, F[1][1] - 106)
    at(im, "steam", t - 7, F[2])
    at(im, "patch", t - 6, F[0])
    at(im, "patch", t - 6, F[2])
    at(im, "pour", t - 3, p)
    at(im, "pour", t - 3, p, True)
    at(im, "cast", t, F[1])
    return im


seq = {t: scene(t) for t in range(-6, 20)}
show = [-5, -2, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19]
sheet = Image.new("RGBA", (W * 3, (H + 6) * 6), (0, 0, 0, 255))
for k, t in enumerate(show):
    sheet.paste(seq[t], (W * (k % 3), (H + 6) * (k // 3)))
sheet.convert("RGB").save(PRE / "podglad.png")
x3 = Image.new("RGBA", (2040, 1800))
for k, t in enumerate((3, 10)):
    x3.paste(seq[t].resize((2040, 900), Image.NEAREST), (0, 900 * k))
x3.convert("RGB").save(PRE / "podglad_x3.png")
tas = Image.new("RGBA", (1920, 52 * 3 + 192 + 96 + 176 * 2 + 40), (0x1b, 0x1a, 0x1d, 255))
y = 0
for name in TAPES:
    s = 3 if name == "level" else 1
    for k, f in enumerate(FR[name]):
        tas.alpha_composite(f.resize((f.width * s, f.height * s), Image.NEAREST).crop((0, 0, min(f.width * s, 1920 - k * f.width * s), f.height * s))
                            if k * f.width * s < 1920 else Image.new("RGBA", (1, 1)), (min(k * f.width * s, 1919), y))
    y += FR[name][0].height * s + 8
tas.convert("RGB").save(PRE / "tasmy.png")
gif = [seq[t].convert("RGB") for t in seq]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=[350] * 6 + [71] * 19 + [900], loop=0)
