#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – kratka 8×8 → piksel, tony z tokenów, obrys void, ×2 (jak trap_v3_*).
Wynik: assets/anim/trap_damage/trap_dmg_<taśma>.png i podgląd klatek."""
import json, os, sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[4]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/anim/trap_damage"
OUT.mkdir(parents=True, exist_ok=True)
SS = 8
META = json.loads((RAW / "meta.json").read_text())
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
RAMP = {1: [(.30, "panel"), (.46, "ash-light"), (.60, "steel-dark"), (.86, "steel"), (9, "bone")],
        2: [(.34, "scab-dark"), (.50, "scab"), (.80, "blood"), (1.0, "alarm"), (9, "bone")],
        3: [(.30, "iron-shadow"), (.46, "void-2"), (.62, "panel"), (.85, "ash-light"), (9, "steel-dark")],
        4: [(.20, "blood"), (.45, "alarm"), (.62, "gold"), (9, "bone")],
        5: [(9, "bone")], 6: [(.62, "volt-dark"), (9, "volt")]}
SMOKE = {"wisp": [(.26, "ash-light"), (.60, "steel-dark"), (9, "steel")],
         "smoke": [(.20, "void-2"), (.33, "panel"), (.56, "ash-light"), (9, "steel-dark")],
         "wreck": [(.20, "iron-shadow"), (.34, "void-2"), (.56, "panel"), (9, "ash-light")],
         "repair": [(.24, "ash-light"), (.42, "steel-dark"), (9, "steel")]}
EMBER = [(.46, "scab-dark"), (.66, "scab"), (9, "blood")]
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5


def cells(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    return a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)


def tone(ramp, v):
    return TOK[next(t for lim, t in ramp if v < lim)]


def frame(tape, i):
    c = cells(RAW / f"{tape}_solid_{i}.png")
    h, w = c.shape[:2]
    out = np.zeros((h, w, 4), np.uint8)
    # dym: cztery tony, krycie trzema stopniami, brzeg z ditherem
    m = cells(RAW / f"{tape}_smoke_{i}.png")
    al = m[..., 3].mean(-1)
    cov = np.maximum(m[..., 3].sum(-1), 1e-6)
    lum, em = (m[..., 0] * m[..., 3]).sum(-1) / cov, (m[..., 1] * m[..., 3]).sum(-1) / cov
    for y, x in zip(*np.nonzero(al > .06)):
        d = BAYER[y % 4, x % 4]
        a = al[y, x] + d * .16
        if a < .16:
            continue
        v = lum[y, x] + d * .05
        ramp = EMBER if em[y, x] + d * .5 > .5 else SMOKE[tape]
        out[y, x] = (*tone(ramp, v), 225 if a > .80 else 180 if a > .56 else 128 if a > .34 else 72)
    # poświata łuku
    g = cells(RAW / f"{tape}_glow_{i}.png")[..., 0].mean(-1)
    for y, x in zip(*np.nonzero(g > .04)):
        v = g[y, x] + BAYER[y % 4, x % 4] * .22
        if v > .20:
            t, a = ("volt", 120) if v > .66 else ("volt-dark", 150) if v > .42 else ("volt-dark", 80)
            out[y, x] = (*TOK[t], a)
    kind = np.where(c[..., 3] > .5, np.rint(c[..., 1] * 8), 0).astype(int)
    metal = np.zeros((h, w), bool)
    share = np.stack([(kind == n).mean(-1) for n in range(7)], -1)
    for y, x in zip(*np.nonzero(share[..., 0] < .95)):
        q = share[y, x]
        if q[5] >= .34:
            n = 5
        elif q[4] >= .34:
            n = 4
        elif q[5] + q[6] >= .42:
            n = 6
        elif q[1] + q[2] + q[3] >= .5:
            n = max((2, 1, 3), key=lambda k: q[k])
            metal[y, x] = True
        else:
            continue
        out[y, x] = (*tone(RAMP[n], c[y, x, kind[y, x] == n, 0].mean()), 255)
    p = np.pad(metal, 1)
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~metal & (share[..., 4:].sum(-1) < .34)
    out[ring] = (*TOK["void"], 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


def mask():
    c = cells(RAW / "mask_solid_0.png")
    h, w = c.shape[:2]
    out = np.zeros((h, w, 4), np.uint8)
    out[..., 0] = np.rint(np.clip(c[..., 0].mean(-1) + BAYER[np.ix_(np.arange(h) % 4, np.arange(w) % 4)] * .10, 0, 1) * 15) * 17
    out[..., 1] = np.rint(np.where((c[..., 1] < .99).mean(-1) > .45, c[..., 1].min(-1), 1) * 15) * 17
    out[..., 3] = 255
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


ONLY = set(filter(None, os.environ.get("ONLY", "").split(",")))
F = {}
for t, T in META.items():
    if ONLY and t not in ONLY:
        continue
    F[t] = [mask()] if t == "mask" else [frame(t, i) for i in range(T["n"])]
    w, h = F[t][0].size
    strip = Image.new("RGBA", (w * T["n"], h))
    for i, f in enumerate(F[t]):
        strip.paste(f, (w * i, 0))
    strip.save(OUT / f"trap_dmg_{t}.png")
sheet = Image.new("RGBA", (2720, sum(F[t][0].height * (1 + (len(F[t]) * F[t][0].width - 1) // 2720) for t in F)), (62, 58, 66, 255))
y = 0
for t in F:
    x = 0
    for f in F[t]:
        if x + f.width > 2720:
            x, y = 0, y + f.height
        sheet.alpha_composite(f, (x, y))
        x += f.width
    y += F[t][0].height
sheet.convert("RGB").save(PRE / "tasmy.png")
