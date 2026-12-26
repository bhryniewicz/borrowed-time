#!/usr/bin/env python3
"""studio_a: plansza studia (pieczęć na druku w kamiennej niszy). Malowane w całości w Pythonie.
Użycie: paint.py <katalog_wyjściowy_sprite> [bg] [mark] [anim]"""
import sys, os, math
import numpy as np, cv2
from scipy.ndimage import gaussian_filter as gf, map_coordinates

W, H = 1920, 1080
OUT = sys.argv[1]
WHAT = sys.argv[2:] or ["bg", "mark", "anim"]
rng = np.random.default_rng(2512)


def col(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def noise(h, w, cell, seed, oct=4):
    r = np.random.default_rng(seed); out = np.zeros((h, w), np.float32); a = 1; s = 0
    for _ in range(oct):
        gh, gw = max(2, int(h / cell) + 2), max(2, int(w / cell) + 2)
        out += a * cv2.resize(r.random((gh, gw), np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
        s += a; a *= .55; cell = max(1.5, cell / 2)
    return np.clip(out / s, 0, 1)


def poly(pts, h=H, w=W, blur=0):
    m = np.zeros((h, w), np.uint8)
    cv2.fillPoly(m, [np.round(np.array(pts) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    m = m.astype(np.float32) / 255
    return gf(m, blur) if blur else m


def over(img, m, c, a=1.0):
    img += (np.asarray(c, np.float32) - img) * (m * a)[..., None]


def glow(img, x, y, rx, ry, c, a):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    g = np.exp(-(((xx - x) / rx) ** 2 + ((yy - y) / ry) ** 2))
    img += g[..., None] * np.asarray(c, np.float32) * a


def wobble(pts, amp, seed, n=14):
    """rozbija proste krawędzie na ręczne, lekko krzywe"""
    r = np.random.default_rng(seed); out = []
    pts = [np.array(p, float) for p in pts]
    for i, p in enumerate(pts):
        q = pts[(i + 1) % len(pts)]; L = np.linalg.norm(q - p); k = max(1, int(L / n))
        nrm = np.array([-(q - p)[1], (q - p)[0]]) / max(L, 1)
        off = np.convolve(r.normal(0, amp, k + 4), [.25, .5, .25], 'same')[2:2 + k]; off[0] = 0
        out += [p + (q - p) * j / k + nrm * off[j] for j in range(k)]
    return out


def arch(cx, base, half, spring, rise):
    """łuk ostry (gotycki)"""
    p = [(cx - half, base), (cx - half, spring)]
    for t in np.linspace(0, 1, 26)[1:]:
        p.append((cx - half + half * (1 - math.cos(t * math.pi / 2)) ** .92, spring - rise * math.sin(t * math.pi / 2)))
    for t in np.linspace(1, 0, 26)[1:]:
        p.append((cx + half - half * (1 - math.cos(t * math.pi / 2)) ** .92, spring - rise * math.sin(t * math.pi / 2)))
    return p + [(cx + half, base)]


# ---------------------------------------------------------------- pędzle
def brushes():
    bs = []
    for s in range(10):
        h, w = 48, 128
        streak = cv2.resize(np.random.default_rng(s).random((h // 2, 5), np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u = (xx / w - .5) * 2; v = (yy / h - .5) * 2
        body = np.clip((1 - np.abs(v) ** 3 - np.abs(u) ** 5) * 2.4, 0, 1)
        dry = np.clip(1.35 - (u + 1) * .42 + (streak - .5) * .9, 0, 1)
        bs.append(np.pad(body * dry * (.72 + .28 * streak), 4))
    return bs


def paint(ref, layers, seed=1, detail=None):
    """malowanie pociągnięciami: kolor z podmalówki, kierunek wzdłuż krawędzi"""
    r = np.random.default_rng(seed); bs = brushes(); h, w = ref.shape[:2]
    cv = gf(ref, (26, 26, 0)).copy()
    for L, asp, step, alpha, jit, only in layers:
        src = gf(ref, (L * .07, L * .07, 0)); g = src.mean(2)
        gx = gf(cv2.Sobel(g, cv2.CV_32F, 1, 0), L * .2); gy = gf(cv2.Sobel(g, cv2.CV_32F, 0, 1), L * .2)
        flow = noise(h, w, 260, seed + 7, 2)
        pts = [(x, y) for y in range(0, h, step) for x in range(0, w, step)]; r.shuffle(pts)
        for x, y in pts:
            x = int(np.clip(x + r.integers(-step, step + 1), 0, w - 1)); y = int(np.clip(y + r.integers(-step, step + 1), 0, h - 1))
            m = math.hypot(gx[y, x], gy[y, x])
            if only and detail[y, x] < only and r.random() > .06: continue
            a = math.atan2(gy[y, x], gx[y, x]) + math.pi / 2 if m > .0025 else (flow[y, x] - .5) * 5 + .4
            a += r.normal(0, .16); ln = L * r.uniform(.7, 1.25); wd = ln * asp * r.uniform(.8, 1.2)
            b = bs[r.integers(len(bs))]; bh, bw = b.shape; R = int(ln * .62) + 2
            c, s = math.cos(a), math.sin(a)
            M = np.array([[c * bw / ln, s * bw / ln, 0], [-s * bh / wd, c * bh / wd, 0]], np.float32)
            M[:, 2] = np.array([bw / 2, bh / 2]) - M[:, :2] @ np.array([R, R])
            st = cv2.warpAffine(b, M, (2 * R, 2 * R), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
            x0, y0, x1, y1 = max(0, x - R), max(0, y - R), min(w, x + R), min(h, y + R)
            st = st[y0 - y + R:y1 - y + R, x0 - x + R:x1 - x + R, None] * alpha
            k = src[y, x] * (1 + r.normal(0, jit)) + r.normal(0, jit * .035, 3)
            cv[y0:y1, x0:x1] += (k.astype(np.float32) - cv[y0:y1, x0:x1]) * st
    return np.clip(cv, 0, 1)


# ---------------------------------------------------------------- tło
PX0, PX1, PY0, PY1 = 530, 1390, 112, 890     # kartka


def background():
    img = np.zeros((H, W, 3), np.float32) + col("#201f27")
    n1, n2 = noise(H, W, 300, 1), noise(H, W, 40, 2)
    img *= (.75 + .5 * n1 + .2 * (n2 - .5))[..., None]
    # mur z ciosów
    y, row = -20, 0
    while y < H:
        rh = int(rng.integers(84, 116)); x = -int(rng.integers(20, 150))
        while x < W:
            bw = int(rng.integers(130, 235)); q = wobble([(x + 5, y + 5), (x + bw - 5, y + 5), (x + bw - 5, y + rh - 5), (x + 5, y + rh - 5)], 2.6, int(rng.integers(1e9)))
            m = poly(q, blur=2.2); t = rng.uniform(.84, 1.2)
            over(img, m, col("#292731") * t, .8)
            hi = np.clip(m - np.roll(m, (6, 5), (0, 1)), 0, 1); over(img, hi, col("#4b4854"), .26)
            sh = np.clip(m - np.roll(m, (-8, -5), (0, 1)), 0, 1); over(img, sh, col("#151419"), .55)
            x += bw
        y += rh; row += 1
    # nisza: obramienie z klińców, w środku ciemność
    outer, inner = arch(960, 1000, 590, 430, 402), arch(960, 1000, 505, 440, 330)
    mo, mi = poly(outer, blur=1.5), poly(inner, blur=1.5)
    over(img, gf(np.roll(mo, 16, 0), 22), col("#0d0c10"), .7)
    over(img, mo, col("#33303b"), 1)
    img *= (1 + (n2 - .5) * .5 * mo)[..., None]
    oa, ia = np.array(outer), np.array(inner)
    seam = np.zeros((H, W), np.uint8)
    for i in range(3, len(oa) - 2, 5): cv2.line(seam, tuple(oa[i].astype(int)), tuple(ia[i].astype(int)), 255, 7, cv2.LINE_AA)
    for yy in range(490, 1000, 98):
        cv2.line(seam, (370, yy), (456, yy + 3), 255, 7, cv2.LINE_AA); cv2.line(seam, (1464, yy + 5), (1550, yy), 255, 7, cv2.LINE_AA)
    over(img, gf(seam / 255., 1.6) * mo, col("#121115"), .9)
    over(img, np.clip(mo - np.roll(mo, (9, 8), (0, 1)), 0, 1), col("#77707c"), .5)
    over(img, mi, col("#151419"), 1)
    over(img, np.clip(mi - np.roll(mi, (-10, -9), (0, 1)), 0, 1), col("#6b6470"), .35)
    # okno z zieloną poświatą (lewa) i proporzec (prawa)
    win = arch(178, 690, 92, 300, 170); mw = poly(win, blur=2)
    over(img, poly(arch(178, 712, 118, 300, 206), blur=2), col("#141318"), .95)
    yw = np.arange(H, dtype=np.float32)[:, None]; gr = np.clip(1.12 - np.abs(yw - 300) / 430, .12, 1) * (.35 + 1.0 * noise(H, W, 120, 5))
    img += (col("#4f8a58") - img) * (mw * np.clip(gr, 0, 1))[..., None]
    bars = np.zeros((H, W), np.uint8)
    for x in (147, 209): cv2.line(bars, (x, 100), (x, 700), 255, 9, cv2.LINE_AA)
    for yy in range(250, 690, 92): cv2.line(bars, (70, yy), (290, yy), 255, 8, cv2.LINE_AA)
    over(img, gf(bars / 255., 1.2) * mw, col("#17171b"), .95)
    ban = wobble([(1648, 60), (1834, 60), (1830, 560), (1790, 640), (1742, 575), (1694, 655), (1652, 560)], 3, 9)
    mb = poly(ban, blur=1.6)
    over(img, gf(np.roll(mb, (18, 16), (0, 1)), 14), col("#0b0a0d"), .7)
    fold = .62 + .38 * np.sin(np.arange(W) / 14.5 + 1)[None, :] * np.linspace(.5, 1, H)[:, None]
    over(img, mb, 0, 1); img += (mb * .78 * np.clip(fold, .2, 1) * np.linspace(1.05, .5, H)[:, None])[..., None] * col("#7d1a2c")
    over(img, poly([(1626, 44), (1856, 44), (1856, 66), (1626, 66)], blur=1.5), col("#4e4954"), 1)
    # gzyms
    over(img, poly([(0, 985), (W, 985), (W, H), (0, H)], blur=2), col("#26242c"), 1)
    over(img, poly([(0, 985), (W, 985), (W, 1003), (0, 1003)], blur=3), col("#55505c"), .7)
    over(img, poly([(0, 1040), (W, 1036), (W, H), (0, H)], blur=9), col("#0f0e12"), .9)
    # kartka: światło padające z góry
    r = np.random.default_rng(4)
    pap = wobble([(PX0, PY0 + 8), (PX1 - 6, PY0), (PX1, PY1 - 74), (PX1 - 62, PY1 - 6), (PX0 + 8, PY1)], 3.4, 21, 9)
    mp = poly(pap, blur=.9)
    over(img, gf(np.roll(mp, (22, 16), (0, 1)), 16), col("#050506"), .85)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    lit = np.exp(-(((xx - 930) / 430) ** 2 + ((yy - 400) / 400) ** 2)) * .62 + .40
    stain = noise(H, W, 170, 31); fib = noise(H, W, 9, 32, 2); st2 = noise(H, W, 60, 33)
    tone = lit * (.80 + .36 * stain + .10 * (fib - .5) + .16 * (st2 - .5))
    pc = col("#a68a86")[None, None] * tone[..., None]
    pc += (col("#4b3a45") - pc) * np.clip((stain - .52) * 1.9, 0, .5)[..., None]
    # przyciemnione, przybrudzone brzegi
    edge = np.clip(1 - cv2.distanceTransform((mp > .5).astype(np.uint8), cv2.DIST_L2, 5) / (62 + 70 * st2), 0, 1) ** 1.6
    pc *= (1 - .62 * edge)[..., None]
    # zagięcia druku
    for fy in (372, 640):
        d = yy - fy - (stain - .5) * 14
        pc *= (1 - .17 * np.exp(-(d / 5) ** 2) + .13 * np.exp(-((d - 8) / 5) ** 2))[..., None]
    d = xx - 962 - (stain - .5) * 10
    pc *= (1 - .10 * np.exp(-(d / 5) ** 2) + .08 * np.exp(-((d - 8) / 5) ** 2))[..., None]
    img += (pc - img) * mp[..., None]
    # podwinięty róg
    over(img, poly([(PX1, PY1 - 74), (PX1 - 62, PY1 - 6), (PX1 - 58, PY1 - 64)], blur=1), col("#6e5a5d"), 1)
    # druk: cienka ramka i linia pod nazwę (bez liter)
    ink = np.zeros((H, W), np.uint8)
    cv2.rectangle(ink, (PX0 + 42, PY0 + 42), (PX1 - 42, PY1 - 42), 255, 3, cv2.LINE_AA)
    cv2.rectangle(ink, (PX0 + 51, PY0 + 51), (PX1 - 51, PY1 - 51), 150, 1, cv2.LINE_AA)
    cv2.rectangle(ink, (PX1 - 104, PY1 - 104), (PX1, PY1), 0, -1)
    wear = np.clip(noise(H, W, 26, 41) * 2.2 - .55, 0, 1)
    over(img, ink / 255. * wear, col("#2a2027"), .62)
    # gwoździe
    for x, y in ((PX0 + 24, PY0 + 26), (PX1 - 26, PY0 + 22)):
        for rr, c, dx, dy, a in ((17, "#0b0a0d", 5, 8, .6), (11, "#2b2932", 0, 0, 1), (5, "#8a8391", -3, -3, .8)):
            m = np.zeros((H, W), np.uint8); cv2.circle(m, (x + dx, y + dy), rr, 255, -1, cv2.LINE_AA)
            over(img, gf(m / 255., 1.4 if rr < 17 else 5), col(c), a)
    # świece na gzymsie
    for x, top, w in ((408, 850, 23), (468, 906, 19), (330, 922, 26), (1498, 872, 24), (1568, 926, 21)):
        body = wobble([(x - w, 990), (x - w + 3, top + 6), (x, top), (x + w - 3, top + 4), (x + w, 990)], 2, x, 10)
        m = poly(body, blur=1.2)
        sx = np.clip((xx - (x - w)) / (2 * w), 0, 1); sh = np.clip(1.1 - np.abs(sx - .35) * 1.5, .15, 1) * np.clip(1.2 - (yy - top) / 120, .3, 1)
        img += (sh[..., None] * col("#7d4a48") - img) * m[..., None]
        for k in range(3):
            dx = int(r.integers(-w + 4, w - 4)); dl = int(r.integers(18, 55))
            over(img, poly([(x + dx - 4, top + 4), (x + dx + 4, top + 4), (x + dx + 3, top + dl), (x + dx - 3, top + dl)], blur=1.6), col("#a06c68"), .5)
        fl = [(x + math.sin(t) * 9 * (1 - .75 * max(0, math.cos(t))), top - 22 - math.cos(t) * (30 if math.cos(t) > 0 else 13)) for t in np.linspace(0, 2 * math.pi, 30)]
        over(img, poly(fl, blur=1.8), col("#c9241f"), 1)
        over(img, poly([(x + (a - x) * .45, top - 16 + (b - top + 16) * .5) for a, b in fl], blur=1.4), col("#f0a184"), 1)
        glow(img, x, top - 24, 34, 44, col("#c0201f"), .34); glow(img, x, top - 10, 170, 190, col("#74100f"), .24)
    # poświaty i mgła
    glow(img, 170, 440, 330, 420, col("#2c5a3a"), .42)
    beam = poly([(110, 180), (270, 180), (900, 1000), (380, 1000)], blur=60); img += (beam * (1 - .8 * mp))[..., None] * col("#2f5f3e") * .30
    fog = noise(H, W, 260, 61, 5) ** 1.4 * np.clip((yy - 620) / 460, 0, 1) * (1 - .75 * mp)
    img += (col("#3a3745") - img) * (fog * .6)[..., None]
    vig = np.clip(1.12 - (((xx - 960) / 1250) ** 2 + ((yy - 480) / 820) ** 2) * .85, .22, 1); img *= (vig * .93)[..., None]
    img = np.clip(img, 0, 1)
    det = np.clip(gf(np.abs(cv2.Laplacian(gf(img.mean(2), 1.5), cv2.CV_32F)), 5) * 260, 0, 1)
    out = paint(img, [(150, .36, 42, .62, .07, 0), (74, .32, 20, .60, .055, 0), (34, .30, 11, .62, .045, .10), (17, .30, 7, .7, .03, .22), (9, .34, 5, .7, .02, .62)], 3, det)
    out = out * .74 + img * .26
    out += (gf(img, (3, 3, 0)) - out) * (mw * .5)[..., None]          # spokojniejsze szyby
    # kartka drobniej, by pole nazwy było spokojne
    out += (gf(img, (1, 1, 0)) - out) * (gf(mp, 3) * .35)[..., None]
    out *= (1 + (noise(H, W, 3, 77, 1) - .5) * .05)[..., None]
    save("studio_a_bg.png", out)


def save(name, a):
    a = np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
    code = cv2.COLOR_RGBA2BGRA if a.shape[2] == 4 else cv2.COLOR_RGB2BGR
    cv2.imwrite(os.path.join(OUT, name), cv2.cvtColor(a, code), [cv2.IMWRITE_PNG_COMPRESSION, 9])


# ---------------------------------------------------------------- znak: świeca w łuku bramy
F = 560; C = F / 2; RAD = 205; SS = 3


def mark_shape():
    """maska znaku (1 = tusz), rysowana jak drzeworyt"""
    n = F * SS; m = np.zeros((n, n), np.uint8)
    S = lambda p: np.round((np.array(p, float) + C) * SS).astype(np.int32)
    fill = lambda p, v: cv2.fillPoly(m, [S(p)], v, cv2.LINE_AA)
    circ = lambda r, v: cv2.circle(m, (int(C * SS),) * 2, int(r * SS), v, -1, cv2.LINE_AA)
    line = lambda p, q, v, w: cv2.line(m, tuple(int(v_) for v_ in S(p)), tuple(int(v_) for v_ in S(q)), v, int(w * SS), cv2.LINE_AA)
    circ(RAD, 255); circ(RAD - 11, 0); circ(RAD - 20, 255); circ(RAD - 47, 0); circ(RAD - 56, 255)
    for i in range(32):                                   # nacięcia pierścienia, cztery romby w osiach
        a = i * math.pi / 16
        if i % 8 == 0:
            q = [((RAD - 33.5) * math.sin(a) + 10 * math.sin(b), -(RAD - 33.5) * math.cos(a) - 10 * math.cos(b)) for b in np.arange(4) * math.pi / 2 + a]
        elif i % 8 in (1, 7): continue
        else:
            q = [(r * math.sin(a + s), -r * math.cos(a + s)) for r, s in ((RAD - 42, -.022), (RAD - 25, -.022), (RAD - 25, .022), (RAD - 42, .022))]
        fill(q, 0)
    sh = lambda p, d=6: [(x, y + d) for x, y in p]
    fill(sh(arch(0, 92, 112, -22, 104)), 0); o, i_ = arch(0, 92, 103, -20, 95), arch(0, 92, 71, -16, 66)
    fill(sh(o), 255); fill(sh(i_), 0)                      # klińce łuku
    for k in range(6, len(o) - 5, 9): line(sh([o[k]])[0], sh([i_[k]])[0], 0, 6)
    for y in (10, 44, 78):
        for s in (-1, 1): line((s * 104, y), (s * 69, y), 0, 6)
    fill([(-112, 98), (112, 98), (112, 106), (-112, 106)], 0)
    fill([(-86, 119), (86, 119), (86, 126), (-86, 126)], 0)   # stopnie progu
    fill([(-16, 98), (-16, 34), (-9, 28), (1, 31), (9, 27), (16, 34), (16, 98)], 255)
    fill([(-38, 99), (-30, 86), (30, 86), (38, 99)], 255); line((-8, 78), (-8, 48), 0, 5)
    line((0, 32), (1, 14), 255, 4)
    fl = np.array([(2, -52), (9, -36), (19, -21), (21, -5), (13, 9), (0, 14), (-13, 9), (-21, -4), (-18, -19), (-9, -28), (-5, -40)], np.float32)
    k = len(fl); sm = []
    for a in range(k):
        p0, p1, p2, p3 = fl[a - 1], fl[a], fl[(a + 1) % k], fl[(a + 2) % k]
        sm += [.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3) for t in np.linspace(0, 1, 9)[:-1]]
    fill(sm, 255); fill([(1, -14), (8, 0), (5, 7), (-5, 7), (-7, 0)], 0)
    for a in (-90, -48, 48, 90):                          # promienie
        t = math.radians(a); c, s = math.sin(t), -math.cos(t); nx, ny = -s, c; r0, r1 = 32, 53
        fill([(c * r0 + nx * 2, -4 + s * r0 + ny * 2), (c * r1 + nx * 5, -4 + s * r1 + ny * 5), (c * r1 - nx * 5, -4 + s * r1 - ny * 5), (c * r0 - nx * 2, -4 + s * r0 - ny * 2)], 255)
    return cv2.resize(m, (F, F), interpolation=cv2.INTER_AREA).astype(np.float32) / 255


def warp(m, amp, seed):
    dx, dy = (gf(np.random.default_rng(seed + i).normal(0, 1, (F, F)), 7) * 7 * 3.5 * amp for i in (0, 1))
    yy, xx = np.mgrid[0:F, 0:F].astype(np.float32)
    return map_coordinates(m, [yy + dy, xx + dx], order=1, mode="constant").astype(np.float32)


def rot(m, deg, scale=1.0, dx=0, dy=0, border=0):
    M = cv2.getRotationMatrix2D((C, C), deg, scale); M[:, 2] += (dx, dy)
    return cv2.warpAffine(m, M, (F, F), flags=cv2.INTER_AREA if scale < 1 else cv2.INTER_LINEAR)


TILT = 5.0
SPLAT = None


def splats():
    r = np.random.default_rng(12); out = []
    for _ in range(46):
        a = r.uniform(0, 2 * math.pi); d = RAD + abs(r.normal(6, 17)); s = max(.8, r.exponential(2.3)) * (1.1 if d < RAD + 18 else .75)
        if d < C - 12: out.append((a, d, min(s, 6.5)))
    return out


def ink(t):
    """stan tuszu: t=0 świeżo po uderzeniu, t=1 wsiąknięty"""
    base = warp(rot(mark_shape(), TILT), .42, 5)
    e = 1 - (1 - t) ** 2.2
    # rozlewanie: maska rozmyta i ścięta progiem zmiennym w przestrzeni (włókna papieru)
    fib = noise(F, F, 34, 8, 4); fine = noise(F, F, 5, 9, 2)
    sp = .7 + 1.7 * e
    b = gf(base, sp); th = .60 - .13 * e * (.35 + 1.3 * fib) + (fine - .5) * .22
    a = np.clip((b - th) / .16 + .5, 0, 1)
    # nierówny docisk: przetarcia
    dry = np.clip((noise(F, F, 95, 10, 3) - .36) * 4.2, 0, 1); gran = np.clip((fine - .30) * 3.4 + dry * 1.6, 0, 1)
    a *= .30 + .70 * np.clip(gran * (.62 + .55 * dry), 0, 1)
    # odpryski i zacieki
    s = np.zeros((F, F), np.uint8)
    for (an, d, rr) in splats():
        k = .35 + .65 * min(1, t * 2.4); x, y = C + math.cos(an) * d * (.96 + .04 * k), C + math.sin(an) * d * (.96 + .04 * k)
        cv2.ellipse(s, (int(x * 8), int(y * 8)), (int(rr * k * 8 * 1.25), int(rr * k * 8 * .85)), math.degrees(an), 0, 360, 255, -1, cv2.LINE_AA, 3)
    for x0, L, w in ((-68, 40, 3.4), (22, 56, 4.2), (96, 26, 2.8)):
        y0 = math.sqrt(RAD ** 2 - x0 ** 2) - 6; l = L * e
        if l < 2: continue
        for q in np.linspace(0, 1, 40):
            wob = math.sin(q * 5 + x0) * 1.3
            cv2.circle(s, (int((C + x0 + wob) * 8), int((C + y0 + l * q) * 8)), int(w * 8 * (1 - .55 * q + (.45 if q > .93 else 0))), 255, -1, cv2.LINE_AA, 3)
    a = np.maximum(a, gf(s / 255., .7) * .93)
    halo = np.clip(gf(np.maximum(base, s / 255.), 5 + 5 * e) * .30 * e, 0, .30) * (.4 + 1.1 * fib)
    # kolor: ciemniejsze obwódki wyschniętego tuszu, mokry blik na początku
    rim = np.clip(a - gf(a, 3.2), 0, 1) * 1.8
    wash = noise(F, F, 60, 13, 4)[..., None]
    c = col("#5c0f16") * (1 - wash) + col("#981a22") * wash
    c = c * (1 - .50 * rim[..., None]) * (1 - .10 * e)
    wet = (1 - e); hi = np.clip(a - np.roll(a, (3, 3), (0, 1)), 0, 1) * np.clip(noise(F, F, 40, 14) * 2.6 - 1, 0, 1)
    c = c + (col("#e58a8a") - c) * (hi * wet * .8)[..., None]
    A = a * .95 + (1 - a * .95) * halo
    c = (c * (a * .95)[..., None] + col("#651325") * ((1 - a * .95) * halo)[..., None]) / np.maximum(A, 1e-4)[..., None]
    return np.dstack([c, A])


def comp(dst, src):
    a, b = src[..., 3:], dst[..., 3:]; o = a + b * (1 - a)
    return np.dstack([(src[..., :3] * a + dst[..., :3] * b * (1 - a)) / np.maximum(o, 1e-4), o])


def stamper():
    """żelazny stempel widziany od strony trzonka (malowany pędzlem)"""
    yy, xx = np.mgrid[0:F, 0:F].astype(np.float32); x, y = xx - C, yy - C; d = np.hypot(x, y); an = np.arctan2(y, x)
    lt = np.clip(-(x * .62 + y * .78) / np.maximum(d, 1), -1, 1)
    im = np.zeros((F, F, 3), np.float32) + col("#2b2932")
    R = RAD + 9
    im *= (1 + .25 * (noise(F, F, 40, 20) - .5) * 2)[..., None]
    ring = lambda a, b, s=2: gf(((d > a) & (d < b)).astype(np.float32), s)
    over(im, ring(R - 24, R + 3) * np.clip(.35 + .65 * lt, 0, 1), col("#7e7784"), .85)
    over(im, ring(R - 24, R + 3) * np.clip(-lt, 0, 1), col("#121116"), .8)
    over(im, ring(R - 32, R - 24, 2.5), col("#0e0d11"), .85)
    for i in range(12):                                  # nity
        px, py = (R - 48) * math.cos(i * math.pi / 6 + .2), (R - 48) * math.sin(i * math.pi / 6 + .2)
        q = np.hypot(x - px, y - py); over(im, gf((q < 10).astype(np.float32), 1.5), col("#17161b"), .9)
        over(im, gf((np.hypot(x - px + 2.5, y - py + 3) < 5).astype(np.float32), 1.5), col("#8f8793"), .75)
    over(im, ring(92, 104, 2) * np.clip(.3 + .7 * lt, 0, 1), col("#6d6773"), .7); over(im, ring(104, 112, 3), col("#121116"), .7)
    t = math.radians(-24); ox, oy = 16, 20               # poprzeczny uchwyt: drewno owinięte skórą, żelazne końce
    bar = lambda px, py, L, r: np.hypot(np.maximum(np.abs((x - px) * math.cos(t) + (y - py) * math.sin(t)) - L, 0),
                                        -(x - px) * math.sin(t) + (y - py) * math.cos(t)) - r
    fillb = lambda q, s_=1.3: gf((q < 0).astype(np.float32), s_)
    over(im, fillb(bar(ox + 20, oy + 30, 104, 34), 13), col("#060607"), .85)
    over(im, fillb(np.hypot(x - 5, y - 6) - 50), col("#3a3742"), 1); over(im, fillb(np.hypot(x + 6, y + 8) - 34, 7), col("#6f6975"), .6)
    u = (x - ox) * math.cos(t) + (y - oy) * math.sin(t); v = -(x - ox) * math.sin(t) + (y - oy) * math.cos(t)
    sd = np.clip(.72 - v / 34 * .62, .16, 1.3)[..., None]
    q = bar(ox, oy, 104, 31 + 3 * np.cos(u / 34)); wood = col("#4d3230") * sd * (.72 + .56 * noise(F, F, 16, 23)[..., None])
    im += (wood - im) * fillb(q)[..., None]
    for c_ in range(-54, 55, 18):                          # sploty owijki
        g_ = fillb(np.abs(u - c_ - v * .32) - 2.2, 1.3) * fillb(q + 1); over(im, g_, col("#120c0e"), .75)
        over(im, np.roll(g_, (0, 4), (0, 1)) * np.clip(.4 - v / 40, 0, 1), col("#8a6460"), .45)
    cap = fillb(q - 3) * fillb(80 - np.abs(u)); im += (col("#5f5a67") * sd - im) * cap[..., None]
    over(im, fillb(q - 3) * fillb(np.abs(np.abs(u) - 82) - 3), col("#0f0e12"), .85)
    over(im, fillb(np.abs(v + 17) - 2.5, 2) * cap, col("#a29ba6"), .55)
    m = gf((d < R + 3 * np.sin(an * 5) * .4).astype(np.float32), 1.1)
    det = np.ones((F, F), np.float32)
    im = paint(np.clip(im, 0, 1), [(44, .32, 14, .6, .05, 0), (20, .32, 8, .65, .04, 0), (12, .34, 6, .55, .03, 0)], 8, det) * .72 + np.clip(im, 0, 1) * .28
    return np.dstack([im, m])


def shadow(r, dx, dy, blur, a):
    yy, xx = np.mgrid[0:F, 0:F].astype(np.float32)
    m = gf((np.hypot(xx - C - dx, yy - C - dy) < r).astype(np.float32), blur)
    e = np.clip(np.minimum.reduce([xx, yy, F - 1 - xx, F - 1 - yy]) / 26, 0, 1)      # cień nie urywa się na brzegu klatki
    return np.dstack([np.zeros((F, F, 3), np.float32) + col("#0b0a0d"), m * a * e])


def place(s, sc, deg, dx, dy, op=1.0):
    pm = np.dstack([s[..., :3] * s[..., 3:], s[..., 3]]); pm = rot(pm, deg, sc, dx, dy)
    a = pm[..., 3:]
    return np.dstack([pm[..., :3] / np.maximum(a, 1e-4), a * op])


def dust(t, seed=3):
    """kurz wybity spod stempla"""
    r = np.random.default_rng(seed); a = np.zeros((F, F), np.float32)
    for _ in range(34):
        an = r.uniform(0, 2 * math.pi); d = RAD + 6 + r.uniform(4, 34) * t; s = r.uniform(7, 15) * (.6 + .6 * t)
        x, y = C + math.cos(an) * d, C + math.sin(an) * d
        yy, xx = np.mgrid[0:F, 0:F].astype(np.float32); a += np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * s * s)) * r.uniform(.3, 1)
    a *= .6 + .8 * noise(F, F, 26, 15)
    yy, xx = np.mgrid[0:F, 0:F].astype(np.float32); e = np.clip(np.minimum.reduce([xx, yy, F - 1 - xx, F - 1 - yy]) / 20, 0, 1)
    return np.dstack([np.zeros((F, F, 3), np.float32) + col("#8d7674"), np.clip(a * .42 * (1 - t), 0, .5) * e])


def anim():
    s = stamper(); E = np.zeros((F, F, 4), np.float32); fr = []
    fr.append(comp(shadow(200, 30, 38, 20, .32), place(s, 1.13, 11, -8, -12, 1)))           # 0 nadlatuje
    fr.append(comp(shadow(204, 18, 24, 13, .5), place(s, 1.08, 8, -4, -7)))                 # 1
    fr.append(comp(shadow(212, 3, 5, 5, .8), place(s, .985, TILT, 0, 0)))                   # 2 UDERZENIE
    fr[2] = comp(dust(.15), fr[2])
    fr.append(comp(comp(comp(ink(0), dust(.45)), shadow(208, 7, 10, 7, .6)), place(s, 1.0, TILT, 0, 0)))   # 3 docisk
    fr.append(comp(comp(comp(ink(0), dust(.75)), shadow(204, 14, 34, 14, .42)), place(s, 1.06, TILT - 2, -2, -14)))  # 4 odrywa
    fr.append(comp(comp(ink(.04), shadow(196, 6, 40, 20, .18)), place(s, 1.12, TILT - 5, 0, -18, .30)))    # 5 znika
    for t in (.10, .24, .42, .62, .82, 1.0): fr.append(ink(t))                              # 6-11 tusz się rozlewa
    save("studio_a_anim.png", np.hstack([np.where(f[..., 3:] < .004, 0, f) for f in fr]))


if "mark" in WHAT:
    k = ink(1.0); save("studio_a_mark.png", np.where(k[..., 3:] < .004, 0, k))
if "anim" in WHAT: anim()
if "bg" in WHAT: background()
