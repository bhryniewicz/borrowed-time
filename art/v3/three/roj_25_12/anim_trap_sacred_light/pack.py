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
N, S, NAME = 120, 6, "anim_trap_sacred_light"
HIT = 5


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


RAMP = {1: [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark")],
        2: [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"]],
        3: [C["void-deep"], mix("void", "gold-dark", .22), mix("void", "gold-dark", .5), mix("void", "gold-dark", .68), mix("void", "gold-dark", .86), C["gold-dark"], mix("gold-dark", "gold", .6)],
        4: [C["void-deep"], mix("void", "scab-deep"), C["scab-dark"], mix("scab-dark", "flesh-dark", .25), mix("scab-dark", "flesh-dark", .5), mix("scab-dark", "flesh-dark", .8), C["flesh-dark"]],
        8: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], C["scab"]],
        13: [C["void-deep"]] * 3 + [C["void"]] * 2 + [C["void-2"]] * 2}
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
    for p, lv in ((ids["lens"][0], "lens1"), (ids["lens"][1], "lens2"), (ids["nozzle"], "nozzle")):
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
          12: base * .7 + .05 + .40 * G + np.where(np.abs(x - k["tube"][0]) < 1.6, .25, 0),
          7: .72 + .28 * G + np.clip(n @ L, 0, 1) * .15}
    for i, v in gl.items():
        q = np.clip(v * 7 + dith * .6, 0, 7).round().astype(int)
        img = np.where((m == i)[..., None], np.array(GLASS)[q], img)
    for q, rad in (("lens1", 9.5), ("lens2", 5.)):                     # sierp odbicia: soczewka ma być szkłem
        ax, ay = x + .5 - k[q][0], y + .5 - k[q][1]
        d1, d2 = np.hypot(ax / .8, ay), np.hypot((ax - 2) / .8, ay - 2)
        near, hotg = (m == 6) & (abs(z - k[q][2]) < 9), fx[q] > .55
        img[near & (d1 < rad) & (d2 > rad - .8) & (ax + ay < 1)] = C["bone"] if hotg else C["bone-shade"]
        img[near & (d1 > rad - 3.5) & (d1 < rad - 1) & (ax + ay > rad * .8)] = C["bone"] if hotg else C["flesh-dark"]
    img[m == 9] = mix("scab", "flesh-dark", .55)
    img[m == 11] = C["bone-shade"]
    img[(m == 11) & (sh + ao > .25)] = C["flesh"]
    hot = np.hypot(x - k["red"][0], y - k["red"][1])
    img[m == 10] = C["blood"]
    img[(m == 10) & (hot < 1.6 + fx["ember"])] = C["alarm"]
    near = light(pos, z, n, k["red"], 9)[..., None] * (.5 + .18 * fx["ember"]) * np.isin(m, [1, 2])[..., None]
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
    dark = ln & ~((np.isin(m, [5, 6, 7])) & (G > .55) & (dc < 13))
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
        for wd, col, al in ((6.4, "flesh", .30), (4.4, "bone-shade", .62), (2.4, "bone", 1.)):
            beam = (t > -1) & (o < wd * wide - t * .02) & (fade + dith * .45 > .16)
            over = beam & ((~on) | (m == 7) & (t > -1))
            aa = np.ceil(al * np.clip(fade * 1.7, 0, 1) * 6) / 6
            na = alpha + aa * (1 - alpha)
            cc = (C[col] * aa[..., None] + img * (alpha * (1 - aa))[..., None]) / np.maximum(na, 1e-6)[..., None]
            img[over], alpha[over] = cc[over], na[over]
    if fx["halo"]:                                                           # poświata wylotu
        halo = np.clip(1 - np.hypot(x - a[0], y - a[1]) / fx["halo"], 0, 1)
        g = (np.ceil(np.clip(halo + dith * .18, 0, 1) * 5) / 5) * .42 * (alpha < .05) * (halo > .05)
        img[g > 0], alpha = C["bone-shade"], np.maximum(alpha, g)
    for ang, ln_ in fx["star"]:                                              # promienie błysku
        for q in np.arange(0, ln_, .5):
            xx, yy = int(a[0] + np.cos(ang) * q), int(a[1] - np.sin(ang) * q)
            if 0 <= xx < N and 0 <= yy < N:
                img[yy, xx], alpha[yy, xx] = C["bone"] if q < ln_ * .6 else C["bone-shade"], 1
                fxm[yy, xx] = True
                if q < ln_ * .45 and xx + 1 < N:
                    img[yy, xx + 1], alpha[yy, xx + 1], fxm[yy, xx + 1] = C["bone"], 1, True
    for pth in fx["arcs"]:                                                   # wyładowania na cewce
        for (x0, y0), (x1, y1) in zip(pth, pth[1:]):
            for q in np.linspace(0, 1, 24):
                xx, yy = round(x0 + (x1 - x0) * q), round(y0 + (y1 - y0) * q)
                if 0 <= xx < N and 0 <= yy < N:
                    img[yy, xx], alpha[yy, xx], fxm[yy, xx] = C["bone"], 1, True
    rgba = np.dstack([img, alpha * 255]).round().clip(0, 255).astype(np.uint8)
    # gdzie zmiana jest dozwolona: części ruchome, proporzec, szkło, okienko żaru i jego odblask, efekty
    may = dyn | np.isin(m, [5, 6, 7, 8, 9, 10, 12]) | (near[..., 0] > 0) | (~solid) | ring | fxm
    return rgba, may, dyn


