#!/usr/bin/env python3
"""Matowe części umiejętności Dozorcy: latarnia do wiersza przy pasku (świeci / zgasła), zgaszona latarnia nakładana na figurę, koło zaworu.
THREE_DIR=<pakiet three> python3 -B mat_fx.py <wynik> [--gra]   → boiler_warden_{lantern,lantern_out,lantern_dark,valve}.png (rozmiary i kadr jak dotąd)
Latarnie to ta sama bryła i farba co na taśmach. Zawór: przemalowany plik z archiwum. Krąg światła (pool) zostaje malowany."""
import json
import os
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE + '/../_mat')
import mat_look
from mat_look import hx

ROOT = mat_look.ROOT
ARCH = ROOT + '/art/v3/archiwum_bossy_przed_matem/boiler_warden/boss_fx'
CFG = json.load(open(HERE + '/mat.json'))
P = mat_look.preset('mat_b2', CFG)
TW, TH, AX, AY = CFG['kadr']
LAMPA = 137                                                                # części latarni: od tego numeru (G.lamp0 w figure.js)
SRODEK = json.load(open(ROOT + '/data/boss_fx/boiler_warden.json'))['dark_mid']
blur = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)


def latarnia(out, tape, i, cfg=CFG):
    d = out + '/raw_fx'
    subprocess.run(['node', HERE + '/../_mat/bufory.mjs', HERE, d, f'{tape}:{i}'], check=True, capture_output=True)
    J = json.load(open(d + '/meta.json'))
    b = mat_look.z_plikow(f'{d}/{tape}_{i}', TW, TH, J['px'] // 32, HEAT=J['poza'][f'{tape}_{i}'].get('dim', 1.), klatka=(tape, i))
    b['part'] = np.where(b['part'] >= LAMPA, b['part'], 0)
    shutil.rmtree(d)
    return Image.fromarray(mat_look.paint(b, cfg, P))


def w_kadr(im, size):
    """Latarnia wpisana w kadr pliku ikony."""
    im = im.crop(im.getbbox()).convert('RGBa')
    k = min((size[0] - 2) / im.width, (size[1] - 2) / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS).convert('RGBA')
    o = Image.new('RGBA', size)
    o.paste(im, ((size[0] - im.width) // 2, (size[1] - im.height) // 2))
    return o


def zawor():
    S = 4
    a = np.asarray(Image.open(ARCH + '/boiler_warden_valve.png')).astype(np.float32) / 255
    h, w = a.shape[:2]
    a = cv2.resize(a, (w * S, h * S), interpolation=cv2.INTER_CUBIC)
    m = (blur(a[..., 3], 2.) > .5).astype(np.uint8)
    y, x = np.mgrid[0:h * S, 0:w * S].astype(np.float32) / S
    r = np.hypot(x - w / 2, y - h / 2)
    d = cv2.distanceTransform(m, cv2.DIST_L2, 5) / S
    piasta = r < 27                                                        # środek z numerem
    ny, nx = np.gradient(blur(np.minimum(d, 11), 2.2 * S) * S)
    t = .5 + (nx * .5 + ny * .85) * .55
    img = np.zeros((h * S, w * S, 3), np.float32)
    for tony, k, v in ((['#8f3a2c', '#c4572f', '#e88a48'], ~piasta, t), (['#3d4159', '#525872', '#8791a6'], piasta, .62 - (r - 10) / 90 - (y - h / 2) / 60)):
        n = (v > .40).astype(int) + (v > .72).astype(int)
        img[k] = np.stack([hx(c) for c in tony])[n[k]]
    tusz = np.minimum(d, np.abs(r - 27) + .8) < 4.2
    img = blur(img, .35 * S)
    img[tusz & (m > 0)] = hx(P['kontur'])
    o = cv2.resize(np.dstack([img * m[..., None], m.astype(np.float32)]), (w, h), interpolation=cv2.INTER_AREA)
    o[..., :3] /= np.maximum(o[..., 3:], 1e-3)
    return Image.fromarray(np.uint8(np.clip(o * 255 + .5, 0, 255)))


if __name__ == '__main__':
    O = os.path.abspath(sys.argv[1])
    os.makedirs(O, exist_ok=True)
    F = {'valve': zawor()}
    ciemna = latarnia(O, 'lamp', 0)
    gx, gy, obrot = json.loads(subprocess.run(['node', '--input-type=module', '-e', f"""
import {{ registerHooks }} from 'node:module'; import {{ pathToFileURL as u }} from 'node:url';
registerHooks({{ resolve: (s, c, n) => s === 'three' ? {{ url: u(process.env.THREE_DIR + '/build/three.module.js').href, shortCircuit: true }} : n(s, c) }});
const F = await import(u('{HERE}/figure.js').href), l = F.lampAt('lamp', 0), b = l[2]; console.log(JSON.stringify([l[0], l[1], l[2]]));"""], check=True, capture_output=True, text=True).stdout)
    gx, gy = AX + 32 * (gx + 3.3 * np.sin(obrot)), AY - 32 * (gy - 3.3 * np.cos(obrot))   # szkło, jak glass() w figure.js
    print('szkło', gx, gy, 'obrót', obrot, 'obrys', ciemna.getbbox())
    w, h = Image.open(ARCH + '/boiler_warden_lantern_dark.png').size
    x, y = round(gx - SRODEK[0]), round(gy - SRODEK[1])
    F['lantern_dark'] = Image.fromarray(mat_look.unshade(np.asarray(ciemna.crop((x, y, x + w, y + h)))))
    size = Image.open(ARCH + '/boiler_warden_lantern.png').size
    F['lantern'] = w_kadr(latarnia(O, 'idle', 4), size)
    szare = json.loads(json.dumps(CFG))
    szare['grupy']['szklo']['tony'] = ['#14131d', '#1b1a26', '#25263a']
    F['lantern_out'] = w_kadr(latarnia(O, 'lamp', 0, szare), size)
    for n, im in F.items():
        for d in [O] + ([ROOT + '/assets/sprites/v3/boss_fx'] if '--gra' in sys.argv else []):
            im.save(f'{d}/boiler_warden_{n}.png')
