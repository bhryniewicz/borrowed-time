#!/usr/bin/env python3
"""Pokaz wygranej „Krew” wielkiego bębna – płaska malowana plansza i prosta animacja 2D (24.12.2026, ROBOCZE).

Autor: tło jak ilustracje ekranów (Alembik, raport), a na nim krew po prostu wlewa się do naczynia – bez 3D i wybuchów.
Dwa warianty naczynia: `sloj` (słój firmowy pod kranem – w grze) i `misa` (misa ofiarna pod rzygaczem – propozycja).
Malowane w 1040×720, w grze ×1,5 = 1560×1080 px, środek na środku pola gry.

  python3 art/v3/gen_prize_blood.py --kadr=DIR            # nieruchome kadry końcowe obu wariantów
  python3 art/v3/gen_prize_blood.py --klatki=DIR [--co=6] # podgląd animacji
  python3 art/v3/gen_prize_blood.py [--manifest]          # plansza, światło, taśma → assets/anim/reels_drum_prize/
Warstwy w grze (ReelBonusPrize._draw_paint): plansza `krew_plansza` (naczynie puste) → taśma `krew_wlew` (tylko okno
z naczyniem i strugą; alfa premultiplied) → światło krwi `krew_blask` (samo światło, rośnie z poziomem)."""
import json
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from multiprocessing import get_context
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
_src = HERE / "three/transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(_src)}
exec(compile(_src.read_text().rsplit("\nmain()", 1)[0], str(_src), "exec"), _ns)  # pędzle wspólne z przejściami
P = SimpleNamespace(**_ns)
OUT = ROOT / "assets/anim/reels_drum_prize"
W, H, K, FPS = 1040, 720, 1.5, 30
START, FULL = 0.14, 0.30        # krew rusza z pyska / kranu, dotyka dna
T = {"hit": 0.95, "slow": 1.6, "out": 2.35, "end": 2.567}   # s; out − hit ≥ 1,38 – gra nie rozciąga taśmy
GAME = "misa"                  # wariant w grze
WINS = {"sloj": (372, 96, 312, 496), "misa": (330, 204, 380, 372)}    # okno taśmy na planszy: x, y, szer., wys.
WIN = WINS[GAME]
CX = 520                       # oś naczynia
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
C = lambda *v: np.array(v, np.float32)
INK, NIGHT = C(17, 14, 22), C(31, 26, 38)
DEEP, BLOOD, WET, RIM = C(38, 9, 17), C(78, 14, 23), C(110, 20, 28), C(150, 36, 38)


def lay(im, a, col):
    """Nakłada płaską barwę (stałą albo pole H×W×3) przez maskę 0…1."""
    return im * (1 - a[..., None]) + col * a[..., None]


