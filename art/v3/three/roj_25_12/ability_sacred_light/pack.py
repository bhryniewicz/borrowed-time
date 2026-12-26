#!/usr/bin/env python3
"""pack.py <surowe> <katalog podglądu> – siatka komórek, stopnie stali i kości, kontur, ×2, taśmy + podgląd na kadrze gry."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT, SS = REPO / "assets/sprites/v3/roj", 6
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
TAPES = {"cast": (0, 10), "rays": (10, 8), "hit": (18, 9)}
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32


def mix(a, b, t):
    return TOK[a] * (1 - t) + TOK[b] * t


# biel błysku: jasna stal podniesiona do bieli (kość sama jest zbyt różowa)
WHITE = mix("steel", "bone", .8) * .5 + 255 * .5 * np.array([.95, .97, 1.])
METAL = [(.2, TOK["wall-seam"]), (.34, TOK["panel"]), (.48, TOK["ash-light"]), (.62, mix("ash-light", "steel-dark", .6)), (.78, TOK["steel-dark"]), (9, TOK["steel"])]
LIGHT = [(.6, TOK["steel-dark"]), (.7, TOK["steel"]), (.85, mix("steel", "bone", .5)), (9, WHITE)]
EYE = [(.1, TOK["void-deep"]), (.3, TOK["panel"]), (.78, TOK["steel"]), (.9, mix("steel", "bone", .4)), (9, WHITE)]


def pick(ramp, v):
    return next(c for t, c in ramp if v < t)


def near(m, k=1):
    o = np.zeros_like(m)
    p = np.pad(m, k)
    for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
        o |= np.roll(p, (dy, dx), (0, 1))[k:-k, k:-k]
    return o


def frame(i):
    a = np.asarray(Image.open(RAW / f"f{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    kind = np.where(c[..., 3] > .5, np.round(c[..., 1] * 8), 0).astype(int)
    out = np.zeros((h, w, 4), np.uint8)
    solid = np.zeros((h, w), bool)
    need = {1: .5, 2: .4, 3: .5, 4: .34, 5: .4, 6: .4, 7: .5}
    for y in range(h):
        for x in range(w):
            if not kind[y, x].any():
                continue
            n = np.bincount(kind[y, x], minlength=8) / kind.shape[2]
            k = next((q for q in (6, 5, 4, 2, 1, 7, 3) if n[q] >= need[q]), 0)
            if not k and n[1:7].sum() >= .5:
                k = int(n[1:7].argmax()) + 1
            if not k:
                continue
            m = kind[y, x] == k
            lum, b = c[y, x, m, 0].mean(), c[y, x, m, 2].mean()
            if k == 3:                                               # mrok: trzy stopnie krycia, brzeg w kratkę
                lv = int(min(b * 3 + BAY[y % 4, x % 4], 3))
                out[y, x] = (*TOK["void-deep"].astype(int), (0, 70, 130, 175)[lv])
            elif k == 7:                                             # światło na posadzce: półprzezroczysta stal
                lv = int(min(b * 4 + .45, 4))                        # równe pasy, bez kratki (skala 3 = klocek 6 px)
                out[y, x] = (*np.round(mix("steel", "bone", .3) if lv < 3 else WHITE).astype(int), (0, 34, 68, 112, 160)[max(lv, 0)])
            else:
                col = pick({1: METAL, 4: LIGHT, 5: EYE}[k], lum) if k in (1, 4, 5) else TOK["void-deep"] if k == 2 else TOK["alarm"]
                out[y, x] = (*np.round(col).astype(int), 255)
                solid[y, x] = True
    ring = near(solid) & ~solid
    out[ring] = (*TOK["void"].astype(int), 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


FR = {}
for name, (start, n) in TAPES.items():
    FR[name] = [frame(start + k) for k in range(n)]
    w, h = FR[name][0].size
    strip = Image.new("RGBA", (w * n, h))
    for k, im in enumerate(FR[name]):
        strip.paste(im, (w * k, 0))
    strip.save(OUT / f"ability_sacred_light_{name}.png", optimize=True)
    a = np.asarray(strip).astype(int)
    v = a[..., 3] > 0
    gold = int((v & (a[..., 0] > a[..., 2] + 15) & (a[..., 1] > a[..., 2] + 6)).sum())
    edge = [int((np.asarray(f)[[0, -1], :, 3] > 0).sum() + (np.asarray(f)[:, [0, -1], 3] > 0).sum()) for f in FR[name]]
    print(name, strip.size, "klatka", (w, h), "złote px", gold, "barw", len(np.unique(a[v], axis=0)), "px na krawędzi", edge)

# --- podgląd: kadr gry, pułapka v3 w miejscu starej
BG = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png")
game = Image.open(BG).convert("RGBA").crop((0, 0, 1400, 1080))
T = (640, 622)                                                       # róg pułapki 120×120
clean = game.crop((780, 740, 860, 800)).resize((150, 130), Image.NEAREST)
game.paste(game.crop((740, 616, 860, 746)), (632, 616))              # łatka z pustej posadzki obok
trap = [f for k in range(8) for f in [Image.open(OUT / "trap_v3_sacred_light_work.png").convert("RGBA").crop((k * 240, 0, k * 240 + 240, 240)).resize((120, 120), Image.NEAREST)]]
idle = Image.open(OUT / "trap_v3_sacred_light.png").convert("RGBA").resize((120, 120), Image.NEAREST)
MUZ, FEET = (T[0] + 78, T[1] + 29), (T[0] + 56, T[1] + 108)
MOB = Image.open(OUT / "mob_brute_idle.png").convert("RGBA").crop((0, 0, 160, 160))
MOBS = [(570, 424), (710, 424), (850, 424)]                          # stopy


def put(im, f, x, y):
    im.alpha_composite(f.crop((max(0, -x), max(0, -y), f.width, f.height)), (max(0, x), max(0, y)))


def scene(t):
    im = game.copy()
    if 1 <= t <= 4:                                                  # chwila ciemności (w grze: kod)
        im = Image.blend(im, Image.new("RGBA", im.size, (13, 12, 15, 255)), (0, .2, .4, .5, .5)[t])
    if 0 <= t - 5 < 8:
        f = FR["rays"][t - 5]
        f = f.resize((f.width * 3, f.height * 3), Image.NEAREST)
        put(im, f, FEET[0] - f.width // 2, FEET[1] - f.height // 2)
    put(im, idle, *T)
    for x, y in MOBS:
        put(im, MOB, x - 80, y - 160)
    if 0 <= t < 10:
        put(im, FR["cast"][t], MUZ[0] - 96, MUZ[1] - 80)
    for x, y in MOBS:
        if 0 <= t - 6 < 9:
            put(im, FR["hit"][t - 6], x - 32, y - 128 - 60)
    if t == 5:                                                       # krótki błysk całej sali (w grze: kod)
        im = Image.blend(im, Image.new("RGBA", im.size, (*np.round(WHITE).astype(int), 255)), .22)
    return im


seq = [scene(t) for t in range(16)]
sheet = Image.new("RGBA", (1950, 2228))
for n, t in enumerate((0, 1, 3, 4, 5, 6, 7, 8, 9, 10, 12, 14)):
    sheet.paste(seq[t].crop((390, 220, 1040, 777)), (650 * (n % 3), 557 * (n // 3)))
sheet.convert("RGB").save(PRE / "podglad.png")
big = Image.new("RGBA", (1800, 1440))
for n, t in enumerate((1, 3, 4, 5, 6, 8)):
    big.paste(seq[t].crop((608, 566, 808, 746)).resize((600, 540), Image.NEAREST), (600 * (n % 3), 540 * (n // 3)))
for k in range(9):
    f = Image.new("RGBA", (64, 96), (0x1b, 0x1a, 0x1d, 255))
    f.alpha_composite(FR["hit"][k])
    big.paste(f.resize((192, 288), Image.NEAREST), (198 * k + 8, 1100))
big.convert("RGB").save(PRE / "podglad_x3.png")
seq[6].convert("RGB").save(PRE / "sala_1do1.png")
gif = [s.crop((240, 200, 1200, 860)).convert("RGB").quantize(128, dither=0) for s in seq + [scene(99)] * 1]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=[71] * 16 + [900], loop=0)
