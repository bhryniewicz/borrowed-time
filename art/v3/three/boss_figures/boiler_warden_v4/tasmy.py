#!/usr/bin/env python3
"""Taśmy widma z dymu: siatki i zaczepy (siatki.mjs) -> bufory części litych (raster.c) -> farba (paint.py) -> dym (dym.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=96] [JOBS=3] python3 tasmy.py <wynik> [--dym] [idle walk:0,6,12 lamp …]    # --dym: tylko dym i złożenie, części lite z <wynik>/lite; lamp = sama zgaszona latarnia"""
import json, os, re, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
import cv2, numpy as np
from PIL import Image
import paint
from dym import Dym
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); RAW, LITE = O + '/raw', O + '/lite'; cv2.setNumThreads(1)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def obrys(o):
    """Tusz wokół części litych należy do taśmy (gra nie obrysowuje dymu)."""
    m = (o[..., 3] > 0).astype(np.uint8); d = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))) > m; o[d] = (*paint.hx(json.load(open(HERE + '/look.json'))['ink']), 255); return o


def lite(j):
    n, i, w = j; p = f'{RAW}/{n}_{i}_{w}'; subprocess.run([O + '/raster', os.environ.get('PX', '96'), p], check=True); o = paint.paint(p); os.remove(p + '.f32'); Image.fromarray(o if n == 'lamp' else obrys(o)).save(f'{LITE}/{n}_{i:02d}_{w}.png')


D = None
def zloz(j):
    global D; D = D or Dym(RAW); n, i = j; L = [np.asarray(Image.open(f'{LITE}/{n}_{i:02d}_{w}.png')) for w in ('tyl', 'przod')]; o = D.klatka(n, i, *L); Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png')
    a = o[..., 3] > 0; return ''.join(k for k, v in zip('GDLP', (a[:1], a[-1:], a[:, :1], a[:, -1:])) if v.any()) and f'{n}:{i} dotyka brzegu'


if __name__ == '__main__':
    A = sys.argv[2:]; tylko = '--dym' in A; A = [a for a in A if a != '--dym'] or [*TAPES, 'lamp']; [os.makedirs(d, exist_ok=True) for d in (RAW, LITE, O + '/kl')]
    J = [(p[0], i) for a in A for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES.get(p[0], 1)))]
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 3))) as ex:
        if not tylko:
            subprocess.run(['gcc', '-O3', '-march=native', '-o', O + '/raster', HERE + '/raster.c', '-lm'], check=True); subprocess.run(['node', HERE + '/siatki.mjs', RAW, os.environ.get('PX', '96'), *dict.fromkeys(n for n, _ in J)], check=True)
            list(ex.map(lite, [(n, i, w) for n, i in J for w in (('przod',) if n == 'lamp' else ('tyl', 'przod'))]))
        if ('lamp', 0) in J: Image.open(f'{LITE}/lamp_00_przod.png').save(f'{O}/kl/lamp_00.png')
        [print(r) for r in ex.map(zloz, [j for j in J if j[0] != 'lamp'], chunksize=4) if r]
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (616 * c, 449)); [t.paste(Image.open(p), (616 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_boiler_warden_{n}.png')
    B = [dict(zip(('name', 'frames', 'fps', 'loop', 'hit'), m)) for m in re.findall(r"name: '(\w+)', frames: (\d+), fps: (\d+), loop: (\w+), hit: (\w+)", open(HERE + '/ruch.js').read())]
    json.dump({t['name']: dict(frames=int(t['frames']), fps=int(t['fps']), loop=t['loop'] == 'true', hit_frame=None if t['hit'] == 'null' else int(t['hit'])) for t in B}, open(O + '/tasmy.json', 'w'))
