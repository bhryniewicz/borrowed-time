#!/usr/bin/env python3
"""Kapelan do gry: taśmy (jeden rząd) + SpriteFrames, sprite spoczynkowy, miejsca kadzielnicy, wpisy manifestu (pod blokadą, tylko własne id).
THREE_DIR=<pakiet three> python3 -B wgraj.py <wynik tasmy.py>   Potem import Godota. Efekty: mat_fx.py --gra."""
import fcntl
import json
import os
import re
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(sys.argv[1])
sys.argv = ['tasmy.py', HERE, OUT]
sys.path.insert(0, HERE + '/../_mat')
from tasmy import straight

ROOT = os.path.abspath(HERE + '/../../../../..')
os.chdir(ROOT)
ID = 'boss_fig_censer_priest'
D = f'assets/anim/boss/{ID}/'
LOCK = os.environ.get('MANIFEST_LOCK', '/tmp/claude-0/s/944135267093/scratchpad/p130_maszyny/manifest.lock')
W, H, AX, AY = json.load(open(HERE + '/mat.json'))['kadr']
EKRAN_H = 340                                              # wysokość figury na ekranie jak u Komornika; sprite × 2.5 (BossFigure.ZOOM)
T = {n: dict(frames=int(f), fps=int(p), loop=l == 'true', hit=None if h == 'null' else int(h)) for n, f, p, l, h in
     re.findall(r"name: '(\w+)', frames: (\d+), fps: (\d+), loop: (\w+), hit: (\w+)", open(HERE + '/ruch.js').read())}
SRC = 'three.js: art/v3/three/boss_figures/censer_priest_v4/ (z ilustracji autora boss_splash_censer_priest, matowe bryły mat_b2, 02.01.2027)'
N = dict(idle='stoi: oddech, kadzielnica kołysze się na łańcuchu, koło zębate za głową obraca się o jedno ramię na pętlę',
         walk='marsz: krok w cięższą stronę, berło podpiera co drugi krok, szeroki rozmach kadzielnicy',
         attack='cios: berło w górę i jak młot w przód; hit_frame = uderzenie',
         hit='trafienie: odrzut, kadzielnica i ogony lecą z opóźnieniem, krew',
         die='śmierć: łańcuch pęka, kadzielnica o posadzkę (hit_frame), koło spada, szata zapada się pusta, żar gaśnie, berło się przewraca',
         charge='zapowiedź (2 s, w marszu): dwa coraz szersze wahnięcia, wolna ręka w górę, żar się rozpala; klatkę podaje boss_fx/censer_priest.gd',
         vent='wybicie (1 s, w marszu): szczyt wahnięcia i powrót do rytmu marszu; klatkę podaje boss_fx/censer_priest.gd')

os.makedirs(D, exist_ok=True)
L = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(T) + sum(t["frames"] for t in T.values())} format=3]\n']
L += [f'[ext_resource type="Texture2D" path="res://{D}{ID}_{s}.png" id="{k + 1}"]' for k, s in enumerate(T)] + ['']
n, an = 0, []
for k, (s, t) in enumerate(T.items()):
    P = np.zeros((H, W * t['frames'], 4), np.uint8)
    f = []
    for i in range(t['frames']):
        im = Image.open(f'{OUT}/kl/{s}_{i:02d}.png')
        assert im.size == (W, H), im.size
        P[:, i * W:(i + 1) * W] = straight(np.asarray(im))
        n += 1
        L += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{n}"]', f'atlas = ExtResource("{k + 1}")', f'region = Rect2({i * W}, 0, {W}, {H})', 'filter_clip = true', '']
        f.append('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % n)
    Image.fromarray(P).save(f'{D}{ID}_{s}.png', optimize=True)
    an.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (', '.join(f), str(t['loop']).lower(), ID, s, float(t['fps'])))
open(f'{D}{ID}.tres', 'w').write('\n'.join(L + ['[resource]', 'animations = [' + ', '.join(an) + ']']) + '\n')

