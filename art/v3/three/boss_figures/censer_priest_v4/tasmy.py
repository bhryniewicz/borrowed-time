#!/usr/bin/env python3
"""Klatki Kapelana: wspólny render matowy (../_mat/tasmy.py) z siedmioma taśmami tej figury, także zanim są w manifeście.
THREE_DIR=<pakiet three> [PX=128] [N=1] [DALEJ=1] python3 -B tasmy.py <wynik> [idle walk:0,6 …]  → <wynik>/kl/*.png
Do gry: wgraj.py <wynik>."""
import json
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(sys.argv[1])
WYBOR = sys.argv[2:]
sys.argv = ['tasmy.py', HERE, OUT]
sys.path.insert(0, HERE + '/../_mat')
import tasmy as T

T.TAPES = {n: int(f) for n, f in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}
T.MAN.setdefault(T.ID, {})

if __name__ == '__main__':
    os.makedirs(OUT + '/kl', exist_ok=True)
    J = [(p[0], i) for a in (WYBOR or T.TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(T.TAPES[p[0]]))]
    if os.environ.get('DALEJ'):
        J = [(n, i) for n, i in J if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
    with ProcessPoolExecutor(int(os.environ.get('N', 1))) as ex:
        for r in ex.map(T.job, [J[k:k + 4] for k in range(0, len(J), 4)]):
            if r:
                print(r, flush=True)
