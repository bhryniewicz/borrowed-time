#!/usr/bin/env python3
"""python3 pack.py <surowe> <assets/sprites/v3/roj> [podgląd] – rendery part/normalna/głębokość → sprite 120×120 ×2."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, NAME = 120, 6, "trap_sacred_light"


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


RAMP = {1: [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark")],
        2: [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"]],
        3: [C["void-deep"], mix("void", "gold-dark", .22), mix("void", "gold-dark", .5), mix("void", "gold-dark", .68), mix("void", "gold-dark", .86), C["gold-dark"], mix("gold-dark", "gold", .6)],
        4: [C["void-deep"], mix("void", "scab-deep"), C["scab-dark"], mix("scab-dark", "flesh-dark", .25), mix("scab-dark", "flesh-dark", .5), mix("scab-dark", "flesh-dark", .8), C["flesh-dark"]],
        8: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], C["scab"]],
        13: [C["void-deep"]] * 3 + [C["void"]] * 2 + [C["void-2"]] * 2}
GLASS = [C["void"], C["wall-seam"], C["panel"], C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]
L = np.array([-.55, .66, .52]) / np.linalg.norm([-.55, .66, .52])
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw):
    a, nr, ps = (np.asarray(Image.open(raw / f"raw_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "pos"))
    m, part, z, n = np.zeros((N, N), int), np.zeros((N, N), int), np.full((N, N), -300.), np.zeros((N, N, 3))
    key = np.where(a[..., 3] > 128, a[..., 0] * 256 + a[..., 1], 0).astype(int)
    d = (ps[..., 0] + ps[..., 1] / 255) / 255 * 200 - 300
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            v, c = np.unique(key[s], return_counts=True)
            c = c * np.where(np.isin(v // 256, [3, 9, 1]), 1.25, 1.)     # cienkie okucia nie giną
            k = v[c.argmax()]
            if k:
                q = key[s] == k
                m[y, x], part[y, x], z[y, x] = k // 256, k % 256, d[s][q].mean()
                n[y, x] = nr[s][q][:, :3].mean(0) / 127.5 - 1
    return m, part, z, n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)


def shadow(z, on):
    """Cień od słońca z lewej-góry i zagłębienia, liczone po głębokości."""
    sh, ao = np.zeros((N, N)), np.zeros((N, N))
    for i in range(1, 15):
        q = shift(z, round(i * .8), i, -300.)
        sh = np.maximum(sh, ((q > z + i * .75 + 1.2) & (q < z + i * .75 + 16)) * (1 - i / 22))
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            ao += np.clip(shift(z, dx, dy, -300.) - z - 2, 0, 7) / 7
    return sh * on, ao / 81 * on


def light(pos, z, n, p, r):
    v = np.stack([p[0] - pos[1] - .5, pos[0] + .5 - p[1], p[2] - z], 2)
    dist = np.linalg.norm(v, axis=2)
    return np.clip((n * v).sum(2) / np.maximum(dist, .1) * .8 + .2, 0, 1) * np.clip(1 - dist / r, 0, 1) ** 1.4


def paint(raw, work):
    m, part, z, n = cells(raw)
    pts = json.loads((raw / "pts.json").read_text())
    on = m > 0
    pos = np.mgrid[0:N, 0:N].astype(float)
    y, x = pos
    rnd = np.random.default_rng(7)
    grit = rnd.random((N, N))
    patch = np.asarray(Image.fromarray(rnd.random((30, 40)).astype(np.float32)).resize((N, N), Image.BILINEAR))
    sh, ao = shadow(z, on)
    dith = BAY[y.astype(int) % 4, x.astype(int) % 4] - .5
    lum = np.clip(n @ L, 0, 1) * (1 - .62 * sh) * .78 + .16 + n[..., 1] * .05 - ao * .5
    lum += (patch - .5) * .16 + (grit > .95) * .07 - (grit < .05) * .09
    lum -= np.clip((y - 96) / 24, 0, 1) * .10
    img = np.zeros((N, N, 3))
    k = {q: np.array(v) for q, v in pts.items()}
    white = light(pos, z, n, k["core"], 46 if work else 24) * (1.0 if work else .45)
    if work:
        white += light(pos, z, n, k["nose"], 30) * .5 + light(pos, z, n, k["tube"], 22) * .6 + light(pos, z, n, k["ring"], 20) * .3
    for i, r in RAMP.items():
        v = np.clip((lum + white * .35) * 6.4 + dith * .5, 0, 6).round().astype(int)
        img = np.where((m == i)[..., None], np.array(r)[v], img)
    # szkło i lustra: ukośne odbicie zamiast plastikowego cienia
    diag = (x * .8 + y * .6)
    refl = np.where(np.sin(diag * .42 + part * 1.7) > .72, .22, 0) + np.where(np.sin(diag * .42 + part * 1.7 - .9) > .93, .12, 0)
    dc = np.hypot(x - k["core"][0], (y - k["core"][1]))
    base = .22 + np.clip(n @ L, 0, 1) * .34 + refl - sh * .15 - ao * .3
    if work:
        base = base * .7 + np.clip(1.15 - dc / 34, 0, 1) * .75
    gl = {5: base + (0 if work else np.clip(1 - dc / 15, 0, 1) * .32),
          6: base * .9 + (.34 if work else .02), 12: base * .7 + (.45 if work else .05) + np.where(np.abs(x - k["tube"][0]) < 1.6, .25, 0),
          7: np.full((N, N), 1.0 if work else .72) + np.clip(n @ L, 0, 1) * .15}
    for i, v in gl.items():
        q = np.clip(v * 7 + dith * .6, 0, 7).round().astype(int)
        img = np.where((m == i)[..., None], np.array(GLASS)[q], img)
    for q, rad in (("lens1", 9.5), ("lens2", 5.)):                     # sierp odbicia: soczewka ma być szkłem
        ax, ay = x + .5 - k[q][0], y + .5 - k[q][1]
        d1, d2 = np.hypot(ax / .8, ay), np.hypot((ax - 2) / .8, ay - 2)
        near = (m == 6) & (abs(z - k[q][2]) < 9)
        img[near & (d1 < rad) & (d2 > rad - .8) & (ax + ay < 1)] = C["bone"] if work else C["bone-shade"]
        img[near & (d1 > rad - 3.5) & (d1 < rad - 1) & (ax + ay > rad * .8)] = C["bone"] if work else C["flesh-dark"]
    img[m == 9] = mix("scab", "flesh-dark", .55)
    img[m == 11] = C["bone-shade"]
    img[(m == 11) & (sh + ao > .25)] = C["flesh"]
    hot = np.hypot(x - k["red"][0], y - k["red"][1])
    img[m == 10] = C["blood"]
    img[(m == 10) & (hot < 1.6)] = C["alarm"]
    near = light(pos, z, n, k["red"], 9)[..., None] * .5 * np.isin(m, [1, 2])[..., None]
    img = img * (1 - near) + C["blood"] * near
    # kreska wewnętrzna na dalszej z dwóch części, blik krawędzi od światła
    ln, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, -300.)
        ln |= on & (q > 0) & (q != part) & (zq > z + 1.6)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (zq < z - 2.5)
    lit = rim & ~ln & (sh < .3) & np.isin(m, [1, 2, 3])
    img[lit & (m != 3)] = (C["ash-light"] * .75 + C["flesh-dark"] * .25)
    img[lit & (m == 3)] = mix("gold-dark", "gold", .45)
    img[lit & (m == 3) & (lum > .74)] = C["gold"]
    dark = ln & ~((np.isin(m, [5, 6, 7])) & work & (dc < 13))
    img[dark] = img[dark] * .25 + C["void-deep"] * .75
    alpha = on * 1.
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    ring &= ~on
    img[ring], alpha[ring] = C["void-deep"], 1
    if work:
        a, b = k["nose"][:2], k["far"][:2]
        u = (b - a) / np.linalg.norm(b - a)
        t = (x + .5 - a[0]) * u[0] + (y + .5 - a[1]) * u[1]
        o = np.abs((x + .5 - a[0]) * -u[1] + (y + .5 - a[1]) * u[0])
        end = 38.
        fade = np.clip(1 - t / end, 0, 1)
        for w, col, al in ((6.4, "flesh", .30), (4.4, "bone-shade", .62), (2.4, "bone", 1.)):
            beam = (t > -1) & (o < w - t * .02) & (fade + dith * .45 > .16)
            over = beam & ((~on) | (m == 7) & (t > -1))
            aa = al * np.clip(fade * 1.7, 0, 1)
            aa = np.ceil(aa * 6) / 6
            na = alpha + aa * (1 - alpha)
            c = (C[col] * aa[..., None] + img * (alpha * (1 - aa))[..., None]) / np.maximum(na, 1e-6)[..., None]
            img[over], alpha[over] = c[over], na[over]
        halo = np.clip(1 - np.hypot(x - a[0], y - a[1]) / 13, 0, 1)       # poświata wylotu
        g = (np.ceil(np.clip(halo + dith * .18, 0, 1) * 5) / 5) * .42 * (alpha < .05) * (halo > .05)
        img[g > 0], alpha = C["bone-shade"], np.maximum(alpha, g)
        for pth in ARCS:                                                    # wyładowania na cewce
            for (x0, y0), (x1, y1) in zip(pth, pth[1:]):
                for q in np.linspace(0, 1, 24):
                    xx, yy = round(k["ring"][0] + x0 + (x1 - x0) * q), round(k["ring"][1] + y0 + (y1 - y0) * q)
                    img[yy, xx], alpha[yy, xx] = C["bone"], 1
    rgba = np.dstack([img, alpha * 255]).round().clip(0, 255).astype(np.uint8)
    return Image.fromarray(rgba).resize((N * 2, N * 2), Image.NEAREST)


ARCS = [[(-14, 0), (-18, -3), (-17, 2), (-22, 1), (-21, 6)], [(14, 1), (17, 4), (16, 7), (20, 9), (19, 12)],
        [(-9, 3), (-11, 7), (-8, 9), (-10, 14)]]


def preview(ims, path):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB")
    W = Image.new("RGB", (1500, 1240), "#1b1a1d")
    for i, im in enumerate(ims):
        bg = floor.crop((520 + i * 260, 640, 760 + i * 260, 880))
        W.paste(im, (10 + i * 250, 5), im)
        f = bg.copy(); f.paste(im, (0, 0), im)
        W.paste(f, (520 + i * 250, 5))
        big = (Image.new("RGB", im.size, "#1b1a1d") if i == 0 else bg).copy()
        big.paste(im, (0, 0), im)
        W.paste(big.resize((720, 720), Image.NEAREST), (10 + i * 740, 260))
    W.crop((0, 0, 1480, 990)).save(path)


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    ims = [paint(raw, False), paint(raw, True)]
    ims[0].save(out / f"{NAME}.png", optimize=True)
    ims[1].save(out / f"{NAME}_work.png", optimize=True)
    if len(sys.argv) > 3:
        preview(ims, sys.argv[3])
    print([(i.size, i.getbbox()) for i in ims])
