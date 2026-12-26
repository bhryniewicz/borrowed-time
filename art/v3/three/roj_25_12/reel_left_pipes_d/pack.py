#!/usr/bin/env python3
"""pack.py <raw> <robocze> – warstwy three.js → nakładka 519×1080 w skórze panelu (skora.py: komórka 2,4 px, rampa ramy)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from skora import finish, up, RGB, LUM, CW, CH, W, H
ROOT = Path(__file__).resolve().parents[5]; OUT = ROOT / "assets/sprites/v3/roj"; N = "reel_left_pipes_d"
RAW, TMP = Path(sys.argv[1]), Path(sys.argv[2])
PAN = np.asarray(Image.open(TMP.parent / "panel_rama_bez_wajchy_i_symboli.png").convert("RGB")).astype(int)
LW = np.array([.2126, .7152, .0722]); PL = PAN @ LW; PI = np.abs(PL[..., None] - LUM[:8]).argmin(-1)
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)])
g = np.random.default_rng(8)
noise = lambda s, a: nd.gaussian_filter(g.normal(0, 1, (H, W)), s) * a * 2 * np.sqrt(np.pi) * s
Y, X = np.mgrid[0:H, 0:W]
PXC, VY = 79, 527
cell = lambda a: np.asarray(Image.fromarray(a.astype(np.float32)).resize((CW, CH), Image.BOX))


def load(n):
    i = np.asarray(Image.open(RAW / f"{n}_id.png")).astype(int); q = np.asarray(Image.open(RAW / f"{n}_nrm.png")).astype(float)
    part = np.where(i[..., 3] > 128, np.rint(i[..., 0] / 20), 0).astype(int); part[(part == 10) | ((n == 'pipe') & np.isin(part, (7, 9)))] = 0
    k = q[..., :3] / 127.5 - 1; lit = np.clip(k @ np.array([-.56, .50, .66]), -.3, 1)
    ids = [p for p in range(1, 10) if (part == p).any()]
    cov = np.stack([cell(part == p) for p in ids]); on = cov.sum(0) > .5
    best = cov.argmax(0); P = np.where(on, np.array(ids)[best], 0)
    ls = np.stack([cell(np.where(part == p, lit, 0)) / np.maximum(cov[j], 1e-6) for j, p in enumerate(ids)])
    return P, np.take_along_axis(ls, best[None], 0)[0]


full = lambda c: up(c * 1.) > .5
metal = lambda v: np.interp(v, [-.3, .0, .2, .42, .62, .8, .93, 1], [22, 30, 35, 43, 52, 63, 75, 80])
to_i = lambda l: np.abs(l[..., None] - LUM[:8]).argmin(-1)
def sh(m, dx, dy):
    return nd.shift(m.astype(np.uint8), (dy, dx), order=0) > 0


SP, SL = load("stone"); PP, PLG = load("pipe"); GP, GL = load("grate")
ARM = [load(f"arm{i}") for i in range(6)]
hole = full(SP > 0)
low = np.clip((np.mgrid[0:CH, 0:CW][0] / CH - .3), 0, 1) * 9          # dół panelu ciemniejszy


def build_static():
    a = np.zeros((H, W, 4), np.uint8)
    def put(m, idx): a[m, :3] = RGB[idx[m]]; a[m, 3] = 255
    # --- kamień: ościeże wg normalnej, ton brany z muru wokół (filar jaśniejszy)
    loc = nd.gaussian_filter(np.where(hole, 0, PL), 9) / np.maximum(nd.gaussian_filter((~hole) * 1., 9), 1e-3)
    rel = up(np.interp(SL, [-.3, .05, .3, .5, .75, 1], [-19, -15, -8, 6, 24, 34]))
    face = full(SP == 7)
    ls = loc + rel + noise(2, 4) + noise(.8, 2.5)
    lb = 14 + noise(3, 3) + noise(.8, 1.5)
    # cień lica w głąb kanału (światło z lewej-góry)
    deep = sh(~hole, 3, 4) & hole
    put(hole, to_i(np.where(face, ls, lb - 3 * deep)))
    # --- rury
    A = PP > 0; L = metal(PLG) - low
    for p, d in ((2, 3), (6, -4), (3, 4)): L = np.where(PP == p, L + d, L)
    # korpus zaworu ciut ciemniejszy, żeby ramiona pokrętła były czytelne
    cy, cx = np.mgrid[0:CH, 0:CW] * 2.4; L = np.where((PP == 2) & (np.abs(cy - VY) < 12) & (np.abs(cx - PXC) < 16), L - 9, L)
    fit = PP == 2; edge = (PP == 1) & (np.roll(fit, 1, 0) | np.roll(fit, 1, 1) | np.roll(fit, -1, 0) | np.roll(fit, -1, 1))
    L = np.where(edge, L - 17, L); below = (PP == 1) & np.roll(fit, 2, 0) & ~edge; L = np.where(below, L - 7, L)
    m = full(A); wallsh = cell(sh(~hole, 4, 9) * 1.)   # cień krawędzi wyrwy na rurze
    L = L - 15 * np.clip(wallsh, 0, 1)
    f = finish(L, A, seed=3, worn=.035)
    s = sh(m, 4, 5) & hole & ~m; put(s, np.maximum(to_i(np.where(face, ls, lb)) - 2, 0))
    a[m] = f[m]
    # --- krata: cień na murze i w kanale, potem żelazo
    B = GP > 0; Lg = metal(GL) - low - np.where(GP == 8, 14, 6); Lg = np.where(GP == 3, metal(GL) + 2, Lg)
    inn = (GP == 8) & (np.roll(GP, -1, 0) == 0); Lg = np.where(inn, Lg - 12, Lg)
    Lg = np.where((GP == 8) & ((np.roll(GP, 1, 0) != 8) | (np.roll(GP, 1, 1) != 8)), Lg + 16, Lg)
    f = finish(Lg, B, seed=9, worn=.03, thin=True); mg = full(B); cur = to_i(a[..., :3] @ LW)
    s = sh(mg, 2, 3) & hole & ~mg; put(s, np.maximum(cur - 2, 0))
    s = (sh(mg, 2, 2) | sh(mg, 4, 5)) & ~hole & ~mg; put(s, np.maximum(PI - np.where(sh(mg, 2, 2), 2, 1), 0))
    a[mg] = f[mg]
    # --- mur dookoła wyrw: pęknięcia 1 px, okruchy, zacieki (o ton ciemniej niż mur, z pikseli ramy)
    free = ~hole & ~mg
    def line(pts, i=1, hi=True):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
            for t in np.linspace(0, 1, n):
                x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
                if free[y, x]: a[y, x] = (*RGB[i], 255)
                if hi and free[y, x + 1] and a[y, x + 1, 3] == 0 and (x + y) % 3: a[y, x + 1] = (*RGB[min(6, PI[y, x + 1] + 1)], 255)
    for c in CRACKS: line(c)
    for x, y, ln, w in STAINS:
        for d in range(ln):
            for k in range(w if d < ln * .6 else 1):
                q = x + k + (1 if (d // 6) % 3 == 1 else 0)
                if free[y + d, q] and g.random() < 1 - .5 * d / ln: a[y + d, q] = (*RGB[max(0, PI[y + d, q] - 1)], 255)
    return a


CRACKS = [[(38, 62), (42, 57), (41, 52)], [(8, 98), (5, 104)], [(31, 401), (33, 407), (32, 411), (36, 418)], [(38, 321), (42, 316), (42, 309)],
          [(43, 510), (48, 506)], [(11, 557), (7, 563), (10, 567)], [(95, 457), (98, 450), (96, 443), (99, 437)], [(81, 563), (84, 570), (82, 577)], [(62, 480), (59, 474)],
          [(31, 737), (34, 729)], [(12, 780), (9, 786), (11, 790)], [(33, 952), (37, 957)]]
STAINS = [(14, 111, 14, 2), (27, 111, 9, 1), (12, 284, 15, 2), (33, 284, 10, 1), (20, 404, 20, 2), (17, 562, 18, 2), (26, 563, 11, 1), (73, 566, 13, 2), (88, 563, 9, 1), (22, 787, 17, 2), (18, 953, 14, 2), (69, 950, 11, 1), (87, 950, 8, 2)]
STATIC = build_static()
GLASS = full(PP == 5)
G0, G1, X0, X1 = [int(v) for v in (np.where(GLASS)[0].min(), np.where(GLASS)[0].max(), np.where(GLASS)[1].min(), np.where(GLASS)[1].max())]
GN = noise(1.4, 5)


def glass(a, t, lvl=0., hot=0.):
    """Wziernik: ciemne szkło, przygaszona ciecz, menisk i 2 bąble (dokładnie zapętlone)."""
    top = round(G0 + (G1 - G0) * (.36 - .28 * lvl) + 1.2 * np.sin(2 * np.pi * t)); u = X - (X0 + X1) / 2; v = u / ((X1 - X0) / 2)
    a[GLASS, :3] = RGB[0]
    liq = GLASS & (Y >= top)
    dk, mid, hi = hx("243226"), hx("38543c"), hx("4f7751")
    s = -np.abs(v + .3) + GN / 30 + hot * .45
    a[liq, :3] = np.where((s > -.28)[..., None], hi, np.where((s > -.72)[..., None], mid, dk))[liq]
    a[liq & (Y < top + 2) & (np.abs(v) < .8), :3] = hx("71b071")
    for x, o in ((-2, .15), (3, .65)):
        y = G1 - 2 - ((t + o) % 1) * (G1 - top - 4)
        a[liq & (np.abs(X - (X0 + X1) / 2 - x) <= .8) & (np.abs(Y - y) <= 1), :3] = hx("71b071")
    a[GLASS & (np.abs(v + .62) < .12) & (Y > G0 + 3) & (Y < G1 - 9), :3] = RGB[7]
    a[GLASS & ((np.abs(v) > .92) | (Y < G0 + 2)), :3] = RGB[0]


def arm(a, i):
    P, l = ARM[i]; A = P > 0; f = finish(metal(l) + 6, A, seed=21, worn=.02, thin=True); m = full(A); red = full(P == 4) & m
    cur = to_i(a[..., :3] @ LW); s = (sh(m, 2, 3)) & ~m & hole
    a[s, :3] = RGB[np.maximum(cur - 2, 0)][s]
    a[m] = f[m]
    d = np.hypot(X + .5 - (PXC - 1.4), Y + .5 - (VY - 1.6)) + GN / 9
    a[red, :3] = np.where((d < 1.4)[..., None], hx("ac1717"), np.where((d < 3.6)[..., None], hx("6e1719"), np.where((d < 5.2)[..., None], hx("3a1416"), hx("2a1517"))))[red]


def steam(a, src, t, size=1.):
    """Krótka para w tonach muru, wychodzi z wyrwy; stałe ziarno, wzór wędruje z kłębkiem."""
    for k in range(3):
        u = (t + k / 3) % 1
        if u < .06 or u > .94: continue
        cx = src[0] + 3 * np.sin(u * 5 + k) + u * 3; cy = src[1] - 20 * u * size; r = (3 + 4.6 * u) * size
        n = np.roll(GN, (round(-20 * u), k * 7), (0, 1)) / 14
        d = np.hypot(X - cx, (Y - cy) * 1.15) / r + n + u * .2
        for m, c in ((d < 1., 5), (d < .84, 6), ((d < .6) & (X - cx + Y - cy < 0), 7)):
            a[m & BAN] = (*RGB[c], 255)


BAN = ((X < 45) | ((X > 57) & (X < 101))) & ~((Y > 194) & (Y < 429) & (X > 30)) & ~((Y > 634) & (Y < 850) & (X > 27))


def drop(a, x, y0, y1, u):
    if u is None: return
    y = round(y0 + (y1 - y0) * u * u); q = hole & (np.abs(X - x) <= 1) & (np.abs(Y - y) <= 2) & ~((np.abs(X - x) == 1) & (Y < y))
    a[q, :3] = RGB[7]; a[q & (X >= x), :3] = RGB[6]


def pulse(a, y, amp):
    """Impuls: o ton jaśniej na metalu w pasie wokół y (tylko rura w otworach)."""
    if amp <= 0: return
    c = a[..., :3].astype(int); i = np.abs((c @ LW)[..., None] - LUM[:8]).argmin(-1)
    ok = METAL & (np.abs(Y - y + GN) < 70 * amp) & (i > 2) & (i < 7) & (a[..., 3] == 255)
    a[ok, :3] = RGB[i + 1][ok]


METAL = full(PP > 0) & ~GLASS & ~full(GP > 0)


def frame(i=0, st=None, win=None, dr=None):
    a = STATIC.copy(); t = i / 6
    if win is not None: pulse(a, *win[:2])
    glass(a, t, *(win[2:4] if win else (0, 0)))
    arm(a, i)
    if dr is not None: drop(a, 33, 758, 777, dr)
    for s, k in st or []: steam(a, s, t, k)
    return a


def strip(fr): return Image.fromarray(np.concatenate(fr, 1))


if __name__ == "__main__":
    base = frame(0); Image.fromarray(base).save(OUT / f"{N}.png", optimize=True)
    spin = [base] + [frame(i, [((33, 492), 1.)] if 1 <= i <= 4 else None, dr=(None, .2, .6, 1, None, None)[i]) for i in range(1, 6)]
    strip(spin).save(OUT / f"{N}_spin.png", optimize=True)
    W6 = [None, (900, .8, .3, .2), (700, 1, .7, .6), (500, 1, 1, 1), (300, 1, .7, .7), (90, .8, .3, .3)]
    wn = [base] + [frame(i, [((33, 492), 1.15), ((90, 455), 1.), ((32, 318), .9)] if i < 5 else None, W6[i]) for i in range(1, 6)]
    strip(wn).save(OUT / f"{N}_win.png", optimize=True)
    # do testu zgodności: tylko metal (bez dna kanału i kamienia)
    keep = full(PP > 0) | full(GP > 0) | full(ARM[0][0] > 0); mt = base.copy(); mt[~keep] = 0
    Image.fromarray(mt).save(TMP / "metal.png")
