#!/usr/bin/env python3
"""python3 pack.py <raw z render.mjs> [katalog podglądu] → assets/sprites/v3/roj/anim_trap_cleansing_furnace_{idle,work}.png
(6 i 8 klatek 240×240, komórka 2 px). Części nieruchome są brane wprost z trap_cleansing_furnace{,_work}.png."""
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


def shade(raw, f, work):
    """Jedna grupa (podstawa / kocioł / proporzec) w komórkach 120×120, bez żaru, efektów i konturu zewnętrznego."""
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
    return dict(img=img, on=on, depth=depth, p=p, X=X, Y=Y, jit=jit)


TAU = 2 * np.pi
HIT = 3                                                     # klatka uderzenia taśmy pracy
HEAT = [.52, .68, .9, 1.3, 1.12, .84, .64, .5]              # siła ognia w klatkach pracy
MX, MY, TOPX = 76, 95, 76                                   # próg paleniska (oś, dół) i oś komina, w komórkach


def cells(name):
    return np.asarray(Image.open(OUT / f"{name}.png").convert("RGBA"))[::PX, ::PX].astype(float)


def grow(m, d=False):
    r = m.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) + (((1, 1), (-1, 1), (1, -1), (-1, -1)) if d else ()):
        r |= shift(m, dx, dy, False)
    return r


def loop_noise(x, y, per):
    """Szum zapętlony w y co `per` oczek – ogień przesuwa się w górę i wraca do klatki 0 bez skoku."""
    fy = np.floor(y)
    a, b = np.mod(fy, per), np.mod(fy + 1, per)
    t = y - fy
    t = t * t * (3 - 2 * t)
    row = lambda r: noise(x, r + 40.)
    return row(a) * (1 - t) + row(b) * t


def fire(base, work, i, n):
    """Poziomy 0–9 rampy FIRE w otworze paleniska."""
    m, p = base["p"] == 7, base["p"]
    u, v = base["X"] - FX, base["Y"] - FY
    if work:
        t = i / n
        ton = loop_noise(u * .42 + 7.3, v * .16 - 4 * t, 4) * .6 + loop_noise(u * .95 + 7.3, v * .32 - 8 * t, 8) * .4
        q = HEAT[i]
        h = .92 + .3 * q - v / (17 + 15 * q) - np.abs(u) / 27 + (ton - .5) * 1.35
        lvl = h * (6.9 + 2.4 * q)
    else:
        ton = noise(u * .42, v * .16 + 3) * .6 + noise(u * .95, v * .32) * .4
        ph = TAU * noise(u * .3 + 50, v * .22 + 9) - v * .22
        h = 1.12 - v / 23 - np.abs(u) / 27 + (ton - .5) * 1.15 + .17 * (np.sin(TAU * i / n + ph) - np.sin(ph))
        lvl = h * 7.6
    lvl = np.clip(lvl, 0, 9)
    e = np.zeros_like(m)
    for dx, dy in ((1, 0), (-1, 0), (0, 1)):
        e |= m & ~shift(m, dx, dy, False) & (shift(p, dx, dy, 0) == 6)
    return m, np.round(np.where(e, lvl * .55, lvl)).astype(int)


def over(out, depth, lay, dx_row=None):
    """Grupa ruchoma na obrazie: wygrywa bliższa, dookoła kontur jak w sprite'cie spoczynku."""
    img, on, d = lay["img"], lay["on"], lay["depth"]
    if dx_row is not None:                                  # proporzec: przesunięcie całych wierszy
        img, on, d = img.copy(), on.copy(), d.copy()
        for y, k in enumerate(dx_row):
            img[y], on[y], d[y] = (np.roll(a[y], k, 0) for a in (lay["img"], lay["on"], lay["depth"]))
    win = on & (d > depth + .01)
    near = np.full(d.shape, -200.)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near = np.maximum(near, np.where(shift(win, dx, dy, False), shift(d, dx, dy, -200), -200))
    ring = ~win & (near > -199) & (near - depth > 3)
    out[ring] = (*C["void-deep"], 255)
    out[win, :3], out[win, 3] = img[win], 255
    return win | ring


