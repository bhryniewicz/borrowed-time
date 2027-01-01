"""Ładunek w szkłach Generatora: płaskie kręgi światła idą czasza → soczewka 1 → soczewka 2 → wylot (kolejność i klatki z dawnego pack.py),
cewka i kondensator niebieszczeją z ładunkiem. Woła to boss_figures/_mat/mat_look.py."""
import numpy as np

WORK = dict(czasza=[.35, .6, .85, 1, 1, 1, .7, .4], soczewka1=[.2, .15, .4, .8, 1, 1, .75, .45], soczewka2=[.25, .1, .1, .4, .9, 1, .8, .5],
            wylot=[.3, .1, .1, .2, .7, 1, 1, .6], rura=[.25, .45, .7, .9, 1, .5, .2, .1], cewka=[.15, .35, .55, .75, .95, 1, .5, .2])
IDLE = dict(czasza=[.2, .4, .3, .2, .2, .2], soczewka1=[.15, .15, .4, .25, .15, .15], soczewka2=[.15, .15, .25, .45, .25, .15],
            wylot=[.3, .3, .3, .5, .8, .5], rura=[.15, .15, .3, .45, .3, .15], cewka=[0, 0, 0, .12, 0, 0])
ZIMNE, VOLT, JASNE, KOSC = '#1d3350', '#3c74b4', '#74a8dc', '#ddd8d2'


def farba(img, b, grupy, hx):
    t, i = b['klatka']
    T = WORK if t == 'work' else IDLE
    y, x = np.mgrid[:img.shape[0], :img.shape[1]].astype(np.float32)
    for n in ('czasza', 'soczewka1', 'soczewka2', 'wylot'):
        k, g = grupy[n], T[n][i]
        if not k.any():
            continue
        ys, xs = y[k], x[k]
        cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
        rx, ry = (xs.max() - xs.min()) / 2 + 1, (ys.max() - ys.min()) / 2 + 1
        d = np.hypot((xs - cx) / rx, (ys - cy) / ry)
        c = np.repeat(hx(ZIMNE)[None], len(d), 0)
        c[d < .55 + .5 * g] = hx(VOLT)
        c[d < 1.0 * g - .2] = hx(JASNE)
        c[d < 1.0 * g - .58] = hx(KOSC)
        if n.startswith('socz') and g < .7:                                # odblask szkła: jeden sierp od góry-lewej
            s = (d > .62) & (d < .8) & ((xs - cx) / rx + (ys - cy) / ry < -.55)
            c[s] = hx(JASNE)
        img[k] = c
    k, g = grupy['rura'], T['rura'][i]                                     # kondensator: słup światła rośnie od dołu
    if k.any():
        ys, xs = y[k], x[k]
        h, w = (ys.max() - ys) / (np.ptp(ys) + 1), np.abs(xs - (xs.min() + xs.max()) / 2) / (np.ptp(xs) / 2 + 1)
        c = np.repeat(hx(ZIMNE)[None], len(h), 0)
        c[h < .35 + .7 * g] = hx(VOLT)
        c[(h < .1 + .85 * g) & (w < .5)] = hx(JASNE if g < .8 else KOSC)
        img[k] = c
    k, g = grupy['cewka'], T['cewka'][i]
    lum = img[k].max(1, keepdims=True)
    img[k] = img[k] * (1 - g) + (hx(VOLT) * (.55 + lum * 1.5)).clip(0, 1) * g
    return img
