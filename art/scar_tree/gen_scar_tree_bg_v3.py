#!/usr/bin/env python3
"""Tło Drzewa Blizn v3 (pakiet E8, 09.11.2026) – odtworzenie warstw tła wzorca ScreenScarTree v3 (system designu,
`project/views/ScreenScarTree.html`): wypełnienie #100f12 + filtr SVG `#hide` (plamy `blot`, zmarszczki `creases`,
ziarno `grain` – skóra), 6 emblematów gałęzi (`Perks/hi/scar-emb*.png`, krycie .13, szarość .4, maska radialna
.35→.7) w odległości 396 px od korzenia oraz ciemny pierścień r 1164 (szer. 270, krycie .55).
Świat 720×700 ×3 = 2160×2100 px ekranu; plik w połowie rozdzielczości (1080×1050), w grze `display_scale` 2,
filtr liniowy. Pierścienie przerywane, podziałka i winieta – rysuje ekran (ostre linie).
Użycie: python3 art/scar_tree/gen_scar_tree_bg_v3.py [<katalog Perks/hi paczki v3>]
"""
import sys
import math
import numpy as np
from PIL import Image

OUT = "assets/sprites/scar_tree/scar_tree_bg_v3.png"
HI = sys.argv[1] if len(sys.argv) > 1 else \
    "/Users/bartoszhryniewicz/Downloads/borrowed-time-v3-game/assets/Perks/hi"
S = 0.5                      # skala pliku względem px ekranu
W, H = int(2160 * S), int(2100 * S)
ROOT = (1080 * S, 1050 * S)  # korzeń: świat (360, 350) ×3
rng = np.random.default_rng(7)


def grid_noise(cell_x: float, cell_y: float) -> np.ndarray:
    """Szum wartości: losowa siatka (komórka cell_x × cell_y px) powiększona bikubicznie do W×H, 0..1."""
    gw, gh = max(2, int(math.ceil(W / cell_x)) + 2), max(2, int(math.ceil(H / cell_y)) + 2)
    g = rng.random((gh, gw)).astype(np.float32)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize(
        (int(gw * cell_x), int(gh * cell_y)), Image.BICUBIC)
    return np.asarray(im, dtype=np.float32)[:H, :W] / 255.0


def fractal(cell_x: float, cell_y: float, octaves: int) -> np.ndarray:
    acc = np.zeros((H, W), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        acc += amp * grid_noise(max(1.0, cell_x / 2 ** o), max(1.0, cell_y / 2 ** o))
        tot += amp
        amp *= 0.5
    acc /= tot
    return (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)


def smooth(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# skóra: baza, ciemne plamy (`blot`), poziome włókna/zmarszczki (`creases`), ziarno (`grain`)
base = np.full((H, W), 25.0, np.float32)
lo = fractal(64 * S, 56 * S, 4)
base -= 13.0 * smooth(0.48, 0.66, lo)                       # plamy
mid = fractal(40 * S, 40 * S, 2)
base += 4.0 * (mid - 0.5)
cr = fractal(250 * S, 33 * S, 3)                             # anizotropowe: poziome pasma
fib = 1.0 - smooth(0.0, 0.06, np.abs(cr - 0.5))              # cienkie włókna na zerach
base += 9.0 * fib
cr2 = fractal(160 * S, 10 * S, 2)
base -= 6.0 * (1.0 - smooth(0.0, 0.05, np.abs(cr2 - 0.5)))  # ciemne zmarszczki
grain = rng.random((H, W)).astype(np.float32)
base -= 6.0 * (grain > 0.82)
base += 2.5 * (grain < 0.06)
rgb = np.stack([base * 1.02, base * 0.91, base * 1.04], -1)

# emblematy gałęzi (kąt jak w danych gałęzi: hourglass −90, machines −30, draftsman 30, victims 90, helpers 150,
# gamble 210)
EMB = {"H": -90, "M": -30, "D": 30, "V": 90, "G": 150, "E": 210}
size = int(380 * S)
yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
rr = np.hypot(xx - size / 2, yy - size / 2) / (size / 2)
mask = 1.0 - smooth(0.35, 0.7, rr)
for k, ang in EMB.items():
    em = Image.open(f"{HI}/scar-emb{k}.png").convert("RGB").resize((size, size), Image.LANCZOS)
    e = np.asarray(em, np.float32)
    grey = e.mean(-1, keepdims=True)
    e = e * 0.6 + grey * 0.4
    cx = ROOT[0] + 396 * S * math.cos(math.radians(ang))
    cy = ROOT[1] + 396 * S * math.sin(math.radians(ang))
    x0, y0 = int(round(cx - size / 2)), int(round(cy - size / 2))
    a = (0.13 * mask)[..., None]
    sx0, sy0 = max(0, -x0), max(0, -y0)
    sx1, sy1 = min(size, W - x0), min(size, H - y0)
    if sx1 <= sx0 or sy1 <= sy0:
        continue
    reg = rgb[y0 + sy0:y0 + sy1, x0 + sx0:x0 + sx1]
    rgb[y0 + sy0:y0 + sy1, x0 + sx0:x0 + sx1] = reg * (1 - a[sy0:sy1, sx0:sx1]) + e[sy0:sy1, sx0:sx1] * a[sy0:sy1, sx0:sx1]

# ciemny pierścień (r 1164, szerokość 270 → od r 1029), krycie .55
gy, gx = np.mgrid[0:H, 0:W].astype(np.float32)
d = np.hypot(gx - ROOT[0], gy - ROOT[1]) / S
rgb *= (1.0 - 0.55 * smooth(1026, 1032, d))[..., None]

Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(OUT, optimize=True)
print(OUT, W, H)
