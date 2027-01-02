#!/usr/bin/env python3
"""Efekty Aniołów w macie (płaskie tony, ciemny kontur, narzędzia z censer_priest_v4/mat_fx.py): kłęby siarki, ikona
chmury, ikona płomienia, tarcza polisy. python3 efekty.py <katalog wyników> | --gra   (--gra: też wpisy w data/assets.json
pod blokadą z LOCK). Kontur kłębów rysuje gra (scripts/ui/boss_fx/angel_sulphur.gd)."""
import fcntl
import json
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
sys.path.insert(0, HERE + '/../censer_priest_v4')
import mat_fx as M  # noqa: E402

w, kolo, znak, S, XX, YY = M.w, M.kolo, M.znak, M.S, M.XX, M.YY
SIARKA = ('#4a3d1c', '#7d682c', '#a88f45')  # cień, środek, światło
LEWO = XX * 96 / S < 46


def chmura():
    kule = kolo(30, 54, 20) | kolo(50, 40, 24) | kolo(68, 56, 19) | (kolo(48, 64, 34, 14))
    gora = kolo(44, 32, 16, 12) | kolo(24, 48, 11, 9) | kolo(63, 48, 10, 8)
    dol = kule & ~(kolo(26, 48, 20) | kolo(46, 34, 24) | kolo(64, 50, 19) | kolo(46, 56, 32, 12))
    krople = kolo(26, 86, 5) | kolo(48, 89, 5) | kolo(70, 86, 5)
    return znak([(kule, '#a8893a', True), (dol, '#6d5623', False), (gora & kule, '#d9bd66', False), (krople, '#a8893a', True)], 44)


def plomien():
    z = w((50, 6), (60, 22), (74, 38), (78, 58), (70, 78), (54, 90), (38, 89), (22, 76), (18, 56), (26, 42), (34, 50), (36, 30))
    s = w((48, 42), (60, 56), (62, 70), (52, 83), (40, 82), (32, 70), (36, 58), (42, 62))
    return znak([(z, '#c98a34', True), (z & LEWO & ~s, '#e0ab54', False), (s, '#ffe3a0', False)], 44)


def tarcza():
    t = w((48, 8), (82, 20), (80, 52), (68, 74), (48, 89), (28, 74), (16, 52), (14, 20))
    srodek = w((48, 18), (73, 27), (71, 50), (62, 67), (48, 78), (34, 67), (25, 50), (23, 27))
    gwiazda = w((48, 26), (53, 43), (68, 48), (53, 53), (48, 70), (43, 53), (28, 48), (43, 43))
    return znak([(t, '#8fa3c4', True), (t & ~LEWO, '#5f7091', False), (srodek, '#2f62a6', False), (srodek & ~LEWO, '#244b82', False),
                 (gwiazda, '#e6eefc', False)], 42)


OBRAZY = dict(angel_sulphur_smoke=(lambda: np.hstack([M.klab(11 * k + 5) for k in range(M.N)]), 6, 'Postacie', 'kłęby chmury siarki bez konturu (kontur chmury rysuje skrypt)'),
              angel_sulphur_icon=(chmura, 1, 'Interfejs', 'chmura siarki: zapowiedź przed PLAY i zdanie w walce'),
              angel_sulphur_icon_burn=(plomien, 1, 'Interfejs', 'płonąca siarka: zaklęcie spala chmurę'),
              angel_nimbus_icon=(tarcza, 1, 'Interfejs', 'tarcza polisy: zapowiedź i znak nad ubezpieczonym stworem'))


def manifest(wpisy):
    p = ROOT + '/data/assets.json'
    with open(os.environ.get('LOCK', p + '.lock'), 'w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        src = open(p).read()
        for e in wpisy:
            if f'"id": "{e["id"]}"' in src:
                continue
            i = src.index('      "id": "boss_fx_censer_priest_icon"')
            i = src.rindex('    {', 0, i)
            blok = '\n'.join('    ' + x for x in json.dumps(e, ensure_ascii=False, indent=2).split('\n'))
            src = src[:i] + blok + ',\n' + src[i:]
        json.loads(src)
        open(p, 'w').write(src)


if __name__ == '__main__':
    gra = sys.argv[1] == '--gra'
    d = ROOT + '/assets/sprites/v3/boss_fx' if gra else sys.argv[1]
    M.DYM = [M.rgb(h) for h in SIARKA]
    wpisy = []
    for n, (f, kl, kat, opis) in OBRAZY.items():
        a = np.uint8(np.clip(f() + .5, 0, 255))
        cv2.imwrite(f'{d}/boss_fx_{n}.png', a[..., [2, 1, 0, 3]])
        wpisy.append(dict(id=f'boss_fx_{n}', file=f'assets/sprites/v3/boss_fx/boss_fx_{n}.png', size=[a.shape[1], a.shape[0]], scale=1, display_scale=1, frames=kl,
                          category=kat, status='placeholder', filter='linear', source='art/v3/three/boss_figures/angels_fx/efekty.py (02.01.2027 – ROBOCZE)', note=opis))
    if gra:
        manifest(wpisy)
