#!/usr/bin/env python3
"""Mapy malowania planszy odblokowania postaci (21.12.2026, Grafik – ROBOCZE).

Niewidzialna ręka maluje ilustrację postaci (`char_screen_<id>`, 1920×1080) szerokim pędzlem. Wspólny układ
pociągnięć dla wszystkich pięciu ilustracji: najpierw tło (lewa część, góra, prawy pas) zamaszystymi łukami,
potem sylwetka w strefie postaci (środek-prawo, x ≈ 860…1700), na końcu łatki dziur i „osiadanie” farby.
Akcenty światła (czerwienie / zielenie) shader kładzie na końcu laserunkiem – nie ma ich w mapie.

Każde pociągnięcie: krzywa Béziera 3. stopnia, profil szerokości (nacisk → pełny → zwężenie), czas z wygładzeniem
(przyspiesza i hamuje), czoło zaokrąglone (środek włosia pierwszy), włosie = profil 1D w poprzek pociągnięcia
(smugi wzdłuż ruchu), poszarpane krawędzie, suchy pędzel na końcu (słabe włosie przestaje kłaść farbę – prześwity).

Wyjście (assets/sprites/characters/paint/):
  char_paint_map_<v>.png – RGB (bez alfy), piksel 1:1 z ilustracją, czytany w shaderze texelFetch (bez filtrowania):
    R + G>>4 – czas dotarcia farby (drugie / jedyne przejście), 12 bit: (R·16 + G div 16) / 4095 · duration,
    G & 15   – cień włosia 0…15 (smugi wzdłuż pociągnięcia),
    B        – czas podmalówki (wariant b; 8 bit · duration; 255 = brak).
  char_paint_track_<v>.json – czas trwania, okna efektów i ścieżki pociągnięć (końcówka pędzla w grze).
Warianty: a – szeroki pędzel (~3 s), b – podmalówka + drugie przejście (~3,9 s), b2 – jak b, ale oba przejścia od razu
w kolorze, bez laserunku (~3,8 s; domyślny), c – suchy, szybki (~2,2 s), d1–d4 – jedno przejście w kolorze,
od lewej do prawej, wolne szerokie pociągnięcia (d1 kolumny, d2 pasy, d3 ukosy, d4 jedna serpentyna; ~2,3–3 s),
e2a/e2b – węższe poziome pociągnięcia frontem w prawo, e4a/e4b – serpentyny węższym pędzlem w 2/3 pasach naraz + poprawki (~1,6–2,2 s),
f1–f3 – mocne maźnięcia (2,0 s): 5 bardzo grubych pociągnięć, każde odsłania duży kawał obrazu, z widocznym włosiem
i rozbryzgiem (f1 ukosy, f2 zamachy ręki, f3 grube + 3 szybkie poprawki),
g1–g3 – dwa przejścia na bazie f2 (decyzja autora 21.12.2026: „całość jest i potem kolor”): 5 zamachów kładzie cały
obraz bez koloru, potem drugie przejście kładzie kolor (g1 te same 5 zamachów szybciej 2,4 s, g2 trzy bardzo szerokie
maźnięcia 2,1 s, g3 cienki fiolet + krótkie dotknięcia akcentów 2,3 s – dotknięcia liczy gra z ilustracji).
  Mapa g ma RGBA: R, G jak wyżej (czas i włosie podmalówki), B + A – kolor: czas 11 bit = B·8 + a div 16,
  włosie a & 15, gdzie a = 255 − A (A zawsze ≥ 128 – import nie rusza RGB).
Użycie: python3 art/v3/gen_char_paint_maps.py [a b c]
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/characters/paint"
W, H = 1920, 1080
FIG_X = (860, 1700)  # strefa postaci na wszystkich ilustracjach


# ---------------------------------------------------------------- szum

def vnoise(x: np.ndarray, y: np.ndarray, rng_seed: int, grid: int = 64) -> np.ndarray:
    g = np.random.default_rng(rng_seed).random((grid, grid))
    return ndimage.map_coordinates(g, [np.mod(y, grid), np.mod(x, grid)], order=1, mode="grid-wrap")


def fbm(x: np.ndarray, y: np.ndarray, seed: int, octaves: int = 3) -> np.ndarray:
    v = np.zeros_like(x, dtype=np.float64)
    a, tot = 0.5, 0.0
    for k in range(octaves):
        v += a * vnoise(x * (2 ** k), y * (2 ** k), seed + k * 17)
        tot += a
        a *= 0.5
    return v / tot


def bristle_profile(rng: np.random.Generator, n_bristles: int) -> tuple[np.ndarray, np.ndarray]:
    """Profil włosia w poprzek pędzla, u ∈ [-1.3, 1.3]: kępki + pojedyncze włosy, 0…1."""
    us = np.linspace(-1.3, 1.3, 1024)
    v = np.zeros_like(us)
    for _ in range(n_bristles):
        c = rng.uniform(-1.25, 1.25)
        wdt = rng.uniform(0.006, 0.03)
        v += rng.uniform(0.4, 1.0) * np.exp(-((us - c) / wdt) ** 2)
    clumps = np.interp(us, np.linspace(-1.3, 1.3, 9), rng.uniform(0.55, 1.0, 9))
    v = np.clip(v / np.percentile(v, 92), 0.0, 1.0) * 0.55 + clumps * 0.45
    return us, np.clip(v, 0.0, 1.0)


# ---------------------------------------------------------------- pociągnięcie

def ease(x: np.ndarray, a: float) -> np.ndarray:
    xa = np.power(x, a)
    return xa / (xa + np.power(1.0 - x, a))


def ease_inv(s: np.ndarray, a: float) -> np.ndarray:
    s = np.clip(s, 0.0, 1.0)
    p = np.power(s, 1.0 / a)
    return p / (p + np.power(1.0 - s, 1.0 / a))


def bezier(p: np.ndarray, t: np.ndarray) -> np.ndarray:
    t = t[:, None]
    return ((1 - t) ** 3) * p[0] + 3 * ((1 - t) ** 2) * t * p[1] + 3 * (1 - t) * t * t * p[2] + (t ** 3) * p[3]


class Stroke:
    def __init__(self, pts, w, t0, dur, *, dry=0.35, dry_from=0.55, dry_all=0.0, ease_a=1.8, pas=2,
                 seed=0, edge=0.10, front=0.35, lag=0.05, track=True, strands=0.0):
        self.p = np.array(pts, dtype=np.float64)
        self.w = w  # (start, środek, koniec)
        self.t0, self.dur = t0, dur
        self.dry, self.dry_from, self.dry_all = dry, dry_from, dry_all
        self.ease_a, self.pas, self.seed = ease_a, pas, seed
        self.edge, self.front, self.lag, self.track = edge, front, lag, track
        self.strands = strands  # >0: brzeg rozpada się na pasma włosia wzdłuż ruchu (warianty f)
        raw = bezier(self.p, np.linspace(0.0, 1.0, 800))
        seg = np.linalg.norm(np.diff(raw, axis=0), axis=1)
        arc = np.concatenate([[0.0], np.cumsum(seg)])
        self.L = float(arc[-1])
        m = max(4, int(self.L / 2.0))
        self.arc = np.linspace(0.0, self.L, m)
        self.pts = np.stack([np.interp(self.arc, arc, raw[:, 0]), np.interp(self.arc, arc, raw[:, 1])], axis=1)
        tan = np.gradient(self.pts, axis=0)
        self.tan = tan / np.maximum(1e-6, np.linalg.norm(tan, axis=1))[:, None]

    def width(self, sn: np.ndarray) -> np.ndarray:
        w0, w1, w2 = self.w
        return np.interp(sn, [0.0, 0.18, 0.62, 1.0], [w0, w1, w1, w2])

    def time_at(self, s: np.ndarray) -> np.ndarray:
        return self.t0 + self.dur * ease_inv(s / self.L, self.ease_a)

    def raster(self):
        """→ (indeksy płaskie, czas dotarcia, cień włosia) pikseli, na które to pociągnięcie kładzie farbę."""
        rng = np.random.default_rng(self.seed)
        wmax = max(self.w)
        lo = np.floor(self.pts.min(axis=0) - wmax * 0.75).astype(int)
        hi = np.ceil(self.pts.max(axis=0) + wmax * 0.75).astype(int)
        x0, y0 = max(0, lo[0]), max(0, lo[1])
        x1, y1 = min(W, hi[0]), min(H, hi[1])
        if x1 <= x0 or y1 <= y0:
            return np.array([], int), np.array([]), np.array([])
        yy, xx = np.mgrid[y0:y1, x0:x1]
        P = np.stack([xx.ravel() + 0.5, yy.ravel() + 0.5], axis=1)
        dist, idx = cKDTree(self.pts).query(P, distance_upper_bound=wmax * 0.8)
        ok = np.isfinite(dist)
        P, idx = P[ok], idx[ok]
        flat = ((P[:, 1] - 0.5).astype(int) * W + (P[:, 0] - 0.5).astype(int))
        c, t = self.pts[idx], self.tan[idx]
        rel = P - c
        along = rel[:, 0] * t[:, 0] + rel[:, 1] * t[:, 1]
        across = t[:, 0] * rel[:, 1] - t[:, 1] * rel[:, 0]
        s = self.arc[idx] + along
        sn = np.clip(s / self.L, 0.0, 1.0)
        R = self.width(sn) * 0.5
        u = across / R
        # włosie: profil w poprzek, lekko falujący wzdłuż pociągnięcia → smugi wzdłuż ruchu
        us, prof = bristle_profile(rng, int(max(self.w) / 3))
        u2 = u + 0.035 * np.sin(s / max(60.0, self.L) * 5.0 + rng.uniform(0, 6.28))
        b = np.interp(u2, us, prof)
        grain = fbm(s / 34.0, u * 26.0, self.seed + 5)  # rozciągnięte wzdłuż ścieżki
        # poszarpana krawędź (osobno z każdej strony), słabe włosie na brzegu odpada wcześniej
        side = np.where(u > 0, 0.0, 31.0)
        en = fbm(s / 46.0 + side, side, self.seed + 9, 2)
        er = 1.0 - self.edge * (en * 1.6) - 0.10 * (1.0 - b)
        cover = np.abs(u) < er
        if self.strands > 0.0:
            comb = fbm(s / 260.0 + 7.0, u * 34.0 + 40.0, self.seed + 13, 2)
            ramp = np.clip((np.abs(u) - (1.0 - self.strands)) / self.strands, 0.0, 1.0)
            cover = (np.abs(u) < 1.06 - 0.05 * en) & (comb * 0.75 + b * 0.25 > 0.12 + 0.62 * ramp ** 0.8)
        ru = np.sqrt(np.clip(1.0 - u * u, 0.0, 1.0))
        # docisk na starcie: włosie siada nierówno (słabe później) – postrzępiony, lekko zaokrąglony początek
        cover &= s >= -R * ru * 0.45 + (1.0 - b) * R * 0.9
        tail = (1.0 - b) * R * 1.6 * (0.3 + self.dry)  # słabe włosie kończy wcześniej (postrzępiony koniec)
        cover &= s <= self.L + R * ru * 0.25 - tail
        # suchy pędzel: farby ubywa – zostaje tylko mocne włosie
        dry_t = self.dry * np.clip((sn - self.dry_from) / max(1e-3, 1.0 - self.dry_from), 0.0, 1.0) ** 1.4
        dry_t = dry_t + self.dry_all
        paint = b * 0.62 + grain * 0.38
        cover &= paint > dry_t
        # czas: czoło zaokrąglone (środek włosia pierwszy), słabe włosie się wlecze
        arr = self.time_at(s + R * ru * self.front) + self.lag * (1.0 - b) + rng.uniform(0.0, 0.006, s.shape)
        arr = np.maximum(arr, self.t0)
        shade = np.clip(0.62 * b + 0.38 * grain, 0.0, 1.0)
        return flat[cover], arr[cover], shade[cover]

    def track_json(self) -> dict:
        step = max(1, int(24 / 2))
        pts = [[round(float(x), 1), round(float(y), 1), round(float(self.width(np.array([a / self.L]))[0]), 1)]
               for (x, y), a in zip(self.pts[::step], self.arc[::step])]
        return {"t0": round(self.t0, 4), "dur": round(self.dur, 4), "a": self.ease_a, "pass": self.pas,
                "len": round(self.L, 1), "pts": pts}


def arc_pts(a, b, bow, bend=0.0):
    """Łuk od a do b: punkty kontrolne odsunięte w bok o `bow` (px), `bend` przesuwa wybrzuszenie (-1…1)."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    n = np.array([-d[1], d[0]]) / max(1e-6, np.linalg.norm(d))
    c1 = a + d * (0.30 + 0.12 * bend) + n * bow
    c2 = a + d * (0.70 + 0.12 * bend) + n * bow * (0.85 - 0.3 * bend)
    return [a, c1, c2, b]


