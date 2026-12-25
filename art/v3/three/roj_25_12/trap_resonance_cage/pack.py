#!/usr/bin/env python3
"""python3 pack.py <render> [katalog podglądu] → assets/sprites/v3/roj/trap_resonance_cage{,_work}.png (240×240, piksel 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
RAW = Path(sys.argv[1])
N, S, PX = 120, 6, 2
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"),
        C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"]]
RAMP = {"iron": IRON, "stone": IRON,
        "brass": [C["void-deep"], C["iron-shadow"], C["void"], mix("void", "gold-dark", .2), mix("void", "gold-dark", .35), mix("void", "gold-dark", .5),
                  mix("panel", "gold-dark", .65), C["gold-dark"], mix("gold-dark", "gold"), C["gold"]],
        "cloth": [C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], C["scab"], mix("scab", "blood", .4), C["blood"], C["blood"]]}
RAMP["chain"] = RAMP["wire"] = IRON
MATS = [(10, "iron"), (80, "stone"), (120, "brass"), (150, "glass"), (155, "flame"), (160, "cloth"), (170, "chain"), (200, "ghost"), (205, "eye"),
        (208, "hole"), (212, "ember"), (220, "wire")]
L = np.array([-.55, .66, .51]); L /= np.linalg.norm(L)
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(n):
    im, nr, ps = (np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "pos"))
    pid, z, nn, pp = np.zeros((N, N), int), np.full((N, N), -99.), np.zeros((N, N, 3)), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            ids = np.where(im[s][..., 3] > 0, im[s][..., 0], 0).astype(int).ravel()
            w = np.bincount(ids)
            w[0] *= .8
            if len(w) > 170:                                # cienkie ogniwa i pręty nie mogą zniknąć
                w = w.astype(float); w[170:172] *= 1.5; w[220:] *= 1.7
            p = w.argmax()
            pid[y, x] = p
            if p:
                m = ids == p
                z[y, x] = (im[s][..., 1].ravel()[m].mean() / 255 - .5) * 160
                nn[y, x] = nr[s][..., :3].reshape(-1, 3)[m].mean(0) / 127.5 - 1
                pp[y, x] = ps[s][..., :3].reshape(-1, 3)[m].mean(0) / 255 * 160 - [80, 0, 80]
    return pid, z, nn, pp


def noise(k, seed):
    r = np.random.default_rng(seed).random((k, k))
    return np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255 - .5


def draw(n):
    work = n == "work"
    pid, z, nn, pos = cells(n)
    on = pid > 0
    mat = np.full((N, N), "", object)
    for b, name in MATS:
        mat[pid >= b] = name
    is_ = lambda *k: np.isin(mat.astype(str), k) & on
    X, Y, Z = pos[..., 0], pos[..., 1], pos[..., 2]
    self_lit = is_("glass", "flame", "ghost", "eye", "ember", "hole")
    lum = np.clip(nn @ L, 0, 1)
    # zagłębienia: jak dużo bliższych rzeczy jest wokół
    occ = np.zeros((N, N))
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            zq = shift(z, dx, dy, -99)
            occ += np.where(~is_("chain", "wire") | True, np.clip((zq - z - 1.5) / 14, 0, 1), 0) * (1.6 if dy > 0 or dx > 0 else .7) / 81
    v = 1.5 + 6 * lum - 7 * np.clip(occ, 0, .4)
    v += noise(30, 3) * 1.3 + noise(60, 5) * .9
    v -= np.where(is_("stone"), .5 + np.clip(14 - Y, 0, 14) * .1, 0)
    # spoiny bloków: rzędy co 7 jednostek wysokości, pionowe co 11, na przemian
    front = is_("stone") & (nn[..., 2] > .8)
    row = np.floor(Y / 6.5)
    vert = np.floor((X + row * 5.5 + 100) / 11)
    seam = front & (((vert != shift(vert, 1, 0)) | (row != shift(row, 0, 1))) & (shift(pid, 1, 0) == pid) & (shift(pid, 0, 1) == pid))
    v = np.where(seam, v - 1.8, v)
    # krawędzie: ciemna na dalszej części, jasna od strony światła na bliższej
    dark = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(pid, dx, dy), shift(z, dx, dy, -99)
        dark |= on & (q > 0) & (q != pid) & (zq - z > 1.6)
    lit = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (0, 1)):
        q, zq = shift(pid, dx, dy), shift(z, dx, dy, -99)
        lit |= on & (q != pid) & (z - zq > 1)
    v += np.where(lit & ~dark, 2 + noise(40, 9) * 2, 0)
    v = np.where(is_("chain"), np.maximum(v, 4.6), v)
    v = np.where(is_("wire"), np.clip(v, 1.5, 5), v)
    v = np.where(is_("cloth"), 4 + 2 * np.sin(X * 1.15 + 1.2) - (82 - Y) * .08 + noise(60, 5), v)
    cross = is_("cloth") & (((abs(X - 51.4) < .9) & (abs(Y - 75) < 4)) | ((abs(X - 51.4) < 2.4) & (abs(Y - 76.4) < .8)))
    v = np.where(cross, 9, v)
    v = np.where(dark, np.minimum(v - 2.6, 2.2), v)
    by = np.tile(BAYER, (N // 2, N // 2))
    idx = np.clip(np.floor(v + by * .16), 0, 9).astype(int)
    rgb = np.zeros((N, N, 3))
    for m, ramp in RAMP.items():
        rgb[is_(m)] = np.array(ramp)[idx[is_(m)]]
    # żar: światła punktowe odbite na żelazie (schodki, nie gradient)
    hot = np.zeros((N, N)); grn = np.zeros((N, N))
    nw = nn.copy()                                          # normalna kamery -> świat (pochylenie .2)
    c, s = np.cos(.2), np.sin(.2)
    nw[..., 1], nw[..., 2] = nn[..., 1] * c + nn[..., 2] * s, nn[..., 2] * c - nn[..., 1] * s
    for (px, py, pz, pw), tgt in [((0, 60, 6, 620), "c"), ((-51, 38, 11, 85), "h"), ((51, 38, 11, 85), "h"), ((24, 11, 20, 22), "h")]:
        d = np.dstack([px - X, py - Y, pz - Z]); r2 = (d ** 2).sum(-1) + 6
        e = pw * np.clip(((d / np.sqrt(r2)[..., None]) * nw).sum(-1) * .85 + .15, 0, 1) / r2
        if tgt == "c" and work:
            grn += e
        else:
            hot += e
    for e, tones in ((hot, ("scab-dark", "scab", "blood", "alarm")), (grn, ("grace-dark", "grace-dark", "grace", "grace"))):
        e = np.where(on & ~self_lit & ~is_("cloth"), e, 0) * np.where(dark, .45, 1)
        for th, t, k in ((.22, tones[0], .34 if tones[0][0] == "g" else .6), (.55, tones[1], .5 if tones[0][0] == "g" else .55), (1.05, tones[2], .55), (2.1, tones[3], .6)):
            m = e + by * .05 > th
            rgb[m] = rgb[m] * (1 - k) + C[t] * k
    # szkło: żar jaśnieje ku środkowi; ogień w kształcie rombu
    gl = is_("glass")
    wob = noise(40, 21) * 1.0 + noise(20, 22) * .8
    core = 1 - np.hypot(X / 11, (Y - 58.5) / 13)
    core = core + wob * .35
    if work:
        steps = [(-9, mix("void", "grace-dark", .25)), (.3, mix("void", "grace-dark", .42)), (.62, mix("void-2", "grace-dark", .6))]
    else:
        steps = [(-9, C["scab-dark"]), (.02, C["scab"]), (.32, mix("scab", "blood", .7))]
    for th, col in steps:
        rgb[gl & (core > th)] = col
    if not work:
        # płomień-kryształ: smukły romb z odpryskami
        for scale, col in ((1, C["blood"]), (.78, C["alarm"]), (.42, mix("alarm", "gold", .55)), (.2, mix("gold", "bone", .5))):
            w = np.interp(Y, [51, 55, 60, 70], [1.5, 6, 3.6, 0]) + wob * 1.6
            m = gl & (abs(X - .3) < w * scale) & (Y < 51 + 20 * (.25 + .75 * scale)) & (Y > 51)
            rgb[m] = col
        for x, y in ((-6, 66), (5, 68), (6, 63), (-5, 61)):
            rgb[gl & (abs(X - x) < .8) & (abs(Y - y) < .8)] = C["alarm"]
    glint = gl & (abs(X + 8.6) < .6) & (abs(Y - 65) < 4)
    rgb[glint] = mix("grace", "bone", .3) if work else mix("alarm", "bone", .3)
    # duszek
    gh = is_("ghost")
    rgb[gh] = C["grace"]
    rgb[gh & (X + (61 - Y) * .25 > 2.6)] = C["grace-dark"]
    rgb[gh & (X < -3) & (Y > 61)] = mix("grace", "bone", .5)
    rim = gl & (shift(gh, 1, 0, False) | shift(gh, -1, 0, False) | shift(gh, 0, 1, False) | shift(gh, 0, -1, False))
    rgb[rim] = C["iron-shadow"]
    rgb[is_("eye")] = C["void-deep"]
    # płomienie zniczy i palenisko
    fl = is_("flame")
    fx = np.abs(np.abs(X) - 51); fy = Y - 32
    rgb[fl] = C["blood"]
    rgb[fl & (fx * 1.5 + fy * .62 < 6.6)] = C["alarm"]
    rgb[fl & (fx * 1.7 + fy * .8 < 4.2)] = mix("alarm", "gold", .6)
    em = is_("ember")
    rgb[em] = C["blood"]; rgb[em & (abs(X - 24) < 1.3) & (Y < 12)] = C["alarm"]
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.dstack([np.clip(rgb, 0, 255), np.full((N, N), 255)])[on].astype(np.uint8)
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"].astype(int), 255)
    return Image.fromarray(out).resize((N * PX, N * PX), Image.NEAREST)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    ims = [draw("idle"), draw("work")]
    for im, suf in zip(ims, ("", "_work")):
        im.save(OUT / f"trap_resonance_cage{suf}.png", optimize=True)
        print(im.size, im.getbbox())
    if len(sys.argv) > 2:                                   # podgląd: ciemne tło i posadzka, 1:1 i ×3
        d = Path(sys.argv[2])
        fl = Image.open(d.parents[1] / "poprawki/walka_v3/maszyny_zycie.png").convert("RGBA").crop((420, 590, 940, 850))
        a = Image.new("RGBA", (1040, 260), "#1b1a1d"); a.paste(fl, (520, 0))
        for k in range(4):
            a.alpha_composite(ims[k % 2], (10 + k * 260, 10))
        big = Image.new("RGBA", (1560, 780), "#1b1a1d"); big.paste(fl.crop((0, 0, 260, 260)).resize((780, 780), 0), (780, 0))
        for k in range(2):
            big.alpha_composite(ims[k].resize((720, 720), 0), (30 + 780 * k, 30))
        p = Image.new("RGBA", (1560, 1040), "#1b1a1d"); p.paste(a, (0, 0)); p.paste(big, (0, 260)); p.save(d / "podglad.png")
