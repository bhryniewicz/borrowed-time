#!/usr/bin/env python3
"""python3 pack.py <raw> <katalog PNG> – taśmy spoczynku (6) i pracy (8): przebiegi three.js → kratka 120×120, tony z tokenów, mgła; zapis ×2.
Kopia ../anim_trap_ecto_still/pack.py; zmienione wyłącznie rampy kolorów (v3: bez złota, okucia ze stali, proporzec bordo)."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8
mix = lambda a, b, t: C[a] * (1 - t) + C[b] * t
# jasny metal: szarość między ash-light a kością, lekko ochłodzona, żeby nie wpadała w róż
VOLT = np.array([0x55, 0x9f, 0xe8], float)
steel = lambda t: mix("ash-light", "bone", t) * .93 + VOLT * .07
IRON = [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "bone", .07), mix("ash-light", "bone", .16)]
POT = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "bone", .08)]
STONE = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .4), mix("panel", "ash-light", .8), C["ash-light"]]
TIN = [C["void-deep"], C["void-2"], C["panel"], C["ash-light"], steel(.14), steel(.26), steel(.4), steel(.56), steel(.82)]
CLOTH = [C["scab-deep"], C["scab-deep"], mix("scab-deep", "scab-dark", .5), C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .2), mix("scab-dark", "scab", .35), mix("scab-dark", "scab", .5), mix("scab-dark", "scab", .65)]
RAMP = {1: STONE, 2: STONE, 3: IRON, 4: IRON, 5: POT, 18: POT, 6: TIN, 12: CLOTH, 15: IRON, 17: IRON}
RED = [C["scab-dark"], C["scab"], C["blood"], C["alarm"], mix("alarm", "bone", .35)]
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


def mist_idle(f, n):
    """Mgła: kilka splecionych smug znad kotła, wolno falujących ku górze. Zwraca gęstość 0..1."""
    y, x = np.mgrid[0:N, 0:N].astype(float); th = f / n * 2 * np.pi
    base, top = 59., 11.; t = np.clip((base - y) / (base - top), 0, 1.2); v = (0, 1.6)
    wx = x + ((flow(3, 10, f, n, v) - .5) * 13 + (flow(4, 4.5, f, n, v) - .5) * 6) * np.clip(t * 2.5, .25, 1)
    g = flow(7, 9, f, n, v) * .45 + flow(8, 4.5, f, n, v) * .35 + flow(9, 2.3, f, n, v) * .2
    den = np.zeros((N, N))
    # smugi: (początek x, odchył, faza, grubość, zasięg w górę)
    for x0, lean, ph, w0, reach in [(41, -9, .3, 5, .80), (48, -2, 2.0, 6.5, 1.0), (55, 0, 4.0, 4.5, .7)]:
        cx = x0 + lean * t + np.sin(t * 6 + ph - th) * 4.2 * t
        d = np.exp(-((wx - cx) / (w0 * (.75 + .8 * t))) ** 2) * np.clip((reach - t) / .45, 0, 1) ** .7
        den = np.maximum(den, d) + np.minimum(den, d) * .25
    den *= np.clip(.5 + (g - .5) * 2.3 + .12, .12, 1.2) * (1.1 - .45 * t) * 1.1
    den[y > base] = 0
    return np.clip(den, 0, 1)


def mist_work(f, n):
    """Mgła w pracy: kłąb nad kotłem i smugi zasysane do wylotu rury (kratka 67, 34); kłęby jadą wzdłuż toru, jeden odstęp na pętlę."""
    y, x = np.mgrid[0:N, 0:N].astype(float); th = f / n * 2 * np.pi; v = (-1.2, 2.6)
    wx = x + (flow(3, 10, f, n, v) - .5) * 9 + (flow(4, 4.5, f, n, v) - .5) * 5; wy = y + (flow(5, 8, f, n, v) - .5) * 7
    g = flow(7, 9, f, n, v) * .45 + flow(8, 4.5, f, n, v) * .35 + flow(9, 2.3, f, n, v) * .2
    den = np.zeros((N, N))
    # tory: punkty krzywej Béziera, grubość na początku i końcu, liczba kłębów, faza
    for P, w0, w1, puffs, ph in [(((40, 59), (28, 26), (56, 4), (67, 36)), 7.5, 3.6, 3, 0), (((50, 59), (42, 34), (60, 24), (67, 36)), 7, 3.6, 2, .4), (((57, 59), (57, 48), (67, 52), (67, 34)), 4.5, 3.2, 2, .75)]:
        s = np.linspace(0, 1, 80); q = np.array(P, float); b = np.array([(1 - s) ** 3, 3 * (1 - s) ** 2 * s, 3 * (1 - s) * s * s, s ** 3]).T @ q
        near = np.clip((1 - s) * 5, .12, 1)[None, None]           # przy wylocie tor bez skrętów
        dd = np.hypot((x[..., None] * (1 - near) + wx[..., None] * near) - b[:, 0], (y[..., None] * (1 - near) + wy[..., None] * near) - b[:, 1])
        i = dd.argmin(-1); u = s[i]; d = dd.min(-1)
        puff = .5 + .5 * np.cos(2 * np.pi * (u * puffs - f / n + ph)); wd = (w0 + (w1 - w0) * u) * (.72 + .5 * puff)
        e = np.exp(-(d / wd) ** 2) * (.72 + .4 * puff); den = np.maximum(den, e) + np.minimum(den, e) * .25
    den *= np.clip(.62 + (g - .5) * 2.1, .15, 1.2) * 1.12
    den[y > 59] = 0
    return np.clip(den, 0, 1)


GEM = {"o": C["void-deep"], "d": C["grace-dark"], "g": C["grace"], "l": mix("grace", "bone", .55), "w": C["bone"]}
DROP = {2: (62, 33, ["oglgo", ".ooo."]), 3: (61, 33, ["oglllgo", "oglwlgo", ".ogggo.", "..ooo.."]),
        4: (60, 35, ["....o....", "...olo...", "..oglgo..", ".ogllgo..", ".oglllgo.", "ogllwwlgo", "ogllwwlgo", "ogglllggo", ".odgggdo.", "..ooooo.."]),
        5: (60, 45, ["....o....", "...olo...", "...olo...", "..oglgo..", ".oglllgo.", "ogllwwlgo", "ogllwwlgo", "ogglllggo", ".odgggdo.", "..ooooo.."]),
        6: (54, 47, ["......l......", "..g...w...g..", "......w......", ".l...lwl...l.", "...g.lwl.g...", "g....lwl....g", ".gl.glwlg.lg.", "..gllwwwllg..", "...lwwwwwl...", "..gllwwwllg.."]),
        7: (54, 50, ["..g.......g..", "......l......", "g...........g", "......g......", "...g.....g...", "......l......", "..llll.llll..", "...ggggggg..."])}


def stamp(rgb, a, f):
    """Kropla naprawczej ektoplazmy: zbiera się pod wylotem, spada, w klatce 6 uderza w kocioł."""
    if f in DROP:
        x0, y0, rows = DROP[f]
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c != ".": rgb[y0 + j, x0 + i] = GEM[c]; a[y0 + j, x0 + i] = 255


def draw(raw, w, f, n_f):
    part, mesh, o = cells(raw, w, f); fl = lambda seed, cell, v: flow(seed, cell, f, n_f, v); n, z, key, red, grn = o[..., :3], o[..., 3], o[..., 4], o[..., 5], o[..., 6]
    yy, xx = np.mgrid[0:N, 0:N]; on = part > 0; rgb = np.zeros((N, N, 3)); a = np.where(on, 255., 0)
    # plamy zużycia: skupiska kilku pikseli, a nie gładki gradient
    grit = (noise(11, 3) - .5) * 1.5 + (noise(12, 1.6) - .5) * 1.3 + (noise(13, 13) - .5) * 1.0
    tone = np.clip(key, 0, 1) ** .85 * 7.4 - .3
    for p in np.unique(part[on]):
        m = part == p
        if p in RAMP:
            amp = {5: .95, 18: .8, 1: 1.25, 2: 1.25, 12: .9, 6: .6}.get(p, .75); off = {1: -.5, 2: -1.1, 5: .1, 6: 1.3, 4: .3}.get(p, 0)
            i = np.clip(np.rint(tone + grit * amp + off), 0, 8).astype(int); rgb[m] = np.array(RAMP[p])[i][m]
        elif p == 7:                                        # płyn: żar od dołu, smuga światła z lewej, ciemne brzegi
            for x0, x1 in ((0, 40), (60, N)):
                q = m & (xx >= x0) & (xx < x1)
                if not q.any(): continue
                ys = yy[q]; top = ys.min(); ct = np.where(q.any(0), q.argmax(0), top)
                # falowanie lustra: stojąca fala, w klatce 0 płasko
                mid = (xx[q].min() + xx[q].max()) / 2; amp = np.sin(f / n_f * 2 * np.pi) * (2.4 if w else 1.3)
                row = (top if w else ct[xx]) - np.rint(amp * np.sin((xx - mid) / (np.ptp(xx[q]) + 1) * np.pi) + (.8 * np.sin(f / n_f * 4 * np.pi) if w else 0)).astype(int)
                col_ = (xx >= xx[q].min()) & (xx <= xx[q].max()) & np.isin(part, [7, 8]); q = col_ & (yy >= row); air = col_ & (yy < row) & m; part[q] = 7; part[air] = 8
                h = (yy - ys.min()) / (np.ptp(ys) + 1)
                v = .25 + h * 2.3 + (fl(21 + w, 4.5, (0, 1.6 if w else .8)) - .5) * 2.6 + (noise(23, 2) - .5) * .8 - np.abs(n[..., 0]) ** 2 * 1.9 + .5 * w
                v += np.where((n[..., 0] < -.45) & (n[..., 0] > -.72), 1.1, 0)
                rgb[q] = np.array(RED)[np.clip(np.rint(v), 0, 4).astype(int)][q]
                inn = q & (np.abs(n[..., 0]) < .75); rgb[inn & (yy == row) & (bool(w) | (ct[xx] == top))] = C["alarm"]
        elif p == 8:                                        # puste szkło
            v = 1.6 + (noise(25, 5) - .5) * 1.6 + np.where((n[..., 0] < -.45) & (n[..., 0] > -.72), 2.6, 0) + np.where(n[..., 0] > .8, 1, 0)
            rgb[m] = np.array([C["void"], C["scab-deep"], mix("void-2", "scab-dark", .5), mix("panel", "scab-dark", .3), C["flesh-dark"], C["flesh"]])[np.clip(np.rint(v), 0, 5).astype(int)][m]
        elif p == 9:
            v = n @ np.array([-.55, .6, .58]); rgb[m] = np.where((v > .8)[..., None], C["bone"], np.where((v > .25)[..., None], mix("alarm", "bone", .35), C["blood"]))[m]
        elif p == 10: rgb[m] = np.where(((n[..., 2] > 0) & (xx + yy < 170) & (grit > -.75))[..., None], C["bone-shade"], C["flesh"])[m]
        elif p == 11: rgb[m] = C["scab-deep"]
        elif p == 16: rgb[m] = mix("scab", "blood", .45)
        elif p == 13: rgb[m] = np.array(GRN)[np.clip(np.rint(2.1 + (fl(31 + w, 3, (1.2, 0) if w else (.5, 0)) - .5) * 3 + n @ np.array([-.6, .3, 0]) * 1.6 + .5 * w), 1, 4).astype(int)][m]
        elif p == 14: rgb[m] = np.array(RED)[np.clip(np.rint(1.6 + n[..., 1] * 1.6 + (fl(33 + w, 2, (0, 1) if w else (0, .5)) - .5) * 2.4 + .5 * w), 0, 4).astype(int)][m]
    lit = np.isin(part, list(RAMP))
    # odblask żaru i mgły, schodkowo
    rq = np.floor(np.clip(red * (1.35 if w else 1.0) + grit * .12, 0, 1) * 5) / 5 * .62; gq = np.floor(np.clip(grn * (1.3 if w else 1.0) + grit * .12, 0, 1) * 5) / 5 * .6
    for q, col in ((rq, mix("blood", "alarm", .35)), (gq, C["grace"])):
        k = (q * lit)[..., None]; rgb = rgb * (1 - k) + col * k
    # krawędzie: ciemna linia na dalszej z dwóch brył, jasny rant od lewej-góry na bliższej
    dark, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        qz, qm, qp = shift(z, dx, dy), shift(mesh, dx, dy), shift(part, dx, dy)
        dark |= on & (qm != mesh) & (qp > 0) & (qz > z + 2.2)
        if (dx, dy) in ((1, 0), (0, 1)): rim |= lit & ((qp == 0) | ((qm != mesh) & (qz < z - 2.2))) & (key > .3)
    dark &= ~np.isin(part, [7, 8, 9, 10, 11, 13, 14, 16]); rgb[dark] = rgb[dark] * .42 + C["void-deep"] * .3
    rim &= ~dark & (grit > -.55); rgb[rim] = np.minimum(rgb[rim] * 1.22 + 9, 255)
    # kontur na zewnątrz
    edge = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): edge |= shift(on, dx, dy) & ~on
    rgb[edge] = C["void-deep"]; a[edge] = 255
    # mgła: 4 tony, 4 poziomy krycia; za bryłami, a tuż nad kotłem także przed tylnym rantem
    d = (mist_work if w else mist_idle)(f, n_f); lv = np.digitize(d, [.12, .27, .46, .74]); al = np.array([0, .26, .48, .72, .85])[lv]
    col = np.array([GRN[0], GRN[2], GRN[2], GRN[3], GRN[4]])[lv]
    rear = edge & (yy > 48) & (yy < 60) & (xx > 32) & (xx < 64); front = np.where((edge & ~rear) | (part > 0), 0, al)
    over = (yy > 48) & np.isin(part, [13, 18]) & (yy < 58); front = np.where(over, al * .75, front)
    k = front[..., None]; free = (a == 0)[..., None]
    rgb = np.where(free, col, rgb * (1 - k) + col * k); a = np.where(a == 0, al * 255, a)
    if w: stamp(rgb, a, f)
    im = np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8); im[im[..., 3] == 0] = 0
    return Image.fromarray(im, "RGBA").resize((2 * N, 2 * N), 0)


raw, out = Path(sys.argv[1]), Path(sys.argv[2])
for w, n, name in ((0, 6, "idle"), (1, 8, "work")):
    t = Image.new("RGBA", (2 * N * n, 2 * N))
    for f in range(n): t.paste(draw(raw, w, f, n), (2 * N * f, 0))
    t.save(out / f"trap_v3_ecto_still_{name}.png")
    if not w: t.crop((0, 0, 2 * N, 2 * N)).save(out / "trap_v3_ecto_still.png")
