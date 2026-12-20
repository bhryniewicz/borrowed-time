"""Szybki podgląd roboczy: wybrane klatki na tle panelu B (px źródła, x1)."""
import sys, importlib, numpy as np
from PIL import Image
import px as P
import os
PANEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '_wejscie', 'bonus_art', 'panel_B.png')
def bg():
    p = Image.open(PANEL).convert('RGB')
    cx, cy = 433.5, 680.5
    box = (cx - P.AX / P.S, cy - P.AY / P.S, cx + (P.GW - P.AX) / P.S, cy + (P.GH - P.AY) / P.S)
    return np.asarray(p.resize((P.GW, P.GH), Image.BOX, box=box)).copy()
def comp(mod, f, big, base):
    im = base.copy()
    for sfx, L in mod.frame(f, big):
        P.over_rgb(im, P.full(P.to_game(L)))
    return np.repeat(np.repeat(im, 2, 0), 2, 1)
if __name__ == '__main__':
    mod = importlib.import_module(sys.argv[1]); big = sys.argv[2] == '1'
    frames = [int(v) for v in sys.argv[3].split(',')]
    crop = [int(v) for v in sys.argv[4].split(',')] if len(sys.argv) > 4 else None
    base = bg()
    ims = [comp(mod, f, big, base) for f in frames]
    if crop:
        x0, y0, x1, y1 = crop; ims = [i[y0 * 2:y1 * 2, x0 * 2:x1 * 2] for i in ims]
    n = len(ims); cols = min(n, int(sys.argv[5]) if len(sys.argv) > 5 else 4)
    rows = (n + cols - 1) // cols
    h, w = ims[0].shape[:2]
    sh = np.zeros((rows * h, cols * w, 3), np.uint8)
    for i, im in enumerate(ims):
        sh[(i // cols) * h:(i // cols + 1) * h, (i % cols) * w:(i % cols + 1) * w] = im
    Image.fromarray(sh).save('_dbg.png'); print(sh.shape)
