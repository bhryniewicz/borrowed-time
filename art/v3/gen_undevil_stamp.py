#!/usr/bin/env python3
"""ZNAK FIRMOWY „UNDEVIL INC.” i jego pieczątka (Grafik, 21.12.2026 – placeholder do czasu logo autora).

Jeden znak wszędzie (decyzja autora): czerwony tusz bez tła, „UNDEVIL”, pod nim linia na całą szerokość i małe „INC.”.
Bez ramki = logo menu (gen_menu_logo.py), w prostokątnej ramce = pieczątka – czysty
prostokąt bez rozbryzgów (decyzja autora). Krój szablonowy Black Ops One, podwójna linia (dawny wariant s2).

Wyjście (assets/ui/stamp/):
  undevil_stamp.png       480×480 – odcisk (RGBA): znak w podwójnej ramce 2,06:1, na środku płótna,
  undevil_stamp_tool.png  320×440 – stempel (drewniany trzonek, metalowa szyjka, gumowa stopa), widok od przodu,
  undevil_work_order.png  880×600 – kartka zlecenia (RGBA) bez tekstów (teksty rysuje gra).
Ta sama pieczątka: assets/sprites/v3/summary/summary-stamp.png.
Użycie: python3 art/v3/gen_undevil_stamp.py [stamp tool order]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/stamp"
FONTS = ROOT / "art/v3/src/fonty_proba"
SS = 3


def noise(w, h, s, seed):
    g = np.random.default_rng(seed).random((int(h / s) + 4, int(w / s) + 4)).astype(np.float32)
    return cv2.resize(g, None, fx=s, fy=s, interpolation=cv2.INTER_CUBIC)[:h, :w]


def fbm(w, h, s, seed, octaves=4):
    v, a, tot = 0, 1.0, 0.0
    for k in range(octaves):
        v = v + a * noise(w, h, max(1.5, s / 2 ** k), seed + k * 13)
        tot += a
        a *= 0.55
    return v / tot


def save(name, rgb, a):
    img = np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / name, optimize=True)
    print(name)


# --- ZNAK FIRMOWY: „UNDEVIL”, pod nim linia na całą szerokość i małe „INC.” – jeden znak dla logo i pieczątki ---

def _text(txt, font, box, W, H, track=0.0):
    """Napis wpasowany dokładnie w prostokąt box (px maski)."""
    f = ImageFont.truetype(str(FONTS / font), 600)
    im, x = Image.new("L", (6400, 1100), 0), 40.0
    d = ImageDraw.Draw(im)
    for ch in txt:
        d.text((x, 80), ch, font=f, fill=255)
        x += f.getlength(ch) + track
    im = im.crop(im.getbbox())
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    out = Image.new("L", (W, H), 0)
    out.paste(im.resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0))
    return np.asarray(out, np.float32) / 255


def _poly(pts, W, H):
    im = Image.new("L", (W, H), 0)
    ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in pts], fill=255)
    return np.asarray(im, np.float32) / 255


def sign_mask(W, H, box):
    """Maska znaku wpisana w box (x0, y0, x1, y1) na płótnie W×H."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    rect = lambda a, b, c, d: _poly([(a, b), (c, b), (c, d), (a, d)], W, H)
    # szablon jak dawna czerwona pieczątka: podwójna linia i „INC.” na jej końcu
    m = _text("UNDEVIL", "BlackOpsOne-Regular.ttf", (x0, y0, x1, y0 + h * 0.69), W, H, 14)
    m = np.maximum(m, rect(x0, y0 + h * 0.80, x1 - w * 0.215, y0 + h * 0.875))
    m = np.maximum(m, rect(x0, y0 + h * 0.915, x1 - w * 0.215, y0 + h * 0.94))
    return np.maximum(m, _text("INC.", "BlackOpsOne-Regular.ttf", (x1 - w * 0.19, y0 + h * 0.76, x1, y1), W, H, 40))


def _grain(w, h, r, seed):
    """Drobna plamka 0..1 bez siatki (rozmyty biały szum, wyrównany do równego rozkładu)."""
    n = cv2.GaussianBlur(np.random.default_rng(seed).random((h, w)).astype(np.float32), (0, 0), r)
    return np.clip(0.5 + (n - n.mean()) / (n.std() + 1e-6) * 0.22, 0, 1)


