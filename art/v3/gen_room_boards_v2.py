#!/usr/bin/env python3
"""Plansze sal walki v2 (29.12.2026): niższa ściana, większa posadzka, ostry obraz. Podmiana gen_room_boards.py
(tamte pliki i wpisy zostają: room_<x>.png). Kadr gry ten sam (1548×1080), plik 2× większy (3096×2160).

    python3 art/v3/gen_room_boards_v2.py [--out=assets/sprites/v3/cellar] [cellar archive boiler crypt chapel abyss]

Dolna krawędź ściany: 150 px kadru (było 232). Bez rozmywania środka. Drzwi stoją w ścianie, a schodki, rampa albo
koryto schodzą z nich do DOOR_END, gdzie zaczynają się drogi stworów (data/rooms.json, entries, y 308–313 świata);
gdy tamte punkty pójdą wyżej, wystarczy zmniejszyć DOOR_END.
Mapa wysokości + kolor + światła -> cieniowanie -> tusz -> pociągnięcia pędzla. Współrzędne w px kadru gry."""
import contextlib, os, sys
import cv2
import numpy as np
from numba import njit
from PIL import Image
from scipy.spatial import cKDTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
S = 2  # px pliku na px kadru
FW, FH = 1548, 1080
WALL = 150  # dolna krawędź ściany w kadrze
DOOR_END = 256  # dokąd schodzą schodki spod drzwi
W, H = FW * S, FH * S
yy, xx = (np.mgrid[0:H, 0:W].astype(np.float32) + .5) / S
c = lambda *v: np.array(v, np.float32)
G = lambda a, s: cv2.GaussianBlur(a, (0, 0), s * S)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def noise(sx, sy, seed):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(4):
        g = r.random((max(3, int(H / S / sy * 2**k)) + 3, max(3, int(W / S / sx * 2**k)) + 3)).astype(np.float32)
        o += a * cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC); t += a; a *= .5
    return o / t


