#!/usr/bin/env python3
"""Ekran PODSUMOWANIA ŻYCIA (21.12.2026, Grafik) – robocze ilustracje: tło, arkusz papirusu, pieczątka.

ROBOCZE (status `placeholder`) – docelowo grafika autora. Konwencja ilustracji postaci (char_screen_*): ciemny
fiolet, mgła, miękka plama pędzla, jeden akcent czerwieni.
  summary-bg.png       1920×1080 – Piwnica po zgaszeniu świateł: wielka klepsydra we mgle (lewa część), cały piasek
                       przesypany na dół i wylany przez pęknięte szkło, łuki, łańcuchy z hakami, zgasłe żarówki.
                       Prawa część spokojna – leży na niej papirus.
  summary-papyrus.png  1060×930 RGBA – arkusz papirusu: krzyżowe włókna, przebarwienia, postrzępione boki, zwinięty
                       górny i dolny brzeg, miękki cień.
  summary-stamp.png    380×190 RGBA – odbicie pieczątki „UNDEVIL INC.” (starty tusz) – logo robocze.
  summary-papyrus.json – pole treści w px arkusza.

Użycie: python3 art/v3/gen_summary_art.py [bg papyrus stamp]
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/v3/summary"
FONT = ROOT / "assets/fonts/BTSilkscreenPL.ttf"


def vnoise(h: int, w: int, sx: float, sy: float, seed: int) -> np.ndarray:
    """Szum wartości 0..1 o oczku sx × sy px (różne oczka = włókna)."""
    g = np.random.default_rng(seed).random((int(h / sy) + 4, int(w / sx) + 4)).astype(np.float32)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return np.clip(ndimage.map_coordinates(g, [y / sy + 1, x / sx + 1], order=3, mode="nearest"), 0, 1)


def fbm(h: int, w: int, s: float, seed: int, octaves: int = 4) -> np.ndarray:
    v, a, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    for k in range(octaves):
        v += a * vnoise(h, w, max(1.2, s / 2 ** k), max(1.2, s / 2 ** k), seed + 97 * k)
        tot += a
        a *= 0.5
    return v / tot


def blur(m: np.ndarray, s: float) -> np.ndarray:
    return ndimage.gaussian_filter(m, s)


def kuwahara(img: np.ndarray, r: int) -> np.ndarray:
    """Filtr Kuwahary: plamy pędzla z ostrymi granicami (średnia z najspokojniejszej ćwiartki okna)."""
    lum = img.mean(axis=2)
    k = r + 1
    best = np.full(lum.shape, 1e9, np.float32)
    out = np.zeros_like(img)
    for oy in (-(r // 2), r - r // 2):
        for ox in (-(r // 2), r - r // 2):
            m = ndimage.uniform_filter(lum, k)
            v = ndimage.uniform_filter(lum * lum, k) - m * m
            v = np.roll(v, (oy, ox), (0, 1))
            pick = v < best
            best = np.where(pick, v, best)
            for c in range(3):
                q = np.roll(ndimage.uniform_filter(img[..., c], k), (oy, ox), (0, 1))
                out[..., c] = np.where(pick, q, out[..., c])
    return out


# ---------------------------------------------------------------- tło

W, H = 960, 540  # płótno malarskie (px = 2 px ekranu)
CX, TOP, BOT = 236, 178, 478  # klepsydra: oś, górna i dolna płyta


def shape(fn) -> np.ndarray:
    im = Image.new("L", (W * 2, H * 2), 0)
    fn(ImageDraw.Draw(im))
    return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255.0


def poly(pts) -> np.ndarray:
    return shape(lambda d: d.polygon([(x * 2, y * 2) for x, y in pts], fill=255))


def ell(x0, y0, x1, y1) -> np.ndarray:
    return shape(lambda d: d.ellipse((x0 * 2, y0 * 2, x1 * 2, y1 * 2), fill=255))


def line(pts, w) -> np.ndarray:
    return shape(lambda d: d.line([(x * 2, y * 2) for x, y in pts], fill=255, width=int(w * 2), joint="curve"))


def rough(m: np.ndarray, amp: float, seed: int) -> np.ndarray:
    """Brzeg sylwetki podgryziony szumem (jak suchy pędzel)."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    dx = (fbm(H, W, 14, seed) - 0.5) * amp * 2
    dy = (fbm(H, W, 14, seed + 1) - 0.5) * amp * 2
    return ndimage.map_coordinates(m, [y + dy, x + dx], order=1, mode="nearest")


