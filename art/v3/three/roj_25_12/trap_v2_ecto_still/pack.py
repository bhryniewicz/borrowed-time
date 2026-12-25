#!/usr/bin/env python3
"""python3 pack.py <raw> <katalog PNG> – sprite i taśmy v2: przebiegi three.js → kratka 120×120, tony z tokenów, płyn, mgła, kropla; zapis ×2."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8
mix = lambda a, b, t: C[a] * (1 - t) + C[b] * t
IRON = [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "flesh-dark", .55), C["flesh-dark"]]
POT = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .6)]
STONE = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .4), mix("panel", "ash-light", .8), C["ash-light"]]
BRASS = [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .35), mix("scab-deep", "gold-dark", .6), mix("wall-seam", "gold-dark", .85), C["gold-dark"], mix("gold-dark", "gold", .35), mix("gold-dark", "gold", .7), C["gold"]]
CLOTH = [C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], C["scab"], mix("scab", "blood", .4), C["blood"]]
ENAMEL = [C['scab-deep'], C['scab-dark'], C['scab'], mix('scab', 'blood', .6), C['blood'], C['blood'], mix('blood', 'alarm', .45), C['alarm'], mix('alarm', 'bone', .25)]
RAMP = {1: STONE, 2: STONE, 3: IRON, 4: IRON, 5: POT, 18: POT, 6: BRASS, 12: CLOTH, 17: IRON, 19: ENAMEL}
RED = [C["scab-dark"], C["scab"], C["blood"], C["alarm"], mix("alarm", "gold", .45)]
GRN = [mix("void-2", "grace-dark", .35), mix("void-2", "grace-dark", .7), C["grace-dark"], C["grace"], mix("grace", "bone", .2)]


def noise(seed, cell, w=N, h=N, off=(0, 0)):
    """Szum wartości, płynny; cell – wielkość plamy w komórkach."""
    g = np.random.default_rng(seed).random((64, 64))
    y, x = np.mgrid[0:h, 0:w]; x = (x + off[0]) / cell; y = (y + off[1]) / cell
    i, j = np.floor(y).astype(int), np.floor(x).astype(int); fy, fx = y - i, x - j
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = lambda p, q: g[(i + p) % 64, (j + q) % 64]
    return (a(0, 0) * (1 - fx) + a(0, 1) * fx) * (1 - fy) + (a(1, 0) * (1 - fx) + a(1, 1) * fx) * fy


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill); h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def flow(seed, cell, f, n, v=(0, 0)):
    """Szum płynący o v pikseli na klatkę, zapętlony po n klatkach: przenikają się dwa przesunięcia. Klatka 0 = noise(seed, cell)."""
    if f == 0: return noise(seed, cell)
    u = f / n; a = noise(seed, cell, off=(v[0] * f, v[1] * f)); b = noise(seed, cell, off=(v[0] * (f - n) + 64 * cell, v[1] * (f - n) + 64 * cell))
    return .5 + ((a - .5) * (1 - u) + (b - .5) * u) / np.hypot(1 - u, u)


def cells(raw, w, f):
    rd = lambda k: np.asarray(Image.open(raw / f"{k}_{w}_{f}.png").convert("RGB")).astype(float)
    blk = lambda a: a.reshape(N, S, N, S, 3).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 3)
    idp, nr, z, key, red, grn = (blk(rd(k)) for k in ("id", "nrm", "z", "key", "red", "grn"))
    code = (idp[..., 0] * 256 + idp[..., 1]).astype(int)
    part, mesh, o = np.zeros((N, N), int), np.zeros((N, N), int), np.zeros((N, N, 7))
    for y in range(N):
        for x in range(N):
            c = code[y, x]
            if (c > 0).mean() < .42: continue
            v, n = np.unique(c[c > 0], return_counts=True); p = v[n.argmax()]; m = c == p
            part[y, x], mesh[y, x] = p // 256, p
            o[y, x] = [*(nr[y, x][m].mean(0) / 127.5 - 1), z[y, x][m, 0].mean(), key[y, x][m, 0].mean() / 255, red[y, x][m, 0].mean() / 255, grn[y, x][m, 0].mean() / 255]
    return part, mesh, o


PULL = [0, .45, .9, 1, .8, .45, .2, .08]                    # praca: siła zasysania mgły; 0 = spoczynek
LEVEL = [0, 0, 2, 4, 6, 7, 5, 2]                            # praca: przyrost lustra płynu w kolbie
FLASK = (77, 96)                                            # kolumny szkła


def mist(w, f, n):
    """Spoczynek: jeden gruby słup z dwoma językami. Praca: ten sam słup przechodzi (PULL) w strugę zasysaną do wylotu rury."""
    y, x = np.mgrid[0:N, 0:N].astype(float); th = f / n * 2 * np.pi; base, top = 58., 17.
    t = np.clip((base - y) / (base - top), 0, 1.2); v = (0, 2.4 if w else 1.5)
    warp = (flow(3, 12, f, n, v) - .5) * 13 + (flow(4, 6, f, n, v) - .5) * 5
    g = flow(7, 10, f, n, v) * .6 + flow(8, 5, f, n, v) * .4
    wx = x + warp * np.clip(t * 2.5, .25, 1); den = np.zeros((N, N))
    for x0, lean, ph, w0, reach in [(30, -7, .3, 9, 1.0), (41, -4, 2.4, 9, .8)]:
        cx = x0 + lean * t + (np.sin(t * 5 + ph - th)) * 3.6 * t
        d = np.exp(-((wx - cx) / (w0 * (.85 + .5 * t))) ** 2) * np.clip((reach - t) / .4, 0, 1) ** .7
        den = np.maximum(den, d) + np.minimum(den, d) * .25
    if w and PULL[f]:
        s = np.linspace(0, 1, 80); e = PULL[f]; sk = np.zeros((N, N))
        for P, w0, w1, puffs, ph in [(((28, 60), (8, 18), (44, 10), (50, 37)), 10, 6.5, 2, 0), (((42, 60), (34, 40), (50, 50), (50, 36)), 8.5, 6, 1, .5)]:
            q = np.array(P, float); b = np.array([(1 - s) ** 3, 3 * (1 - s) ** 2 * s, 3 * (1 - s) * s * s, s ** 3]).T @ q
            near = np.clip((1 - s) * 5, .1, 1); dd = np.hypot(x[..., None] + warp[..., None] * .6 * near - b[:, 0], y[..., None] - b[:, 1])
            u = s[dd.argmin(-1)]; puff = .5 + .5 * np.cos(2 * np.pi * (u * puffs - f / n * 2 + ph)); wd = (w0 + (w1 - w0) * u) * (.75 + .4 * puff)
            k = np.exp(-(dd.min(-1) / wd) ** 2) * (.8 + .3 * puff); sk = np.maximum(sk, k) + np.minimum(sk, k) * .2
        den = np.maximum(den * (1 - .6 * e), sk * e * 1.1)
    den *= np.clip(.62 + (g - .5) * 2.0, .25, 1.25) * 1.3
    den[y > base] = 0
    return np.clip(den, 0, 1)


SYM = {".": None, "o": C["void-deep"], "d": C["grace-dark"], "g": C["grace"], "l": mix("grace", "bone", .55), "w": C["bone"], "s": C["bone-shade"], "k": C["scab-dark"]}
GHOST = ["...www...", "..wwwww..", ".wwwwwww.", ".wkkwkkw.", ".wkkwkkw.", ".wwwwwww.", ".wwwwwwws", "wwwwwwwws", "wwwwwwws.", ".wwwwws..", "..ssss..."]
BIG = ["....ooo....", "....olo....", "...oglgo...", "...oglgo...", "..oglllgo..", ".ogllllggo.", ".oglwwlggo.", "ogllwwlgggo", "ogllwllgggo", "oggllllggdo", ".oggggggdo.", "..odddddo..", "...ooooo..."]
DROP = {3: (44, 36, ["..oglllgo..", "..ogllggo..", "...ogggo...", "....ooo...."]), 4: (44, 35, BIG), 5: (43, 43, BIG),
        6: (32, 40, ["..........w..........", "..........l..........", "....g.....w.....g....", "...glg...lwl...glg...", "....g....lwl....g....", ".........lwl.........", ".g...l...lwl...l...g.", "glg..ll..lwl..ll..glg", ".g...gll.lwl.llg...g.", "......gllwwwllg......", "..g...gllwwwllg...g..", "...gl..llwwwll..lg...", "...gllllwwwwwllllg...", "....gllllwwwllllg....", "......ggllllllgg....."]),
        7: (34, 46, ["..g...........g..", ".glg....l....glg.", "..g....lll....g..", "........l........", "....g.......g....", "...glg.....glg...", "..ggllllllllllg..", "....gggllllgg...."])}


def stamp(rgb, a, x0, y0, rows):
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if SYM[c] is not None: rgb[y0 + j, x0 + i] = SYM[c]; a[y0 + j, x0 + i] = 255


def liquid(rgb, m, w, f, n):
    """Kolba: nieruchome szkło, lustro płynu na wierszu row, trzy grube bąble."""
    yy, xx = np.mgrid[0:N, 0:N]; ys, xs = yy[m], xx[m]; y1 = ys.max(); x0, x1 = xs.min(), xs.max(); W = x1 - x0 + 1
    row = 71 - (LEVEL[f] if w else 0) - np.rint(np.sin(f / n * 2 * np.pi) * (1.6 if w else 1.2) * np.sin((xx - (x0 + x1) / 2) / W * np.pi)).astype(int)
    u = (xx - x0 + .5) / W; hi = (u > .14) & (u < .3); full = m & (yy >= row); air = m & ~full
    rgb[air] = C["scab-deep"]; rgb[air & ((u < .1) | (u > .88))] = C["void-2"]; rgb[air & hi] = C["flesh-dark"]
    h = (yy - 60) / (y1 - 60); q = 1.4 + h * 1.6 + (flow(21, 6, f, n, (0, 1.6 if w else .8)) - .5) * 1.8 - np.where((u < .1) | (u > .85), 1.4, 0) + np.where(hi, .9, 0)
    rgb[full] = np.array(RED)[np.clip(np.rint(q), 0, 4).astype(int)][full]; rgb[m & ((yy == row) | (yy == row + 1))] = RED[4]
    for bx, p, sp in ((83, .15, 1), (89, .5, 1), (85, .8, 1)):
        k = (p + sp * f / n) % 1; by = int(round(y1 - 4 - k * (y1 - 4 - 75))); s = 3 if (bx == 89) else 2
        c = (yy >= by) & (yy < by + s) & (xx >= bx) & (xx < bx + s) & full; rgb[c] = RED[4]; rgb[by, bx] = C["bone"]


def draw(raw, w, f, n_f):
    part, mesh, o = cells(raw, w, f); n, z, key, red, grn = o[..., :3], o[..., 3], o[..., 4], o[..., 5], o[..., 6]
    fl = lambda seed, cell, v: flow(seed, cell, f, n_f, v)
    yy, xx = np.mgrid[0:N, 0:N]; on = part > 0; rgb = np.zeros((N, N, 3)); a = np.where(on, 255., 0)
    # duże, spokojne plamy zamiast drobnego ziarna – w 120 px ziarno robi się szumem
    grit = (noise(11, 5) - .5) * 1.5 + (noise(13, 13) - .5) * 1.1
    tone = np.clip(key, 0, 1) ** .85 * 7.6
    for p in np.unique(part[on]):
        m = part == p
        if p in RAMP:
            amp = {1: .9, 2: .9, 12: .4, 6: .3, 19: .3}.get(p, .7); off = {1: -.3, 2: -.9, 5: .1, 6: .9, 4: .5, 19: .6, 12: .9}.get(p, .2)
            i = np.clip(np.rint(tone + grit * amp + off), 0, 8).astype(int); rgb[m] = np.array(RAMP[p])[i][m]
        elif p == 7: liquid(rgb, m, w, f, n_f)
        elif p == 10: rgb[m] = np.where((xx + yy < 157)[..., None], C["bone"], C["bone-shade"])[m]
        elif p == 11: rgb[m] = C["void"]
        elif p == 20: rgb[m] = C["alarm"]
        elif p == 16: rgb[m] = C["bone-shade"]
        elif p == 13: rgb[m] = np.array(GRN)[np.clip(np.rint(2.5 + (fl(31, 4, (1, 0)) - .5) * 2.6 + n @ np.array([-.6, .3, 0]) * 1.6), 1, 4).astype(int)][m]
        elif p == 14: rgb[m] = np.array(RED)[np.clip(np.rint(2.1 + n[..., 1] * 1.4 + (fl(33, 3.5, (0, 1) if w else (0, .5)) - .5) * 2.8), 0, 4).astype(int)][m]
    lit = np.isin(part, [1, 2, 3, 4, 5, 17, 18])
    # odblask stały we wszystkich klatkach
    rq, gq = (np.floor(np.clip(v * 1.15 + grit * .08, 0, 1) * 4) / 4 * .62 for v in (red, grn))
    for q, col in ((rq, mix("blood", "alarm", .35)), (gq, C["grace"])):
        k = (q * lit)[..., None]; rgb = rgb * (1 - k) + col * k
    dark, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        qz, qm, qp = shift(z, dx, dy), shift(mesh, dx, dy), shift(part, dx, dy)
        dark |= on & (qm != mesh) & (qp > 0) & (qz > z + 2.2) & (qp != 14) & (qp != 13)
        if (dx, dy) in ((1, 0), (0, 1)): rim |= np.isin(part, list(RAMP)) & ((qp == 0) | ((qm != mesh) & (qz < z - 2.2))) & (key > .3)
    dark &= ~np.isin(part, [7, 10, 11, 13, 14, 16, 20]); rgb[dark] = C["void-deep"]
    rim &= ~dark; rgb[rim] = np.minimum(rgb[rim] * 1.3 + 14, 255)
    edge = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): edge |= shift(on, dx, dy) & ~on
    rgb[edge] = C["void-deep"]; a[edge] = 255
    stamp(rgb, a, 32, 77, GHOST)
    # mgła: 4 tony, 4 poziomy krycia; za bryłami, tuż nad kotłem także przed tylnym rantem
    lv = np.digitize(mist(w, f, n_f), [.14, .28, .46, .72]); al = np.array([0, .30, .60, .85, .95])[lv]
    col = np.array([GRN[0], GRN[2], GRN[2], GRN[3], GRN[4]])[lv]
    rear = edge & (yy > 46) & (yy < 58) & (xx > 14) & (xx < 58); front = np.where((edge & ~rear) | on, 0, al)
    front = np.where((yy > 46) & (yy < 57) & np.isin(part, [13, 18]), al * .75, front)
    k = front[..., None]; free = (a == 0)[..., None]
    rgb = np.where(free, col, rgb * (1 - k) + col * k); a = np.where(a == 0, al * 255, a)
    if w and f in DROP: stamp(rgb, a, *DROP[f])
    im = np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8); im[im[..., 3] == 0] = 0
    return Image.fromarray(im, "RGBA").resize((2 * N, 2 * N), 0)


raw, out = Path(sys.argv[1]), Path(sys.argv[2])
for w, n, name in ((0, 6, "idle"), (1, 8, "work")):
    t = Image.new("RGBA", (2 * N * n, 2 * N))
    for f in range(n): t.paste(draw(raw, w, f, n), (2 * N * f, 0))
    t.save(out / f"trap_v2_ecto_still_{name}.png")
    if not w: t.crop((0, 0, 2 * N, 2 * N)).save(out / "trap_v2_ecto_still.png")
