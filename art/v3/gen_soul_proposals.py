"""Propozycje ikony Dusz (autor 22.12.2026) – 4 duchy rysowane krzywymi w układzie 64×64, liczone w dowolnej siatce
(licznik 48 komórek, bęben 64). Warstwy od tyłu do przodu: kształt → wypukłość + fałdy → światło z góry-lewej → rampa
tokenów palety; cień warstwy wyższej na niższej; obrys `void`, alfa 0/255.
Użycie (z katalogu repo): python3 art/v3/gen_soul_proposals.py <katalog> [wysokość w komórkach, domyślnie 64]"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from gen_resource_icons import TOK, VOID, rgb
from gen_resource_icons_v3 import BAYER, H, LIGHT, cells, compose, relief

U = 64.0
RAMP = {  # materiał: (tony od cienia do światła, progi)
    "green": (("wall-seam", "panel", "grace-dark", "grace"), (0.16, 0.36, 0.76)),
    "pale": (("panel", "grace-dark", "grace", "bone-shade"), (0.22, 0.52, 1.1)),
    "dark": (("void-2", "wall-seam", "panel", "grace-dark"), (0.18, 0.40, 0.72)),
    "flame": (("grace-dark", "grace"), (0.42,)),
    "ember": (("grace", "bone-shade", "bone"), (0.30, 0.72)),
    "bone": (("scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"), (0.18, 0.36, 0.56, 0.80)),
}


def curve(pts: list) -> list:
    """Zamknięta krzywa Catmulla-Roma; punkt z trzecim elementem = ostry róg."""
    n, out = len(pts), []
    p = [np.array(q[:2], float) for q in pts]
    for i in range(n):
        a, b = p[i], p[(i + 1) % n]
        ta = (b - a) if len(pts[i]) > 2 else (b - p[i - 1]) / 2
        tb = (b - a) if len(pts[(i + 1) % n]) > 2 else (p[(i + 2) % n] - a) / 2
        for t in np.linspace(0, 1, 14, endpoint=False):
            out.append(tuple(a * (2 * t ** 3 - 3 * t ** 2 + 1) + ta * (t ** 3 - 2 * t ** 2 + t)
                             + b * (3 * t ** 2 - 2 * t ** 3) + tb * (t ** 3 - t ** 2)))
    return out


class Pic:
    def __init__(self, n: int) -> None:
        self.n, self.k = n, n / U
        self.c = np.zeros((n, n, 3))
        self.al = np.zeros((n, n), bool)

    def mask(self, *shapes: list) -> np.ndarray:
        im = Image.new("1", (self.n * H, self.n * H))
        d = ImageDraw.Draw(im)
        for s in shapes:
            d.polygon([(x * self.k * H, y * self.k * H) for x, y in curve(s)], fill=1)
        return np.asarray(im).copy()

    def strokes(self, lines: list) -> np.ndarray:
        """Fałdy: (szerokość, [punkty]) – rozmyte rowki."""
        z = np.zeros((self.n * H, self.n * H))
        for w, pts in lines:
            im = Image.new("L", (self.n * H, self.n * H))
            q = [(x * self.k * H, y * self.k * H) for x, y in curve(pts + pts[-2:0:-1])]
            ImageDraw.Draw(im).line(q, fill=255, width=max(1, round(w * self.k * H)))
            z = np.maximum(z, np.asarray(im) / 255.0)
        return nd.gaussian_filter(z, 0.8 * self.k * H)

    def layer(self, m: np.ndarray, mat: str, r: float, folds: list = (), dent: np.ndarray = None, line: bool = True,
              bias: float = 0.0, fold_h: float = 2.2, glow: bool = False) -> None:
        z = relief(m, r * self.k)
        if folds:
            z = z - fold_h * self.k * self.strokes(folds)
        if dent is not None:
            z = z - 2.6 * self.k * nd.gaussian_filter(dent.astype(float), 1.2 * self.k * H)
        z = nd.gaussian_filter(z, 0.6 * H * max(1.0, self.k))
        gy, gx = np.gradient(z, 1 / H)
        nrm = np.sqrt(gx ** 2 + gy ** 2 + 1)
        li = cells(np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / nrm, 0, 1)) + bias
        if glow:  # światło własne: jasność rośnie od brzegu do środka
            li = cells(np.clip(z / (r * self.k), 0, 1)) + bias
        toks, cuts = RAMP[mat]
        b = np.tile(BAYER, (self.n // 4 + 1, self.n // 4 + 1))[:self.n, :self.n]
        col = np.array([rgb(TOK[t]) for t in toks])[np.digitize(li + (0.0 if glow else 0.03) * b, cuts)]
        a = cells(m) > 0.5
        if line:
            self.c[nd.binary_dilation(a) & ~a & self.al] = VOID
        self.c[a] = col[a]
        self.al |= a

    def flat(self, m: np.ndarray, tok: str, part: float = 0.5) -> np.ndarray:
        a = cells(m) > part
        self.c[a] = rgb(TOK[tok])
        self.al |= a
        return a

    def done(self) -> Image.Image:
        return compose(self.c, self.al)


def oval(cx: float, cy: float, rx: float, ry: float, deg: float = 0.0) -> list:
    t = np.radians(deg)
    return [(cx + rx * np.cos(a) * np.cos(t) - ry * np.sin(a) * np.sin(t),
             cy + rx * np.cos(a) * np.sin(t) + ry * np.sin(a) * np.cos(t)) for a in np.linspace(0, 2 * np.pi, 12, False)]


def reaper(n: int) -> Image.Image:
    """1 – zakapturzona zjawa: czaszka w głębokim kapturze, płaszcz w strzępach, kościste dłonie."""
    p = Pic(n)
    cloak = [(20, 30), (12, 36), (7, 45), (3, 56, 1), (9, 52), (10, 62, 1), (16, 54), (20, 63.5, 1), (25, 55), (30, 62, 1),
             (34, 54), (40, 63.5, 1), (43, 55), (49, 61, 1), (52, 53), (61, 57, 1), (56, 45), (51, 36), (43, 30)]
    p.layer(p.mask(cloak), "green", 9, [(2.2, [(26, 40), (22, 48), (20, 60)]), (2.2, [(38, 40), (41, 48), (41, 60)]),
                                       (1.8, [(16, 38), (12, 46), (10, 56)]), (1.8, [(48, 38), (52, 46), (52, 54)]),
                                       (1.6, [(32, 44), (31, 52), (30, 60)])], fold_h=2.8)
    hood = [(36, 0.4, 1), (26, 4.6), (17, 11.6), (11.4, 22), (10.6, 32), (15, 40), (24, 43), (32, 47.6, 1), (40, 43), (49, 40),
            (53.4, 32), (52, 22), (47, 12), (42, 5.6)]
    p.layer(p.mask(hood), "green", 8, [(1.8, [(35, 3), (25, 8.6), (16.6, 20)]), (1.6, [(37, 3), (43, 9), (49, 21)]),
                                      (1.4, [(15, 33), (20, 39), (28, 42)])])
    hollow = [(33, 9, 1), (24, 13), (18, 22), (19, 32), (25, 38), (32, 41), (39, 38), (45, 32), (46, 22), (41, 13)]
    p.flat(p.mask(hollow), "void-deep")
    skull = [(32, 13), (25.4, 15), (22, 21), (22.4, 26.5), (25, 30), (26, 34), (28, 38.4), (32, 39.6), (36, 38.4), (38, 34),
             (39, 30), (41.6, 26.5), (42, 21), (38.6, 15)]
    eyes = p.mask([(24, 24), (26.6, 22.4), (30, 24.4), (29.8, 28), (26.4, 29), (24.2, 27)],
                  [(40, 24), (37.4, 22.4), (34, 24.4), (34.2, 28), (37.6, 29), (39.8, 27)])
    p.layer(p.mask(skull), "bone", 6.5, dent=eyes, bias=-0.06)
    p.flat(eyes, "void-deep")
    p.flat(p.mask([(32, 28.6, 1), (30.4, 32, 1), (33.6, 32, 1)]), "void-deep", 0.4)
    p.flat(p.mask([(27.6, 34.6), (32, 35.6), (36.4, 34.6), (36, 36), (32, 36.9), (28, 36)]), "void-deep")  # szczelina zębów
    for x in (29.4, 32, 34.6):
        p.flat(p.mask([(x - 0.45, 33.6, 1), (x + 0.45, 33.6, 1), (x + 0.45, 38, 1), (x - 0.45, 38, 1)]), "flesh-dark", 0.4)
    for x, y in ((27.6, 25.8), (36.4, 25.8)):
        p.flat(p.mask(oval(x, y, 0.9, 0.9)), "alarm", 0.35)
    return p.done()


def screamer(n: int) -> Image.Image:
    """2 – krzycząca dusza: wydłużona szczęka, dłonie na policzkach, ciało przechodzi w smugę."""
    p = Pic(n)
    tail = [(25, 38), (22, 44), (23, 50), (28, 55), (35, 57), (40, 56), (39, 60), (35, 63.6, 1), (44, 62), (50, 56), (49, 50),
            (44, 48), (41, 44), (39, 38)]
    p.layer(p.mask(tail), "green", 6, [(1.8, [(29, 44), (31, 50), (40, 53)]), (1.6, [(36, 44), (38, 48), (45, 53)])], fold_h=2.8)
    eyes = p.mask([(20, 13), (24, 11.4), (28.6, 14.6), (28.4, 19.4), (24.4, 21), (20.6, 18.4)],
                  [(44, 13), (40, 11.4), (35.4, 14.6), (35.6, 19.4), (39.6, 21), (43.4, 18.4)])
    mouth = p.mask([(32, 22.6), (27.6, 25), (26.4, 32), (27.6, 40), (32, 44), (36.4, 40), (37.6, 32), (36.4, 25)])
    face = [(32, 3.4), (22, 6), (17.4, 14), (18.6, 23), (21.6, 31), (23.4, 41), (27.4, 47), (32, 48.4), (36.6, 47), (40.6, 41),
            (42.4, 31), (45.4, 23), (46.6, 14), (42, 6)]
    p.layer(p.mask(face), "pale", 9, [(1.4, [(21, 23), (24, 27), (24.4, 34)]), (1.4, [(43, 23), (40, 27), (39.6, 34)]),
                                     (1.2, [(28, 8), (32, 9.4), (36, 8)])], dent=eyes | mouth)
    p.flat(eyes, "void-deep")
    p.flat(mouth, "void-deep")
    for x in (29.4, 32, 34.6):  # górne zęby
        p.flat(p.mask([(x - 1.0, 22.9, 1), (x + 1.0, 22.9, 1), (x, 26.6, 1)]), "bone-shade", 0.42)
    for s in (1, -1):  # dłonie: przedramię, dłoń i cztery palce na policzku
        f = (lambda q, s=s: [((x if s == 1 else 64 - x),) + tuple(r) for x, *r in q])
        p.layer(p.mask(f([(12, 40), (6, 46), (2.6, 54), (2.4, 62.6, 1), (6.4, 57), (8, 61, 1), (11, 53), (17.6, 45)])), "green", 5)
        for q in ([(13, 40), (10, 32), (10.6, 24.6), (12.6, 24.4), (14, 32), (17, 38)],
                  [(15, 40), (14, 31), (15.4, 22), (17.6, 22), (17.8, 31), (19, 38)],
                  [(18, 41), (18.6, 32), (20.8, 24.6), (22.8, 25.4), (21.8, 33), (21.6, 40)],
                  [(19, 44), (22.4, 37), (25.4, 32.6), (27, 34), (25, 39.4), (22, 46)]):
            p.layer(p.mask(f(q)), "pale", 2.2, bias=0.02 if s == 1 else -0.10)
        p.layer(p.mask(f([(11, 39), (17, 36.6), (22, 39.6), (21.6, 45), (16, 48), (11, 45)])), "pale", 4, line=False,
                bias=0.0 if s == 1 else -0.10)
    return p.done()


def wisp(n: int) -> Image.Image:
    """3 – błędny ognik: dusza jako płomień z twarzą; jasny rdzeń, ciemne języki."""
    p = Pic(n)
    outer = [(35, 0.6, 1), (33, 8), (25, 15), (17, 22), (15, 14, 1), (10, 23), (11, 31), (6, 29, 1), (6, 40), (10, 51), (19, 60),
             (32, 63.4), (45, 60), (54, 51), (58, 40), (59, 28, 1), (53, 32), (54, 23), (50, 13, 1), (47, 21), (42, 18), (38, 10)]
    p.layer(p.mask(outer), "green", 7, [(1.8, [(35, 6), (32, 15), (25, 22)]), (1.6, [(39, 14), (43, 22), (50, 27)])], bias=-0.10)
    mid = [(34, 12, 1), (31, 20), (23, 26), (19, 24, 1), (15.6, 34), (13, 43), (17, 53), (25, 59), (34, 60.4), (43, 57.6), (49, 50),
           (50.6, 41), (49, 33, 1), (45, 34), (43, 27), (38, 22)]
    p.layer(p.mask(mid), "flame", 9, line=False, glow=True)
    core = p.mask([(33, 25, 1), (29, 31), (22, 36), (20, 45), (24, 53), (32, 57), (40, 53.6), (45, 46), (43, 37), (37, 32)])
    eyes = p.mask([(20.6, 37.4), (24, 35), (29.4, 40.4), (28.4, 45), (24, 45.4), (21, 42)],
                  [(44, 37.4), (40.6, 35), (35.2, 40.4), (36.2, 45), (40.6, 45.4), (43.6, 42)])
    mouth = p.mask([(24.6, 49.6), (28, 48.4), (32.4, 49.4), (36.6, 48.4), (40, 49.6), (37.6, 55), (32.4, 57.4), (27, 55)])
    p.layer(core, "ember", 9, line=False, glow=True)
    p.flat(eyes, "void-deep")
    p.flat(mouth, "void-deep")
    for x, y in ((29.4, 48.6), (35.4, 48.6)):
        p.flat(p.mask([(x - 1.3, y, 1), (x + 1.3, y, 1), (x, y + 3.6, 1)]), "bone-shade", 0.42)
    p.flat(p.mask([(32.4, 57.4, 1), (31, 53.8, 1), (33.8, 53.8, 1)]), "bone-shade", 0.42)
    for pts in ([(24, 7, 1), (22, 11), (24, 13.6), (26, 11)], [(45, 5, 1), (43.6, 8), (45, 10), (46.4, 8)]):
        p.layer(p.mask(pts), "pale", 2)  # iskry
    return p.done()


def sheet(n: int) -> Image.Image:
    """4 – klasyczny duch (sylwetka symbolu automatu): prześcieradło w fałdach, głębokie oczodoły, ogon."""
    p = Pic(n)
    body = [(29, 0.8), (20, 4), (15.4, 12), (15, 22), (14, 30), (15.4, 38), (20, 46), (27, 51), (36, 53), (41, 56), (40, 60),
            (35, 63.6, 1), (44, 62.6), (51, 57), (52, 50), (48.4, 44), (46, 38), (46, 30), (45.6, 20), (44, 11), (38, 3.6)]
    arm_l = [(17, 23), (11, 25), (4, 30), (0.6, 37), (0.8, 44.6, 1), (3.6, 40.6), (5.6, 47, 1), (8.4, 41), (11.6, 45.6, 1), (13.4, 38),
             (19, 34)]
    arm_r = [(43, 23), (50, 24), (57, 27), (62.4, 33), (63.4, 41, 1), (60.4, 38), (58.6, 44.6, 1), (55.4, 38.6), (52, 43, 1),
             (50, 36), (43, 33)]
    eyes = p.mask([(19.4, 13), (23, 11.4), (28, 15.6), (27.6, 20.6), (23.6, 22.4), (20, 19)],
                  [(42, 13), (38.4, 11.4), (33.4, 15.6), (33.8, 20.6), (37.8, 22.4), (41.4, 19)])
    mouth = p.mask([(30.6, 25), (26.4, 27.4), (25, 33), (25.8, 40, 1), (27.8, 37.4), (30, 42, 1), (32, 38), (35, 40.6, 1), (36.4, 33),
                    (35, 27.4)])
    p.layer(p.mask(arm_r), "green", 5, [(1.6, [(47, 28), (54, 31), (59, 37)])], bias=-0.10)
    p.layer(p.mask(body), "green", 12, [(2.0, [(18, 32), (21, 43), (31, 50)]), (2.0, [(40, 30), (41, 41), (48, 52)]),
                                       (1.8, [(29, 44), (36, 48), (45, 57)]), (1.5, [(24, 5), (30, 6.6), (36, 5)]),
                                       (1.3, [(21, 25), (22.6, 29), (22, 34)])], dent=eyes | mouth, fold_h=2.8)
    p.layer(p.mask(arm_l), "green", 5, [(1.6, [(15, 28), (8, 32), (4, 39)])], bias=0.02)
    p.flat(eyes, "void-deep")
    p.flat(mouth, "void-deep")
    return p.done()


PICS = {"1_kaptur": reaper, "2_krzyk": screamer, "3_ognik": wisp, "4_przescieradlo": sheet}

if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    size = int(sys.argv[2]) if len(sys.argv) > 2 else 64
    for name, fn in PICS.items():
        fn(size - 2).save(out / f"{name}.png")
