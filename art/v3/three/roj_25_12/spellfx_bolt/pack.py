"""Rendery -> taśmy: python3 pack.py <katalog renderów> (z katalogu repo). Komórka 2 px. Kolory z tokenów:
bone (rdzeń), pół bone/volt (rant rdzenia), volt (kanał), volt-dark (rant, poświata z alfą w Bayerze), void/coal (sadza)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RAW, OUT, PX = Path(sys.argv[1]), Path("assets/sprites/v3/roj"), 2
C = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads(Path("assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
PANEL = ("cell", "cast", "fly")  # na panelu bojowym prąd jest zielony (autor 29.12.2026), na sali niebieski
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47


def near(m):
    p = np.pad(m, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def load(d, f, w, h):
    a = np.asarray(Image.open(RAW / d / f"f_{f:02d}.png").convert("L"), np.float32) / 255
    k = a.shape[0] // h
    return a[:h * k, :w * k].reshape(h, k, w, k).swapaxes(1, 2).reshape(h, w, -1) ** 2


def frame(kind, f, w, h, n):
    volt, dark = (C["grace"], C["grace-dark"]) if kind in PANEL else (C["volt"], C["volt-dark"])
    pale = tuple((a + b) // 2 for a, b in zip(C["bone"], volt))
    s = load(f"{kind}_core", f, w, h)
    c, m, g = s.mean(2), s.max(2), load(f"{kind}_glow", f, w, h).mean(2)
    line, hot = c > .2, c > .55
    thin = (m > .42) & (c > .09) & ~line
    ink = line | thin
    rim = near(ink) & ~ink
    yy, xx = np.mgrid[:h, :w]
    top = 99 if kind.startswith("strike") else 0          # piorun wchodzi zza górnej krawędzi klatki
    fade = np.minimum(np.minimum(yy + .5 + top, h - yy - .5), np.minimum(xx + .5, w - xx - .5)) / 8
    g = g * (.45 if kind == "cell" else .6 if kind == "scorch" else 1)
    q = g * np.clip(fade, 0, 1) + BAYER[yy % 4, xx % 4] * .10
    out = np.zeros((h, w, 4), np.uint8)
    if kind == "scorch":                                  # sadza znika Bayerem w drugiej połowie
        so = load("scorch_soot", f, w, h).mean(2)
        left = 1 if f < 6 else 1 - (f - 5) / 5
        keep = BAYER[yy % 4, xx % 4] + .47 < left
        out[(so > .25) & keep] = (*C["void"], 150)
        out[(so > .6) & keep] = (*C["void"], 215)
    for t, al in ((.09, 70), (.19, 120), (.32, 170), (.46, 215)):
        out[q > t] = (*dark, al)
    out[rim] = (*dark, 255)
    out[rim & near(hot)] = (*volt, 255)
    out[ink] = (*volt, 255)
    out[line & near(hot)] = (*pale, 255)
    out[hot] = (*C["bone"], 255)
    return out


SETS = (("cell", 64, 72, 8, 8), ("cast", 96, 104, 10, 5), ("fly", 64, 64, 8, 8), ("burst", 240, 80, 8, 4),
        ("strike", 96, 240, 12, 6), ("strike2", 96, 240, 12, 6), ("scorch", 96, 40, 10, 5))
for kind, w, h, n, cols in SETS:
    if not (RAW / f"{kind}_core").exists():
        continue
    fr = [frame(kind, f, w, h, n) for f in range(n)]
    a = np.concatenate([np.concatenate(fr[i:i + cols], 1) for i in range(0, n, cols)], 0).repeat(PX, 0).repeat(PX, 1)
    Image.fromarray(a).save(OUT / f"spellfx_bolt_{kind}.png", optimize=True)
    print(kind, a.shape[1], a.shape[0], [round(float((x[..., 3] > 0).mean()), 2) for x in fr])