def poly(pts, soft=0.8, rag=1.3, seed=0):
    """Sylwetka z ostrych punktów: miękki, nierówny brzeg jak pociągnięcie pędzla."""
    m = np.zeros((H * 2, W * 2), np.uint8)
    for p in (pts if isinstance(pts[0][0], (tuple, list)) else [pts]):
        cv2.fillPoly(m, [np.round(np.array(p, np.float32) * 2 * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    return edge(cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, soft, rag, seed)


def edge(m, soft=0.8, rag=1.3, seed=0):
    n = lambda c, s: P.noise(H, W, c, seed * 7 + s)
    ax, ay = (n(9, 1) * 0.5 + n(4, 2) * 0.55) * rag, (n(9, 3) * 0.5 + n(4, 4) * 0.55) * rag
    return P.blur(cv2.remap(m, xx + ax, yy + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE), soft)


def line(pts, w, **k):
    m = np.zeros((H * 2, W * 2), np.uint8)
    cv2.polylines(m, [np.round(np.array(pts, np.float32) * 32).astype(np.int32)], False, 255, max(1, round(w * 2)), cv2.LINE_AA, 4)
    return edge(cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, **k)


def ell(cx, cy, rx, ry, **k):
    return poly([(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(0, 6.283, 60)], **k)


def halo(cx, cy, rx, ry, p=1.0):
    return np.exp(-(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)) ** p


# --- otoczenie ----------------------------------------------------------------------------------------------------------
# tło: ilustracja, x jej osi, przyciemnienie
ROOMS = {"sloj": ("clock_collar", 516, 0.9), "misa": ("blood_jar", 520, 0.95)}


def hall(var):
    """Sala z ilustracji gry (tła Maszyn) – ta sama ręka co reszta ekranów; naczynie staje na jej osi."""
    name, sx, dark = ROOMS[var]
    src = cv2.cvtColor(cv2.imread(str(ROOT / f"assets/sprites/v3/machine_backdrops/machine_backdrop_{name}.png")), cv2.COLOR_BGR2RGB).astype(np.float32)
    im = cv2.remap(P.blur(src, 0.6), sx + (xx - CX) * K, yy * K, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    side = np.clip((np.abs(xx - CX) - 300) / 260, 0, 1)
    return im * (dark * (1 - 0.45 * side ** 1.5) * (1 - 0.35 * np.clip((yy - 540) / 180, 0, 1)))[..., None]


# --- naczynia -----------------------------------------------------------------------------------------------------------

JAR = [(-58, 300), (-58, 330), (-74, 342), (-100, 358), (-112, 384), (-114, 430), (-113, 520), (-108, 548), (-92, 559)]   # lewa ściana (od osi)
JAR_IN = [(-49, 306), (-49, 334), (-66, 348), (-92, 364), (-103, 388), (-105, 430), (-104, 518), (-99, 541), (-84, 550)]


def mirror(p):
    return [(CX + x, y) for x, y in p] + [(CX - x, y) for x, y in reversed(p)]


def half_w(y, prof):
    return np.interp(y, [q[1] for q in prof], [-q[0] for q in prof])


def label():
    """Etykieta firmy: stary papier i stempel Undevil Inc. (ten sam znak co w grze)."""
    w, h = 124, 86
    x0, y0 = CX - w // 2, 416
    m = poly([(x0, y0 + 2), (x0 + w, y0 - 1), (x0 + w + 1, y0 + h - 10), (x0 + w - 13, y0 + h + 2), (x0 + 3, y0 + h)], soft=0.7, rag=1.0, seed=31)
    paper = C(104, 87, 86) * (0.86 + 0.05 * P.noise(H, W, 22, 32) - 0.22 * ((xx - CX) / (w * 0.62)) ** 2)[..., None]
    st = Image.open(ROOT / "assets/ui/stamp/undevil_stamp.png").convert("RGBA")
    st = st.crop(st.getbbox()).resize((108, 53), Image.LANCZOS)
    a = np.zeros((H, W), np.float32)
    a[y0 + 14:y0 + 67, CX - 54:CX + 54] = np.asarray(st)[..., 3] / 255.0
    paper = lay(paper, np.clip(a * 1.15, 0, 1) * 0.92, C(74, 14, 22))
    return m, paper


def jar_back(im):
    """Puste szkło: ciemniejsze wnętrze, przez które widać poświatę, i cień na blacie."""
    im = lay(im, ell(CX, 562, 146, 13, soft=5, seed=20) * 0.75, INK)
    im = lay(im, poly(mirror(JAR), soft=0.9, seed=21), im * 0.46 + C(20, 12, 18))
    return im


def jar_front(im):
    """Szkło przed krwią: krawędzie, dwa szerokie bliki od lewej, kołnierz, etykieta."""
    out, inn = poly(mirror(JAR), soft=0.8, seed=21), poly(mirror(JAR_IN), soft=0.8, seed=21)
    wall = np.clip(out - inn, 0, 1)
    lit = 0.55 + 0.75 * np.clip((CX - xx) / 114, -0.6, 1)
    im = lay(im, wall * 0.9, C(58, 47, 64) * lit[..., None] + C(20, 5, 7))
    im = lay(im, line([(CX - 92, 382), (CX - 95, 430), (CX - 93, 508)], 8, soft=1.6, seed=22) * 0.42, C(120, 102, 116))
    im = lay(im, line([(CX - 78, 366), (CX - 60, 354)], 6, soft=1.4, seed=23) * 0.4, C(120, 102, 116))
    im = lay(im, line([(CX + 94, 400), (CX + 95, 500)], 4, soft=1.6, seed=24) * 0.25, C(140, 60, 66))
    im = lay(im, poly([(CX - 68, 292), (CX + 68, 292), (CX + 70, 306), (CX + 62, 312), (CX - 62, 312), (CX - 70, 306)], soft=0.8, seed=25) * 0.92, C(52, 42, 56) * (1.05 - 0.35 * (xx - CX) / 70)[..., None])
    im = lay(im, line([(CX - 64, 294), (CX + 30, 294)], 2.4, soft=0.8, seed=26) * 0.5, C(112, 95, 108))
    m, p = label()
    return lay(im, m, p)


def tap(im):
    """Miedziany kran na rurze ze sklepienia; wylot nad szyją słoja."""
    d, l = NIGHT * 0.62 + C(7, 2, 3), C(70, 50, 58)
    parts = [[(CX - 21, -10), (CX + 21, -10), (CX + 21, 100), (CX - 21, 100)], [(CX - 32, 62), (CX + 32, 62), (CX + 32, 78), (CX - 32, 78)],
        [(CX - 36, 98), (CX + 36, 98), (CX + 40, 112), (CX + 34, 140), (CX - 34, 140), (CX - 40, 112)], [(CX - 24, 138), (CX + 24, 138), (CX + 17, 168), (CX + 20, 176), (CX - 20, 176), (CX - 17, 168)],
        [(CX + 34, 112), (CX + 74, 114), (CX + 74, 128), (CX + 34, 130)]]
    im = lay(im, poly(parts, soft=0.8, rag=1.0, seed=40), d)
    wheel = np.clip(ell(CX + 82, 121, 11, 34, seed=41) - ell(CX + 82, 121, 4.5, 25, seed=41), 0, 1)
    im = lay(im, wheel, d * 1.1)
    im = lay(im, line([(CX + 82, 92), (CX + 82, 150)], 4, seed=41), d * 1.1)
    for a, b, w in (((CX - 14, 0), (CX - 14, 60), 6), ((CX - 25, 104), (CX - 27, 132), 6), ((CX - 24, 66), (CX + 4, 66), 3), ((CX - 12, 144), (CX - 9, 166), 4), ((CX + 78, 98), (CX + 76, 120), 3)):
        im = lay(im, line([a, b], w, soft=1.3, seed=42) * 0.6, l)
    return im


BOWL = [(-169, 372), (-168, 384), (-158, 390), (-146, 420), (-112, 450), (-58, 472), (-34, 484), (-28, 500), (-34, 512), (-58, 526), (-82, 540), (-88, 562)]
BOWL_Y, BOWL_R = 372, (156, 26)


def bowl_back(im):
    im = lay(im, ell(CX, 563, 130, 12, soft=6, seed=50) * 0.8, INK)
    im = lay(im, ell(CX, BOWL_Y, 170, 33, soft=0.9, seed=51), C(56, 45, 60) * (1.0 - 0.25 * (xx - CX) / 170)[..., None])
    return lay(im, ell(CX, BOWL_Y + 1, BOWL_R[0], BOWL_R[1], soft=0.9, seed=51), INK * 0.9)


def bowl_front(im):
    """Kamienna misa: płaska sylwetka, jeden pas światła z lewej, czaszki-guzy na brzuścu."""
    m = poly(mirror(BOWL), soft=0.8, rag=1.6, seed=52) * np.clip(1 - ell(CX, BOWL_Y, 169, 32, soft=0.8, seed=51), 0, 1)
    tone = 0.52 + 0.36 * np.clip((CX - 40 - xx) / 120, 0, 1) - 0.25 * np.clip((yy - 400) / 150, 0, 1) + 0.05 * P.noise(H, W, 24, 53)
    im = lay(im, m, C(66, 53, 70) * tone[..., None])
    shift = lambda d: np.clip(m - cv2.warpAffine(m, np.float32([[1, 0, d], [0, 1, 0]]), (W, H)), 0, 1)
    im = lay(im, P.blur(np.clip(shift(-4) * 0.7 + shift(4), 0, 1), 1.2) * np.clip((yy - 380) / 40, 0, 1) * 0.34, C(104, 40, 50))      # żar zza misy na jej brzegach
    im = lay(im, line([(CX - 60, 519), (CX + 60, 519)], 5, seed=54) * 0.5 * m, INK)
    im = lay(im, line([(CX - 142, 424), (CX - 64, 449), (CX + 64, 449), (CX + 142, 424)], 5, soft=1.2, seed=55) * 0.45 * m, INK)
    for i in range(-6, 7):      # kuty pas z wyrytymi klinami – zamiast rysunku tylko płaskie cienie
        x = CX + 150 * np.sin(i * 0.225)
        y = 402 + 16 * np.cos(i * 0.225)
        w = 9 * np.cos(i * 0.225)
        im = lay(im, poly([(x - w, y - 7), (x + w, y - 7), (x + w * 0.2 - i * 0.6, y + 13)], soft=0.9, rag=0.9, seed=70 + i) * 0.6 * m, INK * 1.1)
    im = lay(im, line([(CX - 160, 389), (CX - 90, 404), (CX - 20, 408)], 3.5, soft=1.2, seed=58) * 0.45 * m, C(98, 80, 98))
    im = lay(im, poly([(CX + 96, 392), (CX + 116, 386), (CX + 108, 402)], soft=0.9, seed=59) * 0.7, INK)       # wyszczerbiony brzeg
    fog = np.clip((yy - 505) / 70, 0, 1) * halo(CX, 575, 260, 90)
    im = im * (1 - 0.55 * fog[..., None]) + C(52, 32, 48) * (0.55 * fog * (1 + 0.12 * P.noise(H, W, 50, 98)))[..., None]     # mgła u stóp
    return im


def idol(im):
    """Rogaty idol jest już na ilustracji – dostaje tylko otwarty pysk, z którego cieknie."""
    im = lay(im, poly([(CX - 27, 214), (CX - 12, 219), (CX + 12, 219), (CX + 27, 214), (CX + 24, 230), (CX + 13, 243), (CX - 13, 243), (CX - 24, 230)], soft=2.0, rag=1.4, seed=60) * 0.9, INK * 0.95)
    for x in (-17, 17):     # dwa kły, ledwo jaśniejsze od kamienia
        im = lay(im, poly([(CX + x - 4, 215), (CX + x + 4, 216), (CX + x * 0.95, 226)], soft=1.4, rag=0.6, seed=64) * 0.6, C(56, 42, 54))
    for q in (-1, 1):       # oczy tlą się
        im = lay(im, ell(CX + q * 22, 148, 8, 4.5, soft=2.2, rag=0.8, seed=62) * 0.7, C(100, 26, 34))
    return im


# --- krew ---------------------------------------------------------------------------------------------------------------

clamp = lambda v, a=0.0, b=1.0: max(a, min(b, v))
seg = lambda t, a, b: clamp((t - a) / (b - a))
smooth = lambda u: u * u * (3 - 2 * u)


def pour(t):
    """Struga: początek i koniec strugi w drodze od wylotu (0…1 spadania), grubość 0…1; po `hit` kran się zamyka."""
    head, tail = seg(t, START, FULL) ** 1.6, seg(t, T["hit"] - 0.10, T["hit"] + 0.06) ** 1.6
    return head, tail, 1.0 - 0.45 * smooth(seg(t, T["hit"] - 0.28, T["hit"] - 0.02))


DROPS = [T["hit"] + d for d in (0.16, 0.42, 0.86)]          # krople z kranu po zamknięciu (chwila oderwania)
FALL = 0.20


def ripple(t, land):
    """Falowanie powierzchni (px): od strugi drobne, od kropli jedna rozchodząca się fala."""
    d = np.abs(xx[0] - CX)
    on = seg(t, FULL, FULL + 0.13) * (1 - seg(t, T["hit"], T["hit"] + 0.5))
    w = (np.sin(d * 0.16 - t * 26) * np.exp(-d / 60) * 3.0 + np.sin(xx[0] * 0.05 + t * 9) * 1.3) * on
    for s in DROPS:
        a = t - s - land
        if 0 < a < 0.7:
            w = w + np.sin(d * 0.2 - a * 24) * np.exp(-((d - a * 190) / 34) ** 2) * 2.6 * (1 - a / 0.7)
    return w


def stream(im, t, y0, y1, w0, surf):
    """Struga jako płaska wstęga: ciemny brzeg, środek, jaśniejsze smugi jadące w dół."""
    head, tail, th = pour(t)
    top, bot = y0 + (y1 - y0) * tail, y0 + (y1 - y0) * head
    if bot - top < 3:
        return im
    u = np.clip((yy - y0) / (y1 - y0), 0, 1)
    ph = yy * 0.045 - t * 30
    mid = CX + 1.6 * np.sin(yy * 0.021 - t * 9) * u
    half = w0 * th * (1 - 0.34 * np.sqrt(u)) * (1 + 0.09 * np.sin(ph) + 0.05 * np.sin(ph * 2.3 + 1))
    ends = (np.clip((bot - yy) / 70, 0.25, 1) * (yy < bot) if head < 1 else 1 + 0.55 * np.clip((yy - y1 + 9) / 9, 0, 1) ** 2) * (np.clip((yy - top) / 26, 0, 1) ** 0.5 if tail > 0 else (yy >= y0))
    half = half * ends * (0.22 + 0.78 * smooth(seg(t, START + 0.04, FULL + 0.16)))      # najpierw cienka nitka (nie jęzor), potem struga
    m = np.clip(half - np.abs(xx - mid) + 0.5, 0, 1) * (yy < bot) * (yy >= top)
    im = lay(im, m, DEEP * 1.05)
    im = lay(im, np.clip(half * 0.74 - np.abs(xx - mid + half * 0.10) + 0.5, 0, 1) * m, BLOOD * (1 + 0.16 * np.sin(ph * 0.8 + xx * 0.3))[..., None])
    st = np.clip(half * 0.20 - np.abs(xx - mid + half * 0.36) + 0.5, 0, 1) * np.clip(0.55 + 0.6 * np.sin(ph * 0.55 + 2), 0, 1) * m
    im = lay(im, st * 0.85, WET * 1.2)
    return lay(im, m * np.clip(1 - (yy - y0) / 20, 0, 1) * 0.85, INK * 0.95)       # wychodzi z cienia wylotu


def drip(im, t, y0, land_y):
    for s in DROPS:
        a = t - s
        if -0.16 < a <= 0:       # kropla nabrzmiewa u wylotu
            im = lay(im, ell(CX, y0 + 3 + 8 * (1 + a / 0.16), 5, 5 + 5 * (1 + a / 0.16), soft=0.7, rag=0.2, seed=70), BLOOD)
        elif 0 < a < FALL:
            y = y0 + 12 + (land_y - y0 - 12) * (a / FALL) ** 2
            im = lay(im, poly([(CX, y - 17), (CX + 5, y - 2), (CX + 4, y + 5), (CX, y + 8), (CX - 4, y + 5), (CX - 5, y - 2)], soft=0.7, rag=0.2, seed=71), WET)
    return im


def splash(im, t, y, n, reach, clip=None):
    """Kilka kropel odbija się od powierzchni i wraca; po kropli z kranu – mała korona."""
    r = np.random.default_rng(5)
    m = np.zeros((H, W), np.float32)
    seeds = [(FULL + 0.02 + (T["hit"] - FULL) * i / n, r.uniform(-1, 1), r.uniform(0.6, 1), r.uniform(1.6, 3.4)) for i in range(n)]
    seeds += [(s + FALL, q, 0.55, 2.2) for s in DROPS for q in (-0.5, -0.15, 0.4)]
    for at, q, up, s in seeds:
        a = t - at
        if not 0 < a < 0.34:
            continue
        x, h = CX + q * reach * a / 0.34, up * 58 * 4 * (a / 0.34) * (1 - a / 0.34)
        m = np.maximum(m, ell(x, y - h, s * 1.15, s * 1.6, soft=0.6, rag=0.2, seed=72))
    return lay(im, m if clip is None else m * clip, WET)


def body_tone(level_y, bot, w):
    """Krew w masie: jaśniejszy pas pod powierzchnią i z lewej, ciemny dół – trzy płaskie plamy."""
    v = 0.92 - 0.75 * np.clip((yy - level_y) / max(20, bot - level_y), 0, 1) - 0.32 * np.clip((xx - CX) / w, -0.5, 1) + 0.10 * P.noise(H, W, 34, 73) + 0.05 * P.noise(H, W, 11, 74)
    v = np.clip(v, 0, 1)[..., None]
    return np.where(v < 0.45, DEEP + (BLOOD - DEEP) * (v / 0.45), BLOOD + (WET - BLOOD) * ((v - 0.45) / 0.55))


def fill_jar(im, t):
    u = seg(t, FULL, T["hit"])
    lv = 552 - (552 - 336) * (0.55 * u + 0.45 * smooth(u)) if u > 0 else 560
    y0 = 172
    im = stream(im, t, y0, min(lv + 6, 550), 15, lv)
    if u > 0:
        surf = lv + ripple(t, FALL)
        inn = poly(mirror(JAR_IN), soft=0.7, seed=21)
        im = lay(im, inn * np.clip(yy - surf + 0.5, 0, 1), body_tone(lv, 552, 110))
        hw = float(half_w(lv, JAR_IN))
        top = np.clip(1 - np.abs((yy - surf[None, :] - 1) / (4.5 * np.sqrt(np.clip(1 - ((xx - CX) / hw) ** 2, 0, 1)) + 0.01)) ** 2, 0, 1) * (np.abs(xx - CX) < hw)
        im = lay(im, np.clip(top * 1.6, 0, 1) * inn, RIM * 0.86)
        im = splash(im, t, lv, 9, min(hw * 0.8, 60), inn)
        for i in range(7):      # pęcherzyki przy ścianie
            b = (t * 0.55 + i * 0.37) % 1.0
            by, bx = 545 - (545 - lv) * b, CX + (-80 + 27 * i) * float(half_w(545 - (545 - lv) * b, JAR_IN)) / 105
            if by > lv + 10:
                im = lay(im, ell(bx, by, 2.4, 2.4, soft=0.7, rag=0.1, seed=75) * 0.55, RIM * 0.8)
    im = drip(im, t, y0, lv)
    return im


def trickles(im, t, runs):
    """Przelało się: zacieki po ścianie naczynia (przed szkłem)."""
    for x, y, l, w, d in runs:
        g = smooth(seg(t, T["hit"] - 0.05 + d, T["hit"] + 0.75 + d)) * l
        if g < 3:
            continue
        xs = np.array([x(yv) if callable(x) else x for yv in (y, y + g * 0.33, y + g * 0.66, y + g)])
        ys = np.array([y, y + g * 0.33, y + g * 0.66, y + g])
        m = np.maximum(line(list(zip(xs, ys)), w, soft=0.7, rag=0.8, seed=76), ell(xs[-1], ys[-1], w * 0.85, w * 1.25, soft=0.7, rag=0.3, seed=76))
        im = lay(im, m * 0.95, BLOOD * 1.05)
        im = lay(im, ell(xs[-1] - w * 0.2, ys[-1] - 1, w * 0.3, w * 0.5, soft=0.6, rag=0.1, seed=77) * 0.7, RIM)
    return im


jar_edge = lambda q, inset=0: (lambda y: CX + q * (float(half_w(y, JAR)) - inset))
JAR_RUNS = [(jar_edge(1, 9), 312, 176, 5.5, 0.0), (jar_edge(-1, 18), 312, 96, 4.5, 0.16), (jar_edge(1, 30), 314, 78, 4.0, 0.3)]
BOWL_RUNS = [(lambda y: CX - 121 + (y - 400) * 0.30, 397, 62, 6, 0.0), (lambda y: CX + 58 + 0 * y, 402, 58, 5, 0.12), (lambda y: CX + 132 - (y - 400) * 0.3, 394, 44, 5, 0.25)]


def fill_bowl(im, t):
    u = seg(t, FULL, T["hit"])
    y = BOWL_Y + 15 - 13 * smooth(u)
    im = stream(im, t, 236, y, 15, y)
    if u > 0:
        k = 0.34 + 0.66 * u ** 0.6
        rx, ry = BOWL_R[0] * k, BOWL_R[1] * k
        s = ell(CX, y, rx, ry, soft=0.8, rag=1.0, seed=78) * ell(CX, BOWL_Y + 1, BOWL_R[0], BOWL_R[1], soft=0.8, seed=51)
        d = np.hypot((xx - CX) / rx, (yy - y) / ry)
        v = np.clip(0.55 - 0.3 * (yy - y) / ry - 0.25 * (xx - CX) / rx + 0.12 * P.noise(H, W, 26, 79), 0, 1)[..., None]
        im = lay(im, s, DEEP * 1.25 + (WET - DEEP * 1.25) * v)
        w = np.sin(d * 16 - t * 20) * np.exp(-d * 1.8) * (1 - seg(t, T["hit"] + 0.1, T["hit"] + 0.9)) 
        for q in DROPS:
            a = t - q - FALL
            if 0 < a < 0.7:
                w = w + np.exp(-((d - a * 1.5) / 0.09) ** 2) * 1.1 * (1 - a / 0.7)
        im = lay(im, np.clip(w * 1.5 - 0.5, 0, 1) * s * 0.7, RIM * 0.9)
        im = lay(im, np.clip(1 - np.abs(d - 0.95) / 0.05, 0, 1) * s * 0.6, RIM * 0.85)
        im = splash(im, t, y, 15, 84)
        im = stream(im, t, 236, y + 1, 15, y)
    return drip(im, t, 236, y)


# --- pędzel i składanie -------------------------------------------------------------------------------------------------

def brush(im, r=3, smear=4, flat=0.4):
    """Wspólny pędzel: plamy, smuga wzdłuż krawędzi, płaskie światło; bez pikseli i połysku."""
    im = P.kuwahara(im.astype(np.float32), r, 5.0)
    u, v = P.flow(P.blur(im.mean(2), 1.4), 5)
    im = P.smear(im, u, v, smear, 1.0)
    h, w = im.shape[:2]
    lum = P.blur(im.mean(2), 0.7)
    f = P.blur(P.masses(lum, P.noise(h, w, 40, 81) * 0.10), 1.0)
    return im * np.clip((lum * (1 - flat) + f * flat + 0.6) / (lum + 0.6), 0.6, 1.5)[..., None]


VAR = {"sloj": (jar_back, tap, fill_jar, jar_front, JAR_RUNS), "misa": (bowl_back, idol, fill_bowl, bowl_front, BOWL_RUNS)}
_room = {}


def room(var):
    """Sala z ilustracji, na niej źródło i tył naczynia."""
    if var not in _room:
        back, spout, *_ = VAR[var]
        _room[var] = back(spout(hall(var)))
    return _room[var]


def picture(var, t):
    _, _, fill, front, runs = VAR[var]
    im = trickles(front(fill(room(var).copy(), t)), t, runs)
    x, y, w, h = win_of(var)
    p = 24
    x0, y0, x1, y1 = max(0, x - p), max(0, y - p), min(W, x + w + p), min(H, y + h + p)
    full = im.copy()
    full[y0:y1, x0:x1] = brush(im[y0:y1, x0:x1], 2, 3, 0.35)
    return np.clip(full, 0, 255)


def win_of(var):
    return WINS[var]


def blask(var):
    """Światło krwi na sali: czerwona poświata za naczyniem i na blacie (samo światło, alfa 0)."""
    n = 1 + 0.18 * P.noise(H, W, 70, 90)
    g = halo(CX, 440, 230, 190) * 0.8 + halo(CX, 564, 330, 34) * 0.7 + halo(CX, 330, 420, 260) * 0.25
    return np.clip(C(50, 9, 12) * (g * n)[..., None], 0, 255)


def glow(t):
    """Moc światła krwi 0…1 (tak samo liczy gra): rośnie z poziomem, spokojny błysk w kulminacji."""
    return 0.55 * smooth(seg(t, FULL, T["hit"])) + (0.45 * np.exp(-(t - T["hit"]) * 2.6) if t >= T["hit"] else 0.0)


def edges():
    n = P.noise(H, W, 60, 95) * 10 + P.noise(H, W, 14, 96) * 4
    e = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy + 60, H + 59 - yy))
    v = np.clip((e + n) / 60, 0, 1)
    return (v * v * (3 - 2 * v))[..., None]


def job(a):
    var, i = a
    cv2.setNumThreads(1)
    return i, picture(var, i / FPS).astype(np.float32)


def shown(var, i, im):
    return np.clip(im + blask(var) * glow(i / FPS), 0, 255).astype(np.uint8)


def frames(var, ids):
    with ProcessPoolExecutor(2, mp_context=get_context("spawn")) as ex:       # mało pamięci na maszynie – nie zwiększać bez potrzeby
        return dict(ex.map(job, [(var, i) for i in ids]))


def imp(path):
    p = ROOT / (path + ".import")
    if not p.exists():
        p.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
            f'source_file="res://{path}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\n'
            "mipmaps/generate=false\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\ndetect_3d/compress_to=0\n")


def entry(s, e, before):
    body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
    at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
    if at:
        return s[:at.start()] + body + s[at.end():]
    a = re.search(r'    \{\n      "id": "%s"' % before, s).start()
    return s[:a] + body + ",\n" + s[a:]


def main():
    opt = dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[1:])
    if "kadr" in opt:
        for var in VAR:
            i = round((T["hit"] + 0.5) * FPS)
            Image.fromarray(shown(var, i, picture(var, i / FPS))).save(os.path.join(opt["kadr"], f"kadr_{var}.png"))
        return
    n, var = round(T["end"] * FPS), GAME
    if "klatki" in opt:
        for i, im in frames(var, range(int(opt.get("od") or 0), int(opt.get("do") or n), int(opt.get("co") or 6))).items():
            Image.fromarray(shown(var, i, im)).save(os.path.join(opt["klatki"], f"{i:03d}.png"))
        return
    base = brush_base(var)
    ed = edges()
    path = lambda k: f"assets/anim/reels_drum_prize/{k}.webp"
    rgba = np.concatenate([base * ed, ed * 255], 2)
    Image.fromarray(np.clip(rgba + 0.5, 0, 255).astype(np.uint8)).save(ROOT / path("krew_plansza"), quality=94, alpha_quality=95, method=5, exact=True)
    g = cv2.resize(blask(var) * ed, (W // 2, H // 2), interpolation=cv2.INTER_AREA)
    Image.fromarray(np.dstack([np.clip(g + 0.5, 0, 255), np.zeros(g.shape[:2])]).astype(np.uint8)).save(ROOT / path("krew_blask"), quality=94, exact=True, method=5)
    x, y, w, h = WIN
    f = frames(var, range(n))
    cols = 10
    sheet = np.zeros((h * -(-n // cols), w * cols, 4), np.uint8)
    wy, wx = np.mgrid[0:h, 0:w]
    rim = np.clip(np.minimum(np.minimum(wx, w - 1 - wx), np.minimum(wy, h - 1 - wy)) / 10, 0, 1)
    for i, im in f.items():
        d = P.blur(np.clip((np.abs(im - base).max(2) - 1.5) / 4, 0, 1), 2.0)
        a = (np.clip(cv2.dilate(d, np.ones((7, 7))) * 1.5, 0, 1)[y:y + h, x:x + w] * rim)[..., None]
        c = np.concatenate([im[y:y + h, x:x + w] * a, a * 255], 2)
        r0, c0 = i // cols * h, i % cols * w
        sheet[r0:r0 + h, c0:c0 + w] = np.clip(c + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(sheet).save(ROOT / path("krew_wlew"), lossless=True, method=4, exact=True)      # stratny zostawiał kropki wokół kropel
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n', f'[ext_resource type="Texture2D" path="res://{path("krew_wlew")}" id="1"]\n']
    s += [f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\nregion = Rect2({i % cols * w}, {i // cols * h}, {w}, {h})\nfilter_clip = true\n' for i in range(n)]
    s.append("[resource]\nanimations = [{\n\"frames\": [" + ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}")\n}}' for i in range(n))
        + f'],\n"loop": false,\n"name": &"krew_wlew",\n"speed": {FPS}.0\n}}]\n')
    (OUT / "krew_wlew.tres").write_text("\n".join(s))
    for k in ("krew_plansza", "krew_blask", "krew_wlew"):
        imp(path(k))
    mb = (sheet.shape[0] * sheet.shape[1] + W * H * 1 + W * H // 4) / 1e6
    print(n, "kl.", sheet.shape[1::-1], f"VRAM (BC3) razem {mb:.1f} MB; pliki", [f"{(ROOT / path(k)).stat().st_size / 1e6:.2f}" for k in ("krew_plansza", "krew_blask", "krew_wlew")])
    if "manifest" in opt:
        p = ROOT / "data/assets.json"
        s = p.read_text()
        ev = {k: round(v * FPS) for k, v in T.items() if k != "end"}
        ev["fill"] = round(FULL * FPS)      # odtąd rośnie światło krwi
        ev["still"] = round((T["hit"] + 0.5) * FPS)
        com = {"category": "Animacje", "filter": "linear", "status": "placeholder", "source": "generator art/v3/gen_prize_blood.py"}
        s = entry(s, {"id": "reel_drum_prize_big_blood_paint", "file": path("krew_wlew"), "size": [w, h], "anchor": [W // 2 - x, H // 2 - y],
            "display_scale": K, "frames": n, "fps": FPS, "loop": False, "hit_frame": ev["hit"], "gore": "full", "events": ev, "plate": "reel_drum_prize_plate_blood",
            "glow": "reel_drum_prize_glow_blood", "spriteframes": "assets/anim/reels_drum_prize/krew_wlew.tres", "animations": ["krew_wlew"], "layer": "prize_scene", **com,
            "note": "malowany pokaz wygranej: krew wlewa się do słoja; tylko okno ze strugą i słojem, pod nim plansza `plate`, nad nim światło `glow`; alfa premultiplied"}, "reel_drum_prize_big_blood")
        s = entry(s, {"id": "reel_drum_prize_plate_blood", "file": path("krew_plansza"), "size": [W, H], "anchor": [W // 2, H // 2], "display_scale": K, **com,
            "note": "plansza pokazu Krwi: sala, kran i pusty słój Undevil Inc.; całe pole gry; alfa premultiplied"}, "reel_drum_prize_big_blood")
        s = entry(s, {"id": "reel_drum_prize_glow_blood", "file": path("krew_blask"), "size": [W // 2, H // 2], "anchor": [W // 4, H // 4], "display_scale": K * 2, **com,
            "note": "światło krwi na planszy (alfa 0 – samo światło), rośnie z poziomem w słoju"}, "reel_drum_prize_big_blood")
        json.loads(s)
        p.write_text(s)


def brush_base(var):
    """Plansza bez krwi – dokładnie ten sam pędzel co klatki (chwila 0, przed strugą)."""
    return picture(var, 0.0)


if __name__ == "__main__":
    main()
