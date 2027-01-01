#!/usr/bin/env python3
"""Maski trzech portali ekranu „Co dalej?” (shaders/room_portals.gdshader) dla ilustracji autora – jej samej nie zmienia.
R, G, B = portal lewy, środkowy, prawy (połowa rozdzielczości):
  room_choice_portals_mask.png – wnętrze portalu (miękki brzeg);
  room_choice_portals_near.png – bliskość portalu na zewnątrz (1 przy brzegu, 0 w odległości REACH).
Użycie: python3 art/v3/gen_room_portals.py"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

DIR = Path(__file__).resolve().parents[2] / "assets/sprites/v3/route"
SIZE = (1672, 941)
# obrysy światła w pikselach ilustracji
PORTALS = [
    [(185, 603), (318, 617), (322, 500), (318, 400), (318, 330), (312, 290), (295, 255), (268, 232), (235, 220),
     (205, 224), (175, 240), (148, 266), (132, 295), (130, 330), (125, 380), (115, 430), (108, 480), (108, 517),
     (165, 525), (180, 545)],
    [(540, 648), (688, 662), (692, 560), (690, 420), (688, 385), (672, 350), (645, 322), (610, 310), (575, 318),
     (548, 338), (530, 368), (526, 400), (520, 440), (518, 590), (535, 610)],
    [(872, 675), (972, 682), (976, 600), (970, 470), (966, 440), (950, 405), (930, 380), (905, 369), (880, 378),
     (860, 400), (848, 430), (846, 470), (845, 612), (862, 625)],
]
REACH = 260.0
SOFT = 5.0


def main() -> None:
    inner, near = [], []
    for outline in PORTALS:
        img = Image.new("L", SIZE)
        ImageDraw.Draw(img).polygon(outline, fill=255)
        m = np.asarray(img) > 0
        inner.append(nd.gaussian_filter(m.astype(float), SOFT))
        near.append(np.clip(1.0 - nd.distance_transform_edt(~m) / REACH, 0, 1))
    for name, maps in (("mask", inner), ("near", near)):
        img = Image.fromarray((np.dstack(maps) * 255).round().astype("uint8"))
        img.resize((SIZE[0] // 2, SIZE[1] // 2), Image.LANCZOS).save(DIR / f"room_choice_portals_{name}.png",
                                                                     optimize=True)


if __name__ == "__main__":
    main()
