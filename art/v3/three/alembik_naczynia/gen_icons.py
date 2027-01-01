#!/usr/bin/env python3
"""Kapsuła z demonem w kratce UI (64×72, tylko tokeny): ikona zakładki ALEMBIK i klawisz „destyluj dalej”.
python3 -B gen_icons.py [--out=KAT]

Zakładka: tab-alembic{,-stone,-lit,-off,-ready,-ready-stone,-ready-lit}.png – `ready`: demon z dłonią na szkle i iskry.
TabSignal barwi wg jasności: żelazo = ciemna zieleń, mgła = jasna, demon = czerń, oczy = kość.
Klawisz: ico_go.png 8 klatek × 12 wierszy (4 stopnie × spoczynek, wskazana, niedostępna)."""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[4]
TABS = ROOT / "assets/ui/side_panel/v6/tabs"
KEY = ROOT / "assets/ui/alembic_distill/ico_go.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in TOK.items() if v[0] == "#"}
W, H, S = 64, 72, 8
IRON, TRIM, MIST, HOT, DEMON, EYE, SPARK = range(1, 8)
# materiał: [cień, środek, brzeg od światła]
MATS = {
    "": {IRON: ("wall-seam", "panel", None), TRIM: ("panel", "panel", None), MIST: ("ash-light",) * 2 + (None,), HOT: ("ash-light",) * 2 + (None,), EYE: ("bone-shade",) * 2 + (None,), SPARK: ("bone-shade",) * 2 + (None,)},
    "-stone": {IRON: ("panel", "ash-light", "flesh"), TRIM: ("panel", "ash-light", "flesh"), MIST: ("panel",) * 2 + (None,), HOT: ("ash-light",) * 2 + (None,), EYE: ("flesh",) * 2 + (None,), SPARK: ("flesh",) * 2 + (None,)},
    "-lit": {IRON: ("ash-light", "flesh-dark", "bone-shade"), TRIM: ("flesh-dark", "flesh", "bone"), MIST: ("flesh",) * 2 + (None,), HOT: ("bone-shade",) * 2 + (None,), EYE: ("bone",) * 2 + (None,), SPARK: ("bone",) * 2 + (None,)},
    "-off": {IRON: ("void-2", "wall-seam", None), TRIM: ("void-2", "wall-seam", None), MIST: ("void-2",) * 2 + (None,), HOT: ("void-2",) * 2 + (None,), EYE: ("wall-seam",) * 2 + (None,), SPARK: ("wall-seam",) * 2 + (None,)},
}
KEY_LIT = {**MATS["-lit"], MIST: ("grace-dark",) * 2 + (None,), HOT: ("grace",) * 2 + (None,)}


def big():
    im = Image.new("L", (W * S, H * S))
    return im, ImageDraw.Draw(im)


def p(pts):
    return [(x * S, y * S) for x, y in pts]


def arch(x0, top, x1, spring, bot):
    c, r, h = (x0 + x1) / 2, (x1 - x0) / 2, spring - top
    return p([(x0, bot)] + [(c - r * math.cos(a), spring - h * math.sin(a)) for a in np.linspace(0, math.pi, 40)] + [(x1, bot)])


def px(im):
    """Większość próbek w komórce."""
    a = np.asarray(im).reshape(H, S, W, S).transpose(0, 2, 1, 3).reshape(H, W, -1)
    n = np.stack([(a == v).sum(2) for v in range(8)], 2)
    return n.argmax(2)


