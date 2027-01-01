#!/usr/bin/env python3
"""Matowa aura anioła (taśmy boss_fig_angel_nimbus_aura_*): dwa płaskie, gładkie stopnie wokół sylwetki zamiast trzech poszarpanych.
python3 -B aura.py <roboczy z piorun.py> [--gra]   → taśmy aury do <roboczy>, z --gra także do gry (kl/ = klatki bez piorunów); rozmiar, kolumny, anchor i nazwy z manifestu, siła i faza z ruch.js."""
import json
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../../..')
ID, AX, AY = 'boss_fig_angel_nimbus', 448, 624
STOPNIE = [(22, (74, 92, 142), 92), (9, (128, 152, 196), 150)]   # zasięg w px taśmy, barwa, krycie; przygaszony błękit szaty (1.01.2027), nie biel
MAN = {a['id']: a for a in json.load(open(ROOT + '/data/assets.json'))['assets'] if a['id'].startswith(ID)}
JS = "import('./ruch.js').then((m) => { const o = {}; for (const t of m.TAPES) o[t.name] = Array.from({ length: t.frames }, (_, i) => m.pose(t.name, i).aura); console.log(JSON.stringify(o)); })"
MOC = json.loads(subprocess.run(['node', '--input-type=module', '-e', JS], cwd=HERE, check=True, capture_output=True, text=True).stdout)


def aura(alfa, ph, moc):
    a = cv2.morphologyEx((alfa > 40).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31)))
    d = cv2.distanceTransform(1 - a, cv2.DIST_L2, 5)
    d = cv2.GaussianBlur(np.where(a > 0, -cv2.distanceTransform(a, cv2.DIST_L2, 5), d), (0, 0), 6)   # wygładzony brzeg bez załamań
    p, o = moc * (1 + .14 * np.sin(2 * np.pi * ph)), np.zeros((*d.shape, 4), np.float32)
    o[..., :3] = STOPNIE[0][1]
    for r, c, k in STOPNIE if moc > .02 else []:
        w = np.clip((r * p - d) / 1.5 + .5, 0, 1)[..., None]
        o = o * (1 - w) + np.float32([*c, k]) * w
    return cv2.resize(o, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)


for n, moce in MOC.items():
    e = MAN[f'{ID}_aura_{n}']
    (w, h), (ax, ay), f = e['size'], e['anchor'], f"{ROOT}/{e['file']}"
    old = Image.open(f)
    cols, P = old.width // w, np.zeros((old.height, old.width, 4), np.uint8)
    assert len(moce) == e['frames']
    for i, m in enumerate(moce):
        full = aura(np.asarray(Image.open(f'{sys.argv[1]}/kl/{n}_{i:02d}.png'))[..., 3], i / len(moce), m)
        pad = cv2.copyMakeBorder(full, h, h, w, w, cv2.BORDER_CONSTANT, value=(*STOPNIE[0][1], 0))
        x0, y0 = AX // 2 - ax + w, AY // 2 - ay + h
        c = pad[y0:y0 + h, x0:x0 + w]
        if pad[..., 3].sum() > c[..., 3].sum() + 1:
            print(f'{n}:{i} aura przycięta o {pad[..., 3].sum() / c[..., 3].sum() - 1:.2%}')
        P[i // cols * h:i // cols * h + h, i % cols * w:i % cols * w + w] = c.round()
    for cel in [f'{sys.argv[1]}/{os.path.basename(f)}'] + ([f] if '--gra' in sys.argv else []):
        Image.fromarray(P).save(cel)
    print(n, 'ok')
