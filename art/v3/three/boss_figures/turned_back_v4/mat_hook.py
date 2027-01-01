"""Smuga ostrza w ataku: jasna przy kolcu, gaśnie ku ogonowi – trzy płaskie tony wzdłuż śladu (b['c'][..., 0] = u pasa)."""
import numpy as np


def farba(img, b, grupy, hx):
    k = grupy['smuga']
    if k.any():
        u = b['c'][..., 0][k]
        img[k] = np.stack([hx(c) for c in ('#f8c9b8', '#d9808a', '#8f4358')])[np.digitize(u, (.16, .44))]
    return img
