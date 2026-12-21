#!/usr/bin/env python3
"""LOGO „UNDEVIL INC.” – trzy robocze warianty (Grafik, 21.12.2026, życzenie autora: „nabity na ekran
główny, ale to nie pieczątka, tylko już logo”).

ROBOCZE (status placeholder) – znak generowany skryptem, bez cudzych marek. Fonty OFL z art/v3/src/fonty_proba/.
  a – ODPIŁOWANY RÓG (polecany): masywny kuty napis (Anton), litera U ma rogi – prawy odpiłowany zielonym cięciem;
      pod spodem belka z wyciętym INC.;
  b – PIĘTNO: napis gotycki (Grenze Gotisch 900) wypalony żarem w ramce druku, u góry przekreślony pentagram;
  c – SZYLD: emaliowana blacha z nitami, tarcza z przekreślonym kozłem, litery Archivo Black, zielone pole INC.
Każdy: `logo-<w>.png` (1240×440, RGBA) i `logo-<w>-glow.png` (RGB na czerni, blend ADD: żar uderzenia / łuna).
`logo-cracks.png` – pęknięcia muru pod znakiem (RGBA, pojawiają się przy uderzeniu).

Uruchom: python3 art/v3/gen_menu_logo.py   Wynik: assets/ui/logo/
"""
import math
import os

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
FONTS = os.path.join(HERE, "src", "fonty_proba")
OUT = os.path.join(REPO, "assets", "ui", "logo")
W, H = 1240, 440
S = 2  # nadpróbkowanie
GRACE = np.array((154, 211, 127), np.float32)


# --- narzędzia ---

def noise(scale: float, seed: int, w: int = W * S, h: int = H * S) -> np.ndarray:
    r = np.random.default_rng(seed)
    g = r.random((int(h / scale) + 4, int(w / scale) + 4)).astype(np.float32)
    big = cv2.resize(g, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
    return np.clip(big[:h, :w], 0, 1)


def fbm(scale: float, seed: int, octaves: int = 4, w: int = W * S, h: int = H * S) -> np.ndarray:
    v, a, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    for k in range(octaves):
        v += a * noise(max(1.5, scale / 2 ** k), seed + 31 * k, w, h)
        tot += a
        a *= 0.55
    return v / tot


def canvas() -> tuple:
    im = Image.new("L", (W * S, H * S), 0)
    return im, ImageDraw.Draw(im)


def arr(im: Image.Image) -> np.ndarray:
    return np.asarray(im, np.float32) / 255.0


def blur(m: np.ndarray, r: float) -> np.ndarray:
    return cv2.GaussianBlur(m, (0, 0), r)


def P(pts: list) -> list:
    return [(x * S, y * S) for x, y in pts]


def text_mask(txt: str, font: str, box: tuple, weight: int = 0, track: float = 0.0) -> np.ndarray:
    """Napis wpasowany DOKŁADNIE w prostokąt `box` (x0, y0, x1, y1 – px gry)."""
    f = ImageFont.truetype(os.path.join(FONTS, font), 600)
    if weight:
        f.set_variation_by_axes([weight])
    x, big = 40.0, Image.new("L", (6400, 1000), 0)
    d = ImageDraw.Draw(big)
    for ch in txt:
        d.text((x, 80), ch, font=f, fill=255)
        x += f.getlength(ch) + track
    big = big.crop(big.getbbox())
    x0, y0, x1, y1 = [round(v * S) for v in box]
    out = Image.new("L", (W * S, H * S), 0)
    out.paste(big.resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0))
    return arr(out)


