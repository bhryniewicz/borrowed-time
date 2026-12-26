#!/usr/bin/env python3
"""Plansze sal walki (26.12.2026): sześć płaskich teł widzianych z góry, bez gniazd na pułapki – sama posadzka,
niski pas ściany u góry i detale piętra przy brzegach. Kamera i kadr jak `cellar_floor_v4` (1548×1080; widoczne
x 0–1400, resztę zakrywa panel). Środek (x 180–1340, y 330–960) zostaje pusty i spokojny.

    python3 art/v3/gen_room_boards.py [--out=assets/sprites/v3/cellar] [cellar archive boiler crypt chapel abyss]

Mapa wysokości + kolor + światła -> cieniowanie -> tusz -> pociągnięcia pędzla (jak bg3d_b/paint.py)."""
import os, sys
import cv2
import numpy as np
from numba import njit
from PIL import Image
from scipy.spatial import cKDTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
W, H = 1548, 1080
TOP = 64  # tyle px muru nad y = 0 – górę kadru zakrywa pasek trasy
WALL = 168  # dolna krawędź pasa ściany (w kadrze WALL + TOP)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); yy -= TOP
c = lambda *v: np.array(v, np.float32)
G = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def noise(sx, sy, seed):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(4):
        g = r.random((max(3, int(H / sy * 2**k)) + 3, max(3, int(W / sx * 2**k)) + 3)).astype(np.float32)
        o += a * cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC); t += a; a *= .5
    return o / t


