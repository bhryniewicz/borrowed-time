#!/usr/bin/env python3
"""python3 art/v3/boss_splash/nowi_9_11.py (z katalogu repo) – bossowie losowi 9–11 (02.01.2027): scenka = ilustracja autora bajt w bajt
(boss_splash_<id>_autor.png obok), do tego mapa głębi i medalion paska życia. Oprawa medalionu z gotowego pliku:
okienko to piksele, którymi gotowe medaliony różnią się między sobą (bez renderu sceny three.js)."""
import importlib.util
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
from gen_splash import depth  # noqa: E402

_s = importlib.util.spec_from_file_location("medals", ROOT / "art/v3/three/boss_bar/medals.py")
medals = importlib.util.module_from_spec(_s)
sys.path.insert(0, str(ROOT / "art/v3/three/boss_bar"))
_s.loader.exec_module(medals)

OUT = ROOT / "assets/sprites/v3/boss_splash"
BAR = ROOT / "assets/ui/phase"
FRAMES = ["boiler_warden", "overtime", "the_clog", "triple_seven", "distiller", "bell_bailiff"]
BODY = {  # zgrubny obrys postaci w px ilustracji
    "storm_wraith": [(720, 120), (790, 120), (880, 90), (960, 150), (930, 280), (1000, 300), (980, 400), (1060, 460), (1100, 560),
                     (1220, 580), (1200, 680), (1080, 740), (960, 800), (560, 800), (480, 600), (340, 560), (340, 430), (520, 330),
                     (640, 270), (650, 190)],
    "chain_brute": [(700, 0), (750, 0), (780, 170), (810, 100), (860, 110), (920, 170), (990, 150), (980, 240), (1050, 270),
                    (1030, 380), (1120, 560), (1200, 790), (1040, 740), (1000, 640), (840, 860), (680, 860), (660, 700), (440, 760),
                    (620, 540), (640, 420), (520, 450), (390, 350), (420, 240), (540, 190), (560, 130), (700, 120)],
    "censer_priest": [(790, 70), (880, 70), (950, 150), (940, 270), (1060, 170), (1130, 260), (1110, 500), (1090, 620), (1210, 820),
                      (1080, 860), (400, 840), (440, 700), (290, 600), (420, 560), (440, 490), (620, 380), (680, 220), (730, 130)],
}


def window():
    """Krycie okienka 0–1 wspólne dla wszystkich medalionów."""
    a = np.stack([np.asarray(Image.open(BAR / f"boss_bar_medal_{f}.png").convert("RGBA")).astype(float)[..., :3] for f in FRAMES])
    hole = nd.binary_fill_holes(nd.binary_closing(a.std(0).max(2) > 3, iterations=2))
    lab, n = nd.label(hole)
    return lab == 1 + int(np.argmax(nd.sum(hole, lab, range(1, n + 1))))


def medal(boss, hole):
    im = Image.open(BAR / f"boss_bar_medal_{FRAMES[0]}.png").convert("RGBA")
    base = np.asarray(im).astype(float).copy()
    ys, xs = np.where(hole)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    pic = np.zeros((*hole.shape, 3))
    pic[y0:y1, x0:x1] = medals.picture(boss, int(x1 - x0), int(y1 - y0))
    pic *= np.clip(.45 + nd.distance_transform_edt(hole) / 8, 0, 1)[..., None]
    k = np.clip(nd.gaussian_filter(hole.astype(float), .6), 0, 1)[..., None] * hole[..., None]
    base[..., :3] = base[..., :3] * (1 - k) + pic * k
    return Image.fromarray(base.clip(0, 255).round().astype(np.uint8))


if __name__ == "__main__":
    hole = window()
    print("okienko", hole.sum())
    for boss, pts in BODY.items():
        shutil.copyfile(HERE / f"boss_splash_{boss}_autor.png", OUT / f"boss_splash_{boss}.png")
        cv2.imwrite(str(OUT / f"boss_splash_{boss}_depth.png"), np.uint8(depth(pts) * 255))
        medal(boss, hole).save(BAR / f"boss_bar_medal_{boss}.png", optimize=True)
