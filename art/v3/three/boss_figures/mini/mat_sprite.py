#!/usr/bin/env python3
"""python3 -B mat_sprite.py <wynik sdf.py> – sprite spoczynkowy mini-bossa z idle_00, rozciągnięty na pełne płótno jak dotychczasowy
(z wysokości jego obrysu figure_tape.gd liczy skalę taśm). Uruchom po `_mat/tasmy.py mini <wynik> --gra`, potem import Godota."""
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
F = os.path.abspath(HERE + '/../../../../..') + '/assets/sprites/v3/cellar/boss_mini.png'
im = Image.open(sys.argv[1] + '/kl/idle_00.png')
a = np.asarray(im.crop(im.getbbox())).astype(np.float32)
a[..., :3] *= a[..., 3:] / 255
b = cv2.resize(a, Image.open(F).size, interpolation=cv2.INTER_AREA)
b[..., :3] /= np.maximum(b[..., 3:] / 255, 1e-3)
o = np.clip(b, 0, 255).round().astype(np.uint8)
for y in (0, -1):
    o[y, int(o[y, :, 3].argmax()), 3] = max(o[y, :, 3].max(), 2)
Image.fromarray(o).save(F)
print(Image.open(F).getbbox())
