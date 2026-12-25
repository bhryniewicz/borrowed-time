#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery -> komórki 2 px w tonach palety -> assets/sprites/v3/roj/reel_pipes_feed_*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT, K, PX, W, H, Y0 = ROOT / "assets/sprites/v3/roj", 4, 2, 519, 1080, 560
h, w, TOP = 170, 260, Y0 // PX
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if len(t["value"]) == 7}
mix = lambda a, b, t: (C[a] * (1 - t) + C[b] * t).round()
for i, t in enumerate((.14, .3, .5, .75), 1):
    C[f"steel-{i}"] = mix("ash-light", "bone", t)
C["blood-lo"], C["blood-hi"] = mix("scab", "blood", .5), mix("blood", "bone", .3)
C["ecto-hi"], C["ecto-lo"] = mix("grace", "bone", .45), mix("grace-dark", "void", .5)
RAMP = {1: ["void-deep", "void", "wall-seam", "panel", "ash-light", "steel-1", "steel-1", "steel-2"],
        2: ["scab-deep", "scab-dark", "scab", "blood-lo", "blood", "blood", "blood-hi"],
        3: ["ecto-lo", "grace-dark", "grace-dark", "grace", "grace", "ecto-hi"],
        4: ["flesh-dark", "flesh", "bone-shade"], 5: ["void"], 6: ["blood"], 7: ["void-deep"],
        8: ["void-deep", "void", "wall-seam", "panel", "ash-light", "steel-1", "steel-2"]}
