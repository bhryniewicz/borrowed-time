#!/usr/bin/env python3
"""Mini arty 9 Kręgów piekła + mapa malowania ekranu odblokowania Kręgu (Grafik, 21.12.2026 – ROBOCZE, placeholder).

Konwencja ilustracji postaci (char_screen_*): ciemnofioletowa mgła, sylwetki, jeden akcent barwny na Krąg, malarskie
pociągnięcia. Scena składana z masek (sylwetki, mgła, światła), potem „malowana” warstwami krótkich pociągnięć
(od szerokich do drobnych) – bez wygładzonych krawędzi wektorowych.

Wyjście (assets/sprites/v3/circles/):
  circle_<n>.png            960×540 – mini art (n = 1…9),
  circle_paint_map.png      1120×630 – mapa czasu pociągnięć (format jak char_paint_map: R + G>>4 czas 12 bit,
                            G&15 cień włosia, B = 255), piksel 1:1 z obrazem na ekranie,
  circle_paint_track.json   czas trwania i ścieżki pędzla.
Użycie: python3 art/v3/gen_circle_arts.py [1 … 9] [map]   (bez argumentów – wszystko)
"""
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/v3/circles"
W, H = 960, 540
SS = 2
MAP_W, MAP_H = 1120, 630

# akcent Kręgu (RGB 0…1)
ACC = {
    1: (0.72, 0.68, 0.86),  # Limbo – blade światło
    2: (0.86, 0.20, 0.50),  # Lust – róż / magenta
    3: (0.62, 0.60, 0.16),  # Gluttony – żółć
    4: (0.95, 0.66, 0.18),  # Greed – złoto
    5: (0.92, 0.10, 0.08),  # Wrath – czerwień
    6: (0.98, 0.42, 0.08),  # Heresy – ogień
    7: (0.60, 0.03, 0.12),  # Violence – ciemna krew
    8: (0.16, 0.68, 0.62),  # Fraud – śniedź
    9: (0.42, 0.72, 0.98),  # Treachery – lód
}
RAMP_X = [0.0, 0.25, 0.5, 0.75, 1.0]
RAMP = np.array([(11, 10, 15), (27, 23, 34), (49, 39, 60), (82, 67, 97), (138, 118, 158)], float) / 255.0

YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


# --------------------------------------------------------------- narzędzia

def ramp(v):
    v = np.clip(np.asarray(v, np.float32), 0, 1)
    return np.stack([np.interp(v, RAMP_X, RAMP[:, k]) for k in range(3)], axis=-1).astype(np.float32)


def noise(sx, sy, seed, w=W, h=H):
    r = np.random.default_rng(seed)
    g = r.random((int(h / sy) + 4, int(w / sx) + 4)).astype(np.float32)
    return cv2.resize(g, None, fx=sx, fy=sy, interpolation=cv2.INTER_CUBIC)[:h, :w]


def fbm(sx, seed, sy=None, octaves=4):
    sy = sy or sx
    v, a, tot = np.zeros((H, W), np.float32), 1.0, 0.0
    for k in range(octaves):
        v += a * noise(max(1.5, sx / 2 ** k), max(1.5, sy / 2 ** k), seed + 31 * k)
        tot += a
        a *= 0.5
    return v / tot


def blur(m, r):
    return cv2.GaussianBlur(m.astype(np.float32), (0, 0), r) if r > 0 else m


def mask(fn):
    """Maska 0…1: fn(draw, s) rysuje w px płótna × s."""
    im = Image.new("L", (W * SS, H * SS), 0)
    fn(ImageDraw.Draw(im), SS)
    return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255.0


def gauss(cx, cy, rx, ry=None):
    ry = ry or rx
    return np.exp(-(((XX - cx) / rx) ** 2 + ((YY - cy) / ry) ** 2))


