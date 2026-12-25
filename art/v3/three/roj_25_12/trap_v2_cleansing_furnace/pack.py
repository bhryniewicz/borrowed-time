#!/usr/bin/env python3
"""python3 pack.py <raw z render.mjs> [katalog podglądu] → assets/sprites/v3/roj/trap_v2_cleansing_furnace{,_idle,_work}.png (klatka 240×240, komórka 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, S, PX = 120, 120, 8, 2
LIGHT = np.array([-.62, .66, .5]) / np.linalg.norm([-.62, .66, .5])
FX, FY, CY = 12, 12, 52
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
STONE = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"]]
IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6), C["flesh-dark"], C["flesh"]]
BRASS = [C["void-deep"], C["iron-shadow"], C["scab-deep"], mix("scab-deep", "gold-dark", .4), mix("scab-deep", "gold-dark", .7), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .7), C["gold"], C["gold"]]
CLOTH = [C["iron-shadow"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], C["scab"], mix("scab", "blood"), C["blood"], C["blood"]]
ENAM = [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood"), C["blood"], C["blood"], mix("blood", "alarm"), C["alarm"], C["alarm"]]
WHITE = [C["flesh"]] * 2 + [C["bone-shade"]] * 2 + [C["bone"]] * 6
BONE = [C["flesh"]] * 2 + [C["bone-shade"]] * 3 + [C["bone"]] * 5
FIRE = np.array([C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood"), C["blood"], mix("blood", "alarm"), C["alarm"], mix("alarm", "gold", .45), mix("alarm", "gold", .8), mix("gold", "bone", .4)])
GLOW = np.array([C["scab-deep"], C["scab-dark"], C["scab"], C["blood"], C["alarm"], mix("alarm", "gold", .5)])
RAMP = {**{i: STONE for i in (1, 2, 3, 5, 6)}, **{i: IRON for i in (4, 8, 9, 10, 12, 15, 16, 20)}, 13: BRASS, 11: CLOTH, 14: BONE, 22: ENAM, 23: WHITE, 24: ENAM}
GAIN = {1: 1., 3: 1.02, 5: 1.05, 6: 1.35, 8: 1.12, 9: 1.7, 10: 1.12, 14: 1.6, 11: 1.35, 20: .3, 12: 1.2, 13: 1.35, 4: 1.25, 22: 1.25, 23: 1.8, 24: 1.3}
EMIT = (7, 17)


def hsh(*a):
    v = np.sin(sum(np.floor(x) * k for x, k in zip(a, (127.1, 311.7, 74.7)))) * 43758.5453
    return v - np.floor(v)


def noise(x, y):
    fx, fy = x - np.floor(x), y - np.floor(y)
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b, c, d = hsh(x, y), hsh(x + 1, y), hsh(x, y + 1), hsh(x + 1, y + 1)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, f):
    im = {k: np.asarray(Image.open(raw / f"{f}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "px", "pz")}
    dec = lambda h, l: (h + l / 255) / 255
    part = np.where(im["id"][..., 3] > 0, im["id"][..., 0], 0).astype(int)
    x, z = dec(im["px"][..., 0], im["px"][..., 1]) * 160 - 80, dec(im["pz"][..., 0], im["pz"][..., 1]) * 160 - 80
    y = dec(im["px"][..., 2], im["pz"][..., 2]) * 160 - 40
    return part, im["id"][..., 1] / 255, im["nrm"][..., :3] / 127.5 - 1, x, y, z


def masonry(part, n, x, y, z):
    """Fugi i odcień pojedynczego kamienia (1 = bez zmian)."""
    m = np.ones_like(x)
    def lay(sel, u, v, bw, bh, k=.5):
        row = np.floor(v / bh)
        uu = u / bw + .5 * (row % 2)
        fu, fv = uu - np.floor(uu), v / bh - row
        t = .93 + .14 * hsh(uu, row)
        joint = (fu * bw < .8) | (fv * bh < .8)
        m[sel] = np.where(joint, k, t)[sel]
    ang = np.arctan2(x - FX, z)
    lay(part == 3, ang * 24, y, 12, 8.4, .62)
    lay(part == 5, ang * 9, y, 9, 7, .7)
    top = n[..., 1] > .7
    lay((part == 1) & top, x + 60, z + 60, 15, 16, .75)
    lay((part == 1) & ~top, np.where(np.abs(n[..., 0]) > .7, z, x) + 60, y, 14, 12, .6)
    m[part == 6] = (.9 + .25 * hsh(x / 5, y / 5))[part == 6]
    cl = part == 11
    m[cl] = (1 + .24 * np.sin(x * 1.05 - .4) - .006 * (76 - y))[cl]
    wood = part == 8
    m[wood] = (.85 + .3 * noise(x * .25 + y * .1, y * 1.2 + x * .5))[wood]
    return m


def shade(raw, f):
    """Jedna grupa (podstawa / kocioł / proporzec) w komórkach 120×120, bez żaru, efektów i konturu zewnętrznego."""
    part, sh, n, x, y, z = load(raw, f)
    lum = .2 + .16 * np.clip(n[..., 1], 0, 1) + .62 * np.clip(n @ LIGHT, 0, 1) * (.15 + .85 * sh)
    lum *= masonry(part, n, x, y, z) * np.select([part == k for k in GAIN], GAIN.values(), 1)
    lum *= .95 + .1 * noise(x * .45 + 9, y * .45 + z * .3)
    # czerwone światło z paleniska
    d = np.stack([FX - x, FY + 9 - y, 40 - z], -1)
    r = np.linalg.norm(d, axis=-1)
    wrap = np.clip((np.einsum("...k,...k", d, n) / np.maximum(r, .1) + .35) / 1.35, 0, 1)
    glow = wrap * 1.75 / (1 + (r / 11.5) ** 2)
    glow *= .75 + .5 * noise(x * .3, y * .3 + z * .3)
    # komórki
    g = lambda a: a.reshape(H, S, W, S, *a.shape[2:]).swapaxes(1, 2).reshape(H, W, S * S, *a.shape[2:])
    P = g(part)
    ids = np.arange(25)
    cnt = np.stack([(P == i).sum(-1) for i in ids], -1).astype(float)
    cnt[..., 0] *= 1.0
    cnt[..., [9, 23]] *= 1.4                            # łańcuch, nity i krzyż nie giną
    p = cnt.argmax(-1)
    own = (P == p[..., None])
    avg = lambda a: (g(a) * own).sum(-1) / own.sum(-1)
    L, G, X, Y, Z = map(avg, (lum, glow, x, y, z))
    on = p > 0
    Z[~on] = -200
    depth = Z * np.cos(np.radians(14)) + Y * np.sin(np.radians(14))
    # okluzja i kontur wewnętrzny
    occ = np.zeros((H, W))
    line = np.zeros((H, W), bool)
    for dx in range(-3, 4):
        for dy in range(-3, 4):
            q = shift(depth, dx, dy, -200)
            occ += np.clip((q - depth - 1.2) / 6, 0, 1)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        gap, q = shift(depth, dx, dy, -200) - depth, shift(p, dx, dy, 0)
        line |= on & (q > 0) & (gap > np.where(q == p, 8, 3))
    L *= 1 - .62 * np.clip(occ / 26, 0, 1)
    back = lambda dx, dy: on & (depth - shift(depth, dx, dy, -200) > 3)
    rim = (back(0, 1) | back(1, 0)) & ~line                 # krawędź od światła (góra, lewa)
    L = np.where(rim & ~np.isin(p, (11, 14, 9, 22, 23)), np.maximum(L * 1.25, .5) + .05, L)
    lee = (back(-1, 0) | back(0, -1)) & ~rim
    L = np.where(lee, L * .72, L)
    img = np.zeros((H, W, 3))
    yy, xx = np.mgrid[0:H, 0:W]
    jit = (hsh(xx, yy) - .5) * .5
    for i in np.unique(p[on]):
        if i in EMIT:
            continue
        m = p == i
        ramp = np.array(RAMP[i])
        img[m] = ramp[np.clip(np.round(L * 10 + jit * .5 - .5), 0, 9).astype(int)][m]
    img[line & ~np.isin(p, EMIT)] = C["void-deep"]
    # czerwień: przechodzi w tokeny żaru, siła schodkowa
    a = np.clip(np.round(G * 9 + jit * (G > .12) - .15) / 9, 0, 1)
    gi = np.clip((a * .62 + L * .55) * 6.2 - .6, 0, 5).round().astype(int)
    k = (np.clip(a * 1.35, 0, .92) * np.where(line, .25, 1))[..., None]
    lit = on & ~np.isin(p, (*EMIT, 14, 22, 23))
    img[lit] = (img * (1 - k) + GLOW[gi] * k)[lit]
    return dict(img=img, on=on, depth=depth, p=p, X=X, Y=Y, jit=jit)


TAU = 2 * np.pi
NAME = "trap_v2_cleansing_furnace"
HIT = 4                                                     # klatka uderzenia taśmy pracy (od 0)
N = {"idle": 6, "work": 8}
HEAT = {"idle": [.5, .55, .62, .66, .62, .55], "work": [.5, .6, .72, .95, 1.4, 1.2, .85, .62]}      # siła ognia; klatka 0 wspólna
NEEDLE = {"idle": [0, 0, 1, 1, 1, 0], "work": [0, 1, 2, 3, 4, 4, 3, 1]}      # położenie wskazówki manometru (0 zimno … 4 czerwone pole)
CELL = lambda x, y, z: (W / 2 + x, H / 2 - (y - CY) * np.cos(np.radians(14)) + z * np.sin(np.radians(14)))
MX, MY = (int(round(v)) for v in CELL(FX, FY, 30))
TX, TY = (int(round(v)) for v in CELL(FX, 88, 0))
SMOKE = [C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark")]
SPARK = ["gold", "alarm", "alarm", "blood", "scab"]


def grow(m):
    r = m.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        r |= shift(m, dx, dy, False)
    return r


def loop_noise(x, y, per):
    """Szum zapętlony w y co `per` oczek – ogień płynie w górę i wraca do klatki 0 bez skoku."""
    fy = np.floor(y)
    t = y - fy
    t = t * t * (3 - 2 * t)
    row = lambda r: noise(x, np.mod(r, per) + 40.)
    return row(fy) * (1 - t) + row(fy + 1) * t


def fire(base, t, q):
    m = base["p"] == 7
    u, v = base["X"] - FX, base["Y"] - FY
    ton = loop_noise(u * .33 + 7.3, v * .14 - 4 * t, 4) * .65 + loop_noise(u * .7 + 7.3, v * .26 - 8 * t, 8) * .35
    lvl = (.95 + .3 * q - v / (19 + 14 * q) - np.abs(u) / 30 + (ton - .5) * 1.25) * (6.9 + 2.2 * q)
    return m, np.round(np.clip(lvl, 0, 9)).astype(int)


def over(out, depth, lay, rows=None):
    """Grupa ruchoma na obrazie: wygrywa bliższa, dookoła kontur."""
    img, on, d = (lay[k] for k in ("img", "on", "depth"))
    if rows is not None:                                    # proporzec: przesunięcie całych wierszy
        img, on, d = (np.stack([np.roll(a[y], k, 0) for y, k in enumerate(rows)]) for a in (img, on, d))
    win = on & (d > depth + .01)
    near = np.full(d.shape, -200.)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near = np.maximum(near, np.where(shift(win, dx, dy, False), shift(d, dx, dy, -200), -200))
    ring = ~win & (near > -199) & (near - depth > 3)
    out[ring] = (*C["void-deep"], 255)
    out[win, :3], out[win, 3] = img[win], 255
    return win | ring


def flame(out, cx, cy, w, up, dn, seed, power, clip=None):
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    u, v = xx - cx, cy - yy
    t = np.where(v > 0, v / up, v / (dn + .01))
    ton = noise(u * .28 + seed * 5, v * .14 - seed * .9 + 60) * .7 + noise(u * .6 + seed * 9, v * .28 - seed * 1.7 + 60) * .3
    k = 1 - (u / w) ** 2 - t ** 2 + (ton - .5) * 1.3
    m = (k > .1) & (True if clip is None else clip)
    out[m, :3], out[m, 3] = FIRE[np.round(np.clip(1.6 + k * power, 0, 9)).astype(int)][m], 255


def dot(out, x, y, col):                                    # iskra 2×2 komórki – 1 komórka ginie w 120 px
    x, y = int(round(x)), int(round(y))
    if 0 <= x < W - 1 and 0 <= y < H - 1:
        out[y:y + 2, x:x + 2] = (*C[col], 255)


def sparks(out, i):
    a = i - HIT
    if not 0 <= a < 4:
        return
    for vx, vy in ((-5.2, -3.6), (5, -4.4), (-6.6, -1.4), (6.4, -1.8), (-2.4, -6.4)):
        dot(out, MX + vx * (2.2 + a * 1.1), MY - 13 + vy * (1.4 + a) + .95 * (a + 1) ** 2, SPARK[a])
    for vx, vy in ((-3.4, -1.5), (3.2, -1.9), (-1.5, -2.6), (5, -.4)):
        dot(out, TX + vx * (2.4 + a), TY - 4 + vy * (a + 1) + .8 * a * a, SPARK[a])


def smoke(out, body, t, boost):
    """Trzy kłęby jeden za drugim; wiek zależy tylko od fazy pętli, więc klatka 0 obu taśm jest ta sama."""
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    for j, off in sorted(enumerate((.04, .37, .7)), key=lambda e: -((t + e[1]) % 1)):
        a = (t + off) % 1
        x, y = TX + 1 + 21 * a ** 1.25, TY + 3 - 15 * a ** .8
        r = (3.4 + 2.8 * a) * (1 + .25 * boost)
        dx, dy = (xx - x) / (r * 1.2), (yy - y) / r
        q = dx * dx + dy * dy + (noise((xx - x) * .42 + 40 + 9 * j, (yy - y) * .42 + 40) - .5) * 1.5 + 1.1 * max(a - .45, 0)
        m = (q < 1) & ~body
        lv = np.clip(np.round((.66 - .3 * dx - .5 * dy - .5 * a) * 5 - .5), 0, 4).astype(int)
        out[m, :3], out[m, 3] = np.array(SMOKE)[lv][m], 255


def face(out, base, pos):
    """Tarcza manometru rysowana wprost w komórkach: czerwone pole, dwie kreski, wskazówka 2 komórki."""
    m = base["p"] == 14
    cy, cx = (c.mean() for c in np.where(m))
    yy, xx = np.mgrid[0:H, 0:W]
    dx, dy = xx - cx, cy - yy
    r, a = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx))
    out[m, :3] = base["img"][m]
    out[m & (a > -35) & (a < 52) & (r > 3), :3] = C["alarm"]
    w = np.radians([150, 118, 88, 52, 12][pos])
    al, cr = dx * np.cos(w) + dy * np.sin(w), np.abs(dx * np.sin(w) - dy * np.cos(w))
    out[m & (((al > -1.4) & (al < 6) & (cr < 1.05)) | (r < 1.7)), :3] = C["void"]
    return m


def tape(raw, kind, base, cloth):
    n, work = N[kind], kind == "work"
    stat = np.zeros((H, W, 4))
    stat[..., :3], stat[..., 3] = base["img"], base["on"] * 255
    body = grow(base["on"])
    stat[body & ~base["on"]] = (*C["void-deep"], 255)
    frames, covers = [], []
    for i in range(n):
        out, t, w, q = stat.copy(), i / n, TAU * i / n, HEAT[kind][i]
        m, lvl = fire(base, t, q)
        out[m, :3] = FIRE[lvl][m]
        cov = m | face(out, base, NEEDLE[kind][i])
        hoop = base["p"] == 24                              # czerwona obręcz komina żarzy się przy buchnięciu
        hot = max(q - .8, 0) / .6
        if work:
            out[hoop, :3] = (out[..., :3] * (1 - .8 * hot) + mix("alarm", "gold", .4) * .8 * hot * np.clip(.62 + .5 * out[..., :1] / 172, 0, 1.12))[hoop]
            cov = cov | hoop
        pd = shade(raw, "p0" if i == 0 else f"{kind[0]}{i}")
        k = pd["p"] == 17
        ky, kx = (c.mean() for c in np.where(k))            # wsad = żar: złoty środek, czerwony brzeg (nie krew)
        gy, gx = np.mgrid[0:H, 0:W]
        e = np.hypot((gx - kx) / 10, (gy - ky) / 4.2) + .5 * (noise((gx - kx) * .35 + 20, (gy - ky) * .5 + 20) - .5)
        pd["img"][k] = FIRE[np.clip(np.round(7.6 + 1.9 * q - 4.4 * e), 3, 9).astype(int)][k]
        cov |= over(out, base["depth"], pd)
        ys = np.where(cloth["on"].any(1))[0]
        rows = np.zeros(H, int)
        for y in range(ys[0], ys[-1] + 1):
            d = (y - ys[0]) / (ys[-1] - ys[0])
            rows[y] = round((2.4 if work else 1.6) * d * (np.sin(w - 2.4 * d) - np.sin(-2.4 * d)))
        cov |= over(out, base["depth"], cloth, rows)
        pre = out.copy()
        smoke(out, body, t, np.sin(np.pi * t) if work else 0)
        if work:
            up = {HIT - 1: (7, 6), HIT: (10, 17), HIT + 1: (8, 13), HIT + 2: (5, 6)}.get(i)
            if up:                                          # język ognia z komina
                flame(out, TX, TY + 1, up[0], up[1], 3, i, 7.5, ~(body & (np.arange(H)[:, None] > TY + 3)))
            up = {HIT - 1: (9, 14, 1), HIT: (19, 30, 6), HIT + 1: (15, 27, 3)}.get(i)
            if up:                                          # buchnięcie z paleniska
                flame(out, MX, MY - (3 if i == HIT + 1 else 0), *up, i, 8. if i == HIT else 6.4)
            sparks(out, i)
        covers.append(cov | (np.abs(out - pre).max(-1) > 0))
        out[out[..., 3] == 0] = 0
        frames.append(out.round())
    a = np.stack(frames)
    chg = (np.abs(a - a[:1]).max(-1) > 0).any(0)
    bad = sum(int(((np.abs(a[i] - a[j]).max(-1) > 0) & ~covers[i] & ~covers[j]).sum()) for i in range(n) for j in range(i))
    on = a[..., 3] > 0
    print(kind, "| zmienne komórki:", int(chg.sum()), "| niezgodne komórki nieruchome:", bad, "| różnice kolejnych klatek:", [int((np.abs(a[i] - a[(i + 1) % n]).max(-1) > 0).sum()) for i in range(n)],
          "| styk z brzegiem (g,d,l,p):", *(bool(e.any()) for e in (on[:, 0], on[:, -1], on[:, :, 0], on[:, :, -1])), "| ostatni wiersz bryły:", int(np.where(on[0].any(1))[0].max()))
    return a, chg


big = lambda f: Image.fromarray(f.astype(np.uint8)).resize((W * PX, H * PX), Image.NEAREST)


def preview(tapes, d):
    BG = (0x1b, 0x1a, 0x1d, 255)
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA")
    floor = shot.crop((60, 580, 440, 820))
    tile = lambda w, h: (lambda o: [o.paste(floor.transpose(Image.FLIP_LEFT_RIGHT) if (x // 380) % 2 else floor, (x, y)) for x in range(0, w, 380) for y in range(0, h, 240)] and o)(Image.new("RGBA", (w, h)))
    v1 = [Image.open(OUT / f"trap_cleansing_furnace{s}.png").convert("RGBA") for s in ("", "_work")]
    v2 = [big(tapes["idle"][0][0]), big(tapes["work"][0][HIT])]
    o = Image.new("RGBA", (1920, 1150), BG)
    top = tile(1000, 250)
    sm = tile(500, 125)
    for i, im in enumerate((v1[0], v2[0], v1[1], v2[1])):   # v1, v2 spoczynek; v1, v2 praca
        top.alpha_composite(im, (5 + 250 * i, 5)); sm.alpha_composite(im.resize((120, 120), Image.NEAREST), (2 + 125 * i, 2))
    o.paste(top, (0, 0)); o.paste(sm, (1010, 0)); o.paste(sm.resize((1500, 375), Image.NEAREST), (0, 260))
    for r, kind in enumerate(("idle", "work")):
        a, chg = tapes[kind]
        for i, f in enumerate(a):
            im = big(f)
            o.alpha_composite(im, (240 * i, 650 + 250 * r))
        dim = Image.eval(big(a[0]).convert("L"), lambda v: v // 3).convert("RGBA")
        dim.paste((255, 60, 60, 255), (0, 0), Image.fromarray((chg * 255).astype(np.uint8)).resize((240, 240), Image.NEAREST))
        if r == 0:
            o.alpha_composite(dim, (240 * 6, 650))
        else:
            o.alpha_composite(dim, (240 * 7, 650))
    o.save(d / "podglad.png")
    seq = []
    fl = tile(780, 260)
    for i in range(24):
        c = fl.copy()
        fr = [big(tapes[k][0][i % N[k]]) for k in ("idle", "work")]
        c.alpha_composite(fr[0], (5, 10)); c.alpha_composite(fr[1], (255, 10))
        for j in (0, 1):
            c.alpha_composite(fr[j].resize((120, 120), Image.NEAREST), (510 + 130 * j, 100))
        seq.append(c.convert("RGB").quantize(96, dither=Image.NONE))
    seq[0].save(d / "podglad.gif", save_all=True, append_images=seq[1:], duration=110, loop=0)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    base, cloth = shade(raw, "base"), shade(raw, "cloth")
    tapes = {k: tape(raw, k, base, cloth) for k in N}
    print("klatka 0 pracy = klatka 0 spoczynku, różnych komórek:", int((np.abs(tapes["idle"][0][0] - tapes["work"][0][0]).max(-1) > 0).sum()))
    for k, (a, _) in tapes.items():
        s = Image.new("RGBA", (W * PX * len(a), H * PX))
        for i, f in enumerate(a):
            s.paste(big(f), (i * W * PX, 0))
        s.save(OUT / f"{NAME}_{k}.png", optimize=True)
    big(tapes["idle"][0][0]).save(OUT / f"{NAME}.png", optimize=True)
    if len(sys.argv) > 2:
        preview(tapes, Path(sys.argv[2]))