def glass_half(y: np.ndarray, neck: float, end: float) -> np.ndarray:
    """Pół szerokości szkła na wysokości y (szyjka = neck, płyta = end)."""
    t = np.clip(np.abs(y - neck) / abs(end - neck), 0, 1)
    return 5 + 77 * np.sin(np.clip(t * 1.18, 0, 1) * math.pi / 2) ** 1.25 - 10 * np.clip((t - 0.85) / 0.15, 0, 1) ** 2


def paint_bg() -> tuple:
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    g = lambda cx, cy, rx, ry: np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2))
    f1, f2 = fbm(H, W, 150, 1, 5), fbm(H, W, 60, 9, 5)
    # mgła: poświata za klepsydrą, słabszy pas po prawej
    L = 0.13 + 0.62 * g(CX + 10, 290, 190, 190) * (0.62 + 0.6 * f1) + 0.22 * g(760, 330, 330, 170) * (0.4 + f2)
    L += (f2 - 0.5) * 0.12
    def lay(m, v):
        nonlocal L
        L = L * (1 - m) + v * m
    # daleki plan: arkady piwnicy
    for cx, w, top, v in ((60, 74, 150, .15), (430, 92, 130, .16), (590, 104, 110, .13), (770, 120, 96, .11), (930, 120, 110, .10)):
        ribs = np.clip(ell(cx - w / 2 - 12, top - 12, cx + w / 2 + 12, top + w + 12) + poly([(cx - w / 2 - 12, top + w / 2), (cx + w / 2 + 12, top + w / 2), (cx + w / 2 + 12, 440), (cx - w / 2 - 12, 440)]), 0, 1)
        lay(blur(rough(ribs, 5, 20 + cx), 2.2) * 0.45, v + 0.16)
        hole = np.clip(ell(cx - w / 2, top, cx + w / 2, top + w) + poly([(cx - w / 2, top + w / 2), (cx + w / 2, top + w / 2), (cx + w / 2, 440), (cx - w / 2, 440)]), 0, 1)
        lay(blur(rough(hole, 5, 30 + cx), 1.8) * 0.75, v * 0.55 + 0.05 * f2)
    # sklepienie i filary bliskiego planu
    vault = poly([(0, 0), (960, 0), (960, 60), (800, 26), (640, 60), (500, 22), (350, 54), (210, 14), (90, 50), (0, 96)])
    lay(blur(rough(vault, 9, 60), 2.5), 0.05 + 0.08 * f2)
    for x0, x1 in ((-10, 26), (522, 548), (690, 712), (872, 900)):
        lay(blur(rough(poly([(x0, 0), (x1, 0), (x1 + 4, 540), (x0 - 4, 540)]), 7, 70 + x1), 2) * 0.8, 0.07 + 0.07 * f2)
    # łańcuchy z hakami i zgasłe żarówki
    for cx, ln in ((92, 170), (128, 236), (356, 200), (398, 150), (620, 190), (820, 150)):
        for k in range(int(ln / 9)):
            lay(ell(cx - 2.2, k * 9, cx + 2.2, k * 9 + 8) * 0.85, 0.035)
        hook = [(cx, ln), (cx, ln + 10), (cx + 6, ln + 20), (cx + 1, ln + 28), (cx - 7, ln + 24), (cx - 8, ln + 16)]
        lay(line(hook, 3), 0.03)
    for cx, ln in ((180, 88), (300, 112), (468, 96)):
        lay(line([(cx, 0), (cx, ln)], 1.4) * 0.9, 0.03)
        lay(poly([(cx - 4, ln), (cx + 4, ln), (cx + 4, ln + 7), (cx - 4, ln + 7)]), 0.05)
        lay(ell(cx - 7, ln + 5, cx + 7, ln + 21) * 0.85, 0.13)
        lay(blur(ell(cx - 5, ln + 7, cx - 1, ln + 13), 0.8) * 0.8, 0.5)
    # posadzka: ciemny pas, mgła nisko
    floor = np.clip((y - 455) / 40, 0, 1)
    lay(floor * 0.85, 0.09 + 0.16 * f2 * g(CX, 480, 300, 60))
    sand = np.zeros((H, W), np.float32)  # maska piasku (barwa cieplejsza / krwawa)
    glow = np.zeros((H, W), np.float32)
    detail = np.zeros((H, W), np.float32)  # cienkie jasne kreski (szkło, pęknięcia, ziarna) – po filtrze pędzla
    # klepsydra
    neck = (TOP + BOT) / 2 - 4
    hw = np.where(y < neck, glass_half(y, neck, TOP + 16), glass_half(y, neck, BOT - 16))
    inside = np.clip((hw - np.abs(x - CX)) + 0.5, 0, 1) * ((y > TOP + 14) & (y < BOT - 14))
    lay(blur(inside.astype(np.float32), 0.8) * 0.55, 0.20 + 0.3 * f1)
    u = (x - CX) / np.maximum(hw, 1)
    # piasek: górna komora pusta (resztka na ściankach), dolna – kopiec
    heap = np.clip((y - (398 + 0.52 * np.abs(x - CX - 6) + 7 * (f2 - 0.5))) / 2, 0, 1) * inside
    lay(heap, 0.20 + 0.34 * np.clip(0.55 - u * 0.75, 0, 1) + 0.16 * (fbm(H, W, 5, 81, 2) - 0.5))
    sand = np.maximum(sand, heap)
    # wylany piasek przez pęknięcie w prawym dolnym boku
    spill = np.clip((y - (470 + ((x - CX - 74) / 118) ** 2 * 34 + 5 * (f2 - 0.5))) / 2.5, 0, 1) * (np.abs(x - CX - 74) < 128)
    front = spill * np.clip((512 + 8 * f2 - y) / 6, 0, 1)
    # rama: płyty, kolumny (kolumny tylne przed szkłem słabiej)
    for sx in (-1, 1):
        cxp = CX + sx * 88
        col = poly([(cxp - 6, TOP + 10), (cxp + 6, TOP + 10), (cxp + 6, BOT - 8), (cxp - 6, BOT - 8)])
        for ky in (TOP + 28, neck, BOT - 30):
            col = np.maximum(col, ell(cxp - 10, ky - 8, cxp + 10, ky + 8))
        lay(rough(col, 2, 90 + sx), 0.055 + 0.05 * f2)
        detail = np.maximum(detail, np.clip(col - np.roll(col, 2, 1), 0, 1) * 0.34)
    for yy, s in ((TOP, 1), (BOT, -1)):
        pl = np.clip(poly([(CX - 108, yy - 9), (CX + 108, yy - 9), (CX + 108, yy + 9), (CX - 108, yy + 9)]) + poly([(CX - 98, yy + 9 * s), (CX + 98, yy + 9 * s), (CX + 90, yy + 17 * s), (CX - 90, yy + 17 * s)]), 0, 1)
        lay(rough(pl, 2, 95 + yy), 0.06 + 0.06 * f2)
        detail = np.maximum(detail, np.clip(pl - np.roll(pl, 2, 0), 0, 1) * (0.4 if s > 0 else 0.28))
    # szkło: jasne krawędzie, blik, pęknięcia
    rim = np.exp(-((hw - np.abs(x - CX)) / 1.6) ** 2) * ((y > TOP + 14) & (y < BOT - 14))
    detail = np.maximum(detail, rim * np.where(x < CX, 0.62, 0.34))
    bl = np.exp(-(((u + 0.62) / 0.07) ** 2)) * inside * (np.abs(y - neck) > 40) * 0.42
    lay(bl, 0.85)
    for pts in ([(CX + 72, 408), (CX + 54, 392), (CX + 58, 376), (CX + 38, 362)], [(CX + 54, 392), (CX + 36, 398), (CX + 28, 390)],
                [(CX + 72, 408), (CX + 60, 424), (CX + 66, 438)], [(CX + 58, 376), (CX + 70, 366)]):
        detail = np.maximum(detail, line(pts, 1.2) * 0.6)
    breach = poly([(CX + 80, 404), (CX + 66, 410), (CX + 60, 426), (CX + 66, 440), (CX + 82, 446)])
    lay(rough(breach, 2, 99), 0.10)
    lay(front, 0.17 + 0.32 * np.clip(0.6 - (x - CX - 74) / 170, 0, 1) + 0.18 * (fbm(H, W, 5, 83, 2) - 0.5))
    sand = np.maximum(sand, front)
    # ostatnie ziarna u szyjki
    grains = np.random.default_rng(5)
    for _ in range(26):
        gx, gy = CX + grains.normal(0, 2.2), grains.uniform(neck + 4, 396)
        detail = np.maximum(detail, ell(gx - .9, gy - 1.3, gx + .9, gy + 1.3) * 0.5)
    # żar na posadzce (dopalone znicze) – jedyny kolor
    for gx, gy, r in ((78, 470, 9), (404, 474, 11), (430, 486, 7), (612, 452, 7), (120, 500, 7), (930, 470, 9)):
        yy_ = np.clip((gy - y) / (r * 1.9), 0, 1)  # płomień: szeroki dół, zwężony, falujący czubek
        half = r * .55 * (1 - yy_) ** .8 * (1 + .5 * np.sin(yy_ * 7 + gx)) + .3
        core = np.exp(-(((x - gx - np.sin(yy_ * 5 + gx) * r * .22) / half) ** 2)) * np.where(y > gy, np.exp(-((y - gy) / (r * .22)) ** 2), 1 - yy_)
        glow += core * 1.0 + g(gx, gy - r * .4, r * 3.0, r * 2.4) * 0.24
        lay(blur(poly([(gx - r, gy + 2), (gx + r, gy + 2), (gx + r * .6, gy + 9), (gx - r * .6, gy + 9)]), 1), 0.05)
    # mgła na wierzchu (dół) i winieta
    mist = np.clip((y - 430) / 110, 0, 1) * np.clip(f1 * 1.9 - 0.55, 0, 1)
    lay(mist * 0.6, 0.36)
    L *= np.clip(1.08 - 0.62 * ((x - 420) / 640) ** 2 - 0.55 * ((y - 290) / 330) ** 2, 0.18, 1)
    L = np.clip(L, 0, 1)
    ramp = [(0, (9, 8, 11)), (.12, (21, 18, 25)), (.3, (40, 32, 49)), (.5, (66, 51, 78)), (.72, (98, 78, 112)), (1, (150, 128, 158))]
    xs = [r[0] for r in ramp]
    out = np.stack([np.interp(L, xs, [r[1][c] for r in ramp]) for c in range(3)], -1).astype(np.float32)
    warm = np.stack([np.interp(L, xs, v) for v in ((12, 36, 78, 122, 160, 200), (9, 20, 36, 56, 84, 130), (11, 20, 36, 52, 76, 118))], -1)
    out = out * (1 - sand[..., None] * .8) + warm * sand[..., None] * .8
    return np.clip(out, 0, 255), np.clip(glow, 0, 1.25), blur(detail, 0.5)


