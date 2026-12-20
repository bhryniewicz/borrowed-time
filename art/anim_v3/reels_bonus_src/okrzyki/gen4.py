#!/usr/bin/env python3
"""Eskalacja okrzyków (17.12.2026, Animator; uwaga autora: „basic fajnie wygląda – zrób to ciekawiej, jeżeli wygramy więcej”).

Poziomy 1–3 bez zmian (gen.py). Tu trzy nowe rodziny taśm (README.md, sekcja „Eskalacja”):
  * poziom 4  – okrzyk_4_<zasób>_<słowo>: tabliczka z ramą świecących kolców, litery wbijane po kolei (jedna na
                klatkę), na ostatniej literze drugie uderzenie (hit2): biała klatka, rozbłysk za literami, echo napisu,
                wstrząs, odpryski / krew / dusze / piasek wg zasobu;
  * mnożnik   – okrzyk_mult_x<N> (N 2..9, bez języka): pieczęć „×N” wbijana obok okrzyku albo obok „SERII”;
  * seria     – okrzyk_streak_<słowo>: „SERIA!” / „STREAK!” skuta łańcuchami – kilka wygranych spinów pod rząd
                (licznik = pieczęć mnożnika w zaczepie stamp_at).
Rysowane w kolorze jak gen.py; potem ten sam krok palety co okrzyki (reels_bonus_paleta.process_text: 21 tokenów,
siatka 2×2 lp, alfa 0/1). Kolorowe oryginały → ../_kolor_oryginal/reels_shouts/…, gotowe → assets/anim/reels_shouts/….

Uruchom: python3 gen4.py            (taśmy + statyczne + paleta + dopisanie do tasmy.json)
         python3 gen4.py sheet <png> [gif]   (arkusz kontrolny i GIF z gotowych taśm w assets)
Potem:   python3 ../../reels_bonus_wnies.py --only-shouts --assets
"""
import os, sys, math, json
import numpy as np, cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen as G
import font as FT
from font import Word
from gen import (R, GOLD, BLACK, BONE, BONEHI, SHADOW, hx, dil, ero, sh, K4, BAYER, over, style_text, plaque_polys,
                 style_plaque, draw_nail, rect, line, Parts, edge_points, exit_blood, exit_souls, exit_sand, exit_seal,
                 slug, save_tape)

REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..'))
ANIM = os.path.join(REPO, 'assets', 'anim', 'reels_shouts')
ORIG = os.path.join(HERE, '..', '_kolor_oryginal', 'reels_shouts')

WORDS4 = {
    'blood': ('MASAKRA!', 'MASSACRE!'), 'souls': ('MĘKA!', 'AGONY!'), 'sand': ('WIEKI!', 'AGES!'),
    'seal': ('WYROK!', 'VERDICT!'), 'survivor': ('CUD!', 'MIRACLE!'),
}
STREAK = ('SERIA!', 'STREAK!')
MULTS = range(2, 10)

ANCHOR_Y4 = 150          # px ekranu (panel: 150) – środek klatki poziomu 4
ANCHOR_YS = 172          # seria – jak poziom 2
N4, EX4 = 60, 48         # 2,0 s; znikanie od kl. 48
NM, EXM, STM = 45, 36, 12
NS, EXS, STS = 36, 27, 11


def _exit(kind, B, k, j, noise, cols_n, r):
    if kind == 'blood': return exit_blood(B, k, j, cols_n, r)
    if kind == 'souls': return exit_souls(B, k, j, r)
    if kind == 'sand': return exit_sand(B, k, j, noise, r)
    return exit_seal(B, k, j, r)


def spike_polys(wd, top_len=2.3, bot_len=1.3, step=2.6):
    """Korona kolców na górnej i dolnej krawędzi tabliczki (j. kroju, ta sama geometria co plaque_polys)."""
    u = wd.unit; px = 3.1; py = 6.0 / u
    x0, x1 = -px, wd.width + px
    def ry(x): return -(wd.rise_total / u) * (x / max(0.1, wd.width))
    yt, yb = -FT.NH / 2 - py, 6 + FT.NH / 2 + py
    top, bot = [], []
    xs = np.arange(x0 + 1.9, x1 - 1.2, step)
    for i, x in enumerate(xs):
        L = top_len * (1.45 if i % 2 == 0 else 0.8)
        top.append(([(x - 0.75, yt + ry(x - 0.75) + 0.3), (x + 0.05, yt + ry(x) - L), (x + 0.75, yt + ry(x + 0.75) + 0.3)], x))
        Lb = bot_len * (1.3 if i % 2 else 0.75)
        bot.append(([(x - 0.6, yb + ry(x - 0.6) - 0.3), (x - 0.05, yb + ry(x) + Lb), (x + 0.6, yb + ry(x + 0.6) - 0.3)], x))
    return top, bot, (yt, yb)


def scale_poly(poly, k, base):
    """Kolec wydłużony k razy względem podstawy (base = punkt środka podstawy)."""
    bx, by = base
    return [(bx + (x - bx) * k, by + (y - by) * k) for x, y in poly]


def style_spikes(S, res, f, hot=False):
    """Kolce: ciemna stal z jasnym czubkiem; poświata w barwie zasobu pulsuje co 6 klatek (ditheringiem)."""
    h, w = S.shape; r = R[res]
    L = np.zeros((h, w, 4), np.uint8)
    if not S.any(): return L
    o = dil(S, 1, K4)
    L[o] = BLACK + (255,)
    L[S] = r[3] + (255,)
    L[S & ~sh(S, 1, 0)] = r[2] + (255,)
    L[S & ~sh(S, -1, 0)] = r[4] + (255,)
    tips = S & ~sh(S, 0, 1)
    L[tips | (S & ~sh(S, 0, -1))] = (BONEHI if hot else r[4]) + (255,)
    return L