def demon(x, y, s, tilt=0.0, hand=None, arms=True):
    """Sylwetka: s = pół szerokości głowy; `hand` = (x, y, r) – dłoń na szkle."""
    im, d = big()
    def at(u, v):
        c, n = math.cos(tilt), math.sin(tilt)
        return x + (u * c - v * n) * s, y + (u * n + v * c) * s
    for g in (-1, 1):
        d.polygon(p([at(g * .3, -.35), at(g * .95, -.75), at(g * 1.12, -1.3), at(g * .92, -2.15), at(g * 1.5, -1.3), at(g * 1.35, -.55), at(g * .8, .0)]), fill=1)
    d.polygon(p([at(*q) for q in [(-.85, -.5), (0, -.75), (.85, -.5), (1.0, .1), (.55, .85), (0, 1.15), (-.55, .85), (-1.0, .1)]]), fill=1)
    b = [(0, .5), (.9, .75), (1.5, .45), (2.1, .8), (2.3, 1.6), (2.05, 3.2), (1.75, 4.2), (1.5, 2.2), (1.2, 4.6), (1.1, 9)]
    d.polygon(p([(x + u * s, y + v * s) for u, v in b + [(-u, v) for u, v in reversed(b)]]), fill=1)
    if hand:
        hx, hy, r = hand
        d.line(p([(x + 1.7 * s, y + 1.4 * s), (hx + .4, hy + r * 2.0), (hx, hy)]), fill=1, width=int(r * .95 * S), joint="curve")
        d.ellipse(p([(hx - r * .62, hy - r * .55), (hx + r * .62, hy + r * .7)]), fill=1)
        for a, l in ((-.95, 1.35), (-.33, 1.75), (.28, 1.7), (.9, 1.3)):
            q = (hx + math.sin(a) * r * .45, hy - math.cos(a) * r * .3)
            e = (hx + math.sin(a) * r * l, hy - math.cos(a) * r * l)
            n = (math.cos(a) * r * .2, math.sin(a) * r * .2)
            d.polygon(p([(q[0] - n[0], q[1] - n[1]), e, (q[0] + n[0], q[1] + n[1])]), fill=1)
            d.line(p([q, ((q[0] + 2 * e[0]) / 3, (q[1] + 2 * e[1]) / 3)]), fill=1, width=int(r * .36 * S))
    return px(im) == 1, at


def capsule(tier=0, ready=False, t=0.0, key=False):
    """Numery części 64×72."""
    im, d = big()
    tube = lambda pts, w, v: d.line(p(pts), fill=v, width=int(w * S), joint="curve")
    tube([(26, 8.5), (11, 8.5), (7.5, 12), (7.5, 62)], 3.4, IRON)                    # rura z głowicy do cokołu
    for y in (22, 40):
        d.rectangle(p([(5, y), (10.4, y + 4)]), fill=TRIM)
    d.polygon(arch(12.5, 11, 52.5, 31, 59), fill=IRON)
    d.rectangle(p([(25, 5.5), (40, 12)]), fill=IRON)
    d.rectangle(p([(21.5, 2), (43.5, 5.4)]), fill=TRIM)                               # kołnierz zaworu
    d.rectangle(p([(12, 58), (53, 63)]), fill=IRON)
    d.rectangle(p([(8, 63), (57, 69.4)]), fill=TRIM)
    part = px(im)
    g, gd = big()
    gd.polygon(arch(18, 16.5, 47, 32, 54), fill=1)
    glass = px(g) == 1
    y, x = np.mgrid[0:H, 0:W] + .5
    part[glass] = MIST
    wave = 1.6 * np.sin(x * .42 + t * math.tau) + 1.2 * np.sin(x * .21 - t * math.tau * 1 + 2)
    hot = ((x - 32.5) / (11.5 + tier)) ** 2 + ((y - 31 + wave * .6) / (12.5 + tier)) ** 2 < 1
    part[glass & hot] = HOT
    if tier >= 3:
        part[glass] = HOT
    sway = math.sin(t * math.tau)
    spec = [(32.5, 32.5, 4.6, None), (30, 32, 5.2, (41.5, 29.5, 4.2)), (30.5, 32, 5.9, (42.5, 29, 4.6)), (30, 32.5, 6.6, (47.5, 24, 6.4))]
    hx, hy, s, hand = spec[tier]
    if ready and tier == 0:
        hx, hand = 30.5, (41.5, 30, 4.2)
    body, at = demon(hx + .6 * sway, hy - .5 * math.cos(t * math.tau), s, .05 * sway, hand)
    solid = part > 0
    inside = body & (glass | (tier == 3 and False))
    part[inside] = DEMON
    if tier == 3:                                                                    # dłoń poza szkłem
        only, _ = demon(200, 200, 1, 0, None)
        h, _ = demon(hx, hy, s, 0, hand)
        out = h & (x > 41) & (y < 34)
        halo = np.zeros_like(out)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            halo |= np.roll(out, (dy, dx), (0, 1))
        part[halo & ~out & ~glass] = HOT
        part[out] = DEMON
    for g_ in (-1, 1):                                                                # oczy
        ex, ey = at(g_ * .47, .12)
        for dx, dy in ((0, 0), (g_, -1)) + (((g_, 0), (0, 1)) if tier >= 2 else ()):
            part[int(ey + dy), int(ex + dx)] = EYE
    if tier >= 2:                                                                     # paszcza
        mx, my = at(0, .68)
        for dx in range(-2, 3):
            part[int(my) + (dx % 2), int(mx) + dx] = EYE
    bar = [50] + ([46] if tier >= 2 else [])                                          # obręcze przed szkłem
    edge = np.zeros_like(solid)
    for b in bar:
        m = (y > b) & (y < b + 3) & (x > 11) & (x < 54)
        part[m] = TRIM
        edge |= (x > 15) & (x < 50) & ((np.abs(y - b + .5) < .6) | (np.abs(y - b - 3.5) < .6))
    crack = []
    if tier >= 2:
        crack += [(20, 38), (21, 39), (22, 40), (23, 41), (24, 40), (25, 39), (23, 42), (24, 43), (22, 42), (21, 43)]
    if tier >= 3:
        crack += [(26, 38), (24, 44), (25, 45), (20, 44), (19, 37), (22, 38), (22, 37)]
    for a, b in crack:
        part[b, a] = EYE
    line = glass & False
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):                                 # kontur szkła od środka
        q = np.roll(part, (dy, dx), (0, 1))
        line |= np.isin(part, (IRON,)) & np.isin(q, (MIST, HOT))
        line |= np.isin(part, (IRON,)) & (q == TRIM)
    part[line | (edge & ~np.isin(part, (TRIM,)))] = DEMON
    sp = []
    if ready:
        sp = [(57, 12, 2), (59, 27, 1)]
    if key and tier:
        for i in range(tier * 2):
            u = (t + i * .37) % 1
            sp.append((int(54 + 7 * math.sin(i * 2.1) * u), int(26 - 22 * u), 1 if u < .6 and i % 2 else 0))
    return part, sp


