#!/usr/bin/env python3
"""pack.py <surowe> <katalog podglądu> – siatka komórek, stopnie szarości soli z tokenów, obrys, ×2, taśmy + podgląd."""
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


def mix(a, b, t):
    return TOK[a] * (1 - t) + TOK[b] * t


# szara sól: chłodne cienie, na grzbiecie kość (ta sama co w kopczyku pompy)
MASS = [(.24, TOK["ash-light"]), (.42, mix("ash-light", "steel-dark", .6)), (.58, TOK["steel-dark"]), (.72, mix("steel-dark", "steel", .55)),
        (.86, TOK["steel"]), (9, mix("steel", "bone", .55))]
GRAIN = [(.3, TOK["steel-dark"]), (.55, TOK["steel"]), (.75, mix("steel", "bone", .5)), (9, TOK["bone"])]
CRUST = [(.5, mix("ash-light", "steel-dark", .7)), (.66, TOK["steel-dark"]), (.78, mix("steel-dark", "steel", .6)), (9, mix("steel", "bone", .4))]
DUST = np.random.default_rng(25).random((80, 192))
TAPES = {"cast": (0, 8, (120, 68)), "wave": (8, 10, (0, 80)), "crust": (18, 8, (0, 32))}


def pick(ramp, lum):
    return next(c for t, c in ramp if lum < t)


def sh(a, dx, dy, wrap, fill=False):
    o = np.roll(a, (dy, dx), (0, 1))
    if dy > 0:
        o[:dy] = fill
    if dy < 0:
        o[dy:] = fill
    if not wrap and dx > 0:
        o[:, :dx] = fill
    if not wrap and dx < 0:
        o[:, dx:] = fill
    return o


