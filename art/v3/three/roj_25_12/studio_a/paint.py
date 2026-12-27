#!/usr/bin/env python3
"""Plansza studia (27.12.2026): ciemne, rozmyte tło i pieczątka CAMBODGAN STUDIOS. Malowane w Pythonie.
Tło: kolory biura z menu (`menu_office`) rozmyte do samych plam światła i pomalowane pociągnięciami pędzla.
Pieczątka: ten sam odcisk co UNDEVIL INC. (`art/v3/gen_undevil_stamp.py`: krój, ramka, linie, faktura, tusz).
Użycie: paint.py <katalog_wyjściowy> [bg] [stamp]"""
import sys, os, math
from pathlib import Path
import numpy as np, cv2
from scipy.ndimage import gaussian_filter as gf

ROOT = Path(__file__).resolve().parents[5]
sys.path.insert(0, str(ROOT / "art/v3"))
import gen_undevil_stamp as undevil

W, H = 1920, 1080
OUT = sys.argv[1]
WHAT = sys.argv[2:] or ["bg", "stamp"]


def noise(h, w, cell, seed, oct=4):
    r = np.random.default_rng(seed); out = np.zeros((h, w), np.float32); a = 1; s = 0
    for _ in range(oct):
        gh, gw = max(2, int(h / cell) + 2), max(2, int(w / cell) + 2)
        out += a * cv2.resize(r.random((gh, gw), np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
        s += a; a *= .55; cell = max(1.5, cell / 2)
    return np.clip(out / s, 0, 1)


# ---------------------------------------------------------------- pędzle
def brushes():
    bs = []
    for s in range(10):
        h, w = 48, 128
        streak = cv2.resize(np.random.default_rng(s).random((h // 2, 5), np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u = (xx / w - .5) * 2; v = (yy / h - .5) * 2
        body = np.clip((1 - np.abs(v) ** 3 - np.abs(u) ** 5) * 2.4, 0, 1)
        dry = np.clip(1.35 - (u + 1) * .42 + (streak - .5) * .9, 0, 1)
        bs.append(np.pad(body * dry * (.72 + .28 * streak), 4))
    return bs


def paint(ref, layers, seed=1, detail=None):
    """malowanie pociągnięciami: kolor z podmalówki, kierunek wzdłuż krawędzi"""
    r = np.random.default_rng(seed); bs = brushes(); h, w = ref.shape[:2]
    cv = gf(ref, (26, 26, 0)).copy()
    for L, asp, step, alpha, jit, only in layers:
        src = gf(ref, (L * .07, L * .07, 0)); g = src.mean(2)
        gx = gf(cv2.Sobel(g, cv2.CV_32F, 1, 0), L * .2); gy = gf(cv2.Sobel(g, cv2.CV_32F, 0, 1), L * .2)
        flow = noise(h, w, 260, seed + 7, 2)
        pts = [(x, y) for y in range(0, h, step) for x in range(0, w, step)]; r.shuffle(pts)
        for x, y in pts:
            x = int(np.clip(x + r.integers(-step, step + 1), 0, w - 1)); y = int(np.clip(y + r.integers(-step, step + 1), 0, h - 1))
            m = math.hypot(gx[y, x], gy[y, x])
            if only and detail[y, x] < only and r.random() > .06: continue
            a = math.atan2(gy[y, x], gx[y, x]) + math.pi / 2 if m > .0025 else (flow[y, x] - .5) * 5 + .4
            a += r.normal(0, .16); ln = L * r.uniform(.7, 1.25); wd = ln * asp * r.uniform(.8, 1.2)
            b = bs[r.integers(len(bs))]; bh, bw = b.shape; R = int(ln * .62) + 2
            c, s = math.cos(a), math.sin(a)
            M = np.array([[c * bw / ln, s * bw / ln, 0], [-s * bh / wd, c * bh / wd, 0]], np.float32)
            M[:, 2] = np.array([bw / 2, bh / 2]) - M[:, :2] @ np.array([R, R])
            st = cv2.warpAffine(b, M, (2 * R, 2 * R), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
            x0, y0, x1, y1 = max(0, x - R), max(0, y - R), min(w, x + R), min(h, y + R)
            st = st[y0 - y + R:y1 - y + R, x0 - x + R:x1 - x + R, None] * alpha
            k = src[y, x] * (1 + r.normal(0, jit)) + r.normal(0, jit * .035, 3)
            cv[y0:y1, x0:x1] += (k.astype(np.float32) - cv[y0:y1, x0:x1]) * st
    return np.clip(cv, 0, 1)


# ---------------------------------------------------------------- tło
def background():
    src = cv2.imread(str(ROOT / "assets/sprites/v3/menu/menu-office.png"))[:, :, ::-1].astype(np.float32) / 255
    img = gf(src, (85, 85, 0), mode="nearest")
    img = .55 * img + .45 * gf(src, (190, 190, 0), mode="nearest")
    img = .5 * (img + img[:, ::-1])  # poświata równo po obu stronach pieczątki
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    img *= (.72 + .56 * noise(H, W, 420, 1, 3))[..., None]  # nierówna mgła
    img *= np.clip(1.12 - (((xx - 960) / 1200) ** 2 + ((yy - 540) / 780) ** 2) * .8, .25, 1)[..., None]
    out = paint(np.clip(img, 0, 1), [(210, .42, 52, .5, .12, 0), (120, .34, 34, .5, .12, 0)], 3)
    out = gf(out, (3, 3, 0)) * .85 + img * .15
    out += (np.random.default_rng(5).random((H, W, 1), np.float32) - .5) / 255  # bez pasów w ciemnym przejściu
    save("studio_a_bg.png", out)


# ---------------------------------------------------------------- pieczątka
SW, SH = 1100, 440
INK = (.76, .075, .08)  # tusz UNDEVIL INC. rozjaśniony tylko tyle, żeby był czytelny na ciemnym tle


def sign(w, h, box):
    """układ znaku UNDEVIL INC.: duży napis, pod nim podwójna linia i małe słowo na jej końcu"""
    x0, y0, x1, y1 = box; bw, bh = x1 - x0, y1 - y0; font = "BlackOpsOne-Regular.ttf"
    m = undevil._text("CAMBODGAN", font, (x0, y0, x1, y0 + bh * .69), w, h, 14)
    m = np.maximum(m, undevil._text("STUDIOS", font, (x1 - bw * .30, y0 + bh * .765, x1, y1), w, h, 40))
    for a, b in ((.80, .875), (.915, .94)):
        ya, yb, xb = y0 + bh * a, y0 + bh * b, x1 - bw * .325
        m = np.maximum(m, undevil._poly([(x0, ya), (xb, ya), (xb, yb), (x0, yb)], w, h))
    return m


def stamp():
    undevil.sign_mask = sign  # reszta odcisku (ramka, brzegi, ubytki) bez zmian
    rgb, a = undevil.imprint(SW, SH, (8, 8, SW - 8, SH - 8), True, 41, INK)
    rgb, a = gf(rgb, (.8, .8, 0)), gf(a, .8)  # miękko jak malowane plansze
    save("studio_a_stamp.png", np.dstack([np.clip(rgb, 0, 1), a]))


def save(name, a):
    a = np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
    code = cv2.COLOR_RGBA2BGRA if a.shape[2] == 4 else cv2.COLOR_RGB2BGR
    cv2.imwrite(os.path.join(OUT, name), cv2.cvtColor(a, code), [cv2.IMWRITE_PNG_COMPRESSION, 9])


if "bg" in WHAT: background()
if "stamp" in WHAT: stamp()