class Board:
    def __init__(s, seed):
        s.rng = np.random.default_rng(seed); s.seed = seed; s.ox = s.oy = 0
        s.h = np.zeros((H, W), np.float32); s.a = np.zeros((H, W, 3), np.float32) + .3
        s.e = np.zeros((H, W, 3), np.float32); s.sh = np.ones((H, W), np.float32); s.lights = []
        s.wx = xx + (noise(90, 90, seed + 1) - .5) * 12; s.wy = yy + (noise(90, 90, seed + 2) - .5) * 12

    @contextlib.contextmanager
    def win(s, x0, y0, x1, y1):
        """Rysowanie drobiazgu tylko w wycinku kadru (szybkość)."""
        global W, H, xx, yy
        x0, y0 = max(0, int(x0 * S)), max(0, int(y0 * S)); x1, y1 = min(W, int(x1 * S)), min(H, int(y1 * S))
        if x1 - x0 < 4 or y1 - y0 < 4: x0, y0, x1, y1 = 0, 0, 8, 8
        q = np.s_[y0:y1, x0:x1]; keep = (W, H, xx, yy, s.h, s.a, s.e, s.sh, s.wx, s.wy, s.ox, s.oy)
        s.h, s.a, s.e, s.sh, s.wx, s.wy = (k[q] for k in (s.h, s.a, s.e, s.sh, s.wx, s.wy)); xx, yy = xx[q], yy[q]
        W, H, s.ox, s.oy = x1 - x0, y1 - y0, x0, y0
        yield
        part = (s.h, s.a, s.e, s.sh)
        W, H, xx, yy, s.h, s.a, s.e, s.sh, s.wx, s.wy, s.ox, s.oy = keep
        for full, p in zip((s.h, s.a, s.e, s.sh), part): full[q] = p

    # --- maski (odległość w px kadru, ujemna w środku) ---
    def rect(s, x0, y0, x1, y1, r=3.):
        qx = np.abs(s.wx * .25 + xx * .75 - (x0 + x1) / 2) - (x1 - x0) / 2 + r
        qy = np.abs(s.wy * .25 + yy * .75 - (y0 + y1) / 2) - (y1 - y0) / 2 + r
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r

    def arch(s, x0, y0, x1, y1, r):
        """Łuk: zaokrąglona góra, prosty dół."""
        return np.maximum(s.rect(x0, y0, x1, y1 + r + 8, r), yy - y1)

    def ell(s, x, y, rx, ry):
        return (np.hypot((xx - x) / rx, (yy - y) / ry) - 1) * min(rx, ry)

    def _px(s, pts):
        return np.round(np.array(pts, float) * S - (s.ox, s.oy)).astype(np.int32)

    def poly(s, pts):
        m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [s._px(pts)], 255)
        return (cv2.distanceTransform(255 - m, cv2.DIST_L2, 5) - cv2.distanceTransform(m, cv2.DIST_L2, 5)) / S

    def line(s, pts, w):
        m = np.full((H, W), 255, np.uint8); cv2.polylines(m, [s._px(pts)], False, 0, 1)
        return cv2.distanceTransform(m, cv2.DIST_L2, 5) / S - w

    # --- kładzenie bryły: d = odległość, z = wysokość, bev = skos, drop = długość cienia ---
    def put(s, d, col, z=8., bev=5., drop=0, k=1.):
        d = np.asarray(d, np.float32); m = np.clip(.5 - d * S, 0, 1) * np.float32(k)
        if drop:
            sh = cv2.warpAffine(m, np.float32([[1, 0, drop * .5 * S], [0, 1, drop * S]]), (W, H))
            s.sh = s.sh * (1 - .75 * G(sh, drop * .35 + .8) * (1 - m))
        s.h = s.h * (1 - m) + (z * np.clip(-d / bev, 0, 1)**.7 + s.h * .15) * m
        s.a = s.a * (1 - m[..., None]) + np.asarray(col, np.float32) * m[..., None]
        s.sh = s.sh * (1 - m) + m
        return m

    def tint(s, m, col, k=1.):
        m = (np.clip(m, 0, 1) * k)[..., None]; s.a = s.a * (1 - m) + c(*col) * m

    def glow(s, m, col, k=1.):
        s.e = s.e + np.clip(m, 0, 1)[..., None] * c(*col) * k

    def light(s, x, y, r, col, k=1., ry=None):
        s.lights.append((x, y, r, ry or r, c(*col), k))

    # --- posadzki: fuga 0..1 (1 = środek kamienia), numer kamienia ---
    def stones(s, step, jit, joint):
        r = s.rng; nx, ny = int(FW / step) + 4, int(FH / step) + 4
        pts = np.array([((i - 1.5 + (j % 2) * .5) * step + r.uniform(-jit, jit), (j - 1.5) * step + r.uniform(-jit, jit))
                        for j in range(ny) for i in range(nx)])
        d, i = cKDTree(pts).query(np.c_[s.wx.ravel(), s.wy.ravel()], k=2, workers=-1)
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
        s.a = c(*base) * (1 + v * var + g * .34 + big * .45)[..., None]
        t = ss(0, 1, e); s.a *= (gap + (1 - gap) * t)[..., None]
        s.h = t * z + g * 2.6 + noise(9, 9, s.seed + 7) * 1.3 + noise(3.2, 3.2, s.seed + 8) * .7

    def cracks(s, n, k=.5, box=(60, 200, 1400, 1060)):
        for _ in range(n):
            x, y = s.rng.uniform(box[0], box[2]), s.rng.uniform(box[1], box[3]); a = s.rng.uniform(0, 6.3); p = [(x, y)]
            for _ in range(s.rng.integers(6, 14)):
                a += s.rng.normal(0, .5); x += np.cos(a) * 18; y += np.sin(a) * 18; p.append((x, y))
            q = np.array(p)
            with s.win(q[:, 0].min() - 8, q[:, 1].min() - 8, q[:, 0].max() + 8, q[:, 1].max() + 8):
                m = np.clip(1.3 - s.line(p, 0), 0, 1); s.a = s.a * (1 - k * m)[..., None]; s.h = s.h - m * 2.5

    # --- ściana u góry ---
    def wall(s, base, bw=74, bh=27, var=.10):
        with s.win(0, 0, FW, WALL + 130):
            e, i = s.bond(bw, bh, 3.6, v=s.wy - WALL + bh * 20); v = s.rng.normal(0, 1, 4096).astype(np.float32)[i]
            m = np.clip((WALL - yy) * S, 0, 1); g = noise(18, 18, s.seed + 9) - .5
            lit = .50 + .60 * np.clip(yy / WALL, 0, 1)
            col = c(*base) * ((1 + v * var + g * .4) * (.38 + .62 * ss(0, 1, e)) * lit)[..., None]
            s.a = s.a * (1 - m[..., None]) + col * m[..., None]; s.h = s.h * (1 - m) + (ss(0, 1, e) * 5 + g * 3) * m
            s.sh = s.sh * (1 - .60 * np.exp(-np.maximum(yy - WALL, 0) / 26) * (1 - m))
            s.put(s.rect(-40, WALL - 13, FW + 40, WALL + 5), c(*base) * 1.12, 9, 5)   # listwa

    def side(s, x0, x1, base):
        s.put(s.rect(x0, WALL - 4, x1, FH + 60), c(*base) * .8, 12, 9, 16)

    # --- przedmioty ---
    def steps(s, x, w, col, n=5, lit=None):
        """Schodki spod drzwi na posadzkę; ostatni stopień kończy się w DOOR_END."""
        with s.win(x - w / 2 - 60, WALL - 20, x + w / 2 + 60, DOOR_END + 50):
            y = WALL - 2; dy = (DOOR_END - y) / n
            s.put(s.rect(x - w / 2 - 9, y, x + w / 2 + 9, DOOR_END + 4, 3), c(*col) * .8, 7, 5, 9)
            for k in range(n):
                a = y + k * dy; tone = c(*col) * (1.18 - k * .05)
                s.put(s.rect(x - w / 2, a + 1, x + w / 2, a + dy - 1.5, 2), tone, 10 - k * 1.3, 4, 5)
                s.tint(1 - s.rect(x - w / 2 + 2, a + dy - 7, x + w / 2 - 2, a + dy - 2, 1), (.05, .045, .07), .55)   # podstopnica
                if lit: s.glow(np.clip(1 - s.rect(x - w / 2 + 3, a + 2, x + w / 2 - 3, a + dy - 9, 2) / 3, 0, 1), lit, .10 * (1 - k / n))

    def candles(s, x, y, n=3, col=(1, .16, .12), k=1.):
        with s.win(x - 70, y - 80, x + 70, y + 50):
            s.tint(np.clip(1 - s.ell(x, y + 6, 11 + n * 8, 13) / 4, 0, 1), (.42, .36, .36), .55)
            for i in range(n):
                px = x + (i - (n - 1) / 2) * 15 + s.rng.uniform(-2, 2); hh = s.rng.uniform(14, 34); py = y + s.rng.uniform(-3, 5)
                s.put(s.rect(px - 5, py - hh, px + 5, py + 5, 3), (.60, .52, .50), 7, 5, 5)
                f = s.ell(px, py - hh - 8, 3.4, 8); s.glow(1 - f / 1.6, (1, .55, .40), 1.1 * k)
        s.light(x, y, 165, col, 1.7 * k, 118); s.light(x, y - 12, 40, col, .9 * k)

    def grate(s, x, y, w, h, under=None):
        with s.win(x - 30, y - 30, x + w + 30, y + h + 30):
            s.put(s.rect(x - 7, y - 7, x + w + 7, y + h + 7), (.24, .23, .27), 6, 4)
            m = s.put(s.rect(x, y, x + w, y + h, 1), (.025, .022, .035), 0, 2)
            if under: s.glow(m * (.35 + noise(40, 40, s.seed + 31)), under, .75)
            for i in range(int(w // 15)):
                bx = x + 8 + i * 15; d = s.rect(bx, y, bx + 6, y + h, 1); q = np.clip(.5 - d * S, 0, 1)
                s.put(d, (.27, .26, .30), 5, 3); s.e = s.e * (1 - q)[..., None]

    def paper(s, x, y, w=30, h=22, a=None, tone=.62):
        a = s.rng.uniform(0, 3.1) if a is None else a; ca, sa = np.cos(a), np.sin(a); col = c(tone, tone * .92, tone * .84) * s.rng.uniform(.75, 1.)
        with s.win(x - 40, y - 40, x + 40, y + 40):
            at = lambda u, v: (x + ca * u - sa * v, y + sa * u + ca * v)
            s.put(s.poly([at(-w / 2, -h / 2), at(w / 2, -h / 2), at(w / 2, h / 2), at(-w / 2, h / 2)]), col, 2, 2, 3)
            for q in (-.28, -.08, .12, .32): s.tint(1 - s.line([at(-w * .36, h * q), at(w * .32, h * q)], .1) * 1.4, (.2, .16, .17), .55)

    def barrel(s, x, y, r=30, col=(.34, .22, .18)):
        with s.win(x - 70, y - 60, x + 80, y + 90):
            s.put(s.ell(x, y, r, r), c(*col) * .8, 14, 6, 16); s.put(s.ell(x, y, r - 7, r - 7), c(*col) * .7, 5, 3)
            for q in (-.42, 0, .42): s.tint((1 - np.abs(xx - x - q * r) * 1.2) * (s.ell(x, y, r - 8, r - 8) < 0), (.08, .05, .05), .8)
            s.put(np.abs(s.ell(x, y, r - 3, r - 3)) - 2, (.27, .26, .30), 8, 2)

    # --- obraz ---
    def render(s, amb, tone, dark=.315, haze=(.10, .09, .14), pool=1.):
        hh = G(s.h.astype(np.float32), .55); gx, gy = cv2.Sobel(hh, cv2.CV_32F, 1, 0) / 8 * S, cv2.Sobel(hh, cv2.CV_32F, 0, 1) / 8 * S
        rel = np.clip(1 + (gx * .62 + gy * .85) * .52, .36, 1.7)   # światło z lewej-góry
        L = np.ones((H, W, 3), np.float32) * c(*amb)
        L += np.exp(-(((xx - 720) / 700)**2 + ((yy - 600) / 470)**2))[..., None] * c(*tone) * .40 * pool
        for l in s.lights:
            if len(l) == 3: L += np.asarray(l[0], np.float32)[..., None] * l[1] * l[2]
            else: L += np.exp(-(((xx - l[0]) / l[2])**2 + ((yy - l[1]) / l[3])**2))[..., None] * l[4] * l[5]
        img = s.a * L * (rel * s.sh)[..., None] * dark + s.e
        for q, k in ((7, .26), (30, .24)): img += G(s.e.astype(np.float32), q) * k
        y0 = img.max(2, keepdims=True); img = img / (1 + .55 * y0); g = np.clip(img, 0, 1)**(1 / 1.9)
        calm = ss(210, 300, yy) * ss(60, 200, xx) * ss(1400, 1290, xx) * ss(1040, 960, yy)   # środek: fugi lżejsze, bez rozmycia
        ink = np.clip(np.hypot(gx, gy) * .55 - .35, 0, 1)[..., None] * .60 * (1 - .55 * calm[..., None]); g = g * (1 - ink) + c(.045, .04, .065) * ink
        f = ss(.42, .85, noise(560, 170, s.seed + 40)) * np.clip(ss(760, 1080, yy) + ss(200, 0, xx) + .15, 0, 1) * .20
        g = g * (1 - f[..., None]) + c(*haze) * 1.15 * f[..., None]
        v = 1 - .42 * ss(.70, 1.28, np.hypot((xx - 720) / 880, (yy - 540) / 640)); g = g + (g - .25) * .34
        return s.paint(np.clip(g * v[..., None], .015, 1).astype(np.float32))

    def paint(s, src):
        g1 = lambda a, q: cv2.GaussianBlur(a, (0, 0), q)
        gr = g1(src.mean(2), 3); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
        J = [g1(q, 10) for q in (gx * gx, gy * gy, gx * gy)]
        ang = (.5 * np.arctan2(-2 * J[2], (J[1] - J[0]) + 1.2e-4)).astype(np.float32); rs = np.random.default_rng(s.seed)
        tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7)
        tex = np.clip((tex - tex.mean()) / tex.std() * .22 + .5, 0, 1); cv = g1(src, 26).copy()
        for i, (wd, ln, step, thr) in enumerate([(30, 96, 20, 0), (15, 52, 10, .014), (8, 30, 5.6, .020), (4.4, 17, 3.3, .028), (2.4, 10, 2.1, .036), (1.5, 6, 1.5, .05)]):
            ref = g1(src, wd * .32); err = g1(np.abs(cv - ref).sum(2) / (ref.mean(2) * 2.2 + .15), wd * .4)
            a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step))
            px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
            keep = err[py.astype(int), px.astype(int)] > thr; px, py = px[keep], py[keep]; o = rs.permutation(len(px))
            jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .45
            strokes(cv, ref.astype(np.float32), ang, px[o], py[o], float(ln), float(wd), jit, tex, i)
        p = cv * .62 + src * .38; p += (p - g1(p, 1.6)) * .55
        return (np.clip(p, 0, 1) * 255 + rs.uniform(-.5, .5, p.shape)).round().clip(0, 255).astype(np.uint8)