BASE = dict(white=0, mirror=0, lens1=0, lens2=0, nozzle=0, tube=0, ember=0, phase=0, beam=None, halo=0, star=(), arcs=())


def bump(f, peak, amp, frames=6):
    d = min((f - peak) % frames, (peak - f) % frames)
    return amp * (1 if d == 0 else .5 if d == 1 else 0) * (f != 0)


def idle_fx(f):
    return BASE | dict(phase=f / 6, ember=.5 - .5 * np.cos(2 * np.pi * f / 6), mirror=bump(f, 1, .3), lens1=bump(f, 2, .4),
                       lens2=bump(f, 3, .45), nozzle=bump(f, 4, .7), tube=bump(f, 3, .25))


def work_fx(f, k):
    rnd = np.random.default_rng(40 + f)
    r = k["ring"]
    arcs = []
    if f <= 5:
        for sx in ((-1, 1) if f else (-1,)):
            p = (r[0] + sx * 13, r[1] + rnd.uniform(-1, 2))
            arcs.append(arc(rnd, p, (r[0] + sx * rnd.uniform(17, 22), r[1] + rnd.uniform(9, 17) * rnd.choice([-.35, 1])), 2.6))
        if f >= 2:
            arcs.append(arc(rnd, (r[0] - 9 + 4 * (f % 3), r[1] + 4), (r[0] - 8 + 7 * ((f + 1) % 3), r[1] + 22), 2.8))
        if f in (3, 4, 5):
            arcs.append(arc(rnd, (r[0] + 14, r[1]), (k["ball"][0], k["ball"][1] - 1), 3.))
    return BASE | dict(
        phase=(f * 3 / 8) % 1, arcs=arcs, white=[.3, .3, .3, .3, .3, 1, .65, .3][f],
        tube=[.25, .45, .7, .9, 1, .5, .2, .1][f], mirror=[.35, .7, 1, 1, 1, 1, .8, .5][f],
        lens1=[.2, .15, .4, 1, 1, 1, .8, .5][f], lens2=[.25, .1, .1, .4, 1, 1, .8, .5][f],
        nozzle=[.3, 0, 0, .1, .7, 1, 1, .6][f], ember=[0, .3, .6, .8, 1, 1, .6, .3][f],
        beam=[None, None, None, None, None, (46, 1.5), (40, .95), (24, .4)][f], halo=[0, 0, 0, 0, 5, 18, 11, 6][f],
        star=((1.815, 13), (-1.327, 13)) if f == HIT else ())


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
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB").crop((520, 640, 760, 880))
    ims = [[Image.fromarray(r[0]).resize((240, 240), Image.NEAREST) for r in s] for s in sets]
    W = Image.new("RGB", (8 * 244, 244 * 2 + 250 + 400), "#1b1a1d")
    for j, s in enumerate(ims):
        for i, im in enumerate(s):
            if i % 2:
                W.paste(floor, (i * 244, j * 244))
            W.paste(im, (i * 244, j * 244), im)
    for j, (s, (diff, bad)) in enumerate(zip(ims, masks)):
        g = np.asarray(s[0].convert("L").resize((N, N), Image.NEAREST)).astype(float)[..., None] * np.ones(3) * .6
        g[diff], g[bad] = C["gold"], (0, 255, 255)
        W.paste(Image.fromarray(g.astype(np.uint8)).resize((240, 240), Image.NEAREST), (j * 244, 494))
    for i, im in enumerate((ims[0][0], ims[1][3], ims[1][HIT])):            # 50 %: Nearest | Lanczos, 1:1 i ×3
        for j, q in enumerate((Image.NEAREST, Image.LANCZOS)):
            bg = floor.crop((0, 0, 124, 124)); sm = im.resize((120, 120), q); bg.paste(sm, (2, 2), sm)
            W.paste(bg, (500 + (i * 2 + j) * 128, 494))
            if i != 1:
                W.paste(bg.resize((372, 372), Image.NEAREST), ((i // 2 * 2 + j) * 380, 744))
    W.save(out / "podglad.png")
    gif = []
    for t in range(24):
        W = Image.new("RGB", (488, 240), "#1b1a1d")
        for j, s in enumerate(ims):
            W.paste(floor, (j * 248, 0)); im = s[t % len(s)]; W.paste(im, (j * 248, 0), im)
        gif.append(W.resize((976, 480), Image.NEAREST).quantize(128, dither=Image.Dither.NONE))
    gif[0].save(out / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    rest, bare = cells(raw, "idle0"), cells(raw, "static")
    st = (rest, fields(rest), bare, fields(bare))
    K = {a: v for a, v in json.loads((raw / "pts.json").read_text()).items() if a != "ids"}
    idle = [paint(raw, f"idle{f}", f, 6, st, idle_fx(f)) for f in range(6)]
    work = [paint(raw, f"work{f}", f, 8, st, work_fx(f, K)) for f in range(8)]
    ref = np.asarray(Image.open(ROOT / "assets/sprites/v3/roj/trap_sacred_light.png").convert("RGBA"))
    first = np.asarray(strip([idle[0][0]]))
    print("klatka 0 idle = sprite spoczynku, różnych pikseli:", int((np.abs(first.astype(int) - ref).max(2) > 0).sum()))
    masks = [check("idle", idle), check("work", work, (HIT, HIT + 1))]
    for nm, s in (("idle", idle), ("work", work)):
        im = strip([r[0] for r in s]); im.save(out / f"{NAME}_{nm}.png", optimize=True); print(nm, im.size)
    if len(sys.argv) > 3:
        preview((idle, work), masks, Path(sys.argv[3]))
