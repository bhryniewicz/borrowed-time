#!/usr/bin/env python3
"""Makiety ekranu „Godzina na kredyt” (Grafik, 21.12.2026 – 3 koncepcje DO DECYZJI AUTORA, ROBOCZE, placeholder).

Konwencja ilustracji postaci i sklepu: ciemny fiolet, mgła, zakapturzona postać bez twarzy, akcent czerwieni, krótkie
pociągnięcia pędzla. Docelowo zastępują je ilustracje autora / ComfyUI o tych samych id.
Wyjście (assets/sprites/v3/credit_hour/):
  bg-a.png / bg-b.png / bg-c.png  1920×1080 – kasa za kratą / dział kadr / wielka klepsydra demona,
  form.png 820×980 – druk wniosku (b), weight.png 260×300 – odważnik (c), chain.png 24×240 – łańcuch (kafel pionowy),
  sign.png 420×130 – podpis krwią (a), *-halo.png – poświata najechania (ta sama sylwetka + HALO px z każdej strony),
  btn-a.png / btn-b.png – przycisk w Piwnicy: weksel na gwoździu / skrzynka na wnioski (c = odważnik na łańcuchu).
Użycie: python3 art/v3/gen_credit_hour_mock.py [a b c sprites]
"""
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_circle_arts import person, poly, smooth  # noqa: E402 – rysunek sylwetek (czyste funkcje)

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/v3/credit_hour"
W, H = 1920, 1080
HALO = 40
RAMP_X = [0.0, 0.14, 0.32, 0.55, 0.78, 1.0]
RAMP = np.array([(9, 8, 12), (21, 18, 26), (41, 33, 51), (70, 56, 84), (108, 90, 124), (160, 140, 172)], float) / 255.0
RED = np.array((0.86, 0.10, 0.12), np.float32)
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def taper(d, s, pts, w0, w1, fill=255):
    """Krzywa o zmiennej grubości; próbki co ≤ 1/6 grubości, więc długie proste nie rozpadają się na kropki."""
    ln = sum(math.dist(p, q) for p, q in zip(pts, pts[1:]))
    n = max(14, int(ln / max(1, len(pts) - 1) / max(1.0, min(w0, w1) / 6)))
    c = smooth(pts, min(n, 400), closed=False)
    for i, (x, y) in enumerate(c):
        r = (w0 + (w1 - w0) * i / (len(c) - 1)) * 0.5 * s
        d.ellipse((x * s - r, y * s - r, x * s + r, y * s + r), fill=fill)


def ramp(v):
    v = np.clip(np.asarray(v, np.float32), 0, 1)
    return np.stack([np.interp(v, RAMP_X, RAMP[:, k]) for k in range(3)], -1).astype(np.float32)


def fbm(sx, seed, sy=None, w=W, h=H, octaves=4):
    sy = sy or sx
    v, a, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    for k in range(octaves):
        kx, ky = max(1.5, sx / 2 ** k), max(1.5, sy / 2 ** k)
        g = np.random.default_rng(seed + 31 * k).random((int(h / ky) + 4, int(w / kx) + 4)).astype(np.float32)
        v += a * cv2.resize(g, None, fx=kx, fy=ky, interpolation=cv2.INTER_CUBIC)[:h, :w]
        tot += a
        a *= 0.5
    return v / tot


def blur(m, r):
    return cv2.GaussianBlur(m.astype(np.float32), (0, 0), r) if r > 0 else m


def mask(fn, w=W, h=H):
    im = Image.new("L", (w * 2, h * 2), 0)
    fn(ImageDraw.Draw(im), 2)
    return np.asarray(im.resize((w, h), Image.LANCZOS), np.float32) / 255.0


def P(pts):
    return mask(lambda d, k: poly(d, k, pts))


def S(pts, n=10):
    return P(smooth(pts, n))


def E(cx, cy, rx, ry=None):
    ry = ry or rx
    return mask(lambda d, k: d.ellipse(((cx - rx) * k, (cy - ry) * k, (cx + rx) * k, (cy + ry) * k), fill=255))


