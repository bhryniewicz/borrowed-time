"""Światło Generatora Pieczęci: żar w szklanym walcu, pieczęć na stole i znak na głowicy. Siły (heat, turn, mark, seal)
z frames.json starej sceny – te same chwile co w dawnym pack.py. Miejsca liczone z położenia spoczynkowego, więc żar jedzie z suwakiem."""
import json
import os

import numpy as np

POZY = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/../../roj_25_12/trap_v3_seal_generator/frames.json'))
ZAR = ('#6a151b', '#97191b', '#bf2823', '#d9432e', '#ee7446', '#f6c39a')


def farba(img, b, grupy, hx):
    f = POZY['%s_%d' % b['klatka']]
    x, y, t, c = b['r'][..., 0] * 32 - 2.5, b['r'][..., 1] * 32, 2 * np.pi * f['turn'], [hx(k) for k in ZAR]
    # szkło: ciemne ścianki, słup żaru od dołu; poziom rośnie, gdy prasa się ładuje
    m = grupy['szklo']
    if m.any():
        u, v = x / 21, (y - 101) / 42                                      # -1…1 w poprzek, 0…1 w górę
        img[m] = c[1]
        for k, szer, wys in ((2, .8, .80), (3, .64, .52), (4, .46, .28), (5, .28, .12)):
            top = wys + .1 * f['heat'] - .22 * (u / szer) ** 2 + .035 * np.sin(4 * u + t + k)
            img[m & (np.abs(u) < szer) & (v < top)] = c[k]
        img[m & (np.abs(u) > .87)] = c[0]
    # pieczęć na stole: pierścień i krzyż; świeżo odbita świeci cała i stygnie
    m, s = grupy['pieczec'], f.get('seal', 0)
    if m.any():
        q, w = x / 34, (y - 65) / 8.4
        r = np.hypot(q, w)
        if s:
            img[m] = c[4 if s > 6 else 2]
        img[m & ((r > .70) & (r < .96) | (np.abs(q) < .085) & (r < .8) | (np.abs(w) < .17) & (r < .8))] = c[{0: 2, 5: 4}.get(s, 5)]
    # błysk uderzenia: dwa płaskie tony, jasny przy stole, pomarańczowe języki
    m = grupy['blysk']
    if m.any():
        img[m] = c[4]
        img[m & ((b['m'] == 10) | (y < 62 - .22 * np.abs(x) + 2 * np.sin(x / 3)))] = c[5]
    img[grupy['iskra']] = c[4]
    img[grupy['znak']] = c[{3: 2, 4: 3, 5: 4, 6: 4, 7: 5}[f.get('mark', 3)]]
    return img