im = Image.open(f'{OUT}/kl/idle_00.png')                   # sprite spoczynkowy: stopy w osi kadru
bb = im.getbbox()
fh, h = bb[3] - bb[1], round(EKRAN_H / 2.5)
k = h / fh
half = int(np.ceil(max(AX - bb[0], bb[2] - AX) * k))
m = im.crop(bb).convert('RGBa')
m = m.resize((round(m.width * k), h), Image.LANCZOS).convert('RGBA')
o = Image.new('RGBA', (half * 2, h))
o.paste(m, (max(0, round(half - (AX - bb[0]) * k)), 0))
a = straight(np.asarray(o)).copy()
for y in (0, -1):
    a[y, half, 3] = max(a[y, half, 3], 2)                  # obrys sprite'a = pełna wysokość
Image.fromarray(a).save(f'assets/sprites/v3/cellar/{ID}.png', optimize=True)

DS = round(EKRAN_H / fh, 4)
new = [dict(id=ID, file=f'assets/sprites/v3/cellar/{ID}.png', size=list(o.size), scale=1, display_scale=1, frames=1, category='Postacie', status='ok', filter='linear', source=SRC,
            note='Kapelan zakładowy (BossFigure): taśmy _idle, _walk, _attack, _hit, _die, umiejętność _charge i _vent.')]
for s, t in T.items():
    e = dict(id=f'{ID}_{s}', file=f'{D}{ID}_{s}.png', category='Animacje', size=[W, H], scale=1, display_scale=DS, filter='linear', frames=t['frames'], fps=t['fps'], loop=t['loop'], durations=[1] * t['frames'], hit_frame=t['hit'],
             gore='blood' if s in ('hit', 'die') else 'none', spriteframes=f'{D}{ID}.tres', animations=[f'{ID}_{s}'], anchor=[AX, AY], figure_h=fh)
    if s in ('walk', 'charge', 'vent'):
        e.update(loop_px=70.0, walk_px_s=35)
    new.append(e | dict(status='ok', source=SRC, note=N[s]))
FX = dict(smoke=([1536, 256], 6, 'Postacie', 'kłęby dymu kadzielnicy bez konturu (kontur chmury rysuje skrypt)'), heal=([96, 96], 1, 'Interfejs', 'znak leczenia nad stworem w dymie'), icon=([96, 96], 1, 'Interfejs', 'kadzielnica: zapowiedź przed PLAY i zdanie w walce'))
for s, (size, fr, cat, note) in FX.items():
    new.append(dict(id=f'boss_fx_censer_priest_{s}', file=f'assets/sprites/v3/boss_fx/boss_fx_censer_priest_{s}.png', size=size, scale=1, display_scale=1, frames=fr, category=cat, status='placeholder', filter='linear',
                    source=SRC.split(' (')[0] + 'mat_fx.py (02.01.2027 – ROBOCZE)', note=note))
with open(LOCK, 'w') as lk:
    fcntl.flock(lk, fcntl.LOCK_EX)
    tx = open('data/assets.json').read()
    J = json.loads(tx)
    end = '\n' if tx.endswith('\n') else ''
    assert json.dumps(J, ensure_ascii=False, indent=2) + end == tx, 'manifest ma inny zapis – nie przepisuję całego pliku'
    ids = {e['id'] for e in new}
    A = [e for e in J['assets'] if e['id'] not in ids]
    at = next(i for i, e in enumerate(A) if e['id'] == 'boss_splash_censer_priest')
    J['assets'] = A[:at] + new + A[at:]
    open('data/assets.json.priest', 'w').write(json.dumps(J, ensure_ascii=False, indent=2) + end)
    os.replace('data/assets.json.priest', 'data/assets.json')

p = json.loads(subprocess.run(['node', HERE + '/punkty.mjs'], capture_output=True, text=True, check=True).stdout)
f = 'data/boss_fx/censer_priest.json'
tx = open(f).read()
row = '  "censer": {\n' + ',\n'.join(f'    "{s}": {json.dumps(v, separators=(",", ":"))}' for s, v in p.items()) + '\n  },\n'
tx = re.sub(r'  "censer": \{\n.*?\n  \},\n', '', tx, flags=re.S).replace('  "mist": {', row + '  "mist": {', 1)
json.loads(tx)
open(f, 'w').write(tx)
print('sprite', o.size, 'figure_h', fh, 'display_scale', DS, 'idle0', bb)
