#!/usr/bin/env python3
"""Matowe taśmy dowolnego bossa v4 (instrukcja: ../MAT.md).
THREE_DIR=<pakiet three> [PX=128] [N=1 procesy] [DALEJ=1 pomija gotowe] python3 -B tasmy.py <katalog bossa> <wynik> [--mat=mat_b2] [idle walk:0,6 …]
  → <wynik>/kl/<taśma>_<nr>.png, barwa pliku gry, pełny kadr z mat.json. PX=64 – szybka próba.
python3 -B tasmy.py <katalog bossa> <wynik> --gra   → komplet klatek do plików gry: te same nazwy, rozmiar, układ i przycięcie co teraz + sprite."""
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import mat_look

ARG = [a for a in sys.argv[1:] if not a.startswith('--')]
BOSS, OUT = os.path.abspath(ARG[0]), os.path.abspath(ARG[1])
ROOT, HERE = mat_look.ROOT, mat_look.HERE
MAT = next((a[6:] for a in sys.argv if a.startswith('--mat=')), 'mat_b2')
CFG = json.load(open(BOSS + '/mat.json'))
PRE = mat_look.preset(MAT, CFG)
W, H, AX, AY = CFG['kadr']
ID = CFG.get('id') or 'boss_fig_' + os.path.basename(BOSS).removesuffix('_v4')
MAN = {a['id']: a for a in json.load(open(ROOT + '/data/assets.json'))['assets']}
HOOK = None
if os.path.exists(BOSS + '/mat_hook.py'):
    sys.path.insert(0, BOSS)
    from mat_hook import farba as HOOK
TAPES = {n: int(f) for n, f in re.findall(r"name: '(\w+)', frames: (\d+)", open(next(f for f in (BOSS + '/ruch.js', BOSS + '/figure.js') if os.path.exists(f))).read()) if f'{ID}_{n}' in MAN}


def job(b):
    d = f'{OUT}/raw/{b[0][0]}_{b[0][1]}'
    r = subprocess.run(['node', HERE + '/bufory.mjs', BOSS, d, *[f'{n}:{i}' for n, i in b]], capture_output=True, text=True)
    if r.returncode:
        return f'{b} BŁĄD {r.stderr[-800:]}'
    J, Z, bad = json.load(open(d + '/meta.json')), CFG.get('zar', {}), []
    for n, i in b:
        q = J['poza'][f'{n}_{i}']
        a = mat_look.z_plikow(f'{d}/{n}_{i}', W, H, J['px'] // 32, HEAT=q.get(Z.get('sila'), 1.), FL=q.get(Z.get('faza'), 0.), klatka=(n, i))   # klatka: dla mat_hook.py
        if 'rozgrzanie' in Z:
            a['heat'] = a['c'][..., Z['rozgrzanie']] * Z.get('rozgrzanie_sila', 1.)
        o = mat_look.paint(a, CFG, PRE, HOOK)
        al = o[..., 3] > 0
        if al[:1].any() or al[-1:].any() or al[:, :1].any() or al[:, -1:].any():
            bad.append(f'{n}:{i} dotyka brzegu kadru')
        Image.fromarray(mat_look.unshade(o, MAN[ID].get('look'))).save(f'{OUT}/kl/{n}_{i:02d}.png')
    shutil.rmtree(d)
    return ' '.join(bad)


def straight(a):
    """Barwa pod przezroczystością = barwa sąsiadów, bez ciemnych obwódek przy filtrze liniowym."""
    import cv2
    a = a.astype(np.float32)
    w = (a[..., 3] > 0).astype(np.float32)
    soft = cv2.GaussianBlur(a[..., :3] * w[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(w, (0, 0), 2), 1e-3)[..., None]
    return np.dstack([np.where(w[..., None] > 0, a[..., :3], soft), a[..., 3]]).round().clip(0, 255).astype(np.uint8)


def wgraj():
    """Klatki do istniejących plików: rozmiar klatki, kolumny i `anchor` z manifestu, więc wpisy i .tres zostają bez zmian."""
    brak = [f'{n}:{i}' for n, k in TAPES.items() for i in range(k) if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
    if brak:
        sys.exit(f'brakuje klatek, nic nie wgrane: {" ".join(brak)}')
    for n, k in TAPES.items():
        e = MAN[f'{ID}_{n}']
        (w, h), (ax, ay), f = e['size'], e['anchor'], f"{ROOT}/{e['file']}"
        assert e['frames'] == k, n
        old = Image.open(f)
        cols, P = old.width // w, np.zeros((old.height, old.width, 4), np.uint8)
        for i in range(k):
            im = Image.open(f'{OUT}/kl/{n}_{i:02d}.png')
            c = im.crop((AX - ax, AY - ay, AX - ax + w, AY - ay + h))
            if np.asarray(im)[..., 3].astype(int).sum() != np.asarray(c)[..., 3].astype(int).sum():
                print(f'{n}:{i} nie mieści się w kadrze gry')
            y, x = i // cols * h, i % cols * w
            P[y:y + h, x:x + w] = straight(np.asarray(c))
        Image.fromarray(P).save(f)
    e = MAN[ID]                                                            # sprite = pierwsza klatka idle wpisana w obrys dotychczasowego sprite'a (wysokość, dół, środek)
    f = f"{ROOT}/{e['file']}"
    old = Image.open(f).convert('RGBA')
    (w, h), bb = old.size, old.getbbox()
    im = np.asarray(Image.open(f'{OUT}/kl/idle_00.png')).astype(np.float32)
    im[..., :3] *= im[..., 3:] / 255
    nb = Image.open(f'{OUT}/kl/idle_00.png').getbbox()
    s = max((nb[3] - nb[1]) / (bb[3] - bb[1]), (nb[2] - nb[0]) / w)          # px taśmy na px sprite'a
    import cv2
    m = np.float32([[1 / s, 0, (bb[0] + bb[2]) / 2 - (nb[0] + nb[2]) / 2 / s], [0, 1 / s, bb[3] - nb[3] / s]])
    big = cv2.GaussianBlur(im, (0, 0), s * .42)
    o = cv2.warpAffine(big, m, (w, h), flags=cv2.INTER_LINEAR)
    o[..., :3] /= np.maximum(o[..., 3:] / 255, 1e-3)
    Image.fromarray(straight(np.clip(o, 0, 255))).save(f)
    print('wgrane:', ID, *TAPES)


if __name__ == '__main__':
    if '--gra' in sys.argv:
        wgraj()
        sys.exit()
    os.makedirs(OUT + '/kl', exist_ok=True)
    J = [(p[0], i) for a in (ARG[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    if os.environ.get('DALEJ'):
        J = [(n, i) for n, i in J if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
    with ProcessPoolExecutor(int(os.environ.get('N', 1))) as ex:
        for r in ex.map(job, [J[k:k + 4] for k in range(0, len(J), 4)]):
            if r:
                print(r, flush=True)
