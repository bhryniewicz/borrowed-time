#!/usr/bin/env python3
"""python3 pack.py <raw> <kat. roboczy> – rendery -> komórki 2 px w tokenach palety -> reel_casing_organ_{calm,battle,start}.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
OUT, S, W, H = ROOT / "assets/sprites/v3/roj", 4, 519, 1080
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}


def mix(n, a, b, t):
    C[n] = (C[a] * (1 - t) + C[b] * t).round()


mix("ash-mid", "panel", "ash-light", .5), mix("ash-hi", "ash-light", "flesh", .3), mix("red-mid", "scab", "blood", .5)
mix("brass-lo", "scab-deep", "gold-dark", .5), mix("brass-hi", "gold-dark", "gold", .4), mix("cloth-hi", "scab", "blood", .35)
mix("horn-lo", "void-2", "flesh-dark", .45), mix("horn-hi", "flesh", "bone-shade", .5), mix("cross", "scab", "flesh", .5)
mix("st0", "panel", "bone", .12), mix("st1", "ash-light", "bone", .25), mix("st2", "ash-light", "bone", .5)
RAMP = {1: ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam"], 2: ["void", "void-2", "wall-seam", "panel", "ash-mid", "ash-light", "ash-hi"],
        3: ["void", "void-2", "wall-seam", "panel", "ash-mid", "ash-light", "ash-hi"], 4: ["scab-deep", "scab-dark", "scab", "red-mid", "blood"],
        5: ["scab-deep", "brass-lo", "gold-dark", "gold-dark", "brass-hi"], 6: ["iron-shadow", "scab-deep", "scab-deep", "scab-dark", "scab-dark", "scab", "cloth-hi"],
        7: ["void-deep"], 8: ["scab-dark"], 9: ["flesh-dark", "flesh", "bone-shade", "bone-shade"], 10: ["void"],
        11: ["void-2", "horn-lo", "horn-lo", "flesh-dark", "flesh-dark", "flesh"], 12: ["scab-deep", "scab-dark", "scab-dark", "scab", "scab", "cloth-hi"], 13: ["cross"],
        14: ["alarm"], 15: ["iron-shadow", "void", "void-2", "void-2", "wall-seam", "panel", "ash-mid"], 16: ["blood"], 17: ["wall-seam", "panel", "ash-mid", "ash-light", "ash-hi"]}
FLAT = (7, 8, 10, 13, 14, 16)
HOLES = [((107, 226, 411, 578), 8), ((168, 616, 351, 668), 8), ((111, 698, 409, 802), 10), ((128, 826, 394, 965), 4)]
SOCKET = [(421, 492), (446, 492), (450, 500), (478, 500), (482, 522), (499, 526), (499, 552), (484, 556), (480, 576), (450, 578), (447, 598), (421, 598)]
rng = np.random.default_rng(11)
NOISE = sum(np.kron(rng.random((540 // k + 1, 260 // k + 1)), np.ones((k, k)))[:540, :260] - .5 for k in (1, 2, 5)) / 3


def cells(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(540, S, 260, S, 4).swapaxes(1, 2).reshape(540, 260, S * S, 4)


def sh(a, dx, dy):
    return np.roll(a, (dy, dx), (0, 1))


def body(raw, i, p):
    a, l = cells(raw / f"{i}_id.png"), cells(raw / f"{i}_lit.png")
    q = (a[..., 0] * 256 + a[..., 1]).astype(int)
    srt = np.sort(q, 2)                                  # dominująca bryła w komórce
    best, cnt = srt[..., 0].copy(), np.zeros((540, 260))
    for k in range(S * S):
        c = (q == q[..., k:k + 1]).sum(2)
        m = c > cnt
        best[m], cnt[m] = q[..., k][m], c[m]
    w = q == best[..., None]
    n = w.sum(2)
    z, lit = (a[..., 2] * w).sum(2) / n / 255 * 130, (l[..., 0] * w).sum(2) / n / 255
    mat = (best // 256) % 32
    out = np.zeros((540, 260, 3))
    for m, ramp in RAMP.items():
        grain = {1: .34, 15: .3, 2: .2, 3: .1, 17: .1, 4: .12, 6: .3, 12: .3, 9: .12, 11: .15}.get(m, 0)
        t = np.clip(lit * .98 + NOISE * grain, 0, .999)
        out[mat == m] = np.array([C[n] for n in ramp])[(t * len(ramp)).astype(int)][mat == m]
    line = np.zeros((540, 260), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        line |= (sh(best, dx, dy) != best) & (sh(z, dx, dy) - z > 1.2) & ~np.isin(sh(mat, dx, dy), FLAT)
    line &= ~np.isin(mat, FLAT)
    # rdza na krawędziach żelaza, jak na dzisiejszej ramie
    rim = np.isin(mat, (2, 15)) & ((z - sh(z, 0, 1)) > 2) & (NOISE > .13)
    out[rim] = C["flesh-dark"]
    out[line] = C["void-deep"]
    return out, mat, z


def fire(out, mat, i, p):
    """Żar: w paleniskach płomień z komórek, w wargach jednolity; poświata skokowa na sąsiednie bryły."""
    yy, xx = np.mgrid[0:540, 0:260]
    r = np.random.default_rng(100 + i)
    grate = np.isin(mat, (8, 14)) & (yy > 495)
    lvl = {True: .22, False: 0}[p < .3] + (p >= .3) * (.35 + .6 * p)
    col = np.repeat(r.random(131), 2)[:260] * .5 + np.repeat(r.random(66), 4)[:260] * .5
    t = lvl * (1.12 - (525 - yy) / 34) + (col - .5) * .7 - .05
    ramp = np.array([C[n] for n in ("scab-deep", "scab-dark", "scab", "blood", "alarm", "alarm", "bone-shade")])
    out[grate] = ramp[(np.clip(t, 0, .999) * 7).astype(int)][grate]
    lips = (mat == 14) & (yy <= 495)
    out[lips] = C["alarm"] if p > .75 else C["blood"]
    src = np.zeros((540, 260))
    src[grate & (t > .3)] = 1
    src[lips] = 1.6
    g = np.zeros_like(src)
    for rad, k in ((3, .5), (9, 1.0), (20, 1.1)):
        g += np.asarray(Image.fromarray((src * 150).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad))) / 150 * k
    g = np.floor(np.clip(g * p, 0, .9) * 9 + (((xx + yy) % 2) - .5) * .6) / 9
    g = np.clip(g, 0, .8)[..., None]
    solid = ~(grate | lips)
    lum = out.mean(-1, keepdims=True) / 90
    out[solid] = (out * (1 - g * .35) + (C["alarm"] * .62) * g * (.35 + lum))[solid]
    # niska temperatura niszy: czerwień zamiast czerni za kapturem
    ni = (mat == 16) & (yy < 100)
    k = np.clip(1.15 - np.hypot((xx - 130) / 62, (yy - 62) / 48) + (((xx + yy) % 2) - .5) * .12, 0, .99)
    out[ni] = np.array([C[n] for n in ("void-deep", "scab-deep", "scab-dark", "scab")])[(k * 4).astype(int)][ni]


def steam(out, i, p):
    """Para z kielichów i zaworu: kłęby z komórek, trzy tony, krycie dwustopniowe (rzadki brzeg = szachownica)."""
    if p < .15:
        return
    yy, xx = np.mgrid[0:540, 0:260]
    r = np.random.default_rng(900)
    tops = [(7, 79), (17, 56), (28, 34), (41, 17), (53, 31)]
    src = [(x, y, -1) for x, y in tops] + [(259 - x, y, 1) for x, y in tops]
    if 2 <= i <= 5:
        src += [(6, 306, -1), (253, 306, 1), (8, 400, -1), (250, 520, 1)]
    dens, li = np.zeros((540, 260)), np.zeros((540, 260))
    for x, y, d in src:
        for k in range(11):
            u = ((k + r.random()) / 11 + i * .21) % 1
            rad, j = (2.6 + 8.5 * u) * (.6 + .6 * p), r.random()
            px, py = x + d * (9 * u * u + 2 * np.sin(u * 7 + j * 6)), y - 34 * u * (.5 + .5 * p) - 1
            e = 1 - np.hypot(xx - px, (yy - py) * 1.1) / rad
            a = np.clip(e * 1.6, 0, 1) * (1 - u) ** .8
            li = np.where(a > dens, np.clip(.5 - ((xx - px) + (yy - py)) / rad * .35, 0, .99), li)
            dens = np.maximum(dens, a)
    tone = np.array([C["st0"], C["st1"], C["st2"]])[(li * 3).astype(int)]
    al = np.select([dens > .5, dens > .28, dens > .12], [.8, .5, .22], 0)[..., None]
    out[:] = out * (1 - al) + tone * al


def frame(raw, i, P):
    p = P[i]["p"]
    out, mat, z = body(raw, i, p)
    fire(out, mat, i, p)
    sock = Image.new("L", (W, H), 0)
    ImageDraw.Draw(sock).polygon(SOCKET, fill=255)
    steam(out, i, p)
    im = Image.fromarray(out.round().clip(0, 255).astype(np.uint8)).resize((520, 1080), Image.NEAREST).crop((0, 0, W, H))
    im.paste(Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGB"), (0, 0), sock.crop((0, 0, W, 956)))
    al = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(al)
    for (x0, y0, x1, y1), k in HOLES:
        x1, y1 = x1 - 1, y1 - 1
        d.polygon([(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k)], fill=0)
    im.putalpha(al)
    return im


def main():
    raw, P = Path(sys.argv[1]), json.loads((Path(__file__).parent / "poses.json").read_text())
    n = [i for i in range(8) if (raw / f"{i}_id.png").exists()]
    fr = {i: frame(raw, i, P) for i in n}
    fr[0].save(OUT / "reel_casing_organ_calm.png", optimize=True)
    fr[7].save(OUT / "reel_casing_organ_battle.png", optimize=True)
    if len(n) == 8:
        st = Image.new("RGBA", (W * 8, H))
        for i in n:
            st.paste(fr[i], (W * i, 0))
        st.save(OUT / "reel_casing_organ_start.png", optimize=True)


if __name__ == "__main__":
    main()