def smooth(pts, n=10, closed=True):
    """Gładka krzywa (Catmull–Rom) przez punkty."""
    p = [np.array(q, float) for q in pts]
    m = len(p)
    out = []
    for i in range(m if closed else m - 1):
        a, b, c, d = (p[(i + k) % m] if closed else p[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, n, endpoint=False):
            q = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
            out.append((q[0], q[1]))
    if not closed:
        out.append(tuple(p[-1]))
    return out


def poly(d, s, pts, **kw):
    d.polygon([(x * s, y * s) for x, y in pts], **({"fill": 255} | kw))


def taper(d, s, pts, w0, w1, fill=255):
    """Krzywa o malejącej grubości (konar, macka, ręka)."""
    c = smooth(pts, 14, closed=False)
    for i, (x, y) in enumerate(c):
        r = (w0 + (w1 - w0) * i / (len(c) - 1)) * 0.5 * s
        d.ellipse((x * s - r, y * s - r, x * s + r, y * s + r), fill=fill)


class Scene:
    def __init__(self, n):
        self.n, self.acc = n, np.array(ACC[n], np.float32)
        self.seed = n * 1000
        f = fbm(150, self.seed + 1, 110)
        self.c = ramp(0.10 + 0.34 * f * (0.5 + 0.5 * gauss(480, 250, 460, 260)))

    def sd(self):
        self.seed += 7
        return self.seed

    def over(self, m, col):
        m = np.clip(m, 0, 1)[..., None]
        self.c = self.c * (1 - m) + np.asarray(col, np.float32) * m

    def light(self, m, col=None, amt=1.0):
        col = self.acc if col is None else np.array(col, np.float32)
        add = np.clip(m, 0, 2)[..., None] * col * amt
        self.c = 1 - (1 - np.clip(self.c, 0, 1)) * (1 - np.clip(add, 0, 0.97))

    def fog(self, m, tone=0.6, scale=130):
        f = fbm(scale, self.sd(), scale * 0.5)
        self.over(np.clip(m * (0.1 + 1.5 * (f - 0.25)), 0, 0.9), ramp(np.full((H, W), tone) * (0.7 + 0.6 * f)))

    def shape(self, m, tone=0.12, tex=0.10, rim=0.0, rim_col=None, rim_dir=(-3, -3), rim_w=3.0, tint=None):
        """Bryła: ciemna plama z fakturą + jasna krawędź od strony światła `rim_dir`."""
        t = fbm(26, self.sd(), 46)
        col = ramp(tone + tex * (t - 0.4) * 2)
        if tint is not None:
            col = col + np.array(tint, np.float32) * (0.4 + 0.8 * t)[..., None]
        self.over(m, col)
        if rim > 0:
            sh = ndimage.shift(blur(m, rim_w * 0.5), (-rim_dir[1], -rim_dir[0]), order=1, mode="nearest")
            e = np.clip(m - sh, 0, 1) * m
            self.over(np.clip(e * rim * 1.5, 0, 0.9), self.acc if rim_col is None else np.array(rim_col, np.float32))

    def vignette(self, amt=0.75):
        v = np.clip(1.12 - amt * (((XX - 480) / 560) ** 2 + ((YY - 275) / 330) ** 2) * 0.75, 0.16, 1)
        self.c *= v[..., None]


def person(d, s, x, y, h, rng, arms=None, lean=0.0, fill=255):
    """Potępiony: zgarbiona sylwetka w łachmanach (stopy w (x, y), wysokość h)."""
    w = h * 0.17
    lx = lean * h
    j = lambda k=1.0: rng.uniform(-1, 1) * h * 0.012 * k
    hem = y - h * 0.16  # łachman do łydek, pod nim nogi
    for q in (-0.42, 0.42):
        taper(d, s, [(x + q * w, hem - h * 0.1), (x + q * w * 1.05, y - h * 0.05), (x + q * w * 1.25, y)], w * 0.62, w * 0.42, fill)
    body = [(x - w * 0.80 + j(3), hem + j(4)), (x - w * 0.95 + lx * 0.3 + j(2), y - h * 0.35), (x - w * 1.25 + lx * 0.7, y - h * 0.70),
            (x - w * 0.45 + lx * 0.9, y - h * 0.83), (x + w * 0.45 + lx * 0.9, y - h * 0.83),
            (x + w * 1.25 + lx * 0.7, y - h * 0.70), (x + w * 0.95 + lx * 0.3 + j(2), y - h * 0.35), (x + w * 0.80 + j(3), hem + j(4)), (x + j(4), hem - h * 0.03)]
    poly(d, s, smooth(body, 6), fill=fill)
    r = h * 0.078
    hx, hy = x + lx * 1.1 + j(2), y - h * 0.905
    d.ellipse(((hx - r) * s, (hy - r * 1.22) * s, (hx + r) * s, (hy + r * 1.22) * s), fill=fill)
    for a in arms or []:
        sx = x + a[0] * w * 1.0 + lx * 0.7
        taper(d, s, [(sx, y - h * 0.72), (x + a[1] * h, y - h * a[2]), (x + a[3] * h, y - h * a[4])], h * 0.07, h * 0.03, fill)


def hand(d, s, x, y, h, ang, rng, fist=False):
    """Ręka wynurzona z cieczy: przedramię + dłoń z rozcapierzonymi palcami (nadgarstek ~0,62 h)."""
    ca, sa = math.cos(ang), math.sin(ang)
    P = lambda u, v: (x + (u * ca - v * sa) * h, y - (v * ca + u * sa) * h)
    taper(d, s, [P(0.03, -0.15), P(-0.01, 0.3), P(0, 0.62)], h * 0.20, h * 0.125)
    poly(d, s, smooth([P(-0.075, 0.56), P(-0.12, 0.72), P(-0.095, 0.83), P(0.0, 0.86), P(0.1, 0.81), P(0.105, 0.68), P(0.07, 0.56)], 5))
    if fist:
        poly(d, s, smooth([P(-0.13, 0.66), P(-0.13, 0.86), P(0.0, 0.92), P(0.13, 0.86), P(0.13, 0.66)], 5))
        return
    for k, u in enumerate((-0.085, -0.03, 0.03, 0.085)):
        ln = (0.24, 0.30, 0.29, 0.22)[k] * rng.uniform(0.85, 1.1)
        sp = u * 1.7 + rng.uniform(-0.03, 0.03)
        cur = rng.uniform(-0.05, 0.05)
        taper(d, s, [P(u, 0.8), P(u + sp * 0.5, 0.8 + ln * 0.55), P(u + sp + cur, 0.8 + ln)], h * 0.055, h * 0.026)
    taper(d, s, [P(-0.09, 0.62), P(-0.2, 0.74), P(-0.235, 0.86)], h * 0.06, h * 0.03)


def paint(c, seed, passes=((26, 60, 0.8), (13, 34, 0.85), (6, 18, 0.9), (3, 10, 0.9)), keep=0.35):
    """Malowanie warstwami: krótkie pociągnięcia w poprzek gradientu, kolor z rozmytej sceny; drobne tylko tam, gdzie
    obraz odbiega od sceny. `keep` – domieszka czystej sceny (ostrość motywu)."""
    rng = np.random.default_rng(seed)
    src = np.clip(c, 0, 1).astype(np.float32)
    lum = src @ np.array([0.3, 0.59, 0.11], np.float32)
    g = blur(lum, 5)
    gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1)
    sway = (fbm(120, seed + 3) - 0.5) * 2.4
    ang = np.where(np.hypot(gx, gy) > 0.012, np.arctan2(gx, -gy), sway)
    out = cv2.GaussianBlur(src, (0, 0), 14)
    for w, ln, a in passes:
        ref = cv2.GaussianBlur(src, (0, 0), max(0.6, w * 0.22))
        step = max(2.0, w * 0.55)
        ys, xs = np.mgrid[0:H:step, 0:W:step]
        P = np.stack([xs.ravel(), ys.ravel()], 1) + rng.uniform(-step, step, (xs.size, 2)) * 0.6
        rng.shuffle(P)
        err = np.abs(ref - out).sum(-1)
        lay = out.copy()
        for x, y in P:
            ix, iy = int(np.clip(x, 0, W - 1)), int(np.clip(y, 0, H - 1))
            if w <= 13 and err[iy, ix] < 0.018:
                continue
            t = ang[iy, ix] + rng.uniform(-0.25, 0.25)
            col = ref[iy, ix] * (1 + rng.uniform(-0.07, 0.07))
            l2 = ln * rng.uniform(0.6, 1.2) * 0.5
            dx, dy = math.cos(t) * l2, math.sin(t) * l2
            cv2.line(lay, (int((x - dx) * 8), int((y - dy) * 8)), (int((x + dx) * 8), int((y + dy) * 8)),
                     tuple(float(v) for v in col), max(1, int(w * rng.uniform(0.7, 1.1))), cv2.LINE_AA, 3)
        out = out * (1 - a) + lay * a
    out = out * (1 - keep) + src * keep
    return np.clip(out + (fbm(3, seed + 9, 3, 2) - 0.5)[..., None] * 0.012, 0, 1)


# --------------------------------------------------------------- Kręgi

