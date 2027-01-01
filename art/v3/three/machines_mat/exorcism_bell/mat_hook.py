"""Znak na dzwonie (krzyż w kole): zimny, ciemny rowek w spoczynku, rozpala się przy uderzeniu serca i stygnie do końca pętli.
Poświata na płaszczu dzwonu w płaskich pasmach; poziomy jak GLOW w starym pack.py."""
import cv2
import numpy as np

GLOW = [1, 1, 4, 3, 3, 2, 2, 1]
ZNAK = ['#3b1820', '#7a1f24', '#b02a28', '#dc4630', '#f6b48c']
LUNA = [(), (), ((5, .35),), ((9, .30), (4, .35)), ((15, .30), (8, .40))]      # (zasięg w px taśmy, krycie)


def farba(img, b, grupy, hx):
    t, i = b['klatka']
    p = GLOW[i] if t == 'work' else 0
    m = grupy['znak']
    if p and m.any():
        d = cv2.distanceTransform((~m).astype(np.uint8), cv2.DIST_L2, 5) / b['K']
        for r, k in LUNA[p]:
            j = (d < r) & grupy['dzwon']
            img[j] = img[j] * (1 - k) + hx('#a8262a') * k
        img[m] = hx(ZNAK[p])
    return img
