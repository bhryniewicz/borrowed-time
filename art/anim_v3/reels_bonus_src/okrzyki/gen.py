#!/usr/bin/env python3
"""Okrzyki nad maszyną (zwykłe wygrane na linii) – generator taśm, wersji statycznych, arkuszy i podglądów.
Uruchom: python3 gen.py            (wszystko: taśmy + statyczne + meta + arkusze + filmy)
         python3 gen.py tapes      (tylko taśmy/statyczne/meta)
         python3 gen.py preview    (tylko arkusze i filmy z gotowych taśm)
1 px grafiki = 2 px ekranu (skaluj x2 NEAREST). 30 kl./s."""
import os, sys, math, json, subprocess, shutil
import numpy as np, cv2
from PIL import Image
import font as FT
from font import Word

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = HERE + '/tasmy'; STAT = HERE + '/statyczne'; TMP = HERE + '/tmp'
FPS = 30; PXS = 2
# nagranie gry tylko do podglądów (nie jest w repo; dawniej scratchpad sesji gra_v3/automat_gra_v3.mp4)
GAME = os.environ.get('BT_SHOUTS_GAME', '')
PANEL_X = 1401; ANCHOR_X = PANEL_X + 259
ANCHOR_Y = {1: 181, 2: 172, 3: 156}          # środek klatki taśmy na ekranie (px ekranu)

def hx(c): c = c.lstrip('#'); return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
BLACK = hx('#0d0c0f'); BONE = hx('#f3d8d8'); BONEHI = hx('#fff6ee'); SHADOW = hx('#2a1517')
R = {k: [hx(c) for c in v] for k, v in {
    'blood': ['#2e0f13', '#6e1719', '#ac1717', '#d6453c', '#f0806a'],
    'souls': ['#123a2a', '#1f6e48', '#35b06a', '#6fe09a', '#c9f0c0'],
    'sand':  ['#3e2a14', '#7a5420', '#c07a22', '#e8a83a', '#fbd35a'],
    'seal':  ['#24123a', '#4a2278', '#7a3cc0', '#a86ae8', '#dcc0ff'],
    'survivor': ['#24232a', '#4f8a4c', '#9ad37f', '#d8b5b5', '#f3d8d8'],   # Ocalony: blada łaska + kość (17.12.2026)
}.items()}
GOLD = [hx(c) for c in ['#35241a', '#64431f', '#93692b', '#c0963f', '#e4c877', '#fff0b0']]
BANDS3 = {k: [hx(c) for c in v] for k, v in {
    'blood': ['#fff0b0', '#f6d86a', '#e8a83a', '#d6453c', '#ac1717'],
    'souls': ['#f8fbf0', '#c9f0c0', '#6fe09a', '#35b06a', '#1f6e48'],
    'sand':  ['#fff6ee', '#fff0b0', '#fbd35a', '#e8a83a', '#c07a22'],
    'seal':  ['#fff6ee', '#dcc0ff', '#a86ae8', '#7a3cc0', '#4a2278'],
    'survivor': ['#fff6ee', '#f3d8d8', '#d8b5b5', '#9ad37f', '#4f8a4c'],
}.items()}

# (poziom, zasób) -> (PL, EN)
WORDS = {
    (1, 'blood'): ('CIACH!', 'SLICE!'), (1, 'souls'): ('JĘK', 'GROAN'), (1, 'sand'): ('ZIARNKO', 'A GRAIN'),
    (2, 'blood'): ('CHLUST!', 'GUSH!'), (2, 'souls'): ('LAMENT', 'LAMENT'), (2, 'sand'): ('ODDECH', 'BREATHER'),
    (3, 'blood'): ('RZEŹ!', 'CARNAGE!'), (3, 'souls'): ('SKOWYT!', 'HOWL!'), (3, 'sand'): ('ZWŁOKA!', 'REPRIEVE!'),
    (3, 'seal'): ('SĄD!', 'JUDGEMENT!'),
    (3, 'survivor'): ('OCALONY!', 'SAVED!'),     # linia Ocalonych (uratowana ofiara) – 17.12.2026
}
NFR = {1: 27, 2: 36, 3: 48}                   # 0,9 s / 1,2 s / 1,6 s
EXIT = {1: 19, 2: 27, 3: 38}                  # pierwsza klatka znikania
HIT = {1: 2, 2: 2, 3: 2}
STATIC_F = {1: 6, 2: 11, 3: 32}
CAP = {1: 16, 2: 22, 3: 28}
RISE = {1: 0.5, 2: 0.75, 3: 1.0}
MARG = {1: (22, 20, 26), 2: (34, 30, 36), 3: (46, 36, 44)}     # x, góra, dół (px grafiki)

K4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8); K8 = np.ones((3, 3), np.uint8)
def dil(m, n=1, k=K8): return cv2.dilate(m.astype(np.uint8), k, iterations=n) > 0
def ero(m, n=1, k=K8): return cv2.erode(m.astype(np.uint8), k, iterations=n) > 0
def sh(m, dx, dy):
    o = np.zeros_like(m); h, w = m.shape[:2]
    ys0, ys1 = max(0, dy), min(h, h + dy); xs0, xs1 = max(0, dx), min(w, w + dx)
    o[ys0:ys1, xs0:xs1] = m[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]; return o
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def over(F, L):
    """Nałóż warstwę L (RGBA) na F (twarde krawędzie + półprzezroczysty cień)."""
    a = L[..., 3:4].astype(np.float32) / 255
    F[..., :3] = (L[..., :3] * a + F[..., :3] * (1 - a)).astype(np.uint8)
    F[..., 3] = np.maximum(F[..., 3], L[..., 3])