FILL = [0, 0, 0, 0, .3, .62, .88] + [1] * 6              # napełnienie wziernika
FRAMES = 13
yy, xx = np.mgrid[0:h, 0:w]
YP, XP = yy * PX + Y0 + 1, xx * PX + 1                   # środki komórek w px panelu
RING = np.hypot(XP - 259, YP - 405) < 251                # krąg zawsze NA rurach
BAYER = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47, (h // 4 + 1, w // 4 + 1))[:h, :w]
# strefy UI, na które nie pada nawet cień: licznik, stawki+waluty, świece i pieczęcie, ikony i paski komór
KEEP = [(416, 380, 519, 594), (156, 600, 364, 674), (100, 674, 420, 808), (0, 560, 74, 667), (446, 560, 519, 667), (18, 694, 68, 808), (450, 694, 500, 808), (30, 874, 490, 960)]
CANDLE = (YP < 667) & ((XP < 74) | (XP > 446)) | (YP < 594) & (XP > 416)          # świece i korpus wajchy na wierzchu
NOSH = np.zeros((h, w), bool)
for a, b, c, d in KEEP:
    NOSH |= (XP > a) & (XP < c) & (YP > b) & (YP < d)


def noise(seed, s):
    a = np.random.default_rng(seed).random((h // s + 2, w // s + 2))
    return np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize(((w // s + 2) * s, (h // s + 2) * s), Image.BILINEAR))[:h, :w] / 255


GR = .5 * noise(3, 6) + .3 * noise(4, 3) + .2 * noise(5, 1) - .5
load = lambda raw, i, p: np.asarray(Image.open(raw / f"c_{i}_{p}.png").convert("RGB")).astype(int).reshape(h, K, w, K, 3).swapaxes(1, 2).reshape(h, w, K * K, 3)


def solid(raw, i):
    a, l = load(raw, i, "id"), load(raw, i, "lit")[..., 0]
    code = a[..., 0] * 256 + a[..., 1]
    wt = np.where(np.isin(a[..., 0], (2, 5, 6)), 1.4, np.where(a[..., 0] == 0, .9, 1.))
    votes = np.stack([(code == code[..., j:j + 1]).sum(-1) * wt[..., j] for j in range(K * K)], -1)
    pick = np.take_along_axis(code, votes.argmax(-1)[..., None], -1)
    same = code == pick
    n = same.sum(-1)
    pick, lit, z = pick[..., 0], (l * same).sum(-1) / n / 255, (a[..., 2] * same).sum(-1) / n * 60 / 255
    mat = pick // 256 % 16
    rgb, al = np.zeros((h, w, 3)), np.zeros((h, w))
    for m, r in RAMP.items():
        g = {1: .13, 8: .26, 2: .1}.get(m, 0)
        t = np.clip(lit * .93 + GR * g, 0, .999)
        rgb[mat == m] = np.array([C[k] for k in r])[(t * len(r)).astype(int)][mat == m]
    al[mat > 0] = 1
    gl = mat == 3                                         # szkło: pusta część ciemna, menisk i bąble
    if gl.any():
        top = 784 - 82 * FILL[i]
        e = gl & (YP < top)
        rgb[e] = C["iron-shadow"]
        rgb[e & (lit > .8)] = C["panel"]
        rgb[gl & (np.abs(YP - top - 1) < 2) & (FILL[i] < 1)] = C["ecto-hi"]
        for bx, by in ((85, 716), (81, 728), (87, 735), (83, 754), (86, 766), (81, 774)):
            rgb[gl & (np.abs(XP - bx) < 1.1) & (np.abs(YP - by) < 1.1) & (YP > top + 4)] = C["ecto-hi"]
    # kontur: bryła przy murze i bryła za bryłą
    out, inn = np.zeros((h, w), bool), np.zeros((h, w), bool)
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        q, zq, mq = np.roll(pick, s, ax), np.roll(z, s, ax), np.roll(mat, s, ax)
        out |= (mat == 0) & (mq > 0)
        inn |= (mat > 0) & (q != pick) & (zq - z > 3) & (mq > 0) & ~np.isin(mq, (5, 6))
    sh = (mat == 0) & (lit < .5)
    al[sh & ~NOSH] = np.where(BAYER > .1, .4, .62)[sh & ~NOSH]
    rgb[sh] = C["void-deep"]
    rgb[inn & (mat != 5)] = C["void-deep"]
    out[0] = out[-1] = False                              # np.roll zawija brzegi
    al[out], rgb[out] = 1, C["void-deep"]
    al[RING | CANDLE] = 0
    return np.dstack([rgb, al * 255])


# para: x, y wylotu (px), kierunek, promień, kłęby
STEAM = [(44, 824, -34, -12, 9, 4), (414, 621, 20, -40, 8, 4)]


def steam(ph, amp=1.0):
    """Kłęby pary w pętli (ph 0..1), alfa w trzech stopniach; pełny kadr panelu."""
    y, x = np.mgrid[0:H // PX, 0:w] * PX + 1
    al, tone, by = np.zeros(y.shape), np.zeros(y.shape), np.tile(BAYER[:4, :4], (H // 8, w // 4))
    rg = np.random.default_rng(7)
    for k, (sx, sy, vx, vy, r0, n) in enumerate(STEAM):
        for j in range(n):
            e, t = rg.random(4), (ph + j / n + k * .13) % 1
            cx, cy = sx + vx * t * 1.2 + (e[0] - .5) * 10 * t, sy + vy * t * 1.3 + (e[1] - .5) * 8 * t
            r = r0 * (.45 + 1.1 * t) * (.8 + .4 * e[2]) * amp
            d = np.hypot(x - cx, y - cy) / r
            v = np.clip(1.2 - d, 0, 1) * (1 - t) * min(1, t * 6)
            s = np.clip(.55 - ((x - cx) + (y - cy)) / r * .3, 0, 1)
            tone = np.where(v > al * .7, s, tone)
            al = 1 - (1 - al) * (1 - np.clip(v * 1.5, 0, 1))
    al[np.hypot(x - 259, y - 405) < 251] = 0
    for a, b, c, d in KEEP:
        al[(x > a) & (x < c) & (y > b) & (y < d)] = 0
    q = al + by * .14
    a = np.select([q > .62, q > .36, q > .16], [.8, .55, .28], 0)
    r = np.array([C[k] for k in ("ash-light", "steel-1", "steel-2", "steel-3")])
    return np.dstack([r[np.clip((tone + by * .15) * 4, 0, 3).astype(int)], a * 255])


big = lambda a: Image.fromarray(a.round().clip(0, 255).astype(np.uint8), "RGBA").resize((w * PX, a.shape[0] * PX), Image.NEAREST)


def full(s, st=None):
    im = Image.new("RGBA", (w * PX, H))
    im.paste(big(s), (0, Y0))
    if st is not None:
        im.alpha_composite(big(st))
    return im.crop((0, 0, W, H))


def main():
    raw = Path(sys.argv[1])
    fr = [solid(raw, i) for i in range(FRAMES)]
    move = (np.hypot(XP - 120, YP - 637) < 14) | (np.hypot(XP - 398, YP - 638) < 13)
    loop = [np.where(move[..., None], fr[i], fr[7]) for i in range(7, 13)]     # poza kołem i tarczą: klatka 7 co do piksela
    ims = [full(s, steam(i / 6)) for i, s in enumerate(loop)]
    enter = [full(fr[i], steam(i / 6 % 1, {4: .0, 5: .7, 6: 1.15}.get(i)) if i in (5, 6) else None) for i in range(7)] + [ims[0]]
    def tape(l):
        t = Image.new("RGBA", (W * len(l), H))
        for i, im in enumerate(l):
            t.paste(im, (W * i, 0))
        return t
    ims[0].save(OUT / "reel_pipes_feed_battle.png", optimize=True)
    Image.new("RGBA", (W, H)).save(OUT / "reel_pipes_feed_calm.png", optimize=True)
    tape(enter).save(OUT / "reel_pipes_feed_in.png", optimize=True)
    tape(ims).save(OUT / "reel_pipes_feed_loop.png", optimize=True)
    al = fr[7][..., 3]
    print(f"bryły {(al == 255).sum() * 4 / (W * H):.1%}, z cieniem {(al > 0).sum() * 4 / (W * H):.1%}")
    diff = np.zeros((H, W), bool)
    for im in ims[1:]:
        diff |= (np.asarray(im) != np.asarray(ims[0])).any(-1)
    print(f"pętla: zmienne {diff.mean():.2%} panelu")


if __name__ == "__main__":
    main()