@njit(cache=False)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed):
    np.random.seed(seed); h, w, _ = cv.shape; th, tw = tex.shape
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i]); a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .08; hue = jit[i, 4] * .010
        r0, r1, r2 = ref[y, x, 0] * k + hue, ref[y, x, 1] * k, ref[y, x, 2] * k - hue
        cu = jit[i, 5] * .25 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8) * .9 * min(1., max(0., t * 1.9 + du * .9 - .55)); z = 1 + (t - .5) * .08
                cv[q, p, 0] += (r0 * z - cv[q, p, 0]) * m; cv[q, p, 1] += (r1 * z - cv[q, p, 1]) * m; cv[q, p, 2] += (r2 * z - cv[q, p, 2]) * m


def cellar():
    """Piwnica Zakładowa: nieregularne płyty, zielone światło ze zsypu z lewej, świece, kratka ściekowa."""
    b = Board(11); e, i = b.stones(92, 30, 8); b.floor(e, i, (.235, .230, .290), .10); b.cracks(14)
    moss = ss(.55, .75, noise(80, 80, 12)) * (1 - ss(0, 1, e)) * ss(620, 120, xx); b.tint(moss, (.10, .24, .12), .8)
    b.wall((.245, .235, .30)); b.side(-30, 22, (.235, .225, .29))
    b.steps(152, 104, (.20, .21, .25), 5, (.30, .95, .34))
    with b.win(40, 0, 270, WALL + 60):   # drzwi zsypu
        b.put(b.arch(80, 6, 224, WALL + 3, 56), (.32, .32, .38), 11, 7, 10); b.put(b.arch(97, 22, 207, WALL + 3, 44), (.03, .05, .04), 0, 3)
        for k in range(6): b.put(b.rect(103, 40 + k * 18, 201, 51 + k * 18, 1), c(.10, .20, .12) * (.5 + k * .20), 5, 3)
    b.light(152, 190, 200, (.30, .95, .34), 1.0, 150); b.light(152, 90, 70, (.3, .9, .3), .9)
    for x in (280, 1090):
        with b.win(x - 10, 20, x + 80, WALL + 20):
            b.put(b.rect(x, 30, x + 54, WALL - 24, 2), (.40, .05, .09), 4, 4, 6)
            for q in ((23, 48, 30, 100), (13, 62, 40, 69)): b.tint(1 - b.rect(x + q[0], q[1], x + q[2], q[3], 1), (.66, .56, .54), .8)
    for x in (390, 860, 1235):
        with b.win(x - 40, 0, x + 110, WALL + 70): b.put(b.rect(x, -20, x + 46, WALL + 13, 3), (.29, .28, .35), 13, 8, 14); b.put(b.rect(x - 5, WALL - 12, x + 51, WALL + 15, 3), (.30, .29, .36), 16, 6, 8)
    b.grate(640, 260, 130, 34)
    b.candles(1180, 198, 4, k=.9); b.candles(1345, 612, 3, k=.7); b.candles(62, 864, 3, k=.7); b.barrel(1330, 204, 34); b.barrel(1376, 262, 28); b.barrel(62, 620, 30)
    return b.render((.76, .76, .95), (.80, .80, 1.0))