class Board:
    def __init__(s, seed):
        s.rng = np.random.default_rng(seed); s.seed = seed
        s.h = np.zeros((H, W), np.float32); s.a = np.zeros((H, W, 3), np.float32) + .3
        s.e = np.zeros((H, W, 3), np.float32); s.sh = np.ones((H, W), np.float32); s.lights = []
        s.wx = xx + (noise(90, 90, seed + 1) - .5) * 12; s.wy = yy + (noise(90, 90, seed + 2) - .5) * 12

    # --- maski ---
    def rect(s, x0, y0, x1, y1, r=3.):
        qx = np.abs(s.wx * .35 + xx * .65 - (x0 + x1) / 2) - (x1 - x0) / 2 + r
        qy = np.abs(s.wy * .35 + yy * .65 - (y0 + y1) / 2) - (y1 - y0) / 2 + r
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r

    def ell(s, x, y, rx, ry):
        return (np.hypot((xx - x) / rx, (yy - y) / ry) - 1) * min(rx, ry)

    def poly(s, pts):
        m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.array(pts, np.int32) + [0, TOP]], 255)
        return cv2.distanceTransform(255 - m, cv2.DIST_L2, 5) - cv2.distanceTransform(m, cv2.DIST_L2, 5)

    def line(s, pts, w):
        m = np.full((H, W), 255, np.uint8); cv2.polylines(m, [np.array(pts, np.int32) + [0, TOP]], False, 0, 1)
        return cv2.distanceTransform(m, cv2.DIST_L2, 5) - w

    # --- kładzenie bryły: d = odległość (ujemna w środku), z = wysokość, bev = skos, drop = długość cienia ---
    def put(s, d, col, z=8., bev=5., drop=0, k=1.):
        d = np.asarray(d, np.float32); m = np.clip(.5 - d, 0, 1) * np.float32(k)
        if drop:
            sh = cv2.warpAffine(m, np.float32([[1, 0, drop * .5], [0, 1, drop]]), (W, H))
            s.sh *= 1 - .75 * G(sh, drop * .45 + 1) * (1 - m)
        s.h = s.h * (1 - m) + (z * np.clip(-d / bev, 0, 1)**.7 + s.h * .15) * m
        s.a = s.a * (1 - m[..., None]) + np.asarray(col, np.float32) * m[..., None]
        s.sh = s.sh * (1 - m) + m
        return m

    def tint(s, m, col, k=1.):
        m = (np.clip(m, 0, 1) * k)[..., None]; s.a = s.a * (1 - m) + c(*col) * m

    def glow(s, m, col, k=1.):
        s.e += np.clip(m, 0, 1)[..., None] * c(*col) * k

    def light(s, x, y, r, col, k=1., ry=None):
        s.lights.append((np.exp(-(((xx - x) / r)**2 + ((yy - y) / (ry or r))**2)), c(*col), k))

    # --- posadzki: fuga 0..1 (1 = środek kamienia), numer kamienia ---
    def stones(s, step, jit, joint):
        r = s.rng; nx, ny = int(W / step) + 4, int(H / step) + 4
        pts = np.array([((i - 1.5 + (j % 2) * .5) * step + r.uniform(-jit, jit), (j - 1.5) * step + r.uniform(-jit, jit))
                        for j in range(ny) for i in range(nx)])
        d, i = cKDTree(pts).query(np.c_[s.wx.ravel(), s.wy.ravel()], k=2)
        return np.clip((d[:, 1] - d[:, 0]).reshape(H, W) / joint, 0, 1).astype(np.float32), i[:, 0].reshape(H, W)

    def bond(s, bw, bh, joint, u=None, v=None, shift=.5):
        u = s.wx if u is None else u; v = s.wy if v is None else v
        j = np.floor(v / bh); uu = u + bw * shift * j; i = np.floor(uu / bw)
        fx, fy = uu - i * bw, v - j * bh
        e = np.minimum(np.minimum(fx, bw - fx), np.minimum(fy, bh - fy))
        return np.clip(e / joint, 0, 1), (i.astype(int) * 7919 + j.astype(int) * 104729) % 4096

    def floor(s, e, idx, base, var, z=5., gap=.45):
        v = s.rng.normal(0, 1, int(idx.max()) + 1).astype(np.float32)[idx]
        g = noise(26, 26, s.seed + 5) - .5; big = noise(330, 260, s.seed + 6) - .5
        s.a = c(*base) * (1 + v * var + g * .30 + big * .45)[..., None]
        t = ss(0, 1, e); s.a *= (gap + (1 - gap) * t)[..., None]
        s.h = t * z + g * 2.4 + noise(9, 9, s.seed + 7) * 1.1
        s.sh[:] = 1

    def cracks(s, n, k=.5, box=(60, 260, 1400, 1060)):
        for _ in range(n):
            x, y = s.rng.uniform(box[0], box[2]), s.rng.uniform(box[1], box[3]); a = s.rng.uniform(0, 6.3); p = [(x, y)]
            for _ in range(s.rng.integers(5, 12)):
                a += s.rng.normal(0, .5); x += np.cos(a) * 22; y += np.sin(a) * 22; p.append((x, y))
            m = np.clip(1.2 - s.line(p, 0), 0, 1); s.a *= (1 - k * m)[..., None]; s.h -= m * 2.5

    # --- pas ściany u góry ---
    def wall(s, base, bw=74, bh=30, var=.10):
        e, i = s.bond(bw, bh, 4.); v = s.rng.normal(0, 1, 4096).astype(np.float32)[i]
        m = np.clip(WALL - yy, 0, 1); g = noise(18, 18, s.seed + 9) - .5
        col = c(*base) * ((1 + v * var + g * .4) * (.42 + .58 * ss(0, 1, e)) * (.45 + .55 * np.clip((yy + TOP) / (WALL + TOP), 0, 1)))[..., None]
        s.a = s.a * (1 - m[..., None]) + col * m[..., None]; s.h = s.h * (1 - m) + (ss(0, 1, e) * 5 + g * 3) * m
        s.sh *= 1 - .62 * np.exp(-np.maximum(yy - WALL, 0) / 34) * (1 - m)
        s.put(s.rect(-40, WALL - 16, W + 40, WALL + 6), c(*base) * 1.05, 9, 6)   # listwa

    def side(s, x0, x1, base):
        s.put(s.rect(x0, WALL - 4, x1, H + 60), c(*base) * .8, 12, 9, 16)

    # --- przedmioty ---
    def candles(s, x, y, n=3, col=(1, .16, .12), k=1.):
        s.tint(np.clip(1 - s.ell(x, y + 6, 11 + n * 8, 13) / 4, 0, 1), (.42, .36, .36), .55)
        for i in range(n):
            px = x + (i - (n - 1) / 2) * 15 + s.rng.uniform(-2, 2); hh = s.rng.uniform(14, 34); py = y + s.rng.uniform(-3, 5)
            s.put(s.rect(px - 5, py - hh, px + 5, py + 5, 3), (.60, .52, .50), 7, 5, 5)
            f = s.ell(px, py - hh - 9, 4.2, 9); s.glow(1 - f / 2, (1, .55, .40), 1.1 * k)
        s.light(x, y, 165, col, 1.9 * k, 118); s.light(x, y - 12, 40, col, .9 * k)

    def grate(s, x, y, w, h, under=None):
        s.put(s.rect(x - 7, y - 7, x + w + 7, y + h + 7), (.20, .19, .23), 6, 4)
        m = s.put(s.rect(x, y, x + w, y + h, 1), (.025, .022, .035), 0, 2)
        if under: s.glow(m * (.35 + noise(40, 40, s.seed + 31)), under, .75)
        for i in range(int(w // 15)):
            bx = x + 8 + i * 15; d = s.rect(bx, y, bx + 6, y + h, 1); q = np.clip(.5 - d, 0, 1); s.put(d, (.22, .21, .25), 5, 3)
            s.e *= (1 - q)[..., None]

    def paper(s, x, y, w=30, h=22, a=None, tone=.62):
        a = s.rng.uniform(0, 3.1) if a is None else a; ca, sa = np.cos(a), np.sin(a)
        p = [(x + ca * u - sa * v, y + sa * u + ca * v) for u, v in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
        s.put(s.poly(p), c(tone, tone * .92, tone * .84) * s.rng.uniform(.75, 1.), 2, 2, 3)
        for q in (-.22, .05, .3):
            l = [(x + ca * u - sa * v, y + sa * u + ca * v) for u, v in ((-w * .34, h * q), (w * .30, h * q))]
            s.tint(1 - s.line(l, .3), (.2, .16, .17), .5)

    def barrel(s, x, y, r=30, col=(.30, .20, .17)):
        s.put(s.ell(x, y, r, r), c(*col) * .8, 14, 7, 16); s.put(s.ell(x, y, r - 7, r - 7), c(*col) * .62, 5, 3)
        s.put(np.abs(s.ell(x, y, r - 3, r - 3)) - 2, (.24, .23, .27), 8, 2)

    # --- obraz ---
    def render(s, amb, tone, dark=.255, haze=(.10, .09, .14), pool=1.):
        s.h, s.a, s.e, s.sh = (np.asarray(q, np.float32) for q in (s.h, s.a, s.e, s.sh))
        hh = G(s.h, .8); gx, gy = cv2.Sobel(hh, cv2.CV_32F, 1, 0) / 8, cv2.Sobel(hh, cv2.CV_32F, 0, 1) / 8
        rel = np.clip(1 + (gx * .62 + gy * .85) * .55, .40, 1.6)   # światło z lewej-góry
        L = np.ones((H, W, 3), np.float32) * c(*amb)
        L += np.exp(-(((xx - 740) / 640)**2 + ((yy - 620) / 420)**2))[..., None] * c(*tone) * .34 * pool
        L += np.exp(-(((xx - 740) / 620)**2 + ((yy - 395) / 125)**2))[..., None] * c(.62, .66, .74) * .34   # jaśniej pod szeregiem stworów
        for g, col, k in s.lights: L += np.asarray(g, np.float32)[..., None] * col * k
        img = s.a * L * (rel * s.sh)[..., None] * dark + s.e
        for q, k in ((9, .30), (34, .28)): img += G(s.e, q) * k
        calm = (ss(300, 400, yy) * ss(110, 260, xx) * ss(1420, 1290, xx) * ss(1000, 900, yy))[..., None] * .5
        img = img * (1 - calm) + G(img, 5) * calm
        y0 = img.max(2, keepdims=True); img = img / (1 + .55 * y0); g = np.clip(img, 0, 1)**(1 / 1.9)
        ink = np.clip(np.hypot(gx, gy) * .55 - .35, 0, 1)[..., None] * .55 * (1 - calm); g = g * (1 - ink) + c(.045, .04, .065) * ink
        f = ss(.42, .85, noise(560, 170, s.seed + 40)) * np.clip(ss(700, 1016, yy) + ss(240, 0, xx) + .3, 0, 1) * .34
        g = g * (1 - f[..., None]) + c(*haze) * 1.15 * f[..., None]
        v = 1 - .50 * ss(.62, 1.22, np.hypot((xx - 730) / 880, (yy - 520) / 610)); g = g + (g - .22) * .30 * (1 - .6 * calm); g = np.clip(g * v[..., None], .015, 1)
        return s.paint(g.astype(np.float32))

    def paint(s, src):
        gr = G(src.mean(2), 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
        J = [G(q, 7) for q in (gx * gx, gy * gy, gx * gy)]
        ang = (.5 * np.arctan2(-2 * J[2], (J[1] - J[0]) + 2.5e-4)).astype(np.float32); rs = np.random.default_rng(s.seed)
        tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7)
        tex = np.clip((tex - tex.mean()) / tex.std() * .22 + .5, 0, 1); cv = G(src, 16).copy()
        for i, (wd, ln, step, thr) in enumerate([(20, 62, 13, 0), (10, 34, 7, .018), (5.5, 20, 4, .028), (3, 11, 2.4, .04), (1.7, 7, 1.6, .06)]):
            ref = G(src, wd * .38); err = G(np.abs(cv - ref).sum(2) / (ref.mean(2) * 2.2 + .15), wd * .4)
            a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step))
            px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
            keep = err[py.astype(int), px.astype(int)] > thr; px, py = px[keep], py[keep]; o = rs.permutation(len(px))
            jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .45
            strokes(cv, ref.astype(np.float32), ang, px[o], py[o], float(ln), float(wd), jit, tex, i)
        p = cv * .74 + src * .26; r = p.mean(2); rel = r - G(r, 1.6); p += (rel * .35 - np.roll(rel, (1, 1), (0, 1)) * .35)[..., None]
        return (np.clip(p, 0, 1) * 255 + rs.uniform(-.5, .5, p.shape)).round().clip(0, 255).astype(np.uint8)


@njit(cache=False)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed):
    np.random.seed(seed); h, w, _ = cv.shape; th, tw = tex.shape
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i]); a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .10; hue = jit[i, 4] * .012
        r0, r1, r2 = ref[y, x, 0] * k + hue, ref[y, x, 1] * k, ref[y, x, 2] * k - hue
        cu = jit[i, 5] * .25 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8) * .9 * min(1., max(0., t * 1.9 + du * .9 - .55)); z = 1 + (t - .5) * .10
                cv[q, p, 0] += (r0 * z - cv[q, p, 0]) * m; cv[q, p, 1] += (r1 * z - cv[q, p, 1]) * m; cv[q, p, 2] += (r2 * z - cv[q, p, 2]) * m


