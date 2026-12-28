#!/usr/bin/env python3
"""Farba z ilustracji autora do rzutu na bryłę: python3 tekstura.py <boss_5.png> <farba.png>
Poza obrysem postaci i w miejscu kolby kolory są dociągnięte z najbliższego płaszcza, żeby tło nie weszło na bryłę."""
import sys
import cv2
import numpy as np
from scipy import ndimage as nd

FIG = [(838, 45), (875, 45), (895, 85), (940, 95), (925, 125), (935, 200), (985, 255), (1030, 310), (1075, 400), (1095, 455),
       (1150, 520), (1225, 575), (1285, 605), (1300, 640), (1300, 680), (1285, 670), (1262, 625), (1255, 680), (1238, 640),
       (1215, 650), (1195, 600), (1150, 570), (1160, 680), (1200, 800), (1255, 880), (560, 880), (600, 780), (590, 660),
       (575, 640), (565, 560), (530, 520), (530, 400), (500, 330), (462, 280), (455, 215), (475, 175), (505, 160), (490, 195),
       (525, 195), (505, 225), (540, 225), (525, 262), (530, 305), (570, 360), (600, 340), (640, 285), (700, 235), (765, 185),
       (780, 120), (800, 70)]
im = cv2.imread(sys.argv[1]).astype(np.float32)
im = im[:, :, :3]
h, w = im.shape[:2]
m = np.zeros((h, w), np.uint8)
cv2.fillPoly(m, [np.array(FIG, np.int32) * 1], 1)
m = cv2.erode(m, np.ones((5, 5), np.uint8))
near = cv2.distanceTransform(m, cv2.DIST_L2, 5) < 34
m[near & (cv2.GaussianBlur(im, (0, 0), 2).max(2) > 50)] = 0  # prześwity tła przy obrysie
m = cv2.erode(m, np.ones((3, 3), np.uint8))
cv2.ellipse(m, (920, 495), (155, 200), 0, 0, 360, 0, -1)
cv2.rectangle(m, (855, 140), (905, 300), 0, -1)
i = nd.distance_transform_edt(m == 0, return_distances=False, return_indices=True)
f = im[i[0], i[1]]
soft = cv2.GaussianBlur(f, (0, 0), 9)
f = np.where(m[..., None] > 0, f, soft)
# wyrównanie plam: zostaje robota pędzla i barwa, znika światło namalowane na ilustracji (część)
low = cv2.GaussianBlur(f, (0, 0), 60)
f = f * (low.mean() / np.maximum(low.mean(2, keepdims=True), 4)) ** 0.55
cv2.imwrite(sys.argv[2], np.clip(f * 2.0, 0, 255).astype(np.uint8))