def build_bg() -> None:
    base, glow, detail = paint_bg()
    a = kuwahara(base, 3)
    # delikatne smugi pędzla (ukośne) + drugi, drobny przebieg po powiększeniu
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((1920, 1080), Image.BICUBIC)
    a = kuwahara(np.asarray(im, np.float32), 4)
    st = ndimage.rotate(vnoise(2400, 2400, 46, 3.2, 7), 24, reshape=False, order=1)[600:1680, 240:2160]
    a = a * (0.94 + 0.12 * st[..., None])
    a = ndimage.gaussian_filter(a, (1.8, 1.8, 0))
    big = lambda m: np.asarray(Image.fromarray(m).resize((1920, 1080), Image.BICUBIC))
    smear = fbm(1080, 1920, 26, 77, 3)  # kreski pędzla: rwą się i bledną
    dm = (big(detail) * np.clip(smear * 2.2 - .45, 0, 1))[..., None]
    a = a * (1 - dm) + np.array([176, 150, 186], np.float32) * dm
    gl = big(glow) * (.78 + .44 * smear)
    a += gl[..., None] * np.array([190, 20, 24], np.float32) + np.clip(gl - .75, 0, 1)[..., None] * np.array([80, 70, 30], np.float32)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "summary-bg.png")


# ---------------------------------------------------------------- papirus

