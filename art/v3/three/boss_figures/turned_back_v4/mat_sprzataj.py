#!/usr/bin/env python3
"""Po pełnym renderze, przed --gra: THREE_DIR=… PX=128 python3 -B mat_sprzataj.py <wynik>
die 19–23: bez obręczy (leży już płasko i zostają z niej dwie kreski) i bez drobnych wiórów rozpadu; attack 9: smuga gaśnie w ostatnich 5 px przed
prawym brzegiem kadru. Uruchamiać raz na komplet klatek (drugi raz nic nie zmienia)."""
import json
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

HERE, OUT = os.path.dirname(os.path.abspath(__file__)), os.path.abspath(sys.argv[1])
T = OUT + '/bez_obreczy'
os.makedirs(T, exist_ok=True)
for f in ('figure.js', 'parts.js', 'ruch.js', 'mat_hook.py'):
    shutil.copy(f'{HERE}/{f}', T)
c = json.load(open(HERE + '/mat.json'))
c.update(id='boss_fig_turned_back', okruch_px=70)
c['bryla']['wyrzuc'].append({'czesci': [1]})
json.dump(c, open(T + '/mat.json', 'w'))
subprocess.run([sys.executable, '-B', HERE + '/../_mat/tasmy.py', T, OUT, '--mat=mat_b2', 'die:19,20,21,22,23'], check=True)
shutil.rmtree(T)
f = OUT + '/kl/attack_09.png'
a = np.array(Image.open(f))
top = a[..., 3].max(0)
a[:, -5:, 3] = np.minimum(a[:, -5:, 3], np.uint8([200, 150, 100, 50, 0]))
Image.fromarray(a).save(f)
