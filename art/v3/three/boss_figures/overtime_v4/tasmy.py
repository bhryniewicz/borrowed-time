#!/usr/bin/env python3
"""Taśmy widma: bufory (render.mjs) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe)"""
import json, os, re, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def job(a):
    n, i = a; d = f'{TMP}/{n}_{i}'; r = subprocess.run(['node', HERE + '/render.mjs', HERE, d, f'{n}:{i}'], capture_output=True, text=True)
    for _ in range(3):                                                     # przeglądarka potrafi paść z braku pamięci
        if ' ms' in r.stdout: break
        r = subprocess.run(r.args, capture_output=True, text=True)
    if ' ms' not in r.stdout: return f'{n}:{i} BŁĄD {r.stdout[-600:]}{r.stderr[-600:]}'
    o = paint.paint(f'{d}/{n}_{i}'); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
    Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png'); [os.remove(f'{d}/{f}') for f in os.listdir(d)]; os.rmdir(d)
    return f'{n}:{i} ucięte {e}' if e else ''


if __name__ == '__main__':
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    with ProcessPoolExecutor(4) as ex:
        for r in ex.map(job, J):
            if r: print(r, flush=True)
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (544 * c, 366)); [t.paste(Image.open(p), (544 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_overtime_{n}.png')
