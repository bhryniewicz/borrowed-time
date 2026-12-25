#!/usr/bin/env python3
"""python3 pack.py <raw z render.mjs> [podglad.png] → assets/sprites/v3/roj/trap_cleansing_furnace{,_work}.png (240×240, komórka 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, S, PX = 120, 120, 8, 2
LIGHT = np.array([-.62, .66, .5]) / np.linalg.norm([-.62, .66, .5])
FX, FY = 16, 13
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
STONE = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"]]
IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6), C["flesh-dark"], C["flesh"]]
BRASS = [C["void-deep"], C["iron-shadow"], C["scab-deep"], mix("scab-deep", "gold-dark", .4), mix("scab-deep", "gold-dark", .7), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .7), C["gold"], C["gold"]]
CLOTH = [C["iron-shadow"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], C["scab"], mix("scab", "blood"), C["blood"], C["blood"]]
CROSS = [mix('scab', 'flesh-dark', .55)] * 10
BONE = [C["flesh-dark"]] * 3 + [C["flesh"]] * 3 + [C["bone-shade"]] * 4
FIRE = np.array([C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood"), C["blood"], mix("blood", "alarm"), C["alarm"], mix("alarm", "gold", .45), mix("alarm", "gold", .8), mix("gold", "bone", .4)])
GLOW = np.array([C["scab-deep"], C["scab-dark"], C["scab"], C["blood"], C["alarm"], mix("alarm", "gold", .5)])
RAMP = {**{i: STONE for i in (1, 2, 3, 5, 6)}, **{i: IRON for i in (4, 8, 9, 10, 12, 15, 16, 20)}, 13: BRASS, 11: CLOTH, 21: STONE, 19: CROSS, 14: BONE}
GAIN = {1: .92, 2: 1., 3: .98, 5: 1., 6: 1.12, 8: 1.05, 9: 1.35, 10: 1., 16: 1.5, 14: 1.5, 11: .95, 21: .5, 19: 1, 20: .3, 12: 1.1, 13: 1.2, 4: 1.1}
EMIT = (7, 17, 18)


def hsh(*a):
    v = np.sin(sum(np.floor(x) * k for x, k in zip(a, (127.1, 311.7, 74.7)))) * 43758.5453
    return v - np.floor(v)


def noise(x, y):
    fx, fy = x - np.floor(x), y - np.floor(y)
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b, c, d = hsh(x, y), hsh(x + 1, y), hsh(x, y + 1), hsh(x + 1, y + 1)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, f):
    im = {k: np.asarray(Image.open(raw / f"{f}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "px", "pz")}
    dec = lambda h, l: (h + l / 255) / 255
    part = np.where(im["id"][..., 3] > 0, im["id"][..., 0], 0).astype(int)
    x, z = dec(im["px"][..., 0], im["px"][..., 1]) * 160 - 80, dec(im["pz"][..., 0], im["pz"][..., 1]) * 160 - 80
    y = dec(im["px"][..., 2], im["pz"][..., 2]) * 160 - 40
    return part, im["id"][..., 1] / 255, im["nrm"][..., :3] / 127.5 - 1, x, y, z


def masonry(part, n, x, y, z):
    """Fugi i odcień pojedynczego kamienia (1 = bez zmian)."""
    m = np.ones_like(x)
    def lay(sel, u, v, bw, bh, k=.5):
        row = np.floor(v / bh)
        uu = u / bw + .5 * (row % 2)
        fu, fv = uu - np.floor(uu), v / bh - row
        t = .82 + .36 * hsh(uu, row)
        joint = (fu * bw < .8) | (fv * bh < .8)
        m[sel] = np.where(joint, k, t)[sel]
    ang = np.arctan2(x - FX, z)
    lay(part == 3, ang * 24, y, 7.2, 4.6)
    lay(part == 5, ang * 9, y, 5.2, 4.2)
    top = n[..., 1] > .7
    lay((part == 1) & top, x + 60, z + 60, 9, 7, .62)
    lay((part == 1) & ~top, np.where(np.abs(n[..., 0]) > .7, z, x) + 60, y, 8.5, 5)
    m[part == 6] = (.9 + .25 * hsh(x / 5, y / 5))[part == 6]
    st = part == 2
    m[st] = np.where(top, 1.55, .62)[st]
    cl = part == 11
    m[cl] = (1 + .24 * np.sin(x * 1.5 + .8) - .012 * (76 - y))[cl]
    wood = part == 8
    m[wood] = (.85 + .3 * noise(x * .25 + y * .1, y * 1.2 + x * .5))[wood]
    return m


def frame(raw, f):
    work = f == "work"
    part, sh, n, x, y, z = load(raw, f)
    lum = .17 + .16 * np.clip(n[..., 1], 0, 1) + .62 * np.clip(n @ LIGHT, 0, 1) * (.15 + .85 * sh)
    lum *= masonry(part, n, x, y, z) * np.select([part == k for k in GAIN], GAIN.values(), 1)
    lum *= .9 + .2 * noise(x * .45 + 9, y * .45 + z * .3)
    # czerwone światło z paleniska
    d = np.stack([FX - x, FY + 9 - y, 40 - z], -1)
    r = np.linalg.norm(d, axis=-1)
    wrap = np.clip((np.einsum("...k,...k", d, n) / np.maximum(r, .1) + .35) / 1.35, 0, 1)
    glow = wrap * (2.3 if work else 1.55) / (1 + (r / (13 if work else 11)) ** 2)
    glow *= .75 + .5 * noise(x * .3, y * .3 + z * .3)
    if work:                                                # rozgrzany komin i obręcz nad kopułą
        glow = np.maximum(glow, np.where(np.isin(part, (4, 5, 20)) & (y > 92) & (x > 0), .55 * np.clip((y - 90) / 11, 0, 1), 0))
        glow = np.maximum(glow, np.where((part == 10) | ((part == 4) & (x < -36) & (y < 85)), .32, 0))
    # komórki
    g = lambda a: a.reshape(H, S, W, S, *a.shape[2:]).swapaxes(1, 2).reshape(H, W, S * S, *a.shape[2:])
    P = g(part)
    ids = np.arange(22)
    cnt = np.stack([(P == i).sum(-1) for i in ids], -1).astype(float)
    cnt[..., 0] *= 1.0
    cnt[..., [9, 16, 19]] *= 1.5                            # łańcuch, nity i krzyż nie giną
    p = cnt.argmax(-1)
    own = (P == p[..., None])
    avg = lambda a: (g(a) * own).sum(-1) / own.sum(-1)
    L, G, X, Y, Z = map(avg, (lum, glow, x, y, z))
    on = p > 0
    Z[~on] = -200
    depth = Z * np.cos(np.radians(14)) + Y * np.sin(np.radians(14))
    # okluzja i kontur wewnętrzny
    occ = np.zeros((H, W))
    line = np.zeros((H, W), bool)
    for dx in range(-3, 4):
        for dy in range(-3, 4):
            q = shift(depth, dx, dy, -200)
            occ += np.clip((q - depth - 1.2) / 6, 0, 1)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        gap, q = shift(depth, dx, dy, -200) - depth, shift(p, dx, dy, 0)
        line |= on & (q > 0) & (gap > np.where(q == p, 8, 3))
    L *= 1 - .62 * np.clip(occ / 26, 0, 1)
    back = lambda dx, dy: on & (depth - shift(depth, dx, dy, -200) > 3)
    rim = (back(0, 1) | back(1, 0)) & ~line                 # krawędź od światła (góra, lewa)
    L = np.where(rim & ~np.isin(p, (11, 14, 9, 19, 21)), np.maximum(L * 1.25, .5) + .05, L)
    lee = (back(-1, 0) | back(0, -1)) & ~rim
    L = np.where(lee, L * .72, L)
    img = np.zeros((H, W, 3))
    yy, xx = np.mgrid[0:H, 0:W]
    jit = (hsh(xx, yy) - .5) * .5
    for i in np.unique(p[on]):
        if i in EMIT:
            continue
        m = p == i
        ramp = np.array(RAMP[i])
        img[m] = ramp[np.clip(np.round(L * 10 + jit * .5 - .5), 0, 9).astype(int)][m]
    img[line & ~np.isin(p, EMIT)] = C["void-deep"]
    # czerwień: przechodzi w tokeny żaru, siła schodkowa
    a = np.clip(np.round(G * 9 + jit * (G > .12) - .15) / 9, 0, 1)
    gi = np.clip((a * .62 + L * .55) * 6.2 - .6, 0, 5).round().astype(int)
    k = (np.clip(a * 1.35, 0, .92) * np.where(line, .25, 1))[..., None]
    lit = on & ~np.isin(p, EMIT)
    img[lit] = (img * (1 - k) + GLOW[gi] * k)[lit]
    # żar w palenisku
    fire = p == 7
    u, v = X - FX, Y - FY
    seed = 7.3 if work else 0
    tongue = noise(u * .42 + seed, v * .16 + 3 + seed) * .6 + noise(u * .95 + seed, v * .32 + seed) * .4
    h = 1.12 - v / (30 if work else 23) - np.abs(u) / 27 + (tongue - .5) * 1.15
    lvl = np.clip(h * (9.2 if work else 7.6), 0, 9)
    edge = np.zeros_like(fire)
    for dx, dy in ((1, 0), (-1, 0), (0, 1)):
        edge |= fire & ~shift(fire, dx, dy, False) & (shift(p, dx, dy, 0) == 6)
    lvl = np.where(edge, lvl * .55, lvl)
    img[fire] = FIRE[np.round(lvl).astype(int)][fire]
    slot = p == 18
    img[slot] = FIRE[np.clip(5 + (work * 2) + np.round(jit * 3), 0, 9).astype(int)][slot]
    img[p == 17] = FIRE[np.clip((6.5 if work else 1.2) + jit * 3, 0, 9).round().astype(int)][p == 17]
    # tarcza manometru: wskazówka
    m = p == 14
    if m.any():
        cy, cx = (int(round(c.mean())) for c in np.where(m))
        for t in range(3):
            img[cy - (t if not work else 0), cx + (0 if not work else t)] = C["scab"]
    out = np.zeros((H, W, 4))
    out[..., :3], out[..., 3] = img, on * 255
    # iskry nad paleniskiem i kominem (praca)
    if work:
        for sx, sy, c in ((77, 5, "blood"), (73, 2, "alarm"), (80, 3, "scab")):
            if not on[sy, sx]:
                out[sy, sx] = (*C[c], 255)
    solid = out[..., 3] > 0
    ring = np.zeros_like(solid)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~solid] = (*C["void-deep"], 255)
    edge = (on[0].any(), on[-1].any(), on[:, 0].any(), on[:, -1].any())
    print(f, "styk z brzegiem płótna (g,d,l,p):", *map(bool, edge))
    return Image.fromarray(out.round().astype(np.uint8)).resize((W * PX, H * PX), Image.NEAREST)


def preview(ims, path):
    shot = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png")
    floor = Image.open(shot).convert("RGBA").crop((330, 590, 850, 850))
    a = Image.new("RGBA", (520, 520), (0x1b, 0x1a, 0x1d, 255))
    a.paste(floor, (0, 260))
    for i, im in enumerate(ims):
        for y in (10, 266):
            a.alpha_composite(im, (10 + 255 * i, y))
    big = a.crop((0, 0, 520, 520)).resize((1560, 1560), Image.NEAREST)
    o = Image.new("RGBA", (2080, 1560), (0x1b, 0x1a, 0x1d, 255))
    o.paste(a, (0, 0)); o.paste(big, (520, 0))
    o.save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    ims = [frame(raw, f) for f in ("idle", "work")]
    for im, s in zip(ims, ("", "_work")):
        im.save(OUT / f"trap_cleansing_furnace{s}.png", optimize=True)
    if len(sys.argv) > 2:
        preview(ims, sys.argv[2])
