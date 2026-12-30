"""Tło Sklepu z ilustracji autora (30.12.2026): retusz znaku na skrzynce po prawej od sprzedawcy
i wyrównanie barw do gry (zieleń Pasera i Kuriera, lekko błękit Tragarza i fiolet Dłużnika).
Zmienia się tylko odcień i nasycenie – jasność (OKLab L), kadr i szczegóły zostają. Zapis bezstratny.
Użycie: python3 art/v3/gen_shop_bg_v2.py [--wariant A|B] [--out plik.webp] [--podglad plik.png (×4 PRZED | PO)]
Do gry: wariant A (domyślny). B = mocniejszy, do porównania.
"""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/autor/encounter/autor_sklep.webp"
OUT = ROOT / "assets/sprites/v3/encounter/shop_bg.webp"
MARK = (1219, 438, 1290, 523)  # znak z poświatą (x0, y0, x1, y1)
EDGE = 5  # wiersze ścianki nad i pod znakiem, z których bierze się kolor
FEATHER = 1.5
GUIDE = 3.0  # rozmycie barwy, z której liczy się maska (miękkie przejścia, bez wzmacniania szumu)
# Krzywe po odcieniu wejściowym (HSV, stopnie): (odcień, odcień docelowy, mnożnik nasycenia).
# 145–165 zieleń lampy i słoików, 165–182 turkus (przejście), 182–235 błękit, 245–280 fiolet.
CURVES = {
    "A": [(0, 0, 1), (140, 122, 0.8), (152, 127, 0.74), (162, 140, 0.70), (172, 166, 0.72), (182, 189, 0.84),
          (195, 202, 0.92), (212, 214, 0.96), (230, 230, 1), (250, 254, 1), (265, 271, 0.95), (285, 285, 1), (360, 360, 1)],
    "B": [(0, 0, 1), (140, 114, 0.72), (152, 118, 0.64), (162, 126, 0.58), (172, 160, 0.52), (182, 198, 0.72),
          (195, 209, 0.84), (212, 217, 0.92), (230, 231, 1), (250, 258, 0.97), (265, 275, 0.90), (285, 285, 1), (360, 360, 1)],
}
_M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929], [0.2119034982, 0.6806995451, 0.1073969566],
                [0.0883024619, 0.2817188376, 0.6299787005]])
_M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468], [1.9779984951, -2.4285922050, 0.4505937099],
                [0.0259040371, 0.7827717662, -0.8086757660]])


def retouch(src):
    """Każda kolumna: przejście od koloru ścianki nad znakiem do koloru pod nim, z ziarnem ścianki."""
    a = src.astype(float)
    x0, y0, x1, y1 = MARK
    top = a[y0 - EDGE:y0, x0:x1].mean(0)
    bottom = a[y1:y1 + EDGE, x0:x1].mean(0)
    t = np.linspace(0, 1, y1 - y0)[:, None, None]
    fill = a.copy()
    fill[y0:y1, x0:x1] = top * (1 - t) + bottom * t
    fill[y0:y1, x0:x1] += np.random.default_rng(96).normal(0, 0.25, (y1 - y0, x1 - x0, 1))
    m = Image.new("L", (a.shape[1], a.shape[0]), 0)
    pad = 2 * FEATHER
    ImageDraw.Draw(m).rounded_rectangle((x0 + pad, y0 + pad, x1 - pad, y1 - pad), 18, fill=255)
    k = np.asarray(m.filter(ImageFilter.GaussianBlur(FEATHER))).astype(float)[..., None] / 255
    return np.where(k > 0, a * (1 - k) + fill * k + 0.5, src).clip(0, 255).astype(np.uint8)


def to_oklab(rgb):
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    return np.cbrt(lin @ _M1.T) @ _M2.T


def from_oklab(lab):
    lin = ((lab @ np.linalg.inv(_M2).T) ** 3 @ np.linalg.inv(_M1).T).clip(0, 1)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)


def to_hsv(rgb):
    v = rgb.max(-1)
    c = v - rgb.min(-1)
    d = np.maximum(c, 1e-9)
    r, g, b = np.moveaxis(rgb, -1, 0)
    h = np.where(v == r, (g - b) / d % 6, np.where(v == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return h, c / np.maximum(v, 1e-9), v


def from_hsv(h, s, v):
    k = (np.array([5, 3, 1]) + h[..., None] / 60) % 6
    return v[..., None] * (1 - s[..., None] * np.clip(np.minimum(k, 4 - k), 0, 1))


def grade(src, variant):
    """Przesunięcie odcienia i nasycenia wg krzywej wariantu; jasność L każdego piksela bez zmian."""
    rgb = src.astype(float) / 255
    guide = to_hsv(gaussian_filter(rgb, (GUIDE, GUIDE, 0)))[0]
    x, hue, sat = np.array(CURVES[variant], float).T
    h, s, v = to_hsv(rgb)
    lab = to_oklab(from_hsv((h + np.interp(guide, x, hue) - guide) % 360, (s * np.interp(guide, x, sat)).clip(0, 1), v))
    lab_src = to_oklab(rgb)
    k = lab_src[..., :1] / np.maximum(lab[..., :1], 1e-6)
    return (from_oklab(lab * k) * 255 + 0.5).clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--wariant", choices=sorted(CURVES), default="A")
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--podglad")
    args = ap.parse_args()
    before = np.asarray(Image.open(SRC).convert("RGB"))
    after = grade(retouch(before), args.wariant)
    Image.fromarray(after).save(args.out, lossless=True, method=6)
    if args.podglad:
        box = (1140, 390, 1380, 560)
        parts = [Image.fromarray(i).crop(box).resize((960, 680), 3) for i in (before, after)]
        sheet = Image.new("RGB", (1930, 680), "#f3d8d8")
        sheet.paste(parts[0], (0, 0))
        sheet.paste(parts[1], (970, 0))
        sheet.save(args.podglad)
