#!/usr/bin/env python3
"""Krok 1 taśm: bryła z three.js -> <wynik>/buf/<taśma>_<nr>.npz: źródło dymu (siatka ×2) i pomalowane atrybuty (×1). Raz na zmianę bryły.
THREE_DIR=<pakiet three> [PX=64] [N=4] python3 bufory.py <wynik> [idle walk:0,6,12 …]"""
import os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); W, H = 544, 366
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def zrodlo(d, n):
    k = int(os.environ.get('PX', 128)) // 32; s0, s2 = (np.fromfile(f'{d}/{n}_{x}.f32', np.float32).reshape(H * k, W * k, 4)[::-1] for x in ('s0', 's2')); m = np.round(s0[..., 3]); j = k // 2
    av = lambda a: a.reshape(H * 2, j, W * 2, j).mean((1, 3)); ok = m > 0; c = np.maximum(av(ok * 1.), 1e-3)
    f = {'cloth': np.isin(m, (1, 3)), 'cape': m == 2, 'void': m == 4, 'bone': m == 5, 'claw': m == 12, 'smear': m == 13}; o = {a: np.uint8(av(b * 1.) * 255) for a, b in f.items()}
    o['u'] = np.uint8(np.clip(av(s2[..., 2] * ok) / c, 0, 1) * 255); o['nx'], o['ny'] = (np.uint8(np.clip(av(s0[..., i] * ok) / c * .5 + .5, 0, 1) * 255) for i in (0, 1)); o['dim'] = float(s2[..., 3].max()); return o


def job(a):
    n, i = a; q = f'{O}/buf/{n}_{i:02d}.npz'; d = f'{O}/raw/{n}_{i}'
    for _ in range(4):                                                     # przeglądarka potrafi paść z braku pamięci
        r = subprocess.run(['node', HERE + '/render.mjs', HERE, d, f'{n}:{i}'], capture_output=True, text=True)
        if ' ms' in r.stdout: break
    else: return f'{n}:{i} BŁĄD {r.stdout[-500:]}{r.stderr[-500:]}'
    w = {}; o = paint.paint(f'{d}/{n}_{i}', w); np.savez_compressed(q, rgba=o, m=np.uint8(w['m']), z=np.float16(w['z']), au=np.float16(w['u']), **zrodlo(d, f'{n}_{i}')); [os.remove(f'{d}/{f}') for f in os.listdir(d)]; os.rmdir(d); return f'{n}:{i} ok'


if __name__ == '__main__':
    O = os.path.abspath(sys.argv[1]); os.makedirs(O + '/buf', exist_ok=True)
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    with ThreadPoolExecutor(int(os.environ.get('N', 4))) as ex:
        for r in ex.map(job, J): print(r, flush=True)