# ---------------------------------------------------------------- warianty

class Plan:
    def __init__(self, key, duration, seed):
        self.key, self.duration = key, duration
        self.rng = np.random.default_rng(seed)
        self.strokes: list[Stroke] = []
        self.meta: dict = {}
        self._seed = seed * 1000

    def add(self, a, b, bow, w, t0, dur, **kw) -> float:
        self._seed += 1
        kw.setdefault("seed", self._seed)
        self.strokes.append(Stroke(arc_pts(a, b, bow, kw.pop("bend", 0.0)), w, t0, dur, **kw))
        return t0 + dur

    def seq(self, items, t, gap, overlap=0.0, **kw) -> float:
        """Pociągnięcia po kolei: (a, b, bow, w, dur[, extra]); `gap` – pauza (pędzel wraca do farby), ujemna
        z `overlap` – następne zaczyna się, zanim poprzednie skończy (ułamek czasu poprzedniego)."""
        for it in items:
            extra = dict(kw)
            if len(it) > 5:
                extra.update(it[5])
            end = self.add(it[0], it[1], it[2], it[3], t, it[4], **extra)
            t = end - it[4] * overlap + gap * self.rng.uniform(0.7, 1.3)
        return t


def plan_a() -> Plan:
    """Szeroki pędzel: 14 zamaszystych łuków, tło → postać, laserunek akcentów; ~3 s."""
    p = Plan("a", 3.0, 11)
    bg = [
        ((-120, 170), (1040, 70), -110, (240, 360, 280), 0.19),
        ((1000, 250), (-120, 420), 90, (250, 350, 260), 0.18),
        ((-120, 580), (980, 440), -120, (250, 360, 270), 0.18),
        ((960, 650), (-120, 800), 80, (250, 350, 260), 0.17),
        ((-120, 1060), (1000, 910), -90, (240, 340, 260), 0.18),
        ((820, 50), (2010, 140), -70, (200, 290, 220), 0.17),
        ((1820, -80), (1790, 1160), -90, (250, 340, 260), 0.18),
    ]
    t = p.seq(bg, 0.12, 0.03, overlap=0.3, dry=0.4, front=0.18)
    fig = [
        ((1000, 200), (1440, 330), -170, (200, 280, 220), 0.15),
        ((1150, 230), (900, 1160), -150, (240, 320, 250), 0.15),
        ((1360, 200), (1180, 1160), 160, (260, 340, 260), 0.16),
        ((1600, 250), (1420, 1160), -150, (250, 330, 250), 0.16),
        ((1750, 380), (1570, 1160), 120, (220, 300, 230), 0.14),
        ((850, 760), (1740, 620), 140, (220, 300, 240), 0.15),
        ((1780, 1040), (840, 1000), 70, (220, 290, 230), 0.15),
    ]
    t = p.seq(fig, t + 0.08, 0.03, overlap=0.3, dry=0.45, front=0.18)
    p.meta = {"fill": [t - 0.05, t + 0.15], "settle": [t + 0.05, t + 0.45], "glaze": [t - 0.1, t + 0.6],
              "ui_at": t + 0.2, "wet": 0.38, "soft": 0.03}
    print(f"  koniec pociągnięć {t:.2f} s")
    return p


