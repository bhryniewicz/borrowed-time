"""Pomocnik roboczy: arkusz wybranych klatek taśmy na ciemnym tle."""
import sys; sys.dont_write_bytecode = True
import numpy as np
from PIL import Image
def sheet(frames, path, cols=4, k=2, bg=(34, 30, 40), idx=None):
    if idx is not None: frames = [frames[i] for i in idx]
    h, w = frames[0].shape[:2]; rows = (len(frames) + cols - 1) // cols
    S = np.zeros((rows * (h + 2), cols * (w + 2), 3), np.uint8); S[:] = (70, 20, 70)
    for i, f in enumerate(frames):
        al = f[..., 3:4] / 255.0; im = (f[..., :3] * al + np.array(bg) * (1 - al)).astype(np.uint8)
        y, x = (i // cols) * (h + 2), (i % cols) * (w + 2); S[y:y + h, x:x + w] = im
    Image.fromarray(S.repeat(k, 0).repeat(k, 1)).save(path); print(path, S.shape[1] * k, S.shape[0] * k)
