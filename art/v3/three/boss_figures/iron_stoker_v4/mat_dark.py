#!/usr/bin/env python3
"""Mroczne warianty Żelaznego Palacza: ta sama bryła i ruch, inna farba (mat_dark.json na mat.json). Bufory liczone raz na oba.
THREE_DIR=<pakiet three> [PX=128] [N=1] [DALEJ=1] [WARIANT=bordo] python3 -B mat_dark.py <wynik> [idle:0 walk:6 …]   → <wynik>/<wariant>/kl/*.png
python3 -B mat_dark.py <wynik> --gra   → assets/anim/boss/iron_stoker_<wariant>/, sprite'y i wpisy manifestu (kopie wpisów Palacza)
Zwykły Palacz (mat.json, pliki boss_fig_iron_stoker*) zostaje bez zmian."""
import json
import os
import re
import subprocess
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ARG = [a for a in sys.argv[1:] if not a.startswith('--')]
GRA = '--gra' in sys.argv
OUT = os.path.abspath(ARG[0])
sys.argv = [sys.argv[0], HERE, OUT, *ARG[1:]]
sys.path.insert(0, HERE + '/../_mat')
import numpy as np                                                         # noqa: E402
from PIL import Image                                                      # noqa: E402

import mat_look as L                                                       # noqa: E402
import tasmy as T                                                          # noqa: E402

ROOT, ID = L.ROOT, T.ID
VAR = {k: v for k, v in json.load(open(HERE + '/mat_dark.json')).items() if k[0] != '_' and k in (os.environ.get('WARIANT') or k)}   # WARIANT=bordo – tylko ten


PAM = {}


def pamiec(f):
    """Oba warianty liczą tę samą geometrię: wynik dla tych samych tablic bierzemy z pamięci klatki."""
    def g(*a):
        k = (f.__name__, *[(zlib.crc32(np.ascontiguousarray(x)), x.shape) if isinstance(x, np.ndarray) else x for x in a])
        if k not in PAM:
            PAM[k] = f(*a)
        return PAM[k].copy()
    return g


if len(VAR) > 1:
    L.blur, L.vn = pamiec(L.blur), pamiec(L.vn)


def cfg(v):
    c = json.loads(json.dumps(T.CFG))
    for k in ('preset', 'luna_barwa'):
        c[k] = v[k]
    for n, g in v['grupy'].items():
        c['grupy'][n].update(g)
    return c


def blask(v):
    """Oczy oświetlają twarz wokół: dwa płaskie stopnie, bez gradientu."""
    E = v['oczy']

    def hook(img, b, grupy, hx):
        k = (grupy['oczy']).astype(np.float32)
        if not k.any():
            return img
        on = (b['part'] > 0) & ~grupy['oczy'] & ~grupy['ogien']
        for px, s in zip(E['blask_px'][::-1], E['sila'][::-1]):
            a = L.cv2.dilate(k, L.disk(int(px * b['K'])))
            a = (L.blur(a, .5 * b['K']) * s * min(1., b['HEAT']) * on)[..., None]   # gaśnie razem z paleniskiem
            img = img * (1 - a) + hx(E['barwa']) * a
        return img
    return hook


def job(b):
    d = f'{OUT}/raw/{b[0][0]}_{b[0][1]}'
    r = subprocess.run(['node', L.HERE + '/bufory.mjs', HERE, d, *[f'{n}:{i}' for n, i in b]], capture_output=True, text=True)
    if r.returncode:
        return f'{b} BŁĄD {r.stderr[-800:]}'
    J = json.load(open(d + '/meta.json'))
    for n, i in b:
        q = J['poza'][f'{n}_{i}']
        PAM.clear()
        for name, v in VAR.items():
            a = L.z_plikow(f'{d}/{n}_{i}', T.W, T.H, J['px'] // 32, HEAT=q['heat'], FL=q['flick'])
            a['heat'] = a['c'][..., 0] * v['nagrzanie']                    # rozgrzane mankiety: słabiej niż palenisko
            c = cfg(v)
            o = L.paint(a, c, L.preset(T.MAT, c), blask(v))
            Image.fromarray(L.unshade(o)).save(f'{OUT}/{name}/kl/{n}_{i:02d}.png')
    T.shutil.rmtree(d)


def gra():
    """Kopie plików i wpisów Palacza pod nowym id, potem zwykłe wgranie klatek z _mat/tasmy.py."""
    path = ROOT + '/data/assets.json'
    txt = open(path).read()
    man = json.loads(txt)
    own = [a for a in man['assets'] if a['id'] == ID or a['id'] in [f'{ID}_{n}' for n in T.TAPES]]
    new = []
    for name, v in VAR.items():
        for e in own:
            s = json.dumps(e, ensure_ascii=False).replace(ID, f'{ID}_{name}').replace('/boss/iron_stoker/', f'/boss/iron_stoker_{name}/')
            e2 = json.loads(s)
            e2['status'] = 'placeholder'
            e2['source'] = f'three.js: {os.path.relpath(HERE, ROOT)}/mat_dark.py ({name}, 1.01.2027 – PRÓBA do oceny)'
            e2['note'] = f"Mroczny wariant Żelaznego Palacza: {v['nazwa']}. Włącza go pole figure wiersza iron_stoker w data/bosses.json."
            new.append(e2)
            f = f"{ROOT}/{e2['file']}"
            os.makedirs(os.path.dirname(f), exist_ok=True)
            T.shutil.copyfile(f"{ROOT}/{e['file']}", f)
            T.MAN[e2['id']] = e2
        tres = open(f'{ROOT}/assets/anim/boss/iron_stoker/{ID}.tres').read()
        tres = tres.replace(ID, f'{ID}_{name}').replace('/boss/iron_stoker/', f'/boss/iron_stoker_{name}/')
        tres = re.sub(r' uid="[^"]*"', '', tres)
        open(f'{ROOT}/assets/anim/boss/iron_stoker_{name}/{ID}_{name}.tres', 'w').write(tres)
        T.ID, T.OUT = f'{ID}_{name}', f'{OUT}/{name}'
        T.wgraj()
    ids = {e['id'] for e in man['assets']}
    add = [e for e in new if e['id'] not in ids]
    if add:                                                                # punktowo: wpisy tuż za ostatnim wpisem Palacza, reszta pliku bez zmian
        at = txt.index(f'"id": "{ID}_die"')
        end = txt.index('\n    }', at) + len('\n    }')
        ind = lambda e: '\n'.join('    ' + r for r in json.dumps(e, ensure_ascii=False, indent=2).split('\n'))
        txt = txt[:end] + ',\n' + ',\n'.join(ind(e) for e in add) + txt[end:]
        assert len(json.loads(txt)['assets']) == len(man['assets']) + len(add)
        open(path, 'w').write(txt)
    print('wpisy dodane:', len(add))


if __name__ == '__main__':
    if GRA:
        gra()
        sys.exit()
    for k in VAR:
        os.makedirs(f'{OUT}/{k}/kl', exist_ok=True)
    J = [(p[0], i) for a in (ARG[1:] or T.TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(T.TAPES[p[0]]))]
    if os.environ.get('DALEJ'):
        J = [(n, i) for n, i in J if not all(os.path.exists(f'{OUT}/{k}/kl/{n}_{i:02d}.png') for k in VAR)]
    with ProcessPoolExecutor(int(os.environ.get('N', 1))) as ex:
        for r in ex.map(job, [J[k:k + 2] for k in range(0, len(J), 2)]):
            if r:
                print(r, flush=True)
