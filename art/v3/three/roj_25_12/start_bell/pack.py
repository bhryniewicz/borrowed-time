#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> → assets/sprites/v3/roj/start_bell_{idle,hover,press,locked}.png (klatka 240×300)

Komórka 2×2 px bierze dominującą część i jej średnie światło; ton z rampy materiału (tokeny i tony pomiędzy)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, S = 120, 150, 8
GAME = ROOT / "assets/sprites/v3/roj"


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
STEEL = [C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6), C["flesh-dark"]]
STONE = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "panel", .5), C["panel"], mix("panel", "ash-light", .5)]
BRASS = [C["void"], mix("void", "gold-dark", .2), mix("void", "gold-dark", .4), mix("void", "gold-dark", .6),
         mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .6)]
BELL = [C["void"], mix("void", "gold-dark", .16), mix("void", "gold-dark", .34), mix("void", "gold-dark", .54),
        mix("void", "gold-dark", .76), C["gold-dark"], mix("gold-dark", "gold", .5)]
CLOTH = [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .4), mix("scab", "blood", .6)]
DARK = [C["void-deep"]] * 7
GRIP = [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], mix("blood", "alarm", .5), C["alarm"]]
MARK = [mix("scab", "flesh-dark", .4)] * 7
RAMP = {1: IRON, 2: BRASS, 3: STONE, 4: CLOTH, 7: BELL, 8: DARK, 9: MARK, 10: STEEL, 12: GRIP}