def cellar():
    """Piwnica Zakładowa: nieregularne płyty, zielone światło ze zsypu z lewej, świece, kratka ściekowa."""
    b = Board(11); e, i = b.stones(92, 30, 9); b.floor(e, i, (.22, .215, .275), .10); b.cracks(12)
    moss = ss(.55, .75, noise(80, 80, 12)) * (1 - ss(0, 1, e)) * ss(620, 120, xx); b.tint(moss, (.10, .22, .12), .8)
    b.wall((.21, .20, .26)); b.side(-30, 26, (.21, .20, .26))
    d = b.rect(96, 36, 206, 196, 40); b.put(b.rect(82, 20, 220, WALL + 4, 52), (.27, .27, .32), 11, 8, 10); b.put(d, (.03, .05, .04), 0, 3)
    for k in range(7): b.put(b.rect(104, 60 + k * 20, 198, 72 + k * 20, 1), c(.10, .19, .12) * (.5 + k * .16), 5, 3)
    b.light(150, 210, 190, (.30, .95, .34), 1.0, 170); b.light(150, 110, 70, (.3, .9, .3), .7)
    for x in (560, 1040): b.put(b.rect(x, 60, x + 58, WALL - 18, 2), (.34, .05, .08), 4, 4, 6); b.tint(1 - b.rect(x + 25, 80, x + 32, 130, 1), (.6, .5, .48), .6); b.tint(1 - b.rect(x + 16, 94, x + 41, 101, 1), (.6, .5, .48), .6)
    for x in (390, 800, 1235): b.put(b.rect(x, 0, x + 46, WALL + 14, 3), (.25, .245, .30), 13, 9, 14)
    b.grate(640, 196, 130, 34)
    b.candles(1160, 214, 4); b.candles(1345, 560, 3, k=.7); b.candles(62, 800, 3, k=.7); b.barrel(1330, 236, 34); b.barrel(1376, 300, 28); b.barrel(66, 560, 30)
    return b.render((.72, .72, .92), (.80, .80, 1.0))


