#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery -> komórki 110x130 w rampach tokenów -> PNG (x2) i taśmy."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
W, H, S, PX = 110, 130, 6, 2
CX, CYT = 55, 66                                   # oś wskazówki, komórki od lewej-góry
RIN, ROUT, SEG = 27.6, 32.6, 24                     # pierścień czasu
DN = 96                                             # bok klatki drain (komórki), oś w środku
mid = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void"], C["void-2"], C["wall-seam"], C["panel"], mid("panel", "ash-light"), C["ash-light"], mid("ash-light", "flesh-dark", .6)]
CASE = [C["void-2"], C["panel"], C["ash-light"], mid("ash-light", "flesh-dark"), C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]
FACE = [C["flesh"], C["bone-shade"], mid("bone-shade", "bone"), C["bone"], C["bone"]]
RAMP = {2: IRON, 3: IRON[:5], 4: CASE, 6: [C["void"], C["void"], C["void-2"], C["panel"]], 7: [C["scab"], C["blood"], C["blood"], C["alarm"]],
        11: [C["void-deep"], C["void-deep"], C["void"]], 12: [C["void-deep"]], 16: FACE, 17: [C["scab"], C["blood"], C["blood"]]}
YY, XX = np.mgrid[0:H, 0:W]
NEAR = ((1, 0), (-1, 0), (0, 1), (0, -1))
LOW = [.55, 1, .8, .5, .25, .1]                     # jedno uderzenie na pętlę
BITE = [.45, .75, 1, .8, .55, .3]


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, pose):
    im = {k: np.asarray(Image.open(raw / f"{pose}_{k}.png").convert("RGBA")).astype(int) for k in ("id", "lit")}
    a = np.zeros((H, W, 4))
    for y in range(H):
        for x in range(W):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            i = im["id"][s].reshape(-1, 4)
            k = np.where(i[:, 3] > 0, i[:, 0] * 256 + i[:, 1], 0)
            v, c = np.unique(k, return_counts=True)
            p = v[(c * np.where(np.isin(v // 256, (2, 6, 7, 17)), 1.5, 1.0)).argmax()]
            if p:
                m = k == p
                a[y, x] = p // 256, p % 256, i[m, 2].mean() / 255 * 50, im["lit"][s].reshape(-1, 4)[m, 0].mean() / 255
    return a[..., 0].astype(int), a[..., 1], a[..., 2], a[..., 3]


def paint(c, heat=0.0):
    mat, part, z, lit = c
    on = mat > 0
    rng = np.random.default_rng(7)
    grain = np.kron(rng.random((H // 2, W // 2)), np.ones((2, 2))) * .6 + rng.random((H, W)) * .4
    out = np.zeros((H, W, 4))
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    flat = (6, 7, 11, 17)
    for dx, dy in NEAR:
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > 1.0) & (mq != 6) & (mq != 17)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > 1.0)))
    line &= ~np.isin(mat, flat)
    rim &= ~line & (lit > .3)
    for m, ramp in RAMP.items():
        k = on & (mat == m)
        n = len(ramp)
        t = lit * .84 + rim * .2 + (grain - .5) * {2: .18, 4: .1, 16: .22}.get(m, 0)
        if m == 16:
            t = np.clip(t + .1, .2, 1)
        out[k, :3] = np.array(ramp)[np.clip((t[k] * n).astype(int), 0, n - 1)]
        out[k, 3] = 255
    if heat:                                        # czerwień wchodzi od brzegu tarczy, środek zostaje jasny pod wskazówkę
        r = np.hypot(XX + .5 - CX, YY + .5 - CYT)
        d = mat == 16
        hot = [None, C["flesh"], C["blood"], C["alarm"] if heat > .7 else C["blood"]]
        lv = np.clip(((r / 26) ** 2.4 * (1.2 + 2.2 * heat) + (grain - .5) * .7).astype(int), 0, 3)
        for i in (1, 2, 3):
            out[d & (lv == i), :3] = hot[i]
        out[mat == 17, :3] = C["scab"]
        out[mat == 11, :3] = C["scab-dark"] if heat > .6 else C["scab-deep"]
        out[mat == 12, :3] = C["scab-dark"] if heat > .7 else C["scab-deep"]
        h = np.isin(mat, (2, 3, 4)) & ~line
        w = np.round(.32 * heat * 8) / 8 * np.clip(1.5 - np.abs(r - 36) / 40, .3, 1)
        out[h, :3] = (out[..., :3] * (1 - w[..., None]) + C["alarm"] * w[..., None])[h]
    out[line, :3] = C["void-deep"]
    ring = np.zeros_like(on)
    for dx, dy in NEAR:
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    a = out[..., 3] > 0
    assert not (a[-1].any() or a[:, 0].any() or a[:, -1].any()), "bryła dotyka brzegu"
    return out.round().astype(np.uint8)


def polar(n_w, n_h, cx, cy):
    y, x = np.mgrid[0:n_h, 0:n_w]
    x, y = x + .5 - cx, y + .5 - cy
    return np.hypot(x, y), np.degrees(np.arctan2(x, -y)) % 360, x, y


def ring_frame(i):
    """Klatka i: zostało (24-i)/24; pola od kąta i*15 stopni zgodnie z zegarem do dwunastej."""
    o = np.zeros((H, W, 4), np.uint8)
    r, a, x, y = polar(W, H, CX, CYT)
    f = a % 15
    gap = np.minimum(f, 15 - f) * np.pi / 180 * r < .75     # szczelina między polami
    k = (r > RIN) & (r < ROUT) & (a >= i * 15) & ~gap
    shade = np.where(-x - y > 8, 2, np.where(-x - y > -26, 1, 0))
    o[k] = np.array([[*C[n], 255] for n in ("flesh", "bone-shade", "bone")]).astype(np.uint8)[shade[k]]
    o[k & (r > ROUT - 1.1)] = (*C["flesh"].astype(int), 255)
    o[k & (r < RIN + 1.0)] = (*C["flesh-dark"].astype(int), 255)
    return o


def drain(f, seg=0):
    """Wycinek zjadany przez przerwę: od wskazówki (seg*15 stopni) 45 stopni w przód; odpryski lecą na zewnątrz."""
    o = np.zeros((DN, DN, 4), np.uint8)
    c = DN / 2
    r, a, x, y = polar(DN, DN, c, c)
    b = (a - seg * 15) % 360
    span = min(45, 360 - seg * 15)
    q = BITE[f]
    ing = b < span
    fa = a % 15
    gap = np.minimum(fa, 15 - fa) * np.pi / 180 * r < .75
    col = lambda n: (*C[n].astype(int), 255)
    chk = (np.floor(x) + np.floor(y)) % 2 == 0
    wedge = ing & (r > 6) & (r < 23)
    o[wedge & (chk if q < .7 else (chk | (b < 24)))] = col("blood" if q > .5 else "scab")   # klin na tarczy
    edge = np.minimum(b, 360 - b) * np.pi / 180 * r
    o[ing & (r > 4) & (r < 25) & (edge < 1.1)] = col("alarm")
    tr = ing & (r > RIN) & (r < ROUT) & ~gap
    o[ing & (r > RIN - .8) & (r < ROUT + .8)] = col("scab-dark")
    lv = q - b / 45 * .55
    for t, n in ((-9, "scab"), (.12, "blood"), (.38, "alarm")):
        o[tr & (lv > t)] = col(n)
    if q > .9:
        o[tr & (b < 8)] = col("bone")
    bite = tr & (b < 3 + 9 * ((f + 1) % 6) / 6) & ((np.floor(r) + f) % 2 == 0)      # poszarpany, nadgryziony brzeg
    o[bite] = col("scab-dark")
    rng = np.random.default_rng(3)
    bits = []
    for j in range(9):                                # odpryski: promień rośnie co klatkę, pętla się domyka
        p = ((f + j * 5 / 3) % 6) / 6
        ang, rad = np.radians(seg * 15 + rng.uniform(-26, 12) - p * 12), 33.5 + p * 12
        if p < .92:
            bits.append((int(c + np.sin(ang) * rad), int(c - np.cos(ang) * rad), 2 if p < .4 else 1, p))
    for px, py, s, _ in bits:
        o[py:py + s, px - 1:px + s + 1] = o[py - 1:py + s + 1, px:px + s] = col("void-deep")
    for px, py, s, p in bits:
        o[py:py + s, px:px + s] = col("bone" if p < .25 else "alarm" if p < .6 else "blood")
    return o


def up(a):
    return Image.fromarray(a).resize((a.shape[1] * PX, a.shape[0] * PX), Image.NEAREST)


def save(im, n):
    im.save(OUT / f"floor_watch_{n}.png", optimize=True)
    print(n, im.size, "ramka", im.getbbox())


def main():
    raw = Path(sys.argv[1])
    fr = cells(raw, "frame")
    save(up(paint(fr)), "frame")
    save(up(paint(cells(raw, "hand"))).crop((CX * PX - 12, CYT * PX - 56, CX * PX + 12, CYT * PX + 24)), "hand")   # oś (12, 56)
    save(up(np.concatenate([ring_frame(i) for i in range(SEG)], 1)), "ring")
    save(up(np.concatenate([drain(f) for f in range(6)], 1)), "drain")
    save(up(np.concatenate([np.concatenate([drain(f, s) for f in range(6)], 1) for s in range(SEG)], 0)), "drain_24")
    save(up(np.concatenate([paint(fr, q) for q in LOW], 1)), "low")


if __name__ == "__main__":
    main()
