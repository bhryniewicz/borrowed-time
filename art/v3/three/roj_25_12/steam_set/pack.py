#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery -> komórki w tokenach palety -> assets/sprites/v3/roj/steam_set_*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, S = ROOT / "assets/sprites/v3/roj", 8
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
for i, t in enumerate((.3, .5, .7), 1):                  # szarości pary: cieniowanie ash-light -> bone (obojętne, nie różowe jak flesh)
    C[f"steam-{i}"] = (C["ash-light"] * (1 - t) + C["bone"] * t).round()
C["gold-mid"] = ((C["gold"] + C["gold-dark"]) / 2).round()
RAMP = {  # materiał -> tony od cienia do światła
    1: ["void-2", "panel", "ash-light", "ash-light", "flesh-dark"], 2: ["scab-deep", "gold-dark", "gold-dark", "gold-mid", "gold"],
    3: ["scab", "blood", "blood", "alarm"], 4: ["ash-light", "steam-1", "steam-2", "steam-2", "steam-3"],
    5: ["flesh", "bone-shade", "bone-shade", "bone-shade"], 6: ["void"], 7: ["blood"], 8: ["void-deep"], 9: ["scab-dark"], 10: ["steam-1"]}
NEAR = ((1, 0), (-1, 0), (0, 1), (0, -1))
FLAT = (5, 6, 7, 8, 9, 10)


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, k, i, p):
    a = np.asarray(Image.open(raw / f"{k}_{i}_{p}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4)


def solid(raw, k, i=0, outline="void", grain=0.0):
    a, l = load(raw, k, i, "id"), load(raw, k, i, "lit")
    h, w = a.shape[:2]
    mat, part, z, lit = (np.zeros((h, w)) for _ in range(4))
    for y in range(h):
        for x in range(w):
            q = np.where(a[y, x, :, 3] > 0, a[y, x, :, 0] * 256 + a[y, x, :, 1], 0).astype(int)
            v, c = np.unique(q, return_counts=True)
            p = v[(c * np.where(np.isin(v // 256, (3, 6)), 1.4, 1.0)).argmax()]
            if p:
                m = q == p
                mat[y, x], part[y, x] = p // 256, p % 256
                z[y, x], lit[y, x] = a[y, x, m, 2].mean() / 255 * 50, l[y, x, m, 0].mean() / 255
    on = mat > 0
    line = np.zeros_like(on)
    for dx, dy in NEAR:
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > 1.0) & ~np.isin(mq, FLAT)
    line &= ~np.isin(mat, FLAT)
    noise = np.kron(np.random.default_rng(7).random((h // 2, w // 2)), np.ones((2, 2))) - .5
    out = np.zeros((h, w, 4))
    for m, ramp in RAMP.items():
        t = np.clip((lit * .92 + noise * grain * (m in (1, 5))), 0, .999)
        r = np.array([C[n] for n in ramp])
        out[mat == m, :3] = r[(t * len(ramp)).astype(int)][mat == m]
    out[on, 3] = 255
    out[line, :3] = C[outline]
    ring = np.zeros_like(on)
    for dx, dy in NEAR:
        ring |= shift(on, dx, dy)
    out[ring & ~on] = (*C[outline], 255)
    return out


def up(a, px):
    return Image.fromarray(a.round().clip(0, 255).astype(np.uint8)).resize((a.shape[1] * px, a.shape[0] * px), Image.NEAREST)


def save(im, n):
    im.save(OUT / f"steam_set_{n}.png", optimize=True)
    print(n, im.size, im.getbbox())


def none(a):
    """Przekreślona: sylwetka w popiele, ukośna kreska `flesh` – jak soulNone."""
    o = a.copy()
    lum, on = a[..., :3].sum(-1), a[..., 3] > 0
    dark = (a[..., :3] == C["void"]).all(-1)
    o[on & ~dark, :3] = C["panel"]
    o[on & ~dark & (lum > 390), :3] = C["ash-light"]
    n = a.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    d = np.abs(x + y - (n - 1))
    lim = (x > 1) & (x < n - 2)
    o[(d <= 2) & lim] = (*C["void"], 255)
    o[(d <= 1) & (x > 2) & (x < n - 3)] = (*C["flesh"], 255)
    return o


def vent(raw, i):
    """Zawór z komórek + para o ciągłej alfie (bez progu), kolor płynnie ash-light -> steam-3."""
    body = solid(raw, "vent", i, "void-deep")
    s = load(raw, "vent", i, "steam").mean(2)
    al = s[..., 1] / 255
    lum = np.where(al > 0, s[..., 0] / np.maximum(s[..., 1], 1e-6), 0)[..., None]
    col = C["ash-light"] + (C["steam-3"] - C["ash-light"]) * lum
    fade = np.clip(np.minimum.reduce(np.meshgrid(*(np.minimum(np.arange(80), 79 - np.arange(80)),) * 2)) / 7, 0, 1)   # nic nie ucina się o kadr
    al = al * fade * .92
    ba = body[..., 3] / 255
    top = al * np.where(ba > 0, .55, 1)                  # para przed zaworem rzadsza, bryła zostaje czytelna
    a = top + ba * (1 - top)
    rgb = (col * top[..., None] + body[..., :3] * (ba * (1 - top))[..., None]) / np.maximum(a, 1e-6)[..., None]
    return np.dstack([np.where(a[..., None] > 0, rgb, 0), a * 255])


def main():
    raw = Path(sys.argv[1])
    fr = [solid(raw, "sym", i) for i in range(17)]
    save(up(fr[0], 3), "sym")
    save(up(np.concatenate(fr, 1), 3), "idle")
    assert (fr[0] == fr[8]).all()
    ic = solid(raw, "icon")
    save(up(ic, 2), "icon")
    save(up(solid(raw, "icon_s"), 2), "icon_s")
    save(up(none(ic), 2), "icon_none")
    save(up(solid(raw, "frame", 0, "void-deep", .16), 2), "gauge_frame")
    save(up(solid(raw, "needle", 0, "void-deep"), 2), "gauge_needle")
    save(up(np.concatenate([vent(raw, i) for i in range(6)], 1), 2), "vent")


if __name__ == "__main__":
    main()