def archive():
    """Archiwum Spraw: ciemna klepka, regały i kartoteki pod ścianą, rozsypane akta, bursztynowe lampy."""
    b = Board(22); e, i = b.bond(230, 34, 2.6, u=b.wx, v=b.wy, shift=.37); b.floor(e, i, (.255, .185, .165), .11, 3., .55)
    b.a *= (1 + (noise(240, 7, 23) - .5) * .5)[..., None]
    b.wall((.20, .165, .19)); r = b.rng
    for x in (60, 250, 440, 830, 1020, 1210):
        b.put(b.rect(x, 4, x + 178, WALL + 26), (.20, .125, .11), 14, 6, 16)
        for q in range(3):
            y = 14 + q * 58; b.put(b.rect(x + 10, y, x + 168, y + 50, 1), (.035, .025, .035), 0, 3); p = x + 13
            while p < x + 158:
                w = r.uniform(7, 15); hh = r.uniform(26, 44); col = [(.36, .11, .11), (.33, .25, .20), (.20, .19, .27), (.44, .37, .31), (.17, .23, .20)][r.integers(5)]
                if r.random() > .12 and p + w < x + 167: b.put(b.rect(p, y + 49 - hh, p + w - 1, y + 49, 1), col, 4, 3)
                p += w
    b.put(b.rect(640, 40, 806, WALL + 34), (.22, .22, .25), 14, 6, 16)   # kartoteka
    for q in range(3):
        for z in range(3): b.put(b.rect(650 + z * 51, 50 + q * 48, 696 + z * 51, 92 + q * 48), (.27, .265, .30), 7, 4); b.put(b.rect(664 + z * 51, 60 + q * 48, 684 + z * 51, 70 + q * 48, 1), (.55, .48, .42), 2, 2)
    for x in (628, 1010, 240): b.glow(1 - b.ell(x + 4, 60, 8, 12) / 3, (1, .52, .28), .8); b.light(x + 4, 110, 210, (1, .50, .24), 1.3, 190)
    for x0, y0, n, sx, sy in ((330, 232, 9, 210, 22), (1100, 236, 9, 220, 24), (70, 760, 9, 44, 120), (1350, 740, 9, 34, 150), (700, 972, 9, 420, 16)):
        for _ in range(n): b.paper(r.normal(x0, sx * .6), r.normal(y0, sy * .6))
    for x, y in ((44, 470), (50, 560), (1376, 420)):   # sterty teczek
        for q in range(4): b.put(b.rect(x - 32 + q * 2, y - 24 - q * 5, x + 32 + q * 2, y + 24 - q * 5), [(.40, .33, .27), (.36, .11, .11)][q % 2], 6, 3, 8)
    b.light(70, 520, 170, (1, .55, .2), .35)
    return b.render((.70, .62, .74), (.98, .78, .66), haze=(.13, .10, .10))


