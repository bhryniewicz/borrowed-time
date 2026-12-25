"""Rendery -> taśmy: python3 pack.py <katalog renderów> (z katalogu repo). Komórka 2 px, tylko tokeny:
bone (rdzeń), volt, volt-dark (rant i poświata z alfą w Bayerze), void (kontur znaków nad głową)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RAW, OUT, PX = Path(sys.argv[1]), Path("assets/sprites/v3/roj"), 2
C = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads(Path("assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47


def near(m, diag=False):
    p = np.pad(m, 1)
    n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return n | p[:-2, :-2] | p[2:, 2:] | p[:-2, 2:] | p[2:, :-2] if diag else n


def load(d, f, w, h):
    a = np.asarray(Image.open(RAW / d / f"f_{f:02d}.png").convert("L"), np.float32) / 255
    k = a.shape[0] // h
    return a[:h * k, :w * k].reshape(h, k, w, k).swapaxes(1, 2).reshape(h, w, -1) ** 2


def frame(kind, f, w, h):
    full = w * 3 if kind == "arc" else w
    s = load(f"{kind}_core", f, full, h)
    c, m, g = s.mean(2), s.max(2), load(f"{kind}_glow", f, full, h).mean(2)
    sign = kind in ("slowtime", "fear")
    line, hot = c > .2, c > .52
    thin = (m > .42) & (c > .09) & ~line
    ink = line | thin
    rim = near(ink) & ~ink
    yy, xx = np.mgrid[:h, :full]
    fade = np.minimum(yy + .5, h - yy - .5) / 6
    if kind != "arc":
        fade = np.minimum(fade, np.minimum(xx + .5, w - xx - .5) / 6)
    q = g * np.clip(fade, 0, 1) * (.6 if sign else 1) + BAYER[yy % 4, xx % 4] * .10
    out = np.zeros((h, full, 4), np.uint8)
    for t, al in ((.09, 70), (.19, 120), (.32, 170), (.46, 215)):
        out[q > t] = (*C["volt-dark"], al)
    if sign:                                              # znak musi się odciąć od posadzki i od stwora
        out[near(rim | ink, True) & ~ink & ~rim] = (*C["void"], 255)
    out[rim] = (*C["volt-dark"], 255)
    out[rim & near(hot)] = (*C["volt"], 255)
    out[ink] = (*C["volt"], 255)
    out[hot] = (*C["bone"], 255)
    return out[:, w:2 * w] if kind == "arc" else out


SETS = (("zap", 80, 80, 6), ("slowtime", 48, 48, 8), ("fear", 48, 48, 6), ("arc", 80, 32, 6))
for kind, w, h, n in SETS:
    a = np.concatenate([frame(kind, f, w, h) for f in range(n)], 1).repeat(PX, 0).repeat(PX, 1)
    Image.fromarray(a).save(OUT / f"fx_hits_tesla_{kind}.png", optimize=True)
    print(kind, a.shape[1], a.shape[0], len(np.unique(a[a[..., 3] > 0][:, :3], axis=0)), "barw")