def imprint(w, h, box, frame, seed, col, wear=1.0):
    """Odcisk znaku (rgb 0..1, alfa) na płótnie w×h px; `frame` – podwójna ramka pieczątki wokół box."""
    W, H = w * SS, h * SS
    x0, y0, x1, y1 = [q * SS for q in box]
    k = (y1 - y0) / 230.0  # jednostka: grubości liczone od wysokości znaku
    if frame:
        m = np.zeros((H, W), np.float32)
        for a, b in ((0, 9.5 * k), (15 * k, 19 * k)):  # gruba zewnętrzna, cienka wewnętrzna
            m = np.maximum(m, _poly([(x0 + a, y0 + a), (x1 - a, y0 + a), (x1 - a, y1 - a), (x0 + a, y1 - a)], W, H) -
                           _poly([(x0 + b, y0 + b), (x1 - b, y0 + b), (x1 - b, y1 - b), (x0 + b, y1 - b)], W, H))
        p = 30 * k
        m = np.maximum(m, sign_mask(W, H, (x0 + p, y0 + p, x1 - p, y1 - p)))
    else:
        m = sign_mask(W, H, (x0, y0, x1, y1))
    m = np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS), np.float32) / 255
    u = k / SS  # px gotowej grafiki na jednostkę
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    e = max(0.5, 0.85 * u)  # nierówny brzeg gumy
    dx = (noise(w, h, max(3, 18 * u), seed) - 0.5) * 2 * e + (noise(w, h, 90 * u, seed + 1) - 0.5) * 2 * e
    dy = (noise(w, h, max(3, 18 * u), seed + 2) - 0.5) * 2 * e + (noise(w, h, 90 * u, seed + 3) - 0.5) * 2 * e
    m = cv2.remap(m, xx + dx, yy + dy, cv2.INTER_LINEAR)
    core = cv2.GaussianBlur(m, (0, 0), max(1.2, 3.5 * u))
    edge = np.clip(m - core, 0, 1) * 1.8  # tusz zbiera się na brzegach
    press = np.clip(1.10 - ((xx - w * 0.42) / w) ** 2 * 1.1 - ((yy - h * 0.45) / h) ** 2 * 0.5, 0.4, 1)
    blot = fbm(w, h, 52 * u + 4, seed + 4)
    grain = _grain(w, h, max(0.7, 1.0 * u), seed + 5) * 0.55 + _grain(w, h, max(1.1, 2.6 * u), seed + 6) * 0.45
    # „INC.” (prawy dół) ma się odbić wyraźnie – mniej ubytków
    bx = (np.array(box) + (np.array([1, 1, -1, -1]) * 30 * u if frame else 0))
    keep = np.clip((xx - (bx[2] - (bx[2] - bx[0]) * 0.23)) / (12 * u) + 1, 0, 1) * \
        np.clip((yy - (bx[1] + (bx[3] - bx[1]) * 0.72)) / (8 * u) + 1, 0, 1) * (xx < bx[2] + 4) * (yy < bx[3] + 4)
    wr = wear * (1 - 0.75 * keep)
    gone = np.clip((0.245 + 0.155 * wr + 0.10 * (1 - press) * wr - (blot * 0.60 + grain * 0.40)) * 11, 0, 1)  # ubytki
    dry = np.clip((noise(w, h, 80 * u + 6, seed + 7) - 0.74) * 5, 0, 1) * np.clip((grain - 0.52) * 8, 0, 1) * (1 - keep)
    a = m * (0.82 + 0.18 * press) * (1 - gone * 0.96) * (1 - dry * 0.85 * wear) + edge * 0.3 * m * (1 - gone)
    rgb = np.asarray(col, np.float32) * (0.82 + 0.36 * blot[..., None]) - (edge * m * 0.22)[..., None] * np.array([1, 0.2, 0.2])
    return rgb, np.clip(a, 0, 0.98)


INK = (0.70, 0.06, 0.07)       # tusz na papierze
INK_DARK = (0.90, 0.10, 0.10)  # ten sam tusz na ciemnym tle (logo w menu)


def stamp_image(w, h):
    """Pieczątka: znak w ramce 2,06:1 na środku płótna w×h."""
    bw = min(w - 8, (h - 8) * 2.06)
    bh = bw / 2.06
    rgb, a = imprint(w, h, ((w - bw) / 2, (h - bh) / 2, (w + bw) / 2, (h + bh) / 2), True, 41, INK)
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def stamp():
    out = {OUT / "undevil_stamp.png": (480, 480), ROOT / "assets/sprites/v3/summary/summary-stamp.png": (380, 190)}
    for p, (w, h) in out.items():
        stamp_image(w, h).save(p, optimize=True)
        print(p.name)


