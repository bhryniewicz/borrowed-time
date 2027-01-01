"""Zegar Pokuty: przy łukach prądu (work 5–7) cewka, kula i soczewki jaśnieją, a góra hełmu łapie jeden płaski niebieski ton."""
import cv2
import numpy as np

SWIATLO = {('work', 4): .15, ('work', 5): .45, ('work', 6): 1., ('work', 7): .45}


def farba(img, b, grupy, hx):
    s = SWIATLO.get(tuple(b['klatka']), 0)
    if not s:
        return img
    for n in ('cewka', 'prad', 'szklo'):
        m = grupy[n]
        img[m] += (hx('#b9dbf7') - img[m]) * (.5 if n == 'prad' else .38) * s
    luk = grupy['luk'] | grupy['cewka']
    L = cv2.GaussianBlur(luk.astype(np.float32), (0, 0), img.shape[0] / 240 * 7)
    bok = (L > .16) & ~luk & ~grupy['prad'] & (grupy['szafa'] | grupy['obrecze'] | grupy['kosc'])
    img[bok] += (hx('#5c97d2') - img[bok]) * .42 * s
    return img
