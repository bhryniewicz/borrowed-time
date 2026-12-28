#!/usr/bin/env python3
"""Faktura pędzla z ilustracji autora: python3 prep.py ILUSTRACJA.png paint.png (kontrast lokalny, bez świateł scenografii)."""
import sys

import cv2
import numpy as np

L = cv2.imread(sys.argv[1]).astype(np.float32).mean(2)
d = cv2.GaussianBlur(L, (0, 0), 1.0) - cv2.GaussianBlur(L, (0, 0), 26)
s = np.sqrt(cv2.GaussianBlur(d * d, (0, 0), 34)) + 1.2
cv2.imwrite(sys.argv[2], np.clip(128 + d / s * 46, 0, 255).astype(np.uint8))