def R(x0, y0, x1, y1):
    return P([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def strokes(items):
    """[(punkty, grubość początku, grubość końca)] → maska."""
    return mask(lambda d, k: [taper(d, k, p, a, b) for p, a, b in items])


def arch(cx, top, w, bottom):
    return np.maximum(E(cx, top + w / 2, w / 2), R(cx - w / 2, top + w / 2, cx + w / 2, bottom))


def gauss(cx, cy, rx, ry=None):
    return np.exp(-(((XX - cx) / rx) ** 2 + ((YY - cy) / (ry or rx)) ** 2))


class Scene:
    def __init__(self, seed, cx, cy):
        self.seed = seed
        f = fbm(300, seed + 1, 220)
        self.c = ramp(0.05 + 0.34 * f * (0.35 + 0.8 * gauss(cx, cy, 900, 560)))

    def sd(self):
        self.seed += 7
        return self.seed

    def over(self, m, col):
        m = np.clip(m, 0, 1)[..., None]
        self.c = self.c * (1 - m) + np.asarray(col, np.float32) * m

    def light(self, m, col=(0.44, 0.36, 0.56), amt=1.0):
        add = np.clip(m, 0, 2)[..., None] * np.asarray(col, np.float32) * amt
        self.c = 1 - (1 - np.clip(self.c, 0, 1)) * (1 - np.clip(add, 0, 0.97))

    def rough(self, m, amp=6):
        a, b = fbm(26, self.sd()) - 0.5, fbm(26, self.sd()) - 0.5
        return cv2.remap(m, XX + a * amp * 2, YY + b * amp * 2, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)

    def shape(self, m, tone=0.12, tex=0.08, rim=0.0, rim_col=(0.40, 0.33, 0.50), rim_dir=(-3, -5), rim_w=5.0,
              tint=None, rough=5, sx=46, sy=90, alpha=1.0):
        """Bryła: ciemna plama z fakturą i światłem na krawędzi od strony `rim_dir`."""
        if rough:
            m = self.rough(m, rough)
        t = fbm(sx, self.sd(), sy)
        col = ramp(tone + tex * (t - 0.5) * 2)
        if tint is not None:
            col = col + np.asarray(tint, np.float32) * (0.4 + 0.9 * t)[..., None]
        self.over(m * alpha, col)
        if rim > 0:
            sh = ndimage.shift(blur(m, rim_w * 0.6), (-rim_dir[1], -rim_dir[0]), order=1, mode="nearest")
            e = np.clip(m - sh, 0, 1) * m
            brk = np.clip((fbm(70, self.sd()) - 0.36) * 3.2, 0.10, 1)  # światło rwie się, nie obrysowuje
            self.over(np.clip(e * rim * 1.35 * (0.45 + t) * brk, 0, 0.8), rim_col)
        return m

    def fog(self, m, tone=0.42, scale=300, amt=1.0):
        f = fbm(scale, self.sd(), scale * 0.4)
        self.over(np.clip(m * (1.9 * (f - 0.30)) * amt, 0, 0.85), ramp(tone * (0.6 + 0.8 * f)))

    def candle(self, x, y, h=60, r=11, glow=1.0):
        """Świeca: wosk, płomień, czerwona łuna."""
        self.light(gauss(x, y - h, 230, 200) * 0.24 * glow, RED)
        self.light(gauss(x, y - h, 80, 80) * 0.38 * glow, RED)
        wax = S([(x - r, y), (x - r, y - h + 6), (x, y - h), (x + r, y - h + 5), (x + r + 2, y), (x, y + 5)], 6)
        self.shape(wax, 0.26, 0.1, 0.9, (0.85, 0.20, 0.18), (0, -8), 8, (0.20, 0.0, 0.02), 1)
        fl = S([(x - 7, y - h - 6), (x - 4, y - h - 24), (x + 2, y - h - 44), (x + 6, y - h - 22), (x + 7, y - h - 6), (x, y - h)], 6)
        self.over(blur(fl, 1.5), (0.96, 0.22, 0.17))
        self.over(blur(E(x, y - h - 12, 3.5, 9), 1.5), (1.0, 0.72, 0.60))

    def hooded(self, x, y, z, rim=0.8, back=(0.42, 0.34, 0.52), tone=0.085, horns=False):
        """Zakapturzona postać bez twarzy: czubek kaptura w (x, y), skala z (1 = kaptur ~220 px)."""
        Q = lambda pts: [(x + u * z, y + v * z) for u, v in pts]
        if horns:
            for sx in (-1, 1):
                self.shape(strokes([(Q([(sx * 62, 60), (sx * 120, 6), (sx * 138, -70), (sx * 104, -128)]), 50 * z, 4)]),
                           0.10, 0.05, 0.9, back, (sx * -3, -5), 6)
        body = S(Q([(-70, 150), (-190, 215), (-285, 330), (-330, 520), (-350, 760), (350, 760), (330, 520), (285, 330),
                    (190, 215), (70, 150)]), 10)
        self.shape(body, tone, 0.06, rim, back, (0, -7), 8, sx=40, sy=200)
        rng = np.random.default_rng(int(x + y))
        folds = []
        for _ in range(22):
            u = rng.uniform(-270, 270)
            v0 = 250 + abs(u) * 0.45 + rng.uniform(0, 120)
            folds.append((Q([(u * 0.8, v0), (u * 0.95 + rng.uniform(-14, 14), v0 + 130), (u * 1.1, 760)]), 3 * z, 15 * z))
        f = self.rough(strokes(folds), 5)
        self.over(blur(f, 4 * z) * 0.5, ramp(np.full((H, W), 0.02)))
        self.over(blur(ndimage.shift(f, (0, -9 * z), order=1), 3 * z) * 0.22, back)
        hood = S(Q([(0, -8), (-62, 14), (-108, 74), (-124, 150), (-112, 226), (-70, 268), (0, 292), (70, 268), (112, 226),
                    (124, 150), (108, 74), (62, 14)]), 10)
        self.shape(hood, tone + 0.035, 0.06, rim, back, (0, -8), 8, sx=36, sy=120)
        inner = S(Q([(0, 46), (-46, 60), (-76, 112), (-80, 176), (-56, 232), (0, 256), (56, 232), (80, 176), (76, 112), (46, 60)]), 10)
        self.over(blur(self.rough(inner, 4), 2.5), (0.014, 0.011, 0.018))
        edge = np.clip(blur(inner, 3) - blur(ndimage.shift(inner, (7 * z, 0), order=1), 4), 0, 1)
        self.over(edge * 0.55, back)

    def claw(self, x, y, z, side, tone=0.22, rim_col=(0.52, 0.42, 0.60)):
        """Szponiasta dłoń spoczywająca na blacie (nadgarstek w (x, y), palce w dół)."""
        items = [([(x - side * 10 * z, y - 120 * z), (x, y - 50 * z), (x, y)], 58 * z, 46 * z)]
        for i, u in enumerate((-42, -16, 10, 34)):
            ln = (74, 92, 88, 66)[i] * z
            items.append(([(x + u * 0.5 * z, y - 12 * z), (x + u * 1.2 * z, y + ln * 0.45), (x + u * 1.35 * z, y + ln)], 23 * z, 8 * z))
        items.append(([(x + side * 20 * z, y - 20 * z), (x + side * 58 * z, y + 12 * z), (x + side * 54 * z, y + 46 * z)], 20 * z, 7 * z))
        m = strokes(items)
        self.over(blur(ndimage.shift(m, (12, 8), order=1), 9) * 0.6, (0.01, 0.01, 0.015))
        self.shape(m, tone, 0.09, 1.0, rim_col, (-3, -4), 5, sx=16, sy=30, rough=2)

    def sleeve(self, pts, w0, w1, tone=0.10, rim_col=(0.44, 0.36, 0.54)):
        """Szeroki rękaw szaty zakrywający nadgarstek."""
        m = strokes([(pts, w0, w1)])
        m *= np.clip(np.hypot(XX - pts[0][0], YY - pts[0][1]) / w0 - 0.35, 0, 1)  # góra rękawa ginie w szacie
        self.over(blur(ndimage.shift(m, (14, 0), order=1), 10) * 0.5, (0.01, 0.01, 0.015))
        self.shape(m, tone, 0.06, 0.8, rim_col, (-3, -5), 6, sx=22, sy=90, rough=5)
        x, y = pts[-1]
        self.over(blur(E(x, y + w1 * 0.30, w1 * 0.36, w1 * 0.13), 3) * 0.85, (0.015, 0.012, 0.02))

    def hourglass(self, cx, top, bot, w, tone=0.10, sand=0.5, glow=1.0):
        """Mała klepsydra zastawna (sylwetka z odrobiną światła)."""
        mid = (top + bot) / 2
        g = P([(cx - w * .36, top + 8), (cx + w * .36, top + 8), (cx + 2, mid), (cx + w * .36, bot - 8), (cx - w * .36, bot - 8), (cx - 2, mid)])
        self.over(g * 0.7, ramp(np.full((H, W), 0.30)))
        self.over(g * (YY > bot - (bot - mid) * sand) * 0.8, (0.36, 0.09, 0.11))
        fr = np.maximum(R(cx - w / 2, top, cx + w / 2, top + w * .16), R(cx - w / 2, bot - w * .16, cx + w / 2, bot))
        fr = np.maximum(fr, np.maximum(R(cx - w * .46, top, cx - w * .37, bot), R(cx + w * .37, top, cx + w * .46, bot)))
        self.shape(fr, tone, 0.05, 0.7 * glow, (0.42, 0.30, 0.42), (-2, -3), 3, rough=1)

    def finish(self, name, seed):
        v = np.clip(1.14 - 0.62 * (((XX - W / 2) / 1120) ** 2 + ((YY - H / 2) / 690) ** 2), 0.14, 1)
        img = paint(self.c * v[..., None], seed)
        save(img, name)


def paint(c, seed, passes=((44, 110, 0.75), (22, 60, 0.85), (11, 32, 0.9), (5, 17, 0.9)), keep=0.42):
    """Malowanie warstwami krótkich pociągnięć (jak gen_circle_arts.paint, płótno 1920×1080)."""
    rng = np.random.default_rng(seed)
    src = np.clip(c, 0, 1).astype(np.float32)
    g = blur(src @ np.array([0.3, 0.59, 0.11], np.float32), 8)
    gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1)
    ang = np.where(np.hypot(gx, gy) > 0.006, np.arctan2(gx, -gy), (fbm(240, seed + 3) - 0.5) * 2.4)
    out = cv2.GaussianBlur(src, (0, 0), 24)
    for w, ln, a in passes:
        ref = cv2.GaussianBlur(src, (0, 0), max(0.8, w * 0.2))
        step = max(3.0, w * 0.55)
        ys, xs = np.mgrid[0:H:step, 0:W:step]
        p = np.stack([xs.ravel(), ys.ravel()], 1) + rng.uniform(-step, step, (xs.size, 2)) * 0.6
        rng.shuffle(p)
        err = np.abs(ref - out).sum(-1)
        lay = out.copy()
        ix, iy = np.clip(p[:, 0], 0, W - 1).astype(int), np.clip(p[:, 1], 0, H - 1).astype(int)
        ok = (err[iy, ix] >= 0.012) | (w > 22)
        p, ix, iy = p[ok], ix[ok], iy[ok]
        n = len(p)
        th = ang[iy, ix] + rng.uniform(-0.25, 0.25, n)
        col = (ref[iy, ix] * (1 + rng.uniform(-0.08, 0.08, (n, 1)))).tolist()
        d = np.stack([np.cos(th), np.sin(th)], 1) * (ln * rng.uniform(0.3, 0.6, (n, 1)))
        a0, a1 = ((p - d) * 8).astype(int).tolist(), ((p + d) * 8).astype(int).tolist()
        ws = np.maximum(1, w * rng.uniform(0.7, 1.1, n)).astype(int).tolist()
        for k in range(n):
            cv2.line(lay, a0[k], a1[k], col[k], ws[k], cv2.LINE_AA, 3)
        out = out * (1 - a) + lay * a
    out = out * (1 - keep) + src * keep
    return np.clip(out + (fbm(3, seed + 9, 3, octaves=2) - 0.5)[..., None] * 0.012, 0, 1)


def save(img, name):
    a = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(OUT / name, optimize=True)
    print(name, a.shape[1::-1])


def seams(rows, y0, y1, x0, x1, seed, w=3.0):
    """Fugi kamiennych bloków."""
    rng = np.random.default_rng(seed)
    it, rh = [], (y1 - y0) / rows
    for r in range(rows + 1):
        y = y0 + r * rh
        it.append(([(x0, y), ((x0 + x1) / 2, y + rng.uniform(-3, 3)), (x1, y)], w, w))
        x = x0 + rng.uniform(20, 150)
        while x < x1 and r < rows:
            it.append(([(x, y), (x + rng.uniform(-3, 3), y + rh / 2), (x, y + rh)], w, w))
            x += rng.uniform(120, 200)
    return strokes(it)


# --------------------------------------------------------------- a: kasa za kratą

def bg_a():
    s = Scene(100, 960, 300)
    cx, top, ow, sill = 960, 74, 660, 560
    s.light(gauss(cx, 300, 420, 300), amt=0.46)
    s.fog(gauss(cx, 330, 460, 260), 0.5)
    for y in (214, 356):  # regał zastawów za kasjerem
        s.shape(R(cx - 340, y, cx + 340, y + 12), 0.08, 0.04, 0.6)
    for i, (x, y) in enumerate(((690, 214), (752, 214), (1170, 214), (1236, 214), (684, 356), (1212, 356), (1258, 356))):
        h = 62 + (i * 17) % 26
        s.hourglass(x, y - h, y, h * 0.62, 0.09, 0.3 + (i % 3) * 0.2)
    s.candle(1122, 214, 26, 7, 0.4)
    s.candle(800, 214, 22, 7, 0.4)
    s.hooded(cx, 128, 1.02, 0.95)
    bars = [([(x, top - 20), (x, 300), (x, 478)], 15, 15) for x in range(cx - 288, cx + 289, 96)]
    bars += [([(cx - 340, y), (cx, y), (cx + 340, y)], 13, 13) for y in (196, 478)]
    m = strokes(bars)
    s.over(blur(ndimage.shift(m, (6, 8), order=1), 6) * 0.5, (0.01, 0.01, 0.015))
    s.shape(m, 0.10, 0.05, 1.0, (0.44, 0.36, 0.52), (-3, 0), 4, rough=1.5)
    # ściana z kamienia wokół okna
    opening = arch(cx, top, ow, sill)
    wall = 1 - opening
    s.shape(wall, 0.145, 0.10, 0, rough=4, sx=120, sy=90)
    s.over(blur(seams(7, -30, 600, 0, W, 5), 1.6) * wall * 0.75, ramp(np.full((H, W), 0.03)))
    ring = np.clip(arch(cx, top - 58, ow + 116, sill) - opening, 0, 1)
    s.shape(ring, 0.21, 0.09, 1.0, (0.46, 0.38, 0.54), (-4, -6), 7, rough=3)
    joints = []
    for a in np.linspace(math.pi, 2 * math.pi, 14):
        q = lambda r: (cx + math.cos(a) * r, top + ow / 2 + math.sin(a) * r)
        joints.append(([q(ow / 2), q(ow / 2 + 30), q(ow / 2 + 58)], 4, 4))
    s.over(blur(strokes(joints), 1.2) * 0.8, ramp(np.full((H, W), 0.02)))
    key = P([(cx - 46, top - 74), (cx + 46, top - 74), (cx + 32, top + 16), (cx - 32, top + 16)])
    s.shape(key, 0.25, 0.09, 1.0, (0.50, 0.42, 0.58), (-4, -6), 7, rough=2)
    s.over(blur(np.maximum(E(cx, top - 38, 17, 19), R(cx - 10, top - 26, cx + 10, top - 8)), 1), ramp(np.full((H, W), 0.44)))
    s.over(blur(np.maximum(E(cx - 7, top - 38, 5, 6), E(cx + 7, top - 38, 5, 6)), .8), (0.02, 0.01, 0.02))
    # przegródki z cudzym czasem po bokach
    for x0 in (96, 1448):
        s.shape(R(x0 - 20, 166, x0 + 396, 536), 0.075, 0.05, 0.8, rim_dir=(-3, -5), rough=3)
        for r in range(2):
            for c in range(3):
                bx, by = x0 + 6 + c * 126, 188 + r * 174
                s.over(self_round(bx, by, 112, 152), (0.022, 0.018, 0.028))
                k = (r * 3 + c + (0 if x0 < 900 else 2)) % 5
                if k == 4:
                    continue
                h = 96 + (k * 13) % 30
                s.light(gauss(bx + 56, by + 96, 60, 70) * 0.26)
                s.hourglass(bx + 56, by + 148 - h, by + 148, h * 0.60, 0.10, 0.2 + 0.18 * k)
                tag = P([(bx + 74, by + 96), (bx + 96, by + 92), (bx + 100, by + 126), (bx + 79, by + 130)])
                s.shape(tag, 0.5, 0.1, 0, tint=(0.10, 0.0, 0.0), rough=1)
    # blat z czerwonym suknem
    top_m = P([(0, sill), (W, sill), (W, H), (0, H)])
    s.shape(top_m, 0.17, 0.11, 0, sx=420, sy=10, rough=0)
    s.light(gauss(cx, 600, 620, 130) * 0.30)
    planks = strokes([([(cx + (x - cx) * 0.62, sill), (cx + (x - cx) * 0.8, 780), (cx + (x - cx) * 1.05, H)], 3, 5) for x in range(-300, 2300, 260)])
    s.over(blur(planks, 1.5) * 0.7, (0.02, 0.016, 0.024))
    cloth = s.rough(P([(560, sill + 6), (1360, sill + 6), (1600, H), (320, H)]), 9)
    f = fbm(130, 77, 40)
    s.over(cloth * 0.92, np.stack([0.10 + 0.11 * f, 0.022 + 0.022 * f, 0.045 + 0.032 * f], -1))
    s.light(cloth * gauss(cx, 620, 420, 120) * 0.12, RED)
    trim = np.clip(cloth - ndimage.shift(blur(cloth, 2), (0, 14), order=1), 0, 1) + np.clip(cloth - ndimage.shift(blur(cloth, 2), (0, -14), order=1), 0, 1)
    s.over(np.clip(trim, 0, 1) * 0.5, (0.34, 0.09, 0.11))
    s.over(np.clip((sill + 26 - YY) / 26, 0, 1) * (YY > sill) * 0.65, (0.01, 0.01, 0.015))
    s.shape(R(cx - 372, sill - 16, cx + 372, sill + 12), 0.24, 0.08, 1.0, (0.50, 0.42, 0.58), (0, -5), 5, rough=2)
    for sx in (-1, 1):
        s.claw(cx + sx * 154, 574, 1.0, -sx)
        s.sleeve([(cx + sx * 236, 330), (cx + sx * 214, 430), (cx + sx * 160, 508)], 130, 92)
    for x, y, h, r in ((214, 700, 92, 17), (262, 722, 58, 14), (170, 726, 44, 13), (1712, 700, 100, 17), (1664, 726, 52, 14), (1762, 728, 66, 14)):
        s.candle(x, y, h, r, 0.75)
    s.fog(np.clip((YY - 860) / 220, 0, 1), 0.30, amt=0.9)
    s.fog(gauss(0, 620, 420, 200) + gauss(W, 620, 420, 200), 0.26)
    s.finish("bg-a.png", 11)


def self_round(x, y, w, h):
    return np.maximum(E(x + w / 2, y + w / 2, w / 2), R(x, y + w / 2, x + w, y + h))


# --------------------------------------------------------------- b: dział kadr

def bg_b():
    s = Scene(200, 520, 380)
    vx, vy = 520, 400
    s.light(gauss(vx, vy, 380, 360), amt=0.50)
    s.fog(gauss(vx, vy, 420, 260), 0.5)
    # aleja szaf z aktami – od najdalszych
    for k, z in enumerate((0.26, 0.36, 0.50, 0.70, 1.0)):
        for sx in (-1, 1):
            xi, xo = vx + sx * 520 * z, vx + sx * (520 * z + 330 * z)
            y0, y1 = vy - 560 * z, vy + 420 * z
            t = 0.25 - 0.035 * k
            s.shape(R(min(xi, xo), y0, max(xi, xo), y1), t, 0.06, 0.9, (0.44, 0.36, 0.54), (-sx * 4, -3), 5, rough=2 + 2 * z)
            it, hd, lab = [], [], []
            for r in range(9):
                y = y0 + (y1 - y0) * r / 9
                it.append(([(xi, y), ((xi + xo) / 2, y), (xo, y)], 5 * z + 1, 5 * z + 1))
                for c in range(2):
                    mx = xi + (xo - xi) * (0.25 + 0.5 * c)
                    yy = y + (y1 - y0) / 18
                    lab.append((mx, yy - 8 * z, 26 * z, 11 * z))
                    hd.append(([(mx - 20 * z, yy + 18 * z), (mx, yy + 25 * z), (mx + 20 * z, yy + 18 * z)], 6 * z, 6 * z))
            it.append(([((xi + xo) / 2, y0), ((xi + xo) / 2, vy), ((xi + xo) / 2, y1)], 4 * z + 1, 4 * z + 1))
            s.over(blur(strokes(it), 1.3) * 0.8, (0.02, 0.016, 0.026))
            s.over(strokes(hd) * 0.6, ramp(np.full((H, W), 0.03)))
            lm = mask(lambda d, q: [d.rectangle(((x - a) * q, (y - b) * q, (x + a) * q, (y + b) * q), fill=255) for x, y, a, b in lab])
            s.over(lm * (0.42 + 0.1 * z), ramp(np.full((H, W), 0.62)) * np.array((1.05, 0.9, 0.92)))
        s.fog(gauss(vx, vy + 200 * z, 620 * z + 80, 260 * z), 0.44, amt=0.7)
    # lampa i stożek światła
    cone = P([(440, 170), (600, 170), (900, 760), (140, 760)])
    s.light(blur(cone, 26) * np.clip(1.15 - (YY - 170) / 700, 0, 1), (0.62, 0.50, 0.66), 0.34)
    s.shape(strokes([([(520, -10), (520, 60), (520, 124)], 5, 5)]), 0.04, 0.02, rough=0)
    s.shape(S([(430, 172), (452, 130), (500, 112), (540, 112), (588, 130), (610, 172), (520, 184)], 8), 0.13, 0.05, 1.0, (0.5, 0.42, 0.58), (-3, -4), 5, rough=1)
    s.over(blur(E(520, 178, 52, 12), 3), (0.95, 0.78, 0.76))
    s.light(gauss(520, 186, 150, 90), (0.9, 0.6, 0.62), 0.4)
    s.hooded(520, 262, 1.12, 1.0, (0.56, 0.46, 0.62), 0.09)
    # biurko
    desk = P([(40, 742), (980, 742), (1080, 846), (-60, 846)])
    s.shape(desk, 0.24, 0.10, 1.0, (0.50, 0.40, 0.52), (0, -6), 6, sx=300, sy=9, rough=2, tint=(0.03, 0.0, 0.0))
    s.light(desk * gauss(520, 770, 300, 70) * 0.45, (0.8, 0.6, 0.66))
    s.shape(R(-60, 846, 1080, H), 0.105, 0.07, 0.8, (0.34, 0.27, 0.40), (0, -6), 6, sx=260, sy=14, rough=2, tint=(0.02, 0.0, 0.0))
    s.over(blur(strokes([([(x, 850), (x, 960), (x, H)], 5, 5) for x in (190, 520, 850)]), 1.5) * 0.7, (0.015, 0.01, 0.018))
    # stosy wniosków
    rng = np.random.default_rng(8)
    for x, n, w in ((128, 34, 150), (300, 14, 128), (876, 26, 150)):
        y = 806
        for i in range(n):
            dx, ww = rng.uniform(-9, 9), w + rng.uniform(-10, 10)
            sheet = P([(x + dx - ww / 2, y - 7), (x + dx + ww / 2, y - 7 + rng.uniform(-3, 3)), (x + dx + ww / 2, y), (x + dx - ww / 2, y)])
            v = 0.62 - 0.008 * (n - i) + rng.uniform(-0.08, 0.08)
            s.over(sheet, np.array((0.62, 0.50, 0.53)) * v * 1.05)
            if i % 7 == 3:
                s.over(sheet, np.array((0.42, 0.08, 0.10)))
            y -= 7.4
    # ręce: pieczątka i karta
    sheet = P([(410, 776), (640, 770), (668, 832), (392, 838)])
    s.shape(sheet, 0.60, 0.05, 0, tint=(0.10, 0.03, 0.04), rough=1.5)
    s.over(strokes([([(430, y), (530, y - 2), (624, y - 3)], 3, 3) for y in (792, 804, 816)]) * 0.5, (0.12, 0.09, 0.13))
    s.claw(404, 752, 0.86, 1, 0.24)
    s.sleeve([(268, 560), (318, 640), (398, 694)], 150, 92, 0.115, (0.54, 0.44, 0.6))
    s.shape(strokes([([(800, 540), (752, 600), (676, 640)], 140, 84)]), 0.115, 0.05, 0.9, (0.5, 0.42, 0.58), (-2, -6), 7)
    s.shape(S([(640, 640), (690, 640), (684, 690), (706, 722), (706, 744), (624, 744), (624, 722), (646, 690)], 6), 0.17, 0.06, 1.0, (0.62, 0.24, 0.26), (-3, -4), 5, tint=(0.03, 0.0, 0.01), rough=1)
    s.over(R(626, 740, 704, 750), (0.62, 0.05, 0.07))
    s.shape(strokes([([(630 + i * 3, 636 + i * 13), (664, 630 + i * 13), (700 - i * 2, 640 + i * 13)], 15, 11) for i in range(4)]), 0.25, 0.07, 1.0, (0.54, 0.44, 0.6), (-2, -4), 4, rough=1.5)
    s.candle(236, 800, 40, 10, 0.55)
    s.candle(772, 806, 56, 12, 0.75)
    s.candle(806, 814, 32, 10, 0.5)
    s.over(np.clip((XX - 900) / 300, 0, 1) * 0.55, (0.03, 0.025, 0.04))  # spokój pod drukiem
    s.fog(np.clip((YY - 900) / 180, 0, 1), 0.28)
    s.finish("bg-b.png", 22)


# --------------------------------------------------------------- c: wielka klepsydra demona

def bg_c():
    s = Scene(300, 960, 420)
    cx, top, bot, neck = 960, 300, 902, 598
    s.light(gauss(cx, 330, 620, 400), amt=0.62)
    s.fog(gauss(cx, 380, 760, 360), 0.52)
    # skały jaskini
    s.shape(P(smooth([(-40, -40), (330, -40), (250, 130), (190, 330), (130, 560), (150, 820), (-40, 940)], 10)), 0.11, 0.08, 0.6, rim_dir=(5, 0), rough=16)
    s.shape(P(smooth([(1960, -40), (1590, -40), (1680, 140), (1740, 330), (1800, 560), (1780, 820), (1960, 940)], 10)), 0.11, 0.08, 0.6, rim_dir=(-5, 0), rough=16)
    s.hooded(cx, 34, 1.72, 1.0, (0.50, 0.41, 0.60), 0.075, horns=True)
    s.fog(gauss(cx, 760, 900, 170), 0.38)
    # wydmy pożyczonego piasku
    y_d = 900 + 46 * ((XX - cx) / 620) ** 2 - 26 * np.exp(-((XX - 420) / 210) ** 2) - 34 * np.exp(-((XX - 1560) / 260) ** 2) + 16 * (fbm(220, 5) - 0.5)
    dune = np.clip((YY - y_d) / 3, 0, 1)
    t = fbm(90, 31, 20)
    s.over(dune, np.stack([0.20 + 0.13 * t, 0.085 + 0.05 * t, 0.10 + 0.06 * t], -1) * np.clip(1.25 - (YY - y_d) / 230, 0.25, 1.3)[..., None])
    s.light(np.exp(-((YY - y_d - 5) / 8) ** 2) * dune * 0.35, (0.8, 0.42, 0.42))
    s.light(dune * gauss(cx, 930, 380, 90) * 0.12, RED)
    # szkło
    v = np.clip(np.abs(YY - neck) / np.where(YY < neck, neck - top - 30, bot - 30 - neck), 0, 1)
    hw = 9 + 172 * np.sin(np.clip(v * 1.16, 0, 1) * math.pi / 2) ** 1.3 - 20 * np.clip((v - 0.86) / 0.14, 0, 1) ** 2
    ins = np.clip(hw - np.abs(XX - cx) + 0.5, 0, 1) * (YY > top + 26) * (YY < bot - 26)
    f = fbm(120, 41)
    s.over(blur(ins, 1.2) * 0.72, ramp(0.17 + 0.22 * f))
    u = (XX - cx) / np.maximum(hw, 1)
    gr = fbm(7, 81, octaves=2)
    lit = np.clip(0.54 - u * 0.42, 0.15, 1.1) * (0.8 + 0.5 * (gr - 0.5))
    sand_c = np.stack([0.66 * lit, 0.25 * lit, 0.24 * lit], -1)
    up = ins * np.clip((YY - (430 + 34 * (1 - np.abs(u)) - 12 * (f - 0.5))) / 3, 0, 1) * (YY < neck + 4)
    heap = ins * np.clip((YY - (742 + 0.62 * np.abs(XX - cx) + 10 * (f - 0.5))) / 3, 0, 1)
    s.over(np.clip(up + heap, 0, 1), sand_c)
    stream = np.exp(-((XX - cx) / 4.2) ** 2) * (YY > neck - 4) * (YY < 748)
    s.over(stream, (0.92, 0.42, 0.38))
    s.light(gauss(cx, 660, 40, 130) * ins * 0.7, (0.9, 0.3, 0.28))
    s.light(gauss(cx, 750, 110, 50) * ins * 0.5, (0.9, 0.3, 0.28))
    rim = np.exp(-((hw - np.abs(XX - cx)) / 2.6) ** 2) * (YY > top + 26) * (YY < bot - 26)
    s.over(rim * np.where(XX < cx, 0.62, 0.36), (0.66, 0.58, 0.72))
    s.over(np.exp(-((u + 0.66) / 0.06) ** 2) * ins * (np.abs(YY - neck) > 90) * 0.42, (0.76, 0.68, 0.82))
    # okucie
    for sx in (-1, 1):
        x = cx + sx * 212
        c = R(x - 13, top + 10, x + 13, bot - 10)
        for y in (top + 62, neck, bot - 62):
            c = np.maximum(c, E(x, y, 24, 20))
        s.shape(c, 0.12, 0.06, 1.0, (0.50, 0.42, 0.58), (-4, 0), 5, rough=2)
    for y, q in ((top, 1), (bot, -1)):
        pl = np.maximum(R(cx - 262, y - 22, cx + 262, y + 20), R(cx - 236, y + 20 * q - 14, cx + 236, y + 20 * q + 14))
        s.shape(pl, 0.13, 0.06, 1.0, (0.54, 0.45, 0.62), (0, -6), 6, rough=2.5)
        riv = mask(lambda d, k: [d.ellipse(((x - 6) * k, (y - 7) * k, (x + 6) * k, (y + 5) * k), fill=255) for x in range(cx - 236, cx + 237, 59)])
        s.over(riv * 0.7, ramp(np.full((H, W), 0.42)))
    # szpony na górnej płycie
    for sx in (-1, 1):
        s.claw(cx + sx * 184, top - 26, 1.35, -sx, 0.20)
        s.sleeve([(cx + sx * 420, 330), (cx + sx * 372, 196), (cx + sx * 196, 166)], 250, 130)
    # tragarze piasku: Potępieni z workami
    rng = np.random.default_rng(3)
    for x, h, side in ((330, 74, 1), (408, 82, 1), (494, 78, 1), (590, 90, 1), (1394, 86, -1), (1500, 78, -1), (1592, 84, -1)):
        y = float(y_d[600, x]) + 8
        m = mask(lambda d, k: person(d, k, x, y, h, rng, lean=0.14 * side))
        m = np.maximum(m, E(x - side * h * 0.10, y - h * 0.82, h * 0.24, h * 0.20))
        s.shape(m, 0.05, 0.03, 0.8, (0.62, 0.30, 0.34), (3 * side, -3), 3, rough=1)
    for x, y, h in ((716, 948, 30), (752, 962, 20), (1190, 950, 34), (1230, 964, 20), (270, 960, 26), (1672, 960, 26)):
        s.candle(x, y, h, 9, 0.5)
    s.fog(np.clip((YY - 960) / 120, 0, 1), 0.25)
    s.finish("bg-c.png", 33)


# --------------------------------------------------------------- rekwizyty z alfą

def crop(w, h, fn):
    return mask(fn, w, h)


def rgba(col, a, name, halo=False):
    out = np.dstack([np.clip(col, 0, 1), np.clip(a, 0, 1)])
    save(out, name)
    if halo:
        big = np.pad(np.clip(a, 0, 1), HALO)
        g = np.clip(blur(big, 15) * 1.5, 0, 1) ** 1.3
        c = np.ones(big.shape + (3,), np.float32) * np.array((0.80, 0.66, 0.76))
        save(np.dstack([c, g]), name.replace(".png", "-halo.png"))


def rmp(v):
    return ramp(v)


def lit_edges(col, m, w, amt, light=(0.62, 0.53, 0.68), d=(-3, -4)):
    e = np.clip(m - ndimage.shift(blur(m, w * 0.6), (-d[1], -d[0]), order=1), 0, 1) * m
    dk = np.clip(m - ndimage.shift(blur(m, w * 0.6), (d[1], d[0]), order=1), 0, 1) * m
    col = col * (1 - 0.7 * dk[..., None])
    e = np.clip(e * amt, 0, 0.9)[..., None]
    return col * (1 - e) + np.array(light, np.float32) * e


def paper(w, h, seed, amp=7):
    """Papier druku: ciepły, z plamami, postrzępiony brzeg (barwy jak undevil_work_order)."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    n1, n2 = fbm(26, seed, w=w, h=h), fbm(26, seed + 5, w=w, h=h)
    d = np.minimum(np.minimum(x + (n1 - .5) * amp * 2, w - x + (n1 - .5) * amp * 2), np.minimum(y + (n2 - .5) * amp * 2, h - y + (n2 - .5) * amp * 2))
    a = np.clip((d - amp) / 1.6, 0, 1)
    v = 0.80 + 0.20 * (fbm(170, seed + 9, w=w, h=h) - .5) + 0.05 * (fbm(4, seed + 11, 3, w=w, h=h, octaves=2) - .5)
    v *= 0.76 + 0.24 * np.clip((d - amp) / 46, 0, 1)
    return np.stack([v * 0.90, v * 0.79, v * 0.80], -1), a


def weight_px(w=260, h=300):
    m = crop(w, h, lambda d, k: poly(d, k, smooth([(66, 104), (194, 104), (226, 142), (246, 270), (232, 292), (28, 292), (14, 270), (34, 142)], 8)))
    ring = crop(w, h, lambda d, k: (d.ellipse((86 * k, 6 * k, 174 * k, 96 * k), fill=255), d.ellipse((108 * k, 28 * k, 152 * k, 74 * k), fill=0)))
    neck = crop(w, h, lambda d, k: poly(d, k, [(96, 82), (164, 82), (178, 108), (82, 108)]))
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = fbm(22, 6, w=w, h=h)
    body = np.maximum(m, neck)
    col = ramp(0.24 + 0.16 * (t - .5) * 2 + 0.16 * np.exp(-((x - 84) / 52) ** 2) - 0.10 * np.clip((x - 150) / 100, 0, 1))
    rust = np.clip(fbm(30, 9, w=w, h=h) - 0.56, 0, 1)[..., None] * 3
    col = col * (1 - rust) + np.array((0.30, 0.09, 0.09)) * rust
    col = lit_edges(col, body, 6, 1.5)
    rc = lit_edges(ramp(0.18 + 0.12 * (t - .5)), ring, 5, 1.6)
    a = np.maximum(ring, body)
    col = np.where((body > ring)[..., None], col, rc)
    pl = crop(w, h, lambda d, k: d.rectangle((44 * k, 156 * k, 216 * k, 262 * k), fill=255))  # wnęka na liczbę
    col = col * (1 - pl[..., None]) + np.array((0.055, 0.047, 0.066)) * pl[..., None] * (0.8 + 0.5 * t[..., None])
    e = np.clip(pl - ndimage.shift(pl, (-3, -3), order=1), 0, 1)[..., None]
    col = col * (1 - e) + np.array((0.36, 0.30, 0.42)) * e
    return col, a


def sprites():
    c, a = paper(820, 980, 51)
    rgba(c, a, "form.png")
    c, a = weight_px()
    rgba(c, a, "weight.png", True)
    # łańcuch: ogniwo na wprost + ogniwo bokiem, okres 48 px
    w, h = 24, 240
    ch = np.zeros((h, w), np.float32)
    front = crop(w, h, lambda d, k: [(d.rounded_rectangle((4 * k, (y + 2) * k, 20 * k, (y + 30) * k), 8 * k, outline=255, width=5 * k)) for y in range(-48, 241, 48)])
    side = crop(w, h, lambda d, k: [(d.rounded_rectangle((9 * k, (y + 24) * k, 15 * k, (y + 56) * k), 3 * k, fill=255)) for y in range(-48, 241, 48)])
    ch = np.maximum(front, side)
    col = lit_edges(np.where((side > 0.5)[..., None], ramp(np.full((h, w), 0.20)), ramp(np.full((h, w), 0.32))), ch, 2, 1.3, d=(-2, -1))
    rgba(col, ch, "chain.png")
    # podpis krwią
    w, h = 420, 130
    pts = [(14, 84), (40, 26), (62, 30), (48, 92), (70, 100), (98, 56), (112, 60), (104, 92), (130, 90), (152, 52), (166, 58), (158, 94),
           (186, 88), (206, 20), (222, 24), (206, 98), (238, 86), (262, 60), (270, 90), (300, 78), (340, 58), (404, 40)]
    m = crop(w, h, lambda d, k: (taper(d, k, smooth(pts, 30, closed=False), 9, 4),
                                 [taper(d, k, [(x, y), (x + 1, y + 10), (x, y + l)], 5, 4) for x, y, l in ((48, 92, 30), (206, 96, 26), (270, 90, 20))]))
    m = np.clip(m * (0.72 + 0.5 * fbm(5, 12, w=w, h=h, octaves=2)), 0, 1)
    rgba(np.ones((h, w, 3)) * np.array((0.55, 0.03, 0.06)), m, "sign.png")
    # przycisk a: weksel na gwoździu
    w, h = 220, 260
    p, pa = paper(180, 212, 71, 4)
    col, al = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)
    al[36:248, 20:200], col[36:248, 20:200] = pa, p
    curl = crop(w, h, lambda d, k: poly(d, k, [(200, 206), (200, 252), (156, 252)]))
    al *= 1 - curl
    fold = crop(w, h, lambda d, k: poly(d, k, [(200, 206), (156, 248), (164, 212)]))
    col = col * (1 - fold[..., None]) + np.array((0.42, 0.33, 0.36)) * fold[..., None]
    al = np.maximum(al, fold)
    nail = crop(w, h, lambda d, k: d.ellipse((97 * k, 40 * k, 123 * k, 66 * k), fill=255))
    nc = lit_edges(ramp(np.full((h, w), 0.24)), nail, 4, 1.6)
    col = np.where((nail > 0.5)[..., None], nc, col)
    rgba(col, np.maximum(al, nail), "btn-a.png", True)
    # przycisk b: żelazna skrzynka na wnioski z wystającym drukiem
    w, h = 240, 260
    p, pa = paper(150, 130, 72, 4)
    col, al = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)
    al[4:134, 45:195], col[4:134, 45:195] = pa, p
    ln = crop(w, h, lambda d, k: [d.rectangle((64 * k, y * k, (176 - (y % 3) * 14) * k, (y + 4) * k), fill=255) for y in (24, 38, 52)])
    col = col * (1 - 0.6 * ln[..., None])
    box = crop(w, h, lambda d, k: poly(d, k, [(18, 78), (222, 78), (214, 252), (26, 252)]))
    t = fbm(24, 13, w=w, h=h)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    bc = ramp(0.25 + 0.14 * (t - .5) * 2 - 0.10 * (x / w - .4))
    rust = np.clip(fbm(30, 19, w=w, h=h) - 0.57, 0, 1)[..., None] * 3
    bc = lit_edges(bc * (1 - rust) + np.array((0.30, 0.09, 0.09)) * rust, box, 6, 1.6)
    lip = crop(w, h, lambda d, k: d.rectangle((10 * k, 72 * k, 230 * k, 98 * k), fill=255))
    bc = np.where((lip > 0.5)[..., None], lit_edges(ramp(0.30 + 0.1 * (t - .5)), lip, 5, 1.6), bc)
    plq = crop(w, h, lambda d, k: d.rectangle((44 * k, 122 * k, 196 * k, 214 * k), fill=255))
    bc = bc * (1 - plq[..., None]) + np.array((0.055, 0.047, 0.066)) * plq[..., None]
    bm = np.maximum(box, lip)
    # druk chowa się w skrzynce
    col = np.where((bm > 0.5)[..., None], bc, col * np.clip(1.15 - np.clip((y - 40) / 60, 0, 1), 0.45, 1)[..., None])
    rgba(col, np.maximum(bm, al), "btn-b.png", True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    todo = sys.argv[1:] or ["a", "b", "c", "sprites"]
    for q in todo:
        {"a": bg_a, "b": bg_b, "c": bg_c, "sprites": sprites}[q]()
