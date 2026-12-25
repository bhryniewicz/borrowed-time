"""Rendery (arc|hit)_(core|glow) -> taśmy pikselowe: python3 pack.py <katalog renderów> (z katalogu repo).
Komórka 2 px (jak stwory na posadzce). Kanał: bone/bone-shade, rant alarm, dalej blood/scab skokowo z alfą."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RAW, OUT, PX = Path(sys.argv[1]), Path("assets/sprites/v3/roj"), 2
TOK = {}


def walk(o):
    if isinstance(o, dict):
        if str(o.get("value", "")).startswith("#"):
            TOK[o["name"]] = tuple(int(o["value"][i:i + 2], 16) for i in (1, 3, 5))
        for v in o.values():
            walk(v)
    elif isinstance(o, list):
        for v in o:
            walk(v)


walk(json.loads(Path("assets/palette/tokens.json").read_text()))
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
    s = load(f"{kind}_core", f, w, h)
    c, m = s.mean(2), s.max(2)
    g = load(f"{kind}_glow", f, w, h).mean(2)
    line = c > .2                                        # kanał
    hot = c > .52                                        # rdzeń
    thin = (m > .42) & (c > .09) & ~line                 # cieńsze włókna, żeby kanał się nie rwał
    rim = near(line) & ~line & ~thin
    yy, xx = np.mgrid[:h, :w]
    if kind == "arc":                                    # poświata gaśnie przed krawędzią klatki (łuk jest obracany)
        g = g * np.clip(np.minimum(yy + .5, h - yy - .5) / 9, 0, 1) * np.clip((xx + 1) / 7, 0, 1) * np.clip((w - xx) / 9, 0, 1)
    else:
        g = g * np.clip((16.5 - np.hypot(xx - 15.5, yy - 15.5)) / 5, 0, 1)
    q = g + BAYER[yy % 4, xx % 4] * .10
    out = np.zeros((h, w, 4), np.uint8)
    for t, tok, al in ((.075, "scab", 90), (.17, "scab", 150), (.30, "blood", 175), (.46, "blood", 225)):
        out[q > t] = (*TOK[tok], al)
    out[rim] = (*TOK["blood"], 255)                      # rant: alarm tylko przy gorącym rdzeniu, dalej krew
    out[rim & near(hot)] = (*TOK["alarm"], 255)
    out[thin] = (*TOK["alarm"], 255)
    out[line] = (*TOK["bone-shade"], 255)
    out[hot] = (*TOK["bone"], 255)
    return out


OUT.mkdir(parents=True, exist_ok=True)
for name, kind, w, h in (("fx_chain_lightning", "arc", 128, 48), ("fx_chain_lightning_hit", "hit", 32, 32)):
    a = np.concatenate([frame(kind, f, w, h) for f in range(6)], 1).repeat(PX, 0).repeat(PX, 1)
    Image.fromarray(a).save(OUT / f"{name}.png", optimize=True)
    print(name, a.shape[1], a.shape[0])
