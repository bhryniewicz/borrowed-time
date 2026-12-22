#!/usr/bin/env python3
"""Ekran „Godzina na kredyt” – DZIAŁ KADR (Grafik, 22.12.2026). ROBOCZE (status `placeholder`), proceduralnie; docelowo
ilustracja autora / ComfyUI o tych samych id.

Konwencja ilustracji postaci (char_screen_*): ciasny, ciemny fiolet, wielka sylwetka w kapturze na jasnej mgle, strzępione
brzegi, czerwone płomienie, płaskie plamy farby (filtr Kuwahary) i mgła u dołu.
Wyjście:
  assets/sprites/v3/credit_hour/credit-hour-bg.png  1920×1080 – urzędnik działu kadr przy biurku (postać w lewej
                                                    połowie, prawa strona spokojna – leży na niej druk),
  assets/sprites/v3/credit_hour/credit-hour-offer.png + -halo.png – weksel na gwoździu (przycisk oferty w Piwnicy)
                                                    i poświata najechania (HALO px z każdej strony); credit-hour-nail.png – sam gwóźdź,
  assets/sprites/v3/credit_hour/credit-hour-quill.png – pióro, którym podpisuje się wniosek,
  assets/ui/form/form_credit.png  880×892 – druk wniosku 60-H: papier i pasek jak druki Ocalonego (gen_work_form.Form),
                                                    pasek warunków, pole podpisu i przerywane pole pieczątki.
Teksty rysuje gra (UI, tokeny `Pal`).
Użycie: python3 art/v3/gen_credit_hour.py [bg form sprites]
"""
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_circle_arts import poly, smooth  # noqa: E402 – rysunek kształtów (czyste funkcje)

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/v3/credit_hour"
W, H = 1920, 1080
HALO = 40
RAMP_X = [0.0, 0.14, 0.32, 0.55, 0.78, 1.0]
RAMP = np.array([(9, 8, 12), (21, 18, 26), (41, 33, 51), (70, 56, 84), (108, 90, 124), (160, 140, 172)], float) / 255.0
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


def rgb(r, g, b):
    return np.array((r, g, b), np.float32) / 255.0


def gauss(cx, cy, rx, ry=None):
    return np.exp(-(((XX - cx) / rx) ** 2 + ((YY - cy) / (ry or rx)) ** 2))


def save(img, name):
    a = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(OUT / name, optimize=True)
    print(name, a.shape[1::-1])


# --------------------------------------------------------------- ilustracja: urzędnik działu kadr

INK, DARK, CLOTH, LIT = rgb(20, 17, 24), rgb(28, 23, 33), rgb(37, 31, 44), rgb(58, 48, 66)
MIST, GLOW = rgb(72, 60, 82), rgb(112, 94, 122)
PAPER, FLAME, HOT = rgb(142, 116, 130), rgb(178, 30, 38), rgb(236, 74, 62)


