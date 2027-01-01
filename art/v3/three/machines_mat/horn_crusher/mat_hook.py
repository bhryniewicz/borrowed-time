"""Żar pod walcami Kruszarki: dwie płaskie plamy, największe w klatce ciosu (w starej scenie robiło to osobne światło `under`)."""
import numpy as np


def farba(img, b, grupy, hx):
    K, (y, x) = b['K'], np.nonzero(grupy['zar'])
    if not len(x):
        return img
    cx, cy = x.mean() + 41 * K, y.mean() - 13 * K                       # środek gardzieli względem okienka pieca
    Y, X = np.mgrid[:img.shape[0], :img.shape[1]]
    s = .75 + 1.1 * (b['HEAT'] - 1)                                       # 0.75 w spoczynku, 1.3 w ciosie
    d = np.hypot((X - cx) / (33 * K * s), (Y - cy) / (19 * K * s))
    for g, barwy in (('walec', ('#3f1e27', '#6b232b')), ('kolec', ('#6a4249', '#9a4b46'))):
        img[grupy[g] & (d < 1)] = hx(barwy[0])
        img[grupy[g] & (d < .6)] = hx(barwy[1])
    return img