def plan_b() -> Plan:
    """Podmalówka (chłodny fiolet, rozmyta) wielkimi ruchami, potem drugie przejście ze szczegółem i kolorem."""
    p = Plan("b", 3.9, 23)
    under = [
        ((-140, 210), (2060, 190), -60, (400, 500, 420), 0.2),
        ((2060, 560), (-140, 520), -50, (400, 500, 400), 0.2),
        ((-140, 900), (2060, 880), -40, (400, 500, 420), 0.2),
        ((1250, -100), (1300, 1180), -130, (420, 520, 420), 0.18),
    ]
    t = p.seq(under, 0.08, 0.04, overlap=0.25, dry=0.3, pas=1, front=0.2)
    p.meta["under_end"] = t
    bg = [
        ((-120, 170), (1040, 70), -110, (230, 340, 260), 0.17),
        ((1000, 250), (-120, 420), 90, (240, 330, 250), 0.16),
        ((-120, 580), (980, 440), -120, (240, 340, 260), 0.16),
        ((960, 650), (-120, 800), 80, (240, 330, 250), 0.16),
        ((-120, 1060), (1000, 910), -90, (230, 320, 250), 0.16),
        ((820, 50), (2010, 140), -70, (190, 270, 210), 0.15),
        ((1820, -80), (1790, 1160), -110, (240, 320, 250), 0.16),
    ]
    t = p.seq(bg, t + 0.15, 0.03, overlap=0.3, dry=0.45, front=0.18)
    fig = [
        ((1000, 200), (1440, 330), -170, (190, 260, 210), 0.14),
        ((1150, 230), (900, 1160), -150, (230, 300, 240), 0.14),
        ((1360, 200), (1180, 1160), 160, (240, 320, 250), 0.15),
        ((1600, 250), (1420, 1160), -150, (240, 310, 240), 0.15),
        ((1750, 380), (1570, 1160), 120, (210, 280, 220), 0.13),
        ((850, 760), (1740, 620), 140, (210, 280, 230), 0.14),
        ((1780, 1040), (840, 1000), 70, (210, 270, 220), 0.14),
    ]
    t = p.seq(fig, t + 0.08, 0.03, overlap=0.3, dry=0.5, front=0.18)
    p.meta.update({"fill": [t - 0.05, t + 0.15], "settle": [t + 0.05, t + 0.45], "glaze": [t - 0.05, t + 0.7],
                   "ui_at": t + 0.3, "wet": 0.42, "soft": 0.035})
    print(f"  koniec pociągnięć {t:.2f} s")
    return p


def plan_b2() -> Plan:
    """Wariant b2 (wybór autora 21.12.2026): jak b, ale od razu w kolorze – pierwsze przejście kładzie zgrubny,
    lekko rozmyty, już kolorowy obraz łukami; drugie przejście kładzie szczegół. Bez laserunku akcentów."""
    p = Plan("b2", 3.8, 29)
    under = [
        ((-140, 260), (1150, 60), -160, (380, 470, 380), 0.17),
        ((1100, 420), (-140, 640), 150, (380, 480, 380), 0.17),
        ((-140, 1100), (1150, 820), -140, (380, 470, 380), 0.17),
        ((900, -80), (2060, 380), -170, (360, 460, 380), 0.17),
        ((1300, 120), (1100, 1180), 200, (420, 520, 440), 0.17),
        ((2060, 300), (1640, 1180), -170, (380, 470, 400), 0.16),
        ((1950, 1100), (900, 860), 120, (320, 400, 340), 0.15),
    ]
    t = p.seq(under, 0.06, 0.03, overlap=0.3, dry=0.35, pas=1, front=0.2)
    p.meta["under_end"] = t
    bg = [
        ((-120, 170), (1040, 70), -110, (230, 340, 260), 0.16),
        ((1000, 250), (-120, 420), 90, (240, 330, 250), 0.15),
        ((-120, 580), (980, 440), -120, (240, 340, 260), 0.15),
        ((960, 650), (-120, 800), 80, (240, 330, 250), 0.15),
        ((-120, 1060), (1000, 910), -90, (230, 320, 250), 0.15),
        ((820, 50), (2010, 140), -70, (190, 270, 210), 0.14),
        ((1820, -80), (1790, 1160), -110, (240, 320, 250), 0.15),
    ]
    t = p.seq(bg, t + 0.1, 0.03, overlap=0.3, dry=0.45, front=0.18)
    fig = [
        ((1000, 200), (1440, 330), -170, (190, 260, 210), 0.14),
        ((1150, 230), (900, 1160), -150, (230, 300, 240), 0.14),
        ((1360, 200), (1180, 1160), 160, (240, 320, 250), 0.15),
        ((1600, 250), (1420, 1160), -150, (240, 310, 240), 0.15),
        ((1750, 380), (1570, 1160), 120, (210, 280, 220), 0.13),
        ((850, 760), (1740, 620), 140, (210, 280, 230), 0.14),
        ((1780, 1040), (840, 1000), 70, (210, 270, 220), 0.14),
    ]
    t = p.seq(fig, t + 0.06, 0.03, overlap=0.3, dry=0.5, front=0.18)
    p.meta.update({"fill": [t - 0.05, t + 0.15], "settle": [t + 0.05, t + 0.45], "ui_at": t + 0.2,
                   "wet": 0.42, "soft": 0.035, "under": "color", "under_px": 150, "glaze": None})
    print(f"  koniec pociągnięć {t:.2f} s")
    return p