class Canvas:
    """Płótno: płaskie, strzępione plamy jak na ilustracjach postaci; kolory wprost (sRGB)."""

    def __init__(self, seed):
        self.seed = seed
        f = fbm(340, seed, 260)[..., None]
        self.c = INK * (1 - f) + CLOTH * f

    def n(self, sx, sy=None):
        self.seed += 7
        return fbm(sx, self.seed, sy)

    def rough(self, m, amp):
        """Brzeg jak z farby: duże falowanie i drobne strzępki."""
        a, b = (self.n(34) - 0.5) * amp * 2.6, (self.n(34) - 0.5) * amp * 2.6
        a, b = a + (self.n(9) - 0.5) * amp * 1.7, b + (self.n(9) - 0.5) * amp * 1.7
        return cv2.remap(m.astype(np.float32), XX + a, YY + b, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)

    def over(self, m, col):
        m = np.clip(m, 0, 1)[..., None]
        self.c = self.c * (1 - m) + np.asarray(col, np.float32) * m

    def blob(self, m, lo, hi, amp=7, sx=60, sy=120, alpha=1.0, rim=0.0, rim_col=MIST, rim_dir=(0, -9)):
        """Sylwetka z fakturą `lo`→`hi`; `rim` – rwane światło na krawędzi od strony `rim_dir`."""
        m = self.rough(m, amp) if amp else m
        t = np.clip((self.n(sx, sy) - 0.32) * 2.2, 0, 1)[..., None]
        self.over(m * alpha, lo * (1 - t) + hi * t)
        if rim:
            e = np.clip(m - ndimage.shift(blur(m, 4), (-rim_dir[1], -rim_dir[0]), order=1), 0, 1) * m
            self.over(e * rim * np.clip((self.n(60) - 0.34) * 3, 0.1, 1), rim_col)
        return m

    def folds(self, items, inside, col, soft, amt):
        self.over(blur(self.rough(strokes(items), 6), soft) * inside * amt, col)

    def glow(self, m, col, amt=1.0):
        a = np.clip(m * amt, 0, 0.97)[..., None] * np.asarray(col, np.float32)
        self.c = 1 - (1 - np.clip(self.c, 0, 1)) * (1 - a)

    def fog(self, m, col, sx=300, sy=130, amt=1.0):
        f = np.clip((self.n(sx, sy) - 0.36) * 3.0, 0, 1)
        self.over(np.clip(m * f * amt, 0, 0.92), col)

    def fire(self, x, y, h, w):
        """Płomień jak w ilustracjach postaci: rozmyta czerwona smuga z jaśniejszym rdzeniem."""
        self.glow(gauss(x, y - h * 0.4, w * 4.2, h * 1.5), FLAME, 0.34)
        f = S([(x - w, y), (x - w * 0.8, y - h * 0.4), (x - w * 0.1, y - h), (x + w * 0.5, y - h * 0.55), (x + w, y)], 8)
        self.over(blur(self.rough(f, 6), 5) * 0.9, FLAME)
        c = S([(x - w * 0.4, y - 2), (x, y - h * 0.5), (x + w * 0.4, y - 2)], 8)
        self.over(blur(self.rough(c, 3), 3), HOT)

    def sheet(self, x, y, w, h, deg, tone=1.0, lines=3):
        """Kartka w locie."""
        a = math.radians(deg)
        q = lambda u, v: (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
        m = P([q(-w, -h), q(w, -h * 0.8), q(w * 0.9, h), q(-w * 0.95, h * 0.85)])
        self.blob(m, PAPER * 0.62 * tone, PAPER * tone, 4, 40, 40)
        ln = [([q(-w * 0.7, h * v), q(0, h * v), q(w * (0.7 - 0.2 * (i % 2)), h * v)], 3, 3)
              for i, v in enumerate(np.linspace(-0.5, 0.5, lines))]
        self.over(strokes(ln) * 0.55, DARK)


def cabinets(cv, vx, vy, z, lo, hi, gap, seed):
    """Para wysokich szaf z szufladami po obu stronach alei (z – bliskość); część szuflad wysunięta."""
    rng = np.random.default_rng(seed)
    for side in (-1, 1):
        xi, xo = vx + side * 560 * z, vx + side * 890 * z
        y0, y1 = vy - 640 * z, vy + 560 * z
        lean = side * 26 * z
        cv.blob(P([(xi + lean, y0), (xo + lean, y0 - 30 * z), (xo, y1), (xi, y1)]), lo, lo * 1.12, 6 * z + 2)
        rows = 8
        for r in range(rows):
            for c in range(2):
                a, b = (c + 0.10) / 2, (c + 0.90) / 2
                f0, f1 = (r + 0.12) / rows, (r + 0.88) / rows
                k = lambda u, f: (xi + (xo - xi) * u + lean * (1 - f), y0 + (y1 - y0) * f)
                pull = rng.random() < 0.16
                m = P([k(a, f0), k(b, f0), k(b, f1), k(a, f1)])
                tone = 1.22 if pull else rng.uniform(0.88, 1.08)
                cv.blob(m, hi * tone * 0.86, hi * tone, 4 * z + 1, 50, 30, 0.9)
                cx, cy = k((a + b) / 2, f0 + (f1 - f0) * 0.40)
                cv.over(blur(R(cx - 26 * z, cy - 11 * z, cx + 26 * z, cy + 9 * z), 1.5) * 0.7, hi * 1.55)
                cv.over(blur(strokes([([(cx - 24 * z, cy + 32 * z), (cx, cy + 41 * z), (cx + 24 * z, cy + 32 * z)],
                                       8 * z, 8 * z)]), 1.2) * 0.8, gap)
                if pull:  # z wysuniętej szuflady wystają akta
                    px, py = k((a + b) / 2, f0)
                    for j in range(5):
                        u = (j - 2) * 24 * z
                        cv.blob(P([(px + u - 16 * z, py + 6), (px + u - 12 * z, py - (30 + 9 * (j % 3)) * z),
                                   (px + u + 16 * z, py - (26 + 8 * (j % 2)) * z), (px + u + 14 * z, py + 6)]),
                                PAPER * 0.45, PAPER * 0.75, 3)


def robe(cv, x, y):
    """Urzędnik: czubek kaptura w (x, y); szeroka szata, strzępiona peleryna, twarz w cieniu, bez rysów."""
    Q = lambda pts: [(x + u, y + v) for u, v in pts]
    body = S(Q([(-60, 210), (-190, 300), (-300, 400), (-372, 560), (-420, 900), (440, 900), (384, 560), (300, 392),
                (196, 296), (74, 210)]), 12)
    b = cv.blob(body, DARK * 0.94, CLOTH * 0.98, 13, 50, 260, rim=0.75)
    cv.folds([(Q([(u * 0.42, 300 + abs(u) * 0.3), (u * 0.8, 480), (u * 1.05, 900)]), 5, 40) for u in (-330, -226, -120, 30, 128, 238, 342)],
             b, INK, 9, 0.85)
    cv.folds([(Q([(u * 0.42, 310 + abs(u) * 0.3), (u * 0.8, 490), (u * 1.05, 900)]), 4, 26) for u in (-282, -172, -60, 78, 184, 292)],
             b, LIT, 9, 0.42)
    # peleryna w strzępach
    rng = np.random.default_rng(5)
    hem = []
    for i in range(27):
        u = 292 - i * 584 / 26
        base = 418 - 86 * (abs(u) / 292) ** 1.7
        hem.append((u, base + (rng.uniform(26, 62) if i % 2 else rng.uniform(-14, 10))))
    cape = P(Q([(-66, 176), (-150, 236), (-262, 304), (-296, 340)] + hem[::-1] + [(296, 332), (258, 296), (152, 232), (70, 176)]))
    cv.over(blur(ndimage.shift(cape, (16, 0), order=1), 10) * 0.7, INK)
    c = cv.blob(cape, DARK * 1.04, CLOTH * 1.12, 10, 60, 90, rim=1.0, rim_col=GLOW * 0.86)
    cv.folds([(Q([(18, 226), (u * 0.55, 262), (u, 372)]), 6, 26) for u in (-232, -146, -58, 66, 158, 238)], c, INK, 7, 0.8)
    cv.folds([(Q([(10, 228), (u * 0.55, 256), (u, 356)]), 4, 16) for u in (-190, -100, 112, 200)], c, LIT, 6, 0.5)
    # kaptur, lekko pochylony w stronę klienta
    hood = S(Q([(14, -6), (-44, 12), (-92, 74), (-116, 150), (-112, 214), (-74, 262), (6, 288), (86, 262), (124, 206),
                (122, 138), (98, 62), (62, 10)]), 12)
    cv.over(blur(ndimage.shift(hood, (14, 0), order=1), 9) * 0.6, INK)
    h = cv.blob(hood, DARK * 1.06, CLOTH * 1.18, 8, 40, 110, rim=1.1, rim_col=GLOW * 0.92)
    cv.folds([(Q([(36, 8), (92, 84), (98, 210)]), 10, 26), (Q([(-10, 6), (-74, 90), (-92, 190)]), 6, 14)], h, LIT, 8, 0.55)
    cv.over(blur(cv.rough(S(Q([(-24, 62), (-70, 100), (-92, 168), (-72, 232), (-22, 272), (30, 240), (54, 176), (34, 104)]), 12), 9), 7), rgb(13, 10, 16))
    cv.over(blur(strokes([(Q([(38, 96), (66, 172), (44, 244)]), 9, 5)]), 4) * 0.6, LIT * 1.2)


def hand(cv, x, y, k, lo, hi, rim=GLOW * 0.8):
    """Koścista dłoń oparta na papierach: nadgarstek w (x, y), palce w dół; `k` ±1 – kciuk po prawej / lewej."""
    it = [([(x - 6, y - 60), (x, y - 20), (x, y + 6)], 56, 66)]
    for u, ln in ((-44, 74), (-15, 96), (17, 96), (46, 78)):
        it += [([(x + u * 0.6, y), (x + u * 1.25, y + ln * 0.45), (x + u * 1.5, y + ln)], 24, 10)]
    it += [([(x + k * 24, y - 16), (x + k * 74, y + 8), (x + k * 92, y + 46)], 22, 9)]
    m = strokes(it)
    cv.over(blur(ndimage.shift(m, (10, 5), order=1), 7) * 0.8, INK)
    cv.blob(m, lo, hi, 3, 20, 40, rim=1.0, rim_col=rim, rim_dir=(-3, -4))


def bg():
    cv = Canvas(410)
    vx, vy = 520, 400
    # jasna mgła za urzędnikiem, aleja szaf niknie w głębi
    cv.over(gauss(vx, 330, 520, 420) * 0.9, MIST * 0.9)
    cabinets(cv, vx, vy, 0.40, rgb(56, 47, 64), rgb(66, 55, 75), rgb(44, 37, 51), 3)
    cv.fog(gauss(vx, 330, 460, 330), GLOW, 260, 150, 1.0)
    cabinets(cv, vx, vy, 0.62, rgb(41, 34, 48), rgb(51, 43, 59), rgb(30, 25, 36), 6)
    cv.fog(gauss(vx, 380, 560, 300), MIST * 1.1, 300, 120, 0.9)
    cabinets(cv, vx, vy, 1.0, rgb(27, 22, 32), rgb(36, 30, 42), rgb(19, 16, 23), 12)
    cv.over(blur(R(1300, -40, W + 60, H + 60), 60) * 0.92, DARK)  # spokój pod drukiem
    cv.fog(np.clip((XX - 1100) / 300, 0, 1), CLOTH * 1.15, 420, 200, 0.7)
    cv.glow(gauss(vx + 10, 250, 250, 210) * (0.4 + 0.9 * cv.n(140)), GLOW, 0.52)  # aureola za kapturem
    for a in ((96, 470, 128, 24), (150, 474, 80, 17), (948, 398, 124, 24), (1000, 404, 74, 15)):
        cv.fire(*a)
    robe(cv, vx, 126)
    # podniesiona ręka z pieczątką – ciemna sylwetka na jasnej mgle
    slv = P([(650, 520), (690, 452), (742, 398), (820, 392), (862, 440), (852, 520), (800, 620), (742, 760), (640, 760)])
    cv.over(blur(ndimage.shift(slv, (0, -14), order=1), 12) * 0.7, INK)
    s = cv.blob(slv, DARK, CLOTH * 1.08, 13, 40, 120, rim=1.0, rim_col=GLOW * 0.9)
    cv.folds([([(790, 420), (776, 520), (690, 700)], 10, 44), ([(748, 430), (720, 520), (664, 640)], 8, 28)], s, INK, 7, 0.9)
    cv.folds([([(834, 440), (812, 530), (740, 700)], 6, 22)], s, LIT, 7, 0.7)
    fore = strokes([([(806, 420), (806, 380), (802, 330)], 66, 54)])
    cv.blob(fore, rgb(40, 33, 46), rgb(62, 52, 68), 4, 20, 40, rim=1.0, rim_col=GLOW, rim_dir=(-4, -2))
    knob = np.maximum(S([(740, 176), (786, 150), (832, 176), (830, 214), (800, 236), (772, 236), (742, 214)], 10), R(764, 220, 808, 330))
    cv.blob(knob, rgb(52, 26, 34), rgb(82, 44, 54), 4, 30, 60, rim=1.3, rim_col=rgb(150, 118, 134), rim_dir=(-4, -5))
    cv.over(blur(cv.rough(R(692, 376, 882, 390), 3), 2), FLAME * 0.8)
    cv.blob(P([(700, 326), (874, 326), (888, 378), (686, 378)]), rgb(34, 24, 32), rgb(58, 42, 52), 4, 40, 40, rim=1.3, rim_col=rgb(150, 118, 134), rim_dir=(-3, -6))
    cv.glow(gauss(787, 400, 130, 60), FLAME, 0.30)
    fingers = strokes([([(738, 252 + i * 25), (784, 240 + i * 25), (836, 256 + i * 25)], 27, 21) for i in range(3)])
    cv.over(blur(fingers, 6) * 0.7, INK)
    for i in range(3):
        cv.blob(strokes([([(738, 252 + i * 25), (784, 240 + i * 25), (836, 256 + i * 25)], 23, 17)]), rgb(60, 50, 66), rgb(98, 82, 104), 3,
                18, 26, rim=1.0, rim_col=rgb(150, 126, 156), rim_dir=(-2, -4))
    # biurko: masa akt i blat we mgle
    desk = P([(-60, 806), (1120, 800), (1190, H + 40), (-60, H + 40)])
    cv.over(blur(ndimage.shift(desk, (-20, 0), order=1), 14) * 0.75, INK)
    cv.blob(desk, rgb(34, 27, 37), rgb(48, 39, 51), 5, 300, 12, rim=1.0, rim_col=GLOW * 0.75)
    cv.over(blur(P([(-60, 872), (1140, 866), (1190, H + 40), (-60, H + 40)]), 5) * 0.8, DARK)
    rng = np.random.default_rng(11)
    for x, n, wd in ((92, 34, 190), (258, 17, 150), (944, 25, 178)):
        y = 846.0
        for i in range(n):
            dx, hw = rng.uniform(-12, 12), wd / 2 + rng.uniform(-10, 10)
            q = P([(x + dx - hw, y - 11 + rng.uniform(-2, 2)), (x + dx + hw, y - 11 + rng.uniform(-3, 3)), (x + dx + hw, y), (x + dx - hw, y)])
            t = (rng.uniform(0.50, 0.72) + 0.10 * i / n) * (0.42 if i % 3 == 1 else 1)
            cv.blob(q, PAPER * t * 0.85, PAPER * t, 1.5, 60, 12)
            if i % 8 == 5:
                cv.over(cv.rough(q, 2) * 0.9, rgb(116, 26, 34))
            y -= 10.6
        cv.fog(gauss(x, 846, wd, 90), DARK, 120, 60, 0.6)
    # wniosek na blacie, dłoń przytrzymuje kartkę
    cv.blob(P([(366, 820), (724, 814), (764, 902), (330, 910)]), PAPER * 0.86, PAPER * 1.22, 4, 90, 30)
    cv.glow(gauss(560, 850, 230, 60), GLOW, 0.3)
    cv.over(strokes([([(424, y), (540, y - 3), (654 - (i % 2) * 60, y - 4)], 4, 4) for i, y in enumerate((840, 854, 868))]) * 0.6, DARK)
    slv = P([(196, 640), (330, 560), (430, 640), (482, 752), (468, 806), (384, 812), (300, 770), (214, 740)])
    s = cv.blob(slv, DARK, CLOTH * 1.05, 13, 40, 120, rim=0.9, rim_col=MIST)
    cv.folds([([(330, 610), (380, 700), (410, 806)], 8, 34)], s, INK, 8, 0.8)
    cv.folds([([(390, 640), (430, 720), (452, 800)], 5, 20)], s, LIT, 7, 0.6)
    hand(cv, 452, 790, 1, rgb(50, 41, 56), rgb(84, 70, 90))
    for a in ((286, 206, 50, 34, -24, 0.95), (196, 356, 36, 26, 18, 0.85), (684, 96, 44, 30, 26, 0.95), (1010, 560, 44, 32, 14, 0.8),
              (380, 66, 30, 20, 12, 0.7)):
        cv.sheet(*a)
    cv.fire(318, 838, 60, 13)
    cv.fire(826, 846, 74, 15)
    cv.fog(np.clip((YY - 850) / 190, 0, 1) ** 0.8, MIST * 0.86, 420, 120, 1.0)
    cv.fog(gauss(0, 900, 500, 240) + gauss(1000, 960, 460, 170), MIST, 260, 110, 0.7)
    v = np.clip(1.10 - 0.50 * (((XX - 620) / 1300) ** 2 + ((YY - 480) / 760) ** 2), 0.45, 1)[..., None]
    img = INK * 0.92 * (1 - v) + cv.c * v
    save(farba(img, 31), "credit-hour-bg.png")


def _box(a, r):
    return cv2.blur(a, (2 * r + 1, 2 * r + 1), borderType=cv2.BORDER_REPLICATE)


def farba(c, seed):
    """Płaskie plamy farby ze strzępioną krawędzią (Kuwahara w 2 skalach), pociągnięcia i lekkie zmiękczenie."""
    out = np.clip(c, 0, 1).astype(np.float32)
    a, b = (fbm(8, seed) - 0.5) * 9, (fbm(8, seed + 1) - 0.5) * 9
    out = cv2.remap(out, XX + a, YY + b, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    for r in (4, 2):
        mean = _box(out, r)
        var = (_box(out ** 2, r) - mean ** 2).sum(-1)
        acc, ws = np.zeros_like(out), np.zeros((H, W, 1), np.float32)
        for dy in (-r, r):
            for dx in (-r, r):
                sh = np.float32([[1, 0, dx], [0, 1, dy]])
                m = cv2.warpAffine(mean, sh, (W, H), borderMode=cv2.BORDER_REPLICATE)
                q = cv2.warpAffine(var, sh, (W, H), borderMode=cv2.BORDER_REPLICATE)
                w = (1.0 / (1.0 + np.clip(q, 0, None) * 9000) ** 4 + 1e-9)[..., None]
                acc, ws = acc + m * w, ws + w
        out = acc / ws
    st = np.where(fbm(260, seed + 6) > 0.5, fbm(7, seed + 5, 30, octaves=2), fbm(26, seed + 7, 7, octaves=2)) - 0.5
    out = out * (1 + 0.07 * st[..., None])
    return cv2.GaussianBlur(out, (0, 0), 1.4)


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


def sprites():
    # weksel na gwoździu – przycisk oferty (teksty i pasek czasu rysuje gra)
    w, h = 220, 260
    p, pa = paper(180, 212, 71, 4)
    col, al = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)
    al[36:248, 20:200], col[36:248, 20:200] = pa, p
    curl = crop(w, h, lambda d, k: poly(d, k, [(200, 206), (200, 252), (156, 252)]))
    al *= 1 - curl
    fold = crop(w, h, lambda d, k: poly(d, k, [(200, 206), (156, 248), (164, 212)]))
    col = col * (1 - fold[..., None]) + np.array((0.42, 0.33, 0.36)) * fold[..., None]
    al = np.maximum(al, fold)
    # dziurka po gwoździu; sam gwóźdź osobno – kartka z niego spada
    hole = crop(w, h, lambda d, k: d.ellipse((104 * k, 48 * k, 116 * k, 60 * k), fill=255))
    al = al * (1 - hole)
    rgba(col, al, "credit-hour-offer.png", True)
    nail = crop(36, 36, lambda d, k: d.ellipse((5 * k, 5 * k, 31 * k, 31 * k), fill=255))
    rgba(lit_edges(ramp(np.full((36, 36), 0.24)), nail, 4, 1.6), nail, "credit-hour-nail.png")
    # pióro: dutka z grotem w (6, h − 6), chorągiewka w prawo-górę
    w, h = 150, 190
    c = lambda t: (8 + 128 * t ** 0.82, h - 8 - (h - 22) * t ** 1.06)
    vane = [c(t) for t in np.linspace(0.30, 1, 14)]
    up = [(x - 26 * math.sin(math.pi * min(1, i / 11 + 0.08)) ** 0.7, y - 6) for i, (x, y) in enumerate(vane)]
    dn = [(x + 20 * math.sin(math.pi * min(1, i / 12 + 0.06)) ** 0.7, y + 12) for i, (x, y) in enumerate(vane)]
    fm = crop(w, h, lambda d, k: poly(d, k, up + dn[::-1]))
    shaft = crop(w, h, lambda d, k: taper(d, k, [c(t) for t in np.linspace(0, 1, 12)], 6, 3))
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    barb = 0.5 + 0.5 * np.sin((x * 0.9 + y * 1.5) * 0.62 + 5 * fbm(30, 3, w=w, h=h))
    fc = lit_edges(ramp(0.13 + 0.10 * barb + 0.14 * fbm(20, 9, w=w, h=h)), fm, 3, 1.3)
    cut = np.clip((fbm(7, 21, w=w, h=h) - 0.30) * 9, 0, 1)  # postrzępione promienie
    fm = fm * np.maximum(cut, blur(fm, 7) > 0.86)
    col = np.where((shaft > 0.4)[..., None], ramp(np.full((h, w), 0.92)) * np.array((1.08, 0.94, 0.90)), fc)
    rgba(col, np.maximum(fm, shaft), "credit-hour-quill.png")


# --------------------------------------------------------------- druk wniosku

FORM_W, FORM_H = 880, 892
FIELDS = (152, 190)  # linijki: pracownik, powód
BAND = (282, 308)  # pasek WARUNEK
FOOT = 636  # kreska nad podpisem i pieczątką
SIGN = (60, 690, 508, 850)  # pole podpisu (linia 34 px nad dołem)
SEAL = (558, 690, 858, 850)  # przerywane pole pieczątki (300×160)


def form():
    import gen_work_form as wf

    class Request(wf.Form):
        """Papier, pasek firmy i kreski tytułu z gen_work_form; bez linijek co 28 px – układ druku dorysowany niżej."""

        FIELD = (SEAL[2] - SEAL[0], SEAL[3] - SEAL[1])

        def __init__(self):
            super().__init__(FORM_W, 173, True)
            self.HT, self.HB, self.HM = 114, FORM_H - FOOT, 5000

        def _dashes(self, d, *_a):  # pole pieczątki rysuje form()
            pass

    img = Request().paper(FORM_H)
    ink = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ink)
    x0, x1 = wf.XM + 6, FORM_W - 22
    for y in FIELDS:
        d.line([(x0, y), (x1, y)], fill=wf.RULE + (200,), width=1)
    d.rectangle([x0, BAND[0], x1, BAND[1]], fill=wf.PRINT + (235,))
    d.rectangle([x0, BAND[1] + 3, x1, BAND[1] + 4], fill=wf.PRINT + (200,))
    d.rectangle([SIGN[0], SIGN[3] - 34, SIGN[2], SIGN[3] - 33], fill=wf.PRINT + (225,))
    wf.Form._dashes(d, *SEAL)
    a = np.asarray(ink.getchannel("A")).astype(float)
    ink.putalpha(Image.fromarray((a * (0.72 + 0.4 * wf.pw.pnoise(FORM_H, FORM_W, 0.8, 44))).clip(0, 255).astype(np.uint8)))
    img.alpha_composite(ink)
    img.save(ROOT / "assets/ui/form/form_credit.png", optimize=True)
    print("form_credit.png", img.size)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for q in sys.argv[1:] or ["bg", "form", "sprites"]:
        {"bg": bg, "form": form, "sprites": sprites}[q]()
