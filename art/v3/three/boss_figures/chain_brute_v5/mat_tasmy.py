#!/usr/bin/env python3
"""Taśmy Naczelnika pieczęci v5 (../MAT.md, README.md): te same narzędzia co `_mat/tasmy.py`, ale działa też, zanim wpisy są w manifeście, i zakłada pliki gry.
THREE_DIR=<pakiet three> [PX=128] [N=1 procesy] [DALEJ=1] python3 -B mat_tasmy.py <wynik> [idle walk:0,6 …]  → <wynik>/kl/<taśma>_<nr>.png
python3 -B mat_tasmy.py <wynik> --gra  → taśmy, .tres, sprite i wpisy w data/assets.json (pod blokadą manifestu)."""
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import cv2
import numpy as np
from PIL import Image

BOSS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, BOSS + '/../_mat')
import mat_look  # noqa: E402

ROOT, ID = mat_look.ROOT, 'boss_fig_chain_brute'
LOCK = os.environ.get('MANIFEST_LOCK', '/tmp/claude-0/s/944135267093/scratchpad/p130_maszyny/manifest.lock')
CFG = json.load(open(BOSS + '/mat.json'))
PRE, (W, H, AX, AY) = mat_look.preset('mat_b2', CFG), CFG['kadr']
DIR, SPR, COLS, SPRITE_H = f'assets/anim/boss/{ID}', f'assets/sprites/v3/cellar/{ID}.png', 6, 138
TAPES = {n: (int(f), float(p), lo == 'true', None if h == 'null' else int(h)) for n, f, p, lo, h in
         re.findall(r"name: '(\w+)', frames: (\d+), fps: ([\d.]+), loop: (\w+), hit: (\w+)", open(BOSS + '/ruch.js').read())}
NOTE = {
    'idle': 'stanie: ciężki oddech, wyciągnięta pięść z wyładowaniami kołysze się z opóźnieniem, łańcuch i szata dolatują',
    'walk': 'marsz: wali się z nogi na nogę, osiada po kroku; łańcuch wlecze się po posadzce, stopa w podporze cofa się równo z marszem',
    'attack': 'cios: pięść daleko w tył, potem szeroko w przód; hit_frame = uderzenie',
    'hit': 'trafienie: odrzut w tył, głowa i rury odskakują',
    'charge': 'zapowiedź walnięcia: 0–5 unosi pięść z wyładowaniami, 6–11 pętla drżenia, 12–15 pięść leci w dół; prowadzi scripts/ui/boss_fx/chain_brute.gd',
    'vent': 'walnięcie: 0 = pięść w posadzce, 0–7 przy ziemi (cofa się w kadrze o drogę marszu 45 px/s, więc stoi na posadzce), 8–15 wstaje i dogania krokiem; prowadzi scripts/ui/boss_fx/chain_brute.gd',
    'die': 'śmierć: wyładowanie wraca w niego, kolana puszczają, pada na twarz (hit_frame), światło gaśnie i rozpad'}


