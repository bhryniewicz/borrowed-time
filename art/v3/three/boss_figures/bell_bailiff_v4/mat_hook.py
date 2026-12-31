"""Matowy malunek Komornika (../MAT.md, krok 3): różowa łuna na polu tablicy w płaskich pasmach, gasnące światło twarzy.
Położenia w px taśmy od stóp, przyklejone do spoczynku (tablica wisi na plecach i łuna jedzie z nią)."""
import numpy as np

POLE = ['#3f2435', '#5d3547', '#804c5b', '#a36a70']       # brzeg tablicy → światło za głową
SWIATLO = '#8fc55c'
MARTWE = '#1c2620'                                          # zgasła twarz


def farba(img, b, grupy, hx):
    x, y = b['r'][..., 0] * 32, b['r'][..., 1] * 32
    m = grupy['pole']
    if m.any():
        d = np.hypot((x + 6) / 62, (y - 290) / 58) + .03 * np.sin(np.arctan2(y - 290, x + 6) * 3 + 1)
        img[m] = np.stack([hx(c) for c in POLE])[np.searchsorted([.42, .74, 1.06], d[m]).__rsub__(3)]
    z = np.clip(b['HEAT'], 0, 1)
    m = grupy['czaszka']                                    # zielone światło pęknięcia na pysku: dwa płaskie pasma
    d = np.hypot((x + 10) / 15, (y - 254) / 24)
    for r, k in ((1., .30), (.72, .30)):
        j = m & (d < r)
        img[j] = img[j] * (1 - k * z) + hx(SWIATLO) * k * z
    m = grupy['twarz']
    if m.any():
        img[m] = img[m] * z + hx(MARTWE) * (1 - z)
    return img