def limbo(s):
    """Nieskończona kolejka dusz ku bladej, pustej bramie."""
    rng = np.random.default_rng(11)
    s.light(gauss(640, 235, 260, 190), amt=0.30)
    ground = mask(lambda d, k: poly(d, k, [(0, 372), (300, 350), (640, 342), (960, 356), (960, 540), (0, 540)]))
    s.shape(ground, 0.24, 0.10)
    gate = mask(lambda d, k: (poly(d, k, [(545, 352), (545, 170), (735, 170), (735, 352)]),
                              d.ellipse((545 * k, 75 * k, 735 * k, 265 * k), fill=255)))
    hole = mask(lambda d, k: (poly(d, k, [(576, 352), (576, 172), (704, 172), (704, 352)]),
                              d.ellipse((576 * k, 108 * k, 704 * k, 236 * k), fill=255)))
    s.shape(gate, 0.30, 0.16, 0.5, (0.45, 0.4, 0.55))
    s.over(hole, ramp(np.full((H, W), 0.8)))
    s.light(hole * (0.3 + 0.7 * gauss(640, 300, 90, 120)), amt=0.75)
    s.light(blur(hole, 28), amt=0.45)
    ray = mask(lambda d, k: poly(d, k, [(580, 350), (700, 350), (840, 540), (330, 540)]))
    s.light(blur(ray, 12) * np.clip(1.4 - (YY - 340) / 190, 0, 1), amt=0.34)
    s.fog(gauss(480, 350, 700, 60), 0.62)
    pts = smooth([(626, 354), (560, 360), (440, 368), (300, 380), (170, 402), (110, 440), (220, 474), (400, 500), (560, 560)], 12, closed=False)
    acc = 0.0
    prev = pts[0]
    for p in pts:
        acc += math.hypot(p[0] - prev[0], p[1] - prev[1])
        prev = p
        h = 30 + (p[1] - 350) * 1.05
        if acc < h * 0.50:
            continue
        acc = 0.0
        x, y = p[0] + rng.uniform(-3, 3), p[1]
        m = mask(lambda d, k: person(d, k, x, y, h, rng, lean=rng.uniform(-0.05, 0.08)))
        s.shape(m, 0.10 - 0.0004 * (y - 350), 0.06, 0.75, (0.52, 0.48, 0.64), rim_dir=(3, -2), rim_w=2.5)
    s.fog(np.clip((YY - 430) / 130, 0, 1), 0.5)


def lust(s):
    """Wicher i dwie twarze tuż przed pocałunkiem; w oddali wir niesie pary."""
    rng = np.random.default_rng(22)
    s.light(gauss(480, 250, 260, 220), amt=0.50)
    s.light(gauss(482, 262, 90, 130), (1.0, 0.50, 0.70), 0.60)
    ang, rad = np.arctan2((YY - 255) * 1.5, XX - 480), np.hypot(XX - 480, (YY - 255) * 1.5)
    sw = fbm(90, 5)
    band = 0.5 + 0.5 * np.sin(ang * 3 + rad / 26 + sw * 9)
    s.light(band ** 3 * np.clip((rad - 70) / 160, 0, 1) * np.clip(1.3 - rad / 560, 0, 1), amt=0.42)
    s.over((1 - band) ** 3 * np.clip((rad - 90) / 180, 0, 1) * 0.55, ramp(np.full((H, W), 0.12)))
    for x, y, h, a in ((170, 70, 74, 62), (800, 74, 80, -70), (330, 44, 50, 100), (650, 40, 46, -80), (70, 190, 56, 40), (900, 200, 60, -40)):
        def fly(d, k):
            person(d, k, x, y + h * 0.5, h, rng, arms=[(-1, -0.3, 0.8, -0.38, 1.02), (1, 0.28, 0.75, 0.36, 0.95)], lean=0.08)
        m = cv2.warpAffine(mask(fly), cv2.getRotationMatrix2D((x, y), a, 1), (W, H))
        s.shape(m, 0.06, 0.05, 0.6, rim_dir=(3, 2))
    prof = [(-10, -92), (12, -66), (15, -44), (10, -28), (24, -10), (38, 6), (34, 13), (21, 15), (24, 21), (31, 27), (24, 32),
            (29, 39), (24, 46), (15, 50), (21, 62), (16, 76), (-4, 84), (-26, 82), (-34, 110), (-30, 150), (10, 186), (40, 240),
            (-190, 240), (-160, 176), (-104, 140), (-96, 60), (-104, -10), (-88, -66), (-50, -96)]
    for sx, z, dy, tone, sd in ((1, 1.62, 6, 0.08, 5), (-1, 1.62, -6, 0.055, 9)):
        r = np.random.default_rng(sd)
        cx, cy = 480 - sx * 57, 232 + dy
        P = lambda u, v: (cx + sx * u * z, cy + v * z)
        def head(d, k):
            poly(d, k, smooth([P(*q) for q in prof], 6))
        hm = mask(head)
        s.shape(hm, tone, 0.07, 1.0, (1.0, 0.42, 0.62), rim_dir=(sx * 4, -1), rim_w=4)
        # włosy porwane wiatrem
        def hair(d, k):
            for _ in range(26):
                v0, ln = r.uniform(-90, 40), r.uniform(90, 200)
                u0 = r.uniform(-92, -34) if v0 > -70 else r.uniform(-60, -8)
                lift = r.uniform(-50, 10)
                taper(d, k, [P(u0, v0), P(u0 - ln * 0.35, v0 + lift * 0.3 - 14), P(u0 - ln * 0.7, v0 + lift * 0.7 + 14), P(u0 - ln, v0 + lift)], r.uniform(14, 30), 1.5)
        s.shape(mask(hair), tone * 0.9, 0.08, 0.45, (0.80, 0.22, 0.46), rim_dir=(0, -3), rim_w=2.5)
        lid = mask(lambda d, k: taper(d, k, [P(-16, -20), P(-6, -13), P(8, -17)], 5, 3))  # zamknięte oko
        s.over(lid * 0.8, (0.62, 0.20, 0.36))
    s.light(gauss(482, 272, 26, 46), (1.0, 0.62, 0.76), 0.55)
    s.fog(np.clip((YY - 440) / 100, 0, 1), 0.45)


