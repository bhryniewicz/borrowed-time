#!/usr/bin/env python3
"""Krąg światła latarni na posadzce (boss 1): blask z cieniami prętów klatki, malowany pędzlem z ../kit/paint.py.
python3 pool.py <plik png>  – 640 px = średnica kręgu 2 x promień + margines (MARGIN)."""
import sys, os, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../kit'))
from paint import noise, brush, ss, gb
from PIL import Image
N, MARGIN, BARS = 640, 1.12, 6
y, x = np.mgrid[0:N, 0:N].astype(np.float32); x = (x / N * 2 - 1) * MARGIN; y = (y / N * 2 - 1) * MARGIN
r = np.hypot(x, y); th = np.arctan2(y, x)
n1 = noise(x * 2 + 9, y * 2 + 9, .8, 5); n2 = noise(x * 3 + 9, y * 3 + 9, .35, 6)
rr = r + (n1 - .5) * .07                                              # brzeg ręką, nie cyrklem
k = np.cos(th * BARS) * .5 + .5
bar = ss(.90, .995, k + (n2 - .5) * .10) * ss(.16, .42, rr)            # cienie prętów
ring = np.exp(-((rr - .52) / .035)**2) * .35                          # cień obręczy klatki
light = (.30 + .55 * ss(1.0, .1, rr) + .38 * np.exp(-(r / .28)**2) + .22 * np.exp(-((rr - .955) / .040)**2))
light *= (1 - .62 * bar) * (1 - ring) * (.72 + .56 * n1 * (.6 + .8 * n2))
a = np.clip(light * ss(1.0, .965, rr), 0, 1)
t = np.clip(a * 1.15, 0, 1)[..., None]
deep, mid, hot = (np.array(c, np.float32) for c in ([.07, .24, .20], [.22, .62, .34], [.72, .97, .58]))
rgb = np.where(t < .55, deep + (mid - deep) * t / .55, mid + (hot - mid) * (t - .55) / .45)
A = np.clip(a * .95, 0, .85)[..., None]
s = brush(np.dstack([rgb * A, A]).astype(np.float32), x * 5, y * 5)
al = np.clip(s[..., 3:], 0, 1); out = np.dstack([np.clip(s[..., :3] / np.maximum(al, .02), 0, 1), al * (al > .02)])
Image.fromarray((out * 255).round().astype(np.uint8)).save(sys.argv[1], optimize=True)
