"""Tło ekranu Alembiku v3: ilustracja autora z 02.01.2027 (wielki kocioł z zieloną kipielą) dopasowana do reszty gry –
tylko barwa, kształty bez zmian: zieleń kipieli i czerwień świec oraz chorągwi przygaszone (autor: „od czerwonego
odchodzimy generalnie"), głębokie cienie lekko w chłodny fiolet. Oryginał bajt w bajt: art/v3/autor/alembik/.
Poprzednie tło z ladą: art/v3/archiwum_alembik_sala_v2/. Ożywienie: art/v3/living_art/gen_alembic_room.py.
Użycie: python3 art/v3/gen_alembic_bg_v3.py [plik wyjściowy]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

from gen_shop_bg_v2 import from_oklab, to_oklab
from gen_sulphur_office import SHADOW, smooth

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/autor/alembik/alembik_sala_autor.png"
OUT = ROOT / "assets/sprites/v3/alembic_room/alembic-room-bg.png"
SIZE = (1920, 1080)
# mnożnik (nasycenia, jasności) pełnej barwy i próg nasycenia (od, do)
GREEN = (0.63, 0.92, 0.02, 0.13)
RED = (0.50, 0.86, 0.015, 0.09)
SHADE = (0.16, 0.30, 0.30, 0.6)  # cień: od L, do L, siła, ile własnej barwy zostaje


def grade(src):
    light, a, b = np.moveaxis(to_oklab(src.astype(float) / 255), -1, 0)
    chroma = gaussian_filter(np.hypot(a, b), 1.5)
    warm = smooth(gaussian_filter(a, 1.5), 0.0, 0.03)  # a > 0: czerwień, a < 0: zieleń
    sat, dim = np.ones_like(light), np.ones_like(light)
    for (k_sat, k_dim, lo, hi), part in ((GREEN, 1 - warm), (RED, warm)):
        m = smooth(chroma, lo, hi) * part
        sat -= m * (1 - k_sat)
        dim -= m * (1 - k_dim)
    a, b = a * sat, b * sat
    lo, hi, strength, keep = SHADE
    dark = (1 - smooth(light, lo, hi)) * strength * (1 - smooth(chroma, 0.03, 0.07))
    a = a * (1 - dark) + (SHADOW[0] + keep * a) * dark
    b = b * (1 - dark) + (SHADOW[1] + keep * b) * dark
    noise = np.random.default_rng(197).uniform(-0.5, 0.5, light.shape)[..., None]
    res = from_oklab(np.stack([light * dim, a, b], -1)) * 255 + 0.5 + noise
    return res.clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    img = Image.open(SRC).convert("RGB").resize(SIZE, Image.LANCZOS)
    Image.fromarray(grade(np.asarray(img))).save(out, optimize=True)