def gluttony(s):
    """Paszcza w błocie, zębata, pod brudnym deszczem."""
    rng = np.random.default_rng(33)
    s.light(gauss(480, 330, 330, 190), amt=0.26)
    s.shape(mask(lambda d, k: poly(d, k, smooth([(-30, 560), (-20, 330), (120, 270), (260, 196), (480, 160), (700, 200), (850, 275), (985, 330), (990, 560)], 10))), 0.24, 0.2,
            0.5, (0.50, 0.48, 0.24), rim_dir=(0, -5), rim_w=6, tint=(0.018, 0.018, 0.0))
    for x, y, r in ((150, 330, 34), (222, 268, 24), (806, 306, 38), (742, 246, 22), (880, 380, 28), (90, 420, 30)):
        b = mask(lambda d, k: d.ellipse(((x - r) * k, (y - r * 0.8) * k, (x + r) * k, (y + r * 0.8) * k), fill=255))
        s.shape(b, 0.30, 0.14, 0.7, (0.55, 0.52, 0.28), rim_dir=(-3, -4), rim_w=4)
    lips = mask(lambda d, k: d.ellipse((205 * k, 205 * k, 755 * k, 520 * k), fill=255))
    s.shape(lips, 0.36, 0.2, 0.8, (0.62, 0.56, 0.34), rim_dir=(-2, -6), rim_w=7, tint=(0.09, 0.03, 0.02))
    mouth = mask(lambda d, k: d.ellipse((248 * k, 240 * k, 712 * k, 486 * k), fill=255))
    s.over(mouth, (0.035, 0.022, 0.03))
    s.light(mouth * gauss(480, 400, 150, 70), amt=0.62)
    s.light(mouth * gauss(480, 412, 70, 34), (0.95, 0.85, 0.35), 0.5)
    throat = mask(lambda d, k: d.ellipse((400 * k, 350 * k, 560 * k, 430 * k), fill=255))
    s.over(blur(throat, 5) * 0.8, (0.05, 0.03, 0.02))
    tongue = mask(lambda d, k: poly(d, k, smooth([(370, 482), (400, 428), (470, 410), (560, 424), (600, 480), (570, 530), (640, 580), (430, 580), (410, 520)], 8)))
    s.shape(tongue, 0.30, 0.18, 0.7, (0.75, 0.42, 0.38), rim_dir=(-3, -4), rim_w=5, tint=(0.16, 0.03, 0.05))

    def teeth(d, k):
        for i in range(15):
            a = math.pi * (0.06 + 0.88 * i / 14)
            ex, ey = 480 - math.cos(a) * 232, 363 - math.sin(a) * 123
            ln = 34 + 26 * math.sin(a) + rng.uniform(-6, 8)
            w = 13 + rng.uniform(-2, 3)
            tx, ty = ex + (480 - ex) * 0.16, ey + ln
            poly(d, k, [(ex - w, ey - 6), (ex + w, ey - 6), (tx, ty)])
        for i in range(13):
            a = math.pi * (0.08 + 0.84 * i / 12)
            ex, ey = 480 - math.cos(a) * 228, 363 + math.sin(a) * 121
            if 380 < ex < 590:
                continue
            ln = 26 + 22 * math.sin(a) + rng.uniform(-5, 6)
            poly(d, k, [(ex - 12, ey + 5), (ex + 12, ey + 5), (ex + (480 - ex) * 0.12, ey - ln)])
    tm = mask(teeth)
    s.over(tm, ramp(np.full((H, W), 0.86)) * np.array([1.06, 1.0, 0.72]))
    s.over(tm * np.clip((fbm(18, 71) - 0.45) * 3, 0, 0.7), (0.24, 0.17, 0.10))
    for x, y, h, ln in ((420, 214, 58, 0.1), (560, 210, 52, -0.12)):  # Potępieni na skraju
        s.shape(mask(lambda d, k: person(d, k, x, y + 6, h, rng, arms=[(-1, -0.25, 0.9, -0.2, 1.12), (1, 0.25, 0.9, 0.24, 1.14)], lean=ln)), 0.05, 0.04, 0.5)
    rain = np.zeros((H, W), np.float32)
    for _ in range(330):
        x, y, l2 = rng.uniform(-40, W), rng.uniform(-30, H), rng.uniform(16, 46)
        cv2.line(rain, (int(x), int(y)), (int(x - l2 * 0.22), int(y + l2)), float(rng.uniform(0.2, 0.7)), 1, cv2.LINE_AA)
    s.over(rain * 0.42, (0.50, 0.48, 0.38))


def greed(s):
    """Dwaj Potępieni toczą na siebie ogromną monetę w morzu monet."""
    rng = np.random.default_rng(44)
    s.light(gauss(480, 250, 300, 220), amt=0.42)

    def heap(y0, amp, tone, cr, n, sd):
        r2 = np.random.default_rng(sd)
        top = lambda x: y0 - amp * (math.exp(-((x - 90) / 190) ** 2) + math.exp(-((x - 880) / 200) ** 2)) + 6 * math.sin(x / 37)
        s.shape(mask(lambda d, k: poly(d, k, [(x, top(x)) for x in range(0, 961, 12)] + [(960, 540), (0, 540)])), tone, 0.06, tint=(0.05, 0.03, 0.0))
        pts = [(r2.uniform(-10, 970), r2.random() ** 1.3) for _ in range(n)]
        pts = sorted([(x, top(x) + v * (545 - top(x))) for x, v in pts], key=lambda q: q[1])
        dark, edge, hi = (Image.new("L", (W * SS, H * SS), 0) for _ in range(3))
        D = [ImageDraw.Draw(q) for q in (dark, edge, hi)]
        for x, y in pts:
            r = cr * r2.uniform(0.75, 1.2) * (0.7 + 0.6 * (y - y0 + amp) / 200)
            sq = r2.uniform(0.28, 0.6)
            b = [(x - r) * SS, (y - r * sq) * SS, (x + r) * SS, (y + r * sq) * SS]
            b2 = [b[0], b[1] + 5 * SS, b[2], b[3] + 5 * SS]
            D[0].ellipse(b2, fill=255); D[1].ellipse(b2, fill=0); D[2].ellipse(b2, fill=0)
            v = int(r2.uniform(70, 200))
            D[0].ellipse(b, fill=0); D[1].ellipse(b, fill=v)
            D[2].ellipse(b, fill=0); D[2].arc(b, 170, 320, fill=255, width=3)
        q = [np.asarray(i.resize((W, H), Image.LANCZOS), np.float32) / 255 for i in (dark, edge, hi)]
        near = np.clip(0.30 + 0.9 * gauss(480, 330, 330, 190), 0, 1)
        s.over(q[0] * 0.85, (0.06, 0.035, 0.03))
        s.over(q[1] * 0.85, (np.array([0.62, 0.40, 0.13]) * near[..., None]).astype(np.float32))
        s.over(q[2] * 0.8, (np.array([1.0, 0.80, 0.36]) * near[..., None]).astype(np.float32))
    heap(392, 100, 0.12, 10, 520, 1)
    R, cx, cy = 152, 480, 226
    circ = lambda r, ox=0: mask(lambda d, k: d.ellipse(((cx + ox - r) * k, (cy - r) * k, (cx + ox + r) * k, (cy + r) * k), fill=255))
    s.shape(circ(R, 16), 0.12, 0.05, tint=(0.07, 0.035, 0.0))
    coin = circ(R)
    shade = np.clip(0.55 - ((XX - cx) + (YY - cy)) / 520, 0.1, 1) * (0.75 + 0.5 * fbm(40, 91))
    s.over(coin, np.array([0.72, 0.46, 0.14], np.float32) * shade[..., None])
    ring = np.clip(circ(R - 14) - circ(R - 21), 0, 1)
    s.over(ring * 0.8, (0.16, 0.09, 0.05))
    # czaszka z koroną na monecie
    sk = mask(lambda d, k: (d.ellipse((418 * k, 172 * k, 542 * k, 282 * k), fill=255), poly(d, k, [(444, 262), (516, 262), (508, 318), (452, 318)])))
    ho = mask(lambda d, k: (d.ellipse((436 * k, 216 * k, 472 * k, 254 * k), fill=255), d.ellipse((488 * k, 216 * k, 524 * k, 254 * k), fill=255),
                            poly(d, k, [(480, 252), (470, 276), (490, 276)]), [d.line((x * k, 294 * k, x * k, 320 * k), fill=255, width=2 * k) for x in (464, 475, 486, 497)]))
    cr = mask(lambda d, k: poly(d, k, [(424, 184), (416, 124), (448, 152), (480, 112), (512, 152), (544, 124), (536, 184)]))
    s.over(np.clip(sk + cr, 0, 1), np.array([0.98, 0.74, 0.32], np.float32) * np.clip(shade + 0.22, 0, 1)[..., None])
    s.over(ho, (0.10, 0.055, 0.045))
    s.over(mask(lambda d, k: d.line((424 * k, 186 * k, 536 * k, 186 * k), fill=255, width=5 * k)), (0.14, 0.08, 0.05))
    rim = np.clip(coin - ndimage.shift(coin, (6, 6), order=1), 0, 1)
    s.light(rim, (1.0, 0.86, 0.5), 0.8)
    for sx in (-1, 1):  # pchający
        def push(d, k):
            X = lambda v: 480 + sx * v
            poly(d, k, smooth([(X(168), 262), (X(196), 236), (X(232), 246), (X(262), 292), (X(262), 330), (X(226), 326), (X(186), 292)], 7))
            d.ellipse(((X(170) - 17) * k, 222 * k, (X(170) + 17) * k, 262 * k), fill=255)
            taper(d, k, [(X(200), 258), (X(168), 276), (X(140), 262)], 22, 13)
            taper(d, k, [(X(206), 278), (X(172), 304), (X(134), 300)], 22, 13)
            taper(d, k, [(X(248), 316), (X(222), 352), (X(236), 402)], 32, 16)
            taper(d, k, [(X(254), 316), (X(286), 356), (X(326), 392)], 32, 16)
        s.shape(mask(push), 0.09, 0.08, 1.0, (0.95, 0.62, 0.22), rim_dir=(-sx * 4, -2), rim_w=4)
    heap(452, 60, 0.10, 16, 300, 2)


