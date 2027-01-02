#!/usr/bin/env python3
"""Powrót figury bossa do wersji sprzed v5 jednym krokiem: python3 -B art/v3/archiwum_bossy_przed_v5/wroc.py chain_brute [--manifest-lock=<plik>]
Przywraca taśmy, .tres, sprite i wpisy manifestu boss_fig_<boss>*; potem: godot --headless --path . --import. Źródła v5 zostają w art/v3/three/boss_figures/<boss>_v5/."""
import fcntl
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../..')
boss = next(a for a in sys.argv[1:] if not a.startswith('--'))
lock = next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--manifest-lock=')), '/tmp/bt_manifest.lock')
ID, A = f'boss_fig_{boss}', f'{HERE}/{boss}'
E = {e['id']: e for e in json.load(open(A + '/wpisy_manifestu.json'))}
with open(lock, 'w') as lk:
    fcntl.flock(lk, fcntl.LOCK_EX)
    shutil.copytree(f'{A}/{ID}', f'{ROOT}/assets/anim/boss/{ID}', dirs_exist_ok=True)
    for x in ('.png', '.png.import'):
        shutil.copy2(f'{A}/{ID}{x}', f'{ROOT}/assets/sprites/v3/cellar/{ID}{x}')
    f = ROOT + '/data/assets.json'
    D = json.load(open(f))
    D['assets'] = [E.get(a['id'], a) for a in D['assets']]
    open(f + '.tmp', 'w').write(json.dumps(D, ensure_ascii=False, indent=2) + '\n')
    os.replace(f + '.tmp', f)
print('przywrócone:', *E)
