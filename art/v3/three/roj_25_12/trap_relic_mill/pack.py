#!/usr/bin/env python3
"""Render → sprite: python3 pack.py <katalog renderu> [katalog podglądu]. Komórka 2 px, płótno 120×120 komórek (240×240 px).

Komórka bierze część, która zajmuje w niej najwięcej miejsca, i ton z rampy materiału (tokeny + tony pomiędzy);
kontur `void-deep`, linie między bryłami, plamy i wyszczerbienia z szumu, żar szczeliny i pył domalowane na siatce.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
def C(s):
    """'token' albo 'token+token' = ton w połowie drogi."""
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
N, S = 120, 6
RAMP = {
    "iron": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "iron_l": "iron-shadow void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "rivet": "void void-2 panel ash-light flesh-dark",
    "chain": "iron-shadow void-2 panel ash-light ash-light+flesh-dark",
    "hopper": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "stone_d": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "stone": "void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "stone_l": "void-2 wall-seam panel ash-light ash-light ash-light+ash-light+flesh-dark ash-light+flesh-dark flesh-dark",
    "groove": "void-deep iron-shadow void void-2",
    "brass": "scab-deep void+gold-dark void+gold-dark panel+gold-dark panel+gold-dark gold-dark gold-dark gold-dark+gold gold",
    "wood": "void-deep scab-deep scab-deep+void-2 scab-dark+panel scab-dark+ash-light",
    "cloth": "scab-deep scab-dark scab-dark scab-dark+scab scab-dark+scab scab scab",
    "cross": "scab-dark scab+flesh-dark flesh-dark", "mark": "panel ash-light+flesh-dark flesh-dark flesh",
    "powder": "flesh-dark flesh flesh bone-shade bone-shade bone", "salt": "ash-light flesh-dark flesh flesh bone-shade bone-shade bone",
    "silver": "wall-seam panel ash-light flesh-dark flesh bone-shade", "herb": "void-2+grace-dark grace-dark grace-dark grace-dark+grace grace",
    "bone": "flesh-dark flesh bone-shade bone", "dial": "flesh-dark flesh bone-shade bone",
    "glow": "scab blood alarm", "ember": "scab blood alarm",
}
ROUGH = {"stone_l": .24, "stone": .2, "stone_d": .15, "iron": .09, "iron_l": .08, "hopper": .10, "brass": .26, "wood": .12, "powder": .16, "salt": .2, "silver": .1, "herb": .2, "cloth": .10}
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def noise(seed, k):
    a = np.random.default_rng(seed).random((N // k + 2, N // k + 2))
    return zoom(a, k, order=1)[:N, :N] - .5


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def cells(raw, f):
    get = lambda k: np.asarray(Image.open(raw / f"{k}_{f}.png").convert("RGBA")).astype(float).reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)
    i, l, r = get("id"), get("lit"), get("red")
    part, z, lum, red = np.zeros((N, N), int), np.ones((N, N)), np.zeros((N, N)), np.zeros((N, N))
    for y in range(N):
        for x in range(N):
            ids = np.where(i[y, x, :, 3] > 128, i[y, x, :, 0], 0).astype(int)
            v, c = np.unique(ids, return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .5: continue
                v, c = v[1:], c[1:]
            p = v[c.argmax()]; m = ids == p
            part[y, x] = p
            z[y, x] = (i[y, x, m, 1] + i[y, x, m, 2] / 255).mean() / 255
            lum[y, x], red[y, x] = l[y, x, m, 0].mean() / 255, r[y, x, m, 0].mean() / 255
    return part, z, lum, red


def puffs(im, spots, seed):
    """Pył: kłęby z komórek, trzy tony, rzednące na brzegu w szachownicę."""
    n = gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), 2.2)
    n = n / n.std() * .2
    y, x = np.mgrid[0:N, 0:N]
    d = np.full((N, N), -9.)
    for cx, cy, rx, ry, k in spots:
        d = np.maximum(d, k * (1 - np.hypot((x - cx) / rx, (y - cy) / ry)) + n)
    chk = (x + y) % 2 == 0
    for lo, col, a in ((.12, "flesh-dark", 105), (.42, "flesh", 150), (.74, "bone-shade", 190)):
        m = (d > lo + .1) | ((d > lo) & chk)
        c, o = C(col), im[..., 3:] / 255.
        A = a / 255
        na = A + o * (1 - A)
        im[m] = np.concatenate([(c * A + im[..., :3] * o * (1 - A)) / np.maximum(na, 1e-6), na * 255], -1)[m]


def pack(raw, f):
    parts = {int(k): v for k, v in json.loads((raw / "parts.json").read_text()).items()}
    part, z, lum, red = cells(raw, f)
    on = part > 0
    im = np.zeros((N, N, 4))
    grain = noise(3, 2) * .9 + noise(8, 5) * 1.1
    by = np.tile(BAYER, (N // 2, N // 2))
    # linie: na dalszej z dwóch brył, tylko przy wyraźnym skoku głębokości
    is_block = np.isin(part, [q for q, v in parts.items() if v == "stone_d"])
    ln = np.zeros((N, N), bool); rim = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, 1.)
        ln |= on & (q > 0) & (q != part) & ((z - zq > .0065) | (is_block & shift(is_block, dx, dy) & ((dx, dy) in ((1, 0), (0, 1)))))
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & ((q == 0) | ((q != part) & (zq - z > .006)))
    for p in np.unique(part[on]):
        mat = parts[p]; m = part == p
        ramp = np.array([C(s) for s in RAMP[mat].split()])
        t = np.clip(lum / .92, 0, 1) ** .8 + grain * ROUGH.get(mat, 0) + by * .05
        if mat in ("glow", "ember"):
            t = .55 + grain * .9 + (.25 if f else 0)
        elif mat not in ("powder", "groove"):
            t = t + rim * .17
        k = np.clip((t * len(ramp)).astype(int), 0, len(ramp) - 1)
        im[m, :3] = ramp[k][m]
    glowing = np.isin(part, [p for p, v in parts.items() if v in ("glow", "ember")])
    w = np.floor(np.clip(red * .62, 0, .62) * 6) / 6           # poświata żaru schodkami
    w = np.where(glowing, 0, w)[..., None]
    im[..., :3] = im[..., :3] * (1 - w * .75) + (C("blood") * .85 + im[..., :3] * .25) * w * .75
    im[ln & ~glowing, :3] = im[ln & ~glowing, :3] * .25 + C("void-deep") * .75
    im[on, 3] = 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): ring |= shift(on, dx, dy, False)
    im[ring & ~on] = (*C("void-deep"), 255)
    if f:
        puffs(im, WORK, 21)
        rng = np.random.default_rng(5)
        for _ in range(26):                                     # iskry ze szczeliny
            a = rng.uniform(-1, 1); x, y = int(61 + a * 33), int(66 + rng.uniform(-9, 5) + 4 * (1 - abs(a)))
            im[y, x] = (*C(["alarm", "gold", "bone"][rng.integers(3)]), 255)
    return Image.fromarray(np.clip(im, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)

WORK = [(30, 72, 12, 6, .9), (23, 67, 8, 5, .8), (85, 74, 9, 5, .8), (35, 77, 9, 4, .7),
        (62, 92, 20, 6, .9), (43, 91, 9, 6, .75), (80, 89, 9, 6, .7), (62, 14, 11, 5, .55), (18, 60, 6, 4, .6)]

if __name__ == "__main__":
    raw = Path(sys.argv[1]); out = ROOT / "assets/sprites/v3/roj"
    ims = [pack(raw, 0), pack(raw, 1)]
    ims[0].save(out / "trap_relic_mill.png", optimize=True); ims[1].save(out / "trap_relic_mill_work.png", optimize=True)
    if len(sys.argv) > 2:
        room = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
        fl = room.crop((600, 600, 860, 860))
        W = Image.new("RGBA", (1590, 1850), "#1b1a1d")
        for i, s in enumerate(ims):
            a = Image.new("RGBA", (260, 260), "#1b1a1d"); a.alpha_composite(s, (10, 10)); b = fl.copy(); b.alpha_composite(s, (10, 10))
            W.paste(a, (10 + i * 540, 10)); W.paste(b, (275 + i * 540, 10))
            W.paste((a if i == 0 else b).resize((780, 780), 0), (10 + i * 790, 280))
            W.paste((b if i == 0 else a).resize((780, 780), 0), (10 + i * 790, 1066))
        W.save(Path(sys.argv[2]) / "podglad.png")