def _finish(p: Plan, t: float) -> Plan:
    """Jedno przejście (warianty d): łatki i osiadanie zaraz po ostatnim pociągnięciu, potem UI; bez laserunku."""
    p.duration = round(t + 0.45, 2)
    p.meta = {"fill": [t - 0.12, t + 0.08], "settle": [t, t + 0.28], "ui_at": t + 0.12, "wet": 0.45,
              "soft": 0.04, "glaze": None}
    print(f"  koniec pociągnięć {t:.2f} s, całość {p.duration} s")
    return p


def plan_d1() -> Plan:
    """d1: 6 pionowych, łukowych pociągnięć na zmianę w dół i w górę, kolumna po kolumnie w prawo."""
    p = Plan("d1", 3.0, 41)
    cols = []
    for k in range(6):
        x = 150 + k * 330
        down = k % 2 == 0
        a, b = ((x - 30, -110), (x + 30, 1190)) if down else ((x + 30, 1190), (x - 30, -110))
        cols.append((a, b, 70 if down else -70, (380, 440, 400), 0.45))
    t = p.seq(cols, 0.06, 0.0, overlap=0.3, dry=0.3, front=0.25, ease_a=1.5, lag=0.07)
    return _finish(p, t)


def plan_d2() -> Plan:
    """d2: 5 długich poziomych pociągnięć od lewej do prawej krawędzi, pasami od góry do dołu."""
    p = Plan("d2", 3.0, 43)
    rows = [((-120, y + 30), (2040, y - 30), -50 if k % 2 else 50, (300, 330, 300), 0.6)
            for k, y in enumerate([110, 330, 545, 760, 975])]
    t = p.seq(rows, 0.06, 0.0, overlap=0.33, dry=0.3, front=0.25, ease_a=1.5, lag=0.07)
    return _finish(p, t)


def plan_d3() -> Plan:
    """d3: 6 szerokich ukośnych pociągnięć (~35°, z dołu-lewej w górę-prawo) kaskadą od lewego górnego rogu."""
    p = Plan("d3", 3.0, 47)
    ang = math.radians(35)
    d = np.array([math.cos(ang), -math.sin(ang)])  # kierunek pociągnięcia (w górę-prawo)
    n = np.array([math.sin(ang), math.cos(ang)])   # postęp kaskady (w dół-prawo)
    items = []
    for k in range(6):
        c = n * (110 + k * 335)
        # odcinek linii w kadrze (z zapasem) – pędzel nie traci czasu poza ekranem
        ts = []
        for lo, hi, ci, di in ((-200, W + 200, c[0], d[0]), (-200, H + 200, c[1], d[1])):
            a1, a2 = (lo - ci) / di, (hi - ci) / di
            ts.append((min(a1, a2), max(a1, a2)))
        t0, t1 = max(ts[0][0], ts[1][0]), min(ts[0][1], ts[1][1])
        items.append((tuple(c + d * t0), tuple(c + d * t1), 60 if k % 2 else -60, (420, 460, 420), 0.4))
    t = p.seq(items, 0.06, 0.0, overlap=0.32, dry=0.3, front=0.25, ease_a=1.5, lag=0.07)
    return _finish(p, t)


def plan_d4() -> Plan:
    """d4: jedno ciągłe pociągnięcie serpentyną (pędzel nie odrywa się od płótna) – w dół, zawrót, w górę…
    od lewej do prawej; stała prędkość, lekkie zwolnienie na zawrotach."""
    p = Plan("d4", 3.0, 53)
    t = 0.06
    xs = [180 + k * 390 for k in range(5)]
    for k, x in enumerate(xs):
        down = k % 2 == 0
        y0, y1 = (-60, 1110) if down else (1110, -60)
        t = p.add((x, y0), (x, y1), 90 if down else -90, (470, 500, 470), t, 0.4, dry=0.1, front=0.25,
                  ease_a=1.15, lag=0.06)
        if k < len(xs) - 1:  # zawrót: krótki łuk do następnej kolumny, bez oderwania
            yt = y1
            t = p.add((x, yt), (xs[k + 1], yt), 160 if down else -160, (470, 440, 470), t, 0.12, dry=0.05,
                      front=0.25, ease_a=1.0, lag=0.04)
    return _finish(p, t)


def _finish_e(p: Plan, t: float, tip: bool, wet_gain: float) -> Plan:
    """Warianty e: jak d (jedno przejście, kolor od razu), plus końcówka pędzla wł./wył. i siła połysku farby."""
    _finish(p, t)
    p.duration = round(t + 0.36, 2)
    p.meta.update({"settle": [t - 0.02, t + 0.22], "settle_local": True, "tip": tip, "tip_strength": 0.45, "wet_gain": wet_gain, "wet": 0.32})
    return p


