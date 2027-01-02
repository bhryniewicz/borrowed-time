#!/usr/bin/env python3
"""python3 medals.py <raw> – medaliony paska życia wszystkich bossów (28.12.2026, ROBOCZE).

Jedna żelazna oprawa (raw: `node render.mjs <raw> medal`), w okienku głowa wycięta z ilustracji bossa – losowi ze scenek
autora (assets/sprites/v3/boss_splash/), main i mini z plansz `bosscard_*` – rozjaśniona i skontrastowana do 60 px.
Nowy boss = wpis w HEADS + wpis `boss_bar_medal_<id>` w data/assets.json.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

_spec = importlib.util.spec_from_file_location("boss_bar_pack", Path(__file__).with_name("pack.py"))  # `pack` to przepis węzłów
B = importlib.util.module_from_spec(_spec)
sys.path.pop(0)
_spec.loader.exec_module(B)

SPRITES = B.ROOT / "assets/sprites/v3"
PICTURE = {"main": "roj/bosscard_main.png", "mini": "roj/bosscard_mini.png"}
# środek głowy na ilustracji i szerokość wycinka (px pliku); gamma – ile podnieść cienie
HEADS = {
    "boiler_warden": (972, 218, 232, .62), "iron_stoker": (812, 236, 350, .7), "overtime": (916, 238, 270, .66),
    "bell_bailiff": (870, 236, 260, .62), "distiller": (858, 140, 270, .6), "the_clog": (842, 138, 270, .6),
    "triple_seven": (906, 168, 270, .66), "turned_back": (936, 184, 330, .6),
    "storm_wraith": (884, 196, 260, .7), "chain_brute": (894, 190, 300, .6), "censer_priest": (862, 190, 270, .6),
    "main": (967, 212, 270, .6), "mini": (1232, 254, 300, .62)}
SOFT = 1.0
K = .875  # wielkość medalionu względem oprawy ze scene.js


def picture(boss, w, h):
    """Wycinek w proporcji okienka: poziomy rozciągnięte, cienie podniesione, krawędzie wyostrzone."""
    cx, cy, cw, gamma = HEADS[boss]
    ch = cw * h / w
    im = Image.open(SPRITES / PICTURE.get(boss, f"boss_splash/boss_splash_{boss}.png")).convert("RGB")
    x0, y0 = max(0, cx - cw / 2), max(0, cy - ch / 2)
    im = im.resize((w, h), Image.LANCZOS, (x0, y0, x0 + cw, y0 + ch))
    x = np.asarray(im).astype(float) / 255
    lum = x.max(2)
    lo, hi = np.percentile(lum, 2), np.percentile(lum, 99.3)
    t = np.clip((lum - lo) / (hi - lo), 0, 1) ** gamma
    t = t * t * (3 - 2 * t) * .45 + t * .55                      # sylwetka ciemniejsza od tła za nią
    rgb = x / np.maximum(lum, .02)[..., None]                      # sama barwa, jasność z krzywej
    grey = rgb.mean(2, keepdims=True)
    rgb = np.clip(grey + (rgb - grey) * 1.15, 0, None) * (t * .92 + .05)[..., None]
    rgb = np.clip(rgb, 0, 1)
    soft = nd.gaussian_filter(rgb, (SOFT, SOFT, 0))
    return np.clip(rgb + (rgb - soft) * .9, 0, 1) * 255


def medal(raw, boss):
    base = np.asarray(B.P.down(*B.paint(raw, "medal"))).astype(float)
    hole = np.isin(B.P.build(raw, "medal")["mat"], (4,)).astype(float)
    hole = np.asarray(B.P.down(np.repeat(hole[..., None], 3, 2) * 255, np.ones_like(hole))).astype(float)[..., 0] / 255
    pad = ((B.PAD[1] * 2,) * 2, (B.PAD[0] * 2,) * 2)
    base, hole = np.pad(base, (*pad, (0, 0))), np.pad(hole, pad)
    ys, xs = np.where(hole > .02)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    pic = np.zeros((*hole.shape, 3))
    pic[y0:y1, x0:x1] = picture(boss, x1 - x0, y1 - y0)
    edge = nd.distance_transform_edt(hole > .5)                    # cień oprawy na obrazie
    pic *= np.clip(.45 + edge / 9, 0, 1)[..., None]
    base[..., :3] = base[..., :3] * (1 - hole[..., None]) + pic * hole[..., None]
    im = B.shadow(Image.fromarray(base.clip(0, 255).round().astype(np.uint8)))
    return im.resize((round(im.width * K), round(im.height * K)), Image.LANCZOS)


def main():
    raw = Path(sys.argv[1])
    for boss in HEADS:
        im = medal(raw, boss)
        im.save(B.OUT / f"boss_bar_medal_{boss}.png", optimize=True)
        print(boss, im.size)


if __name__ == "__main__":
    main()
