#!/usr/bin/env python3
"""python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/trap_sigil_projector{,_work}.png

Przebiegi z scene.js (×8) schodzą na kratkę 120 × 120, piksel = 2 px ekranu. Rampy materiałów z tokenów, tony pomiędzy.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
N, S, PX = 120, 8, 2
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
IRON = ["void-deep", "iron-shadow", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"]
RAMP = {"iron": IRON, "horn": IRON, "stone": ["void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"],
        "stone_hi": ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"],
        "rim": ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade"],
        "brass": ["iron-shadow", "scab-deep", "scab-dark", "scab-dark", "gold-dark", "gold-dark", "gold"],
        "copper": ["iron-shadow", "scab-deep", "scab-dark", "scab", "flesh-dark", "flesh-dark", "flesh"],
        "cloth": ["scab-deep", "scab-deep", "scab-dark", "scab-dark", "scab", "scab", "blood"],
        "hole": ["void-deep", "void-deep", "void-deep", "iron-shadow", "iron-shadow", "void", "void"],
        "throat": ["void-deep", "void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"]}
FLAT = {"emblem": "alarm", "dial": "bone-shade", "needle": "blood"}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32
yy, xx = np.mgrid[0:N, 0:N]
DITH = BAYER[yy % 4, xx % 4]


def sh(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def ramp(names, t):
    """Schodki co pół tokena: materiał ma 6-10 płaskich tonów, bez gradientu."""
    k = np.clip(np.round(np.clip(t, 0, 1) * 12) / 2, 0, 6)
    a, c = k.astype(int), np.array([C[n] for n in names])
    f = (k - a)[..., None]
    return c[a] * (1 - f) + c[np.minimum(a + 1, 6)] * f


def blocks(p):
    return p.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)


def read(raw):
    ld = lambda k: np.asarray(Image.open(raw / f"{k}.png").convert("RGBA")).astype(float)
    i, n, l = blocks(ld("id")), blocks(ld("nrm")), blocks(ld("lit"))
    ids = np.where(i[..., 3] > 0, i[..., 0], 0).astype(int)
    part = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            c = np.bincount(ids[y, x])
            if c[0] > S * S * .55 and c.size:
                continue
            c[0] = 0
            part[y, x] = c.argmax()
    m = (ids == part[..., None]) & (part[..., None] > 0)
    w = m / np.maximum(m.sum(-1, keepdims=True), 1)
    avg = lambda a: (a * w).sum(-1)
    return part, avg(i[..., 1]), np.stack([avg(n[..., k]) for k in range(3)], -1) / 127.5 - 1, avg(l[..., 0]) / 255


def noise(seed, cell):
    g = np.random.default_rng(seed).random((N // cell + 2, N // cell + 2))
    return g[yy // cell, xx // cell] - .5


def glow(rgb, on, at, col, r, k):
    d = np.hypot(xx - at[0], (yy - at[1]) * 1.1) / r
    f = np.clip(1 - d, 0, 1) ** 1.6 * k
    f = np.floor(f * 7 + .35 + DITH * .3) / 7 * on
    return rgb + (C[col] - rgb) * np.clip(f, 0, .8)[..., None] * (.35 + .65 * (rgb.mean(-1, keepdims=True) / 75).clip(0, 1))


def draw(raw, work):
    D = json.loads((raw / "data.json").read_text())
    part, z, n, lit = read(raw)
    on = part > 0
    mat = np.array(D["mats"])[part]
    rgb = np.zeros((N, N, 3))
    # zagłębienia: komórka leżąca głębiej niż średnia sąsiedztwa ciemnieje
    zz, cnt, acc = np.where(on, z, 0), 0, 0
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            q, a = sh(zz, dx, dy), sh(on.astype(float), dx, dy)
            acc, cnt = acc + np.where(a > 0, np.clip(q - z, 0, 22), 0), cnt + a
    ao = np.clip(acc / np.maximum(cnt, 1) / 22, 0, 1)
    wear = noise(3, 2) * .6 + noise(5, 1) * .4 + noise(9, 5) * .5
    t = lit * .86 - ao * .55 + wear * .17
    # krawędzie części
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = sh(part, dx, dy), sh(z, dx, dy)
        d = on & (q != part)
        line |= d & (q > 0) & (zq > z + 3)
        if dx + dy > 0:
            rim |= d & ((q == 0) | (zq < z - 1))
    t = np.where(rim & (lit > .3), t + .24 + wear * .35, t)
    t = np.where(line, t - .36, t)
    st = (mat == "stone") & ~rim                             # spoiny kamienia
    row = (yy + (np.abs(xx - 54) ** 2 / 260).astype(int)) // 6
    t = np.where(st & (((yy + (np.abs(xx - 54) ** 2 / 260).astype(int)) % 6 == 0) | ((xx + row * 5) % 11 == 0)), t - .2, t)
    t = np.where(mat == "cloth", .42 + .3 * np.sin((xx - 100) * 1.25 + yy * .07) - (yy - 50) * .006 + wear * .25, t)   # fałdy proporca
    for m, names in RAMP.items():
        gain, lift = {"stone": (1, .06), "horn": (1.04, .02), "cloth": (.8, .1), "brass": (.95, .02), "throat": (.7, 0)}.get(m, (1, 0))
        rgb = np.where((mat == m)[..., None], ramp(names, t * gain + lift), rgb)
    rust = (noise(31, 3) * .6 + noise(32, 1) * .3 > .27) & np.isin(mat, ["iron", "horn", "rim", "stone_hi"]) & ~line
    rgb[rust] = rgb[rust] * .62 + C["scab"] * .38 * (.45 + lit[rust, None] * .6)
    for m, c in FLAT.items():
        rgb[mat == m] = C[c] * (.8 if m != "dial" else .85)
    # szkło latarni i okienko: żar od środka, schodkami
    def heat(mask, cx, cy, rx, ry, k):
        d = np.hypot((xx - cx) / rx, (yy - cy) / ry) - k + noise(12, 2) * .3
        for lim, c in ((9, "scab-dark"), (1.1, "scab"), (.85, "blood"), (.52, "alarm"), (.2, "bone")):
            rgb[mask & (d < lim)] = C[c] if c != "bone" else (C["bone"] * .55 + C["alarm"] * .45)
    g = mat == "glass"
    lx, ly = D["lamp"]
    heat(g, lx, ly + 2, 6, 11, .12 if work else 0)
    rgb[g & (xx == int(lx) - 4) & (yy < ly + 2)] = C["flesh-dark"]
    e = mat == "ember"
    ey, ex = yy[e].mean(), xx[e].mean()
    heat(e, ex, ey, 3.2, 5, .1 if work else -.1)
    # soczewka
    le = mat == "lens"
    px, py = D["lens"]
    d = np.hypot((xx - px) / 6, (yy - py) / 9)            # szkło: jaśniej pośrodku
    for lim, c in ((9, "grace-dark"), (1.05, "grace")) if work else ((9, "void-2"), (.7, "wall-seam"),):
        rgb[le & (d < lim)] = C[c]
    ly_, lx_ = (np.array([yy[le].min(), yy[le].max()]), np.array([xx[le].min(), xx[le].max()]))
    cx, cy = round(lx_.mean()), round(ly_.mean())             # sigil na szkle: krzyż w obręczy, równo do kratki
    e2 = np.hypot((xx - cx) / (np.ptp(lx_) / 2 - .6), (yy - cy) / (np.ptp(ly_) / 2 - .6))
    sig = (e2 > .8) & (e2 < 1.02) | (np.abs(xx - cx) < 1) & (np.abs(yy - cy) < 7) | (np.abs(yy - cy + 2) < 1) & (np.abs(xx - cx) < 4)
    rgb[le & sig] = (C["bone"] * .75 + C["grace"] * .25) if work else C["grace"] * .82
    sp = mat == "spark"
    rgb[sp] = ramp(["grace-dark"] * 3 + ["grace"] * 2 + ["bone"] * 2 if work else IRON, t + .1)[sp]
    solid = on & ~np.isin(mat, ["glass", "ember", "lens", "sigil", "spark", "emblem"])
    rgb = glow(rgb, solid, (lx, ly), "alarm", 24, .75 if work else .6)
    rgb = glow(rgb, solid, (ex, ey), "alarm", 11, .5)
    if work:
        rgb = glow(rgb, solid, (px, py), "grace", 24, .95)
        rgb = glow(rgb, solid, D["ball"], "grace", 16, .8)
    a = on.astype(float)
    # kontur zewnętrzny
    ring = (sh(on, 1, 0) | sh(on, -1, 0) | sh(on, 0, 1) | sh(on, 0, -1)) & ~on
    rgb[ring], a[ring] = C["void-deep"], 1
    if work:
        beam(rgb, a, D, mat)
    return np.dstack([np.clip(rgb, 0, 255), a * 255]).round().astype(np.uint8)


def beam(rgb, a, D, mat):
    p = np.array(D["lens"])
    u = np.array([.98, -.2])                                  # na ekranie prawie poziomo
    s, w = (xx - p[0]) * u[0] + (yy - p[1]) * u[1], -(xx - p[0]) * u[1] + (yy - p[1]) * u[0]
    half = 6 + s * .30
    end = N - 3 - p[0]
    puff = noise(21, 5) * .3 + noise(23, 3) * .26 + noise(22, 2) * .1
    k = np.clip(1 - np.abs(w) / half + puff, 0, 1) * np.clip(1.12 - s / end + puff * .5, 0, 1) * (s > 0)
    k = np.floor(np.clip(k * 1.9, 0, 1) * 6 + (DITH - .5) * .25).clip(0, 6) / 6
    k[(xx > N - 3)] = 0
    # snop wychodzi przed prawą krawędź tuby; na wargę i wnętrze kładzie się półprzejrzyście
    f = k * np.where(mat == "lens", .12, np.where(a > 0, .75, .82))
    col = C["grace-dark"] + (C["grace"] - C["grace-dark"]) * np.clip(k * 1.5 - .3, 0, 1)[..., None]
    core = (np.abs(w) < 1.4 + s * .05) & (s > 7) & (s < end * .6) & (k > .5)
    col[core] = C["grace"] * .55 + C["bone"] * .45
    na = f + a * (1 - f)
    rgb[:] = np.where(na[..., None] > 0, (col * f[..., None] + rgb * (a * (1 - f))[..., None]) / np.maximum(na, 1e-6)[..., None], rgb)
    a[:] = na
    # iskry cewki
    bx, by = map(int, D["ball"])
    for pts in ([(-3, -4), (-5, -5), (-6, -7), (-5, -9)], [(3, -4), (4, -6), (6, -7), (7, -10), (9, -10)], [(0, -5), (-1, -7), (1, -9), (0, -12)]):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for t in np.linspace(0, 1, 6):
                x, y = round(bx + x0 + (x1 - x0) * t), round(by + y0 + (y1 - y0) * t)
                if 0 <= x < N and 0 <= y < N:
                    rgb[y, x], a[y, x] = (C["bone"] if t < .5 else C["grace"]), 1


if __name__ == "__main__":
    raw, ims = Path(sys.argv[1]), []
    for name, w in (("trap_sigil_projector", False), ("trap_sigil_projector_work", True)):
        im = Image.fromarray(draw(raw, w)).resize((N * PX, N * PX), Image.NEAREST)
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size, im.getbbox())
        ims.append(im)
    if len(sys.argv) > 2:
        W = N * PX
        fl = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB").crop((480, 590, 480 + 2 * W, 590 + W + 60))
        one, big = [], []
        for bg in (Image.new("RGB", fl.size, "#1b1a1d"), fl):
            b = bg.copy()
            for i, im in enumerate(ims):
                b.paste(im, (i * W, 50), im)
            one.append(b)
        w, h = fl.size
        o = Image.new("RGB", (w * 3, h + h * 6), "#1b1a1d")
        for i, b in enumerate(one):
            o.paste(b, (i * w, 0))
            o.paste(b.resize((w * 3, h * 3), Image.NEAREST), (0, h + i * h * 3))
        o.save(Path(sys.argv[2]) / "podglad.png")
