#!/usr/bin/env python3
"""python3 pack.py <raw> [0,7] – rendery -> komórki 2 px w tokenach palety -> assets/sprites/v3/roj/reel_casing_boiler_*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
OUT, K, PX = ROOT / "assets/sprites/v3/roj", 4, 2       # K próbek na bok komórki, komórka PX px
W, H = 519, 1080
HOLES = {"okno": (108, 226, 302, 352), "zegar": (170, 618, 180, 48), "waluty": (112, 698, 296, 104), "zakladki": (130, 828, 262, 134)}
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
mix = lambda a, b, t: (C[a] * (1 - t) + C[b] * t).round()
C["iron-hi"] = mix("ash-light", "flesh-dark", .45)
C["blood-lo"] = mix("scab", "blood", .5)
C["core"] = mix("alarm", "gold", .45)
for i, t in enumerate((.25, .45, .65), 1):
    C[f"steam-{i}"] = mix("ash-light", "bone", t)
IRON = ["iron-shadow", "void", "void-2", "wall-seam", "panel", "panel", "ash-light", "iron-hi"]
RAMP = {1: IRON, 2: ["scab-deep", "gold-dark", "gold-dark", "gold-dark", "gold"], 3: ["scab-dark", "scab", "blood-lo", "blood", "blood"],
        4: ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2"], 5: ["flesh-dark", "flesh", "flesh", "bone-shade"], 6: ["void"], 7: ["blood"],
        8: ["void-deep"], 9: ["scab-deep", "scab-dark", "scab", "scab", "blood-lo", "blood"], 12: ["void-2", "ash-light", "flesh-dark", "flesh-dark", "flesh", "bone-shade"],
        13: ["flesh"], 14: ["iron-shadow", "void", "void-2", "wall-seam", "wall-seam", "panel", "ash-light"], 15: ["blood"]}
GAIN = {1: .97, 2: 1.0, 3: .98, 4: .95, 5: 1.1, 9: .95, 12: 1.0, 14: 1.12}
GRAIN = {1: .34, 2: .12, 3: .24, 4: .3, 9: .26, 12: .2, 14: .36}
HOT = ["scab-deep", "scab-dark", "scab", "blood-lo", "blood"]
FLAT = (5, 6, 7, 10, 11, 13, 15)
HEAT = [.12, .3, .5, .66, .8, .9, 1, 1]                 # żar klatek 0–7
h, w = H // PX, 260


def noise(seed, sy, sx=None, soft=True):
    """Szum wygładzony, stały między klatkami."""
    sx = sx or sy
    a = np.random.default_rng(seed).random((h // sy + 2, w // sx + 2))
    im = Image.fromarray((a * 255).astype(np.uint8)).resize(((w // sx + 2) * sx, (h // sy + 2) * sy), Image.BILINEAR if soft else Image.NEAREST)
    return np.asarray(im)[:h, :w] / 255.0


GR = .45 * noise(3, 9, 7) + .35 * noise(4, 3) + .2 * noise(5, 1, soft=False) - .5
BAYER = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47, (h // 4 + 1, w // 4 + 1))[:h, :w]


def shift(a, dx, dy):
    return np.roll(a, (dy, dx), (0, 1))


def load(raw, i, p):
    a = np.asarray(Image.open(raw / f"c_{i}_{p}.png").convert("RGB")).astype(int)
    return a.reshape(h, K, w, K, 3).swapaxes(1, 2).reshape(h, w, K * K, 3)


def blur(a, r):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))) / 255.0


def fire(i, heat, mat):
    """Żar rusztu i szkła: szum przesuwany w górę, próg wg ciepła."""
    n = .55 * np.roll(noise(11, 10, 7), -i * 5, 0) + .45 * np.roll(noise(12, 5, 4), -i * 9, 0)
    y = np.mgrid[0:h, 0:w][0] * PX
    base = np.where(mat == 11, .30 + .10 * (y > 510), (y - 982) / 78 * .42)
    level = np.where(mat == 11, np.clip((575 - y) / 135, 0, 1) < .12 + .88 * heat, True)
    t = np.clip(base + n * .95 + heat * .55 - .62, 0, .999)
    r = np.array([C[k] for k in ("void-deep", "scab-dark", "scab", "blood", "alarm", "core")])
    out = r[(t * 6).astype(int)]
    out[~level] = C["void"]
    return out


def solid(raw, i):
    a, l = load(raw, i, "id"), load(raw, i, "lit")[..., 0]
    code = a[..., 0] * 256 + a[..., 1]
    m0 = a[..., 0] % 16
    wt = np.where(np.isin(m0, (6, 15, 13, 2)), 1.35, 1.0)
    votes = np.stack([((code == code[..., j:j + 1]).sum(-1) * wt[..., j]) for j in range(K * K)], -1)
    pick = np.take_along_axis(code, votes.argmax(-1)[..., None], -1)
    same = code == pick
    n = same.sum(-1)
    mat, part = pick[..., 0] // 256 % 16, pick[..., 0]
    z = (a[..., 2] * same).sum(-1) / n * 280 / 255
    lit = (l * same).sum(-1) / n / 255
    y, x = np.mgrid[0:h, 0:w]
    lit = lit * (1 - .22 * np.clip((y * PX - 700) / 380, 0, 1))
    heat, emb = HEAT[i], np.isin(mat, (10, 11))
    glow = (blur(emb.astype(float), 7) * .75 + blur(emb.astype(float), 24) * .75) * heat
    if i >= 4:                                         # żar bije też zza okna bębnów w gniazdo pierścienia
        win = np.zeros((h, w))
        win[113:289, 54:205] = 1
        glow = np.maximum(glow, (blur(win, 6) * .5) * np.isin(mat, (14, 1)) * (y > 100) * (y < 305) * (heat - .4) / .6)
    out = np.zeros((h, w, 3))
    for m, ramp in RAMP.items():
        t = np.clip(lit * GAIN.get(m, 1) * 1.12 + GR * GRAIN.get(m, 0) + (BAYER * .1 if m in (14, 4) else 0), 0, .999)
        r = np.array([C[n_] for n_ in ramp])
        out[mat == m] = r[(t * len(ramp)).astype(int)][mat == m]
    warm = np.isin(mat, (1, 2, 4, 8, 14)) & (glow + BAYER * .16 > .24) & (z < 215)
    t = np.clip((glow - .2) * .6 + lit * .4 + BAYER * .08, 0, .999)
    out[warm] = np.array([C[k] for k in HOT])[(t * 5).astype(int)][warm]
    out[emb] = fire(i, heat, mat)[emb]
    # nisza: głębia z ditheru, w walce ciemnoczerwona poświata przy łuku
    ni = (mat == 8) & (y * PX < 202)
    q = np.hypot((x * PX - 259) / 92, (y * PX - 128) / 82) + BAYER * .16
    out[ni] = C["iron-shadow"]
    out[ni & (q > .8)] = C["void"]
    if heat > .6:
        out[ni & (q > 1.02 - .3 * heat)] = C["scab-deep"]
        out[ni & (q > 1.18 - .3 * heat)] = C["scab-dark"]
        out[ni & (q > 1.36 - .3 * heat)] = C["scab"]
    line = np.zeros((h, w), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= (q != part) & (zq - z > 2.5) & ~np.isin(mq, FLAT)
    out[line & ~np.isin(mat, FLAT)] = C["void-deep"]
    return out


STEAM = [  # początek x, y; kierunek; promień; pierwsza klatka; ile kłębów
    (259, 6, 0, 26, 20, 1, 7), (334, 16, 30, -8, 9, 3, 6), (30, 208, -14, -46, 11, 4, 8), (488, 208, 14, -46, 11, 4, 8),
    (400, 1016, -46, -34, 13, 1, 9), (62, 616, -30, -24, 13, 4, 8), (456, 616, 30, -24, 13, 4, 8), (110, 70, -20, -30, 17, 3, 9), (408, 70, 20, -30, 17, 3, 9)]


def steam(i):
    """Para: kłęby z postrzępionym brzegiem, trzy szarości, alfa w trzech stopniach."""
    al, tone = np.zeros((h, w)), np.zeros((h, w))
    y, x = np.mgrid[0:h, 0:w] * PX
    rg = np.random.default_rng(21)
    for sx, sy, vx, vy, r0, start, n in STEAM:
        for j in range(n):
            e = rg.random(5)
            t = (i - start) * .3 - j / n * .55
            if i < start or t < 0 or t > 1 or i == 0:
                continue
            u = 1 - (1 - t) ** 2
            cx, cy = sx + vx * u * 2 + (e[0] - .5) * 40 * t, sy + vy * u * 2 - 34 * t * t + (e[1] - .5) * 24 * t
            r = r0 * (.55 + 1.5 * u) * (.7 + .5 * e[2])
            g = np.arctan2(y - cy, x - cx)
            d = np.hypot(x - cx, y - cy) / r * (1 + .12 * np.sin(g * 3 + e[3] * 9) + .08 * np.sin(g * 5 - e[4] * 9))
            k = np.clip(1.15 - d, 0, 1) * (1 - t) ** .8
            s = np.clip(.5 + (-(x - cx) - (y - cy)) / r * .3, 0, 1)
            tone = np.where(k > al * .7, s, tone)
            al = 1 - (1 - al) * (1 - np.clip(k * 1.6, 0, 1))
    a = np.select([al + BAYER * .12 > .62, al + BAYER * .12 > .34, al + BAYER * .12 > .14], [.88, .6, .3], 0)
    r = np.array([C[k] for k in ("ash-light", "steam-1", "steam-2", "steam-3")])
    return r[np.clip(((tone + BAYER * .12) * 4), 0, 3).astype(int)], a


def cut(a):
    """Komórki -> 519×1080 z wyciętymi otworami UI."""
    im = Image.fromarray(a.round().clip(0, 255).astype(np.uint8)).resize((w * PX, H), Image.NEAREST).crop((0, 0, W, H))
    for x, y, ww, hh in HOLES.values():
        im.paste((0, 0, 0, 0), (x, y, x + ww, y + hh))
        for cx in (x, x + ww - 4):                      # ścięte narożniki jak w dzisiejszych wnękach
            for cy in (y, y + hh - 4):
                im.paste((*C["void-deep"].astype(int), 255), (cx, cy, cx + 4, cy + 4))
    return im


def main():
    raw = Path(sys.argv[1])
    fr = {i: solid(raw, i) for i in range(8) if (raw / f"c_{i}_id.png").exists()}
    full = lambda a: np.dstack([a, np.full((h, w), 255.0)])
    for i, n in ((0, "calm"), (7, "battle")):
        im = cut(full(fr[i]))
        im.save(OUT / f"reel_casing_boiler_{n}.png", optimize=True)
        print(n, im.size)
    if len(fr) < 8:
        return
    tape = Image.new("RGBA", (W * 8, H))                # nakładka na calm: tylko zmienione komórki + para
    for i in range(8):
        ch = (fr[i] != fr[0]).any(-1)
        base = cut(np.dstack([fr[i], ch * 255.0]))
        for x, y, ww, hh in HOLES.values():             # narożniki otworów są już w calm
            base.paste((0, 0, 0, 0), (x, y, x + ww, y + hh))
        rgb, a = steam(i) if i < 7 else (fr[i], np.zeros((h, w)))
        st = Image.fromarray(np.dstack([rgb, a * 255]).round().astype(np.uint8)).resize((w * PX, H), Image.NEAREST).crop((0, 0, W, H))
        base.alpha_composite(st)
        tape.paste(base, (W * i, 0))
        print("klatka", i, f"zmiana {ch.mean():.0%}")
    tape.save(OUT / "reel_casing_boiler_start.png", optimize=True)
    print("start", tape.size)


if __name__ == "__main__":
    main()
