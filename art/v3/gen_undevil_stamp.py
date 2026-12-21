#!/usr/bin/env python3
"""Robocza pieczątka „UNDEVIL INC.” na wejście do poziomu (Grafik, 21.12.2026 – placeholder do czasu logo autora).

Wyjście (assets/ui/stamp/):
  undevil_stamp.png       480×480 – odcisk (RGBA): okrągła pieczęć urzędowa, rogata czaszka przekreślona pasem z nazwą;
                          czerwony tusz: nierówny docisk, ubytki, zgrubiałe brzegi, drugi, przesunięty ślad,
  undevil_stamp_splat.png 640×640 – rozbryzg tuszu wokół odcisku (RGBA),
  undevil_stamp_tool.png  320×440 – stempel (drewniany trzonek, metalowa szyjka, gumowa stopa), widok od przodu,
  undevil_work_order.png  880×600 – kartka zlecenia (RGBA) bez tekstów (teksty rysuje gra).
Użycie: python3 art/v3/gen_undevil_stamp.py
"""
import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/stamp"
FONT = str(ROOT / "assets/fonts/Silkscreen-Bold.ttf")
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


def ring_text(im, text, r, mid_deg, step_deg, size, flip=False):
    """Napis po łuku; `flip` – dolny łuk (czytany od lewej)."""
    f = ImageFont.truetype(FONT, size)
    c = im.size[0] / 2
    for i, ch in enumerate(text):
        off = (i - (len(text) - 1) / 2) * step_deg
        a = math.radians(mid_deg + (-off if flip else off))
        t = Image.new("L", (size * 2, size * 2), 0)
        ImageDraw.Draw(t).text((size, size), ch, font=f, fill=255, anchor="mm")
        t = t.rotate(-math.degrees(a) + (90 if flip else -90), Image.BICUBIC)
        x, y = c + math.cos(a) * r, c + math.sin(a) * r
        im.paste(255, (int(x - size), int(y - size)), t)


def stamp():
    n = 480
    S = n * SS
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    c = S / 2
    k = SS
    circ = lambda r, f: d.ellipse((c - r * k, c - r * k, c + r * k, c + r * k), fill=f)
    circ(222, 255); circ(208, 0); circ(201, 255); circ(196, 0); circ(140, 255); circ(135, 0)
    ring_text(im, "VADE RETRO", 168 * k, -90, 13.6, 40 * k)
    ring_text(im, "MCCCXX", 168 * k, 90, 13.6, 36 * k, True)
    P = lambda pts: [(c + x * k, c + y * k) for x, y in pts]
    E = lambda x0, y0, x1, y1: (c + x0 * k, c + y0 * k, c + x1 * k, c + y1 * k)
    for sx in (-1, 1):  # rogi
        d.polygon(P([(sx * x, y) for x, y in
                     [(26, -72), (50, -82), (68, -98), (72, -122), (98, -92), (92, -62), (66, -42), (44, -40)]]), fill=255)
    d.ellipse(E(-56, -100, 56, 0), fill=255)
    d.polygon(P([(-38, -20), (38, -20), (32, 124), (-32, 124)]), fill=255)
    for sx in (-1, 1):  # oczodoły
        d.polygon(P([(sx * 9, -36), (sx * 40, -60), (sx * 42, -30), (sx * 18, -20)]), fill=0)
    d.polygon(P([(0, -22), (-8, -4), (8, -4)]), fill=0)
    for x in (-19, -6.5, 6.5, 19):  # zęby pod pasem
        d.line(P([(x, 74), (x, 126)]), fill=0, width=4 * k)
    # pas z nazwą – przekreśla demona
    d.rectangle(E(-238, 2, 238, 80), fill=0)
    d.rectangle(E(-232, 8, 232, 74), fill=255)
    f = ImageFont.truetype(FONT, 53 * k)
    while d.textlength("UNDEVIL INC.", font=f) > 436 * k:
        f = ImageFont.truetype(FONT, f.size - k)
    d.text((c, c + 38 * k), "UNDEVIL INC.", font=f, fill=0, anchor="mm")
    m = np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255
    # nierówny brzeg gumy
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    dx, dy = (noise(n, n, 6, 1) - 0.5) * 2.0, (noise(n, n, 6, 2) - 0.5) * 2.0
    m = cv2.remap(m, xx + dx, yy + dy, cv2.INTER_LINEAR)
    core = cv2.GaussianBlur(m, (0, 0), 3.0)
    edge = np.clip(m - core, 0, 1) * 1.8                      # tusz zbiera się na brzegach
    press = np.clip(1.12 - ((xx - 200) ** 2 + (yy - 205) ** 2) / 300 ** 2 * 0.55, 0.35, 1)  # słabszy docisk w prawo-dół
    blot = fbm(n, n, 46, 3)
    grain = noise(n, n, 1.7, 5) * 0.6 + noise(n, n, 3.4, 6) * 0.4
    gone = np.clip((blot * 0.62 + grain * 0.38 - (0.27 + 0.19 * press)) * -9, 0, 1)  # ubytki
    a = m * (0.74 + 0.26 * press) * (1 - gone * 0.92) + edge * 0.35 * m
    dry = np.clip((noise(n, n, 60, 8) - 0.80) * 6, 0, 1) * np.clip((grain - 0.46) * 6, 0, 1)
    a *= 1 - dry * 0.8
    ghost = np.roll(np.roll(m, 5, 0), 7, 1) * 0.13 * (1 - m) * np.clip((xx - 150) / 200, 0, 1)
    a = np.clip(a + ghost, 0, 0.96)
    rgb = np.array([0.66, 0.06, 0.07]) * (0.86 + 0.3 * blot[..., None]) - (edge * m * 0.25)[..., None] * np.array([1, 0.2, 0.2])
    save("undevil_stamp.png", rgb, a)


def splat():
    n, rng = 640, np.random.default_rng(13)
    im = Image.new("L", (n * 2, n * 2), 0)
    d = ImageDraw.Draw(im)
    for i in range(150):
        a = rng.uniform(0, 2 * math.pi)
        r0 = 226 + abs(rng.normal(0, 34))
        s = rng.uniform(1.2, 5.5) * (1.5 if rng.random() < 0.12 else 1) * np.clip(1.35 - (r0 - 226) / 110, 0.3, 1.3)
        ln = rng.uniform(1.0, 5.0) if s > 3 else rng.uniform(0.4, 1.6)
        for t in np.linspace(0, 1, 9):  # kropla z ogonkiem ku środkowi
            q = s * (0.35 + 0.65 * t)
            x, y = 320 + math.cos(a) * (r0 + ln * s * t), 320 + math.sin(a) * (r0 + ln * s * t)
            d.ellipse(((x - q) * 2, (y - q) * 2, (x + q) * 2, (y + q) * 2), fill=255)
    m = np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255
    b = fbm(n, n, 30, 17)
    save("undevil_stamp_splat.png", np.array([0.58, 0.045, 0.055]) * (0.8 + 0.5 * b[..., None]), m * (0.78 + 0.3 * b))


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
    stamp(); splat(); tool(); order()
