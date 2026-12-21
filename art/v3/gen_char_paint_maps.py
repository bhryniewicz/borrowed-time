#!/usr/bin/env python3
"""Mapa malowania ilustracji (21.12.2026, Grafik – ROBOCZE) – jedyny wariant h3 („wężykiem”, wybór autora).

Niewidzialna ręka maluje ilustrację (postać `char_screen_<id>`, mini art Kręgu…, 16:9) szerokim pędzlem w dwóch
przejściach: 5 pionowych pasów od lewej do prawej, na zmianę z góry na dół i z dołu do góry – najpierw cały obraz bez
koloru, potem tak samo kolor (całość 2,05 s). Jedna mapa dla wszystkich ilustracji.

Każde pociągnięcie: krzywa Béziera 3. stopnia, profil szerokości (nacisk → pełny → zwężenie), czas z wygładzeniem
(przyspiesza i hamuje), czoło zaokrąglone (środek włosia pierwszy), włosie = profil 1D w poprzek pociągnięcia
(smugi wzdłuż ruchu), brzeg rozpada się na pasma włosia, suchy pędzel na końcu (słabe włosie przestaje kłaść farbę –
prześwity, które chwilę później domyka farba z sąsiedztwa), rozbryzg kropel obok pociągnięcia.

Wyjście (assets/sprites/characters/paint/):
  char_paint_map_h3.png – RGBA, piksel 1:1 z ilustracją, czytany w shaderze texelFetch (bez filtrowania):
    R + G>>4 – czas dotarcia farby w pierwszym przejściu, 12 bit: (R·16 + G div 16) / 4095 · duration,
    G & 15   – cień włosia 0…15 (smugi wzdłuż pociągnięcia),
    B + A    – kolor: czas 11 bit = B·8 + a div 16, włosie a & 15, gdzie a = 255 − A (A ≥ 128 – import nie rusza RGB).
  char_paint_track_h3.json – czas trwania, parametry farby i ścieżki pociągnięć (końcówka pędzla w grze).
Użycie: python3 art/v3/gen_char_paint_maps.py
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/characters/paint"
W, H = 1920, 1080
KEY = "h3"
DURATION = 2.05
GRAY_END = 1.18            # koniec szarości
COLOR_SPAN = (0.98, 1.8)   # kolor zaczyna się, zanim szarość dojedzie do prawej
SPLAT_GRAY, SPLAT_COLOR = 26, 14  # krople na pociągnięcie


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
    def __init__(self, pts, w, t0, dur, *, seed, pas, dry=0.62, dry_from=0.42, dry_all=0.1, ease_a=1.35,
                 front=0.4, lag=0.06, strands=0.46):
        self.p = np.array(pts, dtype=np.float64)
        self.w = w  # (start, środek, koniec)
        self.t0, self.dur = t0, dur
        self.dry, self.dry_from, self.dry_all = dry, dry_from, dry_all
        self.ease_a, self.pas, self.seed = ease_a, pas, seed
        self.front, self.lag = front, lag
        self.strands = strands  # szerokość brzegu, który rozpada się na pasma włosia wzdłuż ruchu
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
        # poszarpana krawędź (osobno z każdej strony), brzeg w pasmach włosia
        side = np.where(u > 0, 0.0, 31.0)
        en = fbm(s / 46.0 + side, side, self.seed + 9, 2)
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


def arc_pts(a, b, bow):
    """Lekki łuk od a do b: punkty kontrolne odsunięte w bok o `bow` (px)."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    n = np.array([-d[1], d[0]]) / max(1e-6, np.linalg.norm(d))
    return [a, a + d * 0.30 + n * bow, a + d * 0.70 + n * bow * 0.85, b]


# ---------------------------------------------------------------- układ pociągnięć

