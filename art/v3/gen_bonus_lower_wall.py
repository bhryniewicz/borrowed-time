#!/usr/bin/env python3
"""Zwykły mur pod zegarem w panelu bonusu (autor 24.12.2026: „wstaw po prostu zwykłą ścianę”) – ROBOCZE.

Zasłania kieszeń liczników i łuki zakładek ramy bonusowej (ReelBonusLower). Cegły w czterech barwach samej ramy
(side-panel-top/bottom), z tą samą ciemną spoiną, obłymi rogami i plamami. Rząd = ROW px; gra powtarza dwa pierwsze
rzędy, gdy panel jest wyższy niż 1080 (jak pas `side-panel-fill`). Losowość ze stałego ziarna.

  python3 art/v3/gen_bonus_lower_wall.py  → assets/ui/side_panel/bonus/lower_wall.png ; potem godot --headless --import"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/side_panel/bonus/lower_wall.png"
W, TOP, BOTTOM = 519, 694, 1050           # px panelu: od belki pod zegarem do posadzki
ROW, FIRST, ROWS, GAP = 60, 700, 5, 5     # rzędy cegieł od y FIRST
X0, X1 = 111, 411                         # cegły między filarami
FOOT, FX0, FX1 = 1003, 127, 393           # niski rząd przy posadzce, między cokołami filarów
MORTAR, DARK, MID, RED = [(13, 12, 15), (42, 21, 23), (58, 20, 22), (110, 23, 25)]
R = np.random.default_rng(2712)
yy, xx = np.mgrid[TOP:BOTTOM, 0:W].astype(np.float32)


def noise(s):
    n = blur(R.standard_normal(xx.shape), s)
    return n / n.std()


soft, grain, rough = noise(9), noise(1.5), noise(2.2)
im = np.full((*xx.shape, 3), MORTAR, np.uint8)


def brick(x0, y0, x1, y1, lit):
    """Obły prostokąt o poszarpanym brzegu: plamy dwóch czerwieni, jaśniejsza górna krawędź, czarne wżery."""
    cx, cy, r = (x0 + x1) / 2, (y0 + y1) / 2, 5
    qx, qy = np.abs(xx - cx) - (x1 - x0) / 2 + r, np.abs(yy - cy) - (y1 - y0) / 2 + r
    d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r + rough * 0.8
    m = d < 0
    tone = soft * 0.55 + grain * 0.75 + lit - np.clip((yy - cy) / (y1 - y0), -0.5, 0.5) * 0.9
    tone -= np.clip(d + 7, 0, 7) * 0.16               # ku brzegom ciemniej
    im[m] = DARK
    im[m & (tone > 0)] = MID
    im[m & (yy < y0 + 4.5) & (yy > y0 + 1) & (grain + soft * 0.6 + lit > 1.35)] = RED
    im[m & (d > -4) & (grain < -2.0)] = MORTAR


for k in range(ROWS):
    edges = [X0, X0 + 76, X0 + 151, X0 + 224, X1] if k % 2 == 0 else [X0, X0 + 41, X0 + 114, X0 + 188, X0 + 263, X1]
    edges = [e if i in (0, len(edges) - 1) else e + int(R.integers(-5, 6)) for i, e in enumerate(edges)]
    for a, b in zip(edges, edges[1:]):
        brick(a + GAP / 2, FIRST + k * ROW, b - GAP / 2, FIRST + (k + 1) * ROW - GAP, R.uniform(-0.45, 0.35))
foot = [FX0, FX0 + 68, FX0 + 134, FX0 + 199, FX1]
for a, b in zip(foot, foot[1:]):
    brick(a + GAP / 2, FOOT, b - GAP / 2, 1046, R.uniform(0.0, 0.4))

# przezroczyste tam, gdzie zostają filary, ich kapitele i cokoły, belka pod zegarem i posadzka
a = np.zeros(xx.shape, bool)
for y0, y1, x0, x1 in [(TOP, 843, 104, 416), (843, 879, 111, 411), (879, 961, 106, 417), (961, 1001, 108, 413),
                       (1001, 1048, 125, 395)]:
    a[y0 - TOP:y1 - TOP, x0:x1] = True
Image.fromarray(np.dstack([im, a.astype(np.uint8) * 255])).save(OUT, optimize=True)
print(OUT, im.shape[1::-1])
