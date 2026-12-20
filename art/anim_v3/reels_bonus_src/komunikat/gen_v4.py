#!/usr/bin/env python3
"""Komunikat po 3 czaszkach v4 – „OSTATECZNA PRÓBA / CIĄGNIJ WAJCHĘ” (EN „FINAL TRIAL / PULL THE LEVER”), 17.12.2026.

Uwaga autora do v3: „nie na całą szerokość pola gry, ładniejsze, nie aż tak pikselowate, bardziej fancy”.
v4 = zwarty, wyśrodkowany KARTUSZ-ilustracja (filtr liniowy, display_scale 1 albo 2, antyaliasing, miękkie cieniowanie):
gotycka tarcza z kutego żelaza z runami i kościaną wstawką, czaszki z v1 (te same proporcje – big_skull) po bokach
na skrzyżowanych piszczelach, mała czaszka w koronie kolców, wstęga z podtytułem, zacieki krwi. Napis krojem pióra
z v1 (text.py: G) – rysowany gładko w wysokiej rozdzielczości, laka krwi z fazą i połyskiem.

Gama kolorów: tokeny (void-deep, void, iron-shadow, panel, ash-light, scab-deep, scab-dark, scab, blood, flesh…, bone)
+ odcienie pośrednie (ilustracja: filter linear – bez limitu 21 tokenów, ale w ich gamie).

Wynik: v4/tasmy/*.png (atlasy przyciętych klatek), v4/tasmy_v4.json (kontrakt maszynowy), v4/preview_{pl,en}.mp4,
v4/sheet_v4.png. Kontrakt słowny: README.md (sekcja v4). Wnoszenie: reels_bonus_wnies.py --only-banner --assets.
Uruchom: python3 gen_v4.py [--no-preview] [--sheet <png>] [--gif <gif>]
gen.py (v1) i gen_v2.py (v2/v3) zostają – historyczne; kod gry do czasu podpięcia v4 używa taśm v3.
"""
import hashlib
import json
import math
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, HERE)
from text import G, TAIL, TAIL_NIB  # noqa: E402  krój v1 (pióro): tylko definicje kresek

OUT = os.path.join(HERE, "v4")
TAPES = os.path.join(OUT, "tasmy")
SS = 2                                   # nadpróbkowanie (rysunek w 2× rozdzielczości ekranu, potem INTER_AREA)
CW, CH = 1040, 640                       # płótno kartusza w px ekranu (display_scale 1)
CX, CY = CW // 2, CH // 2                # środek kartusza = zaczep wszystkich warstw
HW, HH = CW * SS, CH * SS
SCREEN = (700, 470)                      # środek kartusza na ekranie przy polu gry 0..1401 (= field_right / 2, 470)
FW, FH = 1600, 1000                      # płótno fali (px ekranu); taśma w ds 2
TEXT = {"pl": (["OSTATECZNA", "PRÓBA"], "CIĄGNIJ WAJCHĘ"), "en": (["FINAL", "TRIAL"], "PULL THE LEVER")}
RNG = np.random.RandomState(4)


def hx(c):
    c = c.lstrip("#")
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


VOIDD, VOID, IRONS, PANEL, ASH = hx("0d0c0f"), hx("1b1a1d"), hx("141317"), hx("353441"), hx("4b4a5a")
SCABD, SCABK, SCAB, BLOOD = hx("2a1517"), hx("3a1416"), hx("6e1719"), hx("ac1717")
FLESHD, FLESH, BONES, BONE = hx("8a6a6c"), hx("b18b8b"), hx("d8b5b5"), hx("f3d8d8")
EMBER = hx("d6453c")
HOT = hx("fff0e8")

IRON_R = ["0d0c0f", "141317", "1b1a1d", "24232a", "353441", "4b4a5a", "77707e"]
BONE_R = ["1b1a1d", "3a2a2e", "6a5052", "8a6a6c", "b18b8b", "d8b5b5", "f3d8d8", "fff4f0"]
BLOOD_R = ["120507", "220a0c", "3e0e10", "5e1416", "8c181b", "ac1717", "d6453c"]
TITLE_R = ["1e0709", "3a0d10", "6e1719", "9a1a19", "ac1717", "c8302a", "e07a66", "f3d8d8"]
PARCH_R = ["1b1a1d", "3a2628", "5a3c3e", "7a5a5c", "9a7a78", "b89a94", "d8bcb4"]
SUB_R = ["160709", "2a0c0e", "3a1416", "5a1214", "6e1719"]


# ------------------------------------------------------------------ podstawy: maski (pokrycie 0..1, 2× rozdz.)
def P(x, y):
    """Współrzędne projektu (px ekranu względem środka kartusza) → piksele wysokiej rozdzielczości."""
    return (CX + x) * SS, (CY + y) * SS


def _fix(pts):
    return np.array([[int(round(a * 8)), int(round(b * 8))] for a, b in pts], np.int32)


def m_poly(pts, shape=(HH, HW)):
    im = np.zeros(shape, np.uint8)
    cv2.fillPoly(im, [_fix([P(x, y) for x, y in pts])], 255, cv2.LINE_AA, shift=3)
    return im.astype(np.float32) / 255.0


def m_ellipse(x, y, rx, ry=None, ang=0.0):
    ry = rx if ry is None else ry
    im = np.zeros((HH, HW), np.uint8)
    cx, cy = P(x, y)
    cv2.ellipse(im, (int(cx * 8), int(cy * 8)), (max(1, int(rx * SS * 8)), max(1, int(ry * SS * 8))), ang, 0, 360,
                255, -1, cv2.LINE_AA, shift=3)
    return im.astype(np.float32) / 255.0


def m_stroke(pts, shape=(HH, HW), local=False):
    """pts: [(x, y, r)] – łańcuch kół (pędzel o zmiennej grubości), wypukłe otoczki między kolejnymi kołami."""
    im = np.zeros(shape, np.uint8)
    conv = (lambda x, y: (x, y)) if local else P
    k = 1.0 if local else SS
    circ = []
    for x, y, r in pts:
        cx, cy = conv(x, y)
        circ.append([(cx + math.cos(a) * r * k, cy + math.sin(a) * r * k) for a in np.linspace(0, 2 * math.pi, 20)])
    if len(circ) == 1:
        circ.append(circ[0])
    for a, b in zip(circ, circ[1:]):
        hull = cv2.convexHull(_fix(a + b))
        cv2.fillConvexPoly(im, hull, 255, cv2.LINE_AA, shift=3)
    return im.astype(np.float32) / 255.0


def union(*ms):
    out = ms[0].copy()
    for m in ms[1:]:
        np.maximum(out, m, out=out)
    return out


def catmull(pts, n=14, closed=True):
    P_ = list(pts)
    out = []
    N = len(P_)
    rng = range(N) if closed else range(N - 1)
    for i in rng:
        p0, p1 = np.array(P_[(i - 1) % N]), np.array(P_[i])
        p2, p3 = np.array(P_[(i + 1) % N]), np.array(P_[(i + 2) % N])
        if not closed:
            p0 = np.array(P_[max(i - 1, 0)])
            p3 = np.array(P_[min(i + 2, N - 1)])
        for t in np.linspace(0, 1, n, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                                    + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)))
    if not closed:
        out.append(tuple(P_[-1]))
    return out


def noise(seed, shape=(HH, HW), octaves=((6, 0.45), (24, 0.3), (90, 0.25))):
    rs = np.random.RandomState(seed)
    h, w = shape
    acc = np.zeros(shape, np.float32)
    for cells, amp in octaves:
        g = rs.rand(max(2, int(cells * h / max(h, w))) + 1, cells + 1).astype(np.float32)
        acc += cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC) * amp
    acc -= acc.mean()
    return acc / (np.abs(acc).max() + 1e-6)


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s)


def dist_in(cov):
    return cv2.distanceTransform((cov > 0.5).astype(np.uint8), cv2.DIST_L2, 5)


def dist_out(cov):
    return cv2.distanceTransform((cov <= 0.5).astype(np.uint8), cv2.DIST_L2, 5)


def ramp(stops):
    cols = np.array([hx(c) if isinstance(c, str) else c for c in stops], np.float32)
    xs = np.linspace(0, 1, len(cols))

    def f(v):
        v = np.clip(v, 0, 1)
        return np.stack([np.interp(v, xs, cols[:, i]) for i in range(3)], -1).astype(np.float32)
    return f


LIGHT = np.array([-0.5, -0.72, 0.48], np.float32)
LIGHT /= np.linalg.norm(LIGHT)
BELOW = np.array([0.25, 0.85, 0.45], np.float32)
BELOW /= np.linalg.norm(BELOW)


