#!/usr/bin/env python3
"""TŁO MENU GŁÓWNEGO – siedziba Undevil Inc. nad lejem piekła (Grafik, 21.12.2026).

ROBOCZE – szkic kompozycji, nie finał (docelową ilustrację robi autor). Konwencja ilustracji postaci i wyboru
poziomu: ciemny fiolet, mgła, czerwone ogniki, malowane plamy.
Kompozycja (symetryczna, pod interfejs): gmach-monolit firmy; szerokie gładkie nadproże na logo (px ekranu
y 60–470), pod nim ogromna brama – w jej czarnym wnętrzu stoją przyciski menu (x 610–1310). Po bokach skrzydła
z rzędami wąskich okien (kilka pali się krwią), most nad lejem, w dole tarasy niższych Kręgów i ich łuna.

Uruchom: python3 art/v3/gen_menu_bg.py
Wynik: assets/sprites/v3/menu/{menu-hq.png, menu-hq-fire.png, menu-fog.png, menu-stone.png, menu-stone-large.png}
"""
import math
import os

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "sprites", "v3", "menu")
W, H = 960, 540  # płótno; zapis ×2 (1920×1080)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)


def fbm(scale: float, seed: int, octaves: int = 4, w: int = W, h: int = H, sx: float = 1.0) -> np.ndarray:
    v, a, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    r = np.random.default_rng(seed)
    for k in range(octaves):
        sc = max(1.5, scale / 2 ** k)
        g = r.random((int(h / sc) + 4, int(w / (sc * sx)) + 4)).astype(np.float32)
        v += a * cv2.resize(g, None, fx=sc * sx, fy=sc, interpolation=cv2.INTER_CUBIC)[:h, :w]
        tot += a
        a *= 0.52
    return np.clip(v / tot, 0, 1)


def poly(pts: list, w: int = W, h: int = H) -> np.ndarray:
    im = Image.new("L", (w * 2, h * 2), 0)
    ImageDraw.Draw(im).polygon([(x * 2, y * 2) for x, y in pts], fill=255)
    return cv2.resize(np.asarray(im, np.float32) / 255.0, (w, h), interpolation=cv2.INTER_AREA)


def rect(x0: float, y0: float, x1: float, y1: float) -> np.ndarray:
    return poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def mirror(m: np.ndarray) -> np.ndarray:
    return np.maximum(m, m[:, ::-1])


def blur(m: np.ndarray, r: float) -> np.ndarray:
    return cv2.GaussianBlur(m, (0, 0), r)