def snake(rng: np.random.Generator, seed: int, pas: int) -> list[Stroke]:
    """5 pionowych pasów obok siebie od lewej do prawej, na zmianę w dół i w górę (czasy umowne – skaluje `plan`)."""
    items = []
    for k in range(5):
        x = 160 + 400 * k + rng.uniform(-14, 14)
        w = rng.uniform(580, 630)
        a, b = (x + rng.uniform(-10, 10), -70), (x + rng.uniform(-10, 10), 1230)
        if k % 2:
            a, b = (b[0], H + 70), (a[0], -150)
        items.append((a, b, rng.uniform(-7, 7), (w * 0.94, w, w * 0.88)))
    out, t, dur = [], 0.0, 0.3
    for i, (a, b, bow, w) in enumerate(items):
        out.append(Stroke(arc_pts(a, b, bow), w, t, dur, seed=seed + 1 + i, pas=pas))
        t = t + dur - dur * 0.12  # następny pas rusza tuż przed końcem poprzedniego
    rng.random(5)  # ustawia strumień jak przy wyborze autora – rozbryzg losuje dalej z tego samego generatora
    return out


def plan() -> tuple[np.random.Generator, list[Stroke], list[Stroke]]:
    rng = np.random.default_rng(109)
    gray = snake(rng, 109000, 2)
    color = snake(np.random.default_rng(109), 109500, 3)  # ta sama ręka, inne włosie
    k = GRAY_END / max(s.t0 + s.dur for s in gray)
    for s in gray:
        s.t0 *= k
        s.dur *= k
    c0, c1 = COLOR_SPAN
    k = (c1 - c0) / max(s.t0 + s.dur for s in color)
    for s in color:
        s.t0 = c0 + s.t0 * k
        s.dur *= k
        s.lag *= 0.6
    return rng, gray, color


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


def splatter(rng, T, S, strokes, n_per):
    """Rozbryzg: krople obok pociągnięcia i przed jego końcem, wydłużone w kierunku ruchu ręki."""
    rng = np.random.default_rng(rng.integers(1 << 30))
    T2, S2 = T.reshape(H, W), S.reshape(H, W)
    for st in strokes:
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


def settle_near(T, end, seed, delay, big_wait):
    """Cienkie prześwity włosia dolewają się z najbliższej farby po `delay`, grube luki czekają do końca
    (domyka je następne pociągnięcie)."""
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


def pack(T, S, bits):
    """Czas (`bits` bitów, ułamek DURATION) i włosie (4 bity) jako liczby całkowite."""
    t = np.round(np.clip(T / DURATION, 0.0, 1.0) * float((1 << bits) - 1)).astype(np.uint32)
    return t, np.round(np.clip(S, 0.0, 1.0) * 15.0).astype(np.uint32)


def main() -> None:
    rng, gray, color = plan()
    T2, S2 = paint_pass(gray, "szarość")
    splatter(rng, T2, S2, gray, SPLAT_GRAY)
    settle_near(T2, GRAY_END + 0.22, 79, (0.12, 0.26), 0.2)
    T3, S3 = paint_pass(color, "kolor")
    splatter(rng, T3, S3, color, SPLAT_COLOR)
    settle_near(T3, DURATION - 0.1, 83, (0.08, 0.2), 0.12)
    T3 = np.maximum(T3, T2 + 0.1)  # kolor nigdy przed szarością
    v, sh = pack(T2, S2, 12)
    c, sh3 = pack(T3, S3, 11)
    img = np.stack([v >> 4, ((v & 15) << 4) | sh, c >> 3, 255 - (((c & 7) << 4) | sh3)], axis=1)
    OUT.mkdir(parents=True, exist_ok=True)
    # zapis przez plik tymczasowy: równoległy `--import` nie trafi na połowę PNG (inaczej .import ma valid=false)
    tmp = OUT / f".{KEY}.tmp"
    Image.fromarray(img.astype(np.uint8).reshape(H, W, 4)).save(tmp, format="PNG", optimize=True)
    tmp.replace(OUT / f"char_paint_map_{KEY}.png")
    track = {"duration": DURATION, "strokes": [s.track_json() for s in gray + color],
             "ui_at": round(COLOR_SPAN[1] + 0.02, 3), "wet": 0.34, "wet_gain": 0.95, "soft": 0.03,
             "tip_strength": 0.35, "under_px": 480}
    (OUT / f"char_paint_track_{KEY}.json").write_text(json.dumps(track, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    main()
