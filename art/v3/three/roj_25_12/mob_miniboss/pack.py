#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → mob_miniboss_{idle,walk,hit,die,cast}.png (klatki 240×240, kratka 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, STEPS = 120, 6, 9
COUNT = {"idle": 6, "walk": 8, "hit": 4, "die": 10, "cast": 8}
MS = {"idle": 170, "walk": 110, "hit": 80, "die": 100, "cast": 100}
EYE, ORB, DIAL, HAT = 8, 10, 11, 7
RAMP = {1: ["scab-deep", "scab-dark", "flesh-dark", "flesh", "bone-shade"], 2: ["void-deep", "scab-deep", "scab-dark", "scab", "scab", "blood"],
        3: ["void-deep", "void", "void-2", "panel", "ash-light"], 4: ["scab-deep", "flesh-dark", "bone-shade", "bone"],
        5: ["scab-deep", "gold-dark", "gold", "gold", "bone"], 6: ["scab-dark", "scab", "blood", "alarm"],
        7: ["void-deep", "iron-shadow", "void-2", "panel", "ash-light", "flesh-dark"], 8: ["alarm"], 9: ["void-deep", "void-deep", "scab-dark"],
        10: ["alarm"], 11: ["flesh", "bone-shade", "bone"], 12: ["void", "ash-light"], 13: ["scab-deep", "gold-dark", "gold", "gold"],
        14: ["flesh-dark", "flesh", "bone-shade", "bone"]}
GAIN = {1: .74, 2: .8, 3: 1.05, 4: .85, 5: .66, 11: .8, 13: .72, 14: .74}
# die: próg rozpadu na klatkę (0 = cały, 1 = nic)
DISS = [0, 0, 0, 0, .10, .30, .52, .74, .92, 1.1]


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