def boiler():
    """Kotłownia: nitowane blachy, rury wzdłuż ściany, żar pod kratami przy brzegach."""
    b = Board(33); e, i = b.bond(300, 214, 3.2, shift=.44); b.floor(e, i, (.225, .205, .215), .06, 4., .5)
    rust = ss(.56, .78, noise(150, 150, 35)); b.tint(rust, (.27, .135, .095), .55)
    u = b.wx + 300 * .44 * np.floor(b.wy / 214); fx, fy = u % 300, b.wy % 214
    for ax in (16, 105, 195, 284):
        for ay in (16, 107, 198): m = np.clip(1.5 - (np.hypot(fx - ax, fy - ay) - 4), 0, 1); b.h += m * 3; b.a *= (1 + m * .22)[..., None]
    b.wall((.19, .165, .175), 60, 26); b.side(-30, 24, (.18, .16, .17))
    for x in (300, 940):   # piece
        b.put(b.rect(x, 0, x + 210, WALL + 30, 14), (.20, .17, .18), 17, 10, 18); b.put(b.ell(x + 105, 122, 52, 46), (.26, .22, .22), 9, 6)
        m = b.put(b.ell(x + 105, 122, 40, 34), (.05, .02, .02), 0, 3); b.glow(m * (.5 + noise(22, 30, 36)), (1, .13, .045), 1.)
        for q in range(5): d = b.rect(x + 72 + q * 15, 88, x + 77 + q * 15, 158, 1); b.e *= np.clip(d + .5, 0, 1)[..., None]; b.put(d, (.12, .09, .10), 5, 3)
        b.light(x + 105, 220, 230, (1, .22, .09), 1.6, 150); b.light(x + 105, 130, 90, (1, .3, .1), .8)
    for y, w in ((22, 11), (58, 8)):
        b.put(b.line([(-20, y), (290, y)], w), (.31, .225, .20), 13, 11, 12); b.put(b.line([(520, y), (930, y)], w), (.31, .225, .20), 13, 11, 12); b.put(b.line([(1160, y), (W, y)], w), (.31, .225, .20), 13, 11, 12)
    b.put(b.line([(60, 20), (60, 1100)], 13), (.30, .215, .19), 15, 13, 16); b.put(b.line([(94, 60), (94, 560), (-20, 560)], 8), (.27, .25, .27), 11, 8, 12)
    for y in (300, 620, 900): b.put(b.rect(40, y, 80, y + 22), (.27, .25, .27), 17, 5, 8)
    b.put(b.line([(700, 60), (700, 190)], 9), (.31, .225, .20), 12, 9, 10); b.put(b.ell(700, 128, 30, 30), (.45, .06, .07), 9, 5, 8); b.put(b.ell(700, 128, 21, 21), (.14, .12, .13), 3, 3)
    for a in range(5): b.put(b.line([(700, 128), (700 + 24 * np.cos(a * 1.257), 128 + 24 * np.sin(a * 1.257))], 3), (.45, .06, .07), 8, 3)
    for x, y, w, h in ((170, 942, 170, 40), (1130, 942, 160, 40), (1330, 470, 54, 130)): b.grate(x, y, w, h, (1, .12, .04)); b.light(x + w / 2, y + h / 2, 130, (1, .20, .08), 1.1)
    for _ in range(26): b.put(b.ell(b.rng.normal(1330, 26), b.rng.normal(230, 16), *b.rng.uniform(8, 17, 2)), (.075, .065, .075), 7, 6, 6)   # węgiel
    return b.render((.70, .62, .70), (.95, .80, .78), haze=(.13, .09, .09))