def wrath(s):
    """Krwawe bagno, z którego wyrywają się ręce."""
    rng = np.random.default_rng(55)
    s.light(gauss(480, 262, 420, 120), amt=0.62)
    s.light(gauss(480, 285, 210, 50), (1.0, 0.35, 0.2), 0.45)
    s.shape(mask(lambda d, k: poly(d, k, smooth([(-20, 300), (0, 190), (70, 130), (150, 180), (230, 240), (330, 286), (330, 310), (-20, 310)], 8))), 0.09, 0.08)
    s.shape(mask(lambda d, k: poly(d, k, smooth([(980, 300), (960, 160), (890, 110), (800, 190), (730, 246), (640, 288), (640, 310), (980, 310)], 8))), 0.09, 0.08)
    water = np.clip((YY - 292) / 8, 0, 1)
    rip = fbm(150, 61, 9)
    s.over(water, np.array([0.30, 0.030, 0.035], np.float32) * (0.35 + 1.3 * rip)[..., None])
    s.light(water * np.clip((rip - 0.52) * 5, 0, 1) * gauss(480, 300, 430, 190), amt=0.75)
    rows = [(318, 74, 9, 0.10), (366, 128, 6, 0.08), (452, 236, 4, 0.05)]
    for y, h, n, tone in rows:
        for i in range(n):
            x = (i + 0.5) / n * 1000 - 20 + rng.uniform(-28, 28)
            hh = h * rng.uniform(0.82, 1.15)
            yy = y + rng.uniform(-6, 10)
            a, fist = rng.uniform(-0.38, 0.38), rng.random() < 0.25
            m = mask(lambda d, k: hand(d, k, x, yy, hh, a, rng, fist)) * np.clip((yy + 4 - YY) / 5, 0, 1)
            s.light(gauss(x, yy + 4, hh * 0.26, hh * 0.05), amt=0.55)
            s.shape(m, tone, 0.08, 0.95, (0.88, 0.13, 0.10), rim_dir=(-3 if x > 480 else 3, -1), rim_w=max(2, hh / 45))
    s.fog(gauss(480, 296, 700, 34), 0.45)