def job(b):
    d = f'{OUT}/raw/{b[0][0]}_{b[0][1]}'
    r = subprocess.run(['node', BOSS + '/../_mat/bufory.mjs', BOSS, d, *[f'{n}:{i}' for n, i in b]], capture_output=True, text=True)
    if r.returncode:
        return f'{b} BŁĄD {r.stderr[-900:]}'
    J, bad = json.load(open(d + '/meta.json')), []
    for n, i in b:
        a = mat_look.z_plikow(f'{d}/{n}_{i}', W, H, J['px'] // 32, HEAT=J['poza'][f'{n}_{i}']['heat'], FL=(i % 8) / 8, klatka=(n, i))
        o = mat_look.paint(a, CFG, PRE)
        al = o[..., 3] > 0
        if al[:1].any() or al[-1:].any() or al[:, :1].any() or al[:, -1:].any():
            bad.append(f'{n}:{i} dotyka brzegu kadru')
        Image.fromarray(mat_look.unshade(o)).save(f'{OUT}/kl/{n}_{i:02d}.png')
    shutil.rmtree(d)
    return ' '.join(bad)


def straight(a):
    """Barwa pod przezroczystością = barwa sąsiadów, bez ciemnych obwódek przy filtrze liniowym."""
    a = a.astype(np.float32)
    w = (a[..., 3] > 0).astype(np.float32)
    soft = cv2.GaussianBlur(a[..., :3] * w[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(w, (0, 0), 2), 1e-3)[..., None]
    return np.dstack([np.where(w[..., None] > 0, a[..., :3], soft), a[..., 3]]).round().clip(0, 255).astype(np.uint8)


def wgraj():
    brak = [f'{n}:{i}' for n, (k, *_) in TAPES.items() for i in range(k) if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
    if brak:
        sys.exit(f'brakuje klatek, nic nie wgrane: {" ".join(brak)}')
    os.makedirs(f'{ROOT}/{DIR}', exist_ok=True)
    for n, (k, *_) in TAPES.items():
        P = np.zeros((-(-k // COLS) * H, COLS * W, 4), np.uint8)
        for i in range(k):
            y, x = i // COLS * H, i % COLS * W
            P[y:y + H, x:x + W] = straight(np.asarray(Image.open(f'{OUT}/kl/{n}_{i:02d}.png')))
        Image.fromarray(P).save(f'{ROOT}/{DIR}/{ID}_{n}.png')
    # sprite: pierwsza klatka idle przycięta do postaci, wysokość jak u innych bossów tej wielkości
    im = np.asarray(Image.open(f'{OUT}/kl/idle_00.png')).astype(np.float32)
    bb = Image.open(f'{OUT}/kl/idle_00.png').getbbox()
    fig_h, s = AY - bb[1], (AY - bb[1]) / (SPRITE_H - 1)
    im[..., :3] *= im[..., 3:] / 255
    half = max(AX - bb[0], bb[2] - AX) / s                                   # stopy w środku sprite'a
    w = int(np.ceil(half)) * 2 + 2
    m = np.float32([[1 / s, 0, w / 2 - AX / s], [0, 1 / s, SPRITE_H - AY / s]])
    o = cv2.warpAffine(cv2.GaussianBlur(im, (0, 0), s * .42), m, (w, SPRITE_H), flags=cv2.INTER_LINEAR)
    o[..., :3] /= np.maximum(o[..., 3:] / 255, 1e-3)
    Image.fromarray(straight(np.clip(o, 0, 255))).save(f'{ROOT}/{SPR}')
    # .tres
    ext, sub, ani, c = [], [], [], 0
    for j, (n, (k, fps, loop, _)) in enumerate(TAPES.items(), 1):
        ext.append(f'[ext_resource type="Texture2D" path="res://{DIR}/{ID}_{n}.png" id="{j}"]')
        fr = []
        for i in range(k):
            c += 1
            sub.append(f'[sub_resource type="AtlasTexture" id="A{c}"]\natlas = ExtResource("{j}")\nregion = Rect2({i % COLS * W}, {i // COLS * H}, {W}, {H})\nfilter_clip = true\n')
            fr.append('{\n"duration": 1.0,\n"texture": SubResource("A%d")\n}' % c)
        ani.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (', '.join(fr), str(loop).lower(), ID, n, fps))
    open(f'{ROOT}/{DIR}/{ID}.tres', 'w').write(f'[gd_resource type="SpriteFrames" load_steps={len(ext) + c + 1} format=3]\n\n' + '\n'.join(ext) + '\n\n' + '\n'.join(sub) + '\n[resource]\nanimations = [' + ', '.join(ani) + ']\n')
    wpisy(w, fig_h)
    print('wgrane:', ID, *TAPES, 'sprite', (w, SPRITE_H), 'figure_h', fig_h)


def wpisy(w, fig_h):
    src = 'three.js: art/v3/three/boss_figures/chain_brute_v5/ (próba v5: zbroja z rozdzielonych płyt wg wzoru autora z 2.01.2027, mat_b2 z ostrzejszymi tonami, od razu ciemna tonacja – ROBOCZE; powrót do v4: art/v3/archiwum_bossy_przed_v5/wroc.py chain_brute)'
    E = [{'id': ID, 'file': SPR, 'size': [w, SPRITE_H], 'scale': 1, 'display_scale': 1, 'frames': 1, 'category': 'Postacie', 'status': 'ok', 'filter': 'linear', 'source': src,
          'note': 'Boss losowy 10 na polu (BossFigure): rogaty olbrzym w zbroi płytowej z pięścią w wyładowaniach i łańcuchem; taśmy _idle, _walk, _attack, _hit, _charge, _vent, _die.'}]
    for n, (k, fps, loop, hit) in TAPES.items():
        e = {'id': f'{ID}_{n}', 'file': f'{DIR}/{ID}_{n}.png', 'category': 'Animacje', 'size': [W, H], 'scale': 1, 'display_scale': .9444, 'filter': 'linear', 'frames': k, 'fps': fps, 'loop': loop,
             'durations': [1] * k, 'hit_frame': hit, 'gore': 'none', 'spriteframes': f'{DIR}/{ID}.tres', 'animations': [f'{ID}_{n}'], 'anchor': [AX, AY], 'figure_h': fig_h}
        if n == 'walk':
            e.update(loop_px=70.0, walk_px_s=35)
        E.append({**e, 'status': 'ok', 'source': src, 'note': NOTE[n]})
    dopisz(E)


def dopisz(E):
    """Stare wpisy o tych samych id podmienia, nowe wstawia przed ilustracją wejścia; zapis w układzie pliku (indent=2)."""
    with open(LOCK, 'w') as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        f = ROOT + '/data/assets.json'
        D = json.load(open(f))
        L, ids = D['assets'], {e['id']: e for e in E}
        for i, a in enumerate(L):
            if a['id'] in ids:
                L[i] = ids.pop(a['id'])
        at = next(i for i, a in enumerate(L) if a['id'] == 'boss_splash_chain_brute')
        L[at:at] = list(ids.values())
        open(f + '.tmp_cb', 'w').write(json.dumps(D, ensure_ascii=False, indent=2) + '\n')
        os.replace(f + '.tmp_cb', f)


if __name__ == '__main__':
    ARG = [a for a in sys.argv[1:] if not a.startswith('--')]
    OUT = os.path.abspath(ARG[0])
    if '--gra' in sys.argv:
        sys.exit(wgraj())
    os.makedirs(OUT + '/kl', exist_ok=True)
    J = [(p[0], i) for a in (ARG[1:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]][0]))]
    if os.environ.get('DALEJ'):
        J = [(n, i) for n, i in J if not os.path.exists(f'{OUT}/kl/{n}_{i:02d}.png')]
    with ProcessPoolExecutor(int(os.environ.get('N', 1))) as ex:
        for r in ex.map(job, [J[k:k + 4] for k in range(0, len(J), 4)]):
            if r:
                print(r, flush=True)
