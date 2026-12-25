#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery -> komórki 2 px w tonach palety -> assets/sprites/v3/roj/reel_base_pipes_b*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, K, PX, W, H, Y0 = ROOT / "assets/sprites/v3/roj", 4, 2, 519, 1080, 540
h, w = 100, 260
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if len(t["value"]) == 7}
mix = lambda a, b, t: (C[a] * (1 - t) + C[b] * t).round()
for i, t in enumerate((.14, .3, .5), 1):
    C[f"steel-{i}"] = mix("ash-light", "bone", t)
C["blood-lo"], C["blood-hi"] = mix("scab", "blood", .5), mix("blood", "bone", .3)
C["ecto-hi"], C["ecto-lo"] = mix("grace", "bone", .45), mix("grace-dark", "void", .5)
C["dull"], C["dull-lo"] = mix("grace-dark", "ash-light", .35), mix("grace-dark", "void", .45)
RAMP = {1: ["void-deep", "void", "wall-seam", "panel", "ash-light", "steel-1", "steel-2", "steel-3"],
        2: ["scab-deep", "scab-dark", "scab", "blood-lo", "blood", "blood", "blood-hi"],
        3: ["void-deep", "void", "void-2", "wall-seam", "panel", "steel-1"],
        7: ["void-deep"],
        8: ["void-deep", "void", "wall-seam", "panel", "ash-light", "steel-1", "steel-2"]}
