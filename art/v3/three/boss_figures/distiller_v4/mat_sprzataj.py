#!/usr/bin/env python3
"""Po pełnym renderze, przed --gra: THREE_DIR=… PX=128 python3 -B mat_sprzataj.py <wynik>
Klatki die 19–23 jeszcze raz: dłonie znikają w rytmie starej taśmy. Prawa (części 34–42) od 19, bo leży już pod kałużą; lewa: w 21 sama dłoń bez palców, od 22 nic.
(`ciecie.calosc` się nie nadaje: rozpuszcza też kałużę i odłamki.)"""
import json
import os
import shutil
import subprocess
import sys

HERE, OUT = os.path.dirname(os.path.abspath(__file__)), os.path.abspath(sys.argv[1])
T = OUT + '/koniec'
P = list(range(34, 43))
for klatki, bez in (('19,20', P), ('21', P + list(range(8, 16))), ('22,23', P + list(range(7, 16)))):
    os.makedirs(T, exist_ok=True)
    for f in ('figure.js', 'parts.js', 'ruch.js'):
        shutil.copy(f'{HERE}/{f}', T)
    c = json.load(open(HERE + '/mat.json'))
    c['id'] = 'boss_fig_distiller'
    c['bryla']['wyrzuc'].append({'czesci': bez})
    json.dump(c, open(T + '/mat.json', 'w'))
    subprocess.run([sys.executable, '-B', HERE + '/../_mat/tasmy.py', T, OUT, '--mat=mat_b2', 'die:' + klatki], check=True)
    shutil.rmtree(T)
