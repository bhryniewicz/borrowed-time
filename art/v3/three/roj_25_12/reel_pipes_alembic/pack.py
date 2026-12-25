#!/usr/bin/env python3
"""python3 pack.py <raw> – części z three.js -> komórki 2 px w tokenach -> assets/sprites/v3/roj/reel_pipes_alembic_*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
OUT, ID, K, PX, W, H = ROOT / "assets/sprites/v3/roj", "reel_pipes_alembic", 4, 2, 519, 1080
h, w = 540, 260
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if len(v) == 7}
for n, a, b, t in (("steel", "ash-light", "bone", .2), ("steel-hi", "ash-light", "bone", .55), ("red-lo", "scab", "blood", .45), ("steam-1", "ash-light", "bone", .2),
                   ("steam-2", "ash-light", "bone", .42), ("steam-3", "ash-light", "bone", .62), ("grace-hi", "grace", "bone", .45), ("back", "void", "grace-dark", .22)):
    C[n] = C[a] * (1 - t) + C[b] * t
IRON = ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light", "steel", "steel-hi"]
DARK = ["iron-shadow", "void", "void-2", "wall-seam", "panel", "panel", "ash-light", "steel"]
RED = ["scab-deep", "scab-dark", "scab", "red-lo", "blood", "blood", "alarm"]
RAMP = {**{i: IRON for i in (1, 2, 5, 13)}, **{i: DARK for i in (3, 4, 6, 7, 8, 10, 11, 12, 14, 15, 16)}, 9: IRON, **{i: RED for i in range(30, 36)}}
GLASS = (20, 21, 22, 23)
LIGHT = np.array([-.5, .62, .6]) / np.linalg.norm([-.5, .62, .6])
y, x = np.mgrid[0:h, 0:w]
px, py = x * PX + 1, y * PX + 1
BAYER = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47, (h // 4 + 1, w // 4 + 1))[:h, :w]


def poly(p):
    im = Image.new("1", (w, h))
    ImageDraw.Draw(im).polygon([(a / PX, b / PX) for a, b in p], fill=1)
    return np.asarray(im)


# To, co jest PRZED rurami: krąg z wajchą i zegarem, łuk kaptura, wnęka walut ze stawkami, gzyms ołtarza.
RING = np.hypot(px - 259, py - 405) < 251
ARCH = poly([(100, 200), (103, 170), (110, 145), (122, 115), (137, 86), (158, 60), (180, 42), (208, 21), (240, 11), (259, 2), (278, 11), (310, 21), (338, 42), (360, 60), (381, 86), (396, 115), (408, 145), (415, 170), (418, 200)])
MENU = np.hypot(px - 487, py - 33) < 25
CLEAN = np.zeros((h, w), bool)                                 # świece i pieczęć – bez cienia rur (rozbijał je w kratkę)
for x0, y0, x1, y1 in ((18, 108, 96, 201), (6, 592, 74, 667), (442, 618, 516, 667), (450, 694, 500, 808), (424, 108, 502, 201)):
    CLEAN |= (px > x0) & (px < x1) & (py > y0) & (py < y1)
KEEP = MENU | RING | ARCH | ((px > 93) & (px < 426) & (py > 676) & (py < 806)) | (py > 812) | ((px > 420) & (py > 390) & (py < 600)) | ((px > 153) & (px < 366) & (py > 600) & (py < 676))
NICHE = (px > 22) & (px < 70) & (py > 694) & (py < 806)


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, n):
    a, b = (np.asarray(Image.open(raw / f"{n}_{p}.png").convert("RGB")).astype(float).reshape(h, K, w, K, 3).swapaxes(1, 2).reshape(h, w, 16, 3) for p in ("id", "nrm"))
    ids = a[..., 0].astype(int)
    thin = np.where((ids >= 30) & (ids < 36), 1.3, 1.0)
    votes = np.stack([((ids == ids[..., j:j + 1]) * thin).sum(-1) for j in range(16)], -1)
    part = np.take_along_axis(ids, votes.argmax(-1)[..., None], -1)
    m = (ids == part)[..., None]
    c = m.sum(2)
    return part[..., 0], (a[..., 1:2] * m).sum(2)[..., 0] / c[..., 0] * 80 / 255, (b * m).sum(2) / c / 127.5 - 1


def line(draw_pts):
    im = Image.new("1", (w, h))
    ImageDraw.Draw(im).line([(a / PX, b / PX) for a, b in draw_pts], fill=1)
    return np.asarray(im)


def frame(raw, n, needle, fill, niche, steam):
    """-> RGBA 260×540. `fill` 0–1 płyn w kolbie, `niche` 0–1 opuszczona zasłona wnęki, `steam` lista kłębów."""
    part, z, nrm = cells(raw, n)
    part = np.where((part >= 21) & (part <= 23) & (py > 812), 0, part)
    on = (part > 0) & ~KEEP
    lum = nrm @ LIGHT
    z = np.where(part > 0, z, 0)
    sh = np.zeros((h, w))                                      # cień rzucony: marsz ku światłu po mapie wysokości
    for i in range(1, 13):
        sh = np.maximum(sh, (shift(z, i, i) - z > i * 2.6) * (1.0 if i < 8 else .7))
    out, al = np.zeros((h, w, 3)), np.zeros((h, w))
    # zasłona wnęki: ciemna płyta zamiast pieczęci
    nm = NICHE & (py < 694 + 112 * niche)
    g = np.clip(1.1 - np.hypot(px - 46, py - 768) / 62, 0, 1) * fill
    out[nm] = C["void-deep"]
    out[nm & (g + BAYER * .5 > .3)] = C["iron-shadow"]
    out[nm & (g + BAYER * .5 > .52)] = C["back"]
    if niche < 1:
        out[nm & (py > 694 + 112 * niche - 4)] = C["ash-light"]
    al[nm] = 255
    dark = ~on & (sh + BAYER * .5 > .55) & ~KEEP & ~CLEAN               # cień na kamieniu
    al[dark & ~nm] = 135
    out[dark & ~nm] = C["ink"]
    for p, ramp in RAMP.items():
        m = on & (part == p)
        lm = lum * (1.19 if p in (1, 2, 5, 13) else 1.12)
        t = np.clip(.04 + np.clip(lm, 0, 1) ** 1.25 * .98 - .3 * (sh > 0) + BAYER * .07, 0, .999)
        out[m] = np.array([C[k] for k in ramp])[(t * len(ramp)).astype(int)][m]
    # szkło: ciemne wnętrze, jasny brzeg z lewej, płyn z meniskiem
    gl = on & np.isin(part, GLASS)
    fz = nrm[..., 2]
    out[gl] = C["iron-shadow"]
    out[gl & (part == 21) & (fz < .5) & (lum < .2)] = C["void-2"]
    body, lvl = on & (part == 21), 797 - 46 * fill
    liq = body & (py > lvl) & (np.hypot(px - 44, py - 768) < 26)
    out[liq] = C["grace"]
    out[liq & ((px - 44) * .7 + (py - 768) + BAYER * 4 > 17)] = C["grace-dark"]
    men = body & (abs(py - lvl) < 1.1) & (np.hypot(px - 44, py - 768) < 26) & (fill > .05)
    out[men] = C["bone-shade"]
    out[shift(men, 0, 1) & liq] = C["grace-hi"]
    rim = gl & (fz < np.where(part == 21, .42, .66))
    out[rim] = C["ash-light"]
    out[rim & (nrm[..., 0] < .1)] = C["flesh"]
    out[rim & (nrm[..., 0] < .1) & (nrm[..., 1] < -.35)] = C["flesh-dark"]
    d = np.hypot(px - 44, py - 768)
    ang = np.degrees(np.arctan2(768 - py, 44 - px))
    out[body & (abs(d - 21) < 1.5) & (ang > 2) & (ang < 50)] = C["bone"]
    if fill > .6:
        for bx, by in ((53, 763), (39, 781), (47, 773), (35, 773), (57, 777)):
            out[(px == bx) & (py == by) & body] = C["bone-shade"]
        out[on & (part == 22) & np.isin(px + py * 1000, (43 + 731000, 47 + 721000))] = C["grace"]
    arm = on & (part == 23) & (abs(nrm[..., 1]) < .55)
    out[arm] = C["grace"] if fill > .85 else C["iron-shadow"]
    out[arm & (px % 14 < 5) & (fill > .85)] = C["grace-dark"]
    core = on & (part == 20) & (fz > .5)
    out[core & (fill > .5)] = C["grace-dark"]
    # manometr: tarcza, podziałka, czerwone pole, wskazówka
    if (part == 40).sum() > 60:
        cy = 650 + round((py[part == 40].mean() - 650) / 2) * 2 if (part == 40).any() else 650
        f = on & (part == 40)
        out[f] = C["bone-shade"]
        d, a = np.hypot(px - 395, py - cy), np.degrees(np.arctan2(px - 395, cy - py))
        out[f & (d > 10.4) & (a > 45) & (a < 130)] = C["blood"]
        out[f & (d > 11) & ((abs(a + 90) < 5) | (abs(a) < 5) | (abs(a + 45) < 5) | (abs(a - 45) < 5))] = C["flesh-dark"]
        q = np.radians(needle)
        out[f & line([(395, cy), (395 + 11 * np.sin(q), cy - 11 * np.cos(q))])] = C["void"]
        out[f & (d < 3)] = C["void"]
    # kontury: między częściami na dalszej, na zewnątrz 1 komórka
    ln = np.zeros((h, w), bool)
    ringm = np.zeros((h, w), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, oq = shift(part, dx, dy), shift(z, dx, dy), shift(on, dx, dy, False)
        ln |= on & oq & (((q != part) & (zq > z + .8)) | ((q == part) & (zq > z + 9))) & ~np.isin(q, (22,)) & (part != 40)
        ringm |= oq & ~on
    red = (part >= 30) & (part < 36)
    out[ln & ~red] = C["void-deep"]
    ringm &= ~KEEP
    out[ringm] = C["void-deep"]
    al[on | ringm] = 255
    al[KEEP] = 0
    solid = al == 255
    for sx, sy, vx, vy, r0, ph in steam:                       # para: kłęby w trzech stopniach, nigdy na chronionych polach
        for j in range(3):
            t = (ph + j / 3) % 1
            cx, cy = sx + vx * t, sy + vy * t
            rr = r0 * (.45 + .9 * t)
            ga = np.arctan2(py - cy, px - cx)
            k = (1.15 - np.hypot(px - cx, py - cy) / rr * (1 + .14 * np.sin(ga * 3 + j * 2.1))) * (1 - t) ** .7
            m = (k + BAYER * .22 > .3) & ~KEEP
            tone = np.clip(.5 - ((px - cx) + (py - cy)) / rr * .35 + BAYER * .2, 0, .99)
            out[m] = np.array([C[c] for c in ("steam-1", "steam-2", "steam-3")])[(tone * 3).astype(int)][m]
            al[m] = np.where(k[m] > .55, 215, np.maximum(al[m] * solid[m], 130))
    return np.dstack([out, al]).round().clip(0, 255).astype(np.uint8)


def up(a):
    return Image.fromarray(a).resize((w * PX, H), Image.NEAREST).crop((0, 0, W, H))


def puffs(t):
    return [(128, 42, -14, 34, 13, t), (100, 672, 26, -40, 14, (t + .5) % 1)]


def tape(fr, name):
    im = Image.new("RGBA", (W * len(fr), H))
    for i, a in enumerate(fr):
        im.paste(up(a), (W * i, 0))
    im.save(OUT / f"{ID}_{name}.png", optimize=True)


def main():
    raw = Path(sys.argv[1])
    needle = [62, 74, 54, 78, 66, 84]
    loop = [frame(raw, f"l{i}" if i else "7", needle[i], 1, 1, puffs(i / 18)) for i in range(6)]
    ins = [frame(raw, str(i), n, f, s, []) for i, (n, f, s) in enumerate([(-130, 0, 0), (-130, 0, .4), (-130, 0, .8), (-130, 0, 1), (-120, 0, 1), (-60, .3, 1), (20, .7, 1)])]
    up(loop[0]).save(OUT / f"{ID}_battle.png", optimize=True)
    Image.new("RGBA", (W, H)).save(OUT / f"{ID}_calm.png")
    tape(ins + [loop[0]], "in"); tape(loop, "loop")
    a = loop[0]
    ch = np.any([(q != a).any(-1) for q in loop], 0)
    yy, xx = np.nonzero(ch)
    print(f"dodatki {(a[..., 3] == 255).mean():.1%} krycie pełne, z cieniem i parą {(a[..., 3] > 0).mean():.1%}; na chronionych {(a[KEEP][:, 3] > 0).sum()}; w pętli zmienia się {ch.mean():.2%}")
    print("poza oczekiwanymi miejscami pętli:", (ch & ~(((px > 85) & (px < 160) & (py > 20) & (py < 110)) | ((px > 80) & (px < 155) & (py > 600) & (py < 700)) | ((px > 375) & (px < 415) & (py > 630) & (py < 670)) | ((px > 415) & (px < 465) & (py > 720) & (py < 775)))).sum())


main()
