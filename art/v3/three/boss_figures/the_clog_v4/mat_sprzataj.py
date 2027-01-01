#!/usr/bin/env python3
"""Po pełnym renderze, przed --gra: THREE_DIR=… PX=128 python3 -B mat_sprzataj.py <wynik>
Klatki die 22–23 jeszcze raz bez prawej ręki (części 49–59): zatopiona dłoń leży już płasko i wystawałaby z kałuży jako kreska."""
import json
import os
import shutil
import subprocess
import sys

HERE, OUT = os.path.dirname(os.path.abspath(__file__)), os.path.abspath(sys.argv[1])
T = OUT + '/bez_reki'
os.makedirs(T, exist_ok=True)
for f in ('figure.js', 'parts.js', 'ruch.js'):
    shutil.copy(f'{HERE}/{f}', T)
c = json.load(open(HERE + '/mat.json'))
c['id'] = 'boss_fig_the_clog'
c['bryla']['wyrzuc'].append({'czesci': list(range(49, 60))})
json.dump(c, open(T + '/mat.json', 'w'))
subprocess.run([sys.executable, '-B', HERE + '/../_mat/tasmy.py', T, OUT, '--mat=mat_b2', 'die:22,23'], check=True)
shutil.rmtree(T)