def archive():
    """Archiwum Spraw: ciemna klepka, regały i kartoteki pod ścianą, rozsypane akta, bursztynowe lampy."""
    b = Board(22); e, i = b.bond(230, 34, 2.4, shift=.37); b.floor(e, i, (.275, .20, .175), .11, 3., .5)
    b.a *= (1 + (noise(240, 5, 23) - .5) * .6)[..., None]
    b.wall((.23, .19, .22)); r = b.rng
    for x in (60, 250, 440, 860, 1050, 1240):
        with b.win(x - 20, 0, x + 230, WALL + 70):
            b.put(b.rect(x, -20, x + 178, WALL + 20), (.25, .155, .13), 14, 5, 14)
            for q in range(3):
                y = 2 + q * 53; b.put(b.rect(x + 10, y, x + 168, y + 45, 1), (.035, .025, .035), 0, 3); p = x + 13
                while p < x + 158:
                    w = r.uniform(7, 15); hh = r.uniform(25, 41); col = [(.42, .12, .12), (.38, .29, .22), (.22, .21, .31), (.50, .42, .35), (.19, .27, .23)][r.integers(5)]
                    if r.random() > .12 and p + w < x + 167:
                        b.put(b.rect(p, y + 45 - hh, p + w - 1, y + 45, 1), col, 4, 3); b.tint(1 - b.rect(p + 1, y + 52 - hh, p + w - 2, y + 54 - hh, 0), (.62, .52, .40), .5)
                    p += w
    with b.win(620, 0, 860, WALL + 80):
        b.put(b.rect(650, -20, 816, WALL + 24), (.26, .26, .30), 14, 5, 14)   # kartoteka
        for q in range(3):
            for z in range(3): b.put(b.rect(660 + z * 51, 22 + q * 47, 706 + z * 51, 64 + q * 47), (.31, .31, .35), 7, 4); b.put(b.rect(674 + z * 51, 31 + q * 47, 694 + z * 51, 40 + q * 47, 1), (.60, .52, .45), 2, 2)
    for x in (634, 1040, 240): b.glow(1 - b.ell(x + 4, 40, 6, 10) / 2.5, (1, .52, .28), .8); b.light(x + 4, 80, 210, (1, .50, .24), 1.2, 170)
    for x0, y0, n, sx, sy in ((330, 200, 9, 210, 18), (1100, 204, 9, 220, 20), (70, 824, 9, 44, 120), (1350, 804, 9, 34, 150), (700, 1040, 9, 420, 14)):
        for _ in range(n): b.paper(r.normal(x0, sx * .6), r.normal(y0, sy * .6))
    for x, y in ((44, 440), (50, 660), (1376, 380)):   # sterty teczek
        with b.win(x - 60, y - 70, x + 70, y + 60):
            for q in range(4): b.put(b.rect(x - 32 + q * 2, y - 24 - q * 5, x + 32 + q * 2, y + 24 - q * 5), [(.46, .38, .31), (.42, .12, .12)][q % 2], 6, 3, 8)
    b.light(70, 584, 170, (1, .55, .2), .35)
    return b.render((.74, .66, .78), (.98, .80, .70), haze=(.13, .10, .10))


