"""Most między tasma.py (rysuj.py) a bryłami three.js klasy tesla: każda taśma ma własny kadr, render idzie z zapasem dookoła
(kafel wiązki bez konturu na brzegu), a prąd dostaje płaską poświatę jednym tonem. W rysuj.py: TASMY = {...}; klatka = most(__file__, TASMY)."""
import json
import os
import subprocess
import tempfile

import cv2
import numpy as np
import farba
import mat_look

KIT = os.path.dirname(os.path.abspath(__file__))
MAT = os.path.join(KIT, '../../../boss_figures/_mat')
CFG = json.load(open(KIT + '/mat.json'))


def most(plik, tasmy):
    kat, gotowe = os.path.dirname(os.path.abspath(plik)), {}

    def render(t, n):
        (w, h), (ax, ay), z = tasmy[t]['kadr'], tasmy[t]['anchor'], 24                                   # zapas: bez konturu na brzegu kadru
        cfg = {**CFG, 'kadr': [w + 2 * z, h + 2 * z, ax + z, ay + z]}
        px = int(os.environ.get('PX', 128))
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(tmp + '/k')
            open(tmp + '/k/mat.json', 'w').write(json.dumps(cfg))
            open(tmp + '/k/figure.js', 'w').write(f"export * from '{kat}/figure.js';")
            open(tmp + '/k/ruch.js', 'w').write('')
            open(tmp + '/k/package.json', 'w').write('{"type": "module"}')
            subprocess.run(['node', MAT + '/bufory.mjs', tmp + '/k', tmp + '/raw', *[f'{t}:{i}' for i in range(n)]], check=True,
                           stdout=subprocess.DEVNULL, env={**os.environ, 'PX': str(px)})
            for i in range(n):
                b = mat_look.z_plikow(f'{tmp}/raw/{t}_{i}', w + 2 * z, h + 2 * z, px // 32)
                o = mat_look.paint(b, cfg, mat_look.preset('mat_b2', cfg)).astype(np.float32) / 255
                zar = cv2.resize(np.isin(b['m'], [1, 2]).astype(np.float32) * (b['part'] > 0), (w + 2 * z, h + 2 * z), interpolation=cv2.INTER_AREA)
                r = tasmy[t].get('luna', CFG['poswiata_px'])
                if r and zar.max() > .5:                                    # poświata: jeden ton, miękki tylko sam brzeg
                    d = cv2.distanceTransform((zar < .5).astype(np.uint8), cv2.DIST_L2, 5)
                    g = np.clip(r - d, 0, 1) * CFG['poswiata_sila']
                    a = o[..., 3] + g * (1 - o[..., 3])
                    o[..., :3] = (o[..., :3] * o[..., 3:] + farba.hx(CFG['poswiata']) * (g * (1 - o[..., 3]))[..., None]) / np.maximum(a, 1e-3)[..., None]
                    o[..., 3] = a
                gotowe[t, i] = o[z:z + h, z:z + w]

    def klatka(t, i, n):
        if (t, i) not in gotowe:
            render(t, n)
        return np.repeat(np.repeat(gotowe[t, i], farba.S, 0), farba.S, 1)
    return klatka
