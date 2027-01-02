"""Cyferblat Tykacza (../README.md): cztery kreski, dwie wskazówki, pęknięcia i wyrwa z żarem; od klatki 3 `die` zostaje pusta komora z resztkami szkła.
Położenia w px obrysu sprite'a (jak w figure.js), przyklejone do spoczynku, więc rysunek jedzie i obraca się z ciałem."""
import numpy as np

CX, CY, R = 84, 66, 31
TUSZ, KOMORA, KOMORA2 = '#2a2530', '#231b22', '#3d2a28'
ZAR = ['#a8541f', '#f09a3c', '#ffe29a']
PEK = [[(74, 76), (84, 71), (96, 76), (108, 88)], [(74, 76), (62, 64), (55, 62)], [(96, 76), (110, 64)]]
WYRWA = [(54, 78), (66, 74), (76, 76), (81, 86), (78, 99), (62, 94)]
ATAK = [(-62, .35), (-84, .5), (-62, .7), (-20, 1), (28, 1), (-40, .6)]
CHOD = (1, .75, .5, .3)


def stan(t, k):
    """(kąt dużej wskazówki od godziny 12, siła żaru, 0…1 ile żaru w pęknięciach)"""
    if t == 'attack':
        return *ATAK[k], 0
    if t == 'walk':
        return -62 + 10 * (k % 2), CHOD[k % 4], 0
    if t == 'die':
        return -62 + 40 * k, 1.25, (.4, .7, 1)[min(k, 2)]
    if t == 'hit':
        return (-84, -50, -62)[k], (1, .8, .6)[k], 0
    return (-62, -62, -62, -62, -62, -62, -46, -52, -52, -52, -52, -52)[k], (.5, .75, 1, 1, .75, .5)[k % 6], 0


def odc(x, y, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    s = np.clip(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(x - a[0] - s * dx, y - a[1] - s * dy), s


def wielokat(x, y, p):
    o = np.zeros(x.shape, bool)
    for (ax, ay), (bx, by) in zip(p, p[1:] + p[:1]):
        o ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay + 1e-9) + ax)
    return o


def farba(img, b, grupy, hx):
    X, Y, kl = b['r'][..., 0] * 32 + 90, 227 - b['r'][..., 1] * 32, b['klatka']
    m = grupy['mosiadz']                                     # pęknięcie na każdym dzwonie
    if m.any():
        x, y = X[m], Y[m]
        d = np.min([odc(x, y, *p)[0] for p in (((46, 12), (51, 19)), ((51, 19), (47, 25)), ((88, 3), (84, 9)), ((84, 9), (89, 15)))], 0)
        img[m] = np.where((d < 1.3)[:, None], hx(TUSZ), img[m])
    m = grupy['tarcza']
    if not m.any():
        return img
    x, y = X[m], Y[m]
    c, r, a = img[m], np.hypot(x - CX, y - CY), np.arctan2(y - CY, x - CX)
    kat, zar, gor = stan(*kl)
    ember = lambda c, ex, ey, s: [c := np.where(((np.hypot(x - ex, y - ey) * (1 + .12 * np.sin(5 * np.arctan2(y - ey, x - ex)))) < q * s)[:, None], hx(h), c) for q, h in zip((10.5, 7.5, 4.2), ZAR)][-1]
    if kl[0] == 'die' and kl[1] >= 3:                        # tarcza poszła w drzazgi: zęby szkła przy obręczy, w środku komora z żarem
        zab = R - 2.5 - 7 * np.abs(((a / (2 * np.pi) * 9 + .2) % 1) - .5) * 2 - 3 * np.sin(a * 2 + 1)
        c = np.where((r < zab + 2.2)[:, None], hx(TUSZ), c)
        c = np.where((r < zab)[:, None], hx(KOMORA), c)
        c = np.where((r < zab - 8)[:, None], hx(KOMORA2), c)
        img[m] = ember(c, CX, CY, (1.7, 1.25, 1.0, .75, .55, .4)[kl[1] - 3])
        return img
    for k in range(4):                                       # kreski 12, 3, 6, 9
        u, v = np.cos(k * np.pi / 2), np.sin(k * np.pi / 2)
        d, _ = odc(x, y, (CX + u * 21, CY + v * 21), (CX + u * 26, CY + v * 26))
        c = np.where((d < 2.5)[:, None], hx(TUSZ), c)
    for p in PEK:
        d = np.min([odc(x, y, *q)[0] for q in zip(p, p[1:])], 0)
        c = np.where((d < 1.2 + 1.7 * gor)[:, None], hx(ZAR[1] if gor else '#6d5a50'), c)
        if gor > .6:
            c = np.where((d < 1.1 * gor)[:, None], hx(ZAR[2]), c)
    w = wielokat(x, y, WYRWA)
    c = np.where(w[:, None], hx(KOMORA), c)
    e = ember(c, 69, 86, .55 + .5 * zar)
    c = np.where(w[:, None], e, c)
    for deg, dl, gr in ((40, 15, 3), (kat, 23, 2.7)):        # mała stoi, duża skacze
        k = np.radians(deg - 90)
        d, s = odc(x, y, (CX - 3 * np.cos(k), CY - 3 * np.sin(k)), (CX + dl * np.cos(k), CY + dl * np.sin(k)))
        c = np.where((d < gr * (1 - .45 * s))[:, None], hx(TUSZ), c)
    img[m] = np.where((r < 4.2)[:, None], hx(TUSZ), c)
    return img
