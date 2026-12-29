#!/usr/bin/env python3
"""Kamienne tabliczki zaklęć automatu bojowego, wariant a (29.12.2026, autor: „te spele na kamiennych tabliczkach”) –
ROBOCZE. Kształt i barwy jak kamienie zakładek Sklepu / Alembiku (gen_side_panel_tabs.py: ścięte rogi, lico `panel`,
jaśniejszy brzeg od światła), ale malowane miękko, z antyaliasingiem. Do assets/sprites/v3/roj/:
* battle_a_spell_stone.png – kamień z cieniem na murze; 9-patch, brzeg MARGIN px (z cieniem PAD px);
* battle_a_spell_glow.png – białe światło brzegu i poświata (kolor daje gra), ten sam 9-patch;
* battle_a_spell_ready.png – to samo światło w świecącej zieleni (kamień, który można kliknąć; 31.12.2026);
* battle_a_spell_bar.png – pełny pasek ładowania: jasny rdzeń i poświata, 9-patch;
* battle_a_stake.png – płytka stawki: spoczynek, najechana, wybrana (3 komórki).

  python3 art/v3/gen_battle_spell_stones.py ; potem godot --headless --import
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
S = 4                                                      # malowane w 4×, na końcu zmniejszone
PAD = 10                                                   # miejsce na cień i poświatę dookoła kamienia
rng = np.random.default_rng(2912)


def col(n):
    return np.array([int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)], float)


def noise(h, w, s):
    n = gaussian_filter(rng.standard_normal((h, w)), s * S)
    return n / n.std()


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (b - a) * k[..., None]


def shape(w, h, cut, rough):
    """Odległość od brzegu (px gry, dodatnia w środku) kamienia ze ściętymi rogami i nierówną krawędzią."""
    H, W = (h + 2 * PAD) * S, (w + 2 * PAD) * S
    yy, xx = (np.mgrid[0:H, 0:W] + 0.5) / S - PAD
    qx, qy = np.minimum(xx, w - xx), np.minimum(yy, h - yy)
    d = np.minimum(np.minimum(qx, qy), (qx + qy - cut) / 2 ** 0.5)
    return d + rough * (0.55 * noise(H, W, 2.6) + 0.35 * noise(H, W, 7)), xx, yy


def down(rgb, a):
    im = np.dstack([rgb * a[..., None], a * 255])          # zmniejszenie na alfie wstępnie pomnożonej
    h, w = im.shape[0] // S, im.shape[1] // S
    im = im.reshape(h, S, w, S, 4).mean((1, 3))
    al = np.maximum(im[..., 3:] / 255, 1e-4)
    return Image.fromarray(np.dstack([im[..., :3] / al, im[..., 3]]).clip(0, 255).round().astype(np.uint8), "RGBA")


def stone(w, h, cut, light=0.0, bevel=5.0, rough=0.7):
    d, xx, yy = shape(w, h, cut, rough)
    H, W = d.shape
    big, mid, fine = noise(H, W, 13), noise(H, W, 4), noise(H, W, 0.8)
    base = mix(col("panel"), col("ash-light"), np.full((H, W), light))
    k = 0.48 * smooth(-0.2, 1.8, big + 0.5 * mid)          # duże, miękkie plamy zamiast kropek
    rgb = mix(base, col("void-2"), k)
    rgb = mix(rgb, col("ash-light"), 0.20 * smooth(0.7, 2.0, -big + 0.4 * mid))
    rgb = mix(rgb, col("ash-light"), 0.16 * (1 - smooth(0, h * 0.8, yy + xx * 0.25)))  # światło z lewej-góry
    rgb = mix(rgb, col("void"), 0.24 * smooth(h * 0.55, h * 1.05, yy))
    rgb += fine[..., None] * 1.3
    soft = gaussian_filter(d, 1.2 * S)
    gy, gx = np.gradient(soft * S)
    lit = np.clip(gx * 0.55 + gy * 0.85, -1, 1)            # strona brzegu zwrócona do światła
    edge = 1 - smooth(bevel * 0.45, bevel, d)
    worn = 0.65 + 0.35 * smooth(-1.2, 0.8, mid)
    rgb = mix(rgb, col("ash-light") * 1.4, edge * np.clip(lit, 0, 1) * 0.85 * worn)
    rgb = mix(rgb, col("void"), edge * np.clip(-lit, 0, 1) * 0.75)
    rgb = mix(rgb, col("void-deep"), 0.35 * np.exp(-((d - bevel - 1.2) / 1.1) ** 2))
    rgb = mix(rgb, col("void-deep"), 1 - smooth(0.0, 1.4, d))
    a = smooth(-0.6, 0.6, d)
    shade = np.exp(-np.maximum(-np.roll(d, 2 * S, 0), 0) / 3.2) * 0.85 * smooth(-PAD, -PAD + 4, d)
    al = a + (1 - a) * shade
    return mix(np.broadcast_to(col("void-deep"), rgb.shape), rgb, a / np.maximum(al, 1e-4)), al, d


def crack(rgb, d, pts, depth=0.7):
    """Cienka rysa od krawędzi: łamana, zwęża się do końca."""
    H, W = d.shape
    yy, xx = (np.mgrid[0:H, 0:W] + 0.5) / S - PAD
    best = np.full((H, W), 99.0)
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        (x0, y0), (x1, y1) = p, q
        t = np.clip(((xx - x0) * (x1 - x0) + (yy - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1)
        wide = 1.0 - (i + t) / len(pts)
        best = np.minimum(best, np.hypot(xx - x0 - t * (x1 - x0), yy - y0 - t * (y1 - y0)) / (0.45 + 0.8 * wide))
    k = (1 - smooth(0.3, 1.2, best)) * (d > 0)
    return mix(rgb, col("void-deep"), k * depth)


def save(im, name):
    im.save(OUT / name, optimize=True)
    print(name, im.size)


w, h, cut = 124, 126, 15
rgb, al, d = stone(w, h, cut)
rgb = crack(rgb, d, [(w, 84), (w - 7, 88), (w - 11, 96), (w - 18, 99)])
rgb = crack(rgb, d, [(0, 31), (6, 34), (9, 41), (15, 43)])
save(down(rgb, al), "battle_a_spell_stone.png")

rim = np.exp(-((d - 2.6) / 1.7) ** 2)
inner = 0.42 * np.exp(-np.maximum(d, 0) / 9.0) * (d > 0)
outer = 0.62 * np.exp(-np.maximum(-d, 0) / 4.0) * (d <= 0) * smooth(-PAD, -PAD + 5, d)
g = gaussian_filter(np.maximum(np.maximum(rim, inner), outer), 0.5 * S).clip(0, 1)
save(down(np.full((*g.shape, 3), 255.0), g), "battle_a_spell_glow.png")

# świecąca zieleń jak w rurach Alembiku i w ektoplazmie panelu (GLO w three/panel_bojowy_a2/pack.py)
NEON = [np.array([int(x[i:i + 2], 16) for i in (0, 2, 4)], float) for x in ("4fc247", "9ae88e", "e2fdd8")]


def neon(k):
    """Barwa światła o sile k: poświata → ciało → rdzeń."""
    return mix(mix(np.broadcast_to(NEON[0], (*k.shape, 3)), NEON[1], smooth(0.35, 0.75, k)), NEON[2], smooth(0.8, 1.0, k))


core = np.exp(-((d - 2.6) / 1.5) ** 2)
halo = 0.55 * np.exp(-np.maximum(d, 0) / 11.0) * (d > 0) + 0.8 * np.exp(-np.maximum(-d, 0) / 4.6) * (d <= 0) * smooth(-PAD, -PAD + 5, d)
g = gaussian_filter(np.maximum(core, halo), 0.5 * S).clip(0, 1)
save(down(neon(gaussian_filter(core, 0.4 * S)), g), "battle_a_spell_ready.png")

bw, bh, bp = 28, 10, 9                                      # pasek: szkło 10 px wysokie, poświata bp px
yy, xx = (np.mgrid[0:(bh + 2 * bp) * S, 0:(bw + 2 * bp) * S] + 0.5) / S - bp
bd = np.minimum(np.minimum(xx, bw - xx), np.minimum(yy, bh - yy))
out = np.hypot(np.maximum(np.maximum(-xx, xx - bw), 0), np.maximum(np.maximum(-yy, yy - bh), 0))
body = smooth(-0.3, 0.3, bd)
k = 0.62 + 0.42 * np.exp(-((yy - 3.8) / 1.9) ** 2) * smooth(0.5, 2.5, bd) - 0.16 * smooth(6.5, 9.5, yy)
al = body + (1 - body) * 0.62 * np.exp(-out / 3.0) * smooth(bp, bp - 5, out)
save(down(mix(np.broadcast_to(NEON[0], (*k.shape, 3)), neon(k), body), al), "battle_a_spell_bar.png")

cells = []
for light in (0.0, 0.45, 0.45):
    c, a, d = stone(56, 28, 6, light, 3.0, 0.5)
    if len(cells) == 2:                                    # wybrana: brzeg świeci na zielono, jak gotowe zaklęcie
        c = mix(c, col("grace"), np.exp(-((d - 2.0) / 1.3) ** 2) * 0.95)
        c = mix(c, col("grace-dark"), 0.35 * np.exp(-np.maximum(d, 0) / 5) * (d > 0))
    im = down(c, a)
    cells.append(im.crop((PAD - 2, PAD - 2, im.width - PAD + 2, im.height - PAD + 2)))
sheet = Image.new("RGBA", (cells[0].width * 3, cells[0].height))
for i, c in enumerate(cells):
    sheet.paste(c, (i * c.width, 0))
save(sheet, "battle_a_stake.png")
