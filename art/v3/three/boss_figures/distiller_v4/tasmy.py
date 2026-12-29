#!/usr/bin/env python3
"""Taśmy destylatora: siatki (siatki.mjs) -> bufory (raster.c) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe)"""
import json, os, re, subprocess, sys
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True)
TJ = json.loads(re.sub(r"(\w+):", r'"\1":', '[' + re.search(r"TAPES = \[(.*?)\];", open(HERE + '/ruch.js').read(), re.S)[1].replace("'", '"') + ']'))
TAPES = {t['name']: t['frames'] for t in TJ}; BOX = {t['name']: t['box'] for t in TJ}   # kadr w grze: szer., wys., stopy
cut = lambda im, n: im.crop((272 - BOX[n][2], 424 - BOX[n][3], 272 - BOX[n][2] + BOX[n][0], 424 - BOX[n][3] + BOX[n][1]))


def job(J):
    """Kilka klatek naraz; bufory znikają zaraz po pomalowaniu."""
    d = f'{TMP}/{J[0][0]}_{J[0][1]}'; bad = []
    subprocess.run(['node', HERE + '/siatki.mjs', d, os.environ.get('PX', '128'), *[f'{n}:{i}' for n, i in J]], check=True); subprocess.run([TMP + '/raster', os.environ.get('PX', '128'), *[f'{d}/{n}_{i}' for n, i in J]], check=True)
    for n, i in J:
        g = {}; o = paint.paint(f'{d}/{n}_{i}', g); np.savez_compressed(f'{O}/kl/{n}_{i:02d}.npz', **g); a = np.asarray(cut(Image.fromarray(o), n))[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
        cut(Image.fromarray(paint.unshade(o)), n).save(f'{O}/kl/{n}_{i:02d}.png'); os.remove(f'{d}/{n}_{i}.f32'); os.remove(f'{d}/{n}_{i}_3.f32')
        if e: bad.append(f'{n}:{i} ucięte {e}')
    os.remove(d + '/meta.json'); os.rmdir(d); return '\n'.join(bad)


if __name__ == '__main__':
    os.makedirs(TMP, exist_ok=True); subprocess.run(['gcc', '-O3', '-march=native', '-o', TMP + '/raster', HERE + '/raster.c', '-lm'], check=True)
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 3))) as ex:
        N = int(os.environ.get('N', 3))
        for r in ex.map(job, [J[k:k + N] for k in range(0, len(J), N)]):
            if r: print(r, flush=True)
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            w, h = BOX[n][:2]; t = Image.new('RGBA', (w * c, h)); [t.paste(Image.open(p), (w * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_distiller_{n}.png')
    json.dump({t['name']: dict(frames=t['frames'], fps=t['fps'], loop=t['loop'], hit_frame=t['hit'], box=t['box']) for t in TJ}, open(O + '/tasmy.json', 'w'))
