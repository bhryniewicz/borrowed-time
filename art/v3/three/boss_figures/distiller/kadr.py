#!/usr/bin/env python3
"""Kadr taśm z figure.js (BOX) -> wpisy boss_fig_distiller_* w data/assets.json i regiony w .tres; reszta plików nietknięta.
python3 kadr.py <raw/meta.json>; potem ../../bossy/kit/pack_same.py wkleja klatki."""
import json, os, re, sys
from pathlib import Path

ROOT, ART = Path(__file__).resolve().parents[5], 'boss_fig_distiller'
SRC = 'three.js: art/v3/three/boss_figures/distiller/ (29.12.2026, styl małych demonów – ROBOCZE)'
tapes = {t['name']: [round(v * 41) for v in t['view']] for t in json.loads(Path(sys.argv[1]).read_text())['tapes']}
f = ROOT / 'data/assets.json'; tres = ROOT / f'assets/anim/boss/{ART}/{ART}.tres'; r = tres.read_text(); ref = dict(re.findall(rf'path="[^"]*{ART}_(\w+)\.png" id="([^"]+)"', r))
s = f.read_text().split('\n')
for k, line in enumerate(s):
    m = re.match(rf'\s*\{{"id": "({ART}(?:_(\w+))?|boss_fx_distiller_(?:glass|map))"', line)
    if not m: continue
    line = re.sub(r'"source": "[^"]*"', f'"source": "{SRC}"', line); t = m[2]
    if t in tapes:
        x0, y0, x1, y1 = tapes[t]; w, h = x1 - x0, y1 - y0
        line = re.sub(r'"size": \[[^\]]*\]', f'"size": [{w}, {h}]', line); line = re.sub(r'"anchor": \[[^\]]*\]', f'"anchor": [{-x0}, {y1}]', line)
        n = iter(range(99)); r = re.sub(rf'(atlas = ExtResource\("{re.escape(ref[t])}"\)\nregion = )Rect2\([^)]*\)', lambda q: f'{q[1]}Rect2({next(n) * w}, 0, {w}, {h})', r)
    s[k] = line
tmp = f.with_suffix('.distiller.tmp'); tmp.write_text('\n'.join(s)); json.loads(tmp.read_text()); os.replace(tmp, f); tres.write_text(r)
