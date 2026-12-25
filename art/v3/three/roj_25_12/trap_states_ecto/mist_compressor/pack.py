#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> [podglad.png tło.png] -> assets/sprites/v3/roj/trap_mist_compressor{,_work}.png

Bryły (×8) schodzą do kratki 120×120; tony materiałów to rampy z tokenów z plamami rdzy/sadzy, kontur `void-deep`.
Szkło, tarcza, żar i mgła są malowane tutaj, w miejscach wskazanych przez części sceny. Wynik ×2 = 240×240.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[6]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
RAMP = {"iron": IRON[:-1], "pipe": IRON, "plate": IRON[1:], "boiler": IRON, "funnel": IRON, "rivet": IRON[4:],
        "stone": [C["void-deep"], C["iron-shadow"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"]],
        "void": [C["void-deep"]] * 2 + [C["iron-shadow"]], "throat": [C["ink"], C["void-deep"], C["iron-shadow"], C["void"]],
        "blade": IRON[4:] + [mix("ash-light", "flesh-dark", .5)],
        "brass": [C["iron-shadow"], mix("void", "gold-dark", .3), mix("void", "gold-dark", .6), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .45)],
        "banner": [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], C["scab"]]}
RAMP["rim"] = IRON[2:] + [mix("ash-light", "flesh-dark", .4)]
RAMP["dial"] = RAMP["ember"] = RAMP["glass"] = RAMP["iron"]


def noise(seed, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal((N, N)), s) * np.max(np.atleast_1d(s)) * w for s, w in sig)
    return a / a.std()


def shift(a, dx, dy, fill=0):
    return nd.shift(a, (dy, dx), order=0, cval=fill)


def load(raw, i):
    im = np.asarray(Image.open(raw / f"{i}_id.png").convert("RGBA")).astype(int)
    lt = np.asarray(Image.open(raw / f"{i}_lit.png").convert("RGBA")).astype(float)
    cell = lambda a: a.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)
    im, lt = cell(im), cell(lt)
    ids = np.where(im[..., 3] > 200, im[..., 0], 0)
    part, z, lit = np.zeros((N, N), int), np.full((N, N), 200.), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            v, c = np.unique(ids[y, x], return_counts=True)
            p = v[c.argmax()]
            if p == 0 and c.max() < S * S * .55 and len(v) > 1:
                p = v[1:][c[1:].argmax()]
            part[y, x] = p
            if p:
                m = ids[y, x] == p
                z[y, x] = ((im[y, x, m, 1] + im[y, x, m, 2] / 255) * 120 / 255).mean()
                lit[y, x] = lt[y, x, m, :3].mean(0) / 255
    return part, z, lit


def box(m):
    ys, xs = np.nonzero(m)
    return xs.min(), xs.max() + 1, ys.min(), ys.max() + 1


def add_light(rgb, m, col, k):
    return np.where(m[..., None], rgb + (C[col] - rgb) * np.clip(k, 0, 1)[..., None], rgb)


