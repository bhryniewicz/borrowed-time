#!/usr/bin/env python3
"""Taśmy widma: siatki (siatki.mjs) -> bufory (raster.c) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=96] [JOBS=3] python3 tasmy.py <wynik> [idle walk:0,6,12 a:0 lamp:0 …]"""
import json, os, re, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def job(J):
    """Kilka klatek naraz; bufory znikają zaraz po pomalowaniu."""
    d = f'{TMP}/{J[0][0]}_{J[0][1]}'; px = os.environ.get('PX', '96'); bad = []; ids = [f'{n}:{i}' for n, i in J]
    subprocess.run(['node', HERE + '/siatki.mjs', d, px, *ids], check=True); subprocess.run([TMP + '/raster', px, *[f'{d}/{n}_{i}' for n, i in J]], check=True)
    for n, i in J:
        o = paint.paint(f'{d}/{n}_{i}'); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]; os.remove(f'{d}/{n}_{i}.f32')
        Image.fromarray(o if n == 'lamp' else paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png')           # lamp:0 – sama zgaszona latarnia, barwy ekranu
        if e: bad.append(f'{n}:{i} ucięte {e}')
    os.replace(d + '/meta.json', O + '/meta.json'); os.rmdir(d); return '\n'.join(bad)


if __name__ == '__main__':
    os.makedirs(TMP, exist_ok=True); subprocess.run(['gcc', '-O3', '-march=native', '-o', TMP + '/raster', HERE + '/raster.c', '-lm'], check=True)
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    N = int(os.environ.get('PORCJA', 3))
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 3))) as ex:
        for r in ex.map(job, [J[i:i + N] for i in range(0, len(J), N)]):
            if r: print(r, flush=True)
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (616 * c, 449)); [t.paste(Image.open(p), (616 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_boiler_warden_{n}.png')
    B = [dict(zip(('name', 'frames', 'fps', 'loop', 'hit'), m)) for m in re.findall(r"name: '(\w+)', frames: (\d+), fps: (\d+), loop: (\w+), hit: (\w+)", open(HERE + '/ruch.js').read())]
    json.dump({t['name']: dict(frames=int(t['frames']), fps=int(t['fps']), loop=t['loop'] == 'true', hit_frame=None if t['hit'] == 'null' else int(t['hit'])) for t in B}, open(O + '/tasmy.json', 'w'))
