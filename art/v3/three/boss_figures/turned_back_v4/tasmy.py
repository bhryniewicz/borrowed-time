#!/usr/bin/env python3
"""Taśmy Odwróconego: bufory (render.mjs) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe)"""
import json, os, re, shutil, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def job(J):
    """kilka klatek w jednej przeglądarce (jej start kosztuje więcej niż klatka)"""
    d = f'{TMP}/{J[0][0]}_{J[0][1]}'; log = []; todo = list(J)
    for _ in range(4):                                                     # przeglądarka potrafi paść z braku pamięci
        r = subprocess.run(['node', HERE + '/render.mjs', HERE, d] + [f'{n}:{i}' for n, i in todo], capture_output=True, text=True); done = re.findall(r'^(\w+) (\d+) \d+ ms', r.stdout, re.M)
        for n, i in done:
            i = int(i); o = paint.paint(f'{d}/{n}_{i}'); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
            Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png'); [os.remove(f'{d}/{n}_{i}_{k}.f32') for k in range(3)]; todo.remove((n, i))
            if e: log.append(f'{n}:{i} ucięte {e}')
        if not todo: break
    if todo: log.append(f'{todo} BŁĄD {r.stdout[-600:]}{r.stderr[-600:]}')
    shutil.rmtree(d, ignore_errors=True); return '\n'.join(log)


if __name__ == '__main__':
    M = {m[0]: dict(frames=int(m[1]), fps=int(m[2]), loop=m[3] == 'true' or m[0] == 'attack', hit_frame=None if m[4] == 'null' else int(m[4])) for m in re.findall(r"name: '(\w+)', frames: (\d+), fps: (\d+), loop: (\w+), hit: (\w+)", open(HERE + '/ruch.js').read())}; json.dump(M, open(O + '/tasmy.json', 'w'))
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    with ProcessPoolExecutor(int(os.environ.get("N", 3))) as ex:
        for r in ex.map(job, [J[k:k + 4] for k in range(0, len(J), 4)]):
            if r: print(r, flush=True)
    for n, c in TAPES.items():
        if n == 'rest': continue
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (544 * c, 398)); [t.paste(Image.open(p), (544 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_turned_back_{n}.png')