PW, PH = 1060, 930
PX0, PX1, PY0, PY1 = 34, 1026, 40, 884  # osie zwiniętych brzegów i boki arkusza
ROLL = 22  # promień zwiniętego brzegu
CONTENT = [96, 84, 868, 760]  # pole treści (x, y, w, h)


def build_papyrus() -> None:
    y, x = np.mgrid[0:PH, 0:PW].astype(np.float32)
    # włókna: gęste poziome na wierzchu, pionowe prześwitują spod spodu
    fib_h = vnoise(PH, PW, 150, 1.7, 3) * .6 + vnoise(PH, PW, 60, 3.4, 4) * .4
    fib_v = vnoise(PH, PW, 2.0, 170, 5) * .6 + vnoise(PH, PW, 4.2, 80, 6) * .4
    strips = vnoise(PH, PW, 420, 34, 8)  # szerokie pasy łodyg
    blot = fbm(PH, PW, 230, 12, 5)
    v = .66 + (fib_h - .5) * .17 + (fib_v - .5) * .075 + (strips - .5) * .13 + (blot - .5) * .36
    v += .06 * (1 - y / PH) - .03
    def edge(seed: int, amp: float) -> np.ndarray:
        n = vnoise(PH, 8, 8, 60, seed)[:, 0] * .62 + vnoise(PH, 8, 8, 15, seed + 1)[:, 0] * .26 + vnoise(PH, 8, 8, 3, seed + 2)[:, 0] * .12
        return (n - .5)[:, None] * amp
    xl, xr = PX0 + 8 + edge(21, 34), PX1 - 8 + edge(31, 34)
    rng = np.random.default_rng(9)
    for arr, sgn in ((xl, 1), (xr, -1)):  # głębsze naddarcia
        for _ in range(4):
            cy, dep, hh = rng.uniform(110, PH - 120), rng.uniform(8, 26), rng.uniform(7, 20)
            arr += sgn * dep * np.clip(1 - np.abs(np.arange(PH)[:, None] - cy) / hh, 0, 1) ** 1.3
    d = np.minimum(x - xl, xr - x)  # odległość od bocznego brzegu
    body = np.clip(d + .5, 0, 1) * ((y >= PY0) & (y <= PY1))
    # przyciemnienie brzegów: przypalony rąbek i zabrudzenie
    v -= .40 * np.exp(-np.clip(d, 0, None) / 5) + .20 * np.exp(-np.clip(d, 0, None) / 38) * (.6 + .8 * blot)
    # luźne włókna wystające z boków
    fringe = np.clip(vnoise(PH, PW, 60, 1.6, 41) * 1.5 - .95, 0, 1) * np.exp(-np.clip(-d, 0, None) / 6) * (d < 0) * ((y >= PY0) & (y <= PY1))
    body = np.maximum(body, np.clip(fringe * 2.2, 0, .85))
    # zwinięte brzegi: walec z papirusu (jasny grzbiet u góry), cień pod nim na arkuszu
    alpha = body
    for cy, seed, sgn in ((PY0, 51, 1), (PY1, 61, -1)):
        ext = 9 + 5 * vnoise(PH, 8, 8, 5, seed)[:, 0:1]
        t = (y - cy) / ROLL
        inr = np.clip((ROLL - np.abs(y - cy)) + .5, 0, 1) * np.clip(np.minimum(x - (PX0 - ext), (PX1 + ext) - x) + .5, 0, 1)
        shade = .60 + .30 * np.exp(-((t + .42) / .34) ** 2) - .36 * np.clip(t - .15, 0, 1) ** 1.3 - .16 * np.clip(-t - .72, 0, 1) * 3
        rv = shade + (fib_h - .5) * .16 + (np.roll(fib_v, 37, 1) - .5) * .20 + (blot - .5) * .16
        ends = np.minimum(x - (PX0 - ext), (PX1 + ext) - x)
        rv -= .32 * np.exp(-np.clip(ends, 0, None) / 6)
        spir = np.abs(np.sin(np.hypot((y - cy), ends - 9) * .9)) * (ends < 14) * .18  # spirala na końcu rolki
        rv -= spir
        under = (y - cy) * sgn - ROLL  # cień rolki na arkuszu
        sh = (.42 if sgn > 0 else .24) * np.exp(-np.clip(under, 0, None) / (17 if sgn > 0 else 9)) * (under > -2)
        v -= sh * (1 - inr)
        v = v * (1 - inr) + rv * inr
        alpha = np.maximum(alpha, inr)
    # krople krwi przy brzegach (poza polem treści)
    blood = np.zeros((PH, PW), np.float32)
    for cx, cy, n, sp in ((988, 640, 13, 24), (1000, 118, 9, 26)):
        for _ in range(n):
            a, r = rng.uniform(0, 6.28), abs(rng.normal(0, sp))
            rr = rng.uniform(1.2, 6.5) * (1 - min(.7, r / 90))
            blood = np.maximum(blood, np.clip(rr - np.hypot(x - cx - math.cos(a) * r, y - cy - math.sin(a) * r) + .5, 0, 1))
    stops = [(0, (38, 25, 22)), (.2, (84, 58, 44)), (.4, (138, 104, 76)), (.6, (176, 146, 110)), (.78, (203, 177, 139)), (1, (226, 206, 172))]
    v = np.clip(v, 0, 1)
    rgb = np.stack([np.interp(v, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1)
    bl = (blood * .82)[..., None]
    rgb = rgb * (1 - bl) + np.array([104, 20, 22]) * (.7 + .5 * v[..., None]) * bl
    # miękki cień arkusza (w prawo-dół), bez cięcia na brzegu tekstury
    sh = ndimage.shift(alpha, (11, 7), order=1, mode="constant")
    fade = np.clip(np.minimum.reduce([x, PW - 1 - x, y, PH - 1 - y]) / 14, 0, 1)
    sh = blur(sh, 9) * .62 * fade
    a = alpha + sh * (1 - alpha)
    out = rgb * alpha[..., None] / np.maximum(a, 1e-4)[..., None] + np.array([9, 7, 11]) * (sh * (1 - alpha) / np.maximum(a, 1e-4))[..., None]
    img = np.dstack([np.clip(out, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(OUT / "summary-papyrus.png")
    (OUT / "summary-papyrus.json").write_text(json.dumps(
        {"_note": "gen_summary_art.py: pole treści [x, y, w, h] w px arkusza (skala 1).", "content": CONTENT},
        ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


# ---------------------------------------------------------------- pieczątka

def build_stamp() -> None:
    w, h, s = 380, 190, 4
    im = Image.new("L", (w * s, h * s), 0)
    d = ImageDraw.Draw(im)
    d.rectangle((10 * s, 10 * s, (w - 10) * s, (h - 10) * s), outline=255, width=8 * s)
    d.rectangle((24 * s, 24 * s, (w - 24) * s, (h - 24) * s), outline=255, width=2 * s)
    def text(t: str, size: int, cy: float, gap: int = 0) -> None:
        f = ImageFont.truetype(str(FONT), size)
        m = Image.new("L", (900, 200), 0)
        dd = ImageDraw.Draw(m)
        dd.fontmode = "1"
        dd.text((20, 40), t, font=f, fill=255)
        bb = m.getbbox()
        m = m.crop(bb).resize(((bb[2] - bb[0]) * s, (bb[3] - bb[1]) * s), Image.NEAREST)
        im.paste(255, ((im.width - m.width) // 2, int(cy * s - m.height / 2)), m)
    text("UNDEVIL", 64, 78)
    text("INC.", 40, 135)
    for sx in (-1, 1):  # po bokach „INC.”: rogata głowa przekreślona kreską
        cx, cy = w / 2 + sx * 116, 134
        P = lambda pts: [((cx + px) * s, (cy + py) * s) for px, py in pts]
        d.polygon(P([(-11, -4), (-17, -18), (-5, -10), (5, -10), (17, -18), (11, -4), (7, 9), (0, 16), (-7, 9)]), fill=255)
        d.line(P([(-19, 15), (19, -17)]), fill=0, width=9 * s)
        d.line(P([(-19, 15), (19, -17)]), fill=255, width=4 * s)
    m = np.asarray(im.resize((w, h), Image.LANCZOS), np.float32) / 255
    # nierówny odcisk: rozlany brzeg, starte plamy, słabszy prawy dolny róg
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = (fbm(h, w, 9, 1) - .5) * 3, (fbm(h, w, 9, 2) - .5) * 3
    m = ndimage.map_coordinates(m, [y + dy, x + dx], order=1)
    wear = np.clip((fbm(h, w, 34, 3) * .55 + fbm(h, w, 5, 4) * .45 - .28) * 6, 0, 1)
    spots = np.clip((vnoise(h, w, 2.2, 2.2, 6) - .08) * 7, 0, 1)
    press = np.clip(1.12 - .38 * (x / w) * (y / h), 0, 1)
    a = m * (.42 + .58 * wear) * spots * press
    ink = np.stack([np.full((h, w), c, np.float32) for c in (134, 20, 24)], -1) * (.80 + .30 * fbm(h, w, 20, 8))[..., None]
    Image.fromarray(np.dstack([np.clip(ink, 0, 255), np.clip(a * .95, 0, 1) * 255]).astype(np.uint8), "RGBA").save(OUT / "summary-stamp.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for k in sys.argv[1:] or ["bg", "papyrus", "stamp"]:
        {"bg": build_bg, "papyrus": build_papyrus, "stamp": build_stamp}[k]()
        print("ok", k)