def boiler():
    """Kotłownia: nitowane blachy, rury wzdłuż ściany, żar pod kratami przy brzegach, piece z korytem na żużel."""
    b = Board(33); e, i = b.bond(300, 214, 2.8, shift=.44); b.floor(e, i, (.245, .225, .235), .06, 4., .42)
    rust = ss(.56, .78, noise(150, 150, 35)); b.tint(rust, (.30, .15, .105), .55)
    u = b.wx + 300 * .44 * np.floor(b.wy / 214); fx, fy = u % 300, b.wy % 214
    for ax in (16, 105, 195, 284):
        for ay in (16, 107, 198): m = np.clip(1.5 - (np.hypot(fx - ax, fy - ay) - 4) * 1.5, 0, 1); b.h += m * 3; b.a *= (1 + m * .25)[..., None]
    b.wall((.225, .195, .205), 60, 25); b.side(-30, 22, (.20, .18, .19))
    for y, w in ((14, 11), (46, 8)):
        for p in ((-20, 290), (500, 910), (1140, FW)): b.put(b.line([(p[0], y), (p[1], y)], w), (.36, .26, .23), 13, 9, 12)
    for x, dx in ((405, 0), (1018, 0)):   # piece; pod nimi koryto, z którego wychodzą stwory
        with b.win(x - 150, 0, x + 190, DOOR_END + 50):
            b.put(b.rect(x - 54, WALL, x + 54, DOOR_END + 4, 4), (.19, .17, .18), 9, 5, 10); b.put(b.rect(x - 42, WALL, x + 42, DOOR_END - 4, 3), (.09, .07, .075), 1, 3)
            b.glow(np.clip(.5 - b.rect(x - 40, WALL, x + 40, DOOR_END - 6, 3), 0, 1) * ss(.45, .8, noise(16, 16, 37)) * ss(DOOR_END + 10, WALL, yy), (1, .16, .05), .55)
            for q in range(5): b.put(b.rect(x - 46, WALL + 22 + q * 18, x + 46, WALL + 27 + q * 18, 1), (.27, .25, .27), 8, 2, 4)
            b.put(b.rect(x - 105, -30, x + 105, WALL + 20, 14), (.245, .21, .22), 17, 8, 18); b.put(b.ell(x, 92, 54, 48), (.31, .27, .27), 9, 5)
            m = b.put(b.ell(x, 92, 42, 36), (.05, .02, .02), 0, 3); b.glow(m * (.5 + noise(22, 30, 36)), (1, .15, .05), 1.)
            for q in range(5): d = b.rect(x - 33 + q * 15, 56, x - 28 + q * 15, 128, 1); b.e = b.e * np.clip(d * S + .5, 0, 1)[..., None]; b.put(d, (.13, .10, .11), 5, 3)
            for q in (-92, 92):
                for z in (20, 70, 120): b.put(b.ell(x + q, z, 5, 5), (.33, .29, .29), 20, 4)
        b.light(x, 220, 230, (1, .22, .09), 1.4, 150); b.light(x, 95, 90, (1, .3, .1), .8)
    b.put(b.line([(54, 14), (54, 1100)], 13), (.35, .25, .22), 15, 11, 16); b.put(b.line([(88, 46), (88, 560), (-20, 560)], 8), (.31, .29, .31), 11, 7, 12)
    for y in (300, 620, 900): b.put(b.rect(34, y, 74, y + 22), (.31, .29, .31), 17, 5, 8)
    with b.win(860, 0, 1000 - 110, WALL + 60): b.put(b.line([(872, 46), (872, 120)], 9), (.36, .26, .23), 12, 8, 10)
    with b.win(640, 0, 780, WALL + 40):
        b.put(b.ell(706, 112, 27, 27), (.52, .07, .08), 9, 4, 8); b.put(b.ell(706, 112, 19, 19), (.14, .12, .13), 3, 3)
        for a in range(5): b.put(b.line([(706, 112), (706 + 22 * np.cos(a * 1.257), 112 + 22 * np.sin(a * 1.257))], 3), (.52, .07, .08), 8, 3)
    for x, y, w, h in ((170, 1012, 170, 40), (1130, 1012, 160, 40), (1330, 534, 54, 130)): b.grate(x, y, w, h, (1, .12, .04)); b.light(x + w / 2, y + h / 2, 130, (1, .20, .08), 1.0)
    with b.win(1220, 150, 1440, 280):
        for _ in range(26): b.put(b.ell(b.rng.normal(1330, 26), b.rng.normal(200, 14), *b.rng.uniform(8, 17, 2)), (.085, .075, .085), 7, 5, 6)   # węgiel
    return b.render((.74, .66, .74), (.95, .82, .80), haze=(.13, .09, .09))