def blast(out, i):
    """Buchnięcie: języki ognia przed łukiem, od klatki HIT; rozmiar = (połowa szerokości, zasięg w górę, w dół)."""
    size = {HIT - 1: (7, 9, 1), HIT: (17, 33, 7), HIT + 1: (15, 37, 5), HIT + 2: (10, 34, 0)}.get(i)
    if not size:
        return
    w, up, dn = size
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    u, v = xx - MX, MY - yy
    base_v = {HIT + 1: 3, HIT + 2: 17}.get(i, 0)            # ogień odrywa się od progu i gaśnie w górze
    t = (v - base_v) / np.where(v > base_v, up - base_v, dn + base_v * .35 + .01)
    ton = noise(u * .3 + i * 5, v * .15 - i * .9 + 60) * .65 + noise(u * .62 + i * 9, v * .3 - i * 1.7 + 60) * .35
    k = 1 - (u / w) ** 2 - t ** 2 + (ton - .5) * (1.5 + .5 * (i > HIT)) - .06 * (i - HIT) - .25 * (i == HIT + 2)
    lvl = np.clip(1.4 + k * (8. if i == HIT else 6.2 if i == HIT + 1 else 5.4), 0, 9)
    m = k > .1
    out[m, :3], out[m, 3] = FIRE[np.round(lvl).astype(int)][m], 255


SPARK = ["gold", "alarm", "alarm", "blood", "scab"]


def dot(out, x, y, col, tail=None):
    for a, b, c in ((x, y, col),) + (((x + tail[0], y + tail[1], "scab"),) if tail else ()):
        a, b = int(round(a)), int(round(b))
        if 0 <= a < W and 0 <= b < H:
            out[b, a] = (*C[c], 255)


def sparks(out, i, n):
    # komin: łuk w prawo, każda iskra ma własną klatkę startu
    for s, vx, vy in ((0, 2.6, -.4), (1, -2.4, -.9), (2, 1.5, .1), (3, 3.6, -1.), (3, -3.4, -1.), (3, -1.6, 0), (4, 2.6, -1.2), (4, -2.6, -.3), (5, 1.9, -.6), (6, -1.8, -.8), (7, 3.2, -.8)):
        a = (i - s) % n
        if a < 5:
            x, y = TOPX + np.sign(vx) * 11 + vx * a, 4 + vy * a + .75 * a * a
            dot(out, x, max(y, 0), SPARK[a], (-np.sign(vx), 0) if a < 3 else None)
    # otwór: snop przy buchnięciu
    for vx, vy in ((-5.2, -3.6), (-3.6, -5.2), (4.9, -4.2), (3.2, -5.6), (-6.4, -1.4), (6.2, -1.8), (-2., -6.4), (1.2, -6.8)):
        a = i - HIT
        if 0 <= a < 4:
            x, y = MX + vx * (1.6 + a * 1.15), MY - 14 + vy * (1.6 + a) + .95 * (a + 1) ** 2
            dot(out, x, y, SPARK[a], (-np.sign(vx), 1) if a < 2 else None)


