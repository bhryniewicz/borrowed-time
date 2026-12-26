#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery three.js -> komórki w tokenach palety -> assets/sprites/v3/roj/trans_floor_extras_*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, S = ROOT / "assets/sprites/v3/roj", 4
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}


def mix(a, b, t):
    return (C[a] * (1 - t) + C[b] * t).round()


C.update({"g0": mix("void-deep", "grace-dark", .38), "g1": mix("void", "grace-dark", .72), "g2": C["grace-dark"], "g3": mix("grace-dark", "grace", .55),
          "g4": C["grace"], "g5": mix("grace", "bone", .28), "hot": mix("alarm", "bone", .55), "p1": mix("bone-shade", "bone", .5),
          "s1": mix("ash-light", "steel-dark", .6), "s2": C["steel-dark"], "s3": mix("steel-dark", "steel", .6), "s4": mix("steel", "bone", .35)})
NEAR = ((1, 0), (-1, 0), (0, 1), (0, -1))
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
HEAT = {4: "bone", 5: "hot", 6: "alarm", 7: "blood", 8: "scab"}
RAMP = {9: ["flesh-dark", "flesh", "bone-shade", "p1", "p1"], 10: ["void-2", "panel", "ash-light", "ash-light", "steel-dark"], 11: ["scab-dark", "scab", "blood", "blood", "alarm"],
        12: ["scab-dark"], 13: ["scab-deep", "scab-dark", "scab", "scab"], 14: ["scab-deep", "scab-dark", "scab", "scab", "blood"], 15: ["flesh"]}
