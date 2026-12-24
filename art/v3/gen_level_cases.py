#!/usr/bin/env python3
"""Teczki Kręgów (wybór poziomu, krok 1; Grafik, 22.12.2026 – ROBOCZE): karton, sznurek na krzyż i lakowa pieczęć.

Wyjście (assets/ui/level_select/case/), bez cienia i tekstów; margines teczki M = 12 px:
  case_back.png    364×412 – tył z zakładką (pod dokumentem),
  case_cover.png   364×412 – okładka otwartej teczki z ramką zdjęcia,
  case_sealed.png  364×412 – cała teczka związana sznurkiem,
  case_seal_N.png  128×128 – pieczęć lakowa ze znakiem Kręgu N (1–9), kładziona na węzeł,
  case_mark_N.png  100×100 – ten sam znak jako odcisk tuszu (biały – kolor nadaje gra), w grze 50×50,
  case_doc.png     184×354 – druk w teczce, case_shadow.png 404×452 – miękki cień.
Kolory laku: przejścia między tokenami palety (scab-deep … alarm). Użycie: python3 art/v3/gen_level_cases.py [katalog na warianty B]
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_level_orders import OUT as BASE, fbm, noise  # noqa: E402

OUT = BASE / "case"
M = 12
S = 2  # nadpróbkowanie
W, H = 340 + 2 * M, 388 + 2 * M
TOP = 32  # okładka zaczyna się pod zakładką
LIGHT = np.array([-0.48, -0.62, 0.62])
LIGHT /= np.linalg.norm(LIGHT)
PRINT = np.array([0.50, 0.16, 0.19])  # bordowy druk UNDEVIL INC.
PAPER = np.array([0.86, 0.80, 0.76])


class Canvas:
    """Płótno S×; współrzędne w px teczki (0, 0 = lewy górny róg pola)."""

    def __init__(self, w=W, h=H, ox=M, oy=M):
        self.w, self.h = w * S, h * S
        yy, xx = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        self.x, self.y = (xx + 0.5) / S - ox, (yy + 0.5) / S - oy
        self.rgb = np.zeros((self.h, self.w, 3), np.float32)
        self.a = np.zeros((self.h, self.w), np.float32)

    def n(self, scale, seed):
        return noise(self.w, self.h, max(1.5, scale * S), seed)

    def f(self, scale, seed):
        return fbm(self.w, self.h, scale * S, seed)

    def lay(self, rgb, a):
        a = np.clip(a, 0, 1).astype(np.float32)
        rgb = np.broadcast_to(np.asarray(rgb, np.float32), self.rgb.shape)
        out = a + self.a * (1 - a)
        k = np.where(out > 1e-4, a / np.maximum(out, 1e-4), 0)[..., None]
        self.rgb = rgb * k + self.rgb * (1 - k)
        self.a = out

    def cast(self, a, dx=2.0, dy=3.0, blur=2.0, k=0.55):
        """Cień rzucony na to, co już leży."""
        m = np.float32([[1, 0, dx * S], [0, 1, dy * S]])
        s = cv2.GaussianBlur(cv2.warpAffine(np.clip(a, 0, 1).astype(np.float32), m, (self.w, self.h)), (0, 0), blur * S)
        self.rgb = self.rgb * (1 - k * s[..., None])

    def lit(self, height, amb=0.42, spec=0.0, gloss=18):
        """Światło z góry-lewej na wypukłości `height` (px)."""
        gy, gx = np.gradient(cv2.GaussianBlur(height.astype(np.float32), (0, 0), 0.5 * S) * S)
        nz = 1 / np.sqrt(gx * gx + gy * gy + 1)
        dot = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1)
        v = amb + (1 - amb) * dot / LIGHT[2]
        half = LIGHT + np.array([0, 0, 1])
        half /= np.linalg.norm(half)
        sp = np.clip((-gx * half[0] - gy * half[1] + half[2]) * nz, 0, 1) ** gloss
        return v, spec * sp

    def solid(self, tint, height, a, amb=0.42, spec=0.0, gloss=18):
        v, sp = self.lit(height, amb, spec, gloss)
        self.lay(np.clip(np.asarray(tint, np.float64) * v[..., None] + sp[..., None], 0, 1), a)

    def save(self, name):
        pre = np.dstack([self.rgb * self.a[..., None], self.a])
        pre = cv2.resize(pre, (self.w // S, self.h // S), interpolation=cv2.INTER_AREA)
        rgb = pre[..., :3] / np.maximum(pre[..., 3:], 1e-4)
        img = np.dstack([np.clip(rgb, 0, 1), np.clip(pre[..., 3], 0, 1)])
        OUT.mkdir(parents=True, exist_ok=True)
        Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / name, optimize=True)
        print(name)


def box(c, x0, y0, x1, y1, r=0.0):
    """Odległość od brzegu prostokąta z promieniem `r`, dodatnia w środku."""
    qx = np.abs(c.x - (x0 + x1) / 2) - (x1 - x0) / 2 + r
    qy = np.abs(c.y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return -(np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r)


def edge(d):
    return np.clip(d * S + 0.5, 0, 1)


def track(c, pts, reach):
    """(odległość ze znakiem w bok, droga) od gładkiej linii przez `pts`; daleko – 1e3."""
    p = np.asarray(pts, np.float64)
    if len(p) > 2:  # Catmull-Rom
        q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        t = np.linspace(0, 1, 40, endpoint=False)[:, None]
        p = np.vstack([0.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t**2
                              + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t**3) for i in range(1, len(q) - 2)]
                      + [p[-1:]])
    seg = np.hypot(*np.diff(p, axis=0).T)
    s = np.concatenate([[0], np.cumsum(seg)])
    u = np.arange(0, s[-1], 0.25)
    line = np.column_stack([np.interp(u, s, p[:, 0]), np.interp(u, s, p[:, 1])])
    dirv = np.gradient(line, axis=0)
    dirv /= np.maximum(np.hypot(*dirv.T), 1e-6)[:, None]
    q = np.column_stack([c.x.ravel(), c.y.ravel()])
    dist, i = cKDTree(line).query(q, distance_upper_bound=reach)
    ok = np.isfinite(dist)
    d, way = np.full(len(q), 1e3), np.zeros(len(q))
    v = q[ok] - line[i[ok]]
    t = dirv[i[ok]]
    along = v[:, 0] * t[:, 0] + v[:, 1] * t[:, 1]
    side = v[:, 0] * -t[:, 1] + v[:, 1] * t[:, 0]
    end = np.abs(along) > 0.6
    d[ok] = np.where(end, 1e3, side)
    way[ok] = u[i[ok]]
    return d.reshape(c.x.shape), way.reshape(c.x.shape), s[-1]


# --- materiały ---

def rope(c, pts, r=5.0, tint=(0.62, 0.49, 0.40), clip=1.0, seed=0, wrap=None):
    """Skręcony sznur; `wrap` – odległość do brzegu teczki: sznur wystaje poza brzeg, zawija się i ciemnieje."""
    d, s, _ = track(c, pts, r + 4)
    q = np.clip(1 - (np.clip(d, -99, 99) / r) ** 2, 0, 1)
    ph = (s + d * 1.25) / 7.2
    lay = np.abs(np.sin(ph * np.pi))
    a = edge(r - 0.7 * (1 - lay) - np.abs(d)) * clip
    turn = 1.0
    if wrap is not None:
        a = a * edge(wrap + 5.0 * np.sqrt(q))
        turn = 1 - 0.78 * np.clip((3.5 - wrap) / 7.5, 0, 1) ** 1.3
    c.cast(a, 2.5, 4, 1.8, 0.62)
    h = np.sqrt(q) * r * 0.75 + lay**0.6 * 1.9
    fib = 0.86 + 0.28 * c.n(1.2, 300 + seed)
    c.solid(np.array(tint) * ((0.52 + 0.48 * lay**0.7) * fib * turn)[..., None], h, a, 0.34)


# --- teczka ---

TINT = np.array([0.60, 0.465, 0.395])
KNOT = 200  # wysokość węzła = LevelCaseCard.SEAL_C.y
ART = (20, 50, 320, 220)  # = LevelCaseCard.ART


def board(c, d, seed, k=1.0):
    """Karton pod maską `d`."""
    big, mid, fine = c.f(110, seed), c.f(22, seed + 3), c.n(1.3, seed + 5)
    fibre = cv2.GaussianBlur(c.n(1.2, seed + 8), (0, 0), sigmaX=5 * S, sigmaY=0.5 * S)
    h = np.clip(d, 0, 1.6) * 0.9 + 0.22 * fine + 0.7 * mid
    v = 0.86 + 0.28 * (big - 0.5) + 0.45 * (fibre - 0.5) + 0.07 * (fine - 0.5)
    v = v - 0.13 * np.clip(mid * 2.0 - 0.95, 0, 1)  # plamy
    v = v - 0.20 * np.exp(-np.clip(d, 0, None) / 12)
    v = v + 0.26 * np.exp(-(((d - 1.2) / 1.1) ** 2)) * np.clip(mid * 2 - 0.4, 0, 1)
    c.solid(TINT * (v * k)[..., None], h, edge(d), 0.5)


def tab_shape(c):
    t = box(c, 10, 0, 156, 60)
    return np.minimum(t, np.minimum((c.x - 10) * 0.8 + c.y * 0.6 - 5, (156 - c.x) * 0.8 + c.y * 0.6 - 5))


def body_shape(c, seed, tied=False):
    wob = 1.5 * (c.n(17, seed) - 0.3) + 0.5 * (c.n(3, seed + 1) - 0.5)
    if tied:  # karton wgnieciony przez sznur na czterech brzegach
        near = np.exp(-np.minimum(c.x, 340 - c.x).clip(0) / 6) * np.exp(-(((c.y - KNOT) / 8) ** 2))
        near = near + np.exp(-np.minimum(c.y - TOP, 388 - c.y).clip(0) / 6) * np.exp(-(((c.x - 170) / 8) ** 2))
        wob = wob + 2.4 * near
    return box(c, 0, TOP, 340, 388, 3) - wob


def back(tied=False):
    c = Canvas()
    board(c, np.maximum(tab_shape(c), body_shape(c, 41, tied)), 100, 0.90)
    return c


def front(c, tied=False):
    """Zamknięta okładka na tyle teczki."""
    d = body_shape(c, 51, tied)
    c.cast(edge(d), 0, -1.5, 2.0, 0.55)
    board(c, d, 140)


def cover():
    c = Canvas()
    front(c)
    x0, y0, x1, y1 = ART  # biała ramka odbitki
    fr = box(c, x0 - 6, y0 - 5, x1 + 6, y1 + 6) - 0.9 * c.n(6, 66)
    c.cast(edge(fr), 1.5, 3, 2.2, 0.55)
    c.solid(PAPER * (0.96 + 0.05 * c.n(2, 66))[..., None], np.clip(fr, 0, 1) * 0.6, edge(fr), 0.5)
    c.save("case_cover.png")


def sealed():
    c = back(True)
    front(c, True)
    rim, y = box(c, 0, TOP, 340, 388), KNOT
    rope(c, [(-12, y - 1), (90, y + 2), (170, y), (260, y - 3), (352, y)], seed=1, wrap=rim)
    rope(c, [(169, 20), (171, 120), (170, 240), (172, 400)], seed=2, wrap=rim)
    rope(c, [(176, y + 7), (203, y + 42), (198, y + 72), (212, y + 96)], 4.0, seed=3)  # końce węzła
    rope(c, [(165, y + 7), (140, y + 36), (143, y + 60), (130, y + 82)], 4.0, seed=4)
    c.save("case_sealed.png")


# --- znaki Kręgów ---

def token(name):
    data = json.loads((BASE.parents[1] / "palette/tokens.json").read_text())
    for t in data["color"]["tokens"]:
        if t["name"] == name:
            return np.array([int(t["value"][i:i + 2], 16) / 255 for i in (1, 3, 5)])
    raise KeyError(name)


class Glyph:
    """Znak w polu ±24, rysowany w dużym powiększeniu."""
    K = 20

    def __init__(self):
        self.im = Image.new("L", (48 * self.K, 48 * self.K), 0)
        self.d = ImageDraw.Draw(self.im)

    def p(self, pts):
        return [((x + 24) * self.K, (y + 24) * self.K) for x, y in pts]

    def poly(self, pts, on=True):
        self.d.polygon(self.p(pts), fill=255 * on)

    def disc(self, x, y, r, on=True, ry=None):
        self.d.ellipse(self.p([(x - r, y - (ry or r)), (x + r, y + (ry or r))]), fill=255 * on)

    def line(self, pts, w, on=True, w1=None):
        """Kreska o zaokrąglonych końcach; `w1` – szerokość na końcu."""
        n = 60
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            for i in range(n + 1):
                t = i / n
                r = (w + ((w1 if w1 is not None else w) - w) * t) / 2
                self.disc(xa + (xb - xa) * t, ya + (yb - ya) * t, r, on)


    def curve(self, pts, w0, w1=None, on=True):
        """Gładka kreska przez punkty, zwężana od `w0` do `w1`."""
        p = np.asarray(pts, float)
        q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        n, w1 = 50 * (len(p) - 1), w0 if w1 is None else w1
        for k in range(n + 1):
            u = min(k / 50, len(p) - 1 - 1e-6)
            i, t = int(u) + 1, u % 1
            x, y = 0.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t
                          + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t**2
                          + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t**3)
            self.disc(x, y, (w0 + (w1 - w0) * k / n) / 2, on)

    def bar(self, x0, y0, x1, y1, r, on=True):
        self.d.rounded_rectangle([v for q in self.p([(x0, y0), (x1, y1)]) for v in q], r * self.K, fill=255 * on)


def flame(g, x, y0, h, w, on=True):
    """Płomień o podstawie w (x, y0), wysokości `h` i półszerokości `w`."""
    t = np.linspace(0, 1, 60)
    half, y = w * np.sin(np.pi * t**0.62) * (1 - 0.18 * t), y0 - h * t
    sway = 0.3 * w * np.sin(t * 5.2)
    g.poly([(x + a + q, b) for a, b, q in zip(half, y, sway)]
           + [(x - a + q, b) for a, b, q in zip(half, y, sway)][::-1], on)


def g_limbo(g):  # brama z samotną duszą
    g.disc(0, -4, 17)
    g.poly([(-17, -4), (17, -4), (17, 20), (-17, 20)])
    g.disc(0, -4, 11.5, False)
    g.poly([(-11.5, -4), (11.5, -4), (11.5, 20), (-11.5, 20)], False)
    g.disc(0, 0, 3.6)
    g.poly([(-3, 4.5), (3, 4.5), (5.5, 20), (-5.5, 20)])
    g.poly([(-21, 18), (21, 18), (21, 21.5), (-21, 21.5)])


def g_lust(g):  # pęknięte serce
    t = np.linspace(0, 2 * np.pi, 200)
    g.poly(list(zip(1.25 * 16 * np.sin(t) ** 3,
                    -1.25 * (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) - 1)))
    g.line([(1, -14), (-4, -6), (4, 0), (-2, 7), (1, 22)], 3.0, False)


def g_gluttony(g):  # paszcza
    t = np.linspace(np.pi, 2 * np.pi, 60)
    for s in (1, -1):
        gum = [(21 * np.cos(a), s * (20 * np.sin(a) - 1)) for a in t]
        gum += [(21 * np.cos(a), s * (12 * np.sin(a) - 1)) for a in t[::-1]]
        g.poly(gum)
        for x in (-13, -4.5, 4.5, 13):
            y = -12 * (1 - (x / 21) ** 2) ** 0.5 - 2.5
            g.poly([(x - 4.2, s * y), (x + 4.2, s * y), (x, s * -2.5)])


def coin(g, x, y, r):
    g.disc(x, y, r + 1.6, False)
    g.disc(x, y, r)
    g.disc(x, y, r - 2.4, False)
    g.disc(x, y, r - 4.4)


def g_greed(g):  # zegarek między stosami monet (24.12.2026 – czas = zegarek, dawniej klepsydra)
    for s in (1, -1):
        for k in range(4 if s > 0 else 3):
            g.bar(s * 17.4 - 4.6, 16.4 - 4.6 * k, s * 17.4 + 4.6, 19.9 - 4.6 * k, 1.5)
    g.disc(0, 4, 17.6, False)  # przerwa przed monetami
    g.disc(0, 4, 15.6)
    g.disc(0, 4, 12.2, False)
    for x, y in ((0, -7), (0, 15), (11, 4), (-11, 4)):
        g.line([(x * 0.98, 4 + (y - 4) * 0.98), (x * 0.78, 4 + (y - 4) * 0.78)], 2.0)
    g.line([(0, 4), (0, -3.6)], 2.6)
    g.line([(0, 4), (5.6, 7.3)], 3.2)
    g.disc(0, 4, 2.2)
    g.poly([(-3.2, -15), (3.2, -15), (3.2, -10.5), (-3.2, -10.5)])
    g.disc(0, -18.2, 5)
    g.disc(0, -18.2, 2.3, False)


def g_greed_b(g):  # worek z monetami
    g.poly([(-9, -20), (-4, -17), (0, -21), (4, -17), (9, -20), (5.5, -10), (-5.5, -10)])
    g.disc(0, 7, 16.5, ry=14.5)
    g.poly([(-5.5, -12), (5.5, -12), (12, -2), (-12, -2)])
    g.line([(-8, -9.6), (8, -9.6)], 2.2, False)
    g.poly([(-6.5, 0), (6.5, 0), (1.1, 7.5), (6.5, 15), (-6.5, 15), (-1.1, 7.5)], False)
    coin(g, 16.5, 17, 6)


def g_wrath(g):  # pięść w rękawicy
    for k in range(4):
        x = -17.5 + 8.9 * k
        g.bar(x, -17 - (1.6 if k in (1, 2) else 0), x + 7.5, 3.5, 3)
    g.bar(-17.5, -4, 17.6, 12, 4)
    for k in range(1, 4):  # przerwy między palcami
        x = -17.5 + 8.9 * k - 0.7
        g.line([(x, -16), (x, 1.5)], 1.7, False)
    g.line([(-20, 3.4), (9, 3.4), (12.5, -2)], 1.8, False)
    g.poly([(-12, 12), (12, 12), (12, 14), (-12, 14)])
    g.poly([(-13, 15.6), (13, 15.6), (16, 23), (-16, 23)])


def g_wrath_b(g):  # czaszka byka
    for s in (1, -1):
        g.curve([(s * 7, -8), (s * 15, -8), (s * 20.5, -14), (s * 19, -22)], 6.4, 1.6)
        g.poly([(s * 10, -4), (s * 17, -1), (s * 11, 1.5)])
    g.poly([(-10, -11), (0, -13), (10, -11), (11, -2), (7.5, 6), (6.5, 15), (4, 21), (-4, 21), (-6.5, 15), (-7.5, 6),
            (-11, -2)])
    for s in (1, -1):
        g.poly([(s * 2.8, 1.5), (s * 8.4, -4.6), (s * 8.2, 1.6), (s * 5, 4.2)], False)
        g.poly([(s * 1.2, 16.8), (s * 3.8, 12.6), (s * 3.9, 17)], False)


def g_heresy(g):  # płonąca księga
    flame(g, 0, 6, 29, 10)
    flame(g, 0, 5, 13, 4.4, False)
    for s in (1, -1):
        flame(g, s * 12, 4, 15, 4.6)
        g.poly([(0, 7), (s * 8, 3.6), (s * 21, 5.5), (s * 21, 18.5), (s * 8, 16.6), (0, 20)])
        for y in (9, 13):
            g.line([(s * 5, y + 0.4), (s * 9, y - 1), (s * 17, y + 0.4)], 1.5, False)
    g.line([(0, 7), (0, 20)], 1.7, False)
    g.poly([(-21, 20.4), (-8, 18.6), (0, 22), (8, 18.6), (21, 20.4), (21, 22.4), (0, 24), (-21, 22.4)])


def g_heresy_b(g):  # pęknięta tablica przykazań
    for s in (1, -1):
        g.disc(s * 9, -10, 9)
        g.poly([(0, -10), (s * 18, -10), (s * 18, 20), (0, 20)])
        for y in (-9, -2.5, 4, 10.5):
            g.line([(s * 5.4, y), (s * 13, y)], 1.9, False)
    g.poly([(-1.4, -12), (0, -19), (1.4, -12)], False)
    g.line([(0, -14), (0, 21)], 1.2, False)
    g.line([(20, -8), (9, -3), (12, 3), (-3, 6), (0, 13), (-12, 21)], 3.0, False)


def g_violence(g):  # buzdygan z kolcami
    cx, cy = 6.5, -6.5
    g.line([(cx, cy), (-17.5, 17.5)], 4.4)
    g.disc(-18, 18, 3.6)
    for k in (0.42, 0.62):
        x = cx + (-17.5 - cx) * k
        g.line([(x - 3, -x - 3), (x + 3, -x + 3)], 2.4)
    for k in range(8):
        a = np.pi / 4 * k
        u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        if k == 3:  # tu jest trzonek
            continue
        m = np.array([cx, cy])
        g.poly([tuple(m + 9 * u + 4 * v), tuple(m + 17 * u), tuple(m + 9 * u - 4 * v)])
    g.disc(cx, cy, 10.4)
    g.disc(cx, cy, 6.9, False)
    g.disc(cx, cy, 4.7)


def g_violence_b(g):  # topór kata
    g.line([(0, -21), (0, 20)], 4.4)
    g.disc(0, 20, 3.2)
    t = np.linspace(-1, 1, 40)
    for s in (1, -1):
        g.poly([(s * 1, -13), (s * 7, -12)] + [(s * (20 - 5.5 * k * k), -5 + 15 * k) for k in t]
               + [(s * 7, 1), (s * 1, 2)])
        g.curve([(s * 13, -14), (s * 15.4, -5), (s * 13, 4)], 1.7, on=False)
    g.line([(-3.6, 8), (3.6, 8)], 2.6)


def g_fraud(g):  # uśmiechnięta maska
    g.poly([(-19, -17), (-9, -14), (0, -13), (9, -14), (19, -17), (20, -2), (15, 11), (7, 19), (0, 22), (-7, 19),
            (-15, 11), (-20, -2)])
    for s in (1, -1):
        g.poly([(s * 3.5, -1.5), (s * 8, -7), (s * 15.5, -8), (s * 13, -2)], False)
    t = np.linspace(0.12 * np.pi, 0.88 * np.pi, 40)
    g.poly([(12.5 * np.cos(a), 3 + 12 * np.sin(a)) for a in t] + [(12.5 * np.cos(a), 3 + 6 * np.sin(a)) for a in t[::-1]],
           False)


def g_treachery(g):  # sztylet opleciony wężem
    g.poly([(-5.2, -8), (5.2, -8), (4.6, 14), (0, 24), (-4.6, 14)])
    g.line([(-11, -9.5), (11, -9.5)], 3.8)
    g.line([(0, -10), (0, -18)], 4.4)
    g.disc(0, -20.4, 3.6)
    g.curve([(9.5, 13.5), (0, 10.5), (-9.5, 7.5)], 6.0, on=False)
    g.curve([(-9.5, 5), (0, 1.5), (9.5, -2)], 6.6, on=False)
    g.curve([(6, 21), (12.5, 18), (10, 13.6), (0, 10.5), (-10, 8.6), (-10, 4.6), (0, 1.5), (10, -1.6), (16.5, -5),
             (16.5, -11)], 1.6, 4.4)
    g.poly([(12.6, -10), (12, -16), (16.5, -21.5), (21, -16), (20.4, -10)])


def g_treachery_b(g):  # zerwany łańcuch
    a = np.radians(-45)
    u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])

    def link(at, gap=0.0, flip=1):
        t = np.linspace(gap, 2 * np.pi - gap, 60)
        pts = [flip * (at * u + 7.4 * np.cos(k) * u + 5.0 * np.sin(k) * v) for k in t]
        for q0, q1 in zip(pts, pts[1:]):
            g.line([tuple(q0), tuple(q1)], 3.4)

    for s in (1, -1):
        link(-15.6, 0, s)
        link(-7.2, 1.35, s)
    for s in (1, -1):
        for side in (-5.5, 0, 5.5):
            g.line([tuple(s * (9.5 * v) + side * 0.8 * u), tuple(s * (16 * v) + side * 1.6 * u)], 2.6, w1=1.6)


GLYPHS = [g_limbo, g_lust, g_gluttony, g_greed, g_wrath, g_heresy, g_violence, g_fraud, g_treachery]
VARIANTS = {4: g_greed_b, 5: g_wrath_b, 6: g_heresy_b, 7: g_violence_b, 9: g_treachery_b}  # B do wyboru autora


def glyph(c, n, reach, alt=False):
    """Znak Kręgu `n` (`alt` – wariant B) na płótnie: maska 0–1, wyśrodkowana, w całości w kole o promieniu `reach` px."""
    g = Glyph()
    (VARIANTS[n] if alt else GLYPHS[n - 1])(g)
    src = np.asarray(g.im, np.float32) / 255
    (x, y), r = cv2.minEnclosingCircle(np.argwhere(src > 0.5)[:, ::-1].astype(np.float32))
    k = reach * S * min(1 / r, 0.044 / Glyph.K)  # drugi człon: zwarte znaki nie rosną ponad resztę
    m = np.float32([[k, 0, c.w / 2 - k * x], [0, k, c.h / 2 - k * y]])
    soft = cv2.GaussianBlur(src, (0, 0), 0.4 / k)  # bez schodków po pomniejszeniu
    return cv2.warpAffine(soft, m, (c.w, c.h), flags=cv2.INTER_LINEAR)


SEAL_REACH = 25  # rant pieczęci zaczyna się w promieniu 33 px – dookoła znaku zostaje wolny lak


def seal(n, alt=False):
    c = Canvas(128, 128, 64, 64)
    r, t = np.hypot(c.x, c.y), np.arctan2(c.y, c.x)
    rng = np.random.default_rng(700 + n)  # każda pieczęć rozlana inaczej
    rim = 45 + sum(a * np.sin(k * t + rng.uniform(0, 6.28)) for k, a in ((3, 2.8), (5, 1.9), (8, 1.1)))
    d = rim - r
    h = np.clip(d / 8, 0, 1) ** 0.5 * 8 + 3.0 * np.exp(-(((r - 37) / 3.6) ** 2)) + 0.9 * c.f(8, 710 + n)
    h = h - 2.4 * np.clip((33 - r) / 2.5, 0, 1)
    g = cv2.GaussianBlur(glyph(c, n, SEAL_REACH, alt), (0, 0), 0.6 * S)
    h = h + 3.2 * g
    v, sp = c.lit(h, 0.30, 0.30, 16)
    v = v * (0.88 + 0.24 * c.f(18, 720 + n)) * (1 - 0.52 * (r < 33) * (1 - g)) + sp
    names = ("scab-deep", "scab-dark", "scab", "blood", "alarm", "bone-shade")
    ramp = np.array([token(k) for k in names])
    at = (0.10, 0.34, 0.66, 1.12, 1.62, 2.1)
    c.lay(np.dstack([np.interp(v, at, ramp[:, k]) for k in range(3)]), edge(d))
    c.save(f"case_seal_{n}{'b' if alt else ''}.png")


def mark(n, alt=False):
    c = Canvas(100, 100, 50, 50)
    r = np.hypot(c.x, c.y)
    a = np.maximum(edge(2.0 - np.abs(r - 46)), glyph(c, n, 34, alt))
    a = a * np.clip(1.25 - 1.1 * np.clip(c.f(9, 740 + n) * 2.6 - 1.25, 0, 1), 0, 1)  # niedobity tusz
    c.lay((1, 1, 1), a * (0.82 + 0.3 * c.n(1.5, 750 + n)))
    c.save(f"case_mark_{n}{'b' if alt else ''}.png")


def doc():
    c = Canvas(160 + 2 * M, 330 + 2 * M)
    d = box(c, 0, 0, 160, 330) - 1.4 * c.n(8, 420) - 0.7 * c.n(2, 421)
    c.solid(np.array([0.80, 0.735, 0.695]) * (0.94 + 0.2 * (c.f(40, 422) - 0.5))[..., None],
            0.7 * c.f(12, 423) + 0.15 * c.n(1.5, 424), edge(d), 0.5)
    c.lay(PRINT, edge(box(c, 12, 9, 148, 18)) * 0.85)
    for k in range(20):
        y = 28 + k * 15
        on = edge(box(c, 12, y, 148 - 50 * noise(1, 1, 2, 430 + k)[0, 0], y + 2))
        c.lay((0.22, 0.17, 0.19), 0.7 * on * (c.n(5, 450 + k) > 0.3))
    c.save("case_doc.png")


def shadow():
    c = Canvas(404, 452, 32, 32)
    a = edge(np.maximum(tab_shape(c), box(c, 0, TOP, 340, 388, 3)))
    c.lay((0.106, 0.102, 0.114), cv2.GaussianBlur(a, (0, 0), 7 * S))  # void
    c.save("case_shadow.png")


if __name__ == "__main__":
    if len(sys.argv) > 1:  # sam podgląd wariantów B do podanego katalogu, poza grą
        OUT = Path(sys.argv[1])
        for n in VARIANTS:
            seal(n, True)
            mark(n, True)
        sys.exit()
    back().save("case_back.png")
    cover()
    sealed()
    for n in range(1, 10):
        seal(n)
        mark(n)
    doc()
    shadow()