def crypt():
    """Krypta Założycieli: duże płyty na mijankę, wieka sarkofagów pod ścianą, kości, zimne światło."""
    b = Board(44); e, i = b.bond(168, 96, 5.); b.floor(e, i, (.21, .24, .295), .075, 5., .45); b.cracks(22, .55)
    b.wall((.205, .235, .29), 96, 34); b.side(-30, 22, (.20, .23, .285)); r = b.rng
    for x in (70, 330, 830, 1090, 1350):   # nisze z sarkofagami
        with b.win(x - 30, 0, x + 260, WALL + 90):
            b.put(b.arch(x, 4, x + 200, WALL + 2, 40), (.265, .295, .355), 10, 7, 8); b.put(b.arch(x + 14, 17, x + 186, WALL + 2, 32), (.03, .035, .055), 0, 4)
            b.put(b.rect(x + 22, 70, x + 178, WALL + 24, 5), (.30, .33, .385), 16, 8, 18); b.put(b.rect(x + 34, 82, x + 166, 118, 3), (.25, .28, .335), 6, 4)
            b.put(b.ell(x + 60, 100, 13, 14), (.38, .40, .45), 8, 6); b.put(b.rect(x + 76, 90, x + 156, 112, 9), (.35, .37, .42), 7, 6)
            for q in range(2): b.tint(1 - b.rect(x + 56, 138 + q * 13, x + 144 - q * 22, 142 + q * 13, 1), (.07, .08, .11), .9)
    b.steps(706, 116, (.21, .24, .29), 5, (.42, .66, 1.))
    with b.win(590, 0, 830, WALL + 60):   # przejście do grobu założycieli
        b.put(b.arch(620, 0, 792, WALL + 4, 62), (.29, .32, .385), 14, 8, 14); b.put(b.arch(642, 18, 770, WALL + 4, 48), (.05, .07, .125), 0, 4)
        for q in (662, 690, 718, 746): b.put(b.rect(q - 3, 18, q + 3, WALL - 34, 1), (.20, .23, .30), 6, 3)   # podniesiona krata
        b.put(b.rect(644, WALL - 44, 768, WALL - 36, 1), (.22, .25, .32), 7, 3)
    b.light(706, 210, 260, (.42, .66, 1.0), 1.1, 160); b.light(706, 100, 60, (.45, .65, 1), .8)
    for x in (300, 1062): b.candles(x, 204, 3, (.42, .62, 1.), .75)
    b.candles(60, 704, 3, (.42, .62, 1.), .7); b.candles(1350, 904, 3, (.42, .62, 1.), .6)
    for x0, y0 in ((190, 1020), (1350, 330), (1330, 1020), (66, 300)):
        with b.win(x0 - 120, y0 - 90, x0 + 120, y0 + 90):
            for _ in range(9):
                x, y, a = r.normal(x0, 24), r.normal(y0, 16), r.uniform(0, 3.1); q = c(np.cos(a), np.sin(a)) * r.uniform(9, 19)
                b.put(b.line([(x - q[0], y - q[1]), (x + q[0], y + q[1])], 2.6), (.60, .58, .55), 5, 3, 4)
                for z in (-1, 1): b.put(b.ell(x + z * q[0], y + z * q[1], 4.5, 4.5), (.62, .60, .57), 5, 4)
            b.put(b.ell(x0, y0 - 6, 14, 13), (.64, .62, .58), 10, 8, 7); [b.put(b.ell(x0 + z * 5, y0 - 4, 3.6, 4), (.03, .03, .05), 0, 2) for z in (-1, 1)]
    return b.render((.74, .80, .98), (.74, .86, 1.05), haze=(.09, .12, .17))


