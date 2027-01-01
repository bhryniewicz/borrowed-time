#!/usr/bin/env python3
"""Matowe klatki bossa z pola odległości (main, mini): sdf.mjs → mat_look.py → <wynik>/kl/<taśma>_<nr>.png; do gry wgrywa tasmy.py --gra.
THREE_DIR=<pakiet three> [PX=128] [DALEJ=1] python3 -B sdf.py <katalog bossa> <wynik> [idle walk:0,6 …]      BUF=1 zostawia bufory i maluje z nich
Siła żaru oczu: glow[1] z `info` taśmy w figure.js. Kadr każdej taśmy (`view`) wklejany jest we wspólny `kadr` z mat.json."""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

sys.argv, ARGV = [sys.argv[0], *sys.argv[1:3]], sys.argv
import mat_look
from tasmy import AX, AY, BOSS, CFG, H, HERE, HOOK, ID, MAN, OUT, PRE, TAPES, W

RAW = OUT + '/raw'


def klatka(M, n, i):
    T = next(t for t in M['tapes'] if t['name'] == n)
    v, K = T['view'], M['px'] // 32
    w, h = round((v[2] - v[0]) * 32), round((v[3] - v[1]) * 32)
    a = mat_look.z_plikow(f'{RAW}/{n}_{i}', w, h, K, HEAT=T['info'][i]['glow'][1], klatka=(n, i))
    o, c = Image.fromarray(mat_look.paint(a, CFG, PRE, HOOK)), Image.new('RGBA', (W, H))
    c.paste(o, (AX + round(v[0] * 32), AY - round(v[3] * 32)))
    c = np.asarray(c).copy()
    c[AY:] = 0                                                             # jak w dotychczasowych taśmach: nic poniżej linii stóp
    Image.fromarray(mat_look.unshade(c, MAN[ID].get('look'))).save(f'{OUT}/kl/{n}_{i:02d}.png')


os.makedirs(OUT + '/kl', exist_ok=True)
J = [(p[0], i) for a in (ARGV[3:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
if os.environ.get('DALEJ'):
    J = [(n, i) for n, i in J if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
BUF = bool(os.environ.get('BUF'))
for k in range(0, len(J), 6):
    todo = [f'{n}:{i}' for n, i in J[k:k + 6] if not (BUF and os.path.exists(f'{RAW}/{n}_{i}_2.f32'))]
    if todo:
        r = subprocess.run(['node', HERE + '/sdf.mjs', BOSS, RAW, *todo], capture_output=True, text=True)
        print(r.stdout[-3000:], r.stderr[-800:], flush=True)
        r.check_returncode()
    M = json.load(open(RAW + '/meta.json'))
    for n, i in J[k:k + 6]:
        klatka(M, n, i)
        for b in range(3):
            BUF or os.remove(f'{RAW}/{n}_{i}_{b}.f32')
