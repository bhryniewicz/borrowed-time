#!/usr/bin/env python3
"""Taśmy ataków Maszyn w macie (preset mat_b2, jak bossowie i Maszyny). Opis i kontrakt: ../README.md.
  [THREE_DIR=<pakiet three>] [DALEJ=1] python3 -B _wspolne/tasma.py <klasa>/<efekt> <wynik> [nazwa:0,3 …]   → <wynik>/kl/*.png
  python3 -B _wspolne/tasma.py <klasa>/<efekt> <wynik> --gra          → assets/sprites/v3/machine_attacks/<klasa>/<efekt>_<nazwa>.png
                                                                        i wypisane pola `tapes` do data/machine_attack_fx/
  python3 -B _wspolne/tasma.py <klasa>/<efekt> <wynik> --plansza=<plik.png>   → klatki ×1 i ×3 na tle posadzki
Efekt to katalog z jednym z dwóch źródeł:
  rysuj.py   – energia i płaskie rzeczy: TASMY = {nazwa: dict(n=, fps=, kadr=(w, h), anchor=(x, y), still=)}, klatka(nazwa, i, n) → RGBA 0…1
               w rozdzielczości kadr × farba.S (pomoc: farba.py);
  figure.js + ruch.js + mat.json – bryły three.js w układzie figur bossów (../../boss_figures/MAT.md); w mat.json dodatkowo
               "tasmy": {nazwa: {"n":, "fps":, "anchor":, "still":}}, kadr wspólny."""
import importlib.util
import json
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
MAT = os.path.join(HERE, '../../boss_figures/_mat')
sys.path[:0] = [HERE, MAT]
import farba                    # noqa: E402
import mat_look                 # noqa: E402

KL, EF = sys.argv[1].strip('/').split('/')
KAT, OUT, REST = os.path.join(HERE, '..', KL, EF), os.path.abspath(sys.argv[2]), sys.argv[3:]
GRA = f'assets/sprites/v3/machine_attacks/{KL}'
RYS = os.path.exists(KAT + '/rysuj.py')
if RYS:
    sp = importlib.util.spec_from_file_location('rysuj', KAT + '/rysuj.py')
    R = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(R)
    TASMY = R.TASMY
else:
    CFG = json.load(open(KAT + '/mat.json'))
    W, H = CFG['kadr'][:2]
    TASMY = {t: {'kadr': (W, H), **d} for t, d in CFG['tasmy'].items()}


def plik(t, i):
    return f'{OUT}/kl/{t}_{i:02d}.png'


def render(jobs):
    if RYS:
        for t, i in jobs:
            farba.maly(R.klatka(t, i, TASMY[t]['n'])).save(plik(t, i))
        return
    os.path.isdir(os.environ.get('THREE_DIR', '')) or sys.exit('ustaw THREE_DIR=<pakiet three>')
    px, raw = int(os.environ.get('PX', 128)), OUT + '/raw'
    subprocess.run(['node', MAT + '/bufory.mjs', KAT, raw, *[f'{t}:{i}' for t, i in jobs]], check=True, env={**os.environ, 'PX': str(px)})
    for t, i in jobs:
        o = mat_look.paint(mat_look.z_plikow(f'{raw}/{t}_{i}', W, H, px // 32), CFG, mat_look.preset('mat_b2', CFG))
        Image.fromarray(farba.brzeg(o)).save(plik(t, i))
    shutil.rmtree(raw)


def gra():
    os.makedirs(f'{mat_look.ROOT}/{GRA}', exist_ok=True)
    wpis = {}
    for t, d in TASMY.items():
        (w, h), n = d['kadr'], d['n']
        cols = min(n, d.get('cols', max(1, 4096 // w)))
        P = Image.new('RGBA', (w * cols, h * -(-n // cols)))
        for i in range(n):
            P.paste(Image.open(plik(t, i)), (i % cols * w, i // cols * h))
        f = f'{GRA}/{EF}_{t}.png'
        P.save(f'{mat_look.ROOT}/{f}', optimize=True)
        wpis[f'{EF}_{t}'] = {'texture': 'res://' + f, 'frame_w': w, 'frame_h': h, 'frames': n, **({'cols': cols} if cols < n else {}), 'fps': d['fps'],
                             'anchor': list(d['anchor']), 'still': d.get('still', 0), 'scale': d.get('scale', 1), 'filter': 'linear'}
    print(',\n'.join(f'    "{k}": {json.dumps(v, ensure_ascii=False)}' for k, v in wpis.items()))


def plansza(f):
    rows, y = [], 0
    for t, d in TASMY.items():
        for z in (1, 3):
            rows.append((t, z, y))
            y += d['kadr'][1] * z + 22
    P = Image.new('RGB', (max(d['kadr'][0] * min(d['n'], 12 if z == 1 else 4) * z for t, z, _ in rows for d in [TASMY[t]]), y), (38, 35, 48))
    dr = ImageDraw.Draw(P)
    for t, z, y in rows:
        d, (w, h) = TASMY[t], TASMY[t]['kadr']
        kl = range(d['n'])[:12] if z == 1 else sorted({0, d['n'] // 3, 2 * d['n'] // 3, d['n'] - 1})
        dr.text((4, y + 4), f'{EF} {t} x{z}: {list(kl)}', fill=(230, 215, 205))
        for k, i in enumerate(kl):
            im = Image.open(plik(t, i)).resize((w * z, h * z), Image.BILINEAR)
            P.paste(im, (k * w * z, y + 20), im)
    P.save(f)


if __name__ == '__main__':
    opt = [a for a in REST if a.startswith('--')]
    if '--gra' in opt:
        gra()
    elif opt and opt[0].startswith('--plansza='):
        plansza(opt[0][10:])
    else:
        os.makedirs(OUT + '/kl', exist_ok=True)
        J = [(p[0], i) for a in (REST or TASMY) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TASMY[p[0]]['n']))]
        render([j for j in J if not (os.environ.get('DALEJ') and os.path.exists(plik(*j)))])
        brzegi = [f'{t}:{i}' for t, i in J for a in [np.asarray(Image.open(plik(t, i)))[..., 3]] if max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max()) > 8]
        print(len(J), 'klatek', ('· dotykają brzegu kadru: ' + ' '.join(brzegi)) if brzegi else '')