def chapel():
    """Kaplica Zakładowa: posadzka w ukośne płyty, wytarty chodnik, ołtarz, ławki i plamy światła z witraży."""
    b = Board(55); u, v = (b.wx + b.wy) * .7071, (b.wx - b.wy) * .7071; e, i = b.bond(118, 118, 3.6, u=u, v=v + 1180, shift=0)
    b.floor(e, i, (.265, .21, .275), .05, 4., .5); b.a *= (1 + .08 * np.where((np.floor(u / 118) + np.floor((v + 1180) / 118)) % 2 > 0, 1, -1))[..., None]; b.cracks(11, .45)
    wear = .72 + .28 * ss(.35, .62, noise(120, 70, 56)); m = np.clip(.5 - b.rect(610, 140, 790, FH + 60) * S, 0, 1); b.h = b.h * (1 - m * .7)
    b.tint(m * wear, (.195, .09, .14), .70)
    for x in (622, 772): b.tint(np.clip(1 - b.rect(x, 140, x + 6, FH + 60, 1), 0, 1) * wear, (.40, .27, .29), .5)
    b.wall((.24, .195, .25), 84, 31); b.side(-30, 22, (.235, .19, .245))
    for x, col in ((150, (.75, .10, .22)), (400, (.42, .20, .85)), (930, (.42, .20, .85)), (1180, (.75, .10, .22))):
        with b.win(x - 30, 0, x + 130, WALL):
            d = b.rect(x, 12, x + 84, 128, 40); b.put(d - 8, (.32, .265, .33), 10, 6); g = b.put(d, (.05, .03, .07), 0, 3)
            pane = (.45 + .75 * noise(34, 34, 57)) * (np.abs((xx - x - 42) % 28 - 14) < 12.8) * ((yy + np.abs(xx - x - 42) * .7) % 34 > 2.4); b.glow(g * pane, col, .62)
        q = b.poly([(x + 4, 190), (x + 80, 190), (x + 122, 400), (x + 34, 400)]); k = np.clip(.5 - q / 6, 0, 1)
        lead = (np.abs((xx - x - (yy - 190) * .17 - 42) % 28 - 14) < 12.2) * ((yy - 190) % 52 > 4); b.lights.append((G((k * (.35 + .65 * lead)).astype(np.float32), 2.4), c(*col), .60)); b.light(x + 42, 90, 100, col, .4)
    with b.win(500, 0, 900, WALL + 110):
        b.put(b.rect(560, 78, 840, WALL + 36, 4), (.245, .21, .27), 18, 8, 20); b.put(b.rect(580, 70, 820, 112, 2), (.43, .07, .11), 6, 4); b.put(b.rect(690, -10, 710, 86, 2), (.47, .40, .42), 10, 5, 8); b.put(b.rect(660, 16, 740, 34, 2), (.47, .40, .42), 10, 5, 8)
        for x in (600, 680, 760): b.put(b.rect(x - 18, 124, x + 58, WALL + 24, 3), (.215, .185, .24), 6, 4)
    b.candles(600, 92, 3, k=.45); b.candles(800, 92, 3, k=.45)
    for y in (330, 440, 560, 680, 800):   # ławki przy brzegach
        for x0, x1 in ((-20, 100), (1356, FW)): b.put(b.rect(x0, y, x1, y + 40), (.28, .15, .145), 14, 5, 16); b.put(b.rect(x0, y - 4, x1, y + 9), (.36, .20, .185), 17, 4)
    b.candles(190, 1036, 4, k=.7); b.candles(1310, 1036, 3, k=.7)
    return b.render((.78, .70, .90), (.96, .82, .98), haze=(.14, .08, .13))