def normals(h):
    gy, gx = np.gradient(h)
    n = np.stack([-gx, -gy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


def height(cov, R, profile="dome"):
    d = np.clip(dist_in(cov) / (R * SS), 0, 1)
    if profile == "dome":
        h = np.sqrt(1 - (1 - d) ** 2)
    elif profile == "rail":
        h = np.sin(d * math.pi / 2)
    else:
        h = d
    return blur(h * R * SS, 0.8 * SS)


def shade(cov, stops, R, amb=0.22, nz=None, nzamt=0.0, spec=0.0, spec_p=16, rim=0.0, rimc=SCAB, h=None, extra=None,
          profile="dome"):
    """Pokrycie → warstwa RGBA (premult): wypukłość z odległości od krawędzi, światło z lewej-góry, połysk,
    czerwony odblask od dołu (krew w piwnicy)."""
    if h is None:
        h = height(cov, R, profile)
    n = normals(h)
    lam = np.clip(n @ LIGHT, 0, 1)
    v = amb + (1 - amb) * lam
    if nz is not None:
        v = v + nzamt * nz
    if extra is not None:
        v = v + extra
    rgb = ramp(stops)(v)
    if spec:
        rgb = rgb + (spec * lam ** spec_p)[..., None] * BONE
    if rim:
        rb = np.clip(n @ BELOW, 0, 1) ** 2
        rgb = rgb + (rim * rb)[..., None] * rimc
    rgb = np.clip(rgb, 0, 1)
    return np.concatenate([rgb * cov[..., None], cov[..., None]], -1)


def solid(cov, col, a=1.0):
    al = np.clip(cov * a, 0, 1)
    return np.concatenate([np.asarray(col, np.float32)[None, None, :] * al[..., None], al[..., None]], -1)


def over(dst, src):
    dst *= (1 - src[..., 3:4])
    dst += src
    return dst


def add(dst, src, k=1.0):
    dst += src * k
    np.clip(dst, 0, 1, out=dst)
    return dst


def ring(cov, w):
    """Obrys tuszem o grubości w px ekranu (pokrycie, łącznie z wnętrzem)."""
    return np.clip(w * SS - dist_out(cov) + 0.5, 0, 1)


def ink(dst, cov, w=2.5, col=VOIDD):
    over(dst, solid(ring(cov, w), col))
    return dst


def down(L, f):
    h, w = L.shape[:2]
    return cv2.resize(L, (w // f, h // f), interpolation=cv2.INTER_AREA)


def straight(L):
    a = L[..., 3:4]
    rgb = np.where(a > 1e-4, L[..., :3] / np.maximum(a, 1e-4), 0)
    out = np.concatenate([np.clip(rgb, 0, 1), np.clip(a, 0, 1)], -1)
    return (out * 255 + 0.5).astype(np.uint8)


def blank(c=4):
    return np.zeros((HH, HW, c), np.float32) if c else np.zeros((HH, HW), np.float32)


# ------------------------------------------------------------------ części kartusza
def plate_outline():
    right = [(0, -180), (24, -160), (72, -141), (150, -132), (222, -131), (252, -150), (276, -130), (286, -94),
             (270, -54), (283, -16), (283, 20), (270, 58), (288, 94), (268, 118), (222, 111), (150, 108), (80, 116),
             (30, 128), (0, 142)]
    loop = right + [(-x, y) for x, y in reversed(right[1:-1])]
    return catmull(loop, 12)


def skull(cx, cy, sc, seed=11):
    """Czaszka v1 (big_skull z base.py, siatka 40×46) – gładka, cieniowana. -> (warstwa, pokrycie, oczodoły [(x, y)],
    maski oczodołów)."""
    U = lambda x, y: (cx + (x - 20) * sc, cy + (y - 24) * sc)  # noqa: E731
    Up = lambda pts: [U(x, y) for x, y in pts]  # noqa: E731
    cran = union(m_ellipse(*U(20, 17), 14.5 * sc, 13 * sc), m_ellipse(*U(20, 25), 12.6 * sc, 6.5 * sc),
                 m_poly(Up([(11.5, 27), (28.5, 27), (27, 37.2), (13, 37.2)])))
    jaw = m_poly(Up([(13.4, 36.2), (26.6, 36.2), (26.2, 40.2), (24.5, 41.6), (15.5, 41.6), (13.8, 40.2)]))
    body = union(cran, jaw)
    L = blank()
    ink(L, body, 2.6)
    nz = noise(seed, octaves=((40, 0.5), (140, 0.5)))
    dark = 0.0 * body
    temples = m_poly(Up([(5, 24), (11, 27.5), (12.5, 33), (9, 33)])) + m_poly(Up([(35, 24), (29, 27.5), (27.5, 33), (31, 33)]))
    dark = dark - 0.22 * blur(np.clip(temples, 0, 1), 2 * SS)
    yy = np.arange(HH, dtype=np.float32)[:, None] / SS - CY
    dark = dark - 0.12 * np.clip((yy - (cy + 7.2 * sc)) / (4 * sc), 0, 1)
    sockets, cents = [], []
    for sg in (-1, 1):
        ex = 20 + sg * 6.6
        e = m_ellipse(*U(ex, 21.0), 5.3 * sc, 5.4 * sc)
        brow = m_poly(Up([(ex - sg * 9, 10), (ex + sg * 7, 10), (ex + sg * 7, 18.4), (ex - sg * 9, 15.6)]))
        s = np.clip(e - brow, 0, 1)
        sockets.append(s)
        cents.append(U(ex, 21.6))
    so = union(*sockets)
    nose = m_poly(Up([(20, 25.4), (23.2, 31.2), (20, 30.2), (16.8, 31.2)]))
    holes = union(so, nose)
    dark = dark - 0.45 * blur(holes, 2.2 * SS) - 0.18 * blur(holes, 5 * SS)
    lay = shade(body, BONE_R, 10 * sc / 2.2, amb=0.18, nz=nz, nzamt=0.07, spec=0.25, rim=0.35, rimc=SCAB, extra=dark)
    over(L, lay)
    # oczodoły: głęboka czerń, przy dnie słaby żar (stan „zgaszony” – zapłon robią taśmy oczu)
    yy_s = yy - (cents[0][1])
    ember = np.clip((yy_s + 2.5 * sc) / (4 * sc), 0, 1) * 0.35
    hol = solid(holes, VOIDD)
    hol[..., :3] = hol[..., :3] * (1 - ember[..., None] * so[..., None]) + (SCAB * ember[..., None] * so[..., None]) * holes[..., None]
    over(L, hol)
    # zęby: linia ust i szpary
    teeth = np.zeros((HH, HW), np.float32)
    for x in (15.2, 18.1, 21.0, 23.9, 26.0):
        if x > 25.5:
            continue
        teeth = np.maximum(teeth, m_stroke([(*U(x + 0.9, 36.4), 0.32 * sc), (*U(x + 0.9, 40.6), 0.26 * sc)]))
    teeth = np.maximum(teeth, m_stroke([(*U(14.2, 36.3), 0.3 * sc), (*U(20, 36.7), 0.36 * sc), (*U(25.8, 36.3), 0.3 * sc)]))
    over(L, solid(teeth * body, VOIDD, 0.92))
    crack = m_stroke([(*U(11.5, 8.5), 0.28 * sc), (*U(13.8, 11.0), 0.22 * sc), (*U(13.0, 13.2), 0.2 * sc),
                      (*U(15.6, 16.0), 0.12 * sc)])
    over(L, solid(crack * body, VOIDD, 0.85))
    return L, body, cents, sockets


def femur(cx, cy, ang, ln, r):
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    nx, ny = -dy, dx
    p0 = (cx - dx * ln / 2, cy - dy * ln / 2)
    p1 = (cx + dx * ln / 2, cy + dy * ln / 2)
    m = m_stroke([(p0[0], p0[1], r * 0.8), (cx, cy, r * 0.62), (p1[0], p1[1], r * 0.8)])
    for (px, py), sg in ((p0, -1), (p1, 1)):
        for k in (-1, 1):
            m = np.maximum(m, m_ellipse(px + nx * k * r * 0.72 + dx * sg * r * 0.25,
                                        py + ny * k * r * 0.72 + dy * sg * r * 0.25, r * 1.08))
    return m


def drip_mask(x, y0, ln, r=3.2):
    m = m_stroke([(x, y0, r * 1.25), (x + 0.4, y0 + ln * 0.35, r * 0.8), (x + 0.2, y0 + ln * 0.7, r * 0.6),
                  (x, y0 + ln - r * 0.6, r * 0.75)])
    m = np.maximum(m, m_ellipse(x, y0 + ln, r * 1.25, r * 1.4))
    m = np.maximum(m, m_ellipse(x, y0, r * 2.2, r * 0.9))
    return m


def glossy_blood(cov, R=3.0, spec=0.9):
    return shade(cov, BLOOD_R, R, amb=0.25, spec=spec, spec_p=22)


RUNES = [
    [[(0, 0), (0, 1)], [(0, 0.15), (0.6, 0)], [(0, 0.45), (0.6, 0.3)]],
    [[(0, 0), (0, 1)], [(0, 0.25), (0.55, 0.5), (0, 0.75)]],
    [[(0.3, 0), (0.3, 1)], [(0, 0), (0.3, 0.4), (0.6, 0)]],
    [[(0.3, 0), (0.6, 0.33), (0.3, 0.66), (0, 0.33), (0.3, 0)], [(0.3, 0.66), (0, 1)], [(0.3, 0.66), (0.6, 1)]],
    [[(0, 0), (0.6, 1)], [(0.6, 0), (0, 1)]],
    [[(0.3, 0), (0.3, 1)], [(0, 0.3), (0.3, 0), (0.6, 0.3)]],
    [[(0, 0), (0, 1)], [(0.6, 0), (0.6, 1)], [(0, 0), (0.6, 1)], [(0.6, 0), (0, 1)]],
    [[(0.1, 0), (0.5, 0.3), (0.1, 0.65), (0.5, 1)]],
    [[(0, 0), (0, 1)], [(0, 0.5), (0.6, 0.15)], [(0, 0.5), (0.6, 0.85)]],
]


def build_kartusz():
    """Kartusz bez napisów, oczy zgaszone. -> dict warstw i masek (2× rozdz.)."""
    K = {}
    L = blank()
    # 1. skrzyżowane piszczele za czaszkami (za tarczą)
    bones = np.zeros((HH, HW), np.float32)
    for sx in (-1, 1):
        for ang in (34, -34):
            bones = np.maximum(bones, femur(sx * 330, 8, ang, 172, 8.5))
    ink(L, bones, 2.4)
    over(L, shade(bones, BONE_R, 7, amb=0.08, nz=noise(5, octaves=((60, 1.0),)), nzamt=0.06, spec=0.12, rim=0.3,
                     extra=-0.2))
    # 2. kute żelazo: zawijasy z uszu tarczy i korona kolców
    curls = np.zeros((HH, HW), np.float32)
    for sx in (-1, 1):
        pts = [(sx * 262, -140, 8.5), (sx * 300, -152, 7.5), (sx * 336, -170, 6.5)]
        cxs, cys, r0 = sx * 338, -196, 26
        for i in range(46):
            t = i / 45
            a = math.radians(90 + sx * (-0 - 400 * t)) if sx > 0 else math.radians(90 + 400 * t)
            rr = r0 * (1 - 0.72 * t)
            pts.append((cxs + math.cos(a) * rr, cys + math.sin(a) * rr, 6.5 - 4.0 * t))
        curls = np.maximum(curls, m_stroke(pts))
        # cierń na zawijasie
        for (tx, ty, ta) in ((sx * 300, -150, -100), (sx * 318, -158, -60 if sx > 0 else -120)):
            a = math.radians(ta)
            curls = np.maximum(curls, m_poly([(tx - 4, ty), (tx + 4, ty), (tx + math.cos(a) * 18, ty + math.sin(a) * 18)]))
    spikes = np.zeros((HH, HW), np.float32)
    tips = []
    for ang, ln, w in ((-90, 108, 20), (-70, 80, 16), (-110, 80, 16), (-50, 66, 14), (-130, 66, 14),
                        (-30, 46, 12), (-150, 46, 12)):
        a = math.radians(ang)
        bx, by = 0, -172
        nx, ny = -math.sin(a), math.cos(a)
        tip = (bx + math.cos(a) * ln, by + math.sin(a) * ln)
        spikes = np.maximum(spikes, m_poly([(bx + nx * w / 2, by + ny * w / 2), tip, (bx - nx * w / 2, by - ny * w / 2)]))
        tips.append((tip, a, ln, w))
    iron2 = union(curls, spikes)
    ink(L, iron2, 2.4)
    over(L, shade(iron2, IRON_R, 4.5, amb=0.2, spec=0.35, rim=0.6, rimc=SCAB))
    coat = np.zeros((HH, HW), np.float32)
    for (tx, ty), a, ln, w in tips:
        b = (tx - math.cos(a) * ln * 0.42, ty - math.sin(a) * ln * 0.42)
        nx, ny = -math.sin(a), math.cos(a)
        ww = w * 0.42 / 2 + 1.2
        coat = np.maximum(coat, m_poly([(b[0] + nx * ww, b[1] + ny * ww), (tx + math.cos(a) * 1.5, ty + math.sin(a) * 1.5),
                                        (b[0] - nx * ww, b[1] - ny * ww)]))
    coat *= spikes > 0.02
    over(L, glossy_blood(coat, 2.0, 0.6))
    # 3. tarcza: żelazna rama (szyna), nity i runy, kościana wstawka, rowek, pole
    out = plate_outline()
    plate = m_poly(out)
    K["plate"] = plate
    ink(L, plate, 3.0)
    d = dist_in(plate) / SS
    BAND, BEAD0, BEAD1, GROOVE = 22.0, 22.0, 28.5, 31.5
    band = plate * np.clip(BAND - d + 0.5, 0, 1)
    hb = np.sin(np.clip(d / BAND, 0, 1) * math.pi) * 9 * SS
    hb = blur(hb, 0.8 * SS)
    nzI = noise(21, octaves=((30, 0.5), (160, 0.5)))
    over(L, shade(band, IRON_R, 6, amb=0.16, nz=nzI, nzamt=0.10, spec=0.45, spec_p=24, rim=0.55, rimc=SCAB, h=hb))
    bead = plate * np.clip(d - BEAD0 + 0.5, 0, 1) * np.clip(BEAD1 - d + 0.5, 0, 1)
    hbd = np.sin(np.clip((d - BEAD0) / (BEAD1 - BEAD0), 0, 1) * math.pi) * 3.5 * SS
    over(L, shade(bead, BONE_R, 3, amb=0.15, spec=0.35, h=blur(hbd, 0.6 * SS), extra=-0.08))
    groove = plate * np.clip(d - BEAD1 + 0.5, 0, 1) * np.clip(GROOVE - d + 0.5, 0, 1)
    over(L, solid(groove, VOIDD))
    field = plate * np.clip(d - GROOVE + 0.5, 0, 1)
    K["field"] = field
    yy, xx = np.mgrid[0:HH, 0:HW].astype(np.float32)
    rx = (xx / SS - CX) / 300.0
    ry = (yy / SS - CY + 20) / 170.0
    rr = np.sqrt(rx ** 2 + ry ** 2)
    nzF = noise(33, octaves=((10, 0.4), (50, 0.35), (220, 0.25)))
    v = np.clip(1 - rr, 0, 1) ** 1.2
    fcol = ramp(["0d0c0f", "1a0d0f", "2a1517", "3a1416"])(np.clip(v * 0.95 + nzF * 0.07, 0, 1))
    # wewnętrzny obrys (cienka linia) i wyryta klepsydra
    inner = np.clip(1.4 * SS - np.abs(d - 40) * SS, 0, 1) * field
    hgx = [(-62, -118), (62, -118), (8, -22), (62, 74), (-62, 74), (-8, -22), (-62, -118)]
    hg = np.zeros((HH, HW), np.uint8)
    cv2.polylines(hg, [_fix([P(x, y) for x, y in hgx])], True, 255, int(2.2 * SS), cv2.LINE_AA, shift=3)
    hg = hg.astype(np.float32) / 255
    fcol = fcol * (1 - 0.55 * inner[..., None]) + SCAB[None, None, :] * 0.55 * inner[..., None]
    fcol = fcol * (1 - 0.35 * hg[..., None]) + SCABK[None, None, :] * 0.0 + SCAB[None, None, :] * 0.22 * hg[..., None]
    # cień rzucany przez ramę na pole (światło z lewej-góry)
    sh = blur(np.clip(1 - field, 0, 1), 6 * SS)
    shs = np.roll(np.roll(sh, int(5 * SS), 0), int(4 * SS), 1)
    fcol = fcol * (1 - 0.65 * np.clip(shs, 0, 1)[..., None])
    over(L, np.concatenate([fcol * field[..., None], field[..., None]], -1))
    # nity i runy w szynie ramy (wzdłuż linii środkowej d = 11)
    mid = ((d >= 11) * 255).astype(np.uint8) * (plate > 0.5)
    cs, _ = cv2.findContours(mid.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c = max(cs, key=len)[:, 0, :].astype(np.float32)
    top = np.argmin(np.abs(c[:, 0] - CX * SS) + (c[:, 1] - c[:, 1].min()) * 4)
    c = np.roll(c, -top, 0)
    seg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
    total = seg[-1]
    rivets = np.zeros((HH, HW), np.float32)
    runes_all = np.zeros((HH, HW), np.float32)
    runes = []
    step = 25 * SS
    nitem = int(total // step)
    for i in range(nitem):
        s = (i + 0.5) * total / nitem
        j = np.searchsorted(seg, s)
        px, py = c[min(j, len(c) - 1)] / SS - (CX, CY)
        if i % 4 == 0:
            rivets = np.maximum(rivets, m_ellipse(px, py, 4.6))
        else:
            g = RUNES[(i * 7 + i // 3) % len(RUNES)]
            im = np.zeros((HH, HW), np.uint8)
            h_, w_ = 12.0, 12.0
            for st in g:
                pts = [P(px + (u - 0.3) * w_, py + (v_ - 0.5) * h_) for u, v_ in st]
                cv2.polylines(im, [_fix(pts)], False, 255, int(round(1.9 * SS)), cv2.LINE_AA, shift=3)
            m = im.astype(np.float32) / 255
            runes_all = np.maximum(runes_all, m)
            a_par = min(s, total - s) / (total / 2)          # 0 = szczyt, 1 = dół (obie strony symetrycznie)
            runes.append(dict(x=px, y=py, a=a_par, m=m))
    over(L, solid(ring(rivets, 1.2), VOIDD))
    over(L, shade(rivets, IRON_R, 4.6, amb=0.25, spec=0.7, spec_p=20, rim=0.5, rimc=SCAB))
    # runy wyryte: rowek + słaby żar na dnie (stan spoczynku – świecenie robi taśma żaru)
    rg = solid(runes_all, VOIDD, 0.95)
    over(L, rg)
    rl = np.roll(np.roll(runes_all, -SS, 0), -SS, 1) * (1 - runes_all)
    over(L, solid(rl * band, ASH, 0.45))
    over(L, solid(blur(runes_all, 0.6 * SS) * runes_all, SCAB, 0.55))
    K["runes"] = runes
    K["runes_all"] = runes_all
    # 4. czaszka w koronie
    occ = np.zeros((HH, HW), np.float32)
    lay, body, _, _ = skull(0, -178, 1.75, seed=3)
    over(L, lay)
    occ = np.maximum(occ, ring(body, 2.6))
    # 5. czaszki boczne
    K["skull_eyes"] = []
    K["skull_sockets"] = []
    for sx in (-1, 1):
        lay, body, cents, socks = skull(sx * 338, 2, 3.7, seed=7 + sx)
        over(L, lay)
        occ = np.maximum(occ, ring(body, 2.6))
        K["skull_eyes"].append(cents)
        K["skull_sockets"].append(socks)
    # 6. wstęga
    rib, rib_top = ribbon(L)
    occ = np.maximum(occ, ring(rib, 2.6))
    K["ribbon_top"] = rib_top
    # 7. zacieki krwi (z wstęgi i ze szczęk czaszek)
    drips = []
    dm = np.zeros((HH, HW), np.float32)
    for x, ln in ((-168, 44), (-62, 74), (96, 34), (182, 58)):
        y0 = rib_top + 50 + 3 * math.sin(x / 55.0) - 2
        dm = np.maximum(dm, drip_mask(x, y0, ln))
        drips.append((x, y0 + ln, 3.2 * 1.25))
    for sx in (-1, 1):
        for ox, ln in ((-10, 46), (14, 30)):
            x = sx * 338 + ox * sx
            y0 = 2 + 16.6 * 3.7
            dm = np.maximum(dm, drip_mask(x, y0, ln, 2.8))
            drips.append((x, y0 + ln, 2.8 * 1.25))
    ink(L, dm, 1.6, SCABD)
    over(L, glossy_blood(dm, 3.0, 0.9))
    occ = np.maximum(occ, dm)
    K["drips"] = drips
    K["occ"] = occ
    # cień całości
    A = L[..., 3].copy()
    sh = blur(A, 9 * SS)
    sh = np.roll(np.roll(sh, int(9 * SS), 0), int(6 * SS), 1)
    base = solid(sh, VOIDD, 0.75)
    K["L"] = over(base, L)
    return K


def ribbon(L):
    top = 132.0

    def ytop(x):
        return top + 3 * math.sin(x / 55.0)
    xs = np.linspace(-238, 238, 60)
    strip = [(x, ytop(x)) for x in xs] + [(x, ytop(x) + 50) for x in xs[::-1]]
    ends = []
    for sx in (-1, 1):
        ends.append([(sx * 222, top + 10), (sx * 306, top + 18), (sx * 288, top + 44), (sx * 308, top + 72),
                     (sx * 222, top + 64)])
    em = union(*[m_poly(e) for e in ends])
    folds = union(*[m_poly([(sx * 238, top + 50 + 3 * math.sin(sx * 238 / 55)), (sx * 222, top + 64), (sx * 222, top + 46)])
                    for sx in (-1, 1)])
    cm = m_poly(strip)
    nz = noise(41, octaves=((20, 0.5), (90, 0.5)))
    yy = np.arange(HH, dtype=np.float32)[:, None] / SS - CY
    cyl = 1 - ((yy - (top + 25)) / 25.0) ** 2
    ink(L, union(em, folds, cm), 2.6)
    for m, k in ((em, 0.55), (folds, 0.3)):
        de = np.clip(1 - dist_in(m) / (5 * SS), 0, 1)
        over(L, shade(m, PARCH_R, 6, amb=0.2, nz=nz, nzamt=0.1, extra=-(1 - k) * 0.5 - 0.3 * de))
    de = np.clip(1 - dist_in(cm) / (6 * SS), 0, 1)
    ext = 0.25 * np.clip(cyl, 0, 1) - 0.35 * de * (0.6 + 0.4 * (nz > 0))
    lay = shade(cm, PARCH_R, 8, amb=0.2, nz=nz, nzamt=0.1, extra=ext, rim=0.2, rimc=SCAB)
    over(L, lay)
    # plamy krwi na wstędze
    st = np.clip((noise(77, octaves=((14, 0.6), (60, 0.4))) - 0.25) * 3, 0, 1) * union(cm, em)
    st = st * np.clip(0.4 + de * 1.2, 0, 1)
    over(L, solid(st, SCAB, 0.55))
    return union(em, folds, cm), top


# ------------------------------------------------------------------ napisy (krój pióra v1, gładko)
class Text:
    """Litery krojem pióra (text.G) w wysokiej rozdzielczości; lokalne płótno + położenie na płótnie kartusza."""

    def __init__(self, txt, unit, cx, cap_top, nib=(1.25, 0.62), ang=-32, gap=1.25):
        self.txt = txt
        k = unit * SS
        adv = sum(G[c][0] + gap for c in txt) - gap
        pad = 4.0
        w = int(math.ceil((adv + 2 * pad) * k))
        h = int(math.ceil((6 + 2 * pad + 4) * k))
        y0 = pad + 2.0
        ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        self.letters = []
        x = 0.0
        for ch in txt:
            wch, strokes = G[ch]
            im = np.zeros((h, w), np.uint8)

            def pen(st, sc):
                nw, nt = nib[0] / 2 * sc, nib[1] / 2 * sc
                cor = [(dx * ca - dy * sa, dx * sa + dy * ca) for dx, dy in ((-nw, -nt), (nw, -nt), (nw, nt), (-nw, nt))]
                if len(st) == 1:
                    st = st * 2
                for (xa, ya), (xb, yb) in zip(st, st[1:]):
                    pts = [((pad + x + px + cx_) * k, (y0 + py + cy_) * k) for (px, py) in ((xa, ya), (xb, yb))
                           for cx_, cy_ in cor]
                    cv2.fillConvexPoly(im, cv2.convexHull(_fix(pts)), 255, cv2.LINE_AA, shift=3)
            for st in strokes:
                pen(st, 1.0)
            if ch in TAIL:
                pen(TAIL[ch], TAIL_NIB)
            if strokes:
                self.letters.append(im.astype(np.float32) / 255)
            x += wch + gap
        self.w, self.h, self.k = w, h, k
        # położenie lewego górnego rogu lokalnego płótna na płótnie 2× (środek poziomo w cx, góra wersalików cap_top)
        self.ox = int(round((CX + cx) * SS - (pad + adv / 2) * k))
        self.oy = int(round((CY + cap_top) * SS - y0 * k))
        self.cap = (y0 * k, (y0 + 6) * k)

    def place(self, local):
        """Lokalna warstwa (h, w, C) → pełne płótno 2×."""
        full = np.zeros((HH, HW) + local.shape[2:], np.float32)
        y0, x0 = self.oy, self.ox
        ys, xs = max(0, -y0), max(0, -x0)
        ye, xe = min(self.h, HH - y0), min(self.w, HW - x0)
        full[y0 + ys:y0 + ye, x0 + xs:x0 + xe] = local[ys:ye, xs:xe]
        return full


def _lshade(cov, stops, R, amb, cap, extra=None, spec=0.0):
    """Cieniowanie lokalne (płótno napisu) – jak shade, z pionowym gradientem wersalika."""
    d = np.clip(cv2.distanceTransform((cov > 0.5).astype(np.uint8), cv2.DIST_L2, 5) / R, 0, 1)
    h = blur(np.sqrt(1 - (1 - d) ** 2) * R, 0.8 * SS)
    n = normals(h)
    lam = np.clip(n @ LIGHT, 0, 1)
    yy = np.arange(cov.shape[0], dtype=np.float32)[:, None]
    vt = 1 - np.clip((yy - cap[0]) / (cap[1] - cap[0]), 0, 1.25)
    v = amb + 0.5 * (1 - amb) * lam + 0.42 * vt
    if extra is not None:
        v = v + extra
    rgb = ramp(stops)(v)
    if spec:
        rgb = np.clip(rgb + (spec * lam ** 18)[..., None] * BONE, 0, 1)
    return rgb, lam


def title_layer(T, vis, heat, glint=None, flare=0.0):
    """Napis: vis/heat – lista (na literę) widoczności 0..1 i żaru 0..1; glint – pozycja połysku (0..1) albo None.
    -> warstwa premult na pełnym płótnie 2×."""
    cov = np.zeros((T.h, T.w), np.float32)
    H = np.zeros_like(cov)
    for m, v, h in zip(T.letters, vis, heat):
        cov = np.maximum(cov, m * v)
        H = np.maximum(H, m * h * (v > 0))
    if cov.max() <= 0:
        return None
    Lc = np.zeros((T.h, T.w, 4), np.float32)
    # cień i obrys tuszem
    sh = blur(cov, 5 * SS)
    sh = np.roll(np.roll(sh, int(6 * SS), 0), int(4 * SS), 1)
    over(Lc, solid(sh, VOIDD, 0.85))
    dout = cv2.distanceTransform((cov <= 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    over(Lc, solid(np.clip(4.6 * SS - dout + 0.5, 0, 1) * np.clip(cov.max(), 0, 1), SCABK, 0.9))
    over(Lc, solid(np.clip(3.2 * SS - dout + 0.5, 0, 1), VOIDD))
    rgb, lam = _lshade(cov, TITLE_R, 0.42 * T.k, 0.12, T.cap, spec=0.55)
    if glint is not None:
        yy, xx = np.mgrid[0:T.h, 0:T.w].astype(np.float32)
        pos = (xx + 0.55 * yy) / (T.w + 0.55 * T.h)
        band = np.exp(-((pos - glint) / 0.035) ** 2)
        rgb = np.clip(rgb + (band * (0.35 + 0.65 * lam))[..., None] * BONE * 0.85, 0, 1)
    if H.max() > 0 or flare:
        Hh = np.clip(H + flare, 0, 1)
        hot = ramp(["ac1717", "d6453c", "f08060", "ffd0c0", "fff4ee"])(Hh)
        rgb = rgb * (1 - Hh[..., None]) + hot * Hh[..., None]
    over(Lc, np.concatenate([rgb * cov[..., None], cov[..., None]], -1))
    full = T.place(Lc)
    # poświata żaru (dodawana)
    if H.max() > 0 or flare:
        gl = blur(np.clip(H + flare * cov, 0, 1), 7 * SS) * 1.6
        g = np.clip(gl, 0, 1)
        add(full, T.place(np.concatenate([np.clip(g[..., None] * (EMBER * 0.9 + 0.1), 0, 1), g[..., None] * 0.5], -1)))
    return full


def sub_layer(T, reveal=1.0, edge_heat=0.0, pulse=0.0):
    """Podtytuł na wstędze: atrament krwi (bez obrysu tuszem), reveal 0..1 odsłania od lewej (gorąca krawędź),
    pulse 0..1 rozjaśnia i daje poświatę."""
    cov = np.zeros((T.h, T.w), np.float32)
    for m in T.letters:
        cov = np.maximum(cov, m)
    xx = np.arange(T.w, dtype=np.float32)[None, :]
    xs = np.where(cov.max(0) > 0)[0]
    x0, x1 = xs.min(), xs.max()
    ex = x0 + (x1 - x0 + 30 * SS) * reveal
    cut = np.clip((ex - xx) / (6 * SS), 0, 1)
    cv_ = cov * cut
    if cv_.max() <= 0:
        return None
    Lc = np.zeros((T.h, T.w, 4), np.float32)
    dout = cv2.distanceTransform((cv_ <= 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    over(Lc, solid(np.clip(1.2 * SS - dout + 0.5, 0, 1) * cut, SCABD, 0.55))
    rgb, lam = _lshade(cv_, SUB_R + (["ac1717", "d6453c"] if pulse else []), 0.4 * T.k, 0.15 + 0.5 * pulse, T.cap,
                       spec=0.25 + 0.3 * pulse)
    heat = np.clip(1 - (ex - xx) / (26 * SS), 0, 1) * edge_heat * (cut > 0)
    if heat.max() > 0:
        hot = ramp(["ac1717", "d6453c", "ffd0c0", "fff4ee"])(heat)
        rgb = rgb * (1 - heat[..., None]) + hot * heat[..., None]
    over(Lc, np.concatenate([rgb * cv_[..., None], cv_[..., None]], -1))
    full = T.place(Lc)
    g = np.clip(blur(cv_ * (pulse + heat), 6 * SS) * 1.8, 0, 1)
    if g.max() > 0:
        add(full, T.place(np.concatenate([g[..., None] * (BLOOD * 0.6 + EMBER * 0.4), g[..., None] * 0.55], -1)))
    return full


def make_texts(lang, rib_top):
    lines, sub = TEXT[lang]
    gap = 1.25
    adv = [sum(G[c][0] + gap for c in s) - gap for s in lines]
    u = [min(12.5, 440.0 / a) for a in adv]
    if lang == "pl":
        u[1] = min(13.0, 440.0 / adv[1])
    caps = [6 * x for x in u]
    gapy = 24 if lang == "pl" else 22
    total = caps[0] + gapy + caps[1]
    top0 = -28 - total / 2
    T1 = Text(lines[0], u[0], 0, top0)
    T2 = Text(lines[1], u[1], 0, top0 + caps[0] + gapy)
    asub = sum(G[c][0] + gap for c in sub) - gap
    us = min(5.0, 400.0 / asub)
    TS = Text(sub, us, 0, rib_top + 25 - 3 * us, nib=(1.3, 0.62))
    return T1, T2, TS


# ------------------------------------------------------------------ oczy (taśma na jedną czaszkę)
OC_W, OC_H, OC_AX, OC_AY = 180, 210, 90, 140   # płótno oczu (px ekranu) i zaczep = środek czaszki


def eyes_frames(K, which):
    """Klatki oczu lewej czaszki (prawa = flip_h). which: 'in' / 'loop'."""
    sx = -1
    cents = K["skull_eyes"][0]
    socks = K["skull_sockets"][0]
    scx, scy = sx * 338, 2
    sock = union(*socks)

    def crop(Lf):
        x0 = int((CX + scx - OC_AX) * SS)
        y0 = int((CY + scy - OC_AY) * SS)
        c = Lf[y0:y0 + OC_H * SS, x0:x0 + OC_W * SS]
        return down(c, SS)

    rs = np.random.RandomState(12)
    sparks = [(rs.rand(), rs.uniform(-1, 1), rs.uniform(0.6, 1.0)) for _ in range(5)]

    def flame_layer(hts, ph, glow=1.0, star=0.0, sp=True, sock_lvl=1.0):
        Lf = blank()
        # żar w oczodołach
        yy, xx = np.mgrid[0:HH, 0:HW].astype(np.float32)
        for (ex, ey), s, ht in zip(cents, socks, hts):
            px, py = P(ex, ey)
            r = np.sqrt((xx - px) ** 2 + (yy - py) ** 2) / (6.0 * SS * 3.7 / 3.7 * 3.0)
            core = np.clip(1 - r, 0, 1) ** 1.4 * s * sock_lvl
            col = ramp(["3a1416", "ac1717", "d6453c", "ffd0c0"])(core)
            over(Lf, np.concatenate([col * (s * sock_lvl)[..., None] * 0.95, (s * sock_lvl * 0.95)[..., None]], -1))
        if star:
            for (ex, ey) in cents:
                px, py = P(ex, ey)
                st = np.zeros((HH, HW), np.float32)
                ln = 34 * star
                for a in (0, 90, 45, 135):
                    ra = math.radians(a)
                    k = 1.0 if a % 90 == 0 else 0.55
                    st = np.maximum(st, m_stroke([(ex - math.cos(ra) * ln * k, ey - math.sin(ra) * ln * k, 0.4),
                                                  (ex, ey, 2.6 * star), (ex + math.cos(ra) * ln * k, ey + math.sin(ra) * ln * k, 0.4)]))
                add(Lf, solid(blur(st, 0.7 * SS), HOT, 1.0))
                add(Lf, solid(blur(st, 5 * SS), EMBER, 0.9 * star))
        fl = np.zeros((HH, HW), np.float32)
        mid = np.zeros_like(fl)
        core = np.zeros_like(fl)
        for j, ((ex, ey), ht) in enumerate(zip(cents, hts)):
            if ht <= 0.5:
                continue
            sgn = -1 if j == 0 else 1
            for lay, sc_ in ((0, 1.0), (1, 0.68), (2, 0.38)):
                pts = []
                n = 18
                for i in range(n + 1):
                    t = i / n
                    wob = math.sin(2 * math.pi * (ph * 2 + t * 0.9 + (0.31 if sgn > 0 else 0))) * (0.4 + 4.5 * t)
                    xc = ex + sgn * 6 * t + wob
                    yc = ey + 4 - t * ht * sc_ ** 0.5 - (0 if lay == 0 else 1)
                    hw = (8.5 * sc_) * (1 - t) ** 0.75 * (0.75 + 0.25 * math.sin(math.pi * min(1, t * 3)))
                    pts.append((xc, yc, max(0.35, hw)))
                m = m_stroke(pts)
                [fl, mid, core][lay][:] = np.maximum([fl, mid, core][lay], m)
        if fl.max() > 0:
            add(Lf, solid(blur(fl, 6 * SS), BLOOD, 0.55 * glow))
            over(Lf, solid(blur(fl, 0.8 * SS), hx("8c181b"), 0.92))
            over(Lf, solid(blur(mid, 0.8 * SS), EMBER, 0.95))
            over(Lf, solid(blur(core, 0.9 * SS), hx("ffd8c8"), 0.95))
        if sp:
            for j, (ex, ey) in enumerate(cents):
                for q, (o, dxs, sz) in enumerate(sparks):
                    t = (ph * 2 + o + j * 0.37) % 1.0
                    if t > 0.85:
                        continue
                    x = ex + (j * 2 - 1) * (4 + 10 * t) + dxs * 6 * t + 3 * math.sin(6.28 * (t + q * 0.3))
                    y = ey - 14 - 62 * t
                    m = m_ellipse(x, y, 1.6 * sz * (1 - t * 0.5))
                    add(Lf, solid(m, ramp(["fff0e8", "d6453c", "6e1719"])(np.array([t]))[0], 1.0 - t))
        return Lf

    if which == "loop":
        fr = []
        N = 24
        for k in range(N):
            ph = k / N
            hts = (34 + 7 * math.sin(2 * math.pi * 3 * ph) + 4 * math.sin(2 * math.pi * (5 * ph + 0.2)),
                   34 + 7 * math.sin(2 * math.pi * (3 * ph + 0.45)) + 4 * math.sin(2 * math.pi * (4 * ph + 0.7)))
            fr.append(crop(flame_layer(hts, ph)))
        return fr
    fr = [crop(flame_layer((0, 0), 0, sp=False, sock_lvl=0.0))]
    fr.append(crop(flame_layer((0, 0), 0, star=0.35, sp=False, sock_lvl=0.4)))
    fr.append(crop(flame_layer((10, 10), 0.02, star=1.0, sp=False, sock_lvl=1.0)))   # hit: błysk-gwiazda
    seq = [(66, 0.7), (78, 0.45), (70, 0.25), (58, 0.1), (50, 0), (44, 0), (40, 0), (38, 0), (36, 0), (35, 0)]
    for j, (ht, st) in enumerate(seq):
        fr.append(crop(flame_layer((ht, ht - 3), (j + 1) / 24.0, glow=1.3, star=st, sp=j > 3)))
    return fr


# ------------------------------------------------------------------ taśmy pomocnicze
def to_ds(L, f):
    return down(L, SS * f) if f != 1 or SS != 1 else L


def rune_glow_frames(K, N=20):
    """Żar run + oddech pola (ds 2): fala światła biegnie od korony w dół po obu stronach ramy."""
    occ = K["occ"]
    fr = []
    field = K["field"] * (1 - occ)
    yy, xx = np.mgrid[0:HH, 0:HW].astype(np.float32)
    rr = np.sqrt(((xx / SS - CX) / 260) ** 2 + ((yy / SS - CY + 20) / 150) ** 2)
    breath_m = field * np.clip(1 - rr, 0, 1) ** 1.5
    for k in range(N):
        ph = k / N
        L = blank()
        b = 0.5 - 0.5 * math.cos(2 * math.pi * ph)
        add(L, solid(breath_m, BLOOD, 0.06 + 0.12 * b))
        core = np.zeros((HH, HW), np.float32)
        for r in K["runes"]:
            pos = (ph * 1.5) % 1.5 - 0.2
            it = 0.22 + 0.78 * math.exp(-((r["a"] - pos) / 0.12) ** 2)
            if it > 0.05:
                np.maximum(core, r["m"] * it, out=core)
        core *= (1 - occ)
        halo = np.clip(blur(core, 4 * SS) * 2.2, 0, 1) * (1 - 0.8 * occ)
        add(L, solid(halo, BLOOD, 0.85))
        col = ramp(["6e1719", "ac1717", "d6453c", "ffc8b8"])(core)
        over(L, np.concatenate([col * core[..., None], core[..., None]], -1))
        fr.append(down(L, SS * 2))
    return fr


def blood_frames(K, N=20):
    """Krople odrywają się z końców zacieków (ds 1): pęcznienie, oderwanie, spadek; każdy zaciek z inną fazą."""
    drips = K["drips"]
    fr = []
    offs = [0, 7, 13, 4, 10, 16, 2, 9]
    active = [0, 1, 3, 4, 6]
    for k in range(N):
        L = blank()
        m_all = np.zeros((HH, HW), np.float32)
        for i in active:
            x, yb, r = drips[i]
            t = ((k + offs[i]) % N) / N
            if t < 0.5:                       # pęcznienie
                s = t / 0.5
                m_all = np.maximum(m_all, m_ellipse(x, yb + 1.5 + 2.5 * s, r * (0.6 + 0.45 * s), r * (0.7 + 0.75 * s)))
            elif t < 0.85:                    # spadek
                u = (t - 0.5) / 0.35
                y = yb + 8 + 140 * u * u
                st = 1 + 2.2 * u
                m_all = np.maximum(m_all, m_stroke([(x, y - r * st * 1.2, 0.6), (x, y, r * 0.95)]))
            else:                             # nowa kropla – drobna
                s = (t - 0.85) / 0.15
                m_all = np.maximum(m_all, m_ellipse(x, yb + 1.0, r * 0.55 * s + 0.3, r * 0.6 * s + 0.3))
        ink(L, m_all, 1.2, SCABD)
        over(L, glossy_blood(m_all, 2.4, 1.0))
        fr.append(down(L, SS))
    return fr


WAVE_DS = 4


def wave_frames(N=12):
    """Fala uderzenia (ds 4 – miękkie światło, filtr liniowy; płótno 1600×1000 px ekranu): pierścień i pył + rozbłysk."""
    q = WAVE_DS
    w, h = FW // q, FH // q
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = (xx - w / 2) * q, (yy - h / 2) * q          # px ekranu od środka
    rs = np.random.RandomState(8)
    dust = [(rs.uniform(0, 2 * math.pi), rs.uniform(0.75, 1.15), rs.uniform(0.6, 1.4)) for _ in range(70)]
    fr = []
    for k in range(N):
        u = k / (N - 1)
        e = 1 - (1 - u) ** 2.2
        rx = 300 + 520 * e
        ry = rx * 0.6
        rn = np.sqrt((dx / rx) ** 2 + (dy / ry) ** 2)
        th = (0.10 - 0.06 * u)
        band = np.exp(-((rn - 1) / th) ** 2)
        inner = np.clip(1 - rn, 0, 1) * np.exp(-((rn - 0.85) / 0.25) ** 2)
        a = (1 - u) ** 1.3
        L = np.zeros((h, w, 4), np.float32)
        add(L, solid(band, ramp(["ac1717", "d6453c", "ffd0c0"])(np.array([1 - u]))[0], 0.75 * a))
        add(L, solid(inner, BLOOD, 0.35 * a))
        if k < 4:
            fl = np.exp(-(np.sqrt((dx / 420) ** 2 + (dy / 260) ** 2)) ** 2 * 2.2)
            add(L, solid(fl, ramp(["ac1717", "ffd0c0"])(np.array([1 - k / 3]))[0], [0.85, 0.6, 0.35, 0.15][k]))
        for ang, sp, sz in dust:
            rad = (0.85 + 0.75 * e * sp)
            x = w / 2 + math.cos(ang) * 300 * rad / q
            y = h / 2 + math.sin(ang) * 300 * rad * 0.6 / q + 60 * u * u / q
            if not (0 <= x < w and 0 <= y < h):
                continue
            m = np.exp(-(((xx - x) ** 2 + (yy - y) ** 2) / (2.4 * sz / q) ** 2))
            add(L, solid(m, FLESHD if sz < 1 else BONES, 0.7 * a))
        fr.append(L)
    fr[-1][:] = 0
    return fr


def scale_into(src_hi, s, f, bright=1.0, rimglow=0.0):
    """Pełny kartusz (2×) w skali s → płótno ds f (środek w środku)."""
    w, h = CW // f, CH // f
    out = np.zeros((h, w, 4), np.float32)
    tw, th = max(1, int(round(CW * s / f))), max(1, int(round(CH * s / f)))
    im = cv2.resize(src_hi, (tw, th), interpolation=cv2.INTER_AREA if s * SS / f < 1 else cv2.INTER_LINEAR)
    im = im.copy()
    im[..., :3] *= bright
    x0, y0 = (w - tw) // 2, (h - th) // 2
    xs, ys = max(0, -x0), max(0, -y0)
    xe, ye = min(tw, w - x0), min(th, h - y0)
    out[y0 + ys:y0 + ye, x0 + xs:x0 + xe] = im[ys:ye, xs:xe]
    if rimglow:
        g = np.clip(blur(out[..., 3], 6 + 10 * s) * 1.4, 0, 1) * (1 - out[..., 3])
        add(out, solid(g, BLOOD, rimglow))
    return out


def in_frames(Lk):
    """Wejście (ds 2, 18 kl.): żarzący się punkt w głębi (0–3), kartusz nadlatuje z głębi (4–13), uderzenie z
    błyskiem (14 = hit), osiadanie (15–17; ostatnia = spoczynek)."""
    f = 2
    w, h = CW // f, CH // f
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    rr = np.sqrt((xx - w / 2) ** 2 + (yy - h / 2) ** 2)
    fr = []
    for k in range(4):
        L = np.zeros((h, w, 4), np.float32)
        r = 2.0 + 2.2 * k
        core = np.exp(-(rr / r) ** 2)
        add(L, solid(np.exp(-(rr / (r * 4)) ** 2), BLOOD, 0.5 + 0.1 * k))
        add(L, solid(core, HOT, 1.0))
        st = np.zeros((h, w), np.float32)
        ln = 10 + 9 * k
        cv2.line(st, (int(w / 2 - ln), h // 2), (int(w / 2 + ln), h // 2), 1.0, 1, cv2.LINE_AA)
        cv2.line(st, (w // 2, int(h / 2 - ln * 0.6)), (w // 2, int(h / 2 + ln * 0.6)), 1.0, 1, cv2.LINE_AA)
        add(L, solid(blur(st, 0.7), EMBER, 0.9))
        fr.append(L)
    zs = np.linspace(9.0, 0.91, 10)
    ss = list(1.0 / zs)
    for i, s in enumerate(ss):
        L = np.zeros((h, w, 4), np.float32)
        for gk, ga in ((2, 0.16), (1, 0.32)):
            if i - gk >= 0:
                g = scale_into(Lk, ss[i - gk], f, bright=0.35)
                g *= ga
                over(L, g)
        br = 0.28 + 0.72 * min(1.0, s) ** 1.6
        over(L, scale_into(Lk, s, f, bright=br, rimglow=0.9 * (1 - min(1, s) * 0.6)))
        if s < 0.6:
            add(L, solid(np.exp(-(rr / (8 + 60 * s)) ** 2), EMBER, 0.5 * (1 - s)))
        fr.append(L)
    # 14: uderzenie – lekkie spłaszczenie (0,97) i biało-czerwony błysk
    L = scale_into(Lk, 0.97, f)
    a = L[..., 3:4]
    L[..., :3] = np.clip(L[..., :3] + a * np.array([0.32, 0.18, 0.15], np.float32), 0, 1)
    add(L, solid(np.clip(blur(L[..., 3], 10) * 1.2, 0, 1) * (1 - L[..., 3]), EMBER, 0.9))
    fr.append(L)
    for s, fl in ((1.02, 0.5), (0.995, 0.18), (1.0, 0.0)):
        L = scale_into(Lk, s, f)
        a = L[..., 3:4]
        L[..., :3] = np.clip(L[..., :3] + a * np.array([0.5, 0.3, 0.28], np.float32) * fl, 0, 1)
        fr.append(L)
    return fr


def out_frames(full_hi, N=15):
    """Wyjście (ds 2, 15 kl. = 0,50 s): błysk (0 = hit), potem kartusz rozsypuje się w żarzący popiół od krawędzi
    do środka i ciemnieje; ostatnia klatka pusta."""
    base = down(full_hi, SS * 2)
    h, w = base.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    rn = np.sqrt(((xx - w / 2) / (w * 0.45)) ** 2 + ((yy - h / 2) / (h * 0.45)) ** 2)
    nz = noise(91, (h, w), ((8, 0.5), (30, 0.3), (90, 0.2))) * 0.5 + 0.5
    key = 0.55 * nz + 0.45 * np.clip(1.15 - rn, 0, 1)
    rs = np.random.RandomState(31)
    A = base[..., 3]
    ys, xs = np.where(A > 0.5)
    pick = rs.choice(len(xs), 900, replace=False)
    parts = [(xs[i], ys[i], key[ys[i], xs[i]], rs.uniform(-1, 1), rs.uniform(0.4, 1.0)) for i in pick]
    fr = []
    L = base.copy()
    L[..., :3] = np.clip(L[..., :3] + L[..., 3:4] * np.array([0.4, 0.25, 0.22], np.float32), 0, 1)
    add(L, solid(np.clip(blur(A, 8) * 1.3, 0, 1) * (1 - A), EMBER, 0.8))
    fr.append(L)
    for k in range(1, N - 1):
        u = k / (N - 2)
        T = -0.05 + 1.12 * u ** 0.9
        alive = np.clip((key - T) / 0.03, 0, 1)
        edge = np.exp(-((key - T) / 0.045) ** 2) * (key > T - 0.02)
        L = base.copy() * alive[..., None]
        dk = 1 - 0.6 * u
        L[..., :3] *= dk
        eg = edge * A
        add(L, solid(eg, ramp(["6e1719", "d6453c", "ffd0c0"])(np.array([1 - u]))[0], 0.95))
        for (px, py, kk, vx, sz) in parts:
            if kk > T or kk < T - 0.45:
                continue
            age = (T - kk) / 0.45
            x = px + vx * 18 * age + (px - w / 2) * 0.12 * age
            y = py - 40 * age - 10 * age * age
            if not (0 <= x < w and 0 <= y < h):
                continue
            al = (1 - age) ** 1.3
            col = ramp(["ffd0c0", "d6453c", "6e1719", "2a1517"])(np.array([age]))[0]
            r = 0.9 * sz
            x0, x1 = int(max(0, x - 3)), int(min(w, x + 4))
            y0, y1 = int(max(0, y - 3)), int(min(h, y + 4))
            gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
            m = np.exp(-(((gx - x) ** 2 + (gy - y) ** 2) / (r * r)))
            sub = L[y0:y1, x0:x1]
            sub[..., :3] = sub[..., :3] * (1 - m[..., None] * al) + col * m[..., None] * al
            sub[..., 3] = sub[..., 3] * (1 - m * al) + m * al
        fr.append(L)
    fr.append(np.zeros_like(base))
    return fr


# ------------------------------------------------------------------ zapis: atlasy przyciętych klatek
META = {}


def pack(frames, pad=1, gap=2, max_w=4096):
    """Klatki RGBA uint8 → atlas półkowy (przycięte do treści + 1 px marginesu, deduplikacja).
    -> (atlas, [(region, margin)]). margin = (x0, y0, W − w, H − h) jak AtlasTexture.margin."""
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
    pos = [None] * len(order)
    x, y, row_h, Wa = 0, 0, 0, 2
    for i in sorted(range(len(order)), key=lambda i: -(boxes[i][3] - boxes[i][1]) if boxes[i] else 0):
        if boxes[i] is None:
            continue
        bw = boxes[i][2] - boxes[i][0]
        bh = boxes[i][3] - boxes[i][1]
        if x + bw > max_w:
            x, y, row_h = 0, y + row_h + gap, 0
        pos[i] = (x, y)
        x += bw + gap
        row_h = max(row_h, bh)
        Wa = max(Wa, x)
    Ha = max(2, y + row_h)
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
    if any(b is None for b in boxes) and atlas[0, 0, 3] != 0:
        # pusty region (0,0,1,1) musi być przezroczysty: przesuń atlas o 1 px w dół
        atlas = np.concatenate([np.zeros((2, Wa, 4), np.uint8), atlas], 0)
        regs = [((r[0], r[1] + 2, r[2], r[3]) if r[2:] != (1, 1) or m[2] != W_ - 1 else r, m) for r, m in regs]
    return atlas, [regs[i] for i in idx]


def tape(key, frames_f, ds, fps, loop, hit, anchor, layer, note, durations=None, lang=None, extra=None):
    frames = [straight(f) for f in frames_f]
    atlas, regs = pack(frames)
    os.makedirs(TAPES, exist_ok=True)
    fn = key + ".png"
    Image.fromarray(atlas, "RGBA").save(os.path.join(TAPES, fn), optimize=True)
    h, w = frames[0].shape[:2]
    META[key] = dict(file="tasmy/" + fn, frame=[w, h], frames=len(frames), fps=fps, loop=loop, hit_frame=hit,
                     durations=durations or [1] * len(frames), anchor=list(anchor), display_scale=ds, layer=layer,
                     regions=[[list(r), list(m)] for r, m in regs], note=note, lang=lang, **(extra or {}))
    return frames


def static(key, f, ds, anchor, layer, note, lang=None):
    os.makedirs(TAPES, exist_ok=True)
    fn = key + ".png"
    im = straight(f)
    Image.fromarray(im, "RGBA").save(os.path.join(TAPES, fn), optimize=True)
    META[key] = dict(file="tasmy/" + fn, frame=[im.shape[1], im.shape[0]], frames=1, static=True,
                     anchor=list(anchor), display_scale=ds, layer=layer, note=note, lang=lang)
    return im


# ------------------------------------------------------------------ oś czasu (klatki 30 fps od startu komunikatu)
TL = dict(dim=(0, 8), wave=14, hit=14, kartusz=18, eyes=15, zar=18, krew=18, napis=18, out=15)


def letter_starts(n):
    """Start żaru kolejnych liter (klatki taśmy napis_in): co 1,5 kl. dla PL (15 liter), co 2 dla EN (10)."""
    step = 22.0 / max(1, n - 1)
    return [int(round(1 + i * step)) for i in range(n)]


HEAT = [1.0, 1.0, 0.82, 0.62, 0.44, 0.28, 0.15, 0.06, 0.0]


def napis_in_frames(T1, T2):
    Ts = [T1, T2]
    n1, n2 = len(T1.letters), len(T2.letters)
    st = letter_starts(n1 + n2)
    last = st[-1]
    N = last + len(HEAT) + 1
    fr = []
    for k in range(N):
        out = np.zeros((HH, HW, 4), np.float32)
        flare = 0.0
        if k >= last:
            flare = [0.55, 0.35, 0.2, 0.1, 0.04, 0, 0, 0, 0, 0, 0][min(10, k - last)]
        for ti, T in enumerate(Ts):
            off = 0 if ti == 0 else n1
            vis, heat = [], []
            for i in range(len(T.letters)):
                s = st[off + i]
                a = k - s
                vis.append(0.0 if a < 0 else (0.55 if a == 0 else 1.0))
                heat.append(0.0 if a < 0 else HEAT[min(a, len(HEAT) - 1)])
            lay = title_layer(T, vis, heat, flare=flare * 0.6)
            if lay is not None:
                over(out, lay)
        # iskry przy każdej nowej literze
        for li in range(n1 + n2):
            a = k - st[li]
            if 0 <= a < 6:
                T = Ts[0] if li < n1 else Ts[1]
                m = T.letters[li if li < n1 else li - n1]
                ys, xs = np.where(m > 0.5)
                cx_, cy_ = (xs.mean() + T.ox) / SS - CX, (ys.mean() + T.oy) / SS - CY
                rs = np.random.RandomState(100 + li)
                for q in range(7):
                    an = rs.uniform(0, 2 * math.pi)
                    v = rs.uniform(10, 26)
                    x = cx_ + math.cos(an) * v * (a + 1) * 0.55
                    y = cy_ + math.sin(an) * v * (a + 1) * 0.45 + 2.5 * a * a
                    add(out, solid(m_ellipse(x, y, 1.6 * (1 - a / 7)), ramp(["fff0e8", "d6453c", "6e1719"])(np.array([a / 6]))[0], 1 - a / 7))
        fr.append(down(out, SS))
    hits = [s for s in st]
    return fr, hits


def napis_rest(T1, T2, glint=None):
    out = np.zeros((HH, HW, 4), np.float32)
    for T in (T1, T2):
        over(out, title_layer(T, [1] * len(T.letters), [0] * len(T.letters), glint=glint))
    return out


def build(lang_list=("pl", "en"), preview=True):
    print("kartusz…")
    K = build_kartusz()
    Lk = K["L"]
    anchor1 = (CX, CY)
    anchor2 = (CX // 2, CY // 2)
    static("kartusz", down(Lk, SS), 1, anchor1, "kartusz",
           "kartusz w spoczynku bez napisów, oczy czaszek zgaszone (nad nim taśmy: żar, krew, oczy, napis, podtytuł)")
    print("wejście…")
    fin = in_frames(Lk)
    tape("in", fin, 2, 30, False, 14, anchor2, "kartusz",
         "wejście: żarzący się punkt w głębi (0–3), kartusz nadlatuje z głębi (4–13), kl. 14 = uderzenie z błyskiem "
         "(hit), osiadanie 15–17; ostatnia klatka = spoczynek (potem obraz `kartusz` w pełnej rozdzielczości)")
    print("fala…")
    tape("fala", wave_frames(), WAVE_DS, 30, False, 0, (FW // (2 * WAVE_DS), FH // (2 * WAVE_DS)), "fala",
         "fala uderzenia pod kartuszem: rozbłysk i eliptyczny pierścień światła z pyłem (start = hit wejścia)")
    print("oczy…")
    ei = eyes_frames(K, "in")
    el = eyes_frames(K, "loop")
    tape("oczy_in", ei, 1, 30, False, 2, (OC_AX, OC_AY), "oczy",
         "zapłon oczu jednej czaszki (lewej; prawa = flip_h): iskra (1), błysk-gwiazda (2 = hit), płomienie "
         "wystrzelają i opadają do wysokości pętli; ostatnia ≈ klatka 0 pętli")
    tape("oczy_loop", el, 1, 12, True, None, (OC_AX, OC_AY), "oczy",
         "płomienie w oczodołach, iskry unoszą się (24 kl. @ 12 fps = 2,0 s); prawa czaszka: flip_h, start od kl. 12")
    print("żar run…")
    tape("zar_loop", rune_glow_frames(K), 2, 10, True, None, anchor2, "zar",
         "żar run: fala światła biegnie od korony w dół po obu stronach ramy, pole tarczy „oddycha” czerwienią "
         "(20 kl. @ 10 fps = 2,0 s); klatka 0 = najciemniej")
    print("krew…")
    tape("krew_loop", blood_frames(K), 1, 10, True, None, anchor1, "krew",
         "krople pęcznieją na końcach zacieków, odrywają się i spadają (20 kl. @ 10 fps = 2,0 s)")
    rest_by_lang = {}
    for lang in lang_list:
        print("napisy", lang)
        T1, T2, TS = make_texts(lang, K["ribbon_top"])
        nf, hits = napis_in_frames(T1, T2)
        tape("napis_in_" + lang, nf, 1, 30, False, hits[-1], anchor1, "napis",
             "napis wypala się litera po literze (każda: rozżarzona → stygnie do laki krwi, iskry), przy ostatniej "
             "rozbłysk całości (hit); ostatnia = spoczynek", lang=lang, extra={"hit_frames": hits})
        rest = napis_rest(T1, T2)
        loop = [down(rest, SS)]
        for g in np.linspace(-0.05, 1.05, 10):
            loop.append(down(napis_rest(T1, T2, glint=g), SS))
        tape("napis_loop_" + lang, loop, 1, 10, True, None, anchor1, "napis",
             "spoczynek (kl. 0 trwa 10 tików = 1,0 s), potem połysk przebiega ukośnie po literach (kl. 1–10); 2,0 s",
             durations=[10] + [1] * 10, lang=lang)
        sin_ = []
        for k in range(8):
            sin_.append(down(sub_layer(TS, reveal=(k + 1) / 8, edge_heat=1.0 if k < 7 else 0.0)
                             if k < 7 else sub_layer(TS), SS))
        tape("podtytul_in_" + lang, sin_, 1, 30, False, None, anchor1, "podtytul",
             "podtytuł wypala się na wstędze od lewej (gorąca krawędź); ostatnia = spoczynek", lang=lang)
        pl_ = []
        for k in range(16):
            p = 0.5 - 0.5 * math.cos(2 * math.pi * k / 16)
            pl_.append(down(sub_layer(TS, pulse=p) if p > 0.01 else sub_layer(TS), SS))
        tape("podtytul_loop_" + lang, pl_, 1, 8, True, 8, anchor1, "podtytul",
             "puls podtytułu: atrament rozjaśnia się do krwi z poświatą (szczyt kl. 8) i gaśnie (16 kl. @ 8 fps = 2,0 s); "
             "klatka 0 = spokojny, czytelny", lang=lang)
        # pełny obraz spoczynku (ogranicz ruch) i źródło wyjścia
        full = Lk.copy()
        zr = rune_glow_frames(K, N=20)[5]
        zr_hi = cv2.resize(zr, (HW, HH), interpolation=cv2.INTER_LINEAR)
        add(full, zr_hi * np.array([1, 1, 1, 0], np.float32))
        full[..., 3] = np.maximum(full[..., 3], np.clip(zr_hi[..., 3], 0, 1))
        eye = el[0]
        for side in (-1, 1):
            e = eye if side < 0 else eye[:, ::-1]
            e_hi = cv2.resize(e, (OC_W * SS, OC_H * SS), interpolation=cv2.INTER_LINEAR)
            x0 = int((CX + side * 338 - OC_AX) * SS) if side < 0 else int((CX + 338 - (OC_W - OC_AX)) * SS)
            y0 = int((CY + 2 - OC_AY) * SS)
            sub = full[y0:y0 + OC_H * SS, x0:x0 + OC_W * SS]
            over(sub, e_hi)
        over(full, napis_rest(T1, T2))
        over(full, sub_layer(TS))
        rest_by_lang[lang] = full
        static("static_" + lang, down(full, SS), 1, anchor1, "static",
               "„Ogranicz ruch”: całość w spoczynku (oczy płoną, napis, podtytuł) – jeden obraz, przenikanie 0,2 s",
               lang=lang)
        tape("out_" + lang, out_frames(full), 2, 30, False, 0, anchor2, "out",
             "wyjście: błysk (0 = hit), kartusz rozsypuje się w żarzący popiół od krawędzi do środka i ciemnieje; "
             "ostatnia pusta. Na czas wyjścia silnik chowa wszystkie inne warstwy", lang=lang)
    META["_contract"] = dict(canvas=[CW, CH], anchor_screen=list(SCREEN), field_right_design=1401,
                             eyes_offset=[[-338, 2], [338, 2]], timeline=TL, wave_canvas=[FW, FH],
                             eyes_canvas=[OC_W, OC_H], eyes_anchor=[OC_AX, OC_AY])
    with open(os.path.join(OUT, "tasmy_v4.json"), "w", encoding="utf-8") as fh:
        json.dump(META, fh, ensure_ascii=False, indent=1)
    print("zapisano", len(META) - 1, "taśm/obrazów")


# ------------------------------------------------------------------ podgląd (symulacja silnika wg kontraktu)
def load_frames(key):
    m = META[key]
    atlas = np.asarray(Image.open(os.path.join(OUT, m["file"])).convert("RGBA"))
    w, h = m["frame"]
    out = []
    if m.get("static"):
        return [atlas]
    for (rx, ry, rw, rh), (mx, my, mw, mh) in m["regions"]:
        f = np.zeros((h, w, 4), np.uint8)
        if rw > 1 or rh > 1 or atlas[ry, rx, 3]:
            f[my:my + rh, mx:mx + rw] = atlas[ry:ry + rh, rx:rx + rw]
        out.append(f)
    return out


class Sim:
    def __init__(self, lang):
        self.lang = lang
        self.F = {}
        for k in META:
            if k.startswith("_"):
                continue
            if META[k].get("lang") not in (None, lang):
                continue
            self.F[k] = load_frames(k)

    def idx(self, key, t_frames, loop=False):
        m = META[key]
        d = m["durations"]
        ticks = t_frames / 30.0 * m["fps"]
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
        if flip:
            f = f[:, ::-1]
        ds = m["display_scale"]
        ax, ay = m["anchor"]
        if flip:
            ax = f.shape[1] - ax
        im = Image.fromarray(f, "RGBA")
        if ds != 1:
            im = im.resize((f.shape[1] * ds, f.shape[0] * ds), Image.BILINEAR)
        if alpha < 1:
            a = np.asarray(im).copy()
            a[..., 3] = (a[..., 3] * alpha).astype(np.uint8)
            im = Image.fromarray(a, "RGBA")
        x, y = int(round(at[0] - ax * ds)), int(round(at[1] - ay * ds))
        tmp = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        tmp.paste(im, (x, y))
        canvas.alpha_composite(tmp)

    def frame(self, bg, f, out_f=None):
        """f – klatka (30 fps) od startu komunikatu; out_f – klatka od startu wyjścia."""
        c = bg.copy()
        lang = self.lang
        dim = 90 / 255 * min(1.0, f / 8.0)
        if out_f is not None:
            dim *= 1 - min(1.0, max(0.0, (out_f - 5) / 10.0))
        ov = Image.new("RGBA", c.size, (0, 0, 0, 0))
        ImageDraw.Draw(ov).rectangle([0, 0, 1400, 1080], fill=(13, 12, 15, int(dim * 255)))
        c.alpha_composite(ov)
        sx, sy = 0, 0
        hit = TL["hit"]
        if out_f is None and 0 <= f - hit < 5:
            sx, sy = [(0, 6), (-4, -3), (3, 2), (-1, -1), (0, 0)][int(f - hit)]
        at = (SCREEN[0] + sx, SCREEN[1] + sy)
        if out_f is not None:
            i = int(out_f)
            if i < META["out_" + lang]["frames"]:
                self.blit(c, "out_" + lang, i, at)
            return c
        if f >= TL["wave"] and f - TL["wave"] < META["fala"]["frames"]:
            self.blit(c, "fala", int(f - TL["wave"]), at)
        if f < TL["kartusz"]:
            self.blit(c, "in", self.idx("in", f), at)
        else:
            self.blit(c, "kartusz", 0, at)
            self.blit(c, "zar_loop", self.idx("zar_loop", f - TL["zar"], True), at)
            self.blit(c, "krew_loop", self.idx("krew_loop", f - TL["krew"], True), at)
        if f >= TL["eyes"]:
            le = self.length_f("oczy_in")
            for side, ph in ((-1, 0), (1, 12)):
                ex = (at[0] + side * 338, at[1] + 2)
                t = f - TL["eyes"]
                if t < le:
                    self.blit(c, "oczy_in", self.idx("oczy_in", t), ex, flip=side > 0)
                else:
                    self.blit(c, "oczy_loop", (self.idx("oczy_loop", t - le, True) + ph) % 24, ex, flip=side > 0)
        if f >= TL["napis"]:
            t = f - TL["napis"]
            ln = self.length_f("napis_in_" + lang)
            if t < ln:
                self.blit(c, "napis_in_" + lang, self.idx("napis_in_" + lang, t), at)
            else:
                self.blit(c, "napis_loop_" + lang, self.idx("napis_loop_" + lang, t - ln, True), at)
        ps = sub_start(lang)
        if f >= ps:
            t = f - ps
            ln = self.length_f("podtytul_in_" + lang)
            if t < ln:
                self.blit(c, "podtytul_in_" + lang, self.idx("podtytul_in_" + lang, t), at)
            else:
                self.blit(c, "podtytul_loop_" + lang, self.idx("podtytul_loop_" + lang, t - ln, True), at)
        return c


def sub_start(lang):
    return TL["napis"] + META["napis_in_" + lang]["hit_frame"] + 4


def ready_f(lang):
    return sub_start(lang)


def preview(sheet=None, gif=None):
    bgp = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/bonus_3bebny.png"
    bg = Image.open(bgp).convert("RGBA") if os.path.exists(bgp) else Image.new("RGBA", (1920, 1080), (30, 28, 34, 255))
    rows = []
    for lang in ("pl", "en"):
        S = Sim(lang)
        hold = 120
        total = ready_f(lang) + hold
        frames = [S.frame(bg, f) for f in range(total)]
        frames += [S.frame(bg, total, out_f=o) for o in range(18)]
        vdir = os.path.join(OUT, "_klatki_" + lang)
        os.makedirs(vdir, exist_ok=True)
        for i, fr in enumerate(frames):
            fr.convert("RGB").save(os.path.join(vdir, "%04d.png" % i))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "30", "-i", os.path.join(vdir, "%04d.png"),
                        "-pix_fmt", "yuv420p", "-crf", "18", os.path.join(OUT, "preview_%s.mp4" % lang)], check=True)
        if gif and lang == "pl":
            crop = (150, 120, 1250, 820)
            gf = [fr.crop(crop).resize((660, 420), Image.LANCZOS).convert("RGB") for fr in frames[:ready_f(lang) + 40]]
            gf[0].save(gif, save_all=True, append_images=gf[1:], duration=33, loop=0, optimize=False)
        keys = [(0, "0 punkt w głębi"), (8, "8 nadlot"), (12, "12 nadlot"), (14, "14 uderzenie"),
                (17, "17 oczy"), (26, "26 litery"), (TL["napis"] + META["napis_in_" + lang]["hit_frame"], "kulminacja"),
                (ready_f(lang) + 4, "podtytuł"), (ready_f(lang) + 40, "pętla"), (None, "wyjście 6")]
        row = []
        for f, lab in keys:
            im = S.frame(bg, total, out_f=6) if f is None else S.frame(bg, f)
            im = im.crop((100, 100, 1300, 840)).resize((600, 370), Image.LANCZOS)
            d = ImageDraw.Draw(im)
            d.rectangle([0, 0, 600, 22], fill=(13, 12, 15, 220))
            d.text((6, 4), "%s  %s" % (lang.upper(), lab), fill=(243, 216, 216, 255))
            row.append(im)
        rows.append(row)
        rows.append([S.frame(bg, ready_f(lang) + 60).crop((200, 160, 1200, 780))])
    if sheet:
        cols = 5
        tiles = []
        for r in rows:
            if len(r) == 1:
                tiles.append(("big", r[0]))
            else:
                tiles.append(("row", r))
        Wt = 600 * cols
        Ht = 0
        for kind, r in tiles:
            Ht += (370 * 2) if kind == "row" else 1240
        sh = Image.new("RGB", (Wt, Ht), (8, 8, 10))
        y = 0
        for kind, r in tiles:
            if kind == "row":
                for i, im in enumerate(r):
                    sh.paste(im.convert("RGB"), ((i % cols) * 600, y + (i // cols) * 370))
                y += 740
            else:
                big = r.resize((2000, 1240), Image.LANCZOS)
                sh.paste(big.convert("RGB"), ((Wt - 2000) // 2, y))
                y += 1240
        sh.save(sheet)
        print("arkusz:", sheet)


def main():
    build()
    if "--no-preview" not in sys.argv:
        sheet = next((sys.argv[i + 1] for i, a in enumerate(sys.argv) if a == "--sheet"), os.path.join(OUT, "sheet_v4.png"))
        gif = next((sys.argv[i + 1] for i, a in enumerate(sys.argv) if a == "--gif"), os.path.join(OUT, "wejscie_pl.gif"))
        preview(sheet, gif)


if __name__ == "__main__":
    main()
