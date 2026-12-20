#!/usr/bin/env python3
"""Komunikat po 3 czaszkach v5 – „OSTATECZNA PRÓBA / CIĄGNIJ WAJCHĘ” (EN „FINAL TRIAL / PULL THE LEVER”), 18.12.2026.

Uwaga autora do v4 (kartusz-ilustracja): „wygląda okropnie; dostosuj bardziej pod vibe całej gry, może być bardziej
jak z tym anime; nie na cały ekran; ma być fancy”. v5 = ta sama rodzina co Wielki Strzał v2 (strzal_v2/): anime
CUT-IN – ukośny klin czerni i bordo wcinający się błyskiem cięcia, linie pędu, czaszki v1 wjeżdżające z impetem,
napis krojem Wielkiego Strzału (pochylony, kolce) wbijany litera po literze z echem konturu, iskry i krople krwi.

ŚCIŚLE 21 tokenów palety (assets/palette/tokens.json): każdy nieprzezroczysty piksel = token, alfa tylko 0/255,
cieniowanie płaskimi plamami (cel-shading) i rastrem z tokenów. „Mniej pikselowo” = wysoka rozdzielczość
(display_scale 1, rysunek wektorowy rasteryzowany do ostrych krawędzi), nie rozmycie. Filtr: nearest (ds 1).

Wynik: v5/tasmy/*.png (atlasy przyciętych klatek), v5/tasmy_v5.json (kontrakt maszynowy), v5/preview_{pl,en}.mp4,
v5/sheet_v5.png. Kontrakt słowny: README.md (sekcja v5). Wnoszenie: reels_bonus_wnies.py --only-banner --assets.
Uruchom: python3 gen_v5.py [--no-preview] [--sheet <png>] [--gif <gif>]
gen.py (v1), gen_v2.py (v2/v3), gen_v4.py (v4) zostają – historyczne.
"""
import hashlib
import json
import math
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "strzal_v2"))
import font as wsfont  # noqa: E402  krój Wielkiego Strzału v2 – definicje liter (wielokąty)

OUT = os.path.join(HERE, "v5")
TAPES = os.path.join(OUT, "tasmy")
CW, CH = 1000, 540                     # płótno komunikatu (px ekranu, ds 1)
AX, AY = 500, 270                      # zaczep = środek klina C
SCREEN = (700, 470)                    # C na ekranie przy polu gry 0..1401
ROT = math.radians(-3.0)               # przechył całego cut-inu (w prawo w górę)
SHEAR = 0.25                           # pochylenie liter (jak Wielki Strzał)
TEXT = {"pl": ("OSTATECZNA", "PRÓBA", "CIĄGNIJ WAJCHĘ"), "en": ("FINAL", "TRIAL", "PULL THE LEVER")}
SMALL_U = {"pl": 4.7, "en": 6.4}       # px na jednostkę kroju (wersalik = 8 j.)
BIG_U = 11.6
SUB_U = 2.75
SKX, SKY = 322, 4                      # środek czaszki (bez przechyłu) względem C
SKW, SKH, SAX, SAY = 330, 270, 215, 150   # płótno warstwy czaszki i jej zaczep (= środek czaszki)
SK_SC = 3.05                           # skala czaszki v1 (siatka 40×46)

# ------------------------------------------------------------------ paleta: indeksy tokenów
_tok = json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json"), encoding="utf-8"))["color"]["tokens"]
NAMES = [t["name"] for t in _tok if t["value"].startswith("#")]
LUT = np.zeros((len(NAMES) + 1, 4), np.uint8)
I = {}
for k, t in enumerate([t for t in _tok if t["value"].startswith("#")]):
    v = t["value"].lstrip("#")
    LUT[k + 1] = [int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16), 255]
    I[t["name"]] = k + 1
INK, VD, IRON, VOID, VOID2, PANEL, ASH = (I[n] for n in ("ink", "void-deep", "iron-shadow", "void", "void-2", "panel",
                                                          "ash-light"))
SCABD, SCABK, SCAB, BLOOD, ALARM = (I[n] for n in ("scab-deep", "scab-dark", "scab", "blood", "alarm"))
FLESHD, FLESH, BONES, BONE = (I[n] for n in ("flesh-dark", "flesh", "bone-shade", "bone"))
assert "grace" in I and len(NAMES) == 20


def rgba(idx):
    return LUT[idx]


# ------------------------------------------------------------------ geometria
def rot(x, y, a=ROT):
    c, s = math.cos(a), math.sin(a)
    return x * c - y * s, x * s + y * c


def poly(pts, shape=(CH, CW), ox=AX, oy=AY, rotate=True):
    """Wielokąt w px względem zaczepu → maska bool o ostrych krawędziach (pokrycie ≥ 50 %)."""
    im = np.zeros(shape, np.uint8)
    q = [rot(x, y) if rotate else (x, y) for x, y in pts]
    arr = np.array([[int(round((ox + x) * 16)), int(round((oy + y) * 16))] for x, y in q], np.int32)
    cv2.fillPoly(im, [arr], 255, cv2.LINE_AA, shift=4)
    return im >= 128


def ellipse(x, y, rx, ry, shape, ox, oy, ang=0.0):
    im = np.zeros(shape, np.uint8)
    cv2.ellipse(im, (int(round((ox + x) * 16)), int(round((oy + y) * 16))), (max(1, int(rx * 16)), max(1, int(ry * 16))),
                ang, 0, 360, 255, -1, cv2.LINE_AA, shift=4)
    return im >= 128


def stroke(pts, w, shape, ox, oy, rotate=False):
    im = np.zeros(shape, np.uint8)
    q = [rot(x, y) if rotate else (x, y) for x, y in pts]
    arr = np.array([[int(round((ox + x) * 16)), int(round((oy + y) * 16))] for x, y in q], np.int32)
    cv2.polylines(im, [arr], False, 255, max(1, int(round(w))), cv2.LINE_AA, shift=4)
    return im >= 128


_K = {}


def dil(m, r):
    if r <= 0:
        return m.copy()
    if r not in _K:
        _K[r] = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    return cv2.dilate(m.astype(np.uint8), _K[r]) > 0


def ero(m, r):
    return ~dil(~m, r)


