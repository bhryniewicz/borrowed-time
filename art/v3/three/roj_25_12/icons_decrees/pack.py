#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [podglad.png] -> assets/sprites/v3/roj/icons_decrees{,_<nazwa>}.png

Kratka 48×48: część = większość pikseli rendera ×8, ton = skok z rampy materiału (światło z lewej-góry), brzeg od
światła o ton jaśniejszy, od cienia ciemniejszy, kontur 1 px `void`. Tylko tokeny palety, alfa 0/255.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in TOK.items() if v[0] == "#"}
NAMES = ["block_perk", "take_machine", "take_crystal", "take_crystals", "take_currency", "end_floor", "fine", "audit"]
N, S = 48, 8
LIGHT = np.array([-.50, .60, .62]) / np.linalg.norm([-.50, .60, .62])
# materiał: cień, półcień, światło, blik (kolejność jak w icons.js)
RAMP = [["void-2", "panel", "ash-light", "flesh-dark"], ["flesh-dark", "flesh", "bone-shade", "bone"],
        ["flesh", "bone-shade", "bone", "bone"], ["ash-light", "flesh-dark", "flesh", "bone-shade"],
        ["scab-dark", "gold-dark", "gold", "bone"], ["scab-dark", "scab", "blood", "alarm"],
        ["grace", "grace", "grace", "bone"], ["void-2"] * 4, ["panel", "ash-light", "flesh", "bone"],
        ["void"] * 4, ["bone"] * 4, ["grace-dark"] * 4, ["scab-dark", "scab", "blood", "bone-shade"],
        ["scab", "blood", "blood", "alarm"], ["panel", "ash-light", "flesh-dark", "bone-shade"]]
FLAT = {8, 10, 11, 12, 14}                                      # bez brzegów i konturu między częściami: wnętrza, tusz, iskra, szkło
NOLINE = {10}
# części o stałym kolorze: żar, deski wrót, szkło lupy
VAR = {14 * 16 + 12: "alarm", 13 * 16 + 12: "scab", 4 * 16 + 12: "flesh"}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def icon(raw, name):
    im = np.asarray(Image.open(raw / f"{name}_id.png").convert("RGBA")).astype(int)
    nr = np.asarray(Image.open(raw / f"{name}_nrm.png").convert("RGB")).astype(float) / 127.5 - 1
    part, z, n = np.zeros((N, N), int), np.zeros((N, N)), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            ids = np.where(im[s][..., 3] > 0, im[s][..., 0], 0).ravel()
            v, c = np.unique(ids, return_counts=True)
            p = part[y, x] = v[c.argmax()]
            if p:
                m = ids == p
                z[y, x] = im[s][..., 1].ravel()[m].mean()
                n[y, x] = nr[s].reshape(-1, 3)[m].mean(0)
    part[[0, -1]] = 0
    part[:, [0, -1]] = 0                                     # miejsce na kontur
    on, mat, lum = part > 0, part // 16, n @ LIGHT
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        ln |= on & (q > 0) & (q != part) & (zq > z + .5) & ~np.isin(mq, list(NOLINE)) & ~np.isin(mat, list(NOLINE))
    solid = on & ~ln
    ton = np.digitize(lum, [.30, .58, .93])
    ton[(mat == 4) & (ton == 0) & (lum > .08)] = 1               # wór: cień tylko na samym spodzie
    edge = ~solid
    hi = (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (lum > .5)
    lo = (shift(edge, -1, 0, True) | shift(edge, 0, -1, True)) & ~hi
    ton = np.clip(ton + hi - lo, 0, 3)
    out = np.zeros((N, N, 4), np.uint8)
    for y, x in zip(*np.nonzero(on)):
        k = mat[y, x]
        t = 1 if k in FLAT else ton[y, x]
        out[y, x] = (*C["void" if ln[y, x] else VAR.get(part[y, x], RAMP[k - 1][t])], 255)
    ring = shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)
    out[ring & ~on] = (*C["void"], 255)
    return Image.fromarray(out)


def preview(icons, path):
    """×1 i ×4 na płytkach panelu (lewa) i na papierze druku `bone` (prawa)."""
    st = np.asarray(Image.open(ROOT / "assets/ui/side_panel/v6/tabs/tab-stones.png").convert("RGBA").crop((0, 0, 88, 129)))
    tile = Image.fromarray(np.vstack([st[:72], st[113:129]]))       # 88×88: góra + dół tabliczki
    bg = Image.new("RGB", (1640, 860), C["void"])
    bg.paste(C["bone"], (830, 0, 1640, 860))
    for i, ic in enumerate(icons):
        t = tile.copy()
        t.alpha_composite(ic, (20, 20))
        bg.paste(t, (14 + i * 100, 12), t)
        bg.paste(ic, (850 + i * 98, 32), ic)
        x, y = i % 4 * 202, 120 + i // 4 * 370
        b = tile.resize((198, 340), 0)
        bg.paste(b, (6 + x, y), b)
        b = ic.resize((192, 192), 0)
        bg.paste(b, (9 + x, y + 74), b)
        bg.paste(b, (838 + x, y + 74), b)
    bg.save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    icons = [icon(raw, n) for n in NAMES]
    sheet = Image.new("RGBA", (N * len(icons), N))
    for i, (n, ic) in enumerate(zip(NAMES, icons)):
        ic.save(OUT / f"icons_decrees_{n}.png", optimize=True)
        sheet.paste(ic, (i * N, 0))
    sheet.save(OUT / "icons_decrees.png", optimize=True)
    a = np.asarray(sheet)
    assert {tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()} <= set(C.values()) and set(np.unique(a[..., 3])) <= {0, 255}
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