def heresy(s):
    """Otwarte, płonące grobowce w rzędach."""
    rng = np.random.default_rng(66)
    s.light(gauss(480, 200, 480, 130), amt=0.34)
    for x in range(20, 960, 62):  # mury Dis
        h = 78 + 40 * (x // 62 % 3 == 0)
        s.shape(mask(lambda d, k: (poly(d, k, [(x - 24, 236), (x - 24, 236 - h), (x + 24, 236 - h), (x + 24, 236)]),
                                   poly(d, k, [(x - 28, 236 - h), (x, 236 - h - 30), (x + 28, 236 - h)]))), 0.15, 0.05)
    s.shape(np.clip((YY - 226) / 14, 0, 1), 0.16, 0.12, tint=(0.03, 0.01, 0.0))

    def flame(cx, y, w, h, sd):
        n = noise(w * 0.22, h * 0.24, sd) * 0.6 + noise(w * 0.1, h * 0.1, sd + 1) * 0.4
        t = np.clip((y - YY) / h, 0, 1)
        half = w * 0.5 * (1 - t) ** 0.7 * (0.65 + 0.9 * n)
        wob = (n - 0.5) * w * 0.35 * t
        f = np.clip(1.25 - np.abs(XX - cx - wob) / np.maximum(half, 1), 0, 1) * (YY <= y + 2)
        f *= np.clip((1.05 - t) * 3 * (0.4 + n), 0, 1)
        s.light(gauss(cx, y - h * 0.3, w * 1.1, h * 0.9), amt=0.38)
        s.over(f * 0.95, np.array([0.86, 0.24, 0.05], np.float32))
        s.over(np.clip(f * 1.7 - 0.75, 0, 1) * np.clip(1.15 - t * 1.5, 0, 1), np.array([1.0, 0.62, 0.16], np.float32))
        s.over(np.clip(f * 2.2 - 1.5, 0, 1) * np.clip(0.9 - t * 2.1, 0, 1), np.array([1.0, 0.90, 0.58], np.float32))

    def tomb(cx, y, w, sd, big=False):
        d3, hh = w * 0.26, w * 0.36
        back = mask(lambda d, k: poly(d, k, [(cx - w * 0.42, y - d3), (cx + w * 0.42, y - d3), (cx + w * 0.5, y), (cx - w * 0.5, y)]))
        lid = mask(lambda d, k: poly(d, k, [(cx + w * 0.44, y - d3 * 1.3), (cx + w * 0.62, y - w * 0.42), (cx + w * 0.76, y - w * 0.36), (cx + w * 0.70, y + hh), (cx + w * 0.54, y + hh)]))
        s.shape(lid, 0.22, 0.12, 0.8, (0.95, 0.45, 0.14), rim_dir=(-4, -1), rim_w=3)
        s.over(back, (0.55, 0.16, 0.04))
        flame(cx, y - d3 * 0.3, w * 0.80, w * (1.0 if big else 0.85), sd)
        if big:  # heretyk wstaje z grobu
            m = mask(lambda d, k: person(d, k, cx - w * 0.04, y + w * 0.34, w * 1.02, rng, arms=[(-1, -0.30, 0.62, -0.36, 0.42), (1, 0.30, 0.62, 0.34, 0.42)]))
            s.shape(m * (YY < y + 1), 0.05, 0.05, 1.0, (1.0, 0.55, 0.18), rim_dir=(-4, -2), rim_w=4)
        fr = mask(lambda d, k: poly(d, k, [(cx - w * 0.5, y), (cx + w * 0.5, y), (cx + w * 0.48, y + hh), (cx - w * 0.48, y + hh)]))
        s.shape(fr, 0.24, 0.16, 0.9, (1.0, 0.50, 0.16), rim_dir=(0, -4), rim_w=3)
        cross = mask(lambda d, k: (d.rectangle(((cx - w * 0.028) * k, (y + hh * 0.18) * k, (cx + w * 0.028) * k, (y + hh * 0.85) * k), fill=255),
                                   d.rectangle(((cx - w * 0.10) * k, (y + hh * 0.55) * k, (cx + w * 0.10) * k, (y + hh * 0.68) * k), fill=255)))
        s.over(cross * 0.75, (0.05, 0.03, 0.05))
    for i, x in enumerate((110, 262, 410, 560, 712, 860)):
        tomb(x, 262, 78, 700 + i)
    for i, x in enumerate((30, 236, 730, 940)):
        tomb(x, 338, 134, 720 + i)
    tomb(480, 412, 236, 740, True)
    s.fog(np.clip((YY - 470) / 80, 0, 1), 0.35)


def violence(s):
    """Las samobójców nad rzeką wrzącej krwi."""
    rng = np.random.default_rng(77)
    s.light(gauss(500, 210, 330, 180), (0.62, 0.10, 0.20), 0.52)
    s.light(gauss(500, 235, 130, 80), (0.85, 0.16, 0.18), 0.42)

    def tree(x, y, h, lean, sd, tone, rim):
        r = np.random.default_rng(sd)

        def br(d, k, px, py, a, ln, w, depth):
            ex, ey = px + math.cos(a) * ln, py - math.sin(a) * ln
            mx, my = (px + ex) / 2 + r.uniform(-0.16, 0.16) * ln, (py + ey) / 2 + r.uniform(-0.1, 0.1) * ln
            taper(d, k, [(px, py), (mx, my), (ex, ey)], w, w * 0.5)
            for _ in range(2 if depth else 0):  # kolce
                q = r.uniform(0.3, 0.9)
                bx, by, ta = px + (ex - px) * q, py + (ey - py) * q, a + r.choice((-1, 1)) * 1.2
                taper(d, k, [(bx, by), (bx + math.cos(ta) * w * 0.9, by - math.sin(ta) * w * 0.9), (bx + math.cos(ta) * w * 1.7, by - math.sin(ta) * w * 1.7)], w * 0.3, 1)
            if depth < 4:
                for da in ((-0.55, 0.5) if depth else (-0.7, 0.05, 0.75)):
                    br(d, k, ex, ey, a + da + r.uniform(-0.25, 0.25), ln * r.uniform(0.58, 0.78), w * 0.55, depth + 1)
        def full(d, k):
            br(d, k, x, y, math.pi / 2 + lean, h * 0.40, h * 0.115, 0)
            for t in (-1, -0.4, 0.5, 1):
                taper(d, k, [(x, y - h * 0.1), (x + t * h * 0.1, y - h * 0.01), (x + t * h * 0.24, y + h * 0.05)], h * 0.09, 3)
        s.shape(mask(full), tone, 0.06, rim, (0.66, 0.14, 0.18), rim_dir=(3 if x < 500 else -3, -1), rim_w=max(2, h / 130))
    s.shape(np.clip((YY - 300 + 8 * np.sin(XX / 50)) / 8, 0, 1), 0.13, 0.08)
    for i, (x, h) in enumerate(((90, 190), (220, 170), (345, 150), (640, 150), (760, 178), (890, 190))):
        tree(x, 312, h, rng.uniform(-0.15, 0.15), 800 + i, 0.17, 0.25)
    s.fog(gauss(480, 300, 620, 46), 0.52)
    riv = mask(lambda d, k: poly(d, k, smooth([(520, 306), (450, 330), (560, 362), (420, 420), (250, 556), (790, 556), (720, 440), (690, 372), (560, 330), (560, 306)], 10)))
    rip = fbm(90, 81, 10)
    s.over(riv, np.array([0.46, 0.02, 0.045], np.float32) * (0.4 + 1.15 * rip)[..., None])
    s.light(riv * np.clip((rip - 0.55) * 6, 0, 1), (0.95, 0.2, 0.18), 0.7)
    for _ in range(26):
        y = rng.uniform(380, 530)
        x, r = 555 + rng.uniform(-1, 1) * (y - 300) * 0.8, 3 + (y - 330) * 0.045
        b = mask(lambda d, k: d.ellipse(((x - r) * k, (y - r * 0.6) * k, (x + r) * k, (y + r * 0.6) * k), outline=255, width=2 * k)) * riv
        s.light(b, (1.0, 0.35, 0.3), 0.6)
    tree(150, 470, 440, -0.10, 831, 0.07, 0.85)
    tree(838, 482, 460, 0.12, 845, 0.07, 0.85)
    # wisielec i ten, który tonie
    s.shape(mask(lambda d, k: (d.line((318 * k, 120 * k, 318 * k, 226 * k), fill=255, width=3 * k), person(d, k, 318, 354, 130, rng, lean=0.03, arms=[(-1, -0.2, 0.5, -0.15, 0.32), (1, 0.2, 0.5, 0.15, 0.32)]))),
            0.06, 0.05, 0.9, (0.72, 0.16, 0.18), rim_dir=(3, -1), rim_w=3)
    m = mask(lambda d, k: person(d, k, 560, 520, 170, rng, arms=[(-1, -0.32, 0.82, -0.36, 1.12), (1, 0.30, 0.86, 0.38, 1.1)])) * (YY < 440)
    s.shape(m, 0.05, 0.05, 0.9, (0.85, 0.16, 0.16), rim_dir=(0, -4), rim_w=3)


def fraud(s):
    """Uprzejma maska, za którą wije się wąż."""
    rng = np.random.default_rng(88)
    s.light(gauss(480, 240, 330, 220), amt=0.34)
    def coil(pts, w0, w1, tone, rim):
        m = mask(lambda d, k: taper(d, k, pts, w0, w1))
        s.shape(m, tone, 0.06, rim, (0.20, 0.62, 0.56), rim_dir=(-3, -5), rim_w=6)
        c = smooth(pts, 30, closed=False)  # łuski – pasy w poprzek
        def bands(d, k):
            for i in range(6, len(c) - 1, 7):
                x, y = c[i]
                dx, dy = c[i + 1][0] - c[i - 1][0], c[i + 1][1] - c[i - 1][1]
                n = max(1e-3, math.hypot(dx, dy))
                r = (w0 + (w1 - w0) * i / len(c)) * 0.44
                d.line(((x - dy / n * r) * k, (y + dx / n * r) * k, (x + dx / n * r * 0.5) * k, (y + dy / n * r * 0.5) * k, (x + dy / n * r) * k, (y - dx / n * r) * k), fill=255, width=3 * k)
        s.over(mask(bands) * m * 0.55, (0.02, 0.05, 0.06))
    coil([(980, 470), (860, 540), (640, 500), (420, 520), (180, 470), (60, 340), (150, 190), (300, 130)], 96, 74, 0.20, 0.7)
    coil([(300, 130), (440, 70), (620, 70), (770, 130), (840, 240), (770, 330)], 74, 52, 0.22, 0.8)
    # głowa węża z prawej
    hd = mask(lambda d, k: poly(d, k, smooth([(800, 300), (820, 350), (790, 392), (732, 410), (690, 400), (700, 372), (724, 330), (760, 300)], 8)))
    s.shape(hd, 0.26, 0.08, 1.0, (0.25, 0.75, 0.66), rim_dir=(-3, -4), rim_w=4)
    eye = mask(lambda d, k: d.ellipse((746 * k, 344 * k, 766 * k, 358 * k), fill=255))
    s.over(eye, (0.62, 1.0, 0.86)); s.light(blur(eye, 9) * 3, amt=0.8)
    s.over(mask(lambda d, k: (taper(d, k, [(698, 394), (668, 412), (650, 408)], 4, 3), taper(d, k, [(668, 412), (652, 420), (640, 432)], 4, 2))), (0.68, 0.10, 0.14))
    # maska
    face = smooth([(480, 100), (570, 118), (606, 190), (600, 280), (560, 362), (480, 424), (400, 362), (360, 280), (354, 190), (390, 118)], 12)
    fm = mask(lambda d, k: poly(d, k, face))
    s.over(blur(ndimage.shift(fm, (16, 14), order=1), 12) * 0.8, (0.015, 0.02, 0.03))
    lit = np.clip(0.98 - (XX - 380) / 420 - (YY - 120) / 900, 0.15, 1)
    s.over(fm, np.array([0.78, 0.74, 0.76], np.float32) * (lit * (0.80 + 0.35 * fbm(50, 93)))[..., None])
    s.over(fm * np.clip((XX - 500) / 110, 0, 1) * 0.55, (0.05, 0.13, 0.16))
    eyes = mask(lambda d, k: (poly(d, k, smooth([(392, 236), (420, 210), (458, 226), (452, 246), (418, 250)], 8)), poly(d, k, smooth([(568, 236), (540, 210), (502, 226), (508, 246), (542, 250)], 8))))
    s.over(eyes, (0.012, 0.012, 0.02))
    pup = gauss(430, 233, 9, 7) + gauss(532, 233, 9, 7)
    s.light(eyes * pup, (0.4, 1.0, 0.85), 1.0)
    brow = mask(lambda d, k: (taper(d, k, [(380, 208), (418, 182), (462, 200)], 5, 9), taper(d, k, [(580, 200), (542, 170), (498, 200)], 5, 9)))
    s.over(brow * 0.8, (0.10, 0.09, 0.13))
    s.over(blur(mask(lambda d, k: poly(d, k, [(480, 214), (504, 296), (478, 304)])), 3) * 0.5, (0.20, 0.18, 0.24))
    smile = mask(lambda d, k: poly(d, k, smooth([(398, 306), (430, 334), (480, 346), (530, 334), (562, 306), (540, 356), (480, 384), (420, 356)], 8)))
    s.over(smile, (0.035, 0.02, 0.035))
    s.over(mask(lambda d, k: [poly(d, k, [(x - 9, 326 + 20 * (1 - ((x - 480) / 85) ** 2)), (x + 9, 326 + 20 * (1 - ((x - 480) / 85) ** 2)), (x, 344 + 22 * (1 - ((x - 480) / 85) ** 2))]) for x in range(422, 542, 18)]) * smile, (0.74, 0.70, 0.66))
    s.over(mask(lambda d, k: d.line([(q[0] * k, q[1] * k) for q in ((520, 112), (508, 150), (526, 176), (514, 204))], fill=255, width=3 * k)), (0.07, 0.06, 0.09))
    s.light(np.clip(fm - ndimage.shift(fm, (5, 5), order=1), 0, 1), (0.85, 0.95, 0.95), 0.4)
    # sznurki masek – małe maski w tle po bokach
    for x, y, r, sad in ((92, 150, 30, 1), (196, 300, 24, 0), (900, 120, 32, 0), (890, 330, 26, 1)):
        s.over(mask(lambda d, k: d.line((x * k, 0, x * k, (y - r) * k), fill=255, width=2 * k)) * 0.8, (0.03, 0.03, 0.04))
        m = mask(lambda d, k: poly(d, k, smooth([(x, y - r * 1.2), (x + r, y - r * 0.6), (x + r * 0.7, y + r * 0.8), (x, y + r * 1.4), (x - r * 0.7, y + r * 0.8), (x - r, y - r * 0.6)], 8)))
        s.over(m, np.array([0.40, 0.42, 0.46], np.float32) * (0.7 + 0.4 * lit)[..., None])
        f = mask(lambda d, k: (d.ellipse(((x - r * 0.62) * k, (y - r * 0.35) * k, (x - r * 0.15) * k, y * k), fill=255), d.ellipse(((x + r * 0.15) * k, (y - r * 0.35) * k, (x + r * 0.62) * k, y * k), fill=255),
                               d.arc(((x - r * 0.5) * k, (y + r * (0.55 if sad else 0.1)) * k, (x + r * 0.5) * k, (y + r * (1.2 if sad else 0.8)) * k), 180 if sad else 0, 360 if sad else 180, fill=255, width=4 * k)))
        s.over(f, (0.02, 0.02, 0.03))
    s.fog(np.clip((YY - 440) / 100, 0, 1), 0.4)


def treachery(s):
    """Skute lodem jezioro: zamarznięci po szyje, nad nimi skrzydlaty cień."""
    rng = np.random.default_rng(99)
    s.light(gauss(480, 190, 360, 190), amt=0.42)
    s.light(gauss(480, 280, 300, 60), (0.75, 0.90, 1.0), 0.40)

    def lucifer(d, k):
        poly(d, k, smooth([(398, 312), (404, 250), (392, 196), (430, 168), (462, 158), (498, 158), (530, 168), (568, 196), (556, 250), (562, 312)], 8))
        d.ellipse((452 * k, 96 * k, 508 * k, 168 * k), fill=255)
        for sx in (-1, 1):
            X = lambda v: 480 + sx * v
            taper(d, k, [(X(16), 112), (X(44), 78), (X(34), 34)], 18, 2)
            poly(d, k, [(X(70), 200), (X(130), 110), (X(230), 44), (X(372), 26), (X(440), 60), (X(398), 92), (X(420), 160), (X(346), 150), (X(352), 226), (X(276), 196), (X(262), 268), (X(196), 226), (X(166), 286), (X(120), 240), (X(80), 280)])
    s.shape(mask(lucifer), 0.09, 0.07, 0.85, (0.46, 0.72, 0.95), rim_dir=(-3, -5), rim_w=5)
    s.over(mask(lambda d, k: [taper(d, k, [(480 + sx * 90, 196), (480 + sx * a, b), (480 + sx * c, e)], 5, 2) for sx in (-1, 1) for a, b, c, e in ((230, 90, 390, 64), (240, 130, 400, 150), (210, 160, 335, 212), (170, 190, 250, 254))]) * 0.5, (0.10, 0.16, 0.24))
    e = gauss(467, 134, 6, 4) + gauss(493, 134, 6, 4)
    s.light(e, (0.8, 0.95, 1.0), 1.0); s.light(blur(e, 9), amt=1.0)
    ice = np.clip((YY - 300) / 5, 0, 1)
    f = fbm(170, 95, 14)
    s.over(ice, np.array([0.17, 0.30, 0.44], np.float32) * (0.35 + 1.1 * f + 0.55 * gauss(480, 305, 380, 60))[..., None])
    s.light(ice * gauss(480, 312, 240, 60), (0.55, 0.82, 1.0), 0.38)
    cr = np.zeros((H, W), np.float32)
    for _ in range(26):  # pęknięcia lodu
        x, y, a = rng.uniform(0, W), rng.uniform(312, H), rng.uniform(0, 6.28)
        for _ in range(int(rng.uniform(4, 11))):
            a += rng.uniform(-0.7, 0.7)
            l2 = rng.uniform(14, 46) * (0.4 + (y - 300) / 200)
            nx, ny = x + math.cos(a) * l2, y + math.sin(a) * l2 * 0.35
            cv2.line(cr, (int(x), int(y)), (int(nx), int(ny)), float(rng.uniform(0.4, 1)), 1 + (y > 430), cv2.LINE_AA)
            x, y = nx, ny
    s.light(cr * ice, (0.75, 0.92, 1.0), 0.6)
    heads = [(200, 330, 17), (322, 322, 13), (652, 324, 14), (786, 334, 18), (900, 326, 13), (70, 340, 15), (430, 344, 17), (560, 352, 19), (268, 392, 34), (704, 402, 38), (110, 450, 50), (482, 470, 62), (868, 474, 58)]
    for x, y, r in heads:
        s.over(ice * gauss(x, y + r * 0.5, r * 2.2, r * 0.5) * 0.7, (0.03, 0.06, 0.10))
        t = rng.uniform(-0.3, 0.3)
        m = mask(lambda d, k: (poly(d, k, smooth([(x - r * 0.72 + t * r, y - r * 1.5), (x + t * r, y - r * 2.05), (x + r * 0.72 + t * r, y - r * 1.5), (x + r * 0.62, y - r * 0.4), (x + r * 0.30, y), (x - r * 0.30, y), (x - r * 0.62, y - r * 0.4)], 8)),
                               poly(d, k, smooth([(x - r * 1.35, y + r * 0.45), (x - r * 0.7, y - r * 0.05), (x + r * 0.7, y - r * 0.05), (x + r * 1.35, y + r * 0.45)], 8))))
        s.shape(m * np.clip((y + r * 0.35 - YY) / 3, 0, 1), 0.16, 0.10, 0.95, (0.60, 0.82, 1.0), rim_dir=(-r * 0.12 - 1, -r * 0.12 - 1), rim_w=max(2, r / 8), tint=(0.0, 0.02, 0.05))
        if r > 16:  # puste oczodoły i otwarte usta
            fx = x + t * r * 0.7
            s.over(mask(lambda d, k: (d.ellipse(((fx - r * 0.46) * k, (y - r * 1.38) * k, (fx - r * 0.10) * k, (y - r * 1.06) * k), fill=255),
                                      d.ellipse(((fx + r * 0.10) * k, (y - r * 1.38) * k, (fx + r * 0.46) * k, (y - r * 1.06) * k), fill=255),
                                      d.ellipse(((fx - r * 0.16) * k, (y - r * 0.80) * k, (fx + r * 0.16) * k, (y - r * 0.34) * k), fill=255))), (0.02, 0.03, 0.05))
    s.fog(gauss(480, 300, 700, 30), 0.72)


SCENES = {1: limbo, 2: lust, 3: gluttony, 4: greed, 5: wrath, 6: heresy, 7: violence, 8: fraud, 9: treachery}


def gen_art(n):
    s = Scene(n)
    SCENES[n](s)
    s.vignette()
    img = paint(s.c, n * 77)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8)).save(OUT / f"circle_{n}.png", optimize=True)
    print("circle", n)