# ------------------------------------------------------------------ styl napisu i tabliczki
def style_text(m, lvl, res, phase=0, glint=None, flash=None, yr=None):
    h, w = m.shape; r = R[res]
    L = np.zeros((h, w, 4), np.uint8)
    if not m.any(): return L
    if lvl == 1:   o1 = dil(m, 1); o2 = dil(o1, 1, K4); rings = [(o2, r[1]), (o1, BLACK)]; sd = 2
    elif lvl == 2: o1 = dil(m, 2); o2 = dil(o1, 1); o3 = dil(o2, 1, K4); rings = [(o3, BLACK), (o2, r[2]), (o1, BLACK)]; sd = 2
    else:
        e = dil(m, 1, K4); o1 = dil(e, 2); o2 = dil(o1, 1, K4)
        rings = [(o2, r[2]), (o1, BLACK), (e, BONE)]; sd = 3
    outer = rings[0][0]
    if flash is not None:
        L[outer] = flash + (255,); return L
    L[sh(outer, sd, sd)] = SHADOW + (255 if lvl == 3 else 200,)
    for mk, c in rings: L[mk] = c + (255,)
    ys = np.where(m.any(1))[0]
    y0, y1 = yr if yr else (ys.min(), ys.max())
    if lvl == 1:   bands = [BONEHI, BONE, BONE, hx('#e6c6c6'), r[4]]
    elif lvl == 2: bands = [BONEHI, BONE, r[4], r[3], r[2]]
    else:          bands = BANDS3[res]
    n = len(bands)
    t = np.clip((np.arange(h) - y0) / max(1, y1 - y0 + 1), 0, 0.999)
    bi = (t * n).astype(int)
    per = max(6, (y1 - y0 + 1) // 2 + 1)
    stripe = ((np.arange(h) - y0 + phase) % per) < (1 if lvl == 1 else 2)
    bi2 = np.where(stripe, np.maximum(bi - 1, 0), bi)
    cols = np.array(bands, np.uint8)[bi2]
    cols[stripe & (bi == 0)] = (255, 255, 255)
    fill = np.repeat(cols[:, None, :], w, 1)
    L[m, :3] = fill[m]; L[m, 3] = 255
    top = m & ~(sh(m, 0, 1) & sh(m, 1, 0))
    bot = m & ~(sh(m, 0, -1) & sh(m, -1, 0)) & ~top
    L[bot, :3] = hx('#b18b8b') if lvl == 1 else r[1]
    if lvl > 1: L[top, :3] = (255, 255, 255) if lvl == 3 else BONEHI
    if glint is not None:
        xx, yy = np.meshgrid(np.arange(w), np.arange(h))
        d = xx + yy * 0.6 - glint
        g1 = m & (d >= 0) & (d < (3 if lvl == 3 else 2)); g2 = m & (d >= 5) & (d < 6)
        L[g1, :3] = (255, 255, 255); L[g2, :3] = hx('#fff0b0')
    return L


def plaque_polys(wd):
    """Tabliczka w j. kroju: prostokąt ze ściętymi rogami + kolec na każdym końcu; krawędzie rosną razem z napisem."""
    u = wd.unit; px = 3.1; py = 6.0 / u; c = 1.3; tip = 2.1
    x0, x1 = -px, wd.width + px
    def ry(x): return -(wd.rise_total / u) * ((x - 0) / max(0.1, wd.width)) + (wd.rise_total / u) * 0.0
    yt, yb = -FT.NH / 2 - py, 6 + FT.NH / 2 + py; ym = (yt + yb) / 2
    P = lambda x, y: (x, y + ry(x))
    body = [P(x0 + c, yt), P(x1 - c, yt), P(x1, yt + c), P(x1, ym - 1.2), P(x1 + tip, ym), P(x1, ym + 1.2), P(x1, yb - c),
            P(x1 - c, yb), P(x0 + c, yb), P(x0, yb - c), P(x0, ym + 1.2), P(x0 - tip, ym), P(x0, ym - 1.2), P(x0, yt + c)]
    nails = [P(x0 + 1.25, yt + 1.3), P(x1 - 1.25, yt + 1.3), P(x1 - 1.25, yb - 1.3), P(x0 + 1.25, yb - 1.3)]
    return body, nails


def style_plaque(p, res, flash=None, shimmer=None):
    h, w = p.shape; r = R[res]
    L = np.zeros((h, w, 4), np.uint8)
    if not p.any(): return L
    o = dil(p, 1)
    if flash is not None:
        L[o] = flash + (255,); return L
    L[sh(o, 3, 3)] = SHADOW + (190,)
    L[o] = BLACK + (255,)
    i2 = ero(p, 2); i3 = ero(p, 3)
    L[p] = hx('#170b0e') + (255,)
    xx, yy = np.meshgrid(np.arange(w), np.arange(h))
    ys = np.where(p.any(1))[0]; ymid = (ys.min() + ys.max()) // 2
    L[i3 & (yy > ymid) & ((xx + yy) % 2 == 0), :3] = r[0]
    L[i3 & (yy > ymid + 6) & ((xx + yy) % 2 == 1), :3] = r[0]
    L[i2 & ~i3, :3] = hx('#0d0c0f')
    edge = p & ~i2
    L[edge, :3] = GOLD[3]
    L[edge & ~sh(p, 0, 1), :3] = GOLD[5]; L[edge & ~sh(p, 1, 0), :3] = GOLD[4]
    L[edge & ~sh(p, 0, -1), :3] = GOLD[1]; L[edge & ~sh(p, -1, 0), :3] = GOLD[2]
    if shimmer is not None:
        d = xx + yy - shimmer
        L[edge & (d >= 0) & (d < 5), :3] = (255, 255, 255)
    return L


def draw_nail(F, x, y, big=False):
    x, y = int(round(x)), int(round(y))
    rect(F, x - 2, y - 2, 4, 4, BLACK); rect(F, x - 1, y - 1, 2, 2, GOLD[3]); pt(F, x - 1, y - 1, GOLD[5]); pt(F, x, y, GOLD[1])
    if big: rect(F, x - 1, y - 1, 2, 2, (255, 255, 255))


# ------------------------------------------------------------------ rysowanie drobiazgów
def pt(F, x, y, c, a=255):
    x, y = int(x), int(y)
    if 0 <= y < F.shape[0] and 0 <= x < F.shape[1]: F[y, x] = c + (a,)
def rect(F, x, y, w, h, c, a=255):
    x, y = int(x), int(y); x0, y0 = max(0, x), max(0, y); x1, y1 = min(F.shape[1], x + w), min(F.shape[0], y + h)
    if x1 > x0 and y1 > y0: F[y0:y1, x0:x1] = c + (a,)
def line(F, x0, y0, x1, y1, c, th=1):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / n; rect(F, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), th, th, c)


