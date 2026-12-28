#!/usr/bin/env python3
"""Zmiana bohatera, Czyściciel (`penitent`, 28.12.2026): jeden odczyt detektora na cały ekran – klatki bez three.js.

    python3 penitent_licznik.py DIR [--frames=0,8,20]    → DIR/f_00.npz … i podgląd DIR/pv_00.png (z ilustracjami)
    python3 penitent_licznik.py DIR --pack               → taśma, maska i _path w assets/anim/char_enter_3d/

Od klatki 0 kadr jest zakryty ciemną, malowaną mgłą, a na środku stoi odczyt, który jednym licznikiem dobiega 0 → 100 %
(READ). Przy 100 % błysk (HIT) i dopiero po nim z detektora w dłoni rozchodzi się poszarpane koło światła, które odsłania
nową ilustrację; cyfry strzępią się w górę. Taśma ma we wpisie `over_ui` – leży nad kartą i kamieniami, więc nic nie
zasłania liczby. Cyfry to piksele fontu BTSilkscreenPL przemalowane pędzlami z malowanie.py; barwy – zieleń łaski i fiolet
tła ilustracji. Układ danych jak w pack.py (bez `_id`)."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
N, COLS, W, H = 49, 7, 960, 540
HIT = 24                                   # hit_frame we wpisie manifestu
READ = [0, 4, 11, 20, 31, 43, 56, 69, 81, 91, 97, 100]   # odczyt co 2 klatki; 100 % od klatki 22
CW, CH = 45.0, 62.0                        # piksel fontu na taśmie: „100%” = 855 × 310 px
DET = (433.0, 216.0)                       # ekranik detektora na char_screen_penitent (taśma 960 × 540)
OPEN = HIT + 3                             # pierwsza klatka, w której widać nową ilustrację
RAMP = np.array([(0, 13, 11, 17), (22, 25, 22, 31), (46, 40, 50, 48), (74, 58, 80, 62), (104, 84, 116, 86),
                 (150, 113, 172, 112), (190, 158, 205, 150)], np.float32)      # jasność → RGB (cień fioletowy, światło – łaska)
PCT = ["#...#", "...#.", "..#..", ".#...", "#...#"]                             # czytelniejszy niż w foncie
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, s, sy=None):
    a = np.asarray(a, np.float32)
    return cv2.GaussianBlur(a, (0, 0), s, sigmaY=sy or s)


_tiles = {}


def fbm(seed, cell, dx=0.0, dy=0.0, n=1024):
    """Kafelkujący się szum 0…1 (średnio 0,5), przesunięty o (dx, dy) px."""
    if (seed, cell) not in _tiles:
        r, v, amp = np.random.default_rng(seed), np.zeros((n, n), np.float32), 1.0
        for k in range(4):
            c = max(2, int(n / cell) << k)
            g = np.pad(r.standard_normal((c, c)).astype(np.float32), 2, mode="wrap")
            p = n / c
            y, x = np.mgrid[0:n, 0:n].astype(np.float32)
            v += amp * cv2.remap(g, x / p + 2, y / p + 2, cv2.INTER_CUBIC if c < 256 else cv2.INTER_LINEAR)
            amp *= 0.5
        _tiles[seed, cell] = np.clip(0.5 + v / v.std() * 0.2, 0, 1)
    return cv2.remap(_tiles[seed, cell], np.float32((X + dx) % (n - 1)), np.float32((Y + dy) % (n - 1)), cv2.INTER_LINEAR)


_strokes = []


def stroke(dx, dy):
    """Ukośne, szerokie pociągnięcia pędzla 0…1."""
    if not _strokes:
        a = np.random.default_rng(43).standard_normal((1024, 1024)).astype(np.float32)
        k = np.zeros((71, 71), np.float32)
        cv2.line(k, (12, 48), (58, 24), 1.0, 17, cv2.LINE_AA)
        a = blur(cv2.filter2D(a, -1, k, borderType=cv2.BORDER_REFLECT), 1.2)
        _strokes.append(np.clip(0.5 + a / a.std() * 0.22, 0, 1))
    return np.roll(_strokes[0], (dy, dx), (0, 1))[:H, :W]


def glyph(ch):
    if ch == "%":
        return np.array([[c == "#" for c in row] for row in PCT], np.float32)
    f = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 80)      # 1 piksel fontu = 10 px
    im = Image.new("L", (120, 120))
    ImageDraw.Draw(im).text((20, 70), ch, font=f, fill=255, anchor="ls")
    g = np.asarray(im)[5::10, 5::10] > 127
    rows, cols = np.where(g.any(1))[0], np.where(g.any(0))[0]
    return g[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1].astype(np.float32)


def digits(value, zoom, dy, warp):
    """Krycie napisu na taśmie: środek w środku kadru, brzegi rwane falą `warp`."""
    row = []
    for ch in f"{value}%":
        row += [glyph(ch), np.zeros((5, 1), np.float32)]
    g = np.pad(np.hstack(row[:-1]), 1)
    x = (X + warp[0] - W / 2) / (CW * zoom) + g.shape[1] / 2 - 0.5
    y = (Y + warp[1] - H / 2 - dy) / (CH * zoom) + g.shape[0] / 2 - 0.5
    big = cv2.remap(g, np.round(x).astype(np.float32), np.round(y).astype(np.float32), cv2.INTER_NEAREST, borderValue=0)
    return ss(0.3, 0.62, blur(big, 7.5))                             # rogi miękną, skosy łączą się jak pod pędzlem


def rise(a, length, thread):
    """Smuga światła w górę, porwana na nitki."""
    out, k = np.zeros_like(a), 14
    for i in range(1, k + 1):
        d = int(length * i / k)
        out[:H - d] += a[d:] * (1 - i / (k + 1))
    return blur(out / k, 2.5, 7) * thread


def sparks(f):
    """Iskry – krótkie pociągnięcia lecące w górę od napisu; po błysku gęściej."""
    r, im = np.random.default_rng(31), np.zeros((H, W), np.float32)
    for i in range(150):
        late = i >= 70
        t0 = HIT - 2 + r.uniform(0, 7) if late else r.uniform(-6, 24)
        x, y, v = W / 2 + r.uniform(-420, 420), H / 2 + r.uniform(-150, 160), r.uniform(5, 15) * (1.5 if late else 1)
        life, size, drift, s = r.uniform(9, 17), r.uniform(0.9, 2.4), r.uniform(-1.6, 1.6), r.uniform(0.35, 1)
        t = f - t0
        if not 0 <= t < life:
            continue
        p = (x + drift * t, y - v * t + 0.12 * t * t)
        q = (p[0] - drift * 1.2, p[1] + v * 1.3)
        one = np.zeros_like(im)
        cv2.line(one, *(tuple(int(c * 8) for c in z) for z in (p, q)), 1.0, max(1, round(size)), cv2.LINE_AA, 3)
        im = np.maximum(im, one * s * (1 - t / life))
    return blur(im, 0.9)


def frame(job):
    f, out, bg = job
    from malowanie import paint
    value = READ[min(f // 2, len(READ) - 1)]
    boil = f // 3                                                    # pociągnięcia pędzla zmieniają się co 3 klatki
    flash = ss(HIT - 1.5, HIT + 0.5, f) * np.exp(-max(0.0, f - HIT - 1) / 4.2)
    load = value / 100
    gone = ss(HIT + 4, HIT + 14, f)                                  # napis się strzępi

    # napis
    amp = 7 + 26 * gone
    warp = [((fbm(3 + c, 60, 97 * boil, 31 * boil) - 0.5) * 1.0 + (fbm(5 + c, 18, 53 * boil, 71 * boil) - 0.5) * 0.9) * amp for c in (0, 1)]
    zoom = 1 + 0.035 * np.exp(-((f - HIT) / 2.2) ** 2)
    dy = -34 * gone ** 1.5
    a = digits(value, zoom, dy, warp)
    a = a * ss(-0.12, 0.12, fbm(11, 46, 0, 5 * f) + 0.45 - 1.75 * gone)
    side = digits(value, zoom, dy + 9, [warp[0] - 8, warp[1]]) * (1 - gone)          # grubość bryły – cień w prawo w dół
    dab = 0.72 * fbm(13, 64, 41 * boil, 17 * boil) + 0.28 * stroke(41 * boil, 17 * boil)
    top = 0.5 - (Y - H / 2) / (5 * CH)                                               # 0 dół … 1 góra napisu
    full = ss(-0.07, 0.07, load * 1.15 - 0.05 - top + (dab - 0.5) * 0.16)            # napełnia się od dołu
    face = (76 + 26 * full + 14 * top + (dab - 0.5) * 90) * (0.94 if f % 4 > 1 and f < HIT - 2 else 1.0) + 46 * flash
    face = face * (0.62 + 0.38 * ss(0.2, 1, blur(a, 9)))                              # brzeg pociągnięcia ciemniejszy

    # mgła i światło od napisu
    halo = 0.7 * blur(a, 34) + 0.8 * blur(a, 95)
    m1, m2 = fbm(17, 330, 2.2 * f, 3.2 * f), fbm(19, 120, -1.5 * f, 5.5 * f)
    mist = ss(0.25, 0.85, m1 * 0.65 + m2 * 0.35)
    vig = 1 - 0.55 * ss(0.35, 1.05, np.hypot((X - W / 2) / W * 1.7, (Y - H / 2) / H * 1.5))
    lum = (9 + (30 + 14 * load) * mist) * vig + halo * (34 + 30 * load) * (0.45 + 0.9 * mist)
    lum += rise(a, 150, 0.35 + 1.1 * fbm(23, 26, 0, 0)[H // 2][None, :]) * (30 + 45 * load) * (1 - 0.5 * gone)
    lum += flash * (58 + 74 * mist) * (0.65 + 0.35 * vig)

    # odsłonięcie: koło światła z detektora
    dx, dyy = X - DET[0], Y - DET[1]
    dist = np.hypot(dx, dyy * np.where(dyy < 0, 0.8, 1.1)) * (1 + (fbm(29, 150) - 0.5) * 0.95 + (fbm(37, 40, 0, 3 * f) - 0.5) * 0.35)
    dist += 170 * ss(350, 240, X)                                    # karta (jasny papier) odsłania się po napisie
    u = np.clip((f - OPEN + 1) / 15, 0, 1)
    e = 1080 * u ** 1.6 - dist if f >= OPEN else np.full((H, W), -999, np.float32)
    w = ss(-14, 26, e) if f < N - 1 else np.ones((H, W), np.float32)
    rim = (np.exp(-np.abs(e) / 7) * 70 + np.exp(-np.abs(e) / 34) * 46) * (1 - ss(36, 44, f)) if f >= OPEN else 0
    tail = 1 - ss(38, N - 2, f)

    cover = 1 - w
    base = lum * cover + rim + sparks(f) * 105 * tail
    wisps = ss(0.52, 0.9, mist) * (1 - ss(OPEN + 5, 46, f)) * w * 34                 # ostatnie strzępy mgły
    base += wisps
    s = np.clip(side - a, 0, 1)
    base = base * (1 - 0.62 * s) + 26 * s
    base = base * (1 - a) + face * a
    lum = np.clip(base, 0, 190)
    rgb = np.stack([np.interp(lum, RAMP[:, 0], RAMP[:, k]) for k in (1, 2, 3)], -1)
    # nad ilustracją zostaje tylko światło – bez ciemnej podstawy rampy
    solid = np.clip(np.maximum(cover, np.maximum(a, s)), 0, 1)[..., None]
    rgb = rgb * (solid + (1 - solid) * np.clip(lum / 60, 0, 1)[..., None])
    new = w * (1 - np.maximum(a, 0.7 * s)) * (1 - 0.25 * np.clip(wisps / 34, 0, 1)) * (0.8 + 0.2 * ss(OPEN + 4, 46, f))
    old = np.full((H, W), [0.16, 0.08, 0.03][f] if f < 3 else 0.0, np.float32) * (1 - np.maximum(a, s))
    if f == N - 1:
        rgb, new = rgb * 0, w
    rgb = np.clip(rgb + 0.5, 0, 255).astype(np.uint8)
    mask = np.clip(np.dstack([old, new, new * 0]) * 255 + 0.5, 0, 255).astype(np.uint8)
    if f < N - 1:
        rgb, mask = paint(rgb, mask)
    np.savez_compressed(out / f"f_{f:02d}.npz", rgb=rgb, mask=mask)
    pv = rgb + sum(bg[k] * (mask[..., k:k + 1] / 255) for k in (0, 1))
    Image.fromarray(np.clip(pv, 0, 255).astype(np.uint8)).save(out / f"pv_{f:02d}.png")
    return f


def pack(src):
    from pack import save
    a, b = (np.zeros((COLS * H, COLS * W, 3), np.uint8) for _ in range(2))
    for i in range(N):
        d = np.load(src / f"f_{i:02d}.npz")
        y, x = i // COLS * H, i % COLS * W
        a[y:y + H, x:x + W] = np.sqrt(d["rgb"] / 255.0) * 255 + 0.5
        b[y:y + H, x:x + W] = d["mask"]
    name = "char_enter_3d_penitent"
    save(Image.fromarray(a), name + ".webp", quality=92, method=6)
    save(Image.fromarray(b), name + "_mask.webp", lossless=True, quality=60, method=4, exact=True)
    h = np.zeros((N * 2, 1, 12), "<f4")
    h[..., :9] = np.eye(3).ravel()
    save(Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(N * 2, -1, 4), "RGBA"), name + "_path.png")


def main():
    out = Path(sys.argv[1])
    if "--pack" in sys.argv:
        return pack(out)
    opt = dict(a[2:].split("=", 1) for a in sys.argv[2:] if "=" in a)
    out.mkdir(parents=True, exist_ok=True)
    fs = [int(v) for v in opt["frames"].split(",")] if "frames" in opt else range(N)
    art = [np.asarray(Image.open(ROOT / f"assets/sprites/characters/screen/char_screen_{c}.png").convert("RGB")
           .resize((W, H)), np.float32) for c in ("butcher", "penitent")]
    with ProcessPoolExecutor(2) as ex:
        for f in ex.map(frame, [(f, out, art) for f in fs]):
            print(f, end=" ", flush=True)
    print()


if __name__ == "__main__":
    main()