def abyss():
    """Otchłań: bazaltowa wyspa nad przepaścią, żar w szczelinach przy brzegach, łańcuchy, brak ścian."""
    b = Board(66); e, i = b.stones(126, 44, 6); b.floor(e, i, (.225, .22, .25), .085, 6., .38); b.cracks(18, .6)
    n = (noise(170, 150, 67) - .5) * 150 + (noise(40, 40, 68) - .5) * 46
    d = np.minimum(np.minimum(xx - 74, 1500 - xx), np.minimum(yy - WALL - 4, 1068 - yy)) + n * .50   # odległość od krawędzi w głąb wyspy
    out = np.clip(.5 - d * S, 0, 1); hot = ss(96, 0, d) * (1 - ss(0, .55, e)); b.glow(hot * (1 - out), (1, .16, .05), .62)
    lip = ss(0, 12, d); b.h = b.h * lip; deep = ss(0, -110, d)
    rock = noise(70, 26, 69); side = c(.20, .12, .135) * (.5 + rock)[..., None] * (1 - deep)[..., None] + c(.018, .010, .02)
    b.a = b.a * (1 - out[..., None]) + side * out[..., None]; b.h = b.h * (1 - out) + rock * 22 * (1 - deep) * out
    b.glow(out * ss(.52, .80, noise(300, 90, 70)) * deep, (.55, .05, .05), .42); b.a *= (1 - .45 * ss(26, 0, d) * (1 - out))[..., None]
    for pts in ([(-20, 60), (60, 120), (118, 226)], [(480, -20), (512, 70), (540, 180)], [(930, -20), (904, 70), (884, 180)], [(FW, 60), (1400, 120), (1340, 220)], [(-20, 1064), (90, 994), (190, 930)]):
        p = np.array(pts, float); t = np.linspace(0, 1, 60)[:, None]; q = (1 - t)**2 * p[0] + 2 * t * (1 - t) * p[1] + t * t * p[2]; L = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
        for k, l in enumerate(np.arange(0, L[-1], 21)):
            x, y = np.interp(l, L, q[:, 0]), np.interp(l, L, q[:, 1]); a = np.arctan2(p[2][1] - p[0][1], p[2][0] - p[0][0]); ca, sa = np.cos(a), np.sin(a)
            with b.win(x - 40, y - 40, x + 40, y + 40):
                uu, vv = (xx - x) * ca + (yy - y) * sa, -(xx - x) * sa + (yy - y) * ca; b.e = b.e * np.clip((np.hypot(uu / 15, vv / 9) - 1) * 9 + 1, 0, 1)[..., None]
                b.put((np.abs(np.hypot(uu / 14, vv / 7.5) - .8) - .28) * 8 if k % 2 == 0 else np.maximum(np.abs(vv) - 3, np.abs(uu) - 13), (.36, .33, .37), 9, 4, 6)
        with b.win(p[2][0] - 50, p[2][1] - 50, p[2][0] + 50, p[2][1] + 50): b.put(b.ell(p[2][0], p[2][1], 21, 19), (.32, .29, .33), 12, 6, 9); b.put(b.ell(p[2][0], p[2][1], 10, 9), (.04, .03, .05), 0, 3)
    for x, y in ((90, 624), (1370, 684), (720, 1060), (1180, 190), (330, 190)): b.light(x, y, 210, (1, .14, .08), .5, 110)
    return b.render((.74, .70, .82), (.86, .84, .98), haze=(.12, .05, .07))


if __name__ == "__main__":
    out = next((a[6:] for a in sys.argv[1:] if a.startswith("--out=")), os.path.join(ROOT, "assets/sprites/v3/cellar"))
    for name in [a for a in sys.argv[1:] if a[0] != "-"] or ["cellar", "archive", "boiler", "crypt", "chapel", "abyss"]:
        img = globals()[name](); Image.fromarray(img).save(f"{out}/room_{name}_v2.webp", quality=93, method=5)
        print(name, "średnia środka %.0f" % img[330 * S:960 * S, 180 * S:1340 * S].mean(), flush=True)