def frame(tape, i):
    a = np.asarray(Image.open(RAW / f"f{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    on = c[..., 3] > .5
    kind = np.where(on, np.round(c[..., 1] * 5), 0).astype(int)              # 1 masa, 3 ziarno, 5 strumień
    wrap = tape != "cast"
    n = {k: (kind == k).mean(-1) for k in (1, 3, 5)}
    who = np.where(n[3] >= .34, 3, np.where(n[5] >= .4, 5, np.where(n[1] + n[3] * .6 >= .5, 1, 0)))
    hgt = np.zeros((h, w))
    rgb = np.zeros((h, w, 3))
    for y, x in zip(*np.nonzero(who)):
        m = kind[y, x] == who[y, x]
        lum, hgt[y, x] = c[y, x, m, 0].mean(), c[y, x, m, 2].mean() * 40
        if who[y, x] == 1 and tape != "crust":
            lum += np.clip((hgt[y, x] - 9) / 28, -.26, .1) - .03              # grzbiet jasny, podstawa w cieniu
            lum += (DUST[y, x] - .5) * .26                                   # ziarnistość: sól, nie lód
        if who[y, x] == 5:
            lum += .22 if x % 3 else -.02                                    # smugi strumienia
        rgb[y, x] = pick(GRAIN if who[y, x] == 3 else CRUST if tape == "crust" else MASS, lum)
    solid = who > 0
    # masa: wyrzuć sierotki 1–2 komórkowe
    near = sum(sh(solid.astype(int), dx, dy, wrap, 0) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - solid
    drop = (who == 1) & (near <= 2)
    solid &= ~drop
    # jasny brzeg od światła (góra/lewo) na masie
    if tape != "crust":
        rim = solid & (who == 1) & ~sh(solid, 0, 1, wrap) & (hgt > 4) & (np.arange(w) % 5 != 2)
        rgb[rim] = TOK["bone"]
    out = np.zeros((h, w, 4), np.uint8)
    out[solid, :3] = np.round(rgb[solid])
    out[solid, 3] = 255
    if tape == "crust":
        out[solid & (who == 1), 3] = 150                                     # cienki nalot: posadzka prześwituje
    else:
        big = solid & (near >= 4)
        ring = (sh(big, 1, 0, wrap) | sh(big, -1, 0, wrap) | sh(big, 0, 1, wrap) | sh(big, 0, -1, wrap)) & ~solid
        out[ring] = (*TOK["void"].astype(int), 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


FR = {}
for name, (start, n, _) in TAPES.items():
    FR[name] = [frame(name, start + k) for k in range(n)]
    w, h = FR[name][0].size
    strip = Image.new("RGBA", (w * n, h))
    for k, im in enumerate(FR[name]):
        strip.paste(im, (w * k, 0))
    strip.save(OUT / f"ability_salt_pump_{name}.png", optimize=True)
    a = np.asarray(strip).astype(int)
    v = a[..., 3] > 0
    gold = int((v & (a[..., 0] > a[..., 2] + 15) & (a[..., 1] > a[..., 2] + 6)).sum())
    kol = len(np.unique(a[v], axis=0))
    brzeg = [int((np.asarray(im)[0, :, 3] > 0).sum() + (0 if name != "cast" else (np.asarray(im)[:, [0, -1], 3] > 0).sum())) for im in FR[name]]
    print(name, strip.size, "złote px", gold, "barw", kol, "px na krawędzi klatki", brzeg)

# --- podgląd: kadr gry z czystą pompą
BG = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png")
FEET_Y, PUMP = 422, (1112, 556)
game = Image.open(BG).convert("RGBA").crop((0, 0, 1400, 640))
pump = Image.open(OUT / "trap_v3_salt_pump.png").convert("RGBA").resize((120, 120), Image.NEAREST)
MUZ = (PUMP[0] - 33, PUMP[1] - 24)
MOB = game.crop((292, 318, 376, 426))
_g = np.asarray(MOB).astype(int)
MOB.putalpha(Image.fromarray((((_g[..., 0] > _g[..., 1] + 14) | (_g[..., 0] > 95)) * 255).astype(np.uint8)))


def at(im, name, k, pos, layer_n=1):
    if 0 <= k < len(FR[name]):
        ax, ay = TAPES[name][2]
        x, y = pos[0] - ax, pos[1] - ay
        f = FR[name][k]
        im.alpha_composite(f.crop((max(0, -x), 0, f.width, f.height)), (max(0, x), y))


def scene(t):
    """t w klatkach 14 kl./s: cast od 0, fala od 2, nalot od 6 (3 kl./s)."""
    im = game.copy()
    for x in range(0, 1400, 384):
        if t >= 6:
            at(im, "crust", int((t - 6) / 14 * 3), (x, FEET_Y))
    back = 0 if t < 5 else min(12, 6 * (int(t) - 4))                         # stwory odjeżdżają o krok (w grze robi to kod)
    for x in (750, 890, 1030, 1170):
        im.alpha_composite(MOB, (x - 38, 318 - back))
    im.alpha_composite(pump, (PUMP[0] - 60, PUMP[1] - 118))
    at(im, "cast", int(t), MUZ)
    for x in range(0, 1400, 384):
        at(im, "wave", int(t) - 2, (x, FEET_Y))
    return im


seq = [scene(t) for t in range(14)] + [scene(6 + 14 / 3 * k) for k in range(2, 9)]
crop = lambda im: im.crop((720, 300, 1400, 620))
sheet = Image.new("RGBA", (2040, 4 * 330), (0x1b, 0x1a, 0x1d, 255))
for n, t in enumerate((1, 2, 3, 4, 5, 6, 7, 9, 11, 14, 16, 18)):
    sheet.paste(crop(seq[t]), (680 * (n % 3), 330 * (n // 3)))
sheet.convert("RGB").save(PRE / "podglad.png")
big = Image.new("RGBA", (1980, 1890))
for n, t in enumerate((2, 3, 5, 6)):
    big.paste(seq[t].crop((960, 300, 1290, 615)).resize((990, 945), Image.NEAREST), (990 * (n % 2), 945 * (n // 2)))
big.convert("RGB").save(PRE / "podglad_x3.png")
seq[5].convert("RGB").save(PRE / "sala_1do1.png")
rows = [(n, im) for n in TAPES for im in [Image.open(OUT / f"ability_salt_pump_{n}.png")]]
tas = Image.new("RGBA", (1920, 160 + 256 + 128), (0x1b, 0x1a, 0x1d, 255))
tas.alpha_composite(rows[0][1], (0, 0))
for k in range(10):
    tas.alpha_composite(FR["wave"][k], (384 * (k % 5), 160 + 128 * (k // 5)))
for k in range(8):
    tas.alpha_composite(FR["crust"][k], (384 * (k % 5), 416 + 64 * (k // 5)))
tas.convert("RGB").save(PRE / "tasmy.png")
gif = [crop(s).convert("RGB") for s in seq]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=[71] * 14 + [333] * 7, loop=0)
