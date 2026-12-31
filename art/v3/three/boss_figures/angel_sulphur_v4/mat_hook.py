"""Anioł Siarki, matowy wygląd: klapy to kilkadziesiąt krótkich blaszek – każda dostaje jeden płaski ton (listwa ciemna, rama jasna), żeby skrzydło było jedną spokojną płytą.
Wyrzucony żar: trzy tony od brzegu do środka chmury, niezależnie od siły żaru – przy ciosie nie zlewa się w jedną żółtą plamę."""
import cv2
import numpy as np

RAMA, LISTWA = '#7b626d', '#4b3a48'
KLAPY = ((59, 102), (125, 168), (189, 232), (253, 296))                    # pierwsza listwa, nasada; pierwsze 12 numerów = listwy


def farba(img, b, grupy, hx):
    p, k = b['part'], grupy['klapy']
    for a, z in KLAPY:
        img[k & (p >= a) & (p < a + 12)] = hx(LISTWA)
        img[k & (p >= a + 12) & (p <= z)] = hx(RAMA)
    z = grupy['zar']
    if z.any():
        d = cv2.distanceTransform(z.astype(np.uint8), cv2.DIST_L2, 5) / b['K']      # px taśmy od brzegu
        d = cv2.GaussianBlur(d, (0, 0), 1.5 * b['K'])
        for t, c in ((-1, '#d03c30'), (6.5, '#f2703c'), (13, '#ffc478')):
            img[z & (d > t)] = hx(c)
    return img