def ink(part, sp, mats):
    im = np.zeros((H, W, 4), np.uint8)
    on = part > 0
    x = np.arange(W)[None].repeat(H, 0)
    for v, (lo, mid, rim) in mats.items():
        m = part == v
        im[m] = (*C[mid], 255)
        im[m & (x > 44)] = (*C[lo], 255)
        if rim:
            e = ~np.isin(part, (IRON, TRIM))
            near = np.roll(e, (1, 0), (0, 1)) | np.roll(e, (0, 1), (0, 1))
            im[m & near & (x < 48)] = (*C[rim], 255)
    im[part == DEMON] = (*C["void-deep"], 255)
    ring = np.zeros_like(on)
    for dx in range(-2, 3):
        for dy in range(-2, 3):
            if dx * dx + dy * dy <= 5:
                ring |= np.roll(on, (dy, dx), (0, 1))
    im[ring & ~on] = (*C["void-deep"], 255)
    for a, b, r in sp:
        for k in range(-r, r + 1):
            for q in ((a + k, b), (a, b + k)):
                if 0 <= q[0] < W and 0 <= q[1] < H:
                    im[q[1], q[0]] = (*C[mats[SPARK][1]], 255)
    return im


if __name__ == "__main__":
    out = next((Path(a[6:]) for a in sys.argv[1:] if a.startswith("--out=")), None)
    for r in ("", "-ready"):
        c = capsule(0, bool(r))
        for v, mats in MATS.items():
            if not (r and v == "-off"):
                Image.fromarray(ink(*c, mats)).save((out or TABS) / f"tab-alembic{r}{v}.png", optimize=True)
    sheet = np.zeros((H * 12, W * 8, 4), np.uint8)
    for tier in range(4):
        for i in range(8):
            c = capsule(tier, False, i / 8, True)
            for j, mats in enumerate((MATS["-stone"], KEY_LIT, MATS["-off"])):
                sheet[(tier * 3 + j) * H:(tier * 3 + j + 1) * H, i * W:(i + 1) * W] = ink(*c, mats)
    Image.fromarray(sheet).save(out / "ico_go.png" if out else KEY, optimize=True)