def worn(m: np.ndarray, seed: int, amt: float = 3.0, chips: float = 0.0) -> np.ndarray:
    """Nierówna krawędź (odlew / uderzenia) i wyszczerbienia."""
    dx = (fbm(26, seed) - 0.5) * 2 * amt * S
    dy = (fbm(26, seed + 7) - 0.5) * 2 * amt * S
    y, x = np.mgrid[0:H * S, 0:W * S].astype(np.float32)
    m = cv2.remap(m, x + dx, y + dy, cv2.INTER_LINEAR)
    if chips > 0:
        dist = cv2.distanceTransform((m > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
        n = fbm(34, seed + 13, 5)
        bite = np.clip((n - (1 - chips)) * 14, 0, 1) * np.clip(1 - dist / (15 * S), 0, 1)
        m = m * (1 - np.clip(bite * 1.6, 0, 1))
    return np.clip((blur(m, 1.0) - 0.5) * 3 + 0.5, 0, 1)


def relief(m: np.ndarray, bevel: float, seed: int, rough: float = 0.5) -> tuple:
    """Płaskorzeźba z maski: (światło −1..1, blik 0..1). Światło z lewej-góry."""
    dist = cv2.distanceTransform((m > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    t = np.clip(dist / (bevel * S), 0, 1)
    hgt = np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * bevel * S * 0.8
    hgt = blur(hgt, 1.6) + (fbm(46, seed, 4) - 0.5) * 9 * rough * S + (noise(5, seed + 3) - 0.5) * 0.5 * rough * S
    gx, gy = cv2.Sobel(hgt, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(hgt, cv2.CV_32F, 0, 1, ksize=3) / 8
    nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1)
    lx, ly, lz = -0.45, -0.68, 0.58
    lit = (-gx * lx - gy * ly + lz) * nz
    spec = np.clip((-gx * -0.32 - gy * -0.5 + 0.8) * nz, 0, 1) ** 26
    return lit - lz, spec


def ramp(v: np.ndarray, stops: list) -> np.ndarray:
    xs = [s[0] for s in stops]
    return np.stack([np.interp(v, xs, [s[1][c] for s in stops]) for c in range(3)], -1).astype(np.float32)


class Layer:
    """Kolor + alfa (składanie warstw „over”, bez premultiply na wejściu)."""

    def __init__(self) -> None:
        self.c = np.zeros((H * S, W * S, 3), np.float32)
        self.a = np.zeros((H * S, W * S), np.float32)

    def put(self, col, m: np.ndarray) -> None:
        col = np.broadcast_to(np.asarray(col, np.float32), self.c.shape)
        a = m + self.a * (1 - m)
        k = np.divide(m, a, out=np.zeros_like(a), where=a > 1e-5)[..., None]
        self.c = self.c * (1 - k) + col * k
        self.a = a

    def save(self, name: str) -> None:
        pm = np.dstack([self.c * self.a[..., None], self.a * 255.0])
        pm = cv2.resize(pm, (W, H), interpolation=cv2.INTER_AREA)
        al = pm[..., 3:4] / 255.0
        rgb = np.divide(pm[..., :3], al, out=np.zeros_like(pm[..., :3]), where=al > 1e-4)
        # wygładzenie pędzla: faktura zlewa się w plamy farby, krawędzie zostają (jak ilustracje postaci)
        rgb = cv2.edgePreservingFilter(np.clip(rgb, 0, 255).astype(np.uint8), flags=1, sigma_s=7, sigma_r=0.22)
        out = np.clip(np.dstack([rgb, pm[..., 3]]), 0, 255).astype(np.uint8)
        Image.fromarray(out, "RGBA").save(os.path.join(OUT, name), optimize=True)


def save_glow(rgb: np.ndarray, name: str) -> None:
    out = cv2.resize(rgb, (W, H), interpolation=cv2.INTER_AREA)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name), optimize=True)


def grow(m: np.ndarray, r: float) -> np.ndarray:
    k = int(r * S) * 2 + 1
    return cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))


def drop(L: Layer, m: np.ndarray, dx: float, dy: float, r: float, a: float) -> None:
    M = np.array([[1, 0, dx * S], [0, 1, dy * S]], np.float32)
    sh = cv2.warpAffine(blur(m, r * S), M, (W * S, H * S))
    L.put((5, 3, 7), np.clip(sh * a, 0, 1))


IRON = [(-0.9, (9, 8, 12)), (-0.3, (30, 27, 36)), (0.0, (62, 57, 70)), (0.25, (108, 99, 114)), (0.6, (196, 182, 190))]
BONE = [(-0.9, (30, 20, 30)), (-0.35, (78, 60, 74)), (0.0, (164, 140, 146)), (0.2, (208, 184, 186)),
        (0.6, (250, 232, 226))]


# --- znak: głowa rogatego ---

def bez(p0, p1, p2, p3, n: int = 28) -> list:
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c, e = (1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + e * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + e * p3[1]))
    return out


