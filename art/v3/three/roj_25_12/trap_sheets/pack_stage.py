#!/usr/bin/env python3
"""python3 pack_stage.py <surowe rendery> → assets/sprites/v3/roj/trap_sheets_stage_{mech,tesla,ecto,seal}.png (1548×1080, komórka 4 px)

Komórka bierze dominującą część i jej średnie światło; ton z rampy materiału (tokeny i tony pomiędzy), na to barwa rodziny,
mgła głębi, snop lampy i przyciemnienie pod drukiem karty."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, S, PX = 387, 270, 4, 4
GAME = ROOT / "assets/sprites/v3/roj"


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


def up(name, top=.8):                                   # od czerni do `name`
    return [C["void-deep"]] + [mix("void", name, top * t) for t in (.0, .16, .34, .54, .76, 1)]


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .7)]
STEEL = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5)]
STONE = [C["void-deep"], C["iron-shadow"], C["void"], mix("void", "void-2", .6), C["void-2"], C["wall-seam"], C["panel"]]
WOOD = [C["void-deep"], C["void"], mix("void", "gold-dark", .1), mix("void", "gold-dark", .2), mix("void-2", "gold-dark", .32),
        mix("panel", "gold-dark", .42), mix("panel", "flesh-dark", .6)]
RAMP = {1: STONE, 2: IRON, 3: STEEL, 4: up("gold-dark", 1), 5: WOOD, 6: STONE, 9: up("scab", 1), 10: up("flesh", .72), 11: up("ash-light", 1),
        12: [C["void-deep"]] * 7, 13: up("gold-dark", .72), 14: up("scab", .9)}
FAM = {"mech": ("gold-dark", "gold", .5), "tesla": ("volt-dark", "volt", .85), "ecto": ("grace-dark", "grace", .8), "seal": ("scab", "blood", .75)}


def noise(cell, seed):
    g = np.random.default_rng(seed).random((H // cell + 2, W // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC)) - .5


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = a[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def load(raw, kind, name):
    a = np.asarray(Image.open(raw / f"{kind}_{name}.png").convert("RGB")).astype(float)
    return a.reshape(H, S, W, S, 3).swapaxes(1, 2).reshape(H, W, S * S, 3)


def stage(raw, kind):
    I, A, K, F = (load(raw, kind, k) for k in ("id", "lamp", "key", "glow"))
    key = I[..., 0] * 256 + I[..., 1]
    dom = np.median(np.sort(key, 2)[..., S * S // 2 - 1:S * S // 2 + 1], 2) // 1
    m = key == np.where((key == dom[..., None]).any(2), dom, key[..., 5])[..., None]
    n = m.sum(2)
    avg = lambda a: (a * m).sum(2) / n
    part, mat, z = avg(I[..., 0]).round().astype(int), avg(I[..., 1]).round().astype(int), avg(I[..., 2]) / 255 * 320
    lamp, sun, glow = avg(A[..., 0]) / 255, avg(K[..., 0]) / 255, avg(F[..., 0]) / 255
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy, 0), shift(z, dx, dy, 0.)
        line |= (q > 0) & (q != part) & (z - zq > 4)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= (q != part) & (zq - z > 2)
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    far = np.clip((z - 90) / 170, 0, 1)
    t = 1.45 + sun * 2.3 * (1 - .25 * far) + np.clip(lamp, 0, 1) ** .8 * 2.6 * (1 - .35 * far)
    t += (noise(18, 3) * 1.0 + noise(5, 5) * .55 + noise(1, 7) * .35) * np.where(np.isin(mat, [1, 5, 6]), 1, .6)
    t += np.where((mat == 5) & (z < 100), .9, 0)               # deski jaśniej, żeby podstawa pułapki miała tło
    t += np.where(rim, .9, 0) * (1 - .4 * far) - np.where(line, 1.7, 0) * (1 - .5 * far)
    # pod drukiem karty (x > 1000 px) i na brzegach ciemniej, za pułapką bez kontrastu
    side = np.clip((xx - 236) / 34, 0, 1)
    edge = np.clip(np.hypot((xx - 136) / 190, (yy - 140) / 165) - .62, 0, 1)
    t -= side * 1.3 + edge * 1.9
    idx = np.clip(np.round(t), 0, 6).astype(int)
    out = np.zeros((H, W, 3))
    for k, ramp in RAMP.items():
        out[mat == k] = np.array(ramp)[idx[mat == k]]
    lo, hi, amp = FAM[kind]
    g = np.round(np.clip(glow * amp * (1 - .75 * side), 0, .62) * 10 + noise(3, 9) * .8) / 10
    g = np.clip(g, 0, .62)[..., None] * np.where(line, .4, 1)[..., None]
    out = out * (1 - g * .55) + C[lo] * g * .8
    # szkło i łuki rodziny
    s = mat == 7
    e = np.zeros((H, W))
    for d in range(1, 6):
        e += np.minimum(np.minimum(shift(part, d, 0, 0) == part, shift(part, -d, 0, 0) == part), 1)
    v = e / 5 + noise(8, 21) * .9 + noise(3, 22) * .5 - side * .8
    ramp = {"ecto": [mix("void", lo, .55), mix("void", lo, .85), C[lo], mix(lo, hi, .45)], "tesla": [C[hi], C[hi], C[hi], C[hi]],
            "seal": [C["scab"], C["scab"], mix("scab", "blood", .5), mix("scab", "blood", .8)], "mech": [C[lo]] * 4}[kind]
    out[s] = np.array(ramp)[np.clip((v * 3.4).astype(int), 0, 3)][s]
    out[mat == 8] = C["bone"]
    # snop lampy: płaskie stopnie, nad blatem
    d = yy - 58
    cone = np.clip(1 - np.abs(xx - 136) / (24 + d * .62), 0, 1) * np.clip(d / 6, 0, 1) * np.clip(1 - d / 175, 0, 1)
    cone = np.round((cone + noise(20, 31) * .16) * 5) / 5
    k = (np.clip(cone, 0, 1) * np.where(mat == 8, 0, .15))[..., None]
    out = out * (1 - k) + mix("flesh-dark", "bone-shade", .3) * k
    halo = np.clip(1 - np.hypot(xx - 136, (yy - 58) * 1.2) / 26, 0, 1)
    k = (np.round(halo * 5) / 5 * np.where((mat == 8) | ((yy < 57) & (z < 60 - 0)) | (yy < 50), 0, .3))[..., None]
    out = out * (1 - k) + C["bone-shade"] * k
    im = Image.fromarray(np.clip(np.round(out), 0, 255).astype(np.uint8), "RGB")
    return im.resize((W * PX, H * PX), Image.NEAREST)


if __name__ == "__main__":
    for k in FAM:
        im = stage(Path(sys.argv[1]), k)
        im.save(GAME / f"trap_sheets_stage_{k}.png", optimize=True)
        print(k, im.size, len(im.getcolors(99999)), "barw")
