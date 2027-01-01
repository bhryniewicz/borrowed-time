#!/usr/bin/env python3
"""Usuwa z taśmy die okruchy dłoni i zębatek mniejsze od najmniejszego kłębu. Przed `--gra`: python3 -B mat_sprzataj.py <wynik>"""
import glob
import sys

import cv2
import numpy as np
from PIL import Image

for f in sorted(glob.glob(sys.argv[1] + '/kl/die_*.png')):
    a = np.array(Image.open(f))
    _, lab, st, _ = cv2.connectedComponentsWithStats((a[..., 3] > 20).astype(np.uint8), connectivity=8)
    male = (st[:, cv2.CC_STAT_AREA] < 110)[lab]
    if male.any():
        a[male] = 0
        Image.fromarray(a).save(f)
        print(f[-10:-4], len(np.unique(lab[male])))
