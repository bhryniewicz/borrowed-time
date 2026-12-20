"""Szybki podgląd roboczy jednej komórki w rozdzielczości źródła: python3 dbg.py big_blood 9 12 16 24"""
import sys, numpy as np
from PIL import Image
import gen as G
sym = sys.argv[1]; frs = [int(x) for x in sys.argv[2:]]
pan = np.asarray(Image.open(G.ART + "/panel_B.png").convert("RGB")).astype(np.float32)
bg = np.zeros((G.LH * 3, G.LW * 3, 3), np.float32) + 20
y0, x0 = G.OY, G.OX
h = min(G.LH * 3, pan.shape[0] - y0); w = min(G.LW * 3, pan.shape[1] - x0)
bg[:h, :w] = pan[y0:y0 + h, x0:x0 + w]
out = []
for f in frs:
    b, o = G.KITS[sym]["win"](f)
    im = bg.copy()
    for l in (b, o):
        a = l[..., 3:4] / 255.0; im = im * (1 - a) + l[..., :3] * a
    out.append(im[30:700, 120:590])
Image.fromarray(np.clip(np.hstack(out), 0, 255).astype(np.uint8)).save(G.TMP + "/dbg_%s.png" % sym)