def gauss(cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    return np.exp(-(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2))


def lay(L: np.ndarray, m: np.ndarray, val) -> None:
    L *= 1.0 - m
    L += m * val


def edge_light(L: np.ndarray, m: np.ndarray, lit: float, k: float = 1.0) -> None:
    """Światło z góry-lewej na krawędzi bryły, cień z prawej-dołu."""
    sh = cv2.warpAffine(m, np.array([[1, 0, 1.6], [0, 1, 1.6]], np.float32), (W, H))
    lay(L, blur(np.clip(m - sh, 0, 1), 0.7) * 0.75 * k, lit)
    dk = cv2.warpAffine(m, np.array([[1, 0, -2.4], [0, 1, -1.4]], np.float32), (W, H))
    lay(L, blur(np.clip(m - dk, 0, 1), 1.0) * 0.8 * k, 0.05)


def fog(L: np.ndarray, amount: np.ndarray, seed: int, light: float) -> None:
    f = fbm(120, seed, 5, sx=1.7)
    lay(L, np.clip(amount * np.clip((f - 0.28) * 2.1, 0, 1.2), 0, 1), light * (0.75 + 0.5 * f))


def stone(seed: int) -> np.ndarray:
    return fbm(46, seed, 5) * 0.65 + fbm(9, seed + 3, 3) * 0.35


def grade(L: np.ndarray) -> np.ndarray:
    stops = [(0.0, (9, 8, 12)), (0.15, (20, 16, 25)), (0.35, (36, 29, 44)), (0.55, (58, 47, 68)),
             (0.75, (88, 74, 101)), (1.0, (140, 122, 150))]
    xs = [s[0] for s in stops]
    return np.stack([np.interp(L, xs, [s[1][c] for s in stops]) for c in range(3)], -1).astype(np.float32)


def painterly(a: np.ndarray) -> np.ndarray:
    """Plamy pędzla: filtr zachowujący krawędzie na obrazie ×2."""
    big = cv2.resize(np.clip(a, 0, 255), (W * 2, H * 2), interpolation=cv2.INTER_CUBIC)
    n = np.dstack([fbm(14, s, 3, W * 2, H * 2) for s in (901, 902)]) - 0.5
    y, x = np.mgrid[0:H * 2, 0:W * 2].astype(np.float32)
    big = cv2.remap(big.astype(np.float32), x + n[..., 0] * 7, y + n[..., 1] * 7, cv2.INTER_LINEAR,
                    borderMode=cv2.BORDER_REPLICATE)
    return cv2.edgePreservingFilter(np.clip(big, 0, 255).astype(np.uint8), flags=1, sigma_s=9, sigma_r=0.16)


def flame(F: np.ndarray, x: float, y: float, s: float, k: float = 1.0) -> None:
    """Ognik (RGB, addytywnie): rdzeń + łuna."""
    core = gauss(x, y - s * 0.5, s * 0.42, s * 0.9) * k
    halo = gauss(x, y - s * 0.4, s * 2.6, s * 2.4) * 0.34 * k
    F += core[..., None] * np.array((235, 44, 34), np.float32) + halo[..., None] * np.array((150, 14, 24), np.float32)


def build() -> tuple:
    F = np.zeros((H, W, 3), np.float32)
    # jaskinia: mgła rozświetlona za gmachem
    L = 0.26 + 0.66 * gauss(480, 200, 430, 230) + (fbm(150, 1, 5, sx=1.6) - 0.5) * 0.5
    for i, (x, w, y1) in enumerate(((70, 24, 150), (150, 14, 96), (30, 18, 230), (232, 10, 70))):  # stalaktyty
        m = mirror(poly([(x - w, 0), (x + w, 0), (x + w * 0.2, y1), (x - w * 0.1, y1 * 0.8)]))
        lay(L, blur(m, 1.6) * 0.75, 0.12 + 0.03 * i)
    # dalekie wieże niższych biur we mgle
    for x, w, y0 in ((60, 26, 210), (112, 18, 250), (24, 20, 270)):
        t = mirror(np.maximum(rect(x - w, y0, x + w, 460), poly([(x - w * 0.8, y0), (x + w * 0.8, y0), (x, y0 - 54)])))
        lay(L, blur(t, 1.4) * 0.7, 0.20)
    fog(L, np.full((H, W), 0.55, np.float32), 11, 0.74)
    # --- gmach ---
    n = stone(3)
    wings = mirror(poly([(146, 540), (146, 214), (158, 214), (158, 188), (236, 188), (236, 540)]))
    lay(L, wings, 0.15 + 0.13 * n)
    edge_light(L, wings, 0.42)
    crown = np.maximum(rect(300, 6, 660, 40), rect(372, -10, 588, 14))
    lay(L, crown, 0.17 + 0.13 * n)
    edge_light(L, crown, 0.46)
    body = poly([(212, 540), (212, 60), (226, 60), (226, 30), (734, 30), (734, 60), (748, 60), (748, 540)])
    lay(L, blur(body, 0.6), 0.20 + 0.24 * n)
    edge_light(L, body, 0.52)
    for x in (226, 212, 172):  # iglice – smukłe, wygięte jak rogi
        b = 30 if x == 226 else (60 if x == 212 else 188)
        h = 62 if x != 172 else 74
        sp = mirror(poly([(x - 2, b), (x + 12, b), (x + 9, b - h * 0.45), (x - 1, b - h), (x + 1, b - h * 0.4)]))
        lay(L, sp, 0.14)
    # nadproże: gładka płyta na logo w lekkim zagłębieniu, gzymsy
    slab = rect(236, 48, 724, 222)
    lay(L, slab, 0.30 + 0.26 * n)
    edge_light(L, 1 - slab, 0.40, 0.6)
    for y0, y1, x0, v in ((222, 232, 224, 0.38), (232, 238, 230, 0.12), (40, 45, 232, 0.36)):
        g = rect(x0, y0, W - x0, y1)
        lay(L, g, v + 0.12 * n)
        edge_light(L, g, 0.60, 0.7)
    # poziome warstwy bloków
    seams = np.zeros((H, W), np.float32)
    for j, y in enumerate(range(92, 222, 43)):
        seams = np.maximum(seams, rect(236, y, 724, y + 1.2))
        for x in range(260 + (j % 2) * 44, 724, 88):
            seams = np.maximum(seams, rect(x, y - 43 if j else 48, x + 1.2, y))
    lay(L, blur(seams, 0.5) * 0.55 * (0.4 + fbm(40, 71)), 0.08)
    # pilastry po bokach bramy z wąskimi oknami
    for x0, x1 in ((222, 246), (284, 303)):
        p = mirror(rect(x0, 238, x1, 540))
        lay(L, p, 0.25 + 0.16 * n)
        edge_light(L, p, 0.50)
    r = np.random.default_rng(12)
    for bx, w, cols, y0, y1 in ((250, 6, 3, 254, 500), (164, 5, 5, 212, 480)):
        for c in range(cols):
            for ry in range(y0, y1, 34):
                for side in (0, 1):
                    x = bx + c * (w + 6)
                    x = W - x - w if side else x
                    m = rect(x, ry, x + w, ry + 21)
                    lay(L, m, 0.03)
                    if r.random() < 0.16:
                        k = r.uniform(0.35, 0.9)
                        F += (blur(m, 0.8) * k)[..., None] * np.array((190, 30, 30), np.float32) + \
                            (blur(m, 7) * k * 2.2)[..., None] * np.array((110, 10, 20), np.float32)
    # brama: schodkowe obramienie i czarne wnętrze
    for i, (gx, gy, v) in enumerate(((302, 240, 0.34), (309, 247, 0.20), (316, 254, 0.30))):
        g = rect(gx, gy, W - gx, 560)
        lay(L, g, v + 0.14 * n)
        edge_light(L, g, 0.56 - i * 0.06, 0.8)
    hole = rect(323, 261, W - 323, 560)
    inside = 0.03 + 0.20 * gauss(480, 560, 150, 120) * (0.5 + fbm(60, 33))
    lay(L, hole, inside)
    lay(L, blur(hole, 3) * hole * gauss(480, 250, 300, 20) * 0.6, 0.01)
    # --- lej i most ---
    pit = poly([(0, 452), (150, 470), (300, 500), (300, 540), (0, 540)])
    pit = mirror(pit)
    lay(L, blur(pit, 3), 0.09 + 0.10 * fbm(30, 88))
    for k in range(4):  # tarasy niższych Kręgów
        ry = 470 + k * 17
        m = Image.new("L", (W, H), 0)
        rx = 520 - k * 58
        ImageDraw.Draw(m).ellipse((480 - rx, ry - 26, 480 + rx, ry + 26 + k * 4), outline=255, width=2)
        ring = blur(np.asarray(m, np.float32) / 255.0, 0.8) * pit * (Y > ry - 4)
        lay(L, ring * 0.9, 0.62 - 0.06 * k)
        F += (blur(ring, 4) * (1.3 + 0.6 * k))[..., None] * np.array((120, 10, 18), np.float32) * \
            fbm(70, 60 + k)[..., None]
    F += (gauss(120, 560, 170, 60) + gauss(840, 560, 170, 60))[..., None] * np.array((132, 14, 22), np.float32) * \
        (0.5 + 0.8 * fbm(60, 81))[..., None]
    bridge = poly([(323, 470), (637, 470), (716, 540), (244, 540)])
    lay(L, blur(np.clip(bridge - hole, 0, 1), 1.0), 0.24 + 0.14 * n)
    # lampy na moście i przed gmachem
    for x, y, s in ((272, 500, 11), (194, 516, 8), (100, 470, 7), (60, 330, 5), (30, 500, 8)):
        for xx in (x, W - x + (7 if x < 200 else 0)):
            post = rect(xx - 1.4, y, xx + 1.4, y + 60) + rect(xx - 5, y - 1, xx + 5, y + 2)
            lay(L, np.clip(post, 0, 1), 0.05)
            flame(F, xx, y - 1, s)
    # mgła przed gmachem, winieta
    fog(L, 0.75 * np.clip((Y - 380) / 160, 0, 1) * (1 - 0.6 * hole) * (1 - 0.5 * pit), 21, 0.62)
    fog(L, 0.42 * (gauss(140, 300, 160, 130) + gauss(820, 280, 160, 130)), 27, 0.70)
    vig = np.clip(1.06 - 0.62 * (((X - 480) / 560) ** 2 + ((Y - 230) / 400) ** 2), 0.12, 1)
    return np.clip(L * vig, 0, 1), F * vig[..., None]


def fog_tile() -> None:
    """Kafel mgły (powtarzalny w poziomie, 1024×400, biel w alfie – barwi kod)."""
    w, h = 1024, 400
    a = fbm(150, 401, 5, w * 2, h, 1.8)
    t = np.linspace(0, 1, w, dtype=np.float32)[None, :]
    a = a[:, :w] * t + a[:, w:] * (1 - t)
    # szum po zmieszaniu ma mniejszy kontrast – rozciągnięcie
    a = np.clip((a - 0.42) * 3.4, 0, 1)
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    a *= np.clip(np.sin(math.pi * y), 0, 1) ** 1.3
    out = np.dstack([np.full((h, w, 3), 255, np.uint8), (a * 255).astype(np.uint8)])
    Image.fromarray(out, "RGBA").save(os.path.join(OUT, "menu-fog.png"), optimize=True)


def slab(w: int, h: int, seed: int, name: str) -> None:
    """Kamienna płyta przycisku menu: ścięte rogi, nierówny brzeg, światło z góry-lewej."""
    s = 2
    c = 12 * s
    im = Image.new("L", (w * s, h * s), 0)
    e = 2 * s
    ImageDraw.Draw(im).polygon([(c, e), (w * s - c, e), (w * s - e, c), (w * s - e, h * s - c), (w * s - c, h * s - e),
                                (c, h * s - e), (e, h * s - c), (e, c)], fill=255)
    m = np.asarray(im, np.float32) / 255.0
    y, x = np.mgrid[0:h * s, 0:w * s].astype(np.float32)
    dx, dy = (fbm(24, seed, 3, w * s, h * s) - 0.5) * 8, (fbm(24, seed + 1, 3, w * s, h * s) - 0.5) * 8
    m = cv2.remap(m, x + dx, y + dy, cv2.INTER_LINEAR)
    dist = cv2.distanceTransform((m > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    hgt = np.minimum(dist, 9 * s) * 0.8 + fbm(60, seed + 2, 5, w * s, h * s) * 13 + fbm(12, seed + 5, 2, w * s, h * s) * 1.5
    hgt = blur(hgt, 1.4)
    gx, gy = cv2.Sobel(hgt, cv2.CV_32F, 1, 0) / 8, cv2.Sobel(hgt, cv2.CV_32F, 0, 1) / 8
    lit = np.clip(0.42 + 0.30 * gx + 0.46 * gy, 0, 1)
    col = np.stack([np.interp(lit, [0, 0.2, 0.42, 0.7, 1], v) for v in
                    ((8, 20, 40, 78, 138), (7, 18, 37, 71, 124), (11, 25, 48, 88, 146))], -1)
    out = np.dstack([col, np.clip((blur(m, 1) - 0.5) * 3 + 0.5, 0, 1) * 255]).astype(np.float32)
    out = cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA)
    rgb = cv2.edgePreservingFilter(np.clip(out[..., :3], 0, 255).astype(np.uint8), flags=1, sigma_s=6, sigma_r=0.2)
    Image.fromarray(np.dstack([rgb, out[..., 3].astype(np.uint8)]), "RGBA").save(os.path.join(OUT, name), optimize=True)


def main() -> None:
    L, F = build()
    Image.fromarray(painterly(grade(L)), "RGB").save(os.path.join(OUT, "menu-hq.png"), optimize=True)
    Image.fromarray(painterly(F), "RGB").save(os.path.join(OUT, "menu-hq-fire.png"), optimize=True)
    fog_tile()
    slab(554, 75, 5, "menu-stone.png")
    slab(580, 124, 9, "menu-stone-large.png")
    print("menu:", OUT)


if __name__ == "__main__":
    main()
