#!/usr/bin/env python3
"""python3 pack.py <raw> <katalog PNG> – przebiegi three.js -> kratka 80×80, tony z tokenów, płynna alfa ogona; zapis ×2 (klatka 160×160)."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 80, 8
mix = lambda a, b, t: C[a] * (1 - t) + C[b] * t
SHROUD = [mix("void", "grace-dark", .22), mix("void", "grace-dark", .38), mix("void", "grace-dark", .58), mix("void", "grace-dark", .82), C["grace-dark"], mix("grace-dark", "grace", .55), C["grace"]]
HOOD = [mix("void", "grace-dark", .15), mix("void", "grace-dark", .25), mix("void", "grace-dark", .4), mix("void", "grace-dark", .58), mix("void", "grace-dark", .8), C["grace-dark"], mix("grace-dark", "grace", .6)]
FACE = [mix("void", "grace-dark", .8), C["grace-dark"], C["grace"], mix("grace", "bone", .3), mix("grace", "bone", .55), mix("grace", "bone", .8), C["bone"]]
ARM = [mix("void", "grace-dark", .6), C["grace-dark"], mix("grace-dark", "grace", .5), C["grace"], mix("grace", "bone", .3), mix("grace", "bone", .55), mix("grace", "bone", .75)]
HORN = [C["scab-dark"], C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"]]
IRON = [C["iron-shadow"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh", .5), C["flesh"], C["bone-shade"]]
RAMP = {1: SHROUD, 2: FACE, 3: HORN, 6: IRON, 7: ARM, 8: HOOD}
ECTO = {1, 2, 7, 8, 9, 4, 5}
yy, xx = np.mgrid[0:N, 0:N].astype(float)
smooth = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))


def noise(seed, cell, dx=0., dy=0.):
    g = np.random.default_rng(seed).random((64, 64)); x = (xx + dx) / cell; y = (yy + dy) / cell
    i, j = np.floor(y).astype(int), np.floor(x).astype(int); fy, fx = y - i, x - j
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx); a = lambda p, q: g[(i + p) % 64, (j + q) % 64]
    return (a(0, 0) * (1 - fx) + a(0, 1) * fx) * (1 - fy) + (a(1, 0) * (1 - fx) + a(1, 1) * fx) * fy


def flow(seed, cell, f, n, v):
    """Szum płynący v komórek na klatkę, zapętlony po n klatkach."""
    u = f / n
    return .5 + ((noise(seed, cell, v[0] * f, v[1] * f) - .5) * (1 - u) + (noise(seed, cell, v[0] * (f - n), v[1] * (f - n)) - .5) * u) / np.hypot(1 - u, u)


def cells(raw, anim, f):
    rd = lambda k: np.asarray(Image.open(raw / f"{k}_{anim}_{f}.png").convert("RGB")).reshape(N, S, N, S, 3).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 3)
    idp, key = rd("id"), rd("key").astype(float); part = np.zeros((N, N), int); o = np.zeros((N, N, 4))
    for y, x in zip(*np.nonzero((idp[..., 0] > 0).any(2))):
        c = idp[y, x, :, 0]; v, k = np.unique(c[c > 0], return_counts=True)
        w = k * np.where(np.isin(v, (5,)), 2.2, np.where(np.isin(v, (3, 4, 6)), 1.4, 1)); p = v[w.argmax()]; m = c == p
        part[y, x] = p; o[y, x] = [(c > 0).mean(), idp[y, x, m, 1].mean() / 255, key[y, x, m, 0].mean() / 255, key[y, x, m, 1].mean() / 255]
    return part, o


def over(rgb, a, col, b):
    """Dokłada pod spód (rgb, a) warstwę (col, b)."""
    t = a + b * (1 - a); s = np.where(t > 0, t, 1)[..., None]
    return (rgb * a[..., None] + col * (b * (1 - a))[..., None]) / s, t


def blur(a, r):
    for ax in (0, 1):
        k = np.exp(-(np.arange(-3 * r, 3 * r + 1) / r) ** 2 / 2); a = np.apply_along_axis(lambda q: np.convolve(q, k / k.sum(), "same"), ax, a)
    return a


def draw(raw, anim, f, n):
    part, o = cells(raw, anim, f); cov, t, key, rim = o.transpose(2, 0, 1); loop = anim in ("idle", "walk")
    fl = (lambda s, c, v: flow(s, c, f, n, v)) if loop else (lambda s, c, v: noise(s, c, v[0] * f, v[1] * f))
    smoke = fl(3, 7, (2.2, .5)) * .6 + fl(4, 3.2, (2.6, .5)) * .4
    tail = np.where(part == 1, t, 0); solid = np.isin(part, (2, 3, 4, 5, 6, 7, 8, 9)); on = np.where(solid, cov > .45, cov > .02)
    # gęstość: tors prawie kryjący, ogon rozpływa się płynnie (bez progowania)
    dens = np.where(solid, 1., cov * (.93 - .66 * smooth(.38, 1., tail)) * np.clip(1 + (smoke - .52) * 3.2 * smooth(.4, .85, tail), .12, 1.15))
    dens = np.where(on, np.clip(dens, 0, 1), 0); dens[part == 7] *= .95
    rgb = np.zeros((N, N, 3)); tone = key * 6.2 + rim * .9 - .2 + (smoke - .5) * np.where(part == 1, 3., .8) + (noise(11, 2.2) - .5) * 1.1 * np.isin(part, (1, 8))
    tone += np.where(part == 1, smooth(.42, .9, tail) * 3, 0)
    if anim == "hit": tone += np.where(np.isin(part, (1, 2, 7, 8)), [3.2, 1.4, .3, 0][f], 0)
    for p, r in RAMP.items(): m = part == p; rgb[m] = np.array(r)[np.clip(np.rint(tone), 0, 6).astype(int)][m]
    rgb[part == 4] = C["void-deep"]; rgb[part == 9] = C["void"]; rgb[part == 5] = C["alarm"]
    fade = np.zeros((N, N))
    if anim == "die":                                            # rozpad: dziury z szumu idą od ogona i brzegów ku głowie
        k = [0, .06, .24, .46, .68, .88, 1.1, 1.3][f]; h = noise(21, 5) * .55 + noise(22, 2.4) * .45
        lim = h * .62 + .38 * (1 - np.clip((yy - 12) / 55, 0, 1)); q = np.isin(part, list(ECTO)); left = smooth(k - .03, k + .10, lim) if f else np.ones((N, N))
        edge = q & (left > .02) & (lim < k + .2) & (f > 0); rgb[edge & ~np.isin(part, (4, 5, 9))] = mix("grace", "bone", .45)
        hk = [0, 0, 0, .1, .45, .85, 1.3, 1.3][f]; horn = part == 3; dens = np.where(horn, dens * smooth(hk - .05, hk + .08, h) if f > 2 else dens, dens)
        dens = np.where(q, dens * left, dens * [1, 1, 1, 1, 1, .8, .45, .15][f]); fade = blur(np.where(q, 1 - left, 0), 1.2)
    # kontur void: gaśnie razem z gęstością ogona
    pad = np.pad(dens, 1); nb = np.max([pad[1 + b:N + 1 + b, 1 + a:N + 1 + a] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))], 0)
    pin = np.pad(np.where(solid | (tail < .5), 1., 1 - smooth(.42, .62, tail)) * (dens > 0), 1); keep = np.max([pin[1 + b:N + 1 + b, 1 + a:N + 1 + a] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))], 0)
    # jasna obwódka na brzegu sylwetki od światła (lewa góra), żeby zjawa odcinała się od kafli
    lit = (dens > .45) & ((pad[1:N + 1, 0:N] < .2) | (pad[0:N, 1:N + 1] < .2)); g = np.isin(part, (1, 8)) & lit; rgb[g] = np.where(tone[g][:, None] > 3, mix("grace", "bone", .5), C["grace"])
    out, a = rgb, dens.copy(); out, a = over(out, a, C["void"][None, None], np.clip(nb, 0, 1) * keep * .95 * (dens < .5))
    if anim == "die" and f:                                      # kłęby dymu/ektoplazmy
        rng = np.random.default_rng(5); puff = np.zeros((N, N))
        for i in range(15):
            u = (f - 1 - rng.random() * 2.2) / 5; x0, y0, vx, r0 = rng.uniform(26, 50), rng.uniform(26, 66), rng.uniform(-9, 9), rng.uniform(3.5, 6)
            if u <= 0: continue
            d = np.hypot(xx - x0 - vx * u + (smoke - .5) * 9, yy - y0 + 17 * u + (noise(8, 5) - .5) * 7) / (r0 * (.6 + .8 * u)); puff = np.maximum(puff, smooth(1.15, .35, d) * max(0, 1 - u) ** .7)
        puff *= np.clip(.35 + smoke * 1.05, 0, 1) * 1.05; puff = np.clip(puff, 0, .92); col = np.array([mix("void", "grace-dark", .7), C["grace-dark"], C["grace"], mix("grace", "bone", .35)])[np.clip(np.rint(puff * 5.2 + (noise(9, 3) - .5) * 1.4 - .4), 0, 3).astype(int)]
        A = puff; tt = A + a * (1 - A); out = np.where(tt[..., None] > 0, (col * A[..., None] + out * (a * (1 - A))[..., None]) / np.where(tt > 0, tt, 1)[..., None], 0); a = tt
    # poświata i odblask na posadzce (zjawa się unosi)
    live = 1. if anim != "die" else [1, 1, .9, .7, .5, .3, .15, 0][f]
    glow = blur(np.where(np.isin(part, list(ECTO)), dens, 0), 2.6) * .30; out, a = over(out, a, C["grace"][None, None], glow)
    cx = {"idle": 38, "walk": 37, "hit": 36, "die": 36}[anim]; pool = smooth(1.05, .1, np.hypot((xx - cx) / 21, (yy - 75) / 3.6)) * (.40 + (.05 * np.sin(f / n * 2 * np.pi) if loop else 0)) * live
    out, a = over(out, a, C["grace-dark"][None, None], pool)
    a = np.where(a < .02, 0, a); img = np.dstack([np.clip(out, 0, 255) * (a > 0)[..., None], a * 255]).round().astype(np.uint8)
    return Image.fromarray(img, "RGBA").resize((160, 160), Image.NEAREST)


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    for anim, n in (("idle", 6), ("walk", 8), ("hit", 4), ("die", 8)):
        sh = Image.new("RGBA", (160 * n, 160))
        for f in range(n): sh.paste(draw(raw, anim, f, n), (160 * f, 0))
        sh.save(out / f"mob_wraith_{anim}.png", optimize=True)
        if anim == "idle": sh.crop((0, 0, 160, 160)).save(out / "mob_wraith.png", optimize=True)