PULSE = ["ecto-lo", "grace-dark", "grace-dark", "grace", "grace", "ecto-hi"]
yy, xx = np.mgrid[0:h, 0:w]
YP, XP = yy * PX + Y0 + 1, xx * PX + 1                   # środki komórek w px panelu
BAYER = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47, (h // 4 + 1, w // 4 + 1))[:h, :w]
CY, DY = 590, 684
# na okno bębnów, wajchę, licznik i pola walut nie pada nawet cień ani para
KEEP = [(110, 0, 410, 570), (414, 0, 519, 660), (156, 608, 364, 675), (108, 704, 414, 810)]


def keep(x, y):
    m = np.zeros(x.shape, bool)
    for a, b, c, d in KEEP:
        m |= (x > a) & (x < c) & (y > b) & (y < d)
    return m


def noise(seed, s):
    a = np.random.default_rng(seed).random((h // s + 2, w // s + 2))
    return np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize(((w // s + 2) * s, (h // s + 2) * s), Image.BILINEAR))[:h, :w] / 255


GR = .5 * noise(3, 6) + .3 * noise(4, 3) + .2 * noise(5, 1) - .5
load = lambda raw, i, p: np.asarray(Image.open(raw / f"c_{i}_{p}.png").convert("RGB")).astype(int).reshape(h, K, w, K, 3).swapaxes(1, 2).reshape(h, w, K * K, 3)

# droga impulsu wygranej (px od wlotu): kolektor na zewnątrz -> pion -> rozdzielacz do środka -> wyloty
DX = np.abs(XP - 260)
ROUTE = np.where(YP < 604, np.abs(DX - 60) + np.where(YP < 578, -8, 0),
                 np.where((DX > 108) & (YP < DY - 9), 64 + YP - CY, 64 + 94 + 124 - DX + np.maximum(YP - DY - 6, 0)))
WIN = 8


def solid(raw, i, bub=0, pulse=None):
    a, l = load(raw, i, "id"), load(raw, i, "lit")[..., 0]
    code = a[..., 0] * 256 + a[..., 1]
    wt = np.where(a[..., 0] == 2, 1.4, np.where(a[..., 0] == 0, .9, 1.))
    votes = np.stack([(code == code[..., j:j + 1]).sum(-1) * wt[..., j] for j in range(K * K)], -1)
    pick = np.take_along_axis(code, votes.argmax(-1)[..., None], -1)
    same = code == pick
    n = same.sum(-1)
    pick, lit, z = pick[..., 0], (l * same).sum(-1) / n / 255, (a[..., 2] * same).sum(-1) / n * 60 / 255
    mat = pick // 256 % 16
    rgb, al = np.zeros((h, w, 3)), np.zeros((h, w))
    for m, r in RAMP.items():
        t = np.clip(lit * .93 + GR * {1: .13, 8: .26, 2: .1}.get(m, 0), 0, .999)
        rgb[mat == m] = np.array([C[k] for k in r])[(t * len(r)).astype(int)][mat == m]
    al[mat > 0] = 1
    gl = mat == 3                                         # wziernik: ciecz do połowy, menisk, bąbel
    p = -1 if pulse is None else pulse
    hot = 0 <= p <= 2
    lvl = CY - 1 if not hot else CY - 4
    rgb[gl & (YP < CY - 4) & (YP > CY - 8) & (np.abs(XP - 246) < 9)] = C["steel-3"]     # blik na szkle
    f = gl & (YP > lvl)
    rgb[f] = C["dull-lo"] if not hot else C["grace-dark"]
    rgb[f & (YP < lvl + 7)] = C["dull"] if not hot else C["grace"]
    rgb[gl & (YP > lvl) & (YP <= lvl + 2)] = mix("grace-dark", "bone", .3) if not hot else C["ecto-hi"]
    for j, (bx, sp) in enumerate(((246, 0), (272, 3))):   # bąble: od dna do menisku, pół pętli przesunięte
        k = (bub + sp) % 6
        if k < 4 and (j == 0 or not hot):
            by = CY + 7 - 2 * k
            rgb[gl & (np.abs(XP - bx - (k % 2) * 2) < 1.1) & (np.abs(YP - by) < 1.1) & (YP > lvl)] = C["ecto-hi"] if hot else C["bone-shade"] * .5 + C["dull"] * .5
    if pulse is not None:
        d = 1 - np.abs(ROUTE - (p * 48 - 2)) / 46 + BAYER * .3
        body = np.isin(mat, (1, 8)) & (z < 26) & (z > 10) & (al > 0) & ~((YP < 604) & (DX > 134))
        for thr, r in ((.12, ["ecto-lo", "ecto-lo", "ash-light", "ash-light", "grace-dark", "grace-dark"]), (.5, PULSE)):
            t = (np.clip(lit * .92, 0, .999) * len(r)).astype(int)
            s = body & (d > thr) & (lit > .2)
            rgb[s] = np.array([C[k] for k in r])[t][s]
    out, inn = np.zeros((h, w), bool), np.zeros((h, w), bool)
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        q, zq, mq = np.roll(pick, s, ax), np.roll(z, s, ax), np.roll(mat, s, ax)
        out |= (mat == 0) & (mq > 0)
        inn |= (mat > 0) & (q != pick) & (zq - z > 3) & (mq > 0)
    sh = (mat == 0) & (lit < .5)
    al[sh] = np.where(BAYER > .1, .4, .62)[sh]
    al[sh & keep(XP, YP)] = 0
    rgb[sh] = C["void-deep"]
    rgb[inn] = C["void-deep"]
    al[out], rgb[out] = 1, C["void-deep"]
    if pulse is not None and p >= 6:                      # kropla światła pod wylotem
        for x in (160, 360, 260):
            for c, ww, y0, y1 in (("grace", 4, 703, 707 + 2 * (p - 6)), ("ecto-hi", 2, 703, 705)):
                m = (np.abs(XP - x) < ww) & (YP > y0) & (YP < y1 + 2)
                if (x == 260) or p == 6:
                    rgb[m], al[m] = C[c], 1
    return np.dstack([rgb, al * 255])


STEAM = [(118, 581, -34, -30, 9, 4)]                      # nieszczelne złącze: lewe górne kolano


def steam(ph):
    y, x = np.mgrid[0:H // PX, 0:w] * PX + 1
    al, tone, by = np.zeros(y.shape), np.zeros(y.shape), np.tile(BAYER[:4, :4], (H // 8, w // 4))
    rg = np.random.default_rng(7)
    for sx, sy, vx, vy, r0, n in STEAM:
        for j in range(n):
            e, t = rg.random(4), (ph + j / n) % 1
            cx, cy = sx + vx * t * 1.2 + (e[0] - .5) * 10 * t, sy + vy * t * 1.3 + (e[1] - .5) * 8 * t
            r = r0 * (.45 + 1.1 * t) * (.8 + .4 * e[2])
            v = np.clip(1.2 - np.hypot(x - cx, y - cy) / r, 0, 1) * (1 - t) * min(1, t * 6)
            tone = np.where(v > al * .7, np.clip(.55 - ((x - cx) + (y - cy)) / r * .3, 0, 1), tone)
            al = 1 - (1 - al) * (1 - np.clip(v * 1.5, 0, 1))
    al[keep(x, y)] = 0
    q = al + by * .14
    a = np.select([q > .62, q > .36, q > .16], [.7, .45, .22], 0)
    r = np.array([C[k] for k in ("ash-light", "steel-1", "steel-2", "steel-3")])
    return np.dstack([r[np.clip((tone + by * .15) * 4, 0, 3).astype(int)], a * 255])


big = lambda a: Image.fromarray(a.round().clip(0, 255).astype(np.uint8), "RGBA").resize((w * PX, a.shape[0] * PX), Image.NEAREST)


def full(s, st=None):
    im = Image.new("RGBA", (w * PX, H))
    im.paste(big(s), (0, Y0))
    if st is not None:                                    # para za rurami
        b = big(st)
        b.alpha_composite(im)
        im = b
    return im.crop((0, 0, W, H))


def tape(l, name):
    t = Image.new("RGBA", (W * len(l), H))
    for i, im in enumerate(l):
        t.paste(im, (W * i, 0))
    t.save(OUT / name, optimize=True)


def main():
    raw = Path(sys.argv[1])
    base = solid(raw, 0)
    move = (np.hypot(XP - 384, YP - 638) < 16) | ((np.abs(XP - 260) < 34) & (np.abs(YP - CY) < 9))
    spin = [full(np.where(move[..., None], solid(raw, i, i), base), steam(i / 6)) for i in range(6)]
    win = [full(solid(raw, 0, i % 6, i)) for i in range(WIN)]
    full(base).save(OUT / "reel_base_pipes_b.png", optimize=True)
    tape(spin, "reel_base_pipes_b_spin.png")
    tape(win, "reel_base_pipes_b_win.png")
    al = base[..., 3]
    print(f"bryły {(al == 255).sum() * 4 / (W * H):.2%}, z cieniem {(al > 0).sum() * 4 / (W * H):.2%}")
    a = [np.asarray(i).astype(int) for i in spin]
    still = (np.asarray(full(base))[..., 3] == 255)[Y0:Y0 + 200] & ~np.kron(move, np.ones((2, 2), bool))[:, :W]
    print("zmiany kręcenia poza parą, zaworem i wziernikiem:", sum(int(((q != a[0]).any(-1)[Y0:Y0 + 200] & still).sum()) for q in a), "px")
    for n, b in (("okno", (110, 240, 410, 570)), ("wajcha", (418, 380, 519, 594)), ("licznik", (157, 610, 361, 674)), ("waluty", (112, 712, 410, 800))):
        print(n, int((np.asarray(full(base).crop(b))[..., 3] > 0).sum()), end="; ")
    print()


if __name__ == "__main__":
    main()
