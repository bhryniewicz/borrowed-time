"""Matowy malunek Kapelana (../MAT.md, krok 3): oczy i żar kadzielnicy gasną razem z polem `heat` (koniec taśmy `die`)."""
import numpy as np

ZGASLE = {'oczy': '#1a1018', 'zar': '#2c1a1e'}


def farba(img, b, grupy, hx):
    z = float(np.clip(b['HEAT'] * 1.7, 0, 1))
    for n, c in ZGASLE.items():
        m = grupy[n]
        if z < 1 and m.any():
            img[m] = img[m] * z + hx(c) * (1 - z)
    return img
