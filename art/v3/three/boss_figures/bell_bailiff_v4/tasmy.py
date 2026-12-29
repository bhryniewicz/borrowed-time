#!/usr/bin/env python3
"""Taśmy Komornika: bufory (render.mjs) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64 N=2] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe)"""
import json, os, re, subprocess, sys, time
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
import numpy as np
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def farba(a):
    n, i, d = a; o = paint.paint(f'{d}/{n}_{i}'); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
    P = np.fromfile(f'{d}/{n}_{i}_spots.f32', np.float32).reshape(3, 4); json.dump([[round(float(x) * 32, 1), round(float(-y) * 32, 1), round(float(r), 2), round(float(s), 2)] for x, y, r, s in P], open(f'{O}/kl/{n}_{i:02d}.json', 'w'))   # dzwony od stóp
    Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png'); [os.remove(f'{d}/{n}_{i}_{k}.f32') for k in (0, 1, 2, 'spots')]
    return f'{n}:{i} ucięte {e}' if e else ''


def paczka(w):
    """Jedna przeglądarka na wiele klatek; farba idzie równolegle z następną bryłą."""
    d = f'{TMP}/w{w[0]}'; todo = [tuple(x) for x in w[1]]; os.makedirs(d, exist_ok=True); err = ''; out = []
    with ProcessPoolExecutor(1) as ex:
        for _ in range(20):                                              # przeglądarka potrafi paść z braku pamięci: bierze resztę od nowa
            if not todo: break
            r = subprocess.Popen(['node', HERE + '/render.mjs', HERE, d, *(f'{n}:{i}' for n, i in todo)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            for l in r.stdout:
                p = l.split()
                if len(p) == 4 and p[3] == 'ms': out.append(ex.submit(farba, (p[0], int(p[1]), d))); todo.remove((p[0], int(p[1])))
                elif 'rror' in l: err = l
            if todo: time.sleep(15)
        return [r for r in (f.result() for f in out) if r] + ([f'BRAK {todo} {err}'] if todo else [])


if __name__ == '__main__':
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]; N = int(os.environ.get('N', 2))
    with ThreadPoolExecutor(N) as ex:
        for r in ex.map(paczka, [(k, J[k::N]) for k in range(N) if J[k::N]]): print(*r, sep='\n', flush=True)
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (512 * c, 416)); [t.paste(Image.open(p), (512 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_bell_bailiff_{n}.png')