def noise(seed, cell):
    g = np.random.default_rng(seed).random((N // cell + 3, N // cell + 3))
    y, x = np.mgrid[0:N, 0:N] / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


DN = .6 * noise(5, 9) + .4 * noise(6, 4)
DN = (DN - DN.min()) / (DN.max() - DN.min())


def puffs(img, on, f):
    """Dym/ektoplazma przy rozpadzie: kłęby rosną, unoszą się i rzedną. Trzy tony zieleni, brzeg poszarpany."""
    rng = np.random.default_rng(11)
    Y, X = np.mgrid[0:N, 0:N]
    rag = noise(21, 5) - .5
    dens = np.zeros((N, N))
    for i in range(46):
        x0, y0, born, vy, vx, r0 = rng.uniform(36, 84), rng.uniform(80, 113), 3 + i * 4.4 / 46, rng.uniform(1.5, 5), rng.uniform(-1.3, 1.3), rng.uniform(8, 13)
        a = f - born
        if a <= 0:
            continue
        r = r0 * min(1, .45 + .3 * a) * max(0, 1 - max(0, a - 1.2) / 3.9)
        x, y = x0 + vx * a + 2 * np.sin(a + i), y0 - vy * a - .35 * a * a
        if r < 1:
            continue
        d = 1 - np.hypot(X - x, (Y - y) * 1.1) / r + np.roll(rag, (-f * 5, i * 7), (0, 1)) * .9
        dens = np.maximum(dens, d)
    m = dens > .12
    lit = dens + (shift(dens, 1, 1) < dens) * .16
    col = np.where((lit > .98)[..., None], C["grace"], np.where((lit > .72)[..., None], C["grace"] * .5 + C["grace-dark"] * .5, np.where((lit > .42)[..., None], C["grace-dark"], C["grace-dark"] * .55 + C["void-2"] * .45)))
    img[m] = col[m]
    return m


def frame(raw, strip, f):
    ids, lit, glow = (blocks(raw / f"{k}_{strip}{f}.png") for k in ("id", "lit", "glow"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((N, N), int)
    pri = {EYE: .2, 9: .4, 4: .34, 13: .3, 5: .34, ORB: .3}                                   # drobne, ważne części wygrywają mniejszym udziałem
    for y, x in zip(*np.nonzero(key.any(-1))):
        v, c = np.unique(key[y, x], return_counts=True)
        w = c / (S * S) / np.array([pri.get(q // 256, .5) for q in v])
        best = v[w.argmax()]
        k[y, x] = best if best or c[0] > S * S * .55 else v[1:][c[1:].argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, z, lum, gl = k // 256, avg(ids)[..., 2] * 120 / 255, avg(lit)[..., 0] / 255, avg(glow)[..., 0] / 255
    on = k > 0
    if strip == "die":                                                              # rozpad: szum + od góry w dół; cylinder zostaje
        yy = np.mgrid[0:N, 0:N][0] / N
        body = on & ~((k % 256 >= 60) & (k % 256 <= 62))
        thr = .72 * DN + .28 * yy
        gone = body & (thr < DISS[f])
        ember = body & ~gone & (thr < DISS[f] + .035) & (DISS[f] > 0)
        on = on & ~gone
        k, mat = np.where(gone, 0, k), np.where(gone, 0, mat)
    solid = on & (mat != ORB)
    seam, rim, red = (np.zeros_like(on) for _ in range(3))
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        seam |= solid & (q > 0) & (q != k) & (q // 256 != ORB) & (zq > z + 2.4)
        edge = solid & (q != k) & ((q == 0) | (zq < z - 5))
        if dx == 1 or dy == 1:
            rim |= edge
        if dx == -1:
            red |= solid & (q == 0)
    val = np.clip(lum, 0, 1) ** .8
    val = np.where(rim, np.maximum(val, .3) + .2, val)
    val = np.where(seam, val * .35, val)
    if strip == "hit" and f < 2:
        val = val + (.32, .12)[f]
    Y = np.arange(N)[:, None]
    val *= 1 - .14 * np.clip((Y - 80) / 40, 0, 1)
    img = np.zeros((N, N, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val * GAIN.get(i, 1), 0, 1) * STEPS) / STEPS * (len(r) - 1)
        lo = np.minimum(t.astype(int), max(len(r) - 2, 0))
        img = np.where((mat == i)[..., None], r[lo] + (r[np.minimum(lo + 1, len(r) - 1)] - r[lo]) * (t - lo)[..., None], img)
    # czerwona kontra i blask zaklęcia
    g = np.round(np.clip(gl * .95, 0, .8) * 5) / 5 * ~seam * ~np.isin(mat, (EYE, ORB))
    g = np.maximum(g * .7, red * .45 * ~np.isin(mat, (EYE, ORB)))[..., None]
    img = img * (1 - g) + (C["blood"] + (C["alarm"] - C["blood"]) * np.clip(g * 1.6 - .3, 0, 1)) * g
    # oczy: jądro jasne
    ey = mat == EYE
    img[ey & shift(ey, 0, 1)] = C["alarm"]
    img[ey & ~shift(ey, 0, 1)] = (C["alarm"] + C["bone"]) / 2
    orb = (k == ORB * 256 + 110)
    if orb.any():
        oy, ox = np.nonzero(orb)
        cy, cx, R = oy.mean(), ox.mean(), max(np.ptp(oy), np.ptp(ox), 2) / 2 + .5
        for y, x in zip(oy, ox):
            u = np.hypot(x - cx, y - cy) / R + .14 * ((x * 5 + y * 3 + f * 2) % 4 - 1.5) / 1.5
            img[y, x] = C["bone"] if u < .42 else (C["alarm"] + C["bone"]) / 2 if u < .66 else C["alarm"] if u < .95 else C["blood"]
    if strip == "die":
        img[ember & on] = C["grace"]
    if strip == "cast" and f in (1, 2, 3, 4, 5):                                          # iskry wciągane / wyrzucane
        rng = np.random.default_rng(40 + f)
        if orb.any():
            for a in np.linspace(0, 6.28, 11)[:-1] + rng.random(10) * .5:
                d = R + rng.uniform(3, 12 if f < 4 else 17)
                y, x = int(cy + np.sin(a) * d), int(cx + np.cos(a) * d)
                if 1 < y < N - 2 and 1 < x < N - 2 and not solid[y, x]:
                    img[y, x], on[y, x] = C["alarm"] if rng.random() < .6 else C["bone-shade"], True
    if strip == "hit" and f < 2:                                                         # iskry trafienia (z prawej, bez krwi)
        rng = np.random.default_rng(3)
        for a, q in zip(rng.uniform(-1.2, 1.2, 12), rng.uniform(6, 12, 12)):
            for t in range(3 - f):
                d = q + f * 8 + t
                y, x = int(48 + np.sin(a) * d), int(76 + np.cos(a) * d)
                img[y, x], on[y, x] = (C["bone"], C["gold"])[f], True
    out = np.zeros((N, N, 4), np.uint8)
    if strip == "die":
        fog = puffs(img, on, f)
        body_on = on & ~fog
        on = on | fog
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    hard = on & (mat != ORB) & (k > 0) if strip != "die" else body_on
    ring = (shift(hard, 1, 0) | shift(hard, -1, 0) | shift(hard, 0, 1) | shift(hard, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def preview(sets, work, game):
    floor = game.crop((150, 330, 630, 570))
    sheet = Image.new("RGB", (2400, 5 * 240 + 740), "#1b1a1d")
    for r, (s, ims) in enumerate(sets.items()):
        bg = game.crop((560, 640, 1040, 880)).resize((240, 120)).resize((240, 240))
        for i, im in enumerate(ims):
            if s in ("walk", "cast"):
                sheet.paste(game.crop((560 + i * 20, 640, 800 + i * 20, 880)), (i * 240, r * 240))
            sheet.paste(im, (i * 240, r * 240), im)
    a = sets["idle"][0]
    big = a.resize((720, 720), 0)
    fl = game.crop((560, 640, 800, 880)).resize((720, 720), 0)
    sheet.paste(big, (0, 1210), big); fl.paste(big, (0, 0), big); sheet.paste(fl, (730, 1210))
    c = sets["cast"][4].resize((720, 720), 0); sheet.paste(c, (1460, 1210), c)
    sheet.save(work / "podglad.png")
    # kadr gry 1:1
    g = game.crop((150, 200, 1110, 740)); sc = g.copy()
    for s, f, x, y in (("idle", 0, 0, 60), ("walk", 2, 240, 60), ("cast", 4, 480, 60), ("die", 5, 720, 60), ("walk", 6, 120, 290), ("hit", 0, 420, 290)):
        sc.paste(sets[s][f], (x, y), sets[s][f])
    Image.fromarray(np.asarray(sheet)[720:1200]).save(work / "podglad_die_cast.png")
    sc.save(work / "podglad_gra.png")
    fr, dur = [], []
    base = game.crop((560, 640, 800, 880))
    for s, rep in (("idle", 2), ("walk", 3), ("cast", 2), ("hit", 2), ("die", 1)):
        for _ in range(rep):
            for im in sets[s]:
                b = base.copy(); b.paste(im, (0, 0), im); fr.append(b.resize((480, 480), 0)); dur.append(MS[s])
    dur[-1] = 900
    pal = Image.new("RGB", (960, 480)); pal.paste(fr[0], (0, 0)); pal.paste(fr[-5], (480, 0))
    q = pal.quantize(255, dither=0)
    fr = [i.quantize(palette=q, dither=0) for i in fr]
    fr[0].save(work / "podglad.gif", save_all=True, append_images=fr[1:], duration=dur, loop=0)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    for s, ims in sets.items():
        tape = Image.new("RGBA", (240 * len(ims), 240))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 240, 0))
        tape.save(OUT / f"mob_miniboss_{s}.png", optimize=True)
        print(s, tape.size, [im.getbbox() for im in ims])
    preview(sets, work, Image.open(sys.argv[3]).convert("RGB"))
