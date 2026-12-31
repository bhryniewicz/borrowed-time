#!/usr/bin/env python3
"""Taśmy palacza: bufory (render.mjs) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe); pomija gotowe klatki, gdy DALEJ=1.
BUF=<katalog> trzyma bufory w px pliku (<taśma>_<nr>.npz): zmiana samej farby = 134 klatki bez renderu bryły
--mat=mat_b2 – matowy wygląd (../MAT.md), robi go wspólne ../_mat/tasmy.py; bez flagi stary wygląd"""
import json, os, re, shutil, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__))
if any(a.startswith('--mat=') for a in sys.argv): sys.exit(subprocess.call([sys.executable, '-B', HERE + '/../_mat/tasmy.py', HERE, *sys.argv[1:]]))
O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True); W, H = 486, 405
TAPES = {m[0]: dict(frames=int(m[1]), fps=float(m[2]), loop=m[3] == 'true', hit_frame=json.loads(m[4])) for m in re.findall(r"name: '(\w+)', frames: (\d+), fps: ([\d.]+), loop: (\w+), hit: (\w+)", open(HERE + '/ruch.js').read())}


BUF = os.environ.get('BUF')


def maluj(pre, n, i):
    o = paint.paint(pre); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
    Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png'); return f'{n}:{i} ucięte {e}' if e else ''


def job(B):
    if BUF and all(os.path.exists(f'{BUF}/{n}_{i}.npz') for n, i in B): return ' '.join(maluj(f'{BUF}/{n}_{i}', n, i) for n, i in B).strip()
    d = f'{TMP}/{B[0][0]}_{B[0][1]}'; os.makedirs(d, exist_ok=True); out = []; cmd = ['node', HERE + '/render.mjs', d] + [f'{n}:{i}' for n, i in B]
    for _ in range(3):                                                     # przy braku pamięci proces potrafi paść
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.stdout.count(' ms') >= len(B): break
    else: return f'{B} BŁĄD {r.stdout[-600:]}{r.stderr[-600:]}'
    for n, i in B:
        if BUF: b, part, solid, ht = paint.load(f'{d}/{n}_{i}'); os.makedirs(BUF, exist_ok=True); np.savez_compressed(f'{BUF}/{n}_{i}.npz', n=b[0], r=b[1], c=b[2], part=part, solid=solid, ht=np.array(ht))
        out.append(maluj(f'{d}/{n}_{i}', n, i))
        for k in range(3): os.remove(f'{d}/{n}_{i}_{k}.f32')
    shutil.rmtree(d); return ' '.join(out).strip()


if __name__ == '__main__':
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]['frames']))]
    if os.environ.get('DALEJ'): J = [(n, i) for n, i in J if not os.path.exists(f'{O}/kl/{n}_{i:02d}.png')]
    with ProcessPoolExecutor(int(os.environ.get('N', 3))) as ex:
        for r in ex.map(job, [J[k:k + 4] for k in range(0, len(J), 4)]):
            if r: print(r, flush=True)
    json.dump(TAPES, open(f'{O}/tasmy.json', 'w'))
    for n, m in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(m['frames'])]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (W * len(f), H)); [t.paste(Image.open(p), (W * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_iron_stoker_{n}.png')
