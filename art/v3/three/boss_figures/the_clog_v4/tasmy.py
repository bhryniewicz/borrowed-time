#!/usr/bin/env python3
"""Taśmy Zatora: siatki (siatki.mjs) -> bufory (raster.c) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe)"""
import json, os, re, shutil, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; PX = int(os.environ.get('PX', 128)); os.makedirs(O + '/kl', exist_ok=True)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def job(L):
    d = f'{TMP}/{L[0][0]}_{L[0][1]}'; out = []; os.makedirs(d, exist_ok=True); json.dump({'px': PX}, open(f'{d}/meta.json', 'w'))
    r = subprocess.run(['node', HERE + '/siatki.mjs', d, *[f'{n}:{i}' for n, i in L]], capture_output=True, text=True)
    if r.returncode: return f'{L} BŁĄD {r.stderr[-900:]}'
    for n, i in L:
        subprocess.run([TMP + '/raster', f'{d}/{n}_{i}.bin', f'{d}/{n}_{i}', str(PX)], check=True); os.remove(f'{d}/{n}_{i}.bin')
        o = paint.paint(f'{d}/{n}_{i}'); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
        Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png'); [os.remove(f'{d}/{n}_{i}_{k}.f32') for k in range(3)]
        if e: out.append(f'{n}:{i} ucięte {e}')
    shutil.rmtree(d); return ' '.join(out)


if __name__ == '__main__':
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    os.makedirs(TMP, exist_ok=True); subprocess.run(['gcc', '-O3', '-ffp-contract=off', HERE + '/raster.c', '-o', TMP + '/raster', '-lm'], check=True)
    with ProcessPoolExecutor(int(os.environ.get('N', 3))) as ex:
        for r in ex.map(job, [J[k:k + 4] for k in range(0, len(J), 4)]):
            if r: print(r, flush=True)
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (552 * c, 400)); [t.paste(Image.open(p), (552 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_the_clog_{n}.png')