def crypt():
    """Krypta Założycieli: duże płyty na mijankę, wieka sarkofagów pod ścianą, kości, zimne światło."""
    b = Board(44); e, i = b.bond(168, 96, 5.5); b.floor(e, i, (.195, .225, .275), .075, 5., .5); b.cracks(20, .55)
    b.wall((.175, .20, .25), 96, 38); b.side(-30, 24, (.175, .20, .25)); r = b.rng
    for x in (70, 330, 810, 1070, 1330):   # nisze z sarkofagami
        b.put(b.rect(x, 14, x + 200, WALL + 2, 42), (.225, .25, .30), 10, 8, 8); b.put(b.rect(x + 14, 28, x + 186, WALL + 2, 34), (.03, .035, .055), 0, 4)
        b.put(b.rect(x + 22, 86, x + 178, WALL + 34, 5), (.26, .285, .335), 16, 9, 18); b.put(b.rect(x + 34, 98, x + 166, 134, 3), (.215, .24, .29), 6, 4)
        b.put(b.ell(x + 60, 116, 13, 14), (.33, .35, .39), 8, 7); b.put(b.rect(x + 76, 106, x + 156, 128, 9), (.30, .32, .365), 7, 7)
        for q in range(2): b.tint(1 - b.rect(x + 56, 158 + q * 14, x + 144 - q * 22, 162 + q * 14, 1), (.07, .08, .11), .9)
    b.put(b.rect(596, 0, 762, WALL + 6, 60), (.25, .275, .33), 14, 9, 14); b.put(b.rect(616, 24, 742, WALL + 6, 50), (.06, .08, .14), 0, 4)
    b.put(b.poly([(679, 34), (700, 58), (722, 92), (714, WALL), (644, WALL), (636, 92), (658, 58)]), (.155, .18, .235), 14, 16)
    b.put(b.poly([(679, 34), (702, 66), (694, 98), (664, 98), (656, 66)]), (.19, .215, .275), 13, 9, 7); b.put(b.poly([(679, 48), (692, 70), (687, 92), (671, 92), (666, 70)]), (.008, .010, .02), 0, 3)
    for q in (-22, -9, 8, 23): b.tint(1 - b.line([(679 + q * .5, 104), (679 + q, WALL)], .8), (.05, .06, .10), .8)   # zakapturzony założyciel
    b.light(679, 200, 260, (.42, .66, 1.0), 1.15, 180); b.light(679, 110, 60, (.45, .65, 1), .7)
    for x in (292, 1040): b.candles(x, 214, 3, (.42, .62, 1.), .75)
    b.candles(60, 640, 3, (.42, .62, 1.), .7); b.candles(1350, 840, 3, (.42, .62, 1.), .6)
    for x0, y0 in ((200, 950), (1350, 330), (1330, 950), (66, 300)):
        for _ in range(9):
            x, y, a = r.normal(x0, 24), r.normal(y0, 16), r.uniform(0, 3.1); q = c(np.cos(a), np.sin(a)) * r.uniform(9, 19)
            b.put(b.line([(x - q[0], y - q[1]), (x + q[0], y + q[1])], 2.6), (.52, .50, .48), 5, 3, 4)
            for z in (-1, 1): b.put(b.ell(x + z * q[0], y + z * q[1], 4.5, 4.5), (.54, .52, .50), 5, 4)
        b.put(b.ell(x0, y0 - 6, 14, 13), (.56, .54, .51), 10, 9, 7); [b.put(b.ell(x0 + z * 5, y0 - 4, 3.6, 4), (.03, .03, .05), 0, 2) for z in (-1, 1)]
    return b.render((.70, .76, .96), (.74, .86, 1.05), haze=(.09, .12, .17))