def shift(m, dx, dy):
    out = np.zeros_like(m)
    H, W = m.shape
    xs0, xs1 = max(0, -dx), min(W, W - dx)
    ys0, ys1 = max(0, -dy), min(H, H - dy)
    out[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = m[ys0:ys1, xs0:xs1]
    return out


def blank(shape=(CH, CW)):
    return np.zeros(shape, np.uint8)


# lokalne (bez przechyłu) współrzędne pikseli płótna komunikatu
_Y, _X = np.mgrid[0:CH, 0:CW].astype(np.float32)
_X -= AX
_Y -= AY
LX = _X * math.cos(-ROT) - _Y * math.sin(-ROT)
LY = _X * math.sin(-ROT) + _Y * math.cos(-ROT)


# ------------------------------------------------------------------ klin (cut-in)
H0 = 70          # połowa wysokości klina
XL, XR = -300, 300
SK = 34          # skos końców


def teeth(p0, p1, n, amp, sgn):
    """Postrzępiony koniec (cięcie): punkty między p0 i p1 z naprzemiennymi zębami na zewnątrz."""
    out = []
    for k in range(1, n * 2):
        t = k / (n * 2)
        x = p0[0] + (p1[0] - p0[0]) * t
        y = p0[1] + (p1[1] - p0[1]) * t
        out.append((x + (amp if k % 2 else -amp * 0.15) * sgn, y))
    return out


def band_polys(sy=1.0, sx=1.0):
    h = H0 * sy
    tl, tr = (XL * sx + SK, -h), (XR * sx + SK, -h)
    br, bl = (XR * sx - SK, h), (XL * sx - SK, h)
    main = [tl, tr] + teeth(tr, br, 3, 20, 1) + [br, bl] + teeth(bl, tl, 3, 20, -1)
    hb = h + 10 * sy
    bordo = [(XL * sx + SK - 16, -hb + 8 * sy), (XR * sx + SK + 30, -hb + 8 * sy), (XR * sx - SK + 22, hb + 12 * sy),
             (XL * sx - SK - 28, hb + 12 * sy)]
    bordo = [(x + 12, y + 8 * sy) for x, y in bordo]
    acc_top = [(-262 * sx, -h - 22 * sy), (120 * sx, -h - 22 * sy), (114 * sx, -h - 13 * sy), (-268 * sx, -h - 13 * sy)]
    acc_top2 = [(150 * sx, -h - 22 * sy), (196 * sx, -h - 22 * sy), (190 * sx, -h - 13 * sy), (144 * sx, -h - 13 * sy)]
    acc_bot = [(30 * sx, h + 26 * sy), (292 * sx, h + 26 * sy), (289 * sx, h + 30 * sy), (27 * sx, h + 30 * sy)]
    acc_bot2 = [(-300 * sx, h + 22 * sy), (-170 * sx, h + 22 * sy), (-173 * sx, h + 26 * sy), (-303 * sx, h + 26 * sy)]
    return main, bordo, [acc_top, acc_top2], [acc_bot, acc_bot2]


# kolce aury (za klinem): (x podstawy, góra/dół, długość, połowa podstawy, przechył)
_rs = np.random.RandomState(7)
SPIKES = []
for k in range(17):
    x = -270 + k * 34 + _rs.uniform(-8, 8)
    up = k % 2 == 0
    SPIKES.append((x, up, _rs.uniform(26, 62) * (1.25 if abs(x) < 120 else 1.0), _rs.uniform(9, 15), _rs.uniform(-0.35, 0.15)))


def spike_polys(sy=1.0, grow=1.0):
    out = []
    for x, up, ln, hw, lean in SPIKES:
        s = -1 if up else 1
        y0 = s * (H0 * sy - 4)
        tip = (x + lean * ln * grow + (14 if up else -14), y0 + s * ln * grow * sy)
        out.append(([(x - hw, y0), (x + hw, y0), tip], [(x, y0), (x + hw, y0), tip]))
    return out


DRIPS = [(-214, 16), (-120, 26), (-12, 13), (96, 31), (208, 19)]     # (x na dolnej krawędzi, długość zacieku)


def drip_shape(img, x, ln, ox=AX, oy=AY, shape=(CH, CW), bulb=1.0):
    """Zaciek krwi z dolnej krawędzi klina (cel: blood, połysk bone, obrys void-deep)."""
    y0 = H0 - 3
    body = [(x - 7, y0), (x + 7, y0), (x + 3.2, y0 + ln), (x - 3.2, y0 + ln)]
    m = poly(body, shape, ox, oy)
    bx, by = rot(x, y0 + ln + 2)
    m |= ellipse(bx, by, 5.2 * bulb, 6.2 * bulb, shape, ox, oy)
    img[dil(m, 2)] = VD
    img[m] = BLOOD
    gx, gy = rot(x - 2, y0 + ln + 0.5)
    img[ellipse(gx, gy, 1.6, 2.2, shape, ox, oy)] = BONE
    sx_, sy_ = rot(x + 3, y0 + ln + 5)
    img[ellipse(sx_, sy_, 3.0, 2.0, shape, ox, oy) & m] = SCAB


def draw_band(img, sy=1.0, sx=1.0, mode="n", spikes=True, drips=True, grow=1.0):
    """Klin w spoczynku (mode n), sylwetka w kości (bone) albo w czerni z kościanym obrysem (ink)."""
    main, bordo, at, ab = band_polys(sy, sx)
    M = poly(main)
    B = poly(bordo)
    if mode == "bone":
        allm = M | B
        for p in at + ab:
            allm |= poly(p)
        img[dil(allm, 3)] = INK
        img[allm] = BONE
        return M
    if mode == "ink":
        allm = M | B
        img[dil(allm, 4)] = BONE
        img[allm] = VD
        return M
    if spikes:
        for full, half in spike_polys(sy, grow):
            fm = poly(full)
            img[dil(fm, 2)] = VD
            img[fm] = SCABK
            img[poly(half)] = SCAB
    # bordo pod klinem
    img[dil(B, 3)] = INK
    img[B] = SCAB
    # raster (screentone) na bordo: kropki scab-dark w dolnej części
    dots = B & (LY > H0 * sy * 0.2) & (((LX.astype(np.int32) // 5 + LY.astype(np.int32) // 5) % 2) == 0) & \
        ((LX.astype(np.int32) % 5) < 2) & ((LY.astype(np.int32) % 5) < 2)
    img[dots] = SCABK
    img[B & ~shift(B, 0, 3) & (LY > 0)] = BLOOD          # dolna krawędź bordo – odblask
    for p in at:
        pm = poly(p)
        img[dil(pm, 2)] = INK
        img[pm] = BLOOD
    for p in ab:
        pm = poly(p)
        img[dil(pm, 2)] = INK
        img[pm] = BONE
    # czarny klin
    img[dil(M, 4)] = INK
    img[M] = VD
    h = H0 * sy
    v = (LY + h) / (2 * h)
    diag = ((LX + LY * 0.62).astype(np.int32) % 9)
    img[M & (v > 0.34) & (v <= 0.66) & (diag < 2)] = IRON
    low = M & (v > 0.66)
    img[low] = VOID
    img[low & (diag < 2)] = VOID2
    img[M & (v > 0.9)] = SCABD
    img[M & (LY < -h + 3) & (LY >= -h)] = ASH                  # górna krawędź – światło (cel)
    img[M & (LY < -h + 6) & (LY >= -h + 3) & (LX < 120)] = PANEL
    img[M & (LY > h - 4)] = SCAB                                # dół – odblask bordo
    if drips:
        for x, ln in DRIPS:
            drip_shape(img, x, ln * sy)
    return M


# ------------------------------------------------------------------ czaszka v1 (cel-shading z tokenów)
def skull_masks(sc=SK_SC):
    shp = (SKH, SKW)

    def U(x, y):
        return (x - 20) * sc, (y - 24) * sc

    def E(x, y, rx, ry):
        cx, cy = U(x, y)
        return ellipse(cx, cy, rx * sc, ry * sc, shp, SAX, SAY)

    def Pm(pts):
        return poly([U(*p) for p in pts], shp, SAX, SAY, rotate=False)

    cran = E(20, 17, 14.5, 13) | E(20, 25, 12.6, 6.5) | Pm([(11.5, 27), (28.5, 27), (27, 37.2), (13, 37.2)])
    jaw = Pm([(13.4, 36.2), (26.6, 36.2), (26.2, 40.2), (24.5, 41.6), (15.5, 41.6), (13.8, 40.2)])
    body = cran | jaw
    socks, cents = [], []
    for sg in (-1, 1):
        ex = 20 + sg * 6.6
        e = E(ex, 21.0, 5.3, 5.4)
        brow = Pm([(ex - sg * 9, 10), (ex + sg * 7, 10), (ex + sg * 7, 18.4), (ex - sg * 9, 15.6)])
        socks.append(e & ~brow)
        cents.append(U(ex, 21.8))
    nose = Pm([(20, 25.4), (23.2, 31.2), (20, 30.2), (16.8, 31.2)])
    temples = Pm([(5, 24), (11, 27.5), (12.5, 33), (9, 33)]) | Pm([(35, 24), (29, 27.5), (27.5, 33), (31, 33)])
    teeth = np.zeros(shp, bool)
    for x in (15.2, 18.1, 21.0, 23.9):
        a, b = U(x + 0.9, 36.4), U(x + 0.9, 40.8)
        teeth |= stroke([a, b], 0.62 * sc, shp, SAX, SAY)
    teeth |= stroke([U(14.2, 36.3), U(20, 36.8), U(25.8, 36.3)], 0.62 * sc, shp, SAX, SAY)
    crack = stroke([U(11.5, 8.0), U(13.8, 11.0), U(13.0, 13.2), U(15.8, 16.2)], 0.55 * sc, shp, SAX, SAY)
    crack |= stroke([U(13.8, 11.0), U(16.2, 10.4)], 0.4 * sc, shp, SAX, SAY)
    # cieniowanie: kopuła z odległości od krawędzi, światło z lewej-góry → 4 plamy
    d = cv2.distanceTransform(body.astype(np.uint8), cv2.DIST_L2, 5)
    R = 9.0 * sc
    hgt = np.sqrt(np.clip(1 - (1 - np.clip(d / R, 0, 1)) ** 2, 0, 1))
    hgt = cv2.GaussianBlur(hgt, (0, 0), 2.0)
    gy, gx = np.gradient(hgt)
    n = np.dstack([-gx * R * 0.9, -gy * R * 0.9, np.ones_like(hgt)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    L = np.array([-0.55, -0.7, 0.46])
    L /= np.linalg.norm(L)
    lam = n @ L
    yy = np.arange(SKH)[:, None] - SAY
    lam = lam - 0.25 * (yy > U(0, 31.5)[1]) - 0.18 * dil(temples, 2) - 0.22 * (dil(socks[0] | socks[1] | nose, 5) & ~(
        socks[0] | socks[1] | nose))
    shade = np.full(shp, FLESHD, np.uint8)
    shade[lam > 0.42] = FLESH
    shade[lam > 0.62] = BONES
    shade[lam > 0.80] = BONE
    return dict(body=body, socks=socks, cents=cents, nose=nose, teeth=teeth, crack=crack, shade=shade, sc=sc)


SKM = None


def skull_img(dx=0, glow=1.0, flame=0.0, phase=0, mode="n", star=0.0, squash=1.0, spark_seed=None, ignite=True):
    """Warstwa czaszki (płótno SKW×SKH, zaczep = środek czaszki). dx – przesunięcie (wjazd), glow – żar oczu,
    flame – wysokość płomieni nad oczodołami, mode n/ink/bone (klatki uderzeniowe)."""
    S = SKM
    img = blank((SKH, SKW))
    sh = lambda m: shift(m, int(round(dx)), 0)  # noqa: E731
    body = sh(S["body"])
    if squash != 1.0:     # spłaszczenie przy uderzeniu – geometria liczona od nowa (bez skalowania bitmapy)
        body = sh(_squash(S["body"], squash))
    if mode == "ink":
        img[dil(body, 4)] = BONE
        img[body] = VD
        for c in S["cents"]:
            img[ellipse(c[0] + dx, c[1], 3.2 * S["sc"], 2.4 * S["sc"], (SKH, SKW), SAX, SAY)] = BONE
        return img
    if mode == "bone":
        img[dil(body, 3)] = INK
        img[body] = BONE
        return img
    img[dil(body, 3)] = VD
    sd = shift(S["shade"], int(round(dx)), 0)
    img[body] = sd[body]
    # odblask bordo od klina po stronie wewnętrznej (prawa krawędź lewej czaszki)
    rim = body & ~shift(body, -4, 0) & (np.arange(SKH)[:, None] > SAY - 10)
    img[rim] = SCAB
    for k in ("teeth", "crack", "nose"):
        img[sh(S[k]) & body] = VD
    socks = sh(S["socks"][0] | S["socks"][1])
    img[socks] = VD
    if not ignite:
        return img
    sc = S["sc"]
    shp = (SKH, SKW)
    for j, (cx, cy) in enumerate(S["cents"]):
        cx += dx
        g = glow * (1.0 + 0.12 * math.sin(phase * 1.7 + j * 2.1))
        if g > 0.05:
            img[ellipse(cx, cy, 3.7 * sc * g, 2.9 * sc * g, shp, SAX, SAY) & socks] = SCAB
            img[ellipse(cx, cy + 0.5, 2.7 * sc * g, 2.1 * sc * g, shp, SAX, SAY) & socks] = BLOOD
            img[ellipse(cx + 0.4 * sc, cy - 0.2 * sc, 0.95 * sc * min(g, 1.2), 0.85 * sc * min(g, 1.2), shp, SAX, SAY)] = BONE
        if flame > 0.05:   # płomień nad oczodołem (na zewnątrz i w górę)
            out = -1 if j == 0 else 1
            fl = flame * (1.0 + 0.22 * math.sin(phase * 2.3 + j * 1.3))
            tipx = cx + out * (5 + 3 * math.sin(phase * 1.1 + j)) * sc * 0.5
            tipy = cy - (8.5 * fl) * sc
            base_w = 2.6 * sc
            tongue = [(cx - base_w, cy - 1.8 * sc), (cx - base_w * 0.2, cy - 4.5 * sc * fl), (tipx, tipy),
                      (cx + base_w * 0.6, cy - 3.2 * sc * fl), (cx + base_w, cy - 1.5 * sc)]
            tm = poly(tongue, shp, SAX, SAY, rotate=False)
            img[dil(tm, 2) & ~body] = VD
            img[tm] = BLOOD
            inner = [(cx - base_w * 0.45, cy - 1.8 * sc), ((cx + tipx) / 2, (cy + tipy) / 2 + 1.5 * sc),
                     (cx + base_w * 0.45, cy - 1.8 * sc)]
            img[poly(inner, shp, SAX, SAY, rotate=False)] = BONES
        if star > 0.05:   # błysk-gwiazda zapłonu
            for a in range(4):
                ang = a * math.pi / 2 + math.pi / 4 * (a % 2) * 0
                ln = star * 22
                w = 2.2
                ca, sa = math.cos(ang), math.sin(ang)
                pts = [(cx + ca * ln, cy + sa * ln), (cx - sa * w, cy + ca * w), (cx - ca * ln * 0.2, cy - sa * ln * 0.2),
                       (cx + sa * w, cy - ca * w)]
                img[poly(pts, shp, SAX, SAY, rotate=False)] = BONE
    if spark_seed is not None:
        rs = np.random.RandomState(spark_seed)
        for _ in range(3):
            j = rs.randint(2)
            cx, cy = S["cents"][j]
            px, py = cx + dx + rs.uniform(-14, 14), cy - rs.uniform(26, 58)
            img[ellipse(px, py, 1.6, 1.6, shp, SAX, SAY)] = BLOOD if rs.rand() < 0.6 else BONES
    return img


def _squash(m, k):
    """Maska czaszki spłaszczona (k < 1 – szersza i niższa) wokół środka: przeliczenie współrzędnych (nearest)."""
    H, W = m.shape
    yy, xx = np.mgrid[0:H, 0:W]
    sx = (xx - SAX) * k + SAX
    sy = (yy - SAY) / k + SAY
    xi = np.clip(np.round(sx).astype(int), 0, W - 1)
    yi = np.clip(np.round(sy).astype(int), 0, H - 1)
    return m[yi, xi]


# ------------------------------------------------------------------ krój (Wielki Strzał v2 + brakujące litery)
def T(x, y, dx, dy, b=0.55):
    return (x, y, dx, dy, b)


GL = dict(wsfont.GL)
_A = GL["A"]
_E = GL["E"]
_O = GL["O"]
GL.update({
    "C": (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 6), (5.0, 6), (6, 5.0), (6, 8), (0.8, 8), (0, 7.2), (0, 0.8)]],
          [], [T(0.4, 0.4, -0.75, -0.75)]),
    "N": (6, [[(0, 0), (2, 0), (4, 3.6), (4, 0), (6, 0), (6, 8), (4, 8), (2, 4.4), (2, 8), (0, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(5.6, 7.6, 0.8, 0.8)]),
    "P": (6, [[(0, 0), (5.2, 0), (6, 0.8), (6, 4.4), (5.2, 5.2), (2, 5.2), (2, 8), (0, 8)]],
          [[(2, 2), (4, 2), (4, 3.2), (2, 3.2)]], [T(0.4, 0.4, -0.8, -0.8), T(1, 7.7, 0, 1.0, 0.6)]),
    "F": (5.2, [[(0, 0), (5.2, 0), (5.2, 3.0), (4.2, 2), (2, 2), (2, 3.2), (4.4, 3.2), (4.4, 5.2), (2, 5.2), (2, 8), (0, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(1, 7.7, 0, 1.0, 0.6)]),
    "J": (5.2, [[(3.2, 0), (5.2, 0), (5.2, 7.2), (4.4, 8), (0.8, 8), (0, 7.2), (0, 5), (2, 5), (2, 6), (3.2, 6)]], [],
          [T(4.8, 0.4, 0.8, -0.8)]),
    "U": (6, [[(0, 0), (2, 0), (2, 6), (4, 6), (4, 0), (6, 0), (6, 7.2), (5.2, 8), (0.8, 8), (0, 7.2)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(5.6, 0.4, 0.8, -0.8)]),
    "V": (6.4, [[(0, 0), (2, 0), (3.2, 5.0), (4.4, 0), (6.4, 0), (4.4, 8), (2, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(6.0, 0.4, 0.8, -0.8)]),
    "Ó": (6, [[(0.8, 0), (5.2, 0), (6, 0.8), (6, 7.2), (5.2, 8), (3.7, 8), (3, 9.0), (2.3, 8), (0.8, 8), (0, 7.2), (0, 0.8)],
              [(2.6, -0.6), (4.4, -2.5), (5.8, -1.9), (3.8, -0.4)]], [[(2, 2), (4, 2), (4, 6), (2, 6)]], []),
    "Ą": (_A[0], _A[1] + [[(4.2, 7.6), (6, 7.6), (5.0, 9.4), (6.4, 10.2), (5.4, 10.8), (4.0, 9.4)]], _A[2], [_A[3][0]]),
    "Ę": (_E[0], _E[1] + [[(3.0, 7.6), (4.8, 7.6), (3.9, 9.4), (5.2, 10.2), (4.2, 10.8), (2.8, 9.4)]], _E[2], _E[3]),
    " ": (2.6, [], [], []),
})
_GC = {}


def glyph(ch, u, ss=4):
    """Maska litery przy u px/jedn. → (bool, ox, oy): piksel (0,0) maski w (ox, oy) względem lewego-górnego rogu pola
    litery (x = 0 z lewej na linii bazowej, y = 0 na górze wersalika). Pochylenie SHEAR."""
    k = (ch, round(u, 3), ss)
    if k in _GC:
        return _GC[k]
    w, polys, holes, thorns = GL[ch]
    pad = 4
    x0, x1 = -1.6 * u - pad, (w + 8 * SHEAR + 1.6) * u + pad
    y0, y1 = -3.6 * u - pad, 11.2 * u + pad
    X0, Y0 = int(math.floor(x0)), int(math.floor(y0))
    W, H = int(math.ceil(x1)) - X0, int(math.ceil(y1)) - Y0
    im = np.zeros((H * ss, W * ss), np.uint8)

    def tr(p):
        return [((p[0] + SHEAR * (8 - p[1])) * u - X0) * ss, (p[1] * u - Y0) * ss]

    for pl in polys:
        cv2.fillPoly(im, [np.array([tr(p) for p in pl], np.float32).round().astype(np.int32)], 255)
    for (x, y, dx, dy, b) in thorns:
        n = math.hypot(dx, dy)
        px_, py_ = -dy / n * b, dx / n * b
        cv2.fillPoly(im, [np.array([tr((x + px_, y + py_)), tr((x - px_, y - py_)), tr((x + dx, y + dy))],
                                   np.float32).round().astype(np.int32)], 255)
    for pl in holes:
        cv2.fillPoly(im, [np.array([tr(p) for p in pl], np.float32).round().astype(np.int32)], 0)
    m = im.reshape(H, ss, W, ss).mean((1, 3)) > 127
    _GC[k] = (m, X0, Y0)
    return _GC[k]


def layout_word(word, u, x, y, gap, idx0, big):
    """Litery słowa od (x, y) = lewy-górny róg wersalika pierwszej litery (px płótna, bez przechyłu)."""
    out = []
    for c in word:
        w = GL[c][0]
        xc = x + (w + 8 * SHEAR) * u / 2
        out.append(dict(ch=c, u=u, x=x, y=y, xc=xc, yc=y + 4 * u, w=w * u, h=8 * u, i=idx0 + len(out), big=big))
        x += (w + gap) * u
    return out, x - gap * u


def title_layout(lang):
    small, big, _ = TEXT[lang]
    us, ub = SMALL_U[lang], BIG_U
    gs, gb = 1.05, 0.7
    wb = sum(GL[c][0] for c in big) * ub + gb * ub * (len(big) - 1) + 8 * SHEAR * ub
    ws = sum(GL[c][0] for c in small) * us + gs * us * (len(small) - 1) + 8 * SHEAR * us
    top_b = -8 * ub / 2 + 14
    top_s = top_b - 8 * us - (24 if "Ó" in big else 9)
    bx = -wb / 2 + 6
    sx = bx - 14 if ws < wb else -ws / 2 - 10
    Ls, _ = layout_word(small, us, sx, top_s, gs, 0, False)
    Lb, _ = layout_word(big, ub, bx, top_b, gb, len(Ls), True)
    L = Ls + Lb
    for l in L:   # przechył – schodkami litera po literze (każda litera prosto, tylko przesunięta)
        dx, dy = rot(l["xc"], l["yc"])
        l["ox"], l["oy"] = dx - l["xc"], dy - l["yc"]
    return L


def letter_mask(l, scale=1.0, shape=(CH, CW), ox=AX, oy=AY, dxy=(0, 0)):
    m, gx, gy = glyph(l["ch"], l["u"] * scale)
    # środek litery w skali 1 → zachowany przy skali ≠ 1
    cxl = (GL[l["ch"]][0] + 8 * SHEAR) * l["u"] * scale / 2
    cyl = 4 * l["u"] * scale
    X = int(round(ox + l["xc"] + l["ox"] - cxl + gx + dxy[0]))
    Y = int(round(oy + l["yc"] + l["oy"] - cyl + gy + dxy[1]))
    out = np.zeros(shape, bool)
    h, w = m.shape
    x0, y0, x1, y1 = max(0, X), max(0, Y), min(shape[1], X + w), min(shape[0], Y + h)
    if x1 > x0 and y1 > y0:
        out[y0:y1, x0:x1] = m[y0 - Y:y1 - Y, x0 - X:x1 - X]
    top = oy + l["yc"] + l["oy"] - cyl + dxy[1]
    return out, top, 8 * l["u"] * scale


def title_img(L, state, glint=None, rings=(), flash=False):
    """state[i]: None (ukryta), 'n' (normalna), ('slam', skala) – sylwetka w kości, większa.
    rings: [(i albo 'all', promień, token, przerywany)] – echo konturu. glint – x ukośnego połysku (px od C)."""
    img = blank()
    U = np.zeros((CH, CW), bool)
    V = np.zeros((CH, CW), np.float32)
    per = {}
    for l in L:
        s = state[l["i"]]
        if s == "n":
            m, top, h = letter_mask(l)
            U |= m
            V[m] = ((np.arange(CH)[:, None] - top) / h * np.ones((1, CW)))[m]
            per[l["i"]] = m
    E3, E7, E10 = dil(U, 3), dil(U, 7), dil(U, 10)
    for i, r, tok, dash in rings:
        base = E10 if i == "all" else dil(per.get(i, np.zeros_like(U)), 10)
        ring = dil(base, r) & ~dil(base, max(0, r - 3))
        if dash:
            ring &= ((LX + LY * 0.6).astype(np.int32) % 14) < 8
        img[ring] = tok
    SH = shift(E10, 6, 6) & ~E10
    img[SH] = SCABD
    img[E10] = INK
    if flash:
        img[E7] = BONE
        img[E3] = BONE
        img[U] = BONE
        img[dil(U, 1) & ~U] = INK
    else:
        img[E7] = BLOOD
        img[E7 & ~shift(E7, -2, -2) & ~E3] = SCAB          # cień obrysu krwi (prawy-dół)
        img[E3] = VD
        fill = np.full((CH, CW), SCAB, np.uint8)
        fill[V < 0.82] = BLOOD
        fill[V < 0.54] = BONES
        fill[V < 0.44] = BONE
        img[U] = fill[U]
        img[U & ~shift(U, -2, -2) & (V >= 0.54)] = SCAB
        if glint is not None:
            d = LX + LY * 0.55 - glint
            img[U & (d >= 0) & (d < 9)] = BONE
            img[U & (d >= -7) & (d < -4)] = BONE
            img[E7 & ~E3 & (d >= -2) & (d < 11)] = BONE
    # sylwetki wbijanych liter – nad resztą
    for l in L:
        s = state[l["i"]]
        if isinstance(s, tuple) and s[0] == "slam":
            m, _, _ = letter_mask(l, s[1])
            img[dil(m, 5)] = INK
            img[dil(m, 2)] = BONE if s[1] < 1.3 else BLOOD
            img[m] = BONE
    return img


# ------------------------------------------------------------------ podtytuł (tabliczka bordo)
def sub_layout(lang):
    txt = TEXT[lang][2]
    u = SUB_U
    w = sum(GL[c][0] for c in txt) * u + 0.8 * u * (len(txt) - 1) + 8 * SHEAR * u
    cx, cy = 52, H0 + 50
    L, _ = layout_word(txt, u, cx - w / 2, cy - 4 * u, 0.8, 0, False)
    for l in L:
        dx, dy = rot(l["xc"], l["yc"])
        l["ox"], l["oy"] = dx - l["xc"], dy - l["yc"]
    return L, (cx, cy, w)


def sub_img(lang, reveal=1.0, mode="n", pulse=0.0, chev=None, letters=True):
    L, (cx, cy, w) = sub_layout(lang)
    img = blank()
    hw, hh, sk = w / 2 + 26, 19, 10
    x0 = cx - hw
    x1 = x0 + 2 * hw * reveal
    strip = poly([(x0 + sk, cy - hh), (x1 + sk, cy - hh), (x1 - sk, cy + hh), (x0 - sk, cy + hh)])
    if mode == "line":
        img[poly([(x0, cy - 2), (x1, cy - 2), (x1, cy + 2), (x0, cy + 2)])] = BONE
        return img
    img[shift(dil(strip, 2), 5, 5)] = SCABD
    img[dil(strip, 3)] = BONE if pulse > 0.5 else INK
    if mode == "bone":
        img[strip] = BONE
        return img
    img[strip] = BLOOD
    img[strip & (LY < cy - hh + 3)] = BONES
    img[strip & (LY > cy + hh - 5)] = SCAB
    hatch = strip & (((LX + LY * 0.6).astype(np.int32) % 7) < 2) & (LY > cy + 2)
    img[hatch] = SCAB
    # strzałki w prawo (ku wajsze)
    for k in range(3):
        ax = cx + hw + 16 + k * 17
        if reveal < 1.0:
            continue
        tok = SCAB if chev is None else (BONE if k == chev else (BLOOD if (k - 1) % 3 == chev else SCAB))
        pts = [(ax - 7, cy - 12), (ax + 5, cy), (ax - 7, cy + 12), (ax - 12, cy + 12), (ax, cy), (ax - 12, cy - 12)]
        pm = poly(pts)
        img[dil(pm, 2)] = INK
        img[pm] = tok
    if letters:
        U = np.zeros((CH, CW), bool)
        for l in L:
            m, _, _ = letter_mask(l)
            U |= m
        U &= dil(strip, 6)
        img[dil(U, 2)] = VD
        img[U] = BONE
    return img


# ------------------------------------------------------------------ krew: krople z zacieków (pętla)
def blood_frames(N=8):
    fr = []
    for k in range(N):
        img = blank()
        for j, (x, ln) in enumerate(DRIPS):
            ph = (k / N + j * 0.37) % 1.0
            if ph < 0.6:                       # zaciek pęcznieje
                g = ph / 0.6
                drip_shape(img, x, ln + 7 * g, bulb=1.0 + 0.35 * g)
            else:                              # kropla odrywa się i spada
                drip_shape(img, x, ln, bulb=0.9)
                t = (ph - 0.6) / 0.4
                yd = H0 + ln + 12 + 70 * t * t + 10 * t
                bx, by = rot(x, yd)
                dm = ellipse(bx, by, 4.2, 5.6 + 3 * t, (CH, CW), AX, AY)
                img[dil(dm, 2)] = VD
                img[dm] = BLOOD
                gx, gy = rot(x - 1.5, yd - 2)
                img[ellipse(gx, gy, 1.4, 1.8, (CH, CW), AX, AY)] = BONE
        fr.append(img)
    return fr


# ------------------------------------------------------------------ energia klina: linie pędu (pętla)
_rl = np.random.RandomState(21)
SPEED = []
for k in range(26):
    SPEED.append(dict(y=_rl.uniform(-H0 + 8, H0 - 8), ln=_rl.uniform(40, 170), x=_rl.uniform(0, 1), v=_rl.choice([1, 1, 2, 3]),
                      w=_rl.choice([2, 2, 3, 4]), tok=_rl.choice([IRON, IRON, PANEL, PANEL, VOID2, ASH])))


def energy_frames(N=6):
    main, _, _, _ = band_polys()
    M = ero(poly(main), 5)
    span = (XR - XL) + 2 * SK + 200
    fr = []
    for k in range(N):
        img = blank()
        for s in SPEED:
            x = XL - SK - 100 + ((s["x"] + s["v"] * k / N) % 1.0) * span
            x = x - span * 0 if True else x
            ln = s["ln"]
            pts = [(x - ln, s["y"] - s["w"] / 2), (x, s["y"] - s["w"] / 2 + 0.6), (x + 6, s["y"]),
                   (x, s["y"] + s["w"] / 2), (x - ln, s["y"] + s["w"] / 2)]
            img[poly(pts) & M] = s["tok"]
        # iskrzenie krawędzi: krótkie zygzaki na górnej i dolnej krawędzi
        rs = np.random.RandomState(100 + k)
        for _ in range(3):
            x = rs.uniform(XL + 40, XR + 20)
            top = rs.rand() < 0.6
            y = -H0 if top else H0
            s = -1 if top else 1
            pts = [(x, y), (x + 8, y + s * 10), (x + 2, y + s * 12), (x + 12, y + s * 24)]
            zm = stroke([rot(*p) for p in pts], 3, (CH, CW), AX, AY)
            img[dil(zm, 1)] = VD
            img[zm] = BONE if rs.rand() < 0.5 else BLOOD
        fr.append(img)
    return fr


# ------------------------------------------------------------------ fala: błysk cięcia + wybuch linii pędu
def wave_frames():
    fr = []
    rs = np.random.RandomState(5)
    rays = [(rs.uniform(0, 2 * math.pi), rs.uniform(0.75, 1.0), rs.uniform(5, 10)) for _ in range(30)]
    parts = [(rs.uniform(0, 2 * math.pi), rs.uniform(200, 420), rs.rand() < 0.55) for _ in range(26)]
    for k, (r0, r1, wscale, lens) in enumerate([(140, 420, 1.0, 1.0), (240, 435, 0.5, 0.45)]):
        img = blank()
        for ang, ln, w in rays:   # klinowe promienie (elipsa 2:1, jak kadr cut-in)
            a0 = r0 / 420
            a1 = min(1.0, r1 / 420 * ln)
            if a1 <= a0:
                continue
            ca, sa = math.cos(ang), math.sin(ang)
            ex, ey = 420, 205
            p0 = (ca * ex * a0, sa * ey * a0)
            p1 = (ca * ex * a1, sa * ey * a1)
            nx, ny = -sa, ca
            ww = w * wscale
            pts = [(p0[0] + nx * ww, p0[1] + ny * ww), (p1[0], p1[1]), (p0[0] - nx * ww, p0[1] - ny * ww)]
            pm = poly(pts, rotate=False)
            img[pm] = BONE if k == 0 else BLOOD
        if lens > 0:   # soczewka cięcia wzdłuż klina
            th = 16 * lens
            pts = [(-440, 0), (-200, -th * 0.7), (0, -th), (260, -th * 0.6), (440, -2), (260, th * 0.6), (0, th), (-200, th * 0.7)]
            lm = poly(pts)
            img[dil(lm, 3)] = INK
            img[lm] = BONE
            if k == 0:
                img[poly([(-400, -1.5), (400, -1.5), (400, 1.5), (-400, 1.5)])] = ALARM
        for ang, dist, bl in parts:     # iskry i krople krwi
            d = dist * (0.55 + 0.25 * k)
            px, py = math.cos(ang) * d, math.sin(ang) * d * 0.55
            if abs(px) > 440 or abs(py) > 230 or k == 0:
                continue
            if bl:
                r = 4.5 - 0.6 * k
                m = ellipse(px, py, r, r * 1.15, (CH, CW), AX, AY)
                img[dil(m, 2)] = VD
                img[m] = BLOOD
            else:
                m = poly([(px - 2, py), (px, py - 6), (px + 2, py), (px, py + 6)], rotate=False)
                img[m] = BONE if k < 3 else BONES
        fr.append(img)
    fr.append(blank())
    return fr


# ------------------------------------------------------------------ wejście klina
def in_frames():
    fr = []
    # 0: iskra po lewej + krótka kreska cięcia, 1: cięcie przez całość, 2: cięcie grubieje
    for k, (x1, th) in enumerate([(-260, 2.5), (430, 3.5), (470, 9)]):
        img = blank()
        x0 = -470
        pts = [(x0, 0), (x0 + 60, -th), (x1 - 40, -th * 0.8), (x1, 0), (x1 - 40, th * 0.8), (x0 + 60, th)]
        lm = poly(pts)
        img[dil(lm, 2)] = BLOOD if k < 2 else INK
        img[lm] = BONE
        tx, ty = rot(x1, 0)
        img[poly([(tx - 18, ty), (tx, ty - 3), (tx + 26, ty), (tx, ty + 3)], rotate=False)] = BONE
        img[poly([(tx - 2, ty - 16), (tx + 2, ty), (tx - 2, ty + 16), (tx - 5, ty)], rotate=False)] = BONE
        fr.append(img)
    # 3: klin otwiera się – sylwetka w kości (45 %), 4: UDERZENIE – czerń z kościanym obrysem 116 %,
    # 5: kolory 105 %, 6: spoczynek
    img = blank()
    draw_band(img, sy=0.45, sx=1.05, mode="bone")
    fr.append(img)
    img = blank()
    draw_band(img, sy=1.16, sx=1.04, mode="ink")
    fr.append(img)
    for sy, sx, gr in ((1.05, 1.02, 1.35), (1.0, 1.0, 1.0)):
        img = blank()
        draw_band(img, sy=sy, sx=sx, grow=gr, drips=sy == 1.0)
        fr.append(img)
    return fr


IN_DUR = [2, 1, 1, 1, 1, 2, 2]          # 10 tików = t 0..9; hit (kl. 4) = t 5


# ------------------------------------------------------------------ wjazd czaszki (lewa; prawa = flip_h)
def skull_in_frames():
    out = []
    specs = [  # (dx, mode, smugi, gwiazda, glow, flame, squash, wybuch)
        (-150, "ink", 1.0, 0, 0, 0, 1.0, 0),
        (-62, "bone", 0.8, 0, 0, 0, 1.0, 0),
        (12, "n", 0.4, 0, 0.0, 0, 0.9, 1),     # 2 = uderzenie (hit)
        (-5, "n", 0.0, 0, 0.0, 0, 1.04, 0),
        (0, "n", 0.0, 1.0, 1.45, 0.4, 1.0, 0),  # 4 = zapłon oczu
        (0, "n", 0.0, 0.5, 1.3, 1.25, 1.0, 0),
        (0, "n", 0.0, 0, 1.1, 1.1, 1.0, 0),
        (0, "n", 0.0, 0, 1.0, 1.0, 1.0, 0),
    ]
    for k, (dx, mode, smear, star, glow, flame, sq, burst) in enumerate(specs):
        img = blank((SKH, SKW))
        shp = (SKH, SKW)
        if burst:
            for a in range(10):
                ang = -math.pi / 2 + (a - 4.5) * 0.36
                ln = 92 + 18 * (a % 2)
                ca, sa = math.cos(ang), math.sin(ang)
                ca2 = math.cos(ang + math.pi)
                for sgn in (1, -1):
                    c2, s2 = (ca, sa) if sgn > 0 else (math.cos(ang + math.pi), math.sin(ang + math.pi))
                    p0 = (c2 * 44, s2 * 44)
                    p1 = (c2 * ln, s2 * ln)
                    nx, ny = -s2 * 6, c2 * 6
                    pm = poly([(p0[0] + nx, p0[1] + ny), p1, (p0[0] - nx, p0[1] - ny)], shp, SAX, SAY, rotate=False)
                    img[pm] = BONE if a % 2 == 0 else BLOOD
                del ca2
        if smear > 0:
            rs = np.random.RandomState(40 + k)
            for j in range(7):
                y = rs.uniform(-55, 55)
                x1 = dx - 40 + rs.uniform(-10, 10)
                ln = rs.uniform(60, 150) * smear
                w = rs.choice([2, 3, 4])
                pm = poly([(x1 - ln, y - w / 2), (x1, y - w / 2), (x1 + 4, y), (x1, y + w / 2), (x1 - ln, y + w / 2)],
                          shp, SAX, SAY, rotate=False)
                img[pm] = BONE if j % 3 == 0 else (BLOOD if j % 3 == 1 else SCAB)
        sk = skull_img(dx=dx, glow=glow, flame=flame, phase=k, mode=mode, star=star, squash=sq,
                       ignite=glow > 0)
        img[sk > 0] = sk[sk > 0]
        out.append(img)
    return out


SK_IN_DUR = [1, 1, 2, 1, 1, 1, 1, 2]     # 10 tików; hit kl. 2


def skull_loop_frames(N=8):
    return [skull_img(glow=1.0 + 0.1 * math.sin(2 * math.pi * k / N), flame=1.0, phase=k * 2.0 * math.pi / N * 2.2,
                      spark_seed=300 + k) for k in range(N)]


# ------------------------------------------------------------------ napis: wbijanie litera po literze
def napis_poses(lang):
    L = title_layout(lang)
    n = len(L)
    small_n = len(TEXT[lang][0])
    groups = []
    if lang == "pl":
        groups = [[0, 1], [2, 3], [4, 5], [6, 7], [8, 9]]
    else:
        groups = [[i] for i in range(small_n)]
    poses, hits = [], []
    shown = set()
    prev_ring = []
    for g in groups:            # małe słowo: litera wpada w 1 pozie (sylwetka 1.25 + echo poprzednich)
        st = ["n" if i in shown else None for i in range(n)]
        for i in g:
            st[i] = ("slam", 1.25)
        poses.append(dict(state=st, rings=prev_ring))
        shown |= set(g)
        prev_ring = [(i, 4, BONE, False) for i in g]
        hits.append(len(poses) - 1)
    for i in range(small_n, n):  # duże słowo: 2 pozy na literę – wbicie (1.55, sylwetka), lądowanie + echo
        st = ["n" if j in shown else None for j in range(n)]
        st[i] = ("slam", 1.55)
        poses.append(dict(state=st, rings=prev_ring))
        shown.add(i)
        st = ["n" if j in shown else None for j in range(n)]
        poses.append(dict(state=st, rings=[(i, 5, BONE, False)]))
        hits.append(len(poses) - 1)
        prev_ring = [(i, 14, BLOOD, True)]
    alln = ["n"] * n
    poses.append(dict(state=alln, rings=[], flash=True))                       # kulminacja: biały błysk całości
    hits.append(len(poses) - 1)
    poses.append(dict(state=alln, rings=[("all", 8, BONE, False)]))
    poses.append(dict(state=alln, rings=[("all", 20, BLOOD, True)]))
    poses.append(dict(state=alln, rings=[]))
    # PL: 5 + 10 + 4 = 19; EN: 5 + 10 + 4 = 19 – ta sama oś
    frames = [title_img(L, p["state"], rings=p["rings"], flash=p.get("flash", False)) for p in poses]
    return L, frames, hits


NAPIS_DUR = 2      # każda poza 2 tiki (anime „na dwójkach”)


# ------------------------------------------------------------------ wyjście: cięcie na pół i rozpad
def out_frames(full):
    """full – indeksowany obraz spoczynku (CH×CW). Cięcie ukośne przez C, połówki rozjeżdżają się, potem kruszą."""
    fr = []
    ang = math.radians(-9)
    nx, ny = -math.sin(ang), math.cos(ang)          # normalna linii cięcia
    side = (_X * nx + _Y * ny) > 0                  # True – dolna połowa
    rs = np.random.RandomState(9)
    pts = np.column_stack([rs.uniform(0, CW, 150), rs.uniform(0, CH, 150)]).astype(np.float32)
    # komórki Woronoja (najbliższy punkt) – odłamki
    yy, xx = np.mgrid[0:CH, 0:CW]
    from scipy.spatial import cKDTree
    _, cell = cKDTree(pts).query(np.column_stack([xx.ravel(), yy.ravel()]))
    cell = cell.reshape(CH, CW)
    dist_c = np.hypot(pts[:, 0] - AX, (pts[:, 1] - AY) * 2.2)
    start = 2 + (1 - dist_c / dist_c.max()) * 0 + (dist_c.max() - dist_c) / dist_c.max() * 0
    order = np.argsort(-dist_c)               # od krawędzi do środka
    t_start = np.zeros(len(pts))
    t_start[order] = np.linspace(1.8, 4.6, len(pts))
    vx = rs.uniform(-3, 3, len(pts))
    del start
    # klatka 0: błysk cięcia
    img = full.copy()
    cut = poly([(-450, -3), (450, -3), (450, 3), (-450, 3)], rotate=False)
    cut = cv2.warpAffine(cut.astype(np.uint8), cv2.getRotationMatrix2D((AX, AY), math.degrees(-ang), 1.0), (CW, CH),
                         flags=cv2.INTER_NEAREST) > 0
    img[dil(cut, 3) & (full > 0)] = INK
    img[cut] = BONE
    fr.append(img)
    seps = [10, 26, 40, 52, 60]
    for k, sep in enumerate(seps, start=1):
        img = blank()
        ox, oy = math.cos(ang) * sep * 0.6, math.sin(ang) * sep * 0.6
        for half in (False, True):
            sg = 1 if half else -1
            dxh = int(round(sg * ox + nx * sg * sep * 0.35))
            dyh = int(round(sg * oy + ny * sg * sep * 0.35))
            src = np.where(side == half, full, 0).astype(np.uint8)
            alive_t = k + 1 - t_start          # ile klatek odłamek już spada
            # odłamki: przesunięcie w dół (grawitacja) i bok; znikają po 3 klatkach
            for c in np.unique(cell[src > 0]) if k >= 3 else [None]:
                if c is None:
                    m = src > 0
                    tgt = shift_img(src, dxh, dyh)
                    img[tgt > 0] = tgt[tgt > 0]
                    break
                a = alive_t[c]
                if a > 3:
                    continue
                m = (cell == c) & (src > 0)
                if not m.any():
                    continue
                fall = 0 if a <= 0 else int(round(9 * a * a))
                ddx = dxh + (0 if a <= 0 else int(round(vx[c] * a)))
                piece = np.where(m, src, 0).astype(np.uint8)
                if a > 0:   # spadający odłamek ciemnieje do żaru / rdzy (cel, bez przejść)
                    pm = piece > 0
                    if a > 1.2:
                        piece[pm & (piece != VD) & (piece != INK)] = BLOOD if a <= 2.2 else SCAB
                    if a > 2.2:
                        piece[pm & ((piece == VD) | (piece == INK))] = SCABK
                tgt = shift_img(piece, ddx, dyh + fall)
                img[tgt > 0] = tgt[tgt > 0]
        if k <= 2:   # gasnąca linia cięcia
            w = 3 - k
            if w > 0:
                cm = cv2.warpAffine(poly([(-450, -w), (450, -w), (450, w), (-450, w)], rotate=False).astype(np.uint8),
                                    cv2.getRotationMatrix2D((AX, AY), math.degrees(-ang), 1.0), (CW, CH),
                                    flags=cv2.INTER_NEAREST) > 0
                img[cm] = BONE
        fr.append(img)
    fr.append(blank())
    return fr


OUT_DUR = [1, 2, 2, 2, 3, 3, 2]   # 15 tików = 0,50 s; ostatnia pusta


def shift_img(a, dx, dy):
    out = np.zeros_like(a)
    H, W = a.shape
    xs0, xs1 = max(0, -dx), min(W, W - dx)
    ys0, ys1 = max(0, -dy), min(H, H - dy)
    if xs1 > xs0 and ys1 > ys0:
        out[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = a[ys0:ys1, xs0:xs1]
    return out


# ------------------------------------------------------------------ pakowanie taśm (jak v4: atlas przyciętych klatek)
def to_rgba(idx):
    return LUT[idx]


def pack(frames, pad=1, gap=2):
    """Klatki RGBA → atlas półkowy przyciętych klatek (deduplikacja; szerokość atlasu wybrana na najmniejszą
    powierzchnię). -> (atlas, [(region, margin)]), margin = (x0, y0, W − w, H − h) jak AtlasTexture.margin.
    Pusta klatka = region 1×1 w przezroczystym rogu (0,0) (atlas zaczyna się od wiersza 2)."""
    H_, W_ = frames[0].shape[:2]
    uniq, order, idx = {}, [], []
    for f in frames:
        hsh = hashlib.md5(f.tobytes()).hexdigest()
        if hsh not in uniq:
            uniq[hsh] = len(order)
            order.append(f)
        idx.append(uniq[hsh])
    boxes = []
    for f in order:
        ys, xs = np.where(f[..., 3] > 0)
        if not len(xs):
            boxes.append(None)
            continue
        boxes.append((max(0, xs.min() - pad), max(0, ys.min() - pad), min(W_, xs.max() + 1 + pad), min(H_, ys.max() + 1 + pad)))
    srt = sorted([i for i in range(len(order)) if boxes[i]], key=lambda i: -(boxes[i][3] - boxes[i][1]))

    def layout(max_w):
        pos = [None] * len(order)
        x, y, row_h, Wa = 0, 2, 0, 2
        for i in srt:
            bw = boxes[i][2] - boxes[i][0]
            bh = boxes[i][3] - boxes[i][1]
            if x + bw > max_w and x > 0:
                x, y, row_h = 0, y + row_h + gap, 0
            pos[i] = (x, y)
            x += bw + gap
            row_h = max(row_h, bh)
            Wa = max(Wa, x)
        return Wa, max(4, y + row_h), pos

    best = min((layout(mw) for mw in range(600, 8193, 32)), key=lambda r: (r[0] * r[1], r[0]))
    Wa, Ha, pos = best
    atlas = np.zeros((Ha, Wa, 4), np.uint8)
    regs = []
    for i, f in enumerate(order):
        if boxes[i] is None:
            regs.append(((0, 0, 1, 1), (0, 0, W_ - 1, H_ - 1)))
            continue
        x0, y0, x1, y1 = boxes[i]
        px, py = pos[i]
        atlas[py:py + y1 - y0, px:px + x1 - x0] = f[y0:y1, x0:x1]
        regs.append(((int(px), int(py), int(x1 - x0), int(y1 - y0)), (int(x0), int(y0), int(W_ - (x1 - x0)), int(H_ - (y1 - y0)))))
    assert Wa <= 8192 and Ha <= 8192
    return atlas, [regs[i] for i in idx]


META = {}


def _check(im):
    a = im[..., 3]
    assert set(np.unique(a)) <= {0, 255}, "alfa poza 0/255"


def tape(key, frames_i, fps, loop, hit, anchor, layer, note, durations=None, lang=None, extra=None):
    frames = [to_rgba(f) for f in frames_i]
    for f in frames:
        _check(f)
    atlas, regs = pack(frames)
    os.makedirs(TAPES, exist_ok=True)
    fn = key + ".png"
    Image.fromarray(atlas, "RGBA").save(os.path.join(TAPES, fn), optimize=True)
    h, w = frames[0].shape[:2]
    META[key] = dict(file="tasmy/" + fn, frame=[w, h], frames=len(frames), fps=fps, loop=loop, hit_frame=hit,
                     durations=durations or [1] * len(frames), anchor=list(anchor), display_scale=1, filter="nearest",
                     layer=layer, regions=[[list(r), list(m)] for r, m in regs], note=note, lang=lang, **(extra or {}))
    return frames


def static(key, f_i, anchor, layer, note, lang=None):
    os.makedirs(TAPES, exist_ok=True)
    fn = key + ".png"
    im = to_rgba(f_i)
    _check(im)
    ys, xs = np.where(im[..., 3] > 0)
    x0, y0, x1, y1 = xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2
    im = im[y0:y1, x0:x1]
    anchor = (int(anchor[0] - x0), int(anchor[1] - y0))
    Image.fromarray(im, "RGBA").save(os.path.join(TAPES, fn), optimize=True)
    META[key] = dict(file="tasmy/" + fn, frame=[im.shape[1], im.shape[0]], frames=1, static=True,
                     anchor=list(anchor), display_scale=1, filter="nearest", layer=layer, note=note, lang=lang)
    return im


# ------------------------------------------------------------------ oś czasu (klatki 30 fps od startu komunikatu)
TL = dict(dim=[0, 8], cut=0, hit=5, wave=5, kartusz=10, skulls=7, skull_hit=9, zar=10, krew=10, napis=12, sub=45,
          out_len=15)
SHAKE = [[0, 7], [-5, -3], [3, 2], [-1, -1]]
EYES_OFF = None


def paste(dst, src, x, y, flip=False):
    """Wkleja indeksowany obraz src (zaczep (SAX,SAY)) w punkt (x, y) płótna dst."""
    if flip:
        src = src[:, ::-1]
        ax = SKW - 1 - SAX
    else:
        ax = SAX
    X, Y = int(round(x - ax)), int(round(y - SAY))
    H, W = src.shape
    x0, y0, x1, y1 = max(0, X), max(0, Y), min(dst.shape[1], X + W), min(dst.shape[0], Y + H)
    sub = src[y0 - Y:y1 - Y, x0 - X:x1 - X]
    d = dst[y0:y1, x0:x1]
    d[sub > 0] = sub[sub > 0]


def build(lang_list=("pl", "en")):
    global SKM, EYES_OFF
    SKM = skull_masks()
    lx, ly = rot(-SKX, SKY)
    rx, ry = rot(SKX, SKY)
    EYES_OFF = [[int(round(lx)), int(round(ly))], [int(round(rx)), int(round(ry))]]
    anchor = (AX, AY)
    print("klin…")
    base = blank()
    draw_band(base)
    static("kartusz", base, anchor, "kartusz",
           "klin cut-in w spoczynku: czarny klin z rastrem, bordo pod spodem, kolce aury, paski akcentu, zacieki "
           "krwi; bez czaszek i napisów (zastępuje `in` od t = 10)")
    tape("in", in_frames(), 30, False, 4, anchor, "kartusz",
         "wejście: iskra i cięcie przez kadr (0–2), klin otwiera się w kości (3), kl. 4 = UDERZENIE (hit): klin w "
         "czerni z kościanym obrysem 116 %, potem kolory 105 % (5) → spoczynek (6)", durations=IN_DUR)
    print("fala…")
    tape("fala", wave_frames(), 30, False, 0, anchor, "fala",
         "błysk cięcia i wybuch linii pędu pod klinem (start = hit wejścia): soczewka cięcia z rdzeniem `alarm` (0), "
         "promienie kość (0) → krew (1), iskry i krople krwi; ostatnia pusta", durations=[2, 3, 1])
    print("czaszki…")
    tape("oczy_in", skull_in_frames(), 30, False, 2, (SAX, SAY), "oczy",
         "wjazd czaszki (lewej; prawa = flip_h): czarna sylwetka ze smugami (0), kościana (1), kl. 2 = UDERZENIE "
         "(hit, spłaszczenie i wybuch promieni), odbicie (3), zapłon oczu z gwiazdą (4), płomienie opadają do pętli",
         durations=SK_IN_DUR)
    sl = skull_loop_frames()
    tape("oczy_loop", sl, 12, True, None, (SAX, SAY), "oczy",
         "płomienie w oczodołach i nad nimi drgają, iskry krwi (8 póz × 3 tiki @ 12 fps = 2,0 s); prawa: flip_h, "
         "start od kl. 4", durations=[3] * 8)
    print("energia…")
    en = energy_frames()
    tape("zar_loop", en, 15, True, None, anchor, "zar",
         "linie pędu płyną przez czarny klin (raster z tokenów żelaza), iskrzenie krawędzi (6 kl. @ 15 fps = 0,4 s)")
    print("krew…")
    bf = blood_frames()
    tape("krew_loop", bf, 8, True, None, anchor, "krew",
         "zacieki pęcznieją, krople odrywają się i spadają (8 póz × 2 tiki @ 8 fps = 2,0 s)", durations=[2] * 8)
    for lang in lang_list:
        print("napis", lang)
        L, nf, hits = napis_poses(lang)
        tape("napis_in_" + lang, nf, 30, False, hits[-1], anchor, "napis",
             "napis wbijany litera po literze (anime „na dwójkach”: każda poza 2 tiki): mniejsze słowo – litery wpadają "
             "kościaną sylwetką z echem konturu, większe – wbicie (sylwetka 155 %) i lądowanie z echem; kulminacja = "
             "błysk całości w kości (hit), dwa echa konturu; ostatnia = spoczynek",
             durations=[NAPIS_DUR] * len(nf), lang=lang, extra={"hit_frames": hits})
        rest = nf[-1]
        loop = [rest] + [title_img(L, ["n"] * len(L), glint=g) for g in np.linspace(-330, 360, 6)]
        tape("napis_loop_" + lang, loop, 30, True, None, anchor, "napis",
             "spoczynek (kl. 0 = 48 tików), potem ukośny połysk kości przez litery (kl. 1–6 po 2 tiki); 2,0 s",
             durations=[48] + [2] * 6, lang=lang)
        sin_ = [sub_img(lang, 0.5, mode="line"), sub_img(lang, 1.0, mode="bone", letters=False),
                sub_img(lang, 1.0, letters=False, chev=0), sub_img(lang, 1.0, chev=0)]
        tape("podtytul_in_" + lang, sin_, 30, False, None, anchor, "podtytul",
             "tabliczka podtytułu: kreska cięcia (0), sylwetka w kości (1), bordo (2), litery (3 = spoczynek)",
             durations=[1, 1, 1, 2], lang=lang)
        pl_ = [sub_img(lang, chev=k % 3, pulse=1.0 if k in (6, 7) else 0.0) for k in range(8)]
        pl_[0] = sub_img(lang, chev=0)
        tape("podtytul_loop_" + lang, pl_, 8, True, 6, anchor, "podtytul",
             "strzałki biegną w prawo (ku wajsze), w kl. 6–7 obrys tabliczki błyska kością (hit 6); kl. 0 spokojna; "
             "8 póz × 2 tiki @ 8 fps = 2,0 s", durations=[2] * 8, lang=lang)
        full = base.copy()
        for f in (en[0], bf[0]):
            full[f > 0] = f[f > 0]
        paste(full, sl[0], AX + EYES_OFF[0][0], AY + EYES_OFF[0][1])
        paste(full, sl[4], AX + EYES_OFF[1][0], AY + EYES_OFF[1][1], flip=True)
        full[rest > 0] = rest[rest > 0]
        sb = pl_[0]
        full[sb > 0] = sb[sb > 0]
        static("static_" + lang, full, anchor, "static",
               "„Ogranicz ruch”: całość w spoczynku (klin, czaszki z płonącymi oczami, napis, podtytuł) – jeden obraz",
               lang=lang)
        print("wyjście", lang)
        tape("out_" + lang, out_frames(full), 30, False, 0, anchor, "out",
             "wyjście: błysk cięcia na ukos przez całość (0 = hit), połówki rozjeżdżają się wzdłuż cięcia, od krawędzi "
             "kruszą się w odłamki spadające jako krew i rdza; ostatnia pusta. Na czas wyjścia silnik chowa inne warstwy",
             durations=OUT_DUR, lang=lang)
    META["_contract"] = dict(canvas=[CW, CH], anchor_screen=list(SCREEN), field_right_design=1401,
                             eyes_offset=EYES_OFF, eyes_canvas=[SKW, SKH], eyes_anchor=[SAX, SAY], timeline=TL,
                             shake=SHAKE, filter="nearest", display_scale=1)
    with open(os.path.join(OUT, "tasmy_v5.json"), "w", encoding="utf-8") as fh:
        json.dump(META, fh, ensure_ascii=False, indent=1)
    print("zapisano", len(META) - 1, "taśm/obrazów")


# ------------------------------------------------------------------ podgląd (symulacja silnika wg kontraktu)
def load_frames(key):
    m = META[key]
    atlas = np.asarray(Image.open(os.path.join(OUT, m["file"])).convert("RGBA"))
    w, h = m["frame"]
    if m.get("static"):
        return [atlas]
    out = []
    for (rx, ry, rw, rh), (mx, my, mw, mh) in m["regions"]:
        f = np.zeros((h, w, 4), np.uint8)
        f[my:my + rh, mx:mx + rw] = atlas[ry:ry + rh, rx:rx + rw]
        out.append(f)
    return out


class Sim:
    def __init__(self, lang):
        self.lang = lang
        self.F = {k: load_frames(k) for k in META if not k.startswith("_") and META[k].get("lang") in (None, lang)}

    def idx(self, key, t, loop=False):
        m = META[key]
        d = m["durations"]
        ticks = t / 30.0 * m["fps"]
        tot = sum(d)
        if loop:
            ticks %= tot
        elif ticks >= tot:
            return len(d) - 1
        acc = 0
        for i, x in enumerate(d):
            acc += x
            if ticks < acc:
                return i
        return len(d) - 1

    def length_f(self, key):
        m = META[key]
        return sum(m["durations"]) / m["fps"] * 30.0

    def blit(self, canvas, key, i, at, flip=False, alpha=1.0):
        m = META[key]
        f = self.F[key][i]
        ax, ay = m["anchor"]
        if flip:
            f = f[:, ::-1]
            ax = f.shape[1] - ax
        if alpha < 1:
            f = f.copy()
            f[..., 3] = (f[..., 3] * alpha).astype(np.uint8)
        im = Image.fromarray(np.ascontiguousarray(f), "RGBA")
        tmp = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        tmp.paste(im, (int(round(at[0] - ax)), int(round(at[1] - ay))))
        canvas.alpha_composite(tmp)

    def frame(self, bg, f, out_f=None):
        c = bg.copy()
        lang = self.lang
        dim = 90 / 255 * min(1.0, f / 8.0)
        if out_f is not None:
            dim *= 1 - min(1.0, max(0.0, (out_f - 5) / 10.0))
        ov = Image.new("RGBA", c.size, (0, 0, 0, 0))
        ImageDraw.Draw(ov).rectangle([0, 0, 1400, 1080], fill=(13, 12, 15, int(dim * 255)))
        c.alpha_composite(ov)
        if out_f is not None:
            i = self.idx("out_" + lang, out_f)
            self.blit(c, "out_" + lang, i, SCREEN)
            return c
        hit = TL["hit"]
        sx, sy = (SHAKE[int(f - hit)] if 0 <= f - hit < len(SHAKE) else (0, 0))
        at = (SCREEN[0] + sx, SCREEN[1] + sy)
        if f >= TL["wave"]:
            self.blit(c, "fala", self.idx("fala", f - TL["wave"]), at)
        if f < TL["kartusz"]:
            self.blit(c, "in", self.idx("in", f), at)
        else:
            self.blit(c, "kartusz", 0, at)
            self.blit(c, "zar_loop", self.idx("zar_loop", f - TL["zar"], True), at)
            self.blit(c, "krew_loop", self.idx("krew_loop", f - TL["krew"], True), at)
        if f >= TL["skulls"]:
            le = self.length_f("oczy_in")
            half = self.length_f("oczy_loop") / 2
            for k, (ox, oy) in enumerate(EYES_OFF):
                t = f - TL["skulls"]
                ex = (at[0] + ox, at[1] + oy)
                if t < le:
                    self.blit(c, "oczy_in", self.idx("oczy_in", t), ex, flip=k == 1)
                else:
                    self.blit(c, "oczy_loop", self.idx("oczy_loop", t - le + (half if k else 0), True), ex, flip=k == 1)
        if f >= TL["napis"]:
            t = f - TL["napis"]
            ln = self.length_f("napis_in_" + lang)
            if t < ln:
                self.blit(c, "napis_in_" + lang, self.idx("napis_in_" + lang, t), at)
            else:
                self.blit(c, "napis_loop_" + lang, self.idx("napis_loop_" + lang, t - ln, True), at)
        if f >= TL["sub"]:
            t = f - TL["sub"]
            ln = self.length_f("podtytul_in_" + lang)
            if t < ln:
                self.blit(c, "podtytul_in_" + lang, self.idx("podtytul_in_" + lang, t), at)
            else:
                self.blit(c, "podtytul_loop_" + lang, self.idx("podtytul_loop_" + lang, t - ln, True), at)
        return c


def preview(sheet=None, gif=None):
    bgp = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/bonus_3bebny.png"
    bg = Image.open(bgp).convert("RGBA").resize((1920, 1080)) if os.path.exists(bgp) else \
        Image.new("RGBA", (1920, 1080), (30, 28, 34, 255))
    rows = []
    for lang in ("pl", "en"):
        S = Sim(lang)
        total = TL["sub"] + 75
        frames = [S.frame(bg, f) for f in range(total)]
        frames += [S.frame(bg, total, out_f=o) for o in range(17)]
        vdir = os.path.join(OUT, "_klatki_" + lang)
        os.makedirs(vdir, exist_ok=True)
        for i, fr in enumerate(frames):
            fr.convert("RGB").save(os.path.join(vdir, "%04d.png" % i))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "30", "-i", os.path.join(vdir, "%04d.png"),
                        "-pix_fmt", "yuv420p", "-crf", "16", os.path.join(OUT, "preview_%s.mp4" % lang)], check=True)
        if gif and lang == "pl":
            crop = (230, 170, 1170, 770)
            gf = [fr.crop(crop).convert("RGB") for fr in frames[:TL["sub"] + 30]]
            gf = [g.resize((g.width * 3 // 4, g.height * 3 // 4), Image.NEAREST) for g in gf]
            gf[0].save(gif, save_all=True, append_images=gf[1:], duration=33, loop=0, optimize=False)
        keys = [(1, "1 cięcie"), (4, "4 otwarcie"), (5, "5 UDERZENIE"), (7, "7 czaszki"), (9, "9 czaszki hit"),
                (13, "13 oczy"), (16, "16 litery"), (30, "30 wbicie"), (TL["napis"] + 2 * 15, "kulminacja"),
                (TL["napis"] + 2 * 16, "echo"), (TL["sub"] + 6, "podtytuł"), (TL["sub"] + 60, "pętla"),
                (None, 1), (None, 4), (None, 8)]
        row = []
        for f, lab in keys:
            im = S.frame(bg, total, out_f=lab) if f is None else S.frame(bg, f)
            im = im.crop((200, 170, 1200, 770)).resize((500, 300), Image.NEAREST)
            d = ImageDraw.Draw(im)
            d.rectangle([0, 0, 500, 16], fill=(13, 12, 15, 255))
            d.text((4, 2), "%s  %s" % (lang.upper(), lab if f is not None else "wyjście %d" % lab), fill=(243, 216, 216, 255))
            row.append(im)
        rows.append(row)
        rows.append([S.frame(bg, TL["sub"] + 40).crop((200, 170, 1200, 770))])
    if sheet:
        cols = 5
        Wt = 500 * cols
        Ht = sum(300 * 3 if len(r) > 1 else 600 for r in rows)
        sh = Image.new("RGB", (Wt, Ht), (8, 8, 10))
        y = 0
        for r in rows:
            if len(r) > 1:
                for i, im in enumerate(r):
                    sh.paste(im.convert("RGB"), ((i % cols) * 500, y + (i // cols) * 300))
                y += 900
            else:
                sh.paste(r[0].convert("RGB"), ((Wt - 1000) // 2, y))
                y += 600
        sh.save(sheet)
        print("arkusz:", sheet)


def main():
    build()
    if "--no-preview" not in sys.argv:
        sheet = next((sys.argv[i + 1] for i, a in enumerate(sys.argv) if a == "--sheet"), os.path.join(OUT, "sheet_v5.png"))
        gif = next((sys.argv[i + 1] for i, a in enumerate(sys.argv) if a == "--gif"), os.path.join(OUT, "wejscie_pl.gif"))
        preview(sheet, gif)


if __name__ == "__main__":
    main()