def goat(cx: float, cy: float, k: float) -> np.ndarray:
    """Głowa kozła: dwa rogi, uszy, klin pyska z wyciętymi oczami. Wysokość ok. 2·k."""
    im, d = canvas()

    def q(pts, side=1):
        return P([(cx + side * x * k, cy + y * k) for x, y in pts])
    for s in (-1, 1):
        horn = bez((0.10, -0.26), (0.24, -0.86), (0.60, -1.04), (0.98, -0.94)) + \
            bez((0.98, -0.94), (0.78, -0.74), (0.70, -0.42), (0.40, -0.14))
        d.polygon(q(horn, s), fill=255)
        d.polygon(q([(0.34, -0.10), (0.86, -0.02), (0.60, 0.18), (0.34, 0.14)], s), fill=255)
        d.polygon(q([(0, -0.28), (0.40, -0.20), (0.36, 0.16), (0.20, 0.66), (0.10, 0.98), (0, 1.04)], s), fill=255)
    for s in (-1, 1):
        d.polygon(q([(0.09, 0.12), (0.31, -0.05), (0.27, 0.10), (0.15, 0.19)], s), fill=0)
        d.polygon(q([(0.03, 0.74), (0.11, 0.66), (0.08, 0.80)], s), fill=0)
    return arr(im)


def poly(pts: list, hole: list = None) -> np.ndarray:
    im, d = canvas()
    d.polygon(P(pts), fill=255)
    if hole:
        d.polygon(P(hole), fill=0)
    return arr(im)


def band(ax, ay, bx, by, w) -> np.ndarray:
    L_ = math.hypot(bx - ax, by - ay)
    nx, ny = -(by - ay) / L_ * w / 2, (bx - ax) / L_ * w / 2
    return poly([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)])


def shield(cx, cy, hw, hh, c) -> list:
    """Tarcza urzędowa: prostokąt o ściętych górnych rogach, dół w klin."""
    return [(cx - hw + c, cy - hh), (cx + hw - c, cy - hh), (cx + hw, cy - hh + c), (cx + hw, cy + hh * 0.42),
            (cx, cy + hh), (cx - hw, cy + hh * 0.42), (cx - hw, cy - hh + c)]


def green_metal(m: np.ndarray, seed: int) -> np.ndarray:
    lit, spec = relief(m, 7, seed, 0.5)
    g = ramp(lit, [(-0.9, (20, 34, 20)), (-0.3, (58, 92, 50)), (0.0, (126, 180, 102)), (0.25, (168, 222, 140)),
                   (0.6, (226, 250, 206))])
    return g * (0.78 + 0.4 * fbm(16, seed + 2))[..., None]


# --- A: odpiłowany róg ---

def horned_u(x0: float, x1: float, y0: float, yb: float, st: float, tip: float) -> tuple:
    """Litera U z rogami: (trzon, lewy róg, kikut prawego, odcięty czubek, cięcie). `st` – grubość trzonu."""
    im, d = canvas()
    r = (x1 - x0) * 0.42
    d.rounded_rectangle([x0 * S, (y0 - 30) * S, x1 * S, yb * S], radius=r * S, fill=255)
    d.rectangle([x0 * S, (y0 - 30) * S, x1 * S, (yb - r) * S], fill=255)
    d.rounded_rectangle([(x0 + st) * S, (y0 - 90) * S, (x1 - st) * S, (yb - st * 0.92) * S], radius=(r - st * 0.6) * S,
                        fill=0)
    d.rectangle([0, 0, W * S, (y0 - 1) * S], fill=0)
    u = arr(im)
    h = y0 - tip

    def horn(ax: float, s: int) -> list:
        return bez((ax, y0), (ax - s * 14, y0 - h * 0.42), (ax + s * 4, y0 - h * 0.78), (ax + s * (st + 20), tip)) + \
            bez((ax + s * (st + 20), tip), (ax + s * st * 0.72, y0 - h * 0.62), (ax + s * st * 0.82, y0 - h * 0.3),
                (ax + s * st, y0))
    left, right = poly(horn(x0, 1)), poly(horn(x1, -1))
    ya, yb2 = y0 - h * 0.30, y0 - h * 0.52
    cutb = band(x1 - st - 34, ya + 6, x1 + 40, yb2, 13)
    above = poly([(x1 - st - 34, ya + 6), (x1 + 40, yb2), (x1 + 40, 0), (x1 - 190, 0)])
    stub = np.clip(right - above - grow(cutb, 2), 0, 1)
    M = cv2.getRotationMatrix2D(((x1 - 14) * S, (y0 - h * 0.5) * S), -27, 1.0)
    M[0, 2] += 36 * S
    M[1, 2] -= 4 * S
    piece = cv2.warpAffine(np.clip(right * above - grow(cutb, 2), 0, 1), M, (W * S, H * S))
    return u, left, stub, piece, cutb