class Parts:
    def __init__(s, seed): s.p = []; s.rs = np.random.RandomState(seed)
    def add(s, kind, x, y, vx=0, vy=0, g=0, life=10, cols=None, size=1, layer=1, delay=0, **kw):
        d = dict(kind=kind, x=float(x), y=float(y), vx=vx, vy=vy, g=g, life=life, age=-delay, cols=cols, size=size, layer=layer, hist=[])
        d.update(kw); s.p.append(d)
    def step(s):
        for q in s.p:
            q['age'] += 1
            if q['age'] <= 0: continue
            if q.get('hang', 0) > 0: q['hang'] -= 1; continue
            q['hist'].append((q['x'], q['y']))
            q['vy'] += q['g']; q['vx'] *= q.get('drag', 1.0); q['vy'] *= q.get('dragy', 1.0)
            if q['kind'] == 'wisp': q['x'] += math.sin((q['age'] + q.get('ph', 0)) * 0.7) * q.get('wob', 0.8)
            q['x'] += q['vx']; q['y'] += q['vy']
        s.p = [q for q in s.p if q['age'] < q['life']]
    def draw(s, F, layer):
        for q in s.p:
            if q['layer'] != layer or q['age'] <= 0: continue
            k = q['kind']; x, y = q['x'], q['y']; c = q['cols']; fr = q['age'] / q['life']; ci = min(len(c) - 1, int(fr * len(c)))
            if k == 'drop':
                sz = q['size'] if fr < 0.75 else max(1, q['size'] - 1)
                sp = math.hypot(q['vx'], q['vy'])
                if sp > 1.2 and len(q['hist']) > 0:
                    hx_, hy_ = q['hist'][-1]; line(F, hx_, hy_, x, y, c[0], 1 if sz < 3 else 2)
                rect(F, round(x), round(y), sz, sz, c[1])
                if sz >= 2: pt(F, round(x), round(y), c[2]); rect(F, round(x) + sz - 1, round(y) + sz - 1, 1, 1, c[0])
                if q.get('hang', 0) > 0 and sz >= 2: rect(F, round(x), round(y) - 2, sz - 1, 2, c[1])
            elif k == 'spark':
                rect(F, round(x), round(y), q['size'] if fr < 0.5 else 1, 1, c[ci])
                if fr < 0.4 and q['hist']: hx_, hy_ = q['hist'][-1]; line(F, hx_, hy_, x, y, c[min(len(c) - 1, ci + 1)])
            elif k == 'star':
                arm = int(round(q['size'] * math.sin(fr * math.pi))); xi, yi = round(x), round(y)
                for d in range(1, arm + 1):
                    cc = c[1] if d > arm // 2 else c[0]
                    pt(F, xi + d, yi, cc); pt(F, xi - d, yi, cc); pt(F, xi, yi + d, cc); pt(F, xi, yi - d, cc)
                if arm > 0: pt(F, xi, yi, (255, 255, 255))
                if arm > 2: pt(F, xi + 1, yi + 1, c[1]); pt(F, xi - 1, yi - 1, c[1]); pt(F, xi + 1, yi - 1, c[1]); pt(F, xi - 1, yi + 1, c[1])
            elif k == 'wisp':
                hs = q['hist'][-10:]
                for i, (hx_, hy_) in enumerate(hs):
                    age = len(hs) - i
                    if age > 5 and (i + q['age']) % 2: continue
                    rect(F, round(hx_), round(hy_), 2 if (age < 3 and q['size'] > 1) else 1, 1, c[0] if age > 5 else (c[1] if age > 2 else c[2]))
                if fr < 0.8:
                    sz = q['size'] + 1; rect(F, round(x) - 1, round(y) - 1, sz, sz, c[2]); rect(F, round(x) - 1, round(y) - 2, sz - 1, 1, c[1])
                    rect(F, round(x), round(y), max(1, sz - 2), max(1, sz - 2), (255, 255, 255)); pt(F, round(x) - 1, round(y) - 1, c[3])
                else: pt(F, round(x), round(y), c[1])
            elif k == 'grain':
                fl = q.get('floor')
                if fl is not None and y > fl: q['y'] = y = fl; q['vy'] *= -0.35; q['vx'] *= 0.6
                rect(F, round(x), round(y), q['size'], q['size'], c[q.get('ci', 0) % len(c)] if fr < 0.8 else c[0])
            elif k == 'chip':
                sz = q['size']; a = (q['age'] // 2) % 2
                rect(F, round(x) - 1, round(y) - 1, sz + 2 - a, sz + 1 + a, BLACK)
                rect(F, round(x), round(y), sz - a, sz - 1 + a, c[1]); pt(F, round(x), round(y), c[2])
            elif k == 'puff':
                rad = q['size'] + (q.get('r1', q['size'] * 2) - q['size']) * (1 - (1 - fr) ** 2)
                yy, xx = np.ogrid[:F.shape[0], :F.shape[1]]
                dsk = ((xx - x) / 1.3) ** 2 + (yy - y) ** 2 <= rad * rad
                inner = ((xx - x) / 1.3) ** 2 + (yy - y) ** 2 <= (rad * 0.55) ** 2
                if fr < 0.35: pat = (xx + yy) % 2 == 0
                elif fr < 0.7: pat = ((xx % 2) == 0) & ((yy % 2) == 0)
                else: pat = ((xx % 4) == (q['age'] % 2) * 2) & ((yy % 4) == 0)
                F[dsk & pat & (F[..., 3] == 0)] = c[0] + (255,)
                if fr < 0.5: F[inner & pat & ((xx + 2 * yy) % 4 == 0)] = c[1] + (255,)
            elif k == 'ring':
                rx = q['size'] + q['vx'] * q['age']; ry = q.get('ry0', q['size'] * 0.5) + q['vy'] * q['age']
                n = int(2 * math.pi * max(rx, ry) / 2.2)
                for i in range(n):
                    if (i + q['age']) % (2 if fr < 0.5 else 3): continue
                    a = 2 * math.pi * i / n
                    pt(F, round(q['x'] + rx * math.cos(a)), round(q['y'] + ry * math.sin(a)), c[ci])
            elif k == 'ray':
                a = q['ang']; r0 = q['r0'] + q['sp'] * q['age']; ln = q['len'] * (1 - fr)
                ca, sa = math.cos(a), math.sin(a) * q.get('flat', 0.6)
                line(F, x + ca * r0, y + sa * r0, x + ca * (r0 + ln), y + sa * (r0 + ln), c[ci], q['size'] if fr < 0.5 else 1)
            elif k == 'slash':
                x1, y1 = q['x1'], q['y1']
                if q['age'] <= 1: line(F, x, y, x1, y1, BLACK, 4); line(F, x, y + 1, x1, y1 + 1, (255, 255, 255), 2)
                elif q['age'] == 2: line(F, x, y + 1, x1, y1 + 1, c[3], 2)
                else:
                    n = 14
                    for i in range(n):
                        if (i + q['age']) % 3 == 0: continue
                        t0, t1 = i / n, (i + 0.5) / n
                        line(F, x + (x1 - x) * t0, y + 1 + (y1 - y) * t0, x + (x1 - x) * t1, y + 1 + (y1 - y) * t1, c[2] if q['age'] < 5 else c[1], 1)


def edge_points(m, which, n, rs):
    """Losowe punkty na dolnej/górnej krawędzi maski."""
    cols = np.where(m.any(0))[0]
    if len(cols) == 0: return []
    out = []
    for x in rs.choice(cols, n):
        ys = np.where(m[:, x])[0]
        out.append((int(x), int(ys.max() if which == 'bottom' else ys.min())))
    return out


# ------------------------------------------------------------------ znikanie (na gotowym obrazie napisu)
def exit_blood(B, k, j, rs_cols, r):
    """Kropla w dół: kolumny spływają (nierówno), całość zjeżdża o 6 px grafiki, kolor przechodzi w krew."""
    h, w = B.shape[:2]; O = np.zeros_like(B)
    base = int(round(6 * k * k))
    for x in range(w):
        col = B[:, x]
        if not col[:, 3].any(): continue
        d = base + int(round(rs_cols[x] * 16 * k ** 2.2))
        d = min(d, h - 1)
        O[d:, x] = col[:h - d]
        # rozciągnięcie: dociągnij smugę od góry
        if d > base:
            ys = np.where(col[:, 3] > 0)[0]; ytop = ys.min()
            thin = (x % 2 == 0) or k < 0.6
            if thin: O[ytop + base:ytop + d, x] = r[2] + (255,)
    if k > 0.35:
        lit = (O[..., 3] > 0) & (O[..., :3].sum(-1) > 380)
        O[lit, :3] = r[4] if k < 0.7 else r[3]
    if k > 0.75:
        yy, xx = np.mgrid[:h, :w]
        O[(BAYER[yy % 4, xx % 4] < (k - 0.75) * 3.2)] = 0
    return O


def exit_souls(B, k, j, r):
    """Uniesienie: w górę o 6 px, falowanie wierszy, rozpad w ditheringu, blednięcie w zieleń dusz."""
    h, w = B.shape[:2]; O = np.zeros_like(B)
    dy = int(round(6 * k ** 1.4))
    for y in range(h):
        dx = int(round(math.sin(y / 2.6 + j * 1.1) * 3.2 * k))
        yy = y - dy - int(round((h - y) * 0.0))
        if 0 <= yy < h: O[yy] = np.roll(B[y], dx, 0)
    yy, xx = np.mgrid[:h, :w]
    if k > 0.3:
        lit = (O[..., 3] > 0) & (O[..., :3].sum(-1) > 200)
        O[lit, :3] = r[4] if k < 0.65 else r[3]
        drk = (O[..., 3] > 0) & ~lit; O[drk, :3] = r[0]
    O[(BAYER[(yy + j) % 4, xx % 4] < k ** 1.5 * 1.05)] = 0
    return O


def exit_sand(B, k, j, noise, r, parts=None):
    """Rozsypanie: litery kruszą się od lewej do prawej w ziarna, które spadają i znosi je w prawo."""
    h, w = B.shape[:2]; O = np.zeros_like(B)
    ys, xs = np.where(B[..., 3] > 0)
    if len(xs) == 0: return O
    x0, x1 = xs.min(), xs.max()
    rel = (xs - x0) / max(1, x1 - x0) * 0.55 + noise[ys, xs] * 0.35      # chwila uwolnienia 0..0,9
    t = (k - rel) * 9.0                                                   # „klatki" od uwolnienia
    free = t > 0
    keep = ~free
    O[ys[keep], xs[keep]] = B[ys[keep], xs[keep]]
    f = np.where(free)[0]
    sel = f[noise[ys[f], xs[f]] * 7 % 1 < np.clip(1.1 - t[f] / 9, 0.15, 1) * 0.6]
    ny = (ys[sel] + 0.32 * t[sel] ** 2 + 1).astype(int); nx = (xs[sel] + t[sel] * (0.5 + noise[ys[sel], xs[sel]])).astype(int)
    ok = (ny >= 0) & (ny < h) & (nx >= 0) & (nx < w)
    col = np.array([r[4], r[3], r[2], hx('#f3d8d8')], np.uint8)[(noise[ys[sel], xs[sel]] * 97).astype(int) % 4]
    O[ny[ok], nx[ok], :3] = col[ok]; O[ny[ok], nx[ok], 3] = 255
    return O


def exit_seal(B, k, j, r):
    """Sąd: obraz zgniata się do poziomej kreski w kości, kreska zwęża się do punktu."""
    h, w = B.shape[:2]; O = np.zeros_like(B)
    ys, xs = np.where(B[..., 3] > 0)
    if len(xs) == 0: return O
    y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max(); cy = (y0 + y1) // 2; cx = (x0 + x1) // 2
    if k < 0.6:
        s = 1 - (k / 0.6) ** 1.6 * 0.94
        for y in range(y0, y1 + 1):
            ty = int(round(cy + (y - cy) * s))
            row = B[y]; msk = row[:, 3] > 0; O[ty][msk] = row[msk]
        if k > 0.3:
            lit = (O[..., 3] > 0) & (O[..., :3].sum(-1) > 150); O[lit, :3] = r[4] if k < 0.45 else (255, 255, 255)
    else:
        kk = (k - 0.6) / 0.4; half = int((x1 - x0) / 2 * (1 - kk) ** 1.5 * 1.15)
        rect(O, cx - half, cy - 1, 2 * half, 3, r[2]); rect(O, cx - half, cy, 2 * half, 1, (255, 255, 255))
        rect(O, cx - 2, cy - 2, 4, 5, r[3]); rect(O, cx - 1, cy - 1, 2, 3, (255, 255, 255))
    return O


# ------------------------------------------------------------------ jedna taśma
def make(txt, lvl, res, seed=1):
    cap = CAP[lvl]
    wd = Word(txt, cap, RISE[lvl])
    if lvl == 3 and wd.w_px > 185: wd = Word(txt, 24, RISE[lvl])
    r = R[res]; n = NFR[lvl]; ex0 = EXIT[lvl]
    kind = 'souls' if res == 'survivor' else res                       # Ocalony: ruch i znikanie jak dusze (uniesienie)
    mx, mt, mb = MARG[lvl]
    extra_w = 30 if lvl == 3 else 0                                      # tabliczka
    smax = {1: 1.25, 2: 1.28, 3: 1.4}[lvl]
    fw = int(math.ceil((wd.w_px + extra_w) * max(1.0, smax * 0.92) + 2 * mx)); fw += fw % 2
    fh = int(math.ceil(wd.h_px + (16 if lvl == 3 else 0) + mt + mb + (8 if any(c in txt for c in 'ĘĄŹŚÓĆŃŻ') else 0))); fh += fh % 2
    cx, cy = fw // 2, fh // 2 - (mb - mt) // 2
    rs = np.random.RandomState(seed * 7919 + lvl * 31 + len(txt))
    P = Parts(seed + lvl)
    body_pl, nails = plaque_polys(wd) if lvl == 3 else (None, [])
    # maska spoczynkowa – do punktów emisji i zakresu pasów
    m0 = wd.render(fw, fh, cx, cy)
    p0 = wd.render_polys(fw, fh, cx, cy, [body_pl], convex=False) if lvl == 3 else None
    whole0 = dil(m0, 4) | (dil(p0, 1) if lvl == 3 else False)
    ys0 = np.where(m0.any(1))[0]; yr = (ys0.min(), ys0.max())
    bx = np.where(whole0.any(0))[0]; by = np.where(whole0.any(1))[0]
    X0, X1, Y0, Y1 = bx.min(), bx.max(), by.min(), by.max()
    noise = rs.rand(fh, fw); cols_n = np.repeat(rs.rand(fw // 2 + 1), 2)[:fw]; cols_n = cols_n ** 2
    DROP = [r[2], r[3], r[4]]; SPK = [BONEHI, r[4], r[3], r[2], r[1]]; WSP = [r[1], r[2], r[3], r[4]]
    SANDC = [r[4], r[3], r[2], hx('#f3d8d8')]; GSPK = [(255, 255, 255), GOLD[5], GOLD[4], GOLD[3], GOLD[1]]
    frames = []
    for f in range(n):
        F = np.zeros((fh, fw, 4), np.uint8)
        # ---------------- transformacja wejścia
        sc, rot, sy, ox, oy, flash = 1.0, 0.0, 1.0, 0, 0, None
        if lvl == 1:
            sc = [1.25, 1.10, 0.95, 1.0][min(f, 3)]; sy = [1, 1, 0.9, 1.04, 1.0][min(f, 4)]
            if f == 0: flash = BONEHI
            if f == 4: oy = -1
        elif lvl == 2:
            sc = [1.28, 1.12, 0.96, 1.03, 1.0][min(f, 4)]
            rot = [-6, -6, -6, -3, 1, 3, 3, 2, 0, -1, -1, 0][min(f, 11)]
            sy = [1, 1, 0.9, 1.05, 1.0][min(f, 4)]
            if f == 0: flash = BONEHI
        else:
            sc = [1.4, 1.18, 0.94, 1.05, 0.99, 1.0][min(f, 5)]
            rot = [-5, -3, 0, 0][min(f, 3)]
            if f == 0: flash = BLACK
            if f == 2: flash = BONEHI
            shk = [(0, 0), (0, 0), (0, 0), (2, 2), (-2, -1), (1, 1), (-1, 0), (0, 1), (0, 0)]
            ox, oy = shk[min(f, 8)]
            if 20 <= f <= 21: sc = 1.03                                  # „oddech"
        kw = dict(scale=sc, rot=rot, sy=sy)
        m = wd.render(fw, fh, cx + ox, cy + oy, **kw)
        glint = None
        g0 = {1: 9, 2: 13, 3: 15}[lvl]
        if g0 <= f < g0 + 9 and f < ex0: glint = X0 + (X1 - X0 + 30) * (f - g0) / 8.0
        T = style_text(m, lvl, res, phase=f // 4 if lvl == 3 else f // 3, glint=glint, flash=flash, yr=yr)
        B = np.zeros_like(F)
        if lvl == 3:
            p = wd.render_polys(fw, fh, cx + ox, cy + oy, [body_pl], convex=False, **kw)
            shim = X0 + (f - 8) * 14 if 8 <= f < 30 else None
            over(B, style_plaque(p, res, flash=flash, shimmer=shim))
            if flash is None:
                npx = wd.xf(nails, cx + ox, cy + oy, **kw)
                for i, (nx, ny) in enumerate(npx):
                    if f >= 3 + i: draw_nail(B, nx, ny, big=(f == 3 + i))
        over(B, T)

        # ---------------- emisja cząstek
        ccx, ccy = (X0 + X1) / 2, (Y0 + Y1) / 2; hw = (X1 - X0) / 2
        if lvl == 1:
            if kind == 'blood':
                if f == 0: P.add('slash', X0 - 8, Y1 + 4, x1=X1 + 8, y1=Y0 - 5, life=8, cols=r, layer=2)
                if f == 1:
                    for i in range(8):
                        t = rs.rand(); P.add('drop', X0 + (X1 - X0) * t, Y1 - (Y1 - Y0) * t, vx=rs.uniform(0.3, 1.6), vy=rs.uniform(-1.6, 0.2), g=0.22, life=rs.randint(10, 17), cols=DROP, size=rs.choice([1, 1, 2]), layer=2)
                if f == 7:
                    for x, y in edge_points(m0, 'bottom', 2, rs): P.add('drop', x, y + 2, g=0.2, life=14, cols=DROP, size=2, layer=2, hang=4)
            elif kind == 'souls':
                if f == 1:
                    for i in range(4): P.add('wisp', X0 + (X1 - X0) * (i + 0.5) / 4 + rs.uniform(-3, 3), Y0 + 3, vy=-rs.uniform(0.7, 1.1), life=rs.randint(13, 19), cols=WSP, size=2, layer=2, ph=rs.randint(9), wob=0.7)
                if f in (2, 6): P.add('ring', ccx, ccy, vx=1.5, vy=0.55, life=9, cols=[r[4], r[3], r[2], r[1]], size=hw + 2, ry0=(Y1 - Y0) / 2, layer=0)
            elif kind == 'sand':
                if f == 1:
                    for i in range(12): P.add('grain', rs.uniform(X0 + 4, X1 - 4), Y0 + 2, vx=rs.uniform(-0.9, 0.9), vy=-rs.uniform(0.8, 2.3), g=0.26, life=rs.randint(11, 18), cols=SANDC, ci=i, layer=2)
                if 5 <= f < ex0 and f % 2 == 1:
                    for x, y in edge_points(m0, 'bottom', 1, rs): P.add('grain', x, y + 2, vx=rs.uniform(-0.1, 0.3), g=0.22, life=11, cols=SANDC, ci=f, layer=2)
            if f == 2:
                P.add('star', X1 + 3, Y0 + 1, life=7, cols=[BONEHI, r[3]], size=4, layer=2)
                P.add('star', X0 - 3, Y1 - 2, life=6, cols=[BONEHI, r[3]], size=3, layer=2, delay=2)
        elif lvl == 2:
            if f == 2:
                P.add('ring', ccx, ccy, vx=2.6, vy=1.0, life=8, cols=[BONEHI, r[4], r[3], r[2]], size=hw * 0.8, ry0=(Y1 - Y0) * 0.45, layer=0)
                for i in range(6):                                       # 6 iskier w barwie symbolu
                    a = -math.pi * (0.12 + 0.76 * i / 5) + rs.uniform(-0.12, 0.12); sp = rs.uniform(2.4, 3.6)
                    P.add('spark', ccx + math.cos(a) * hw * 0.8, ccy + math.sin(a) * 10, vx=math.cos(a) * sp, vy=math.sin(a) * sp * 0.9, g=0.2, drag=0.93, life=rs.randint(11, 16), cols=SPK, size=2, layer=2)
                P.add('star', X1 + 2, Y0, life=8, cols=[BONEHI, r[3]], size=6, layer=2)
                P.add('star', X0 - 2, Y1 - 3, life=8, cols=[BONEHI, r[3]], size=4, layer=2, delay=2)
            if kind == 'blood':
                if f == 2:
                    for i in range(18):                                  # chlust: korona kropli zza napisu
                        a = rs.uniform(-1.15, 1.15); sp = rs.uniform(2.6, 5.2)
                        P.add('drop', ccx + rs.uniform(-hw * 0.7, hw * 0.7), ccy - 2, vx=math.sin(a) * sp * 1.1, vy=-math.cos(a) * sp, g=0.34, life=rs.randint(14, 22), cols=DROP, size=rs.choice([2, 2, 3]), layer=0 if i % 3 else 2)
                if f in (9, 13, 18):
                    for x, y in edge_points(m0, 'bottom', 2, rs): P.add('drop', x, y + 3, g=0.24, life=15, cols=DROP, size=2, layer=2, hang=5)
            elif kind == 'souls':
                if f in (2, 4, 7, 11, 16, 21):
                    for sgn in (-1, 1):
                        P.add('wisp', ccx + sgn * (hw - rs.uniform(0, 8)), ccy + rs.uniform(-2, 8), vx=sgn * rs.uniform(0.1, 0.5), vy=-rs.uniform(0.8, 1.4), life=rs.randint(14, 20), cols=WSP, size=2, layer=2, ph=rs.randint(9), wob=1.1)
                if f in (3, 12): P.add('ring', ccx, ccy, vx=1.6, vy=0.7, life=10, cols=[r[3], r[2], r[1]], size=hw + 4, ry0=(Y1 - Y0) * 0.6, layer=0)
            elif kind == 'sand':
                if f == 2:
                    for sgn in (-1, 1): P.add('puff', ccx + sgn * (hw + 2), ccy + 3, vx=sgn * 1.3, drag=0.86, life=15, cols=[r[2], r[4]], size=4, r1=11, layer=0)
                if f == 5:
                    for sgn in (-1, 1): P.add('puff', ccx + sgn * (hw * 0.5), Y0 - 1, vx=sgn * 0.5, vy=-0.5, drag=0.9, dragy=0.9, life=13, cols=[r[1], r[3]], size=3, r1=8, layer=0)
                if 4 <= f < ex0:
                    for x, y in edge_points(m0, 'bottom', 1, rs): P.add('grain', x, y + 3, vx=rs.uniform(-0.2, 0.5), g=0.24, life=12, cols=SANDC, ci=f, layer=2)
        else:
            if f == 2:
                for i in range(22):                                      # poszarpane linie pędu
                    a = 2 * math.pi * i / 22 + rs.uniform(-0.08, 0.08)
                    P.add('ray', ccx, ccy, ang=a, r0=hw * 0.9 + rs.uniform(-4, 6), sp=rs.uniform(2.5, 5), len=rs.uniform(10, 24), flat=0.5, life=rs.randint(4, 7), cols=[BONEHI, GOLD[5], r[3], r[2]], size=2, layer=0)
                P.add('ring', ccx, ccy, vx=4.2, vy=1.5, life=8, cols=[BONEHI, GOLD[5], r[3], r[2]], size=hw * 0.9, ry0=(Y1 - Y0) * 0.5, layer=0)
                P.add('ring', ccx, ccy, vx=2.4, vy=0.9, life=11, cols=[GOLD[5], r[3], r[2], r[1]], size=hw * 0.8, ry0=(Y1 - Y0) * 0.45, layer=0, delay=1)
                for i in range(16):                                      # odpryski kamienia i złota
                    a = rs.uniform(0, 2 * math.pi); sp = rs.uniform(1.5, 4.2)
                    P.add('chip', ccx + math.cos(a) * hw * 0.85, ccy + math.sin(a) * (Y1 - Y0) * 0.4, vx=math.cos(a) * sp, vy=math.sin(a) * sp * 0.7 - 1.4, g=0.34, life=rs.randint(12, 20), cols=[BLACK, GOLD[3], GOLD[5]] if i % 2 else [BLACK, hx('#4b4a5a'), hx('#8a889c')], size=rs.choice([2, 2, 3]), layer=2, delay=1)
                for i in range(14):
                    a = rs.uniform(0, 2 * math.pi); sp = rs.uniform(2.5, 5.5)
                    P.add('spark', ccx + math.cos(a) * hw * 0.9, ccy + math.sin(a) * (Y1 - Y0) * 0.4, vx=math.cos(a) * sp, vy=math.sin(a) * sp * 0.6, g=0.16, drag=0.9, life=rs.randint(8, 15), cols=SPK, size=2, layer=2, delay=1)
            if res == 'survivor' and f == 2:                            # zerwane ogniwa łańcucha rozlatują się na boki
                for i in range(12):
                    sgn = -1 if i % 2 else 1; sp = rs.uniform(2.0, 4.6)
                    P.add('chip', ccx + sgn * hw * rs.uniform(0.6, 1.0), ccy + rs.uniform(-6, 6), vx=sgn * sp, vy=-rs.uniform(1.0, 3.2), g=0.3, life=rs.randint(12, 20), cols=[BLACK, hx('#4b4a5a'), hx('#d8b5b5')], size=rs.choice([2, 3]), layer=2, delay=1)
            if 3 <= f <= 6:                                              # wbijanie gwoździ
                nx, ny = wd.xf(nails, cx, cy)[f - 3]
                P.add('star', nx, ny, life=7, cols=[(255, 255, 255), GOLD[5]], size=6, layer=2)
                for i in range(4):
                    a = rs.uniform(0, 2 * math.pi)
                    P.add('spark', nx, ny, vx=math.cos(a) * 2.6, vy=math.sin(a) * 2.2 - 0.6, g=0.25, life=rs.randint(6, 10), cols=GSPK, size=1, layer=2)
            if f in (15, 24): P.add('star', X0 + (X1 - X0) * (0.22 if f == 15 else 0.8), Y0 + 2, life=9, cols=[(255, 255, 255), GOLD[5]], size=7, layer=2)
            if kind == 'blood':
                if f == 2:
                    for i in range(20):
                        a = rs.uniform(-1.4, 1.4); sp = rs.uniform(2.6, 5.4)
                        P.add('drop', ccx + rs.uniform(-hw * 0.8, hw * 0.8), ccy, vx=math.sin(a) * sp * 1.2, vy=-math.cos(a) * sp, g=0.34, life=rs.randint(14, 24), cols=DROP, size=rs.choice([2, 2, 3]), layer=2 if i % 2 else 0, delay=1)
                if 7 <= f < ex0 - 4 and f % 4 == 3:
                    for x, y in edge_points(p0, 'bottom', 2, rs): P.add('drop', x, y + 2, g=0.26, life=16, cols=DROP, size=rs.choice([2, 2, 3]), layer=2, hang=5)
            elif kind == 'souls':
                if 4 <= f < ex0 and f % 2 == 0:
                    for x, y in edge_points(p0, 'top', 2, rs): P.add('wisp', x, y - 1, vy=-rs.uniform(0.9, 1.6), life=rs.randint(10, 17), cols=WSP, size=rs.choice([1, 2, 2]), layer=2, ph=rs.randint(9), wob=1.0)
                if f in (4, 14, 24): P.add('ring', ccx, ccy, vx=1.7, vy=0.7, life=11, cols=[r[3], r[2], r[1]], size=hw + 6, ry0=(Y1 - Y0) * 0.6, layer=0)
            elif kind == 'sand':
                if f == 3:
                    for sgn in (-1, 1): P.add('puff', ccx + sgn * (hw + 2), ccy + 6, vx=sgn * 1.6, drag=0.86, life=16, cols=[r[2], r[4]], size=5, r1=13, layer=0)
                if 4 <= f < ex0:
                    for sgn in (-1, 1):                                  # strużki piasku z końców tabliczki
                        for i in range(2): P.add('grain', ccx + sgn * (hw - 5 - rs.randint(3)), Y1 - 6, vx=sgn * rs.uniform(0, 0.25), vy=rs.uniform(0.2, 1), g=0.25, life=rs.randint(10, 15), cols=SANDC, ci=f + i, layer=2)
                    for x, y in edge_points(p0, 'bottom', 1, rs): P.add('grain', x, y + 2, vx=rs.uniform(-0.2, 0.4), g=0.24, life=12, cols=SANDC, ci=f, layer=2)
            elif kind == 'seal':
                if f in (3, 10, 18, 26): P.add('ring', ccx, ccy, vx=1.5, vy=0.7, life=12, cols=[r[4], r[3], r[2], r[1]], size=hw + 4, ry0=(Y1 - Y0) * 0.6, layer=0)
                if 4 <= f < ex0 and f % 3 == 0:
                    x, y = edge_points(p0, 'top' if f % 2 else 'bottom', 1, rs)[0]
                    P.add('star', x + rs.randint(-3, 4), y + (-3 if f % 2 else 3), life=8, cols=[BONEHI, r[3]], size=rs.choice([3, 4, 5]), layer=2)
                    P.add('spark', x, y, vx=rs.uniform(-0.4, 0.4), vy=-0.9 if f % 2 else 0.7, life=10, cols=[r[4], r[3], r[2], r[1]], size=1, layer=2)

        # ---------------- znikanie
        if f >= ex0:
            j = f - ex0; k = (j + 1) / (n - ex0)
            hidden = j in (1, 3)
            if kind == 'blood':
                Bx = exit_blood(B, k, j, cols_n, r)
                if j in (2, 4, 6):
                    for x, y in edge_points(whole0, 'bottom', 3, rs): P.add('drop', x, y + 4 * k, vy=1 + 2 * k, g=0.3, life=n - f + 1, cols=DROP, size=2, layer=2)
            elif kind == 'souls':
                Bx = exit_souls(B, k, j, r)
                if j % 2 == 0:
                    for x, y in edge_points(whole0, 'top', 3, rs): P.add('wisp', x, y + rs.randint(0, 8), vy=-rs.uniform(1.2, 2.0), life=n - f + 1, cols=WSP, size=2, layer=2, ph=rs.randint(9), wob=1.0)
            elif kind == 'sand':
                Bx = exit_sand(B, k, j, noise, r)
            else:
                Bx = exit_seal(B, k, j, r)
                if j == 5: P.add('ring', ccx, ccy, vx=5, vy=1.8, life=4, cols=[BONEHI, r[4], r[3]], size=10, ry0=3, layer=0)
            B = np.zeros_like(B) if (hidden and kind != 'seal') else Bx
            if hidden and kind == 'seal': B = Bx

        # ---------------- złożenie klatki
        P.step()
        P.draw(F, 0)
        def glow(F):                                                      # poświata: obwódka z ditheringu
            al = B[..., 3] > 0
            rad = 2 + (1 if (f // 5) % 2 else 0) + (1 if lvl == 3 else 0)
            g1 = dil(al, rad) & ~al; g2 = dil(al, rad + 2) & ~dil(al, rad)
            yy, xx = np.mgrid[:fh, :fw]
            F[g1 & ((xx + yy) % 2 == 0) & (F[..., 3] == 0)] = r[2] + (255,)
            F[g2 & (xx % 2 == 0) & (yy % 2 == (f // 5) % 2) & (F[..., 3] == 0)] = r[1] + (255,)
        if lvl >= 2 and flash is None and f < ex0 and f >= 3: glow(F)
        if f == STATIC_F[lvl]:
            static = np.zeros_like(F)
            if lvl >= 2: glow(static)
            over(static, B)
        if lvl == 3 and f == 2:                                           # biała klatka: aureola z ditheringu wokół tabliczki
            al = B[..., 3] > 0; yy, xx = np.mgrid[:fh, :fw]
            F[dil(al, 5) & ~al] = BONEHI + (255,)
            F[dil(al, 10) & ~dil(al, 5) & ((xx + yy) % 2 == 0)] = BONE + (255,)
            F[dil(al, 15) & ~dil(al, 10) & (xx % 2 == 0) & (yy % 2 == 0)] = GOLD[4] + (255,)
        over(F, B)
        P.draw(F, 2)
        frames.append(F)
    meta = dict(text=txt, level=lvl, resource=res, frame_w=fw, frame_h=fh, frames=n, fps=FPS, hit_frame=HIT[lvl],
                exit_frame=ex0, static_frame=STATIC_F[lvl], duration=round(n / FPS, 3), loop=False,
                text_w_px=int(round(wd.w_px)), cap_px=wd.cap, anchor_in_frame=[fw // 2, fh // 2])
    return frames, meta, static


def slug(t):
    tr = str.maketrans('ĄĆĘŁŃÓŚŹŻ ', 'ACELNOSZZ_')
    return t.translate(tr).replace('!', '').lower()


def save_tape(frames, path):
    n = len(frames); fh, fw = frames[0].shape[:2]
    cols = min(n, max(1, 4096 // fw)); cols = min(cols, int(math.ceil(math.sqrt(n * fh / fw))) + 1)
    rows = int(math.ceil(n / cols))
    A = np.zeros((rows * fh, cols * fw, 4), np.uint8)
    for i, fr in enumerate(frames): A[(i // cols) * fh:(i // cols + 1) * fh, (i % cols) * fw:(i % cols + 1) * fw] = fr
    Image.fromarray(A, 'RGBA').save(path, optimize=True)
    return cols, rows


def build_tapes():
    for d in (OUT, STAT):
        shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    metas = {}
    for lang in ('pl', 'en'):
        os.makedirs(f'{OUT}/{lang}'); os.makedirs(f'{STAT}/{lang}')
        for (lvl, res), (pl, en) in WORDS.items():
            txt = pl if lang == 'pl' else en
            frames, meta, static = make(txt, lvl, res, seed=lvl * 10 + list(R).index(res))
            name = f'okrzyk_{lvl}_{res}_{slug(txt)}'
            cols, rows = save_tape(frames, f'{OUT}/{lang}/{name}.png')
            Image.fromarray(static, 'RGBA').save(f'{STAT}/{lang}/{name}.png')
            meta.update(file=f'tasmy/{lang}/{name}.png', static=f'statyczne/{lang}/{name}.png', grid=[cols, rows], lang=lang,
                        scale=PXS, screen_anchor=[ANCHOR_X, ANCHOR_Y[lvl]], panel_anchor=[259, ANCHOR_Y[lvl]],
                        mem_mb=round(cols * rows * meta['frame_w'] * meta['frame_h'] * 4 / 2 ** 20, 2))
            metas[f'{lang}/{name}'] = meta
            print(name, lang, meta['frame_w'], meta['frame_h'], cols, rows, meta['mem_mb'], 'MB')
    json.dump(metas, open(HERE + '/tasmy.json', 'w'), ensure_ascii=False, indent=1)
    return metas


def build_only(resources, out_root):
    """Tylko taśmy wskazanych zasobów (np. survivor) do out_root/{tasmy,statyczne}/<lang>/; dopisuje je do tasmy.json
    (reszta wpisów bez zmian). Pozostałych taśm nie rusza – są już przetworzone na paletę w assets/anim/reels_shouts."""
    metas = json.load(open(HERE + '/tasmy.json', encoding='utf-8'))
    for lang in ('pl', 'en'):
        os.makedirs(f'{out_root}/tasmy/{lang}', exist_ok=True); os.makedirs(f'{out_root}/statyczne/{lang}', exist_ok=True)
        for (lvl, res), (pl, en) in WORDS.items():
            if res not in resources: continue
            txt = pl if lang == 'pl' else en
            frames, meta, static = make(txt, lvl, res, seed=lvl * 10 + list(R).index(res))
            name = f'okrzyk_{lvl}_{res}_{slug(txt)}'
            cols, rows = save_tape(frames, f'{out_root}/tasmy/{lang}/{name}.png')
            Image.fromarray(static, 'RGBA').save(f'{out_root}/statyczne/{lang}/{name}.png')
            meta.update(file=f'tasmy/{lang}/{name}.png', static=f'statyczne/{lang}/{name}.png', grid=[cols, rows], lang=lang,
                        scale=PXS, screen_anchor=[ANCHOR_X, ANCHOR_Y[lvl]], panel_anchor=[259, ANCHOR_Y[lvl]],
                        mem_mb=round(cols * rows * meta['frame_w'] * meta['frame_h'] * 4 / 2 ** 20, 2))
            metas[f'{lang}/{name}'] = meta
            print(name, lang, meta['frame_w'], meta['frame_h'], cols, rows, meta['mem_mb'], 'MB')
    json.dump(metas, open(HERE + '/tasmy.json', 'w'), ensure_ascii=False, indent=1)
    return metas


def load_tape(meta):
    A = np.asarray(Image.open(HERE + '/' + meta['file']).convert('RGBA'))
    fw, fh = meta['frame_w'], meta['frame_h']; c = meta['grid'][0]
    return [A[(i // c) * fh:(i // c + 1) * fh, (i % c) * fw:(i % c + 1) * fw] for i in range(meta['frames'])]


if __name__ == '__main__':
    mode = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if mode == 'only':                       # python3 gen.py only survivor <katalog>
        build_only(sys.argv[2].split(','), sys.argv[3]); sys.exit(0)
    if mode in ('all', 'tapes'): build_tapes()
    if mode in ('all', 'preview'):
        import preview; preview.main()