# --------------------------------------------------------------- mapa malowania

def gen_map():
    """Szerokie, mocne maźnięcia (3 pasy + poprawki): każde kładzie od razu duży kawał obrazu; całość ~2 s.
    Pociągnięcia rasteruje istniejące `gen_char_paint_maps.Stroke` (bez zmian w tamtym pliku)."""
    sys.path.insert(0, str(Path(__file__).parent))
    import gen_char_paint_maps as cp
    cp.W, cp.H = MAP_W, MAP_H
    # (od, do, wygięcie, (szer. start, środek, koniec), t0, czas)
    st = [((-60, 90), (1190, 70), 42, (210, 262, 230), 0.06, 0.46),
          ((1190, 300), (-70, 276), 46, (220, 276, 240), 0.44, 0.46),
          ((-60, 480), (1190, 500), -40, (220, 280, 240), 0.82, 0.46),
          ((1180, 612), (-60, 604), 16, (130, 170, 150), 1.18, 0.34),
          ((150, 205), (560, 175), 26, (110, 150, 90), 1.42, 0.15),
          ((980, 395), (560, 378), -24, (110, 150, 90), 1.50, 0.15),
          ((330, 560), (760, 540), 18, (110, 140, 90), 1.58, 0.15)]
    strokes = [cp.Stroke(cp.arc_pts(a, b, bow), w, t0, d, dry=0.42, dry_from=0.5, ease_a=1.6, seed=900 + i, edge=0.12, lag=0.05)
               for i, (a, b, bow, w, t0, d) in enumerate(st)]
    D, end = 2.05, 1.73
    T, S = cp.paint_pass(strokes, "krąg")
    cp.settle_local(T, end + 0.12, 79, (0.08, 0.24))
    cp.settle(T, (end - 0.05, end + 0.12), 77)
    v = np.round(np.clip(T / D, 0, 1) * 4095).astype(np.uint32)
    sh = np.round(np.clip(S, 0, 1) * 15).astype(np.uint32)
    img = np.full((MAP_H, MAP_W, 3), 255, np.uint8)
    img[..., 0] = (v >> 4).reshape(MAP_H, MAP_W)
    img[..., 1] = (((v & 15) << 4) | sh).reshape(MAP_H, MAP_W)
    Image.fromarray(img).save(OUT / "circle_paint_map.png", optimize=True)
    track = {"duration": D, "ui_at": 1.6, "size": [MAP_W, MAP_H], "soft": 0.04, "wet": 0.34, "wet_gain": 0.5,
             "tip_strength": 0.45, "strokes": [q.track_json() for q in strokes]}
    (OUT / "circle_paint_track.json").write_text(json.dumps(track, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    todo = sys.argv[1:] or [str(i) for i in range(1, 10)] + ["map"]
    for a in todo:
        gen_map() if a == "map" else gen_art(int(a))