def _rows_front(p: Plan, *, row_gap, wr, lr, dur, phase_dx, phase_dt, ang, dry, t0=0.05):
    """Poziome pociągnięcia układane frontem idącym w prawo: w każdej fazie kilka rzędów, kolejność i start losowe;
    zaczynają się nieco za frontem (zakładka), więc pociągnięcia zachodzą na siebie nieregularnie."""
    r = p.rng
    rows = np.arange(-20, H + 60, row_gap)
    x = -160.0
    t = t0
    last = t0
    while x < W + 40:
        order = r.permutation(len(rows))
        for k, ri in enumerate(order):
            y = rows[ri] + r.uniform(-0.3, 0.3) * row_gap
            ln = r.uniform(*lr)
            xs = x + r.uniform(-0.25, 0.15) * ln
            a = r.uniform(-ang, ang)
            dx, dy = math.cos(a) * ln, math.sin(a) * ln
            w = r.uniform(*wr)
            st = t + k * phase_dt / len(rows) * r.uniform(0.6, 1.2)
            d = r.uniform(*dur)
            p.add((xs, y), (xs + dx, y + dy), r.uniform(-45, 45), (w * 1.12, w, w * 0.55), st, d,
                  dry=r.uniform(*dry), dry_from=0.45, dry_all=0.04, ease_a=1.45, front=0.3, edge=0.14, lag=0.05,
                  bend=r.uniform(-1, 1))
            last = max(last, st + d)
        x += phase_dx
        t += phase_dt
    return last


def plan_e2a() -> Plan:
    """e2a: poziome, dłuższe i spokojne pociągnięcia (170–230 px) frontem w prawo; z końcówką pędzla."""
    p = Plan("e2a", 2.0, 61)
    t = _rows_front(p, row_gap=150, wr=(170, 230), lr=(420, 680), dur=(0.22, 0.27), phase_dx=300, phase_dt=0.17,
                    ang=0.12, dry=(0.35, 0.6))
    return _finish_e(p, t, True, 0.6)


def plan_e2b() -> Plan:
    """e2b: krótsze, gęstsze pociągnięcia (120–170 px), bardziej impasto (mocniejszy połysk); bez końcówki."""
    p = Plan("e2b", 2.0, 67)
    t = _rows_front(p, row_gap=105, wr=(120, 170), lr=(240, 420), dur=(0.14, 0.18), phase_dx=200, phase_dt=0.12,
                    ang=0.28, dry=(0.45, 0.75))
    return _finish_e(p, t, False, 0.95)


def _serpentine(p: Plan, *, brush, gap_x, col_dur, turn_dur, fixes, fix_w, lanes=1, t0=0.05, fix_dur=(0.1, 0.14)):
    """Ciągła serpentyna węższym pędzlem (ruch ręki kolumnami w prawo) + krótkie „poprawki” za frontem.
    `lanes` – kilka rąk naraz: ekran dzielony na pasy w pionie, w każdym własna serpentyna (start lekko przesunięty)."""
    r = p.rng
    cols = []
    end = t0
    lane_h = H / lanes
    for li in range(lanes):
        ya, yb = li * lane_h - 70, (li + 1) * lane_h + 70
        t = t0 + li * col_dur * 0.6
        x = brush * 0.4 + r.uniform(-0.3, 0.3) * gap_x
        k = int(r.integers(0, 2))
        while x < W + brush * 0.3:
            down = k % 2 == 0
            y0, y1 = (ya, yb) if down else (yb, ya)
            xe = x + r.uniform(0.1, 0.4) * gap_x  # kolumny lekko ukośne – ręka idzie w prawo
            t = p.add((x, y0), (xe, y1), r.uniform(30, 80) * (1 if down else -1), (brush * 1.15, brush, brush * 0.75),
                      t, col_dur * r.uniform(0.9, 1.15), dry=0.45, dry_from=0.5, dry_all=0.08, ease_a=1.25,
                      front=0.3, edge=0.16, lag=0.05, bend=r.uniform(-1, 1))
            cols.append((x, t))
            nx = xe + gap_x * 0.75
            if nx < W + brush * 0.3:
                t = p.add((xe, y1), (nx, y1), (90 if down else -90), (brush, brush * 0.9, brush), t, turn_dur,
                          dry=0.1, ease_a=1.0, front=0.3, lag=0.03)
            x = nx
            k += 1
        end = max(end, t)
    # poprawki: krótkie ukośne dotknięcia tuż za frontem (domykają prześwity suchego pędzla)
    for _ in range(fixes):
        ci = int(r.integers(0, len(cols)))
        cx, ct = cols[ci]
        cx += r.uniform(-0.6, 0.6) * gap_x
        cy = r.uniform(40, H - 40)
        a = r.uniform(-1.2, 1.2)
        ln = r.uniform(140, 300)
        d = np.array([math.cos(a), math.sin(a)]) * ln * 0.5
        w = r.uniform(*fix_w)
        st = ct + r.uniform(0.02, 0.15) * fix_dur[0] / 0.1
        du = r.uniform(*fix_dur)
        p.add((cx - d[0], cy - d[1]), (cx + d[0], cy + d[1]), r.uniform(-30, 30), (w * 1.1, w, w * 0.6), st, du,
              dry=0.5, dry_from=0.4, ease_a=1.4, front=0.3, edge=0.16, lag=0.04, track=False)
        end = max(end, min(st + du, end + 0.05))
    return end


def plan_e4a() -> Plan:
    """e4a: dwie ręce naraz (górny i dolny pas), serpentyny pędzlem ~190 px, z poprawkami; z końcówką pędzla."""
    p = Plan("e4a", 2.0, 71)
    # 22.12.2026: wolniej o ~28% (spokojniejsza ręka), kolumny ciaśniej – cieńsze szczeliny, domykane szybciej
    t = _serpentine(p, brush=190, gap_x=138, col_dur=0.115, turn_dur=0.038, fixes=18, fix_w=(100, 150), lanes=2,
                    fix_dur=(0.13, 0.18))
    p = _finish_e(p, t, True, 0.6)
    p.meta["settle_delay"] = [0.05, 0.14]
    return p


def plan_e4b() -> Plan:
    """e4b: trzy pasy naraz, gęstsza serpentyna pędzlem ~150 px, więcej poprawek; bez końcówki."""
    p = Plan("e4b", 2.0, 73)
    t = _serpentine(p, brush=150, gap_x=110, col_dur=0.084, turn_dur=0.032, fixes=30, fix_w=(90, 140), lanes=3,
                    fix_dur=(0.13, 0.18))
    p = _finish_e(p, t, False, 0.8)
    p.meta["settle_delay"] = [0.05, 0.14]
    return p


def _finish_f(p: Plan, *, end=1.6, duration=2.0, delay=(0.16, 0.34), splat=26, tip_strength=0.35, big_wait=0.25) -> Plan:
    """Warianty f: czasy pociągnięć przeskalowane tak, by ostatnie skończyło w `end`; prześwity włosia zostają
    widoczne dłużej (`delay`), przy pociągnięciach rozbryzg (`splat` kropel na pociągnięcie)."""
    k = end / max(s.t0 + s.dur for s in p.strokes)
    for s in p.strokes:
        s.t0 *= k
        s.dur *= k
    p.duration = duration
    p.meta = {"settle": [end, duration - 0.12], "settle_local": True, "settle_delay": list(delay), "splat": splat, "big_wait": big_wait,
              "ui_at": end + 0.08, "wet": 0.34, "wet_gain": 0.95, "soft": 0.03, "glaze": None, "tip": True,
              "tip_strength": tip_strength}
    return p