def logo_a() -> None:
    L = Layer()
    u, left, stub, piece, cutb = horned_u(34, 212, 128, 344, 62, 22)
    rest = text_mask("NDEVIL", "Anton-Regular.ttf", (232, 112, 1206, 344), track=16)
    bar = poly([(34, 362), (1206, 362), (1206, 418), (54, 418), (34, 398)])
    inc = text_mask("INC.", "Anton-Regular.ttf", (1040, 367, 1192, 413), track=60)
    rules = np.maximum(poly([(62, 380), (1020, 380), (1020, 385), (62, 385)]),
                       poly([(62, 394), (1020, 394), (1020, 399), (62, 399)]))
    bar = worn(np.clip(bar - inc - rules, 0, 1), 5, 0.8, 0.2)
    word = worn(np.maximum.reduce([u, left, stub, rest]), 3, 1.3, 0.3)
    piece, cutb = worn(piece, 8, 0.8, 0.2), worn(cutb, 21, 0.8, 0.2)
    solid = np.maximum.reduce([word, bar, piece, cutb, inc])
    back = worn(grow(np.maximum.reduce([word, bar, inc, rules]), 9), 33, 1.0)
    drop(L, np.maximum(back, grow(piece, 3)), 10, 16, 9, 0.85)
    # żelazny podkład – odlew, na którym siedzą litery
    lit, spec = relief(back, 9, 40, 0.8)
    L.put(ramp(lit * 0.9 - 0.16, IRON) * 0.72 + spec[..., None] * 34, back)
    drop(L, np.maximum.reduce([word, bar, piece]), 5, 8, 3, 0.95)
    y = np.linspace(0, 1, H * S, dtype=np.float32)[:, None]
    grime = np.clip((fbm(60, 71, 5) - 0.47) * 4, 0, 1)
    # krew: zebrana u dołu liter, spływa zaciekami (szum rozciągnięty w pionie); na belce tylko plamy
    run = cv2.resize(fbm(26, 91, 4)[:H * S // 5], (W * S, H * S), interpolation=cv2.INTER_CUBIC)
    blood = np.clip((run - 0.80 + 0.36 * np.clip(y * 1.6 - 0.32, 0, 1) ** 1.6) * 9, 0, 1) * 0.8
    for m, sd, b in ((word, 52, 1.0), (bar, 54, 0.45), (piece, 56, 0.0)):
        lit, spec = relief(m, 13 if m is word else 8, sd, 0.55)
        col = ramp(lit, BONE) * (1.0 - 0.42 * grime * np.clip(0.4 + y, 0, 1))[..., None]
        k = (blood * b)[..., None]
        col = col * (1 - k) + ramp(lit, [(-0.9, (18, 4, 7)), (0, (100, 18, 22)), (0.6, (180, 56, 50))]) * k
        L.put(col + spec[..., None] * 40, m)
    L.put((14, 9, 14), grow(inc, 1) * 0.92)
    drop(L, cutb, 4, 7, 3, 0.9)
    L.put(green_metal(cutb, 60), cutb)
    L.save("logo-a.png")
    hot = blur(solid, 14) * 0.5 + blur(solid, 3) * 0.6
    g = hot[..., None] * np.array((255, 176, 150), np.float32) * 0.5
    save_glow(g + (blur(cutb, 12) * 0.9)[..., None] * GRACE * 0.8, "logo-a-glow.png")


# --- B: piętno ---

def logo_b() -> None:
    L = Layer()
    cx = 620
    word = text_mask("UNDEVIL", "GrenzeGotisch[wght].ttf", (88, 104, 1152, 330), 900, track=22)
    inc = text_mask("INC.", "GrenzeGotisch[wght].ttf", (520, 348, 724, 430), 900, track=60)
    px, py, pr = cx, 52, 48
    pts = [(px + pr * math.sin(math.pi + 2 * math.pi * i / 5), py - pr * math.cos(math.pi + 2 * math.pi * i / 5))
           for i in range(5)]
    im, d = canvas()
    for i in range(5):
        d.line(P([pts[i], pts[(i + 2) % 5]]), fill=255, width=8 * S)
    star = arr(im)
    im, d = canvas()
    for x0, y0, x1, y1, w in ((24, 34, 1216, 392, 12), (44, 54, 1196, 372, 4)):
        d.rectangle([x0 * S, y0 * S, x1 * S, y1 * S], outline=255, width=w * S)
    d.rectangle([492 * S, 340 * S, 752 * S, 440 * S], fill=0)
    d.rectangle([(px - 74) * S, 0, (px + 74) * S, 70 * S], fill=0)
    frame = arr(im)
    halo = grow(word, 9)
    frame = np.clip(frame - halo, 0, 1)
    brand = np.maximum.reduce([worn(word, 4, 2.4, 0.3), worn(frame, 6, 2.0, 0.34), worn(star, 8, 0.6, 0.0),
                               worn(inc, 10, 0.8, 0.0)])
    # osmalenie wokół piętna
    soot = np.clip(blur(grow(brand, 7), 11) * 1.25 * (0.6 + 0.7 * fbm(40, 12)), 0, 1)
    L.put((7, 4, 7), soot * 0.92)
    dist = cv2.distanceTransform((brand > 0.5).astype(np.uint8), cv2.DIST_L2, 5) / S
    n = fbm(18, 22, 5)
    big = fbm(120, 23, 3)
    # żar siedzi przy krawędzi, środek kreski zwęglony; siatka pęknięć w węglu
    edge = np.exp(-((dist - 2.5) / 4.0) ** 2)
    crack = np.clip(1 - np.abs(fbm(30, 25, 4) - 0.5) * 26, 0, 1)
    heat = np.clip(edge * (0.62 + 0.8 * big) + crack * (0.2 + 0.75 * big) * 0.8 + (n - 0.5) * 0.35, 0, 1.15)
    col = ramp(heat, [(0, (22, 11, 13)), (0.3, (74, 16, 14)), (0.55, (172, 36, 20)), (0.78, (240, 104, 42)),
                      (1.0, (255, 206, 128)), (1.15, (255, 240, 206))])
    lit, _ = relief(1 - brand, 5, 30, 0.4)
    L.put(col * (0.9 + 0.35 * np.clip(lit, -0.6, 0.6))[..., None], brand)
    # zielone cięcie firmy: przekreślony pentagram
    for ln in (band(px - 70, py + 30, px + 70, py - 26, 11),):
        drop(L, ln, 2, 3, 3, 0.9)
        L.put(green_metal(ln, 44), ln)
    L.save("logo-b.png")
    h = brand * np.clip(heat, 0, 1)
    g = blur(h, 22)[..., None] * np.array((255, 70, 30), np.float32) * 0.85 + \
        blur(h, 5)[..., None] * np.array((255, 130, 60), np.float32) * 0.55
    save_glow(g, "logo-b-glow.png")


# --- C: szyld ---

def logo_c() -> None:
    L = Layer()
    plate = [(40, 40), (1200, 40), (1224, 64), (1224, 376), (1200, 400), (40, 400), (16, 376), (16, 64)]
    pm = poly(plate)
    ex, ey = 154, 214
    letters = text_mask("UNDEVIL", "ArchivoBlack-Regular.ttf", (292, 126, 1170, 288), track=8)
    ring = poly(shield(ex, ey, 108, 146, 26), shield(ex, ey, 94, 129, 21))
    slash = worn(band(ex - 116, ey + 84, ex + 116, ey - 92, 20), 21, 0.8, 0.2)
    emblem = np.clip(np.maximum(ring, goat(ex, ey + 12, 88)) - grow(slash, 5), 0, 1)
    paint = np.maximum(letters, emblem)
    grn = poly([(292, 312), (1170, 312), (1170, 362), (292, 362)])
    inc = text_mask("INC.", "ArchivoBlack-Regular.ttf", (1056, 321, 1154, 353), track=30)
    pm = worn(pm, 2, 1.0, 0.22)
    drop(L, pm, 9, 15, 9, 0.85)
    lit, spec = relief(pm, 10, 12, 0.7)
    enamel = ramp(lit, [(-0.9, (8, 7, 11)), (0, (38, 31, 46)), (0.3, (74, 62, 84)), (0.7, (150, 132, 152))])
    L.put(enamel + spec[..., None] * 26, pm)
    im, d = canvas()
    d.polygon(P([(48, 52), (1192, 52), (1212, 72), (1212, 368), (1192, 388), (48, 388), (28, 368), (28, 72)]),
              outline=255, width=4 * S)
    L.put((150, 122, 128), arr(im) * pm * 0.75 * np.clip(fbm(30, 17) * 2.2 - 0.35, 0, 1))
    # farba: kość na emalii, odpryski do ciemnej blachy i rdza
    chip = np.clip((fbm(46, 81, 6) - 0.655) * 18, 0, 1)
    allp = paint
    lit, spec = relief(allp, 6, 90, 0.35)
    L.put((12, 9, 14), np.clip(grow(paint, 3) * 0.75, 0, 1))
    y = np.linspace(0, 1, H * S, dtype=np.float32)[:, None]
    L.put(ramp(lit, BONE) * (1.02 - 0.24 * y)[..., None] + spec[..., None] * 24, allp * (1 - chip * 0.85))
    lit, spec = relief(grn, 5, 95, 0.4)
    L.put(green_metal(grn, 97) * 0.94, np.clip(grn * (1 - chip * 0.8), 0, 1))
    L.put((18, 24, 18), inc)
    drop(L, slash, 3, 5, 3, 0.9)
    L.put(green_metal(slash, 62), slash)
    rust = np.clip((fbm(70, 101, 5) - 0.60) * 7, 0, 1) * pm * (1 - 0.7 * allp)
    L.put(ramp(fbm(9, 102), [(0, (44, 14, 14)), (0.5, (92, 34, 24)), (1, (150, 70, 44))]), rust * 0.55)
    for nx, ny in ((50, 74), (1190, 74), (50, 366), (1190, 366), (740, 66)):
        im, d = canvas()
        d.ellipse([(nx - 9) * S, (ny - 9) * S, (nx + 9) * S, (ny + 9) * S], fill=255)
        r = arr(im)
        drop(L, r, 2, 3, 2, 0.9)
        lit, spec = relief(r, 8, nx, 0.2)
        L.put(ramp(lit, IRON) + spec[..., None] * 60, r)
    L.save("logo-c.png")
    g = (blur(allp, 14) * 0.4 + blur(allp, 3) * 0.35)[..., None] * np.array((255, 196, 176), np.float32)
    save_glow(g * 0.75 + (blur(np.maximum(grn, slash), 14) * 0.8)[..., None] * GRACE * 0.7, "logo-c-glow.png")


# --- pęknięcia muru ---

def cracks() -> None:
    cw, ch = 1680, 760
    im = Image.new("L", (cw * S, ch * S), 0)
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(77)

    def grow_crack(x, y, a, ln, w, depth=0):
        a0 = a
        for _ in range(int(ln / 22)):  # łamana kamienia: ostre załamania wokół stałego kierunku
            a = a0 + r.uniform(-0.75, 0.75)
            step = r.uniform(12, 32)
            nx, ny = x + math.cos(a) * step, y + math.sin(a) * step
            d.line([(x * S, y * S), (nx * S, ny * S)], fill=255, width=max(1, int(w * S)))
            x, y, w = nx, ny, w * 0.86
            if depth < 2 and r.random() < 0.13:
                grow_crack(x, y, a + r.choice([-1, 1]) * r.uniform(0.5, 1.0), ln * 0.45, w * 0.7, depth + 1)
    for i in range(26):
        a = 2 * math.pi * (i + r.uniform(-0.3, 0.3)) / 26
        # start na obrysie znaku, dalej na zewnątrz
        if abs(math.sin(a)) < 0.42:  # boki znaku wystają poza mur – bez pęknięć w powietrzu
            continue
        rx, ry = 540, 150
        grow_crack(cw / 2 + math.cos(a) * rx, ch / 2 + math.sin(a) * ry, math.atan2(math.sin(a) * 1.1, math.cos(a)),
                   r.uniform(110, 240), r.uniform(5.0, 10.0))
    m = np.asarray(im, np.float32) / 255.0
    m = blur(m, 0.8)
    lip = np.clip(np.roll(np.roll(m, 3 * S // 2, 0), 3 * S // 2, 1) - m, 0, 1)
    # w dole pęknięcia kończą się na obramieniu bramy (nie wchodzą w jej czarne wnętrze)
    m *= np.clip((680 - np.arange(ch * S, dtype=np.float32) / S) / 14, 0, 1)[:, None]
    lip *= m.max(axis=1, keepdims=True) > 0
    a = np.maximum(m * 0.95, lip * 0.5)
    k = np.divide(m * 0.95, a, out=np.zeros_like(a), where=a > 1e-4)[..., None]
    col = np.array((6, 4, 8), np.float32) * k + np.array((122, 104, 132), np.float32) * (1 - k)
    out = cv2.resize(np.dstack([col, a * 255]), (cw, ch), interpolation=cv2.INTER_AREA)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "logo-cracks.png"),
                                                                         optimize=True)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    logo_a()
    logo_b()
    logo_c()
    cracks()
    print("logo:", OUT)


if __name__ == "__main__":
    main()