def spike_glow(F, S, res, f):
    r = R[res]; yy, xx = np.mgrid[:F.shape[0], :F.shape[1]]
    ph = (f // 3) % 2
    g1 = dil(S, 2) & ~dil(S, 1, K4); g2 = dil(S, 4) & ~dil(S, 2)
    F[g1 & ((xx + yy + ph) % 2 == 0) & (F[..., 3] == 0)] = (r[3] if ph else r[2]) + (255,)
    if ph: F[g2 & (xx % 2 == 0) & (yy % 2 == 0) & (F[..., 3] == 0)] = r[1] + (255,)


def enamel(res, target=0.17):
    """Kolor emalii tabliczki poziomu 4: mieszanka r[0]..r[2] o jasności ~target (po palecie pasmo 1–2, nie void)."""
    r = R[res]; lu = lambda c: (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255
    best = r[1]
    for t in np.linspace(0, 2, 41):
        a, b = (r[0], r[1]) if t <= 1 else (r[1], r[2]); u = t if t <= 1 else t - 1
        c = tuple(int(a[i] * (1 - u) + b[i] * u) for i in range(3))
        if abs(lu(c) - target) < abs(lu(best) - target): best = c
    return best


def fill_enamel(B, p, res):
    """Wnętrze tabliczki (bez złotej krawędzi) w emalii zasobu – tabliczka 4 czyta się na ciemnym tle."""
    i3 = ero(p, 3)
    B[i3] = enamel(res) + (255,)


def star_burst(F, cx, cy, ro, ri, k, flat, cols, dens, off=0.0):
    """Rozbłysk za literami: gwiazda z k ramion (wielokąt), wypełnienie ditheringiem o gęstości dens (0..1)."""
    pts = []
    for i in range(2 * k):
        a = math.pi * i / k + off; rr = ro if i % 2 == 0 else ri
        if i % 4 == 0: rr *= 1.25
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * flat))
    m = np.zeros(F.shape[:2], np.uint8)
    cv2.fillPoly(m, [np.array(pts, np.int32)], 1)
    m = m > 0
    yy, xx = np.mgrid[:F.shape[0], :F.shape[1]]
    pat = BAYER[yy % 4, xx % 4] < dens
    inner = np.zeros_like(m)
    m2 = np.zeros(F.shape[:2], np.uint8)
    cv2.fillPoly(m2, [np.array([(cx + (x - cx) * 0.6, cy + (y - cy) * 0.6) for x, y in pts], np.int32)], 1)
    inner = m2 > 0
    F[m & pat & (F[..., 3] == 0)] = cols[1] + (255,)
    F[inner & pat & (F[..., 3] > 0)] = cols[0] + (255,)
    F[inner & pat & (F[..., 3] == 0)] = cols[0] + (255,)