SMOKE = [C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark")]


def smoke(out, base_on, puffs):
    """Kłęby (x, y, promień, wiek 0–1, żar): zwarte pełne plamy, z wiekiem kruszą się szumem i ciemnieją; bez alfy i rastra."""
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    for x, y, r, age, heat in sorted(puffs, key=lambda q: -q[3]):
        dx, dy = (xx - x) / (r * 1.3), (yy - y) / r
        q = dx * dx + dy * dy + (noise((xx - x) * .5 + 40 + 9 * r, (yy - y) * .5 + 40) - .5) * 1.1 + .95 * max(age - .35, 0)
        m = (q < 1) & ~base_on
        s = np.clip(.62 - .3 * dx - .5 * dy - .55 * age, 0, 1)
        lv = np.clip(np.round(s * 5 - .5), 0, 4).astype(int)
        col = np.array(SMOKE)[lv]
        if heat:
            col = np.where((dy > .05)[..., None], np.array([C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood")])[lv], col)
        out[m, :3], out[m, 3] = col[m], 255


def puff_track(a, wide=1.):
    """a = 0…1 życia kłębu: wychodzi z komina, wiatr kładzie go w prawo (nad kominem zostają 2 komórki płótna)."""
    return TOPX + 6 + 33 * a * wide, 5 + 7 * a ** 1.4, 3.2 + 2.2 * a ** .8


def tape(raw, work):
    kind, n = ("work", 8) if work else ("idle", 6)
    ref = cells("trap_cleansing_furnace" + ("_work" if work else ""))
    base, cloth = shade(raw, f"base_{kind}", work), shade(raw, "cloth", work)
    pends = [shade(raw, f"p{kind[0]}{i}", work) for i in range(n)]
    # tło pod ruchomymi częściami: sprite wzorcowy, a tam gdzie stały – render bez nich
    hole = np.zeros((H, W), bool)
    for lay in (shade(raw, "pend_ref", work) if work else pends[0], cloth):
        hole |= over(np.zeros((H, W, 4)), base["depth"], lay)
        if lay is cloth:                                    # tkanina: kolory wprost ze sprite'a, ruszają się tylko wiersze
            lay["img"][lay["on"]] = ref[..., :3][lay["on"]]
    bare = np.zeros((H, W, 4))
    bare[..., :3], bare[..., 3] = base["img"], base["on"] * 255
    bare[grow(base["on"]) & ~base["on"]] = (*C["void-deep"], 255)
    stat = np.where(hole[..., None], bare, ref)
    if work:                                                # iskry z klatki wzorcowej rysuje teraz sparks()
        top = ~grow(base["on"]) & (np.arange(H)[:, None] < 12)
        stat[top] = 0
    m14 = base["p"] == 14
    gy, gx = (int(round(c.mean())) for c in np.where(m14))
    gauge = base["img"]
    frames, covers = [], []
    for i in range(n):
        out = stat.copy()
        w = TAU * i / n
        m, lvl = fire(base, work, i, n)
        out[m, :3] = FIRE[lvl][m]
        q = HEAT[i] if work else 0
        s = base["p"] == 18
        sl = 5 + (2.6 * q - .4 if work else 1.6 * (1 - np.cos(w)) / 2)
        out[s, :3] = FIRE[np.clip(np.round(sl + base["jit"] * 3), 0, 9).astype(int)][s]
        out[m14, :3] = gauge[m14]
        needle = {0: [(0, 0), (0, -1), (0, -2)], 1: [(0, 0), (1, -1), (2, -2)], 2: [(0, 0), (1, 0), (2, 0)], 3: [(0, 0), (1, 1), (2, 1)]}
        for dx, dy in needle[[0, 1, 1, 3, 2, 2, 1, 0][i] if work else [0, 0, 0, 1, 0, 0][i]]:
            out[gy + dy, gx + dx, :3] = C["scab"]
        # kocioł, potem proporzec
        pd = {**pends[i], "img": pends[i]["img"].copy()}
        k = pd["p"] == 17
        g = (5.6 + 1.6 * q) if work else 1.2 + 1.5 * (1 - np.cos(w)) / 2
        pd["img"][k] = FIRE[np.clip(np.round(g + pd["jit"] * 3), 0, 9).astype(int)][k]
        cov = over(out, base["depth"], pd) | m | s | m14
        ys = np.where(cloth["on"].any(1))[0]
        amp = 2.3 if work else 1.3
        rows = np.zeros(H, int)
        for y in range(ys[0], ys[-1] + 1):
            d = (y - ys[0]) / (ys[-1] - ys[0])
            rows[y] = int(round(amp * d * (np.sin(w - 2.6 * d) - np.sin(-2.6 * d) * (0 if work else 1) + (.5 if work else 0))))
        cov |= over(out, base["depth"], cloth, rows)
        pre = out.copy()
        # dym i iskry z komina
        body = grow(base["on"])
        if work:
            ages = [((i - k) % n + .6) / n for k in (0, HIT, 6)]
            smoke(out, body, [(*puff_track(a), a, a < .35) for a in ages])
            blast(out, i)
            sparks(out, i, n)
        elif i:
            a = (i - .5) / 5
            smoke(out, body, [(*puff_track(a * .95, .8), a, 0)])
        covers.append(cov | (np.abs(out - pre).max(-1) > 0))
        if not work and i == 0:
            print("spoczynek 0: piksele inne niż sprite wzorcowy przed podmianą:", int((np.abs(out - ref).max(-1) > 0).sum()),
                  "| w tym proporzec, ogień:", *(int(((np.abs(out - ref).max(-1) > 0) & z).sum()) for z in (cloth["on"], m)), "| średnia różnica:", round(float(np.abs(out - ref)[np.abs(out - ref).max(-1) > 0].mean()), 1))
            out = ref.copy()
        frames.append(out)
    sheet = Image.new("RGBA", (W * PX * n, H * PX))
    for i, f in enumerate(frames):
        f[f[..., 3] == 0] = 0
        sheet.paste(Image.fromarray(f.round().astype(np.uint8)).resize((W * PX, H * PX), Image.NEAREST), (i * W * PX, 0))
    sheet.save(OUT / f"anim_trap_cleansing_furnace_{kind}.png", optimize=True)
    # kontrola: komórka niezasłonięta w dwóch klatkach (kocioł, proporzec, ogień, dym, iskry) musi mieć w obu ten sam kolor
    a = np.stack(frames)
    chg = (np.abs(a - a[:1]).max(-1) > 0).any(0)
    bad = sum(int(((np.abs(a[i] - a[j]).max(-1) > 0) & ~covers[i] & ~covers[j]).sum()) for i in range(n) for j in range(i))
    pairs = [int((np.abs(a[i] - a[(i + 1) % n]).max(-1) > 0).sum()) for i in range(n)]
    print(kind, "| komórki zmienne:", int(chg.sum()), "| niezgodne komórki nieruchome:", bad, "| różnice kolejnych klatek:", pairs,
          "| różnych klatek:", len({f.tobytes() for f in a}))
    return [sheet.crop((i * 240, 0, i * 240 + 240, 240)) for i in range(n)], Image.fromarray((chg * 255).astype(np.uint8)).resize((240, 240), Image.NEAREST)


def preview(idle, work, d):
    BG = (0x1b, 0x1a, 0x1d, 255)
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA").crop((330, 590, 850, 850))
    o = Image.new("RGBA", (240 * 9, 500 + 520), BG)
    for r, (fr, mask) in enumerate((idle, work)):
        for i, f in enumerate(fr):
            o.alpha_composite(f, (240 * i, 250 * r))
        dim = Image.eval(fr[0].convert("L"), lambda v: v // 3).convert("RGBA")
        dim.paste((255, 60, 60, 255), (0, 0), mask)
        o.alpha_composite(dim, (240 * 8, 250 * r))
    # posadzka: 1:1, potem 120 px Nearest | Lanczos (1:1 i ×3)
    o.paste(floor, (0, 500))
    o.alpha_composite(idle[0][0], (10, 510)); o.alpha_composite(work[0][HIT], (265, 510))
    half = floor.crop((0, 0, 520, 130)).copy()
    for i, (f, m) in enumerate(((idle[0][0], Image.NEAREST), (idle[0][0], Image.LANCZOS), (work[0][HIT], Image.NEAREST), (work[0][HIT], Image.LANCZOS))):
        half.alpha_composite(f.resize((120, 120), m), (5 + 130 * i, 5))
    o.paste(half, (0, 770)); o.paste(half.resize((1560, 390), Image.NEAREST), (560, 560))
    o.save(d / "podglad.png")
    seq = []
    for i in range(24):
        c = Image.new("RGBA", (490, 240), BG)
        c.alpha_composite(idle[0][i % 6], (0, 0)); c.alpha_composite(work[0][i % 8], (250, 0))
        seq.append(c.resize((980, 480), Image.NEAREST).convert("RGB").quantize(128, dither=Image.NONE))
    seq[0].save(d / "podglad.gif", save_all=True, append_images=seq[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    a, b = tape(raw, False), tape(raw, True)
    if len(sys.argv) > 2:
        preview(a, b, Path(sys.argv[2]))
