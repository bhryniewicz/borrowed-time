#!/usr/bin/env python3
"""python3 pack.py <surowe> <assets/sprites/v3/roj> [katalog podglądu] – rendery faz → taśmy idle (6) i work (8), klatka 240×240."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, NAME = 120, 6, "trap_v2_sacred_light"
HIT = 5


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


RAMP = {1: [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark")],
        2: [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"]],
        3: [C["void-deep"], mix("void", "gold-dark", .22), mix("void", "gold-dark", .5), mix("void", "gold-dark", .68), mix("void", "gold-dark", .86), C["gold-dark"], mix("gold-dark", "gold", .6)],
        4: [C["void-deep"], mix("void", "scab-deep"), C["scab-dark"], mix("scab-dark", "flesh-dark", .25), mix("scab-dark", "flesh-dark", .5), mix("scab-dark", "flesh-dark", .8), C["flesh-dark"]],
        8: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], mix("scab", "blood", .45), C["blood"], C["blood"]],
        14: [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], mix("blood", "alarm", .25), mix("blood", "alarm", .7)],
        13: [C["void-deep"]] * 3 + [C["void"]] * 2 + [C["void-2"]] * 2}
HEAT = [C["scab-dark"], C["scab"], C["blood"], mix("blood", "alarm"), C["alarm"], C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .7)]
GLASS = [C["void"], C["wall-seam"], C["panel"], C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]
L = np.array([-.55, .66, .52]) / np.linalg.norm([-.55, .66, .52])
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, name):
    a, nr, ps = (np.asarray(Image.open(raw / f"{name}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "pos"))
    m, part, z, n = np.zeros((N, N), int), np.zeros((N, N), int), np.full((N, N), -300.), np.zeros((N, N, 3))
    key = np.where(a[..., 3] > 128, a[..., 0] * 256 + a[..., 1], 0).astype(int)
    d = (ps[..., 0] + ps[..., 1] / 255) / 255 * 200 - 300
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            v, c = np.unique(key[s], return_counts=True)
            c = c * np.where(np.isin(v // 256, [3, 9, 1]), 1.25, 1.)     # cienkie okucia nie giną
            k = v[c.argmax()]
            if k:
                q = key[s] == k
                m[y, x], part[y, x], z[y, x] = k // 256, k % 256, d[s][q].mean()
                n[y, x] = nr[s][q][:, :3].mean(0) / 127.5 - 1
    return m, part, z, n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)


def shadow(z, on):
    """Cień od słońca z lewej-góry i zagłębienia, liczone po głębokości."""
    sh, ao = np.zeros((N, N)), np.zeros((N, N))
    for i in range(1, 15):
        q = shift(z, round(i * .8), i, -300.)
        sh = np.maximum(sh, ((q > z + i * .75 + 1.2) & (q < z + i * .75 + 16)) * (1 - i / 22))
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            ao += np.clip(shift(z, dx, dy, -300.) - z - 2, 0, 7) / 7
    return sh * on, ao / 81 * on


def light(pos, z, n, p, r):
    v = np.stack([p[0] - pos[1] - .5, pos[0] + .5 - p[1], p[2] - z], 2)
    dist = np.linalg.norm(v, axis=2)
    return np.clip((n * v).sum(2) / np.maximum(dist, .1) * .8 + .2, 0, 1) * np.clip(1 - dist / r, 0, 1) ** 1.4


def warp_cloth(c, f, frames):
    """Proporzec: wiersze przesuwane o całe komórki, fala biegnie w dół; klatka 0 = poza spoczynku."""
    m, part, z, n = (v.copy() for v in c)
    fold = np.zeros((N, N))
    ys, xs = np.nonzero(np.isin(m, [8, 9]))
    top, src = ys.min(), [v.copy() for v in (m, part, z, n)]
    for v, e in zip((m, part, z, n), (0, 0, -300., 0.)):
        v[ys, xs] = e
    for y, x in zip(ys, xs):
        d = (y - top) / 27
        w = np.sin(2 * np.pi * f / frames - d * 3.4) - np.sin(-d * 3.4)
        nx = x + round(d ** 1.3 * 1.15 * w)
        if m[y, nx] == 0:
            for v, q in zip((m, part, z, n), src):
                v[y, nx] = q[y, x]
            fold[y, nx] = .10 * (np.sin(2 * np.pi * f / frames - d * 3.4 + (x - xs.min()) * .5) - np.sin(-d * 3.4 + (x - xs.min()) * .5))
    return m, part, z, n, fold


def fields(c):
    sh, ao = shadow(c[2], c[0] > 0)
    rim = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (0, 1)):
        rim |= (c[0] > 0) & (shift(c[2], dx, dy, -300.) < c[2] - 2.5)
    return [c[2], c[3], sh, ao, rim]


def arc(rnd, a, b, jag):
    """Łamana wyładowania od a do b (komórki)."""
    a, b = np.array(a, float), np.array(b, float)
    nrm = np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a)
    k = 5
    return [a + (b - a) * i / k + nrm * rnd.uniform(-jag, jag) * (0 < i < k) for i in range(k + 1)]


def paint(raw, name, f, frames, st, fx):
    """st = (rest0, pola rest0, scena bez części ruchomych, jej pola) – z nich bierze się każdy nieruchomy piksel."""
    pts = json.loads((raw / "pts.json").read_text())
    ids = pts.pop("ids")
    k = {q: np.array(v) for q, v in pts.items()}
    rest, rest_f, bare, bare_f = st
    c = cells(raw, name)
    m, part, z, n = c
    own = fields(c)
    dyn = np.isin(part, ids["dyn"])
    a0, a1 = ~dyn & (part == rest[1]) & (part > 0), ~dyn & (part == bare[1]) & (part > 0)
    for i in range(5):
        for q, src in ((a1, bare_f[i]), (a0, rest_f[i])):
            own[i][q] = src[q]
    z, n, sh, ao, rim = own
    m, part, z, n, fold = warp_cloth((m, part, z, n), f, frames)
    on = m > 0
    pos = np.mgrid[0:N, 0:N].astype(float)
    y, x = pos
    rnd = np.random.default_rng(7)
    grit = rnd.random((N, N))
    patch = np.asarray(Image.fromarray(rnd.random((30, 40)).astype(np.float32)).resize((N, N), Image.BILINEAR))
    dith = BAY[y.astype(int) % 4, x.astype(int) % 4] - .5
    lum = np.clip(n @ L, 0, 1) * (1 - .62 * sh) * .78 + .16 + n[..., 1] * .05 - ao * .5
    lum += (patch - .5) * .16 + (grit > .95) * .07 - (grit < .05) * .09
    lum += fold - np.clip((y - 96) / 24, 0, 1) * .10
    img = np.zeros((N, N, 3))
    w = fx["white"]
    white = light(pos, z, n, k["core"], 24 + 22 * w) * (.45 + .55 * w)
    white += (light(pos, z, n, k["nose"], 30) * .5 + light(pos, z, n, k["tube"], 22) * .6 + light(pos, z, n, k["ring"], 20) * .3) * w
    for i, r in RAMP.items():
        v = np.clip((lum + white * .35) * 6.4 + dith * .5, 0, 6).round().astype(int)
        img = np.where((m == i)[..., None], np.array(r)[v], img)
    # żar szkła osobno dla każdej części: czasza → soczewka 1 → soczewka 2 → wylot
    G = np.zeros((N, N))
    G[np.isin(m, [5, 7])] = fx["mirror"]
    for p, lv in ((ids["glass"], "glass"), (ids["nozzle"], "nozzle")):
        G[part == p] = fx[lv]
    G[m == 12] = fx["tube"]
    glyph = part.astype(float)                                              # odbicie jedzie z lustrem, pętla się domyka
    crown = dyn & (m == 5)
    glyph[crown] += 2 * fx["phase"]
    glyph[crown & (part == ids["extra"] + 1)] += ids["crown0"] - 1 - ids["extra"]
    diag = (x * .8 + y * .6)
    refl = np.where(np.sin(diag * .42 + glyph * 1.7) > .72, .22, 0) + np.where(np.sin(diag * .42 + glyph * 1.7 - .9) > .93, .12, 0)
    dc = np.hypot(x - k["core"][0], (y - k["core"][1]))
    base = .22 + np.clip(n @ L, 0, 1) * .34 + refl - sh * .15 - ao * .3
    base = base * (1 - .3 * G) + G * np.clip(1.15 - dc / 34, 0, 1) * .75
    gl = {5: base + (1 - G) * np.clip(1 - dc / 15, 0, 1) * .32, 6: base * .9 + .02 + .32 * G,
          7: .72 + .28 * G + np.clip(n @ L, 0, 1) * .15}
    for i, v in gl.items():
        q = np.clip(v * 7 + dith * .6, 0, 7).round().astype(int)
        img = np.where((m == i)[..., None], np.array(GLASS)[q], img)
    # szkło bębna: jeden pewny blik wzdłuż górnej krawędzi zamiast siatki prętów
    top = (m == 6) & (n[..., 1] > .62)
    img[top] = C["bone"] if fx["glass"] > .4 else C["bone-shade"]
    # rura żaru: jasny rdzeń, ciemniejsze boki, poziom rośnie z ładunkiem
    d = np.abs(x + .5 - k["tube"][0]) / 6
    up = np.clip((k["tube"][1] + 8 - y) / 16, 0, 1)                          # żar siedzi na dnie, z ładunkiem podchodzi do góry
    lick = np.sin(x * 1.3 + 2) * .06 + (patch - .5) * .25
    v = np.clip((.62 + .28 * (1 - d) - .30 * d ** 3 - (up + lick) * (.62 - .5 * fx["tube"]) + .18 * fx["tube"]) * 7 + dith * .6, 0, 7).round().astype(int)
    img = np.where((m == 12)[..., None], np.array(HEAT)[v], img)
    img[(m == 12) & (np.abs(x + .5 - k["tube"][0] + 3.5) < .6)] = mix("blood", "bone", .45)
    img[m == 9] = C["bone-shade"]
    img[m == 15] = C["bone"]
    img[m == 11] = C["bone"]
    img[(m == 11) & (sh + ao > .25)] = C["bone-shade"]
    img[m == 10] = C["alarm"]
    near = light(pos, z, n, k["tube"], 22)[..., None] * (.30 + .3 * fx["tube"]) * np.isin(m, [1, 2])[..., None]
    img = img * (1 - near) + C["blood"] * near
    # kreska wewnętrzna na dalszej z dwóch części, blik krawędzi od światła
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, -300.)
        ln |= on & (q > 0) & (q != part) & (zq > z + 1.6)
    lit = rim & ~ln & (sh < .3) & np.isin(m, [1, 2, 3])
    img[lit & (m != 3)] = (C["ash-light"] * .75 + C["flesh-dark"] * .25)
    img[lit & (m == 3)] = mix("gold-dark", "gold", .45)
    img[lit & (m == 3) & (lum > .74)] = C["gold"]
    dark = ln & ~((np.isin(m, [5, 6])) & (G > .55) & (dc < 13))
    img[dark] = img[dark] * .25 + C["void-deep"] * .75
    alpha = on * 1.
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    ring &= ~on
    img[ring], alpha[ring] = C["void-deep"], 1
    solid, fxm = alpha > 0, np.zeros((N, N), bool)
    a, b = k["nose"][:2], k["far"][:2]
    if fx["beam"]:
        end, wide = fx["beam"]
        u = (b - a) / np.linalg.norm(b - a)
        t = (x + .5 - a[0]) * u[0] + (y + .5 - a[1]) * u[1]
        o = np.abs((x + .5 - a[0]) * -u[1] + (y + .5 - a[1]) * u[0])
        fade = np.clip(1 - t / end, 0, 1)
        for wd, col, al in ((7.2, "volt-dark", .5), (5.2, "volt", .8), (3.2, "bone", 1.)):
            beam = (t > -1) & (o < wd * wide - t * .02) & (fade + dith * .45 > .16)
            over = beam & ((~on) | (m == 7) & (t > -1))
            aa = np.ceil(al * np.clip(fade * 1.7, 0, 1) * 6) / 6
            na = alpha + aa * (1 - alpha)
            cc = (C[col] * aa[..., None] + img * (alpha * (1 - aa))[..., None]) / np.maximum(na, 1e-6)[..., None]
            img[over], alpha[over] = cc[over], na[over]
    if fx["halo"]:                                                           # poświata wylotu
        halo = np.clip(1 - np.hypot(x - a[0], y - a[1]) / fx["halo"], 0, 1)
        g = (np.ceil(np.clip(halo + dith * .18, 0, 1) * 5) / 5) * .42 * (alpha < .05) * (halo > .05)
        img[g > 0], alpha = C["volt"], np.maximum(alpha, g)
    for ang, ln_ in fx["star"]:                                              # promienie błysku
        for q in np.arange(0, ln_, .5):
            xx, yy = int(a[0] + np.cos(ang) * q), int(a[1] - np.sin(ang) * q)
            if 0 <= xx < N and 0 <= yy < N:
                img[yy, xx], alpha[yy, xx] = C["bone"] if q < ln_ * .6 else C["volt"], 1
                fxm[yy, xx] = True
                if q < ln_ * .45 and xx + 1 < N:
                    img[yy, xx + 1], alpha[yy, xx + 1], fxm[yy, xx + 1] = C["bone"], 1, True
    wire = np.zeros((N, N), bool)                                            # wyładowania: rdzeń bone, otulina volt, poświata volt-dark
    for pth in fx["arcs"]:
        for (x0, y0), (x1, y1) in zip(pth, pth[1:]):
            for q in np.linspace(0, 1, 24):
                xx, yy = round(x0 + (x1 - x0) * q), round(y0 + (y1 - y0) * q)
                if 0 <= xx < N and 0 <= yy < N:
                    wire[yy, xx] = True
    grow = lambda q: q | shift(q, 1, 0, False) | shift(q, -1, 0, False) | shift(q, 0, 1, False) | shift(q, 0, -1, False)
    sheath = grow(wire); glow = grow(sheath)
    g = glow & ~sheath
    img[g] = np.where((alpha[g] > 0)[:, None], img[g] * .45 + C["volt-dark"] * .55, C["volt-dark"]); alpha[g] = np.maximum(alpha[g], .5)
    img[sheath], alpha[sheath] = C["volt"], 1
    img[wire] = C["bone"]
    fxm |= glow
    rgba = np.dstack([img, alpha * 255]).round().clip(0, 255).astype(np.uint8)
    # gdzie zmiana jest dozwolona: części ruchome, proporzec, szkło, okienko żaru i jego odblask, efekty
    may = dyn | np.isin(m, [5, 6, 7, 8, 9, 12]) | (near[..., 0] > 0) | (~solid) | ring | fxm
    return rgba, may, dyn


BASE = dict(white=0, mirror=.12, glass=.12, nozzle=.25, tube=.15, phase=0, beam=None, halo=0, star=(), arcs=())


def bump(f, peak, amp, frames=6):
    d = min((f - peak) % frames, (peak - f) % frames)
    return amp * (1 if d == 0 else .5 if d == 1 else 0) * (f != 0)


def link(rnd, k, side, jag=3.2):
    """Łuk z pierścienia Tesli: 1 = do kuli iskiernika, 0 = po zwojach, -1 = w lewo, w stronę manometru."""
    r = k["ring"]
    a, b = {1: ((r[0] + 14, r[1]), (k["ball"][0] - 2, k["ball"][1])), 0: ((r[0] - 6 + 12 * rnd.random(), r[1] + 4), (r[0] - 8 + 16 * rnd.random(), r[1] + 24)),
            -1: ((r[0] - 14, r[1]), (r[0] - 21, r[1] + 5 + 3 * rnd.random()))}[side]
    return arc(rnd, a, b, jag)


def idle_fx(f, k):
    rnd = np.random.default_rng(90 + f)
    return BASE | dict(phase=f / 6, mirror=.12 + bump(f, 1, .25), glass=.12 + bump(f, 2, .3), nozzle=.25 + bump(f, 3, .5),
                       tube=.15 + .3 * (.5 - .5 * np.cos(2 * np.pi * f / 6)), arcs=[link(rnd, k, 1, 2.2)] if f in (3, 4) else [])


def work_fx(f, k):
    """0 = spoczynek, 1–4 ładowanie, 5 strzał, 6–7 wygaszanie."""
    if f == 0:
        return BASE | dict(phase=0)
    rnd = np.random.default_rng(40 + f)
    arcs = [link(rnd, k, q) for q in [(), (1,), (1, 0), (1, 0, -1), (1, 0, -1), (1, 0), (), ()][f]]
    return BASE | dict(
        phase=(f / 4) % 1, arcs=arcs, white=[0, 0, 0, 0, 0, 1, .4, 0][f],
        tube=[0, .35, .6, .85, 1, .5, .3, .2][f], mirror=[0, .4, .8, 1, 1, 1, .6, .3][f],
        glass=[0, .15, .45, .8, 1, 1, .6, .3][f], nozzle=[0, .2, .3, .55, .85, 1, .8, .4][f],
        beam=[None, None, None, None, None, (44, 1.45), (38, .85), None][f], halo=[0, 0, 0, 0, 6, 19, 10, 0][f],
        star=())


def strip(frames):
    o = Image.new("RGBA", (N * 2 * len(frames), N * 2))
    for i, q in enumerate(frames):
        o.paste(Image.fromarray(q).resize((N * 2, N * 2), Image.NEAREST), (i * N * 2, 0))
    return o


def check(name, res, flash=()):
    """Klatki `flash` (światło błysku na metalu) liczone osobno. Każdy piksel zmieniony między klatkami musi leżeć w masce dozwolonej (± kontur 1 komórka)."""
    fr = np.array([r[0] for r in res]).astype(int)
    fr[fr[..., 3] == 0] = 0
    diff = (np.abs(fr - fr[:1]).max(3) > 0).any(0)
    may = np.any([r[1] for r in res], 0)
    wide = may.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        wide |= shift(may, dx, dy, False)
    still = [i for i in range(len(fr)) if i not in flash]
    bad = diff & ~wide
    calm = (np.abs(fr[still] - fr[:1]).max(3) > 0).any(0) & ~wide
    print(name, "zmienne komórki", int(diff.sum()), "| poza maską ruchu", int(calm.sum()), "| metal oświetlony błyskiem", int(bad.sum()))
    return diff, bad


def preview(sets, masks, out):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    fl = floor.crop((150, 740, 400, 990))
    v1 = [Image.open(ROOT / f"assets/sprites/v3/roj/anim_trap_sacred_light_{q}.png").convert("RGBA") for q in ("idle", "work_volt")]
    old = [[im.crop((i * 240, 0, i * 240 + 240, 240)) for i in range(im.width // 240)] for im in v1]
    ims = [[Image.fromarray(r[0]).resize((240, 240), Image.NEAREST) for r in s] for s in sets]
    W = Image.new("RGB", (8 * 244, 250 + 370 + 488 + 8), "#1b1a1d")
    pairs = [old[0][0], ims[0][0], old[1][HIT], ims[1][HIT]]
    for i, im in enumerate(pairs):                                           # 240 px, 120 px 1:1 i 120 px ×3
        bg = fl.crop((0, 0, 240, 240)); bg.paste(im, (0, 0), im); W.paste(bg, (i * 244, 0))
        bg = fl.crop((60, 60, 180, 180)); sm = im.resize((120, 120), Image.NEAREST); bg.paste(sm, (0, 0), sm)
        W.paste(bg, (980 + i * 124, 0)); W.paste(bg.resize((360, 360), Image.NEAREST), (i * 364, 250))
    for j, (s, (diff, bad)) in enumerate(zip(ims, masks)):
        g = np.asarray(s[0].convert("L").resize((N, N), Image.NEAREST)).astype(float)[..., None] * np.ones(3) * .6
        g[diff], g[bad] = C["gold"], (0, 255, 255)
        W.paste(Image.fromarray(g.astype(np.uint8)), (980 + j * 124, 125))
        for i, im in enumerate(s):
            if i % 2:
                W.paste(fl.crop((0, 0, 240, 240)), (i * 244, 620 + j * 244))
            W.paste(im, (i * 244, 620 + j * 244), im)
    W.save(out / "podglad.png")
    gif = []
    for t in range(24):                                                      # góra v2 ×1, dół 120 px: v1 | v2
        W = Image.new("RGB", (488, 364), "#1b1a1d")
        for j in range(2):
            fr = ims[j][(t // 2 if j == 0 else t) % len(ims[j])]
            W.paste(fl.crop((0, 0, 240, 240)), (j * 248, 0)); W.paste(fr, (j * 248, 0), fr)
            for i, q in enumerate((old[j], ims[j])):
                fr = q[(t // 2 if j == 0 else t) % len(q)].resize((120, 120), Image.NEAREST)
                W.paste(fl.crop((0, 0, 120, 120)), (j * 248 + i * 122, 244)); W.paste(fr, (j * 248 + i * 122, 244), fr)
        gif.append(W.resize((976, 728), Image.NEAREST).quantize(128, dither=Image.Dither.NONE))
    gif[0].save(out / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    rest, bare = cells(raw, "idle0"), cells(raw, "static")
    st = (rest, fields(rest), bare, fields(bare))
    K = {a: v for a, v in json.loads((raw / "pts.json").read_text()).items() if a != "ids"}
    idle = [paint(raw, f"idle{f}", f, 6, st, idle_fx(f, K)) for f in range(6)]
    work = [paint(raw, f"work{f}", f, 8, st, work_fx(f, K)) for f in range(8)]
    print("praca[0] = spoczynek[0], różnych komórek:", int((idle[0][0] != work[0][0]).any(2).sum()))
    ys, xs = np.nonzero(idle[0][0][..., 3])
    print("bryła x", xs.min() * 2, xs.max() * 2 + 1, "y", ys.min() * 2, ys.max() * 2 + 1, "| wylot (px)", [round(q * 2) for q in K["nose"][:2]])
    for s in (idle, work):                                                   # komórki poza częściami ruchomymi zawsze z klatki 0 (poza błyskiem)
        may = np.any([r[1] for r in s], 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            may = may | shift(np.any([r[1] for r in s], 0), dx, dy, False)
        for i, r in enumerate(s):
            if s is idle or i not in (HIT, HIT + 1):
                r[0][~may] = idle[0][0][~may]
    masks = [check("idle", idle), check("work", work, (HIT, HIT + 1))]
    strip([idle[0][0]]).save(out / f"{NAME}.png", optimize=True)
    for nm, s in (("idle", idle), ("work", work)):
        im = strip([r[0] for r in s]); im.save(out / f"{NAME}_{nm}.png", optimize=True); print(nm, im.size)
    if len(sys.argv) > 3:
        preview((idle, work), masks, Path(sys.argv[3]))
