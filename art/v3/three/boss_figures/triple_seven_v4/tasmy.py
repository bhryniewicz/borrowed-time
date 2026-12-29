#!/usr/bin/env python3
"""Taśmy automatu: bufory (render.mjs) -> farba (paint.py) -> <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry) i taśma PNG w formacie gry.
THREE_DIR=<pakiet three> [PX=64] python3 tasmy.py <wynik> [idle walk:0,6,12 …]   (PX=64 – szybka próba, 128 – gotowe)"""
import json, os, re, subprocess, sys, time
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import paint
HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.abspath(sys.argv[1]); TMP = O + '/raw'; os.makedirs(O + '/kl', exist_ok=True)
TAPES = {m[0]: int(m[1]) for m in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}


def job(J):
    """Paczka klatek jednej przeglądarki."""
    d = f'{TMP}/{J[0][0]}_{J[0][1]}'; todo, log = list(J), []
    for _ in range(40):                                                     # przeglądarka potrafi paść z braku pamięci
        r = subprocess.run(['node', HERE + '/render.mjs', HERE, d] + [f'{n}:{i}' for n, i in todo], capture_output=True, text=True); ok = re.findall(r'^(\w+) (\d+) \d+ ms', r.stdout, re.M)
        if len(ok) < len(todo): time.sleep(4); todo = [j for j in todo if (j[0], str(j[1])) not in ok]
        else: break
    else: return f'BŁĄD {J}: {r.stdout[-300:]}{r.stderr[-300:]}'
    for n, i in J:
        o = paint.paint(f'{d}/{n}_{i}'); a = o[..., 3] > 0; e = [k for k, v in zip('GDLP', (a[:2], a[-2:], a[:, :2], a[:, -2:])) if v.any()]
        Image.fromarray(paint.unshade(o)).save(f'{O}/kl/{n}_{i:02d}.png'); [os.remove(f'{d}/{n}_{i}_{k}.f32') for k in range(3)]
        if e: log.append(f'{n}:{i} ucięte {e}')
    os.remove(d + '/meta.json'); os.rmdir(d); return '\n'.join(log)


if __name__ == '__main__':
    J = [(p[0], i) for a in (sys.argv[2:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    P = int(os.environ.get('PACZKA', 5))
    with ProcessPoolExecutor(int(os.environ.get('ROB', 3))) as ex:
        for r in ex.map(job, [J[k:k + P] for k in range(0, len(J), P)]):
            if r: print(r, flush=True)
    for n, c in TAPES.items():
        f = [f'{O}/kl/{n}_{i:02d}.png' for i in range(c)]
        if all(map(os.path.exists, f)):
            t = Image.new('RGBA', (576 * c, 400)); [t.paste(Image.open(p), (576 * i, 0)) for i, p in enumerate(f)]; t.save(f'{O}/boss_fig_triple_seven_{n}.png')
