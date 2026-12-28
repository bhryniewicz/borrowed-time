#!/usr/bin/env python3
"""Bufory bryły (kit/render.mjs) po jednej klatce, spakowane do .npz; ponawia, gdy przeglądarce zabraknie pamięci.
THREE_DIR=<pakiet three> python3 render.py <raw> [taśma | taśma:klatka …]   – pomija klatki, które już są (bez podania klatki)"""
import json, os, shutil, subprocess, sys, time
import numpy as np
from pathlib import Path

HERE = Path(__file__).resolve().parent; KIT = HERE.parents[1] / 'bossy/kit'
COUNT = {'idle': 8, 'walk': 16, 'attack': 9, 'hit': 4, 'die': 12}
raw = Path(sys.argv[1]); raw.mkdir(parents=True, exist_ok=True); jobs = []
tmp = Path(os.environ.get('BUFORY', raw)); tmp.mkdir(parents=True, exist_ok=True)  # surowe bufory (9 MB na klatkę) mogą iść do pamięci
for a in sys.argv[2:] or COUNT:
    t, _, i = a.partition(':'); jobs += [(t, int(i), True)] if i else [(t, k, False) for k in range(COUNT[t])]
for t, i, force in jobs:
    out = raw / f'{t}_{i}.npz'
    if out.exists() and not force: continue
    for attempt in range(12):
        t0 = time.time(); r = subprocess.run(['node', str(KIT / 'render.mjs'), str(HERE), str(tmp), f'{t}:{i}'], capture_output=True, text=True); f = [tmp / f'{t}_{i}_{k}.f32' for k in range(3)]
        if r.returncode == 0 and 'ERR' not in r.stdout and all(x.exists() for x in f): break
        if 'ERROR' in r.stdout: sys.exit(r.stdout)
        print('ponawiam', t, i, (r.stderr or r.stdout)[-160:].replace('\n', ' '), flush=True); time.sleep(8)
    else: sys.exit('nie da się wyrenderować')
    v = next(x for x in json.loads((tmp / 'meta.json').read_text())['tapes'] if x['name'] == t)['view']
    w, h = round((v[2] - v[0]) * 41), round((v[3] - v[1]) * 41)
    np.savez_compressed(out, b=np.stack([np.fromfile(x, np.float32).reshape(h, w, 4)[::-1] for x in f]).astype(np.float16))
    for x in f: x.unlink()
    if tmp != raw: shutil.copy(tmp / 'meta.json', raw / 'meta.json')
    print(t, i, round(time.time() - t0), 's', flush=True)