def mist(mouth, seed=5):
    """Kłęby mgły z lewej: szeroka chmura zwęża się i skręca do gardzieli leja. Zwraca gęstość ok. 0..1,2."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    mx, my = mouth
    rnd = np.random.default_rng(seed)
    d = np.zeros((N, N))
    for ax, ay, cx, cy, w, k in ((44, 5, 16, 6, 5.5, 34), (24, 7, 9, 16, 9, 40), (10, 17, 7, 28, 7.5, 34), (9, 62, 5, 44, 5, 26)):
        for t in np.linspace(0, 1, k):
            s = t ** 1.15
            px = (1 - s) ** 2 * ax + 2 * s * (1 - s) * cx + s * s * mx
            py = (1 - s) ** 2 * ay + 2 * s * (1 - s) * cy + s * s * my
            j = (1 - s) * 3.4
            r = (w * (1 - .55 * s)) * rnd.uniform(.6, 1.1) * min(1, .45 + t * 2.2)
            px, py = px + rnd.uniform(-j, j), py + rnd.uniform(-j, j)
            puff = np.clip(1 - np.hypot(xx - px, yy - py) / r, 0, 1) ** .8
            # kłąb jaśniejszy od lewej-góry
            puff = puff * (.5 + .62 * s) * (1 - .05 * np.clip((xx - px) + (yy - py), -4, 6))
            d = np.maximum(d, puff)
    return d + noise(seed, (1.2, .6), (2.6, 1)) * .1 * (d > 0)


def draw(raw, st):
    i, names = 0, json.loads((raw / f"{st}_data.json").read_text())["parts"]
    part, z, lit = load(raw, st)
    if st:                                                  # części nieruszone: światło zdrowej maszyny; dokłada się tylko cień gruzu
        p0, z0, l0 = load(raw, 0)
        same = (part == p0) & (np.abs(z - z0) < .2)
        keep = same & ~((st == 2) & (lit[..., 0] < l0[..., 0] - .16))
        lit[..., 0] = np.where(keep, l0[..., 0], np.where(same, np.maximum(lit[..., 0], l0[..., 0] * .5), lit[..., 0])); z = np.where(same, z0, z)
    mat = np.array([""] + names[1:], dtype=object)[part]
    on = part > 0
    big, fine = noise(3, (2.2, 1), (5, 1)), noise(8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 7) - 3) / 16, 0, 1) * on
    lum = lit[..., 0] * (1 - .55 * ao) + big * .035 + fine * .025
    rgb = np.zeros((N, N, 3))
    for k, r in RAMP.items():
        m = mat == k
        q = np.clip(lum * len(r) * .92, 0, len(r) - 1).astype(int)
        rgb[m] = np.array(r)[q][m]
    # zacieki i rdza na kotle
    b = mat == "boiler"
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((N, N)), 5, axis=0) * 3 + big * .4
    rgb = add_light(rgb, b & (streak > 1.3), "scab", np.full((N, N), .28))
    rgb = add_light(rgb, b & (streak < -1.5), "void-deep", np.full((N, N), .4))
    solid = on & ~np.isin(mat, ["glass", "dial", "ember"])
    # brzeg od światła: z góry albo z lewej jest tło lub dalsza część
    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 5)
    edge = far & solid & (lum > .30) & ~np.isin(mat, ["throat", "void", "banner", "brass"])
    rgb = add_light(rgb, edge, "flesh-dark", np.clip(lum * .62, .12, .42))
    # blaski: kolba (zielony) i palenisko (czerwony), schodkami
    step = lambda a, k: np.floor(np.clip(a * k, 0, 1) * 5) / 5
    rgb = add_light(rgb, solid & (mat != "banner"), "grace-dark", step(lit[..., 1] + big * .03, .75) * .42)
    rgb = add_light(rgb, solid, "blood", step(lit[..., 2] * .8 + (big + fine) * .035 * (lit[..., 2] > .05), .62) * .4)

    # --- szkło kolby
    g = mat == "glass"
    x0, x1, y0, y1 = box(g)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    u = (xx - (x0 + x1 - 1) / 2) / ((x1 - x0) / 2)
    v = (yy - y0) / (y1 - y0)
    level = (.62, .80, 1.2)[st] + noise(21 + i, (2, 1))[60][:, None].T * .025
    f = noise(31 + i * 7, (1.3, .6), (2.6, 1)) + noise(12, (4, 1)) * .4
    dens = f * .42 + .62 - np.abs(u) * .75 - (v < level) * 1.0
    glass = np.where((v < level)[..., None], mix("iron-shadow", "grace-dark", .22), mix("iron-shadow", "grace-dark", .6))
    for th, col in ((.22, C["grace-dark"]), (.55, mix("grace-dark", "grace", .55)), (.85, C["grace"]), (1.22, mix("grace", "bone", .45))):
        glass = np.where((dens > th)[..., None], col, glass)
    surf = (v >= level) & (shift(v, 0, 1, -1) < level)
    glass = np.where((surf & (np.abs(u) < .85))[..., None], C["grace"], glass)
    glass = np.where((np.abs(u) > .84)[..., None], glass * .55 + C["void-deep"] * .45, glass)
    hl = (np.abs(u + .62) < .09) & (((v > .05) & (v < .38)) | ((v > .42) & (v < .47)))
    glass = np.where(hl[..., None], glass * .35 + C["bone-shade"] * .65, glass)
    if st == 2:                                             # sterczące zęby szkła, resztka na dnie
        glass = np.where((v > .8)[..., None], mix("iron-shadow", "grace-dark", .6), mix("void", "grace-dark", .2))
        glass = np.where((np.abs(u) > .8)[..., None], C["ash-light"], glass)
        tip = g & ~shift(g, 0, 1, False)
        glass = np.where(tip[..., None], mix("ash-light", "bone-shade", .75), glass)
    rgb = np.where(g[..., None], glass, rgb)

    # --- tarcza manometru
    d = mat == "dial"
    x0, x1, y0, y1 = box(d)
    cx, cy, rr = (x0 + x1 - 1) / 2, (y0 + y1 - 1) / 2, (x1 - x0) / 2
    dx, dy = xx - cx, yy - cy
    dist, ang = np.hypot(dx, dy), np.degrees(np.arctan2(dx, -dy))
    face = np.where((dx + dy > rr * .7)[..., None], C["flesh"], C["bone-shade"])
    ring = (dist > rr * .62) & (dist < rr * .95)
    face = np.where((ring & (ang > 55) & (ang < 130))[..., None], C["blood"], face)
    for a in (-120, -80, -40, 0, 40):
        tx, ty = np.rint(cx + np.sin(np.radians(a)) * rr * .74), np.rint(cy - np.cos(np.radians(a)) * rr * .74)
        face = np.where(((np.abs(xx - tx) < .5) & (np.abs(yy - ty) < .5))[..., None], C["scab-dark"], face)
    na = np.radians((-65, 150, 180)[st])
    if st == 2:
        face = face * .62
    for t in np.linspace(0, .74, 24):
        px, py = np.rint(cx + np.sin(na) * rr * t), np.rint(cy - np.cos(na) * rr * t)
        face = np.where(((xx == px) & (yy == py))[..., None], C["void-deep"], face)
    face = np.where((dist < 1.3)[..., None], C["scab-dark"], face)
    rgb = np.where(d[..., None], face, rgb)

    # --- żar
    e = mat == "ember"
    x0, x1, y0, y1 = box(e)
    heat = 1 - np.abs((xx - (x0 + x1 - 1) / 2) / (x1 - x0)) * 1.2 - (y1 - yy) / (y1 - y0) * .62 + noise(41 + i, (1.1, 1)) * .16 + (0, -.34, -9)[st]
    em = np.broadcast_to(C["scab-deep"], (N, N, 3))
    for th, col in ((.12, C["scab"]), (.32, C["blood"]), (.52, C["alarm"]), (.86, mix("alarm", "gold", .6))):
        em = np.where((heat > th)[..., None], col, em)
    if st == 2:                                             # popiół
        em = np.where((noise(41, (1.1, 1)) + (yy - y0) / (y1 - y0) * 1.6 > 1.3)[..., None], C["panel"], C["void-deep"])
    rgb = np.where(e[..., None], em, rgb)

    # --- znak na proporcu
    p = mat == "banner"
    x0, x1, y0, y1 = box(p)
    bx = (x0 + x1 - 1) // 2
    cross = p & (((xx == bx) & (yy > y0 + 3) & (yy < y0 + 13)) | ((np.abs(xx - bx) < 2.5) & (yy == y0 + 6)))
    rgb = np.where(cross[..., None], mix("scab", "flesh", .45), rgb)

    # --- kontury: na dalszej z części
    ln = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(part, dx, dy) > 0) & (shift(part, dx, dy) != part) & (z - shift(z, dx, dy, 200) > 2.4)
    ln |= (mat == "stone") & (shift(part, -1, 0) != part) & (shift(mat == "stone", -1, 0) > 0)
    ln &= ~np.isin(mat, ["dial", "ember"])
    rgb = np.where(ln[..., None], C["void-deep"], rgb)
    al = on.astype(float)
    ol = nd.binary_dilation(on) & ~on
    rgb[ol], al[ol] = C["void-deep"], 1

    if i:                                                  # mgła wciągana do leja, za obręczą wchodzi w gardziel
        hub = nd.center_of_mass(mat == "throat")
        m = mist((hub[1] + 1, hub[0]))
        ok = ~on | np.isin(mat, ["throat", "blade"]) | ((mat == "rim") & (xx < hub[1]) & (m > .6)) 
        for th, col, a in ((.12, C["grace-dark"] * .8, .45), (.27, C["grace-dark"], .7), (.45, mix("grace-dark", "grace", .6), .85), (.66, C["grace"], .95), (.95, mix("grace", "bone", .5), 1)):
            q = (m > th) & ok
            na_ = a + al * (1 - a)
            rgb[q] = ((col * a + rgb * (al * (1 - a))[..., None]) / np.maximum(na_, 1e-6)[..., None])[q]
            al[q] = na_[q]
    out = np.dstack([np.clip(rgb, 0, 255), al * 255]).round().astype(np.uint8)
    out[al == 0] = 0
    return out, part