INK = {1: "scab", 2: "blood", 3: "flesh-dark", 4: "ash-light", 5: "bone-shade"}


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, k, i, p, s=S):
    a = np.asarray(Image.open(raw / f"{k}_{i}_{p}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // s, a.shape[1] // s
    return a.reshape(h, s, w, s, 4).swapaxes(1, 2).reshape(h, w, s * s, 4)


def cells(raw, k, i, boost=(), need=.5):
    """Bryła o największym udziale w komórce -> materiał, część, głębokość, światło."""
    a = load(raw, k, i, "id")
    f = raw / f"{k}_{i}_lit.png"
    lt = load(raw, k, i, "lit") if f.exists() else a
    h, w = a.shape[:2]
    mat, part, z, lit = (np.zeros((h, w)) for _ in range(4))
    ink = load(raw, k, i, "ink")[..., 0] if (raw / f"{k}_{i}_ink.png").exists() else None
    ik = np.zeros((h, w), int)
    for y, x in zip(*np.nonzero((a[..., 3] > 0).any(-1))):
        q = np.where(a[y, x, :, 3] > 0, a[y, x, :, 0] * 256 + a[y, x, :, 1], 0).astype(int)
        v, c = np.unique(q, return_counts=True)
        if c[v > 0].sum() < need * S * S:
            continue
        c = np.where(v == 0, 0, c * np.where(np.isin(v // 256, boost), 1.8, 1.0))
        p = v[c.argmax()]
        m = q == p
        mat[y, x], part[y, x], z[y, x] = p // 256, p % 256, a[y, x, m, 2].mean() / 255 * 200
        lit[y, x] = lt[y, x, m, 0].mean() / 255
        if ink is not None and mat[y, x] == 9:
            iv, ic = np.unique((ink[y, x, m] / 40).round().astype(int), return_counts=True)
            ik[y, x] = iv[(ic * np.where(iv > 0, 1.3, 1)).argmax()]
    return mat, part, z, lit, ik


def ring(on):
    o = np.zeros_like(on)
    for d in NEAR:
        o |= shift(on, *d)
    return o & ~on


def ghost(raw, k, i):
    mat, part, z, lit, _ = cells(raw, k, i, (2,), .45)
    h, w = mat.shape
    yy = np.arange(h)[:, None] / h + np.zeros((h, w))
    fade = np.clip((yy - .38) / .52, 0, 1)                            # ogon rzednie i ciemnieje
    t = np.clip(lit * 1.02 - fade * .32, 0, .999)
    ramp = np.array([C[n] for n in ("g1", "g2", "g2", "g3", "g4", "g5")])
    out = np.zeros((h, w, 4))
    out[..., :3] = ramp[(t * 6).astype(int)]
    al = np.array([232, 200, 160, 120, 84])[(fade * 4.999).astype(int)]
    on = mat > 0
    line = np.zeros_like(on)
    for d in NEAR:                                                    # kreska między ręką a tułowiem
        line |= on & (shift(mat, *d) == 1) & (shift(part, *d) != part) & (shift(z, *d) - z > 1.5) & (mat == 1)
    out[line, :3] = C["g1"]
    out[mat == 3, :3] = C["g3"]
    out[..., 3] = np.where(on, al, 0)
    out[mat == 2] = (*C["void-deep"], 245)
    r = ring(on)
    out[r] = np.dstack([np.broadcast_to(C["g0"], (h, w, 3)), al * .8])[r]
    return out


def sparks(raw, i):
    mat, *_ = cells(raw, "sparks", i, (4, 5), .24)
    h, w = mat.shape
    out = np.zeros((h, w, 4))
    y, x = np.mgrid[0:h, 0:w]                                         # łuna wokół styku, 3 stopnie alfy
    d = np.hypot(x - 11.5, y - 103.5)
    for r, a in ((10, 30), (7, 60), (4, 100)):
        out[d < r + (i % 2)] = (*C["blood"], a)
    for m, n in HEAT.items():
        out[mat == m] = (*C[n], 255)
    return out


def order(raw, i):
    mat, part, z, lit, ik = cells(raw, "order", i, (12,), .5)
    h, w = mat.shape
    rs = np.asarray(Image.fromarray((np.random.default_rng(3).random((8, 6)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255 - .5
    grain = rs + np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] * .12       # duże, łagodne zacieki
    out = np.zeros((h, w, 4))
    for m, ramp in RAMP.items():
        t = np.clip(lit * (1.0 if m == 9 else .92) + (grain * .16 if m == 9 else 0), 0, .999)
        out[mat == m, :3] = np.array([C[n] for n in ramp])[(t * len(ramp)).astype(int)][mat == m]
    for n, c in INK.items():
        out[(mat == 9) & (ik == n), :3] = C[c]
    out[(mat == 9) & (lit < .55) & (ik > 0), :3] *= .72
    on = mat > 0
    line = np.zeros_like(on)
    for d in NEAR:
        mq = shift(mat, *d)
        line |= on & (mq > 0) & (shift(part, *d) != part) & (shift(z, *d) - z > 1) & ~np.isin(mq, (12, 15)) & (mat != 12)
    out[on, 3] = 255
    out[line, :3] = C["void"]
    out[ring(on & (mat != 15))] = (*C["void"], 255)
    return out


def soft(raw, k, i, ramp, amax, steps, lo):
    a = load(raw, k, i, "soft", 2).mean(2)
    al = a[..., 1] / 255
    lum = np.where(al > 0, a[..., 0] / np.maximum(a[..., 1], 1e-6), 0)
    h, w = al.shape
    b = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    q = np.floor(al * steps + .5 + b * .18).clip(0, steps) / steps
    r = np.array([C[n] for n in ramp])
    out = np.zeros((h, w, 4))
    out[..., :3] = r[(np.clip(lum + b * .06, 0, .999) * len(r)).astype(int)]
    out[..., 3] = np.where(q > 0, lo + (amax - lo) * q, 0)
    return out


def save(fr, px, n):
    a = np.concatenate(fr, 1).round().clip(0, 255).astype(np.uint8)
    a[a[..., 3] == 0] = 0
    im = Image.fromarray(a)
    im.resize((im.width * px, im.height * px), Image.NEAREST).save(OUT / f"trans_floor_extras_{n}.png", optimize=True)
    edge = [i for i, f in enumerate(fr) if f[0, :, 3].any() or f[-1, :, 3].any() or f[:, 0, 3].any() or f[:, -1, 3].any()]
    print("dotyka brzegu:", edge, end=" ")
    print(n, len(fr), "x", fr[0].shape[1] * px, fr[0].shape[0] * px, "bbox", im.getbbox())


def main():
    raw = Path(sys.argv[1])
    want = sys.argv[2].split(",") if len(sys.argv) > 2 else ["mist", "ghost_a", "ghost_b", "sparks", "steam", "order"]
    if "mist" in want:
        m = soft(raw, "mist", 0, ("g0", "g1", "g2", "g2", "g3"), 190, 7, 10)
        save([m], 3, "mist")
    for k in ("ghost_a", "ghost_b"):
        if k in want:
            save([ghost(raw, k, i) for i in range(8)], 3, k)
    if "sparks" in want:
        save([sparks(raw, i) for i in range(8)], 3, "sparks")
    if "steam" in want:
        save([soft(raw, "steam", i, ("s1", "s2", "s3", "s4"), 235, 5, 30) for i in range(10)], 3, "steam")
    if "order" in want:
        fr = [order(raw, i) for i in range(10)]
        save(fr, 2, "order")


if __name__ == "__main__":
    main()