def tool():
    w, h = 320, 440
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx = w / 2
    # profil (y, promień): gałka, szyjka, talerz, stopa
    prof = [(14, 0), (18, 20), (30, 40), (52, 54), (80, 58), (110, 50), (140, 36), (175, 27), (220, 25), (262, 32), (290, 48), (302, 60)]
    metal = [(302, 66), (324, 66), (326, 132), (344, 140)]
    foot = [(344, 146), (398, 148)]
    P = prof + metal + foot
    R = np.interp(yy, [p[0] for p in P], [p[1] for p in P], left=0, right=148)
    R = np.where(yy < 14, 0, R)
    curve = 20 * np.sqrt(np.clip(1 - ((xx - cx) / 148) ** 2, 0, 1))      # dolna krawędź stopy – elipsa
    body = (np.abs(xx - cx) < R) & (yy < 398 + curve)
    u = np.clip((xx - cx) / np.maximum(R, 1), -1, 1)
    lam = np.clip(0.20 + 0.85 * np.clip(-u * 0.75 + np.sqrt(1 - u * u) * 0.55, 0, 1), 0, 1.2)
    spec = np.exp(-((u + 0.42) / 0.13) ** 2)
    grain = noise(w, h, 3, 4) * 0.5 + cv2.resize(np.random.default_rng(6).random((9, 90)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC) * 0.5
    wood = np.array([0.38, 0.17, 0.15]) * (lam * (0.75 + 0.5 * grain))[..., None] + spec[..., None] * np.array([0.34, 0.24, 0.24]) * 0.7
    iron = np.array([0.36, 0.34, 0.43]) * (lam * (0.85 + 0.3 * noise(w, h, 9, 9)))[..., None] + spec[..., None] * 0.30
    rub = np.array([0.15, 0.13, 0.17]) * (lam * 1.1 + 0.15)[..., None]
    rgb = np.where((yy < 302)[..., None], wood, np.where((yy < 344)[..., None], iron, rub))
    ink = np.clip((yy - (388 + curve) + 6 * noise(w, h, 9, 12)) / 6, 0, 1)
    rgb = rgb * (1 - ink[..., None]) + np.array([0.60, 0.05, 0.06]) * (0.5 + 0.6 * lam)[..., None] * ink[..., None]
    for y in (302, 326, 344):
        rgb *= (1 - 0.6 * np.exp(-((yy - y) / 2.2) ** 2))[..., None]
    a = cv2.GaussianBlur(body.astype(np.float32), (0, 0), 0.8)
    out = cv2.dilate(body.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32)
    a2 = cv2.GaussianBlur(out, (0, 0), 0.7)
    rgb = rgb * a[..., None] + np.array([0.05, 0.045, 0.06]) * (1 - a[..., None])
    save("undevil_stamp_tool.png", rgb, a2)


def order():
    w, h = 880, 600
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    e = 9 + 9 * (fbm(w, h, 60, 21) - 0.5) * 2 + 3 * noise(w, h, 5, 22)
    dist = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) - e
    a = np.clip(dist / 1.5, 0, 1)
    f = fbm(w, h, 150, 23)
    fine = noise(w, h, 2.2, 24) * 0.5 + noise(w, h, 7, 25) * 0.5
    v = 0.74 + 0.22 * (f - 0.5) + 0.07 * (fine - 0.5)
    v *= 1 - 0.36 * np.exp(-np.clip(dist, 0, None) / 34)                 # przybrudzone brzegi
    v *= 1 - 0.10 * np.exp(-((yy - 300 - 3 * np.sin(xx / 90)) / 2.5) ** 2)  # zagięcie
    v *= 1 + 0.06 * np.exp(-((yy - 304 - 3 * np.sin(xx / 90)) / 2.5) ** 2)
    ring = np.abs(np.hypot(xx - 742, (yy - 92)) - 50 - 3 * noise(w, h, 40, 27))
    v *= 1 - 0.20 * np.exp(-(ring / 3.5) ** 2) * (0.4 + noise(w, h, 30, 28))  # ślad po kubku
    rgb = v[..., None] * np.array([1.0, 0.875, 0.845])
    save("undevil_work_order.png", rgb, a)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for n in sys.argv[1:] or ["stamp", "tool", "order"]:
        {"stamp": stamp, "tool": tool, "order": order}[n]()