BOLD = {"dry": 0.62, "dry_from": 0.42, "dry_all": 0.1, "front": 0.4, "edge": 0.2, "lag": 0.06, "ease_a": 1.35,
        "strands": 0.46}


def plan_f1() -> Plan:
    """f1: 5 bardzo grubych ukośnych maźnięć (~50–65°), na zmianę w górę i w dół, od lewej do prawej."""
    p = Plan("f1", 2.0, 83)
    items = [
        ((-90, 600), (500, -130), -60, (580, 660, 540), 0.26),
        ((1080, -150), (60, 1240), 110, (560, 640, 500), 0.36),
        ((590, 1240), (1580, -150), -120, (570, 650, 510), 0.36),
        ((2080, -150), (1120, 1240), 110, (570, 650, 510), 0.36),
        ((1640, 1240), (2150, 380), -50, (560, 640, 520), 0.26),
    ]
    p.seq(items, 0.0, 0.0, overlap=0.24, **BOLD)
    return _finish_f(p)


def _arm_arcs(p: Plan):
    """5 zamachów ramienia (f2, g1–g3)."""
    r = p.rng
    t = 0.0
    for k, rad in enumerate([370, 850, 1320, 1780, 2210]):
        cx, cy = -170 + r.uniform(-50, 50), 1200 + r.uniform(-60, 60)
        # kąty łuku przycięte do kadru (pędzel nie traci czasu poza ekranem)
        a0 = math.asin(min(1.0, (cy + 130) / rad)) if rad > cy + 130 else math.pi * 0.54
        a1 = -0.05
        if k % 2:
            a0, a1 = a1, a0
        h = 4.0 / 3.0 * math.tan((a1 - a0) / 4.0) * rad
        pa = np.array([cx + rad * math.cos(a0), cy - rad * math.sin(a0)])
        pb = np.array([cx + rad * math.cos(a1), cy - rad * math.sin(a1)])
        c1 = pa + h * np.array([-math.sin(a0), -math.cos(a0)])
        c2 = pb - h * np.array([-math.sin(a1), -math.cos(a1)])
        w = r.uniform(580, 640)
        d = 0.24 + 0.02 * min(k, 3)
        p._seed += 1
        p.strokes.append(Stroke([pa, c1, c2, pb], (w * 0.85, w, w * 0.8), t, d, seed=p._seed, **BOLD))
        t += d * 0.8


def plan_f2() -> Plan:
    """f2: 5 zamachów ramienia – grube łuki wokół „łokcia” w lewym dolnym rogu, coraz dalej w prawo."""
    p = Plan("f2", 2.0, 89)
    _arm_arcs(p)
    return _finish_f(p)


def _finish_g(p: Plan, col: list, *, end, col_from, col_to, duration, splat_c=14) -> Plan:
    """Warianty g: podmalówka (zamachy f2) kończy się w `end`, kolor (`col`, pas=3) trwa col_from…col_to (może zacząć
    się przed końcem podmalówki), reszta do `duration` to dolewanie prześwitów i UI."""
    _finish_f(p, end=end, duration=duration, delay=(0.12, 0.26), big_wait=0.2)
    c0 = min(s.t0 for s in col)
    k = (col_to - col_from) / (max(s.t0 + s.dur for s in col) - c0)
    for s in col:
        s.t0 = col_from + (s.t0 - c0) * k
        s.dur *= k
        s.pas = 3
        s.lag *= 0.6
    p.strokes += col
    p.meta.update({"settle": [end + 0.02, end + 0.22], "two_pass": True, "under_px": 480, "splat_c": splat_c,
                   "settle_c": [col_to, duration - 0.1], "ui_at": round(col_to + 0.02, 3)})
    return p


def plan_g1() -> Plan:
    """g1: kolor tymi samymi 5 zamachami co podmalówka, szybciej."""
    p = Plan("g1", 2.4, 89)
    _arm_arcs(p)
    q = Plan("g1c", 2.4, 89)
    q._seed += 500  # ta sama ręka, inne włosie
    _arm_arcs(q)
    return _finish_g(p, q.strokes, end=1.38, col_from=1.2, col_to=2.12, duration=2.4)


def plan_g2() -> Plan:
    """g2: kolor trzema bardzo szerokimi, szybkimi maźnięciami w poprzek łuków podmalówki."""
    p = Plan("g2", 2.1, 89)
    _arm_arcs(p)
    q = Plan("g2c", 2.1, 103)
    items = [
        ((-150, 330), (2080, 60), -150, (640, 760, 640), 0.3),
        ((2080, 520), (-150, 640), -110, (620, 740, 620), 0.3),
        ((-150, 1010), (2080, 900), -120, (640, 760, 640), 0.3),
    ]
    q.seq(items, 0.0, 0.0, overlap=0.3, **BOLD)
    return _finish_g(p, q.strokes, end=1.34, col_from=1.18, col_to=1.82, duration=2.1, splat_c=22)


def plan_g3() -> Plan:
    """g3: fiolet dwoma szybkimi, szerokimi maźnięciami, a czerwienie i zielenie krótkimi dotknięciami po kolei –
    miejsca dotknięć gra znajduje na ilustracji (CharPaintStage._find_dabs), tu tylko okno czasu `dabs`."""
    p = Plan("g3", 2.3, 89)
    _arm_arcs(p)
    q = Plan("g3c", 2.3, 107)
    items = [
        ((-170, 300), (2100, 240), -90, (800, 900, 800), 0.3),
        ((2100, 830), (-170, 880), -60, (800, 900, 800), 0.3),
    ]
    q.seq(items, 0.0, 0.0, overlap=0.35, **BOLD)
    _finish_g(p, q.strokes, end=1.28, col_from=1.1, col_to=1.55, duration=2.3, splat_c=0)
    p.meta.update({"dabs": [1.36, 2.06], "ui_at": 2.0})
    return p


def plan_f3() -> Plan:
    """f3: 5 grubych pociągnięć (różne kierunki) z celowo zostawionymi lukami + 3 szybkie poprawki na końcu."""
    p = Plan("f3", 2.0, 97)
    items = [
        ((-90, 240), (900, 120), -110, (500, 580, 400), 0.32),
        ((790, 640), (-190, 960), -70, (600, 720, 600), 0.32),
        ((1130, -190), (820, 1260), 150, (480, 580, 440), 0.34),
        ((1320, 1260), (1500, -190), 120, (480, 580, 440), 0.34),
        ((1960, -190), (1800, 1260), -110, (460, 540, 420), 0.32),
    ]
    t = p.seq(items, 0.0, 0.0, overlap=0.2, **BOLD)
    fix = [
        ((-60, 500), (900, 330), -50, (230, 290, 200), 0.15),
        ((1190, -60), (1230, 1130), 40, (220, 270, 180), 0.17),
        ((1640, 1130), (1730, -60), -40, (210, 260, 170), 0.15),
    ]
    p.seq(fix, t + 0.02, 0.02, **dict(BOLD, dry_from=0.5, lag=0.03))
    return _finish_f(p, delay=(0.2, 0.36), end=1.66, big_wait=0.6)