def chapel():
    """Kaplica Zakładowa: posadzka w ukośne płyty, wytarty chodnik, ołtarz, ławki i plamy światła z witraży."""
    b = Board(55); u, v = (b.wx + b.wy) * .7071, (b.wx - b.wy) * .7071; e, i = b.bond(118, 118, 4., u=u, v=v + 1180, shift=0)
    b.floor(e, i, (.245, .195, .255), .05, 4., .55); b.a *= (1 + .07 * np.where((np.floor(u / 118) + np.floor((v + 1180) / 118)) % 2 > 0, 1, -1))[..., None]; b.cracks(9, .45)
    wear = .72 + .28 * ss(.35, .62, noise(120, 70, 56)); m = np.clip(.5 - b.rect(610, 150, 790, H + 60), 0, 1); b.h = b.h * (1 - m * .8)
    b.tint(m * wear, (.165, .085, .125), .70)
    for x in (622, 772): b.tint(np.clip(1 - b.rect(x, 150, x + 6, H + 60, 1), 0, 1) * wear, (.33, .22, .24), .45)
    b.wall((.205, .165, .215), 84, 34); b.side(-30, 24, (.20, .16, .21))
    for x, col in ((150, (.75, .10, .22)), (400, (.42, .20, .85)), (930, (.42, .20, .85)), (1180, (.75, .10, .22))):
        d = b.rect(x, 18, x + 84, 150, 40); b.put(d - 9, (.27, .225, .28), 10, 7); g = b.put(d, (.05, .03, .07), 0, 3)
        pane = (.45 + .75 * noise(34, 34, 57)) * (np.abs((xx - x - 42) % 28 - 14) < 12.5) * ((yy + np.abs(xx - x - 42) * .7) % 34 > 3); b.glow(g * pane, col, .62)
        q = b.poly([(x + 4, 232), (x + 80, 232), (x + 122, 420), (x + 34, 420)]); k = np.clip(.5 - q / 12, 0, 1); b.lights.append((G(k * (.5 + .5 * pane), 5), c(*col), .60)); b.light(x + 42, 120, 100, col, .4)
    b.put(b.rect(560, 96, 840, WALL + 46, 4), (.20, .175, .22), 18, 9, 20); b.put(b.rect(580, 88, 820, 130, 2), (.36, .06, .10), 6, 5); b.put(b.rect(690, 8, 710, 104, 2), (.40, .34, .36), 10, 6, 8); b.put(b.rect(660, 34, 740, 52, 2), (.40, .34, .36), 10, 6, 8)
    b.candles(600, 104, 3, k=.45); b.candles(800, 104, 3, k=.45)
    for y in (330, 440, 550, 660, 770):   # ławki przy brzegach
        b.put(b.rect(-20, y, 104, y + 40), (.235, .125, .125), 14, 6, 16); b.put(b.rect(-20, y - 4, 104, y + 9), (.30, .165, .155), 17, 4)
        b.put(b.rect(1352, y, W, y + 40), (.235, .125, .125), 14, 6, 16); b.put(b.rect(1352, y - 4, W, y + 9), (.30, .165, .155), 17, 4)
    b.candles(190, 956, 4, k=.7); b.candles(1310, 956, 3, k=.7)
    return b.render((.74, .66, .86), (.96, .80, .98), haze=(.14, .08, .13))