def noise(cell, seed):
    g = np.random.default_rng(seed).random((H // cell + 2, W // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC)) - .5


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = a[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def load(raw, kind, name):
    a = np.asarray(Image.open(raw / f"{kind}_{name}.png").convert("RGBA")).astype(float)
    return a.reshape(H, S, W, S, 4).swapaxes(1, 2).reshape(H, W, S * S, 4)


LAMP = {"idle": .45, "hover": .8, "locked": 0, "press0": .8, "press1": 1, "press2": 1, "press3": 1, "press4": .9, "press5": .7, "press6": .6, "press7": .45}
PLATE = (1, 2)                                                        # rama i blacha (pierwsze części sceny)
WAVE = {"press2": [(33, 1), (37, 1)], "press3": [(37, 1), (42, .5)], "press4": [(41, .5)]}      # łuki dźwięku: promień, siła


def sprite(raw, kind):
    I, L, E = (load(raw, kind, k) for k in ("id", "lit", "ember"))
    part, mat = np.zeros((H, W), int), np.zeros((H, W), int)
    z, lum, emb = np.ones((H, W)) * 999, np.zeros((H, W)), np.zeros((H, W))
    for y in range(H):
        for x in range(W):
            c = I[y, x]
            on = c[:, 3] > 128
            if on.mean() < .42:
                continue
            v, k = np.unique(c[on, 0], return_counts=True)
            sig = on & (c[:, 1] == 6)
            p = c[sig, 0][0] if sig.mean() > .42 else v[k.argmax()]
            m = on & (c[:, 0] == p)
            part[y, x], mat[y, x], z[y, x] = p, c[m, 1][0], c[m, 2].mean()
            lum[y, x], emb[y, x] = L[y, x][m, 0].mean() / 255, E[y, x][m, 0].mean() / 255
    on = part > 0
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy, 0), shift(z, dx, dy, 999.)
        line |= on & (q > 0) & (q != part) & (z - zq > 3.2)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (zq - z > 1.5)
    t = np.clip(lum * 1.02, 0, 1) ** .9 * 5.6
    wear = noise(9, 3) * 1.5 + noise(3, 5) * 1.0 + noise(1, 7) * .5
    drip = np.asarray(Image.fromarray(np.random.default_rng(9).random((12, W)).astype(np.float32)).resize((W, H), Image.BICUBIC)) - .5
    t += np.where(np.isin(mat, [4, 12]), 0, wear + drip * .9)
    t += np.where(rim, 1.1, 0) - np.where(line, 2.4, 0) - np.where(mat == 3, 1.2, 0)      # blacha w głębi ciemniej
    if kind == "hover":
        t += np.where(mat == 12, 1.3, 0)
    if kind == "locked":
        t -= .9
    idx = np.clip(np.round(t), 0, 6).astype(int)
    out = np.zeros((H, W, 4))
    for k, ramp in RAMP.items():
        out[mat == k, :3] = np.array(ramp)[idx[mat == k]]
    lamp = LAMP[kind]
    red = np.round(np.clip(emb * .8 * lamp, 0, .4) * 9) / 9
    k = on & ~line & (mat != 5)
    out[k, :3] = out[k, :3] * (1 - red[k, None] * .6) + C["blood"] * red[k, None] * .75
    # pole napisu: emalia bez światła sceny (stałe we wszystkich klatkach), brudne brzegi
    yy, xx = np.where(mat == 11)
    x0, x1, y0, y1 = xx.min(), xx.max(), yy.min(), yy.max()
    d = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy)) + noise(3, 21)[yy, xx] * 3.2
    enam = [mix("flesh-dark", "flesh", .5), C["flesh"], C["bone-shade"]] if kind != "locked" else [C["panel"], mix("panel", "flesh-dark", .35), mix("panel", "flesh-dark", .6)]
    out[yy, xx, :3] = np.array(enam)[np.digitize(d, [.4, 1.8])]
    out[yy[yy == y0], xx[yy == y0], :3] = C["void"]                    # cień ramy
    # lampa
    for p in np.unique(part[mat == 5]):
        yy, xx = np.where(part == p)
        d = np.abs(xx - xx.mean()) / max(np.ptp(xx) / 2, 1) * .9 + (yy.max() - yy) / max(np.ptp(yy), 1) * .8 + noise(2, 11)[yy, xx] * .7
        ramp = [mix("alarm", "bone", .35), C["alarm"], C["blood"], C["scab"]] if lamp > .6 else [C["blood"], C["blood"], C["scab"], C["scab-dark"]] if lamp else [C["scab-dark"], C["scab-deep"], C["scab-deep"], C["void"]]
        out[yy, xx, :3] = np.array(ramp)[np.clip((d * 2.6).astype(int), 0, 3)]
    sig = mat == 6
    out[sig, :3] = mix("void", "scab-dark", .5) if kind not in ("press2", "press3") else C["alarm"]
    lip = shift(sig, 1, 1, False) & (mat == 7)
    out[lip, :3] = BELL[5]
    out[on, 3] = 255
    ring = np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    if kind == "hover":                                               # jasna obwódka uchwytu z okuciami
        p, near = part[mat == 12][0], np.zeros((H, W), bool)           # ucho, okucie, drewno, okucie, gałka = p-2…p+2
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            near |= shift((abs(part - p) <= 2) & on, dx, dy, False)
        out[near & ~on] = (*C["bone"], 255)
    # dźwięk: urywane łuki po obu stronach kielicha, schowane za przedmiotem
    Y, X = np.mgrid[0:H, 0:W]
    for rad, a in WAVE.get(kind, []):
        rr, th = np.hypot(X - 45, Y - 80), np.degrees(np.arctan2(np.abs(X - 45), Y - 80))
        free = (~on & ~ring) | np.isin(part, PLATE)              # tło albo blacha za dzwonem
        w = (np.abs(rr - rad) < .8) & (th > 72) & (th < 128) & ((th.astype(int) // 5) % 4 > 0) & free
        out[w] = (*(C["gold"] if a > .7 else C["gold-dark"]), 255)
    im = Image.fromarray(np.round(out).astype(np.uint8), "RGBA")
    f = np.where(mat == 11)
    print(kind, "bbox", im.getbbox(), "pole napisu px", [int(v) * 2 for v in (f[1].min(), f[0].min(), np.ptp(f[1]) + 1, np.ptp(f[0]) + 1)])
    return im.resize((W * 2, H * 2), Image.NEAREST)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    for k in ("idle", "hover", "locked"):
        sprite(raw, k).save(GAME / f"start_bell_{k}.png", optimize=True)
    strip = Image.new("RGBA", (W * 2 * 8, H * 2))
    for i in range(8):
        strip.paste(sprite(raw, f"press{i}"), (i * W * 2, 0))
    strip.save(GAME / "start_bell_press.png", optimize=True)