def plan_c() -> Plan:
    """Suchy, szybki, ekspresyjny: wiele krótszych ukośnych pociągnięć zachodzących na siebie w czasie."""
    p = Plan("c", 2.2, 37)
    r = p.rng
    t = 0.06

    def burst(n, xr, yr, t, step, wr=(150, 230), lr=(420, 760)):
        for _ in range(n):
            cx, cy = r.uniform(*xr), r.uniform(*yr)
            ang = r.choice([-1, 1]) * r.uniform(0.25, 0.9) + (math.pi if r.random() < 0.5 else 0.0)
            ln = r.uniform(*lr)
            d = np.array([math.cos(ang), math.sin(ang)]) * ln * 0.5
            w = r.uniform(*wr)
            p.add((cx - d[0], cy - d[1]), (cx + d[0], cy + d[1]), r.uniform(-90, 90), (w * 0.8, w, w * 0.7),
                  t, r.uniform(0.09, 0.13), dry=r.uniform(0.55, 0.8), dry_from=0.3, dry_all=0.12, ease_a=1.6,
                  edge=0.16, lag=0.03, bend=r.uniform(-1, 1))
            t += step * r.uniform(0.7, 1.3)
        return t

    t = burst(22, (-60, 900), (-40, 1120), t, 0.028)
    t = burst(6, (1650, 1980), (-40, 1120), t, 0.028, lr=(300, 600))
    t = burst(6, (850, 1750), (-40, 200), t, 0.028)
    t = burst(18, (880, 1700), (150, 1120), t + 0.05, 0.03, wr=(140, 200), lr=(360, 640))
    t += 0.1
    p.meta = {"fill": [t - 0.1, t + 0.12], "settle": [t + 0.05, t + 0.42], "glaze": [t - 0.1, t + 0.4],
              "ui_at": t + 0.15, "wet": 0.22, "soft": 0.02}
    print(f"  koniec pociągnięć {t:.2f} s")
    return p


# ---------------------------------------------------------------- składanie

def paint_pass(strokes, label):
    T = np.full(W * H, np.inf)
    S = np.full(W * H, 0.5)
    for st in strokes:
        f, a, sh = st.raster()
        if f.size == 0:
            continue
        better = a < T[f]
        T[f[better]] = a[better]
        S[f[better]] = sh[better]
    cov = np.isfinite(T).mean()
    print(f"  {label}: {len(strokes)} pociągnięć, pokrycie {cov:.3f}")
    return T, S


def fill_holes(plan: Plan, T, S, pas, window, thr=16.0, max_n=60):
    """Łatki: krótkie dotknięcia pędzlem w największe dziury (odległość od farby > thr px)."""
    rng = np.random.default_rng(plan.rng.integers(1 << 30))
    n = 0
    while n < max_n:
        holes = ~np.isfinite(T.reshape(H, W))
        if not holes.any():
            break
        dt = ndimage.distance_transform_edt(holes)
        m = float(dt.max())
        if m < thr:
            break
        y, x = np.unravel_index(int(dt.argmax()), dt.shape)
        w = min(320.0, m * 2.6 + 40.0)
        ang = rng.uniform(0, math.pi)
        d = np.array([math.cos(ang), math.sin(ang)]) * (w * rng.uniform(0.5, 0.9))
        t0 = rng.uniform(*window)
        plan._seed += 1
        st = Stroke(arc_pts((x - d[0], y - d[1]), (x + d[0], y + d[1]), rng.uniform(-40, 40)), (w * 0.8, w, w * 0.8),
                    t0, rng.uniform(0.07, 0.11), dry=0.3, pas=pas, seed=plan._seed, track=False)
        f, a, sh = st.raster()
        better = a < T[f]
        T[f[better]] = a[better]
        S[f[better]] = sh[better]
        n += 1
    print(f"  łatki: {n}, pokrycie {np.isfinite(T).mean():.4f}")


def splatter(plan: Plan, T, S, n_per, strokes=None):
    """Rozbryzg (warianty f): krople obok pociągnięcia i przed jego końcem, wydłużone w kierunku ruchu ręki."""
    rng = np.random.default_rng(plan.rng.integers(1 << 30))
    T2, S2 = T.reshape(H, W), S.reshape(H, W)
    for st in plan.strokes if strokes is None else strokes:
        for _ in range(n_per):
            i = int(rng.uniform(0.25, 1.0) * (len(st.pts) - 1))
            t, side = st.tan[i], rng.choice([-1.0, 1.0])
            half = float(st.width(np.array([st.arc[i] / st.L]))[0]) * 0.5
            off = half * rng.uniform(0.9, 1.0) + rng.exponential(45.0)
            c = st.pts[i] + np.array([-t[1], t[0]]) * side * off + t * rng.uniform(0.0, 120.0)
            rad = float(np.clip(rng.lognormal(1.45, 0.65), 2.0, 17.0))
            ln = rad * rng.uniform(1.0, 2.6)
            x0, x1 = max(0, int(c[0] - ln - 2)), min(W, int(c[0] + ln + 3))
            y0, y1 = max(0, int(c[1] - ln - 2)), min(H, int(c[1] + ln + 3))
            if x1 <= x0 or y1 <= y0:
                continue
            yy, xx = np.mgrid[y0:y1, x0:x1]
            a = (xx - c[0]) * t[0] + (yy - c[1]) * t[1]
            b = -(xx - c[0]) * t[1] + (yy - c[1]) * t[0]
            tm = float(st.time_at(st.arc[i])) + 0.02
            hit = ((a / ln) ** 2 + (b / rad) ** 2 < 1.0) & (T2[y0:y1, x0:x1] > tm)
            T2[y0:y1, x0:x1][hit] = tm
            S2[y0:y1, x0:x1][hit] = 0.75


def settle_local(T, end, seed, delay=(0.1, 0.26)):
    """Warianty e: prześwity domyka farba z sąsiednich pociągnięć chwilę po tym, jak pędzel przeszedł obok (nie na
    samym końcu animacji) – dziura osiada w czasie najpóźniejszej farby w promieniu ~70 px + opóźnienie z szumu."""
    holes = ~np.isfinite(T)
    if not holes.any():
        return
    Tm = np.where(np.isfinite(T), T, 0.0).reshape(H, W)
    small = Tm[::4, ::4]
    loc = ndimage.maximum_filter(small, size=25)
    loc = np.repeat(np.repeat(loc, 4, axis=0), 4, axis=1)[:H, :W].ravel()
    yy, xx = np.mgrid[0:H, 0:W]
    n = fbm(xx.ravel()[holes] / 60.0, yy.ravel()[holes] / 60.0, seed, 3)
    n = (n - n.min()) / max(1e-6, n.max() - n.min())
    T[holes] = np.minimum(loc[holes] + delay[0] + n * (delay[1] - delay[0]), end)


