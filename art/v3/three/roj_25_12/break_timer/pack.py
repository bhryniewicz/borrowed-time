#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery -> komórki 100x100 w rampach tokenów -> PNG 200x200 (x2) i taśmy."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
N, S, PX, CX, CYT = 100, 6, 2, 50, 44            # oś wskazówki w komórkach od lewej-góry
SHAKE = [(0, 0), (-2, 0), (1, -1), (2, 1), (-1, 1), (1, 0)]   # przesunięcie klatek alarmu, komórki
HEAT = [.55, 1, .7, 1, .8, .4]
mid = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void"], C["void-2"], C["wall-seam"], C["panel"], mid("panel", "ash-light"), C["ash-light"], mid("ash-light", "flesh-dark", .6)]
BRASS = [C["void-2"], mid("void", "gold-dark", .35), mid("void", "gold-dark", .65), C["gold-dark"], mid("gold-dark", "gold", .4), C["gold"]]
COPPER = [C["void-2"], C["scab-dark"], mid("scab-dark", "gold-dark", .35), mid("scab-dark", "gold-dark", .7), mid("gold-dark", "flesh-dark"), mid("flesh-dark", "gold", .5)]
BONE = [C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade"), C["bone-shade"], C["bone"]]
RAMP = {2: IRON, 3: IRON[:4], 4: BRASS, 5: BONE, 6: [C["void"], C["void"], C["void-2"]], 7: [C["scab"], C["blood"], C["alarm"], C["alarm"]], 10: COPPER,
        12: [C["void-deep"]], 16: [C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade"), mid("flesh", "bone-shade"), C["bone-shade"]], 17: [C["scab-dark"], C["scab"], C["scab"]]}
YY, XX = np.mgrid[0:N, 0:N]
NEAR = ((1, 0), (-1, 0), (0, 1), (0, -1))


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, pose):
    im = {k: np.asarray(Image.open(raw / f"{pose}_{k}.png").convert("RGBA")).astype(int) for k in ("id", "lit")}
    a = np.zeros((N, N, 4))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            i = im["id"][s].reshape(-1, 4)
            k = np.where(i[:, 3] > 0, i[:, 0] * 256 + i[:, 1], 0)
            v, c = np.unique(k, return_counts=True)
            p = v[(c * np.where(np.isin(v // 256, (6, 7, 17)), 1.5, 1.0)).argmax()]
            if p:
                m = k == p
                a[y, x] = p // 256, p % 256, i[m, 2].mean() / 255 * 50, im["lit"][s].reshape(-1, 4)[m, 0].mean() / 255
    return a[..., 0].astype(int), a[..., 1], a[..., 2], a[..., 3]


def paint(c, heat=0.0):
    mat, part, z, lit = c
    on = mat > 0
    rng = np.random.default_rng(7)
    grain = np.kron(rng.random((N // 2, N // 2)), np.ones((2, 2))) * .6 + rng.random((N, N)) * .4
    out = np.zeros((N, N, 4))
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in NEAR:
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (z - zq > 1.0) & (mq != 6) & (mq != 17)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & ((mq == 0) | ((q != part) & (z - zq < -1.0)))
    line &= ~np.isin(mat, (6, 7, 17))
    rim &= ~line & (lit > .3)
    for m, ramp in RAMP.items():
        k = on & (mat == m)
        n = len(ramp)
        t = lit * .84 + rim * .22 + ((grain - .5) * (.18 if m == 2 else .03 if m in (4, 10) else .2 if m == 16 else 0))
        if m == 16:
            t = np.clip(t + .12, .2, 1)
        out[k, :3] = np.array(ramp)[np.clip((t[k] * n).astype(int), 0, n - 1)]
        out[k, 3] = 255
    if heat:                                        # czerwień alarmu: tarcza, pole liczby, rogi, odblask na metalu
        r = np.hypot(XX + .5 - CX, YY + .5 - CYT)
        d = mat == 16
        hot = np.array([C["scab-dark"], C["scab-dark"], C["scab"], C["alarm"]])
        lv = np.clip(((r / 24) ** 3 * 2.2 + heat * 1.3 + (grain - .5) * .3).astype(int), 0, 3)
        out[d, :3] = hot[lv[d]]
        out[mat == 6, :3] = C["bone-shade"]
        out[mat == 12, :3] = C["scab-dark"] if heat > .75 else C["scab-deep"]
        h = np.isin(mat, (2, 3, 4, 5, 10)) & ~line
        w = np.where(mat == 5, .5, .32) * heat
        w = np.floor(w * 8) / 8
        out[h, :3] = (out[..., :3] * (1 - w[..., None]) + C["alarm"] * w[..., None])[h]
    out[line, :3] = C["void-deep"]
    ring = np.zeros_like(on)
    for dx, dy in NEAR:
        ring |= shift(on, dx, dy, False)
    ring &= ~on
    out[ring] = (*C["void-deep"], 255)
    if heat > .9:                                   # błysk obrysu
        body = on | ring
        halo = np.zeros_like(on)
        for dx, dy in NEAR:
            halo |= shift(body, dx, dy, False)
        out[halo & ~body] = (*C["blood"], 255)
    a = out[..., 3] > 0
    assert not (a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any()), "bryła dotyka brzegu"
    return out.round().astype(np.uint8)


def arc(i):
    """Klatka i: zostało (15-i)/15; łuk od kąta wskazówki zgodnie z zegarem do dwunastej."""
    o = np.zeros((N, N, 4), np.uint8)
    x, y = XX + .5 - CX, YY + .5 - CYT
    r, a = np.hypot(x, y), np.degrees(np.arctan2(x, -y)) % 360
    k = (r > 9.5) & (r < 18.6) & (a >= i * 24) & (i < 15)
    o[k] = (*C["blood"].astype(int), 255)
    o[k & (r < 11.4)] = (*C["scab"].astype(int), 255)
    o[k & (r > 16.9)] = (*C["scab"].astype(int), 255)
    e = np.zeros_like(k)
    for dx, dy in NEAR:
        e |= k & ~shift(k, dx, dy, False)
    o[e] = (*C["scab-dark"].astype(int), 255)
    return o


def up(a):
    return Image.fromarray(a).resize((a.shape[1] * PX, a.shape[0] * PX), Image.NEAREST)


def save(im, n):
    im.save(OUT / f"break_timer_{n}.png", optimize=True)
    print(n, im.size, "ramka", im.getbbox())


def main():
    raw = Path(sys.argv[1])
    fr = cells(raw, "frame")
    save(up(paint(fr)), "frame")
    save(up(paint(cells(raw, "unlimited"))), "unlimited")
    h = up(paint(cells(raw, "hand")))
    save(h.crop((CX * PX - 12, CYT * PX - 48, CX * PX + 12, CYT * PX + 24)), "hand")     # oś (12, 48)
    save(up(np.concatenate([arc(i) for i in range(16)], 1)), "fill")
    save(up(np.concatenate([shift(paint(fr, q), *d) for d, q in zip(SHAKE, HEAT)], 1)), "alarm")


if __name__ == "__main__":
    main()
