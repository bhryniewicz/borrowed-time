#!/usr/bin/env python3
"""Taśmy Inkasenta prądu (wspólna bryła i farba z ../_mat).
THREE_DIR=<pakiet three> [PX=128] [N=1] [DALEJ=1] python3 -B mat_tasmy.py <wynik> [idle walk:0,6 …]   → <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry)
  --podglad <plik.png> [skala]: wybrane klatki na posadzce, barwy jak na ekranie;  --gra: taśmy, sprite i .tres do gry (wpisy manifestu: wpisy.py)"""
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, HERE + '/../_mat']
import mat_look
from mat_hook import farba

ROOT, ID = mat_look.ROOT, 'boss_fig_storm_wraith'
CFG = json.load(open(HERE + '/mat.json'))
P = mat_look.preset('mat_b2', CFG)
W, H, AX, AY = CFG['kadr']
RUCH = open(HERE + '/ruch.js').read()
TAPES = {n: int(f) for n, f in re.findall(r"name: '(\w+)', frames: (\d+)", RUCH)}
ARG = [a for a in sys.argv[1:] if not a.startswith('--')]
OUT = os.path.abspath(ARG[0])


def job(b):
    d = f'{OUT}/raw/{b[0][0]}_{b[0][1]}'
    r = subprocess.run(['node', HERE + '/../_mat/bufory.mjs', HERE, d, *[f'{n}:{i}' for n, i in b]], capture_output=True, text=True)
    if r.returncode:
        return f'{b} BŁĄD {r.stderr[-900:]}'
    J, bad = json.load(open(d + '/meta.json')), []
    for n, i in b:
        q = J['poza'][f'{n}_{i}']
        o = mat_look.paint(mat_look.z_plikow(f'{d}/{n}_{i}', W, H, J['px'] // 32, klatka=(n, i), fl=q['fl'], glow=q['glow']), CFG, P, farba)
        o = poswiata(o)
        al = o[..., 3] > 40
        if al[-1:].any() or al[:, :1].any() or al[:, -1:].any() or al[:1].any() and not q['big']:
            bad.append(f'{n}:{i} dotyka brzegu kadru')
        Image.fromarray(mat_look.unshade(o)).save(f'{OUT}/kl/{n}_{i:02d}.png')
    shutil.rmtree(d)
    return ' '.join(bad)


def poswiata(o):
    return o


def straight(a):
    a = a.astype(np.float32)
    w = (a[..., 3] > 0).astype(np.float32)
    soft = cv2.GaussianBlur(a[..., :3] * w[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(w, (0, 0), 2), 1e-3)[..., None]
    return np.dstack([np.where(w[..., None] > 0, a[..., :3], soft), a[..., 3]]).round().clip(0, 255).astype(np.uint8)


def ekran(a):
    """Barwa pliku gry → barwa na ekranie (odwrotność unshade)."""
    C = json.load(open(ROOT + '/data/balance.json'))['ui']['creature_look']
    a = a.astype(np.float32)
    a[..., :3] = np.clip((a[..., :3] / 255) ** C['boss_gamma'] * C['boss_gain'], 0, 1) * 255
    return a


if __name__ == '__main__':
    os.makedirs(OUT + '/kl', exist_ok=True)
    if '--gra' in sys.argv:
        import wpisy
        sys.exit(wpisy.wgraj(OUT, TAPES, straight))
    J = [(p[0], i) for a in (ARG[1:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    L = [x for x in J if not (os.environ.get('DALEJ') and os.path.exists(f'{OUT}/kl/{x[0]}_{x[1]:02d}.png'))]
    with ProcessPoolExecutor(int(os.environ.get('N', 1))) as ex:
        for r in ex.map(job, [L[k:k + 4] for k in range(0, len(L), 4)]):
            if r:
                print(r, flush=True)
    pod = next((a[10:] for a in sys.argv if a.startswith('--podglad=')), '')
    if pod:
        tlo, kol = np.float32([44, 42, 54]), int(os.environ.get('KOL', 4))
        R = []
        for n, i in J:
            a = ekran(np.asarray(Image.open(f'{OUT}/kl/{n}_{i:02d}.png')))
            k = a[..., 3:] / 255
            R.append(a[..., :3] * k + tlo * (1 - k))
        while len(R) % kol:
            R.append(np.zeros_like(R[0]) + tlo)
        Image.fromarray(np.uint8(np.vstack([np.hstack(R[j:j + kol]) for j in range(0, len(R), kol)]))).save(pod)
