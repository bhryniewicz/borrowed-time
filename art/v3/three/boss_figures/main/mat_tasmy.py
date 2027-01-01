#!/usr/bin/env python3
"""Matowe taśmy głównego bossa: bryła SDF (mat/) → farba ../_mat/mat_look.py → <wynik>/kl/.
THREE_DIR=<pakiet three> [K=4] python3 -B mat_tasmy.py <wynik> [idle walk:0,6 …]      bez listy: wszystkie brakujące klatki
Potem do gry: python3 -B ../_mat/tasmy.py <katalog bossa> <wynik> --gra"""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

B = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, B + '/../_mat')
import mat_look

OUT, only = os.path.abspath(sys.argv[1]), sys.argv[2:]
K = int(os.environ.get('K', 4))
CFG = json.load(open(B + '/mat.json'))
W, H = CFG['kadr'][:2]
N = {'idle': 8, 'walk': 12, 'attack': 6, 'hit': 3, 'die': 8}
os.makedirs(OUT + '/kl', exist_ok=True)
J = [(p[0], i) for a in only or N for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(N[p[0]]))]
if not only:
    J = [(n, i) for n, i in J if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
for k in range(0, len(J), 1):
    b, d = J[k:k + 1], OUT + '/raw'
    print(subprocess.run(['node', B + '/mat/render.mjs', d, *[f'{n}:{i}' for n, i in b]], check=True, env={**os.environ, 'K': str(K)}, stdout=subprocess.PIPE, text=True).stdout.replace('\n', ' '), flush=True)
    for n, i in b:
        q = [np.fromfile(f'{d}/{n}_{i}_{x}.f32', np.float32).reshape(H * K, W * K, 4)[::-1] for x in (0, 1)]
        o = mat_look.paint(dict(n=q[0][..., :3].copy(), m=np.round(q[0][..., 3]).astype(int), r=q[1][..., :2].copy(), z=q[1][..., 2].copy(), part=np.round(q[1][..., 3]).astype(int), K=K), CFG, mat_look.preset('mat_b2', CFG))
        Image.fromarray(mat_look.unshade(o)).save(f'{OUT}/kl/{n}_{i:02d}.png')
        for x in (0, 1):
            os.remove(f'{d}/{n}_{i}_{x}.f32')