# ------------------------------------------------------------------ poziom 4
def make4(txt, res, seed=4):
    cap = 30
    wd = Word(txt, cap, 1.0)
    while wd.w_px > 200 and cap > 20:
        cap -= 2; wd = Word(txt, cap, 1.0)
    r = R[res]; kind = 'souls' if res == 'survivor' else res
    n, ex0 = N4, EX4
    mx, mt, mb = 58, 58, 50
    smax = 1.4
    fw = int(math.ceil((wd.w_px + 30) * smax * 0.92 + 2 * mx)); fw += fw % 2
    fh = int(math.ceil(wd.h_px + 16 + mt + mb + (8 if any(c in txt for c in 'ĘĄŹŚÓĆŃŻ') else 0))); fh += fh % 2
    cx, cy = fw // 2, fh // 2 - (mb - mt) // 2
    rs = np.random.RandomState(seed * 131 + len(txt))
    P = Parts(seed + 40)
    body_pl, nails = plaque_polys(wd)
    top_sp, bot_sp, (yt, yb) = spike_polys(wd)
    letters = [(i, lt) for i, lt in enumerate(wd.letters) if lt[3]]
    start = {i: 3 + j for j, (i, _) in enumerate(letters)}
    HIT2 = 3 + len(letters) - 1 + 2
    m0 = wd.render(fw, fh, cx, cy)
    p0 = wd.render_polys(fw, fh, cx, cy, [body_pl], convex=False)
    whole0 = dil(m0, 4) | dil(p0, 1)
    ys0 = np.where(m0.any(1))[0]; yr = (ys0.min(), ys0.max())
    bx = np.where(whole0.any(0))[0]; by = np.where(whole0.any(1))[0]
    X0, X1, Y0, Y1 = bx.min(), bx.max(), by.min(), by.max()
    noise = rs.rand(fh, fw); cols_n = np.repeat(rs.rand(fw // 2 + 1), 2)[:fw] ** 2
    DROP = [r[2], r[3], r[4]]; SPK = [BONEHI, r[4], r[3], r[2], r[1]]; WSP = [r[1], r[2], r[3], r[4]]
    SANDC = [r[4], r[3], r[2], hx('#f3d8d8')]; GSPK = [(255, 255, 255), GOLD[5], GOLD[4], GOLD[3], GOLD[1]]
    ccx, ccy = (X0 + X1) / 2, (Y0 + Y1) / 2; hw = (X1 - X0) / 2; hh = (Y1 - Y0) / 2
    SH1 = [(0, 0), (0, 0), (0, 0), (2, 2), (-2, -1), (1, 1), (-1, 0), (0, 0)]
    SH2 = [(3, 2), (-3, -2), (3, 1), (-2, 0), (2, 1), (-1, 0), (1, 0)]
    frames = []; static = None
    for f in range(n):
        F = np.zeros((fh, fw, 4), np.uint8)
        sc, rot, ox, oy, flash = 1.0, 0.0, 0, 0, None
        sc = [1.4, 1.18, 0.94, 1.05, 0.99, 1.0][min(f, 5)]
        rot = [-5, -3, 0, 0][min(f, 3)]
        if f == 0: flash = BLACK
        if f == 2: flash = BONEHI
        ox, oy = SH1[min(f, 7)]
        if HIT2 + 1 <= f < HIT2 + 1 + len(SH2): ox, oy = SH2[f - HIT2 - 1]
        if f in (HIT2 + 18, HIT2 + 19): sc = 1.03                         # „oddech”
        kw = dict(scale=sc, rot=rot)
        hot = f == HIT2
        # ---- tabliczka + kolce
        p = wd.render_polys(fw, fh, cx + ox, cy + oy, [body_pl], convex=False, **kw)
        grow = 0.0 if f < 3 else [0.35, 0.7, 1.2, 1.0][min(f - 3, 3)]
        if HIT2 <= f <= HIT2 + 1: grow = 1.35
        Spk = np.zeros((fh, fw), bool)
        if grow > 0 and f < ex0:
            sp = [scale_poly(pl, grow, (x, pl[0][1])) for pl, x in top_sp] + \
                 [scale_poly(pl, grow, (x, pl[0][1])) for pl, x in bot_sp]
            Spk = wd.render_polys(fw, fh, cx + ox, cy + oy, sp, convex=True, **kw) & ~p
        B = np.zeros_like(F)
        shim = X0 + (f - HIT2 - 4) * 14 if HIT2 + 4 <= f < HIT2 + 24 else None
        if flash is None and Spk.any(): over(B, style_spikes(Spk, res, f, hot))
        over(B, style_plaque(p, res, flash=BONEHI if hot else flash, shimmer=shim))
        if flash is None and not hot: fill_enamel(B, p, res)
        if flash is None and not hot:
            npx = wd.xf(nails, cx + ox, cy + oy, **kw)
            for i, (nx, ny) in enumerate(npx):
                if f >= 3 + i: draw_nail(B, nx, ny, big=(f == 3 + i))
        # ---- litery wbijane po kolei
        m = np.zeros((fh, fw), bool)
        if flash is None:
            for i, lt in letters:
                rel = f - start[i]
                if rel < 0: continue
                dy = [-22, -9, 2, 0][min(rel, 3)]
                lm = wd.render_polys(fw, fh, cx + ox, cy + oy + dy, lt[3], convex=True, **kw)
                if rel == 0: lm = dil(lm, 1)                               # pierwsza klatka: większa, rozmyta pędem
                m |= lm
                if rel == 2 and i != letters[-1][0]:                       # lądowanie litery: iskry i pył przy stopie
                    ys, xs = np.where(lm)
                    if len(xs):
                        fx, fy = xs.mean(), ys.max()
                        for s in (-1, 1):
                            P.add('spark', fx + s * 3, fy, vx=s * rs.uniform(1.2, 2.4), vy=-rs.uniform(0.3, 1.2), g=0.2, life=rs.randint(5, 8), cols=GSPK, size=1, layer=2)
                        P.add('star', fx, fy - 2, life=5, cols=[(255, 255, 255), r[3]], size=4, layer=2)
        glint = X0 + (X1 - X0 + 30) * (f - HIT2 - 10) / 9.0 if HIT2 + 10 <= f < HIT2 + 19 else None
        T = style_text(m, 3, res, phase=f // 4, glint=glint, flash=BONEHI if hot else None, yr=yr)
        over(B, T)

        # ---- cząstki
        if f == 2:                                                         # uderzenie tabliczki (hit_frame)
            P.add('ring', ccx, ccy, vx=3.6, vy=1.3, life=8, cols=[BONEHI, GOLD[5], r[3], r[2]], size=hw * 0.85, ry0=hh * 0.9, layer=0)
            for i in range(12):
                a = rs.uniform(0, 2 * math.pi); sp_ = rs.uniform(1.5, 3.8)
                P.add('chip', ccx + math.cos(a) * hw * 0.85, ccy + math.sin(a) * hh * 0.7, vx=math.cos(a) * sp_, vy=math.sin(a) * sp_ * 0.7 - 1.2, g=0.34, life=rs.randint(10, 16), cols=[BLACK, hx('#4b4a5a'), hx('#8a889c')], size=rs.choice([2, 3]), layer=2, delay=1)
        if 3 <= f <= 6:
            nx, ny = wd.xf(nails, cx, cy)[f - 3]
            P.add('star', nx, ny, life=6, cols=[(255, 255, 255), GOLD[5]], size=5, layer=2)
        if f == HIT2:                                                      # drugie uderzenie: ostatnia litera
            for i in range(30):
                a = 2 * math.pi * i / 30 + rs.uniform(-0.06, 0.06)
                P.add('ray', ccx, ccy, ang=a, r0=hw * 0.95 + rs.uniform(-4, 8), sp=rs.uniform(3, 6), len=rs.uniform(14, 30), flat=0.5, life=rs.randint(5, 8), cols=[BONEHI, GOLD[5], r[3], r[2]], size=2, layer=0)
            for v, life in ((5.0, 8), (3.0, 11), (1.8, 14)):
                P.add('ring', ccx, ccy, vx=v, vy=v * 0.38, life=life, cols=[BONEHI, r[4], r[3], r[2]], size=hw * 0.95, ry0=hh, layer=0)
            for i in range(20):
                a = rs.uniform(0, 2 * math.pi); sp_ = rs.uniform(1.8, 4.6)
                P.add('chip', ccx + math.cos(a) * hw * 0.9, ccy + math.sin(a) * hh * 0.8, vx=math.cos(a) * sp_, vy=math.sin(a) * sp_ * 0.7 - 1.6, g=0.34, life=rs.randint(12, 22), cols=[BLACK, GOLD[3], GOLD[5]] if i % 2 else [BLACK, hx('#4b4a5a'), hx('#8a889c')], size=rs.choice([2, 3, 3]), layer=2, delay=1)
            for i in range(18):
                a = rs.uniform(0, 2 * math.pi); sp_ = rs.uniform(2.5, 6.0)
                P.add('spark', ccx + math.cos(a) * hw * 0.9, ccy + math.sin(a) * hh * 0.6, vx=math.cos(a) * sp_, vy=math.sin(a) * sp_ * 0.6, g=0.16, drag=0.9, life=rs.randint(8, 15), cols=SPK, size=2, layer=2, delay=1)
            if kind == 'blood':
                for i in range(34):
                    a = rs.uniform(-1.6, 1.6); sp_ = rs.uniform(2.8, 6.4)
                    P.add('drop', ccx + rs.uniform(-hw * 0.9, hw * 0.9), ccy, vx=math.sin(a) * sp_ * 1.3, vy=-math.cos(a) * sp_, g=0.36, life=rs.randint(14, 26), cols=DROP, size=rs.choice([2, 3, 3, 4]), layer=2 if i % 2 else 0, delay=1)
            elif kind == 'souls':
                for i in range(12):
                    P.add('wisp', X0 + (X1 - X0) * (i + 0.5) / 12, Y0 + rs.uniform(0, 6), vx=rs.uniform(-0.6, 0.6), vy=-rs.uniform(1.3, 2.4), life=rs.randint(14, 22), cols=WSP, size=2, layer=2, ph=rs.randint(9), wob=1.2)
            elif kind == 'sand':
                for s in (-1, 1):
                    P.add('puff', ccx + s * (hw + 4), ccy + 4, vx=s * 1.8, drag=0.86, life=18, cols=[r[2], r[4]], size=6, r1=16, layer=0)
                for i in range(26):
                    P.add('grain', rs.uniform(X0 + 4, X1 - 4), Y0 + 4, vx=rs.uniform(-1.4, 1.4), vy=-rs.uniform(1.2, 3.4), g=0.26, life=rs.randint(12, 20), cols=SANDC, ci=i, layer=2)
            else:
                for i in range(6):
                    P.add('star', X0 + (X1 - X0) * rs.rand(), Y0 + (Y1 - Y0) * rs.rand(), life=9, cols=[BONEHI, r[3]], size=rs.choice([4, 5, 6]), layer=2, delay=rs.randint(0, 4))
        if HIT2 + 3 <= f < ex0:                                            # trwanie: zasób dalej „żyje”
            if kind == 'blood' and f % 4 == 1:
                for x, y in edge_points(p0, 'bottom', 2, rs): P.add('drop', x, y + 4, g=0.26, life=16, cols=DROP, size=rs.choice([2, 3]), layer=2, hang=5)
            elif kind == 'souls' and f % 2 == 0:
                for x, y in edge_points(p0, 'top', 2, rs): P.add('wisp', x, y - 4, vy=-rs.uniform(0.9, 1.7), life=rs.randint(10, 16), cols=WSP, size=rs.choice([1, 2]), layer=2, ph=rs.randint(9), wob=1.0)
            elif kind == 'sand':
                for s in (-1, 1):
                    P.add('grain', ccx + s * (hw - 6), Y1 - 6, vx=s * rs.uniform(0, 0.3), vy=rs.uniform(0.2, 1), g=0.25, life=rs.randint(10, 15), cols=SANDC, ci=f, layer=2)
            elif kind == 'seal' and f % 3 == 0:
                x, y = edge_points(p0, 'top' if f % 2 else 'bottom', 1, rs)[0]
                P.add('star', x, y + (-4 if f % 2 else 4), life=8, cols=[BONEHI, r[3]], size=rs.choice([3, 4, 5]), layer=2)
            if f in (HIT2 + 9, HIT2 + 21): P.add('ring', ccx, ccy, vx=1.6, vy=0.6, life=11, cols=[r[3], r[2], r[1]], size=hw + 6, ry0=hh, layer=0)

        # ---- znikanie
        if f >= ex0:
            j = f - ex0; k = (j + 1) / (n - ex0)
            Bx = _exit(kind, B, k, j, noise, cols_n, r)
            if kind == 'blood' and j in (2, 4, 6):
                for x, y in edge_points(whole0, 'bottom', 4, rs): P.add('drop', x, y + 4 * k, vy=1 + 2 * k, g=0.3, life=n - f + 1, cols=DROP, size=2, layer=2)
            if kind == 'souls' and j % 2 == 0:
                for x, y in edge_points(whole0, 'top', 3, rs): P.add('wisp', x, y + rs.randint(0, 8), vy=-rs.uniform(1.2, 2.0), life=n - f + 1, cols=WSP, size=2, layer=2, ph=rs.randint(9), wob=1.0)
            B = np.zeros_like(B) if (j in (1, 3) and kind != 'seal') else Bx

        # ---- złożenie
        P.step()
        if HIT2 <= f < HIT2 + 10:                                          # rozbłysk za literami
            j = f - HIT2
            ro = hw * (1.05 + 0.03 * j) if j < 4 else hw * (1.17 - 0.07 * (j - 4))
            star_burst(F, ccx, ccy, ro, hw * 0.7, 12, 0.42,
                       [BONEHI if j < 2 else r[4], r[3] if j < 4 else r[2]], max(0.15, 1.0 - j * 0.1), off=(j % 2) * math.pi / 12)
        if HIT2 + 1 <= f < HIT2 + 12:                                      # echo: kontury napisu i tabliczki rozchodzą się
            for e_off in (0, 3, 6):
                a = f - HIT2 - 1 - e_off
                if not 0 <= a < 6: continue
                s2 = 1.0 + 0.07 * (a + 1)
                gm = wd.render(fw, fh, cx, cy, scale=s2) | wd.render_polys(fw, fh, cx, cy, [body_pl], convex=False, scale=s2)
                ring = dil(gm, 1) & ~gm
                yy, xx = np.mgrid[:fh, :fw]
                pat = BAYER[yy % 4, xx % 4] < (1.0 - a * 0.16)
                F[ring & pat & (F[..., 3] == 0)] = (r[4] if a < 2 else r[3] if a < 4 else r[2]) + (255,)
        P.draw(F, 0)
        if flash is None and f < ex0 and f >= 3:
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            rad = 3 + (1 if (f // 4) % 2 else 0)
            g1 = dil(al, rad) & ~al; g2 = dil(al, rad + 2) & ~dil(al, rad)
            F[g1 & ((xx + yy) % 2 == 0) & (F[..., 3] == 0)] = r[2] + (255,)
            F[g2 & (xx % 2 == 0) & (yy % 2 == (f // 4) % 2) & (F[..., 3] == 0)] = r[1] + (255,)
            if Spk.any(): spike_glow(F, Spk, res, f)
        if f in (2, HIT2):                                                 # biała klatka: aureola
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            F[dil(al, 5) & ~al] = BONEHI + (255,)
            F[dil(al, 10) & ~dil(al, 5) & ((xx + yy) % 2 == 0)] = BONE + (255,)
            F[dil(al, 15) & ~dil(al, 10) & (xx % 2 == 0) & (yy % 2 == 0)] = GOLD[4] + (255,)
        over(F, B)
        P.draw(F, 2)
        if f == HIT2 + 14:
            static = np.zeros_like(F)
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            static[(dil(al, 3) & ~al) & ((xx + yy) % 2 == 0)] = r[2] + (255,)
            if Spk.any(): spike_glow(static, Spk, res, f)
            over(static, B)
        frames.append(F)
    # zaczepy dla kodu (px grafiki względem środka klatki = anchor)
    ys, xs = np.where(p0)
    ys_s = np.where(wd.render_polys(fw, fh, cx, cy, [pl for pl, _ in bot_sp], convex=True).any(1))[0]
    pl_r = xs.max(); pl_t = ys.min(); bottom = max(ys.max(), ys_s.max() if len(ys_s) else 0)
    ax, ay = fw // 2, fh // 2
    meta = dict(text=txt, level=4, resource=res, kind='line', frame_w=fw, frame_h=fh, frames=n, fps=G.FPS, hit_frame=2,
                hit2_frame=HIT2, exit_frame=ex0, static_frame=HIT2 + 14, duration=round(n / G.FPS, 3), loop=False,
                text_w_px=int(round(wd.w_px)), cap_px=wd.cap, anchor_in_frame=[ax, ay],
                plate_w_px=int(xs.max() - xs.min() + 1),
                stamp_at=[int(pl_r - ax - 4), int(pl_t - ay + 2)],
                amount_at=[0, int(bottom - ay + 4)],
                letter_frames=[start[i] + 2 for i, _ in letters])
    return frames, meta, static


# ------------------------------------------------------------------ pieczęć „×N”
def badge_mask(fw, fh, cx, cy, rx, ry, sc, rot, k=10):
    pts = []
    a0 = math.radians(rot)
    for i in range(2 * k):
        a = math.pi * i / k + a0 + math.pi / (2 * k); rr = 1.0 if i % 2 == 0 else 0.8
        pts.append((cx + math.cos(a) * rx * rr * sc, cy + math.sin(a) * ry * rr * sc))
    m = np.zeros((fh * 6, fw * 6), np.uint8)
    cv2.fillPoly(m, [(np.array(pts) * 6).astype(np.int32)], 255)
    return m.reshape(fh, 6, fw, 6).mean((1, 3)) > 127


def make_mult(nv, seed=9):
    res = 'blood'; r = R[res]
    wd = Word('×%d' % nv, 36, 0.0)
    n, ex0 = NM, EXM
    rx, ry = wd.w_px / 2 + 13, wd.h_px / 2 + 13
    fw = int(math.ceil(2 * rx * 1.6 + 40)); fw += fw % 2
    fh = int(math.ceil(2 * ry * 1.6 + 40)); fh += fh % 2
    cx, cy = fw // 2, fh // 2
    rs = np.random.RandomState(seed * 17 + nv)
    P = Parts(seed + nv)
    m0 = wd.render(fw, fh, cx, cy); ys0 = np.where(m0.any(1))[0]; yr = (ys0.min(), ys0.max())
    noise = rs.rand(fh, fw); cols_n = np.repeat(rs.rand(fw // 2 + 1), 2)[:fw] ** 2
    SPK = [BONEHI, r[4], r[3], r[2], r[1]]
    frames = []; static = None
    for f in range(n):
        F = np.zeros((fh, fw, 4), np.uint8)
        sc = [1.6, 1.25, 0.9, 1.07, 0.98, 1.0][min(f, 5)]
        rot = [-16, -9, 0, 2, 0][min(f, 4)]
        if f in (14, 15): sc = 1.06                                        # „tyk” licznika
        flash = BLACK if f == 0 else (BONEHI if f == 2 else None)
        ox, oy = [(0, 0), (0, 0), (0, 0), (2, 1), (-2, -1), (1, 0), (0, 0)][min(f, 6)]
        bm = badge_mask(fw, fh, cx + ox, cy + oy, rx, ry, sc, rot)
        m = wd.render(fw, fh, cx + ox, cy + oy, scale=sc, rot=rot)
        B = np.zeros_like(F)
        over(B, style_plaque(bm, res, flash=flash, shimmer=(cx - rx + (f - 6) * 9) if 6 <= f < 20 else None))
        if flash is None: fill_enamel(B, bm, res)
        if flash is None:
            over(B, style_text(m, 3, res, phase=f // 4, glint=(cx - rx + (f - 18) * 10) if 18 <= f < 26 else None, yr=yr))
        if f == 2:
            P.add('ring', cx, cy, vx=3.0, vy=2.6, life=8, cols=[BONEHI, r[4], r[3], r[2]], size=rx * 0.8, ry0=ry * 0.8, layer=0)
            for i in range(12):
                a = 2 * math.pi * i / 12 + rs.uniform(-0.1, 0.1); sp_ = rs.uniform(2.6, 4.2)
                P.add('spark', cx + math.cos(a) * rx * 0.9, cy + math.sin(a) * ry * 0.9, vx=math.cos(a) * sp_, vy=math.sin(a) * sp_, g=0.15, drag=0.9, life=rs.randint(7, 12), cols=SPK, size=2, layer=2)
            for i in range(8):
                a = rs.uniform(0, 2 * math.pi); sp_ = rs.uniform(1.4, 3.2)
                P.add('chip', cx + math.cos(a) * rx, cy + math.sin(a) * ry, vx=math.cos(a) * sp_, vy=math.sin(a) * sp_ - 1, g=0.3, life=rs.randint(10, 16), cols=[BLACK, GOLD[3], GOLD[5]], size=2, layer=2, delay=1)
        if f in (14, 26): P.add('star', cx + rx * 0.7, cy - ry * 0.6, life=8, cols=[(255, 255, 255), r[3]], size=5, layer=2)
        if f >= ex0:
            j = f - ex0; k = (j + 1) / (n - ex0)
            B = exit_seal(B, k, j, r)
        P.step(); P.draw(F, 0)
        if f == 2:
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            F[dil(al, 4) & ~al] = BONEHI + (255,)
            F[dil(al, 8) & ~dil(al, 4) & ((xx + yy) % 2 == 0)] = BONE + (255,)
        elif 3 <= f < ex0:
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            F[(dil(al, 2) & ~al) & ((xx + yy + f // 4) % 2 == 0) & (F[..., 3] == 0)] = r[2] + (255,)
        over(F, B); P.draw(F, 2)
        if f == STM:
            static = np.zeros_like(F); over(static, B)
        frames.append(F)
    meta = dict(text='×%d' % nv, level=0, resource='mult', kind='mult', value=nv, frame_w=fw, frame_h=fh, frames=n,
                fps=G.FPS, hit_frame=2, exit_frame=ex0, static_frame=STM, duration=round(n / G.FPS, 3), loop=False,
                text_w_px=int(round(wd.w_px)), cap_px=wd.cap, anchor_in_frame=[fw // 2, fh // 2],
                badge_w_px=int(round(2 * rx)))
    return frames, meta, static


# ------------------------------------------------------------------ seria
def draw_link(F, x, y, side):
    """Ogniwo łańcucha: side=True – widziane z boku (owal 7×5), False – z krawędzi (belka 7×2)."""
    x, y = x - x % 2, y - y % 2                                            # siatka 2×2 (krok palety)
    if side:
        rect(F, x - 8, y - 6, 16, 12, BLACK); rect(F, x - 6, y - 4, 12, 8, hx('#d6453c')); rect(F, x - 2, y - 2, 4, 4, BLACK)
        rect(F, x - 6, y - 4, 10, 2, hx('#fff0b0')); rect(F, x - 6, y + 2, 12, 2, hx('#6e1719'))
    else:
        rect(F, x - 8, y - 4, 16, 8, BLACK); rect(F, x - 6, y - 2, 12, 4, hx('#ac1717')); rect(F, x - 6, y - 2, 10, 2, hx('#f0806a'))


def make_streak(txt, seed=7):
    res = 'blood'; r = R[res]
    wd = Word(txt, 28, 0.0)
    n, ex0 = NS, EXS
    NL = 4                                                                 # ogniw na stronę
    mx, mt, mb = 40 + NL * 13, 32, 36
    fw = int(math.ceil(wd.w_px * 1.28 * 0.92 + 2 * mx)); fw += fw % 2
    fh = int(math.ceil(wd.h_px + mt + mb)); fh += fh % 2
    cx, cy = fw // 2, fh // 2 - (mb - mt) // 2
    rs = np.random.RandomState(seed * 7 + len(txt))
    P = Parts(seed + 70)
    m0 = wd.render(fw, fh, cx, cy); ys0 = np.where(m0.any(1))[0]; yr = (ys0.min(), ys0.max())
    xs0 = np.where(m0.any(0))[0]; X0, X1 = xs0.min(), xs0.max(); ccy = (ys0.min() + ys0.max()) / 2
    links = []
    frames = []; static = None
    for f in range(n):
        F = np.zeros((fh, fw, 4), np.uint8)
        sc = [1.3, 1.12, 0.95, 1.04, 1.0][min(f, 4)]
        rot = [5, 4, 0, -2, 1, 0][min(f, 5)]
        sy = [1, 1, 0.9, 1.05, 1.0][min(f, 4)]
        flash = BONEHI if f == 0 else None
        m = wd.render(fw, fh, cx, cy, scale=sc, rot=rot, sy=sy)
        B = np.zeros_like(F)
        glint = X0 + (X1 - X0 + 30) * (f - 12) / 8.0 if 12 <= f < 21 else None
        over(B, style_text(m, 2, res, phase=f // 3, glint=glint, flash=flash, yr=yr))
        # łańcuchy: od kl. 2 po jednym ogniwie na stronę na klatkę, grzechoczą co 3 klatki
        C = np.zeros_like(F)
        if f < ex0:
            nl = 0 if f < 2 else min(NL, f - 1)
            for s in (-1, 1):
                x_end = (X0 - 5) if s < 0 else (X1 + 5)
                for i in range(nl):
                    rat = ((f // 3 + i) % 2) if f >= 2 + NL else 0
                    draw_link(C, x_end + s * (i * 13 + 8), int(ccy + 1 + (rat if i % 2 else -rat)), i % 2 == 0)
        if f >= ex0:
            j = f - ex0; k = (j + 1) / (n - ex0)
            B = exit_seal(B, k, j, r)
            if j == 0:                                                     # łańcuchy pękają i spadają
                for s in (-1, 1):
                    x_end = (X0 - 5) if s < 0 else (X1 + 5)
                    for i in range(NL):
                        P.add('chip', x_end + s * (i * 13 + 8), ccy, vx=s * rs.uniform(0.4, 2.2), vy=-rs.uniform(0.5, 2.0), g=0.35, life=n - f + 1, cols=[BLACK, hx('#4b4a5a'), hx('#b8b4c4')], size=3, layer=2)
        if f == 2:
            P.add('ring', (X0 + X1) / 2, ccy, vx=2.4, vy=0.9, life=8, cols=[BONEHI, r[4], r[3], r[2]], size=(X1 - X0) * 0.45, ry0=(yr[1] - yr[0]) * 0.6, layer=0)
            for s in (-1, 1):
                for i in range(4):
                    P.add('spark', (X0 if s < 0 else X1) + s * 4, ccy, vx=s * rs.uniform(2, 4), vy=rs.uniform(-1.5, 1), g=0.15, life=rs.randint(6, 10), cols=[BONEHI, hx('#d8d4e0'), hx('#8a889c')], size=1, layer=2)
        if 3 <= f <= 2 + NL:                                               # brzęk dopinanego ogniwa
            for s in (-1, 1):
                x_end = (X0 - 5) if s < 0 else (X1 + 5)
                P.add('star', x_end + s * ((f - 3) * 13 + 8), ccy + 1, life=4, cols=[(255, 255, 255), hx('#d8d4e0')], size=3, layer=2)
        P.step(); P.draw(F, 0)
        if 3 <= f < ex0:
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            F[(dil(al, 2) & ~al) & ((xx + yy) % 2 == 0) & (F[..., 3] == 0)] = r[2] + (255,)
        over(F, C); over(F, B); P.draw(F, 2)
        if f == STS:
            static = np.zeros_like(F); over(static, C); over(static, B)
        frames.append(F)
    meta = dict(text=txt, level=0, resource='streak', kind='streak', frame_w=fw, frame_h=fh, frames=n, fps=G.FPS,
                hit_frame=2, exit_frame=ex0, static_frame=STS, duration=round(n / G.FPS, 3), loop=False,
                text_w_px=int(round(wd.w_px)), cap_px=wd.cap, anchor_in_frame=[fw // 2, fh // 2],
                stamp_at=[int(X1 + 5 + NL * 13 - fw // 2 - 10), int(ccy - fh // 2 - 2)])
    return frames, meta, static


# ------------------------------------------------------------------ zapis + paleta
def _paleta():
    sys.path.insert(0, os.path.join(HERE, '..', '..'))
    argv = sys.argv; sys.argv = ['x']
    import reels_bonus_paleta as PAL
    sys.argv = argv
    return PAL


def emit(frames, meta, static, sub, name, metas, panel_y):
    PAL = _paleta()
    for d in (os.path.join(ORIG, sub), os.path.join(ORIG, 'static', sub), os.path.join(ANIM, sub), os.path.join(ANIM, 'static', sub)):
        os.makedirs(d, exist_ok=True)
    o_tape = os.path.join(ORIG, sub, name + '.png'); o_stat = os.path.join(ORIG, 'static', sub, name + '.png')
    cols, rows = save_tape(frames, o_tape)
    Image.fromarray(static, 'RGBA').save(o_stat)
    fr = (meta['frame_w'], meta['frame_h'])
    PAL.process_text(o_tape, fr, os.path.join(ANIM, sub, name + '.png'))
    PAL.process_text(o_stat, fr, os.path.join(ANIM, 'static', sub, name + '.png'))
    meta.update(file='tasmy/%s/%s.png' % (sub, name), static='statyczne/%s/%s.png' % (sub, name), grid=[cols, rows],
                lang=None if sub == 'mult' else sub, scale=G.PXS, screen_anchor=[G.ANCHOR_X, panel_y],
                panel_anchor=[259, panel_y], mem_mb=round(cols * rows * fr[0] * fr[1] * 4 / 2 ** 20, 2))
    metas['%s/%s' % (sub, name)] = meta
    print(name, sub, fr, cols, rows, meta['mem_mb'], 'MB', 'hit2=%s' % meta.get('hit2_frame', '-'))


def build():
    path = os.path.join(HERE, 'tasmy.json')
    metas = json.load(open(path, encoding='utf-8'))
    metas = {k: v for k, v in metas.items() if v.get('kind', 'line') == 'line' and v['level'] <= 3}
    for lang_i, lang in enumerate(('pl', 'en')):
        for res, words in WORDS4.items():
            txt = words[lang_i]
            fr, meta, st = make4(txt, res, seed=4 + list(R).index(res))
            emit(fr, meta, st, lang, 'okrzyk_4_%s_%s' % (res, slug(txt)), metas, ANCHOR_Y4)
        txt = STREAK[lang_i]
        fr, meta, st = make_streak(txt)
        emit(fr, meta, st, lang, 'okrzyk_streak_%s' % slug(txt), metas, ANCHOR_YS)
    for nv in MULTS:
        fr, meta, st = make_mult(nv)
        emit(fr, meta, st, 'mult', 'okrzyk_mult_x%d' % nv, metas, ANCHOR_Y4)
    json.dump(metas, open(path, 'w'), ensure_ascii=False, indent=1)


# ------------------------------------------------------------------ arkusz kontrolny + GIF (z gotowych taśm w assets)
def _tape(meta):
    sub = meta['file'].split('/')[1]
    A = np.asarray(Image.open(os.path.join(ANIM, sub, os.path.basename(meta['file']))).convert('RGBA'))
    fw, fh = meta['frame_w'], meta['frame_h']; c = meta['grid'][0]
    return [A[(i // c) * fh:(i // c + 1) * fh, (i % c) * fw:(i % c + 1) * fw] for i in range(meta['frames'])]


def sheet(out_png, out_gif=None):
    from PIL import ImageDraw, ImageFont
    font = ImageFont.truetype(os.path.join(REPO, 'assets', 'fonts', 'BTSilkscreenPL.ttf'), 16)
    metas = json.load(open(os.path.join(HERE, 'tasmy.json'), encoding='utf-8'))
    BG = (27, 26, 29, 255)
    rows = []
    keys = [k for k in metas if k.startswith('pl/okrzyk_4') or k.startswith('pl/okrzyk_streak')] + \
           ['mult/okrzyk_mult_x2', 'mult/okrzyk_mult_x3', 'mult/okrzyk_mult_x7'] + \
           [k for k in metas if k.startswith('en/okrzyk_4_blood') or k.startswith('en/okrzyk_streak')] + \
           ['pl/okrzyk_3_blood_rzez', 'pl/okrzyk_1_blood_ciach']
    for k in keys:
        m = metas[k]; fr = _tape(m)
        picks = sorted(set([0, 2, m.get('hit2_frame', 3) - 3, m.get('hit2_frame', 3), m.get('hit2_frame', 3) + 2,
                            m.get('hit2_frame', 3) + 6, m['static_frame'], m['exit_frame'] + 2, m['exit_frame'] + 6]))
        picks = [p for p in picks if 0 <= p < m['frames']]
        cells = [np.asarray(Image.fromarray(fr[p]).resize((m['frame_w'] * 2, m['frame_h'] * 2), Image.NEAREST)) for p in picks]
        W = sum(c.shape[1] for c in cells) + 8 * len(cells); H = max(c.shape[0] for c in cells) + 24
        row = Image.new('RGBA', (W, H), BG); d = ImageDraw.Draw(row); d.fontmode = '1'
        x = 0
        for p, c in zip(picks, cells):
            row.alpha_composite(Image.fromarray(c), (x, 24)); d.text((x + 2, 2), '%s kl.%d' % (k.split('/')[1], p), font=font, fill=(243, 216, 216))
            x += c.shape[1] + 8
        rows.append(row)
    Wt = max(r.width for r in rows); Ht = sum(r.height + 6 for r in rows)
    S = Image.new('RGBA', (min(Wt, 6000), Ht), BG); y = 0
    for r in rows: S.alpha_composite(r.crop((0, 0, min(r.width, S.width), r.height)), (0, y)); y += r.height + 6
    S.save(out_png); print('arkusz', out_png, S.size)
    if out_gif:
        # GIF: na ciemnym tle w skali ekranu: CIACH → RZEŹ → MASAKRA ×2 → SERIA ×3 (kolejno, 30 kl./s)
        seq = [('pl/okrzyk_1_blood_ciach', None), ('pl/okrzyk_3_blood_rzez', None), ('pl/okrzyk_4_blood_masakra', 'mult/okrzyk_mult_x2'),
               ('pl/okrzyk_4_souls_meka', None), ('pl/okrzyk_4_sand_wieki', None), ('pl/okrzyk_4_seal_wyrok', None),
               ('pl/okrzyk_streak_seria', 'mult/okrzyk_mult_x3')]
        CW, CH = 820, 380; out = []
        for key, st in seq:
            m = metas[key]; fr = _tape(m); stf = _tape(metas[st]) if st else None; sm = metas[st] if st else None
            t0 = (m.get('hit2_frame', m['hit_frame']) + 4)
            for i in range(m['frames'] + 6):
                C = Image.new('RGBA', (CW, CH), BG)
                if i < m['frames']:
                    a = Image.fromarray(fr[i]).resize((m['frame_w'] * 2, m['frame_h'] * 2), Image.NEAREST)
                    C.alpha_composite(a, (CW // 2 - m['frame_w'], CH // 2 - m['frame_h']))
                if stf and t0 <= i < t0 + sm['frames'] and i < m['frames']:
                    a = Image.fromarray(stf[i - t0]).resize((sm['frame_w'] * 2, sm['frame_h'] * 2), Image.NEAREST)
                    sx, sy = m['stamp_at']
                    C.alpha_composite(a, (CW // 2 + sx * 2 - sm['frame_w'], CH // 2 + sy * 2 - sm['frame_h']))
                if 'amount_at' in m and m['hit2_frame'] + 2 <= i < m['exit_frame']:
                    d = ImageDraw.Draw(C); d.fontmode = '1'
                    ax, ay = m['amount_at']; f2 = ImageFont.truetype(os.path.join(REPO, 'assets', 'fonts', 'BTSilkscreenPL.ttf'), 24)
                    d.text((CW // 2 + ax * 2 - 40, CH // 2 + ay * 2), '+30', font=f2, fill=(243, 216, 216))
                out.append(C.convert('RGB'))
        out[0].save(out_gif, save_all=True, append_images=out[1:], duration=33, loop=0)
        print('gif', out_gif, len(out))


if __name__ == '__main__':
    mode = sys.argv[1] if len(sys.argv) > 1 else 'build'
    if mode == 'sheet':
        sheet(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
    else:
        build()
