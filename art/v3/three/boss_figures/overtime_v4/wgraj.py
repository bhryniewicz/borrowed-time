#!/usr/bin/env python3
"""Taśmy z <wynik> do gry: assets/anim/boss/boss_fig_overtime/, sprite spoczynkowy, wpisy w data/assets.json (punktowo). python3 wgraj.py <wynik>"""
import json, os, re, shutil, sys
import numpy as np
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__)) + '/../../../../..'); O, ID = sys.argv[1], 'boss_fig_overtime'
N = dict(idle='zawis: dym unosi się i wolno wiruje, postać gęstnieje i rzednie, wahadło chodzi, wskazówki idą', walk='lot w prawo: przód zwarty, dym ciągnie się długim ogonem za postacią',
         attack='cios: dym zbiera się i wyrzuca pasmo za wskazówką wysuniętą z tarczy; hit_frame = cięcie', hit='trafienie: cios rozrywa dym na boki, zegar zostaje, dym zbiera się z powrotem (bez krwi)',
         die='śmierć: dym rozwiewa się do końca, wahadło, zegar i zębatki spadają lite (hit_frame = o posadzkę)')
SRC = 'three.js + dym.py: art/v3/three/boss_figures/overtime_v4/ (istota z dymu, prośba autora 29.12.2026 – pierwsza iteracja)'
for s in N: shutil.copyfile(f'{O}/{ID}_{s}.png', f'assets/anim/boss/{ID}/{ID}_{s}.png')
# sprite spoczynkowy: klatka 0 w skali taśm; obrys w wierszach 9–118 jak dotąd, bo z niego gra liczy skalę taśm
p = f'assets/sprites/v3/cellar/{ID}.png'; k = 109 / 335; f = Image.open(f'{O}/{ID}_idle.png').crop((0, 0, 544, 366)).convert('RGBa').resize((round(544 * k), round(366 * k)), Image.LANCZOS).convert('RGBA')
o = Image.new('RGBA', (177, 119)); o.paste(f, (0, 119 - f.height + 8)); a = np.asarray(o).copy(); a[:9] = 0; a[118:] = 0
for y in (9, 117): a[y, 88, 3] = max(a[y, 88, 3], 2)
o = Image.fromarray(a); assert o.getbbox()[1::2] == (9, 118); o.save(p, optimize=True)
tx = open('data/assets.json').read().split('\n'); c = 0
for i, l in enumerate(tx):
    q = re.match(r'\s*\{"id": "(boss_fig_overtime(?:_(\w+))?)"', l)
    if not q: continue
    e = json.loads(l.strip().rstrip(',')); e['source'] = SRC; e['status'] = 'placeholder'; c += 1
    if q[2]: e['note'] = N[q[2]]
    else: e['smoke'] = json.load(open(f'art/v3/three/boss_figures/overtime_v4/look.json'))['smoke']; e['note'] = 'Boss losowy 3 na polu (BossFigure): istota z dymu z litym zegarem w piersi (shaders/boss_smoke.gdshader); taśmy _idle, _walk, _attack, _hit, _die.'
    tx[i] = '    ' + json.dumps(e, ensure_ascii=False) + (',' if l.rstrip().endswith(',') else '')
assert c == 6; s = '\n'.join(tx); json.loads(s); open('data/assets.json', 'w').write(s)