def settle_near(T, end, seed, delay, big_wait):
    """Warianty f: cienkie prześwity włosia dolewają się z najbliższej farby po `delay`, grube luki czekają do końca
    (domykają je poprawki albo następne pociągnięcie)."""
    holes = ~np.isfinite(T)
    if not holes.any():
        return
    dist, (iy, ix) = ndimage.distance_transform_edt(holes.reshape(H, W), return_indices=True)
    near = T.reshape(H, W)[iy, ix].ravel()[holes]
    d = dist.ravel()[holes]
    yy, xx = np.mgrid[0:H, 0:W]
    n = fbm(xx.ravel()[holes] / 60.0, yy.ravel()[holes] / 60.0, seed, 3)
    fill = near + delay[0] + n * (delay[1] - delay[0]) + np.clip((d - 6.0) / 20.0, 0.0, 1.0) * big_wait
    T[holes] = np.minimum(fill, end - 0.12 + n * 0.12)


def settle(T, window, seed):
    """Reszta (prześwity suchego pędzla, drobne dziury) – farba „osiada” na końcu, plamami szumu."""
    holes = ~np.isfinite(T)
    if not holes.any():
        return
    yy, xx = np.mgrid[0:H, 0:W]
    n = fbm(xx.ravel()[holes] / 90.0, yy.ravel()[holes] / 90.0, seed, 3)
    n = (n - n.min()) / max(1e-6, n.max() - n.min())
    T[holes] = window[0] + n * (window[1] - window[0])


def build(plan: Plan):
    print(f"wariant {plan.key}: {plan.duration} s")
    D = plan.duration
    main = [s for s in plan.strokes if s.pas == 2]
    under = [s for s in plan.strokes if s.pas == 1]
    T2, S2 = paint_pass(main, "przejście")
    if plan.meta.get("splat"):
        splatter(plan, T2, S2, plan.meta["splat"], main)
        settle_near(T2, plan.meta["settle"][1], 79, plan.meta["settle_delay"], plan.meta["big_wait"])
    elif plan.meta.get("settle_local"):  # warianty e: dziury domyka farba sąsiadów zaraz po przejściu pędzla
        settle_local(T2, plan.meta["settle"][1], 79, tuple(plan.meta.get("settle_delay", (0.1, 0.26))))
    else:
        fill_holes(plan, T2, S2, 2, plan.meta["fill"])
    settle(T2, plan.meta["settle"], 77)
    img = np.zeros((H, W, 3), np.uint8)
    v = np.round(np.clip(T2 / D, 0.0, 1.0) * 4095.0).astype(np.uint32)
    sh = np.round(np.clip(S2, 0.0, 1.0) * 15.0).astype(np.uint32)
    img[..., 0] = (v >> 4).reshape(H, W)
    img[..., 1] = (((v & 15) << 4) | sh).reshape(H, W)
    color = [s for s in plan.strokes if s.pas == 3]
    if color:  # warianty g: B + A – czas i włosie koloru
        T3, S3 = paint_pass(color, "kolor")
        splatter(plan, T3, S3, plan.meta["splat_c"], color)
        settle_near(T3, plan.meta["settle_c"][1], 83, (0.08, 0.2), 0.12)
        settle(T3, plan.meta["settle_c"], 81)
        T3 = np.maximum(T3, T2 + 0.1)  # kolor nigdy przed podmalówką
        c = np.round(np.clip(T3 / D, 0.0, 1.0) * 2047.0).astype(np.uint32)
        sh3 = np.round(np.clip(S3, 0.0, 1.0) * 15.0).astype(np.uint32)
        img = np.dstack([img, (255 - (((c & 7) << 4) | sh3)).astype(np.uint8).reshape(H, W)])
        img[..., 2] = (c >> 3).reshape(H, W)
        Image.fromarray((np.clip(T3 / D, 0, 1).reshape(H, W) * 255).astype(np.uint8)).resize((960, 540)).save(
            ROOT / f"art/previews/char_paint_time_{plan.key}_color.png")
    elif under:
        T1, _ = paint_pass(under, "podmalówka")
        ue = plan.meta["under_end"]
        fill_holes(plan, T1, np.zeros_like(T1), 1, [ue - 0.1, ue + 0.05])
        settle(T1, [ue, ue + 0.2], 78)
        img[..., 2] = np.round(np.clip(T1 / D, 0.0, 254.0 / 255.0) * 255.0).astype(np.uint8).reshape(H, W)
    else:
        img[..., 2] = 255
    OUT.mkdir(parents=True, exist_ok=True)
    # zapis przez plik tymczasowy: równoległy `--import` nie trafi na połowę PNG (inaczej .import ma valid=false)
    dst = OUT / f"char_paint_map_{plan.key}.png"
    tmp = OUT / f".{plan.key}.tmp"
    Image.fromarray(img).save(tmp, format="PNG", optimize=True)
    tmp.replace(dst)
    track = {"variant": plan.key, "duration": D, "size": [W, H],
             "strokes": [s.track_json() for s in plan.strokes if s.track]}
    track.update({k: v for k, v in plan.meta.items() if k not in ("under_end", "splat_c", "settle_c")})
    (OUT / f"char_paint_track_{plan.key}.json").write_text(json.dumps(track, separators=(",", ":")) + "\n")
    # podgląd mapy czasu (art/previews nie trafia do gry)
    prev = ROOT / "art/previews"
    prev.mkdir(parents=True, exist_ok=True)
    tm = (np.clip(T2 / D, 0, 1).reshape(H, W) * 255).astype(np.uint8)
    Image.fromarray(tm).resize((960, 540)).save(prev / f"char_paint_time_{plan.key}.png")


PLANS = {"a": plan_a, "b": plan_b, "b2": plan_b2, "c": plan_c, "d1": plan_d1, "d2": plan_d2,
         "d3": plan_d3, "d4": plan_d4, "e2a": plan_e2a, "e2b": plan_e2b, "e4a": plan_e4a, "e4b": plan_e4b,
         "f1": plan_f1, "f2": plan_f2, "f3": plan_f3, "g1": plan_g1, "g2": plan_g2, "g3": plan_g3}

if __name__ == "__main__":
    for k in (sys.argv[1:] or list(PLANS)):
        build(PLANS[k]())
