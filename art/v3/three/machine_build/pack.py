#!/usr/bin/env python3
"""pack.py BUF [--gra] : bufory render.mjs → klatki BUF/kl/<warstwa>_<nn>.png (farba mat_b2) i podgląd; --gra: taśmy, .tres i wpisy manifestu."""
import json
import os
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../..')
sys.path.insert(0, HERE + '/../boss_figures/_mat')
import mat_look as ML  # noqa: E402

BUF, COLS = sys.argv[1], 6
META, CFG = json.load(open(BUF + '/meta.json')), json.load(open(HERE + '/mat.json'))
P, N = ML.preset('mat_b2', CFG), META['frames']
W, H, K = int(META['w']), int(META['h']), META['k']
os.makedirs(BUF + '/kl', exist_ok=True)


def farba(layer, f):
    a, b = [np.fromfile(f'{BUF}/{layer}_{f:02d}_{i}.f32', np.float32).reshape(H * K, W * K, 4)[::-1] for i in range(2)]
    m = np.round(a[..., 3]).astype(int)
    o = ML.paint(dict(n=a[..., :3].copy(), m=m, r=b[..., :2].copy(), z=b[..., 2].copy(), part=np.round(b[..., 3]).astype(int), K=K), CFG, P)
    w = (m == META['mat']['blysk']).reshape(H, K, W, K).mean((1, 3))[..., None]   # błysk bez ciemnego brzegu: dwie połówki łączą się bez szwu
    o[..., :3] = np.where(w > 0, np.round(o[..., :3] * (1 - w) + 255 * w), o[..., :3])
    return o


have = sorted({int(x[5:7]) for x in os.listdir(BUF) if x.startswith('back_') and x.endswith('_0.f32')})
for L in ('back', 'front'):
    for f in have:
        dst = f'{BUF}/kl/{L}_{f:02d}.png'
        if not os.path.exists(dst):
            Image.fromarray(farba(L, f)).save(dst)
if '--gra' not in sys.argv:
    sys.exit()

OUT = 'assets/anim/machine_build'
man = ROOT + '/data/assets.json'
txt = open(man, encoding='utf-8').read()
for L in ('back', 'front'):
    idn = f'machine_build_{L}'
    sheet = Image.new('RGBA', (W * COLS, H * -(-N // COLS)))
    for f in range(N):
        sheet.paste(Image.open(f'{BUF}/kl/{L}_{f:02d}.png'), (f % COLS * W, f // COLS * H))
    sheet.save(f'{ROOT}/{OUT}/{idn}.webp', quality=92, method=6, exact=False)
    t = [f'[gd_resource type="SpriteFrames" load_steps={N + 2} format=3]\n', f'[ext_resource type="Texture2D" path="res://{OUT}/{idn}.webp" id="1"]\n']
    for f in range(N):
        t.append(f'[sub_resource type="AtlasTexture" id="A{f}"]\natlas = ExtResource("1")\nregion = Rect2({f % COLS * W}, {f // COLS * H}, {W}, {H})\nfilter_clip = true\n')
    fr = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("A%d")\n}' % f for f in range(N))
    t.append(f'[resource]\nanimations = [{{\n"frames": [{fr}],\n"loop": false,\n"name": &"build",\n"speed": {float(META["fps"])}\n}}]\nmetadata/hit_frame = {{\n"build": {META["hit"]}\n}}\n')
    open(f'{ROOT}/{OUT}/{idn}.tres', 'w').write('\n'.join(t))
    e = {'id': idn, 'file': f'{OUT}/{idn}.webp', 'size': [W, H], 'scale': 1, 'frames': N, 'cols': COLS, 'fps': META['fps'], 'loop': False,
         'hit_frame': META['hit'], 'category': 'Animacje', 'spriteframes': f'{OUT}/{idn}.tres', 'animations': ['build'], 'anchor': [int(v) for v in META['foot']],
         'display_scale': round(1 / META['s'], 6), 'filter': 'linear', 'gore': 'none', 'status': 'placeholder', 'source': 'three.js: art/v3/three/machine_build/ (mat_b2)'}
    if L == 'back':
        e.update(lift=META['lift'], hole=META['hole'], note='wbudowanie Maszyny, warstwa POD nią; anchor = środek gniazda; lift = wysokość podestu (px gry) na klatkę, hole = promień otworu; scripts/ui/machine_build_fx.gd')
    else:
        e['note'] = 'wbudowanie Maszyny, warstwa NAD nią: przednie kotwy, iskry, para, błysk'
    block = '    ' + json.dumps(e, ensure_ascii=False, indent=2).replace('\n', '\n    ')
    old = re.search(r'^    \{\n      "id": "%s",.*?^    \}' % idn, txt, re.M | re.S)
    if old:
        txt = txt[:old.start()] + block + txt[old.end():]
    else:
        at = txt.index('    {\n      "id": "nest_pad",')
        txt = txt[:at] + block + ',\n' + txt[at:]
json.loads(txt)
open(man, 'w', encoding='utf-8').write(txt)