def abyss():
    """Otchłań: bazaltowa wyspa nad przepaścią, żar w szczelinach przy brzegach, łańcuchy, brak ścian."""
    b = Board(66); e, i = b.stones(126, 44, 7); b.floor(e, i, (.205, .200, .228), .085, 6., .42); b.cracks(16, .6)
    n = (noise(170, 150, 67) - .5) * 170 + (noise(40, 40, 68) - .5) * 46
    d = np.minimum(np.minimum(xx - 74, 1500 - xx), np.minimum(yy - 176, 1004 - yy)) + n * .55   # odległość od krawędzi w głąb wyspy
    out = np.clip(.5 - d, 0, 1); hot = ss(96, 0, d) * (1 - ss(0, .55, e)); b.glow(hot * (1 - out), (1, .16, .05), .62)
    lip = ss(0, 14, d); b.h = b.h * lip; deep = ss(0, -110, d)
    rock = noise(70, 26, 69); side = c(.17, .10, .115) * (.5 + rock)[..., None] * (1 - deep)[..., None] + c(.018, .010, .02)
    b.a = b.a * (1 - out[..., None]) + side * out[..., None]; b.h = b.h * (1 - out) + rock * 22 * (1 - deep) * out
    b.glow(out * ss(.52, .80, noise(300, 90, 70)) * deep, (.55, .05, .05), .42); b.a *= (1 - .45 * ss(26, 0, d) * (1 - out))[..., None]
    for pts in ([(-20, 60), (70, 130), (128, 262)], [(520, -20), (556, 100), (586, 218)], [(930, -20), (904, 100), (884, 214)], [(W, 90), (1400, 150), (1330, 262)], [(-20, 1000), (90, 930), (190, 840)]):
        p = np.array(pts, float); t = np.linspace(0, 1, 60)[:, None]; q = (1 - t)**2 * p[0] + 2 * t * (1 - t) * p[1] + t * t * p[2]; L = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
        for k, l in enumerate(np.arange(0, L[-1], 21)):
            x, y = np.interp(l, L, q[:, 0]), np.interp(l, L, q[:, 1]); a = np.arctan2(p[2][1] - p[0][1], p[2][0] - p[0][0]); ca, sa = np.cos(a), np.sin(a); uu, vv = (xx - x) * ca + (yy - y) * sa, -(xx - x) * sa + (yy - y) * ca
            b.e *= np.clip((np.hypot(uu / 15, vv / 9) - 1) * 9 + 1, 0, 1)[..., None]
            b.put((np.abs(np.hypot(uu / 14, vv / 7.5) - .8) - .28) * 8 if k % 2 == 0 else np.maximum(np.abs(vv) - 3, np.abs(uu) - 13), (.30, .27, .31), 9, 4, 6)
        b.put(b.ell(p[2][0], p[2][1], 21, 19), (.27, .24, .28), 12, 6, 9); b.put(b.ell(p[2][0], p[2][1], 10, 9), (.04, .03, .05), 0, 3)
    for x, y in ((90, 560), (1370, 620), (720, 1000), (1180, 190), (330, 190)): b.light(x, y, 210, (1, .14, .08), .5, 110)
    return b.render((.70, .66, .78), (.86, .84, .98), haze=(.12, .05, .07))


if __name__ == "__main__":
    out = next((a[6:] for a in sys.argv[1:] if a.startswith("--out=")), os.path.join(ROOT, "assets/sprites/v3/cellar"))
    for name in [a for a in sys.argv[1:] if a[0] != "-"] or ["cellar", "archive", "boiler", "crypt", "chapel", "abyss"]:
        img = globals()[name](); Image.fromarray(img).save(f"{out}/room_{name}.png", optimize=True)
        print(name, "środek: średnia %.0f, odch. %.0f" % (img[330:960, 180:1340].mean(), img[330:960, 180:1340].mean(2).std()))
