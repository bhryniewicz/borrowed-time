#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [podglad.png] -> assets/sprites/v3/roj/icons_waves{,_<nazwa>_<stan>}.png

Kratka 48×48: część = większość pikseli rendera ×8, ton = skok z rampy materiału (światło z lewej-góry), brzeg od
światła o ton jaśniejszy, od cienia ciemniejszy, kontur 1 px `void`. Tylko tokeny palety, alfa 0/255.
Stany: done = tokeny przygaszone + ptaszek, now = ton jaśniej + obwódka 2 px `gold`, next = zwykła.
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
NAMES = ["normal", "swarm", "horde", "elite", "attack", "miniboss", "boss", "light", "medium", "heavy",
         "contrite", "hardened", "prep", "break", "reward", "unknown"]
STATES = ["done", "now", "next"]
N, S = 48, 8
LIGHT = np.array([-.50, .60, .62]) / np.linalg.norm([-.50, .60, .62])
# materiał: cień, półcień, światło, blik (kolejność jak w icons.js)
RAMP = [["void-2", "panel", "ash-light", "flesh-dark"], ["flesh-dark", "flesh", "bone-shade", "bone"],
        ["flesh", "bone-shade", "bone", "bone"], ["ash-light", "flesh-dark", "flesh", "bone-shade"],
        ["scab-dark", "gold-dark", "gold", "bone"], ["scab-dark", "scab", "blood", "alarm"],
        ["grace", "grace", "grace", "bone"], ["void-2"] * 4, ["panel", "ash-light", "flesh", "bone"],
        ["void"] * 4, ["bone"] * 4, ["grace-dark"] * 4, ["scab-dark", "scab", "blood", "bone-shade"],
        ["void-2", "scab-dark", "scab", "blood"], ["panel", "ash-light", "flesh-dark", "bone-shade"]]
FLAT = {8, 10, 11, 12, 14}                                      # bez brzegów i konturu między częściami: wnętrza, tusz, iskra, szkło
NOLINE = {10}
VAR = {14 * 16 + 12: "alarm"}
DIM = {"bone": "flesh-dark", "bone-shade": "flesh-dark", "flesh": "ash-light", "flesh-dark": "ash-light", "ash-light": "panel", "panel": "void-2",
       "alarm": "scab", "blood": "scab", "scab": "scab-dark", "gold": "gold-dark", "gold-dark": "ash-light", "grace": "grace-dark"}
TICK = ["..........##", ".........###", "........###.", "##.....###..", "###...###...", ".###.###....", "..#####.....", "...###......", "....#......."]


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def icon(raw, name, state):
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
    part[[0, 1, 2, -1, -2, -3]] = 0
    part[:, [0, 1, 2, -1, -2, -3]] = 0                       # miejsce na kontur i obwódkę
    on, mat, lum = part > 0, part // 16, n @ LIGHT
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        ln |= on & (q > 0) & (q != part) & (zq > z + .5) & ~np.isin(mq, list(NOLINE)) & ~np.isin(mat, list(NOLINE))
    solid = on & ~ln
    ton = np.digitize(lum, [.12, .44, .80] if state == "now" else [.30, .58, .93])
    ton[(mat == 4) & (ton == 0) & (lum > .08)] = 1               # wór: cień tylko na samym spodzie
    edge = ~solid
    hi = (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (lum > .5)
    lo = (shift(edge, -1, 0, True) | shift(edge, 0, -1, True)) & ~hi
    ton = np.clip(ton + hi - lo, 0, 3)
    out = np.zeros((N, N, 4), np.uint8)
    for y, x in zip(*np.nonzero(on)):
        k = mat[y, x]
        t = 1 if k in FLAT else ton[y, x]
        c = "void" if ln[y, x] else VAR.get(part[y, x], RAMP[k - 1][t])
        out[y, x] = (*C[DIM.get(c, c) if state == "done" else c], 255)
    ring = shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)
    out[ring & ~on] = (*C["void"], 255)
    if state == "now":                                        # obwódka 2 px `gold`; dziury wewnątrz bryły bez obwódki
        out = glow(out)
    if state == "done":
        t = np.zeros((N, N), bool)
        for j, r in enumerate(TICK):
            for i, c in enumerate(r):
                t[37 + j, 34 + i] = c == "#"
        big = t.copy()
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                big |= shift(t, dx, dy)
        out[big] = (*C["void"], 255)
        out[t] = (*C["bone"], 255)
    return Image.fromarray(out)


def glow(out):
    a = out[..., 3] > 0
    free = np.zeros((N, N), bool)
    free[[0, -1]], free[:, [0, -1]] = ~a[[0, -1]], ~a[:, [0, -1]]
    while True:                                               # tło połączone z brzegiem kratki
        f = free | ((shift(free, 1, 0) | shift(free, -1, 0) | shift(free, 0, 1) | shift(free, 0, -1)) & ~a)
        if (f == free).all():
            break
        free = f
    g = a.copy()
    for i in range(2):
        q = g | shift(g, 1, 0) | shift(g, -1, 0) | shift(g, 0, 1) | shift(g, 0, -1)
        if i == 0:
            q |= shift(g, 1, 1) | shift(g, -1, 1) | shift(g, 1, -1) | shift(g, -1, -1)
        g = q
    out[g & ~a & free] = (*C["gold"], 255)
    return out


def preview(icons, path):
    """Lewo: ×1 (next / now / done) na płytkach panelu i pas 6 fal; niżej ×4 wszystkich ikon w trzech stanach."""
    st = np.asarray(Image.open(ROOT / "assets/ui/side_panel/v6/tabs/tab-stones.png").convert("RGBA").crop((0, 0, 88, 129)))
    tile = Image.fromarray(np.vstack([st[:72], st[113:129]]))
    bg = Image.new("RGB", (1840, 1560), C["void"])
    for j, s in enumerate(("next", "now", "done")):
        for i, n in enumerate(NAMES):
            t = tile.copy()
            t.alpha_composite(icons[n, s], (20, 20))
            bg.paste(t, (10 + i * 90, 6 + j * 90), t)
            b = icons[n, s].resize((192, 192), 0)
            x, y = 10 + i % 8 * 228, 300 + i // 8 * 630 + j * 205
            bg.paste(C["void-2"], (x, y, x + 200, y + 200))
            bg.paste(b, (x + 4, y + 4), b)
    strip = Image.new("RGB", (372, 72), C["void-2"])
    for i, (n, s) in enumerate([("normal", "done"), ("swarm", "done"), ("miniboss", "done"), ("normal", "now"), ("elite", "next"), ("boss", "next")]):
        strip.paste(icons[n, s], (8 + i * 61, 12), icons[n, s])
    bg.paste(strip, (1460, 20))
    bg.crop((0, 0, 1840, 1550)).save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    icons = {(n, s): icon(raw, n, s) for n in NAMES for s in STATES}
    sheet = Image.new("RGBA", (N * len(NAMES), N * len(STATES)))
    for (n, s), ic in icons.items():
        ic.save(OUT / f"icons_waves_{n}_{s}.png", optimize=True)
        sheet.paste(ic, (NAMES.index(n) * N, STATES.index(s) * N))
    sheet.save(OUT / "icons_waves.png", optimize=True)
    a = np.asarray(sheet)
    assert {tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()} <= set(C.values()) and set(np.unique(a[..., 3])) <= {0, 255}
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
