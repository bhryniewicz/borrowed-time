#!/usr/bin/env python3
"""Matowe dzwony Komornika: dzwon z piersi (nakładka boss_fig_bell_bailiff_bell: 0 – bije, 1 – pęknięty; z bryły figury) i dzwony umiejętności
(boss_fx_bell_bailiff_bell: 0–8 wychył, 9 = pęknięty; ikony) rysowane wprost, wymiary i wychył z bossy/boss_4/fx/bell.js. Barwy na ekranie.
THREE_DIR=<pakiet three> python3 -B mat_fx.py <katalog roboczy> [--gra]"""
import json
import os
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE + '/../_mat', HERE]
import mat_look
from mat_hook import farba

ROOT, hx = mat_look.ROOT, mat_look.hx
OUT = os.path.abspath(sys.argv[1])
CEL = ROOT + '/assets/sprites/v3/cellar' if '--gra' in sys.argv else OUT + '/fx'
CFG = json.load(open(HERE + '/mat.json'))
P = mat_look.preset('mat_b2', CFG)
INK = P['kontur']
DZWON = [*CFG['grupy']['dzwony']['tony'], CFG['grupy']['dzwony']['krawedz']]
BIJE = ['#94606a', '#dc9f92', '#ffd9bc', '#fff0dc']
MARTWY = ['#2f2a35', '#4b4550', '#6b6470', '#8f8793']
UCHO = CFG['grupy']['ucha']['tony']
S = 4                                                                       # nadpróbkowanie
# półobrys dzwonu [połowa szerokości, odległość od zawieszenia], px taśmy
PROF = [(14, 35), (27, 39), (36, 49), (39, 64), (41, 90), (45, 114), (54, 136), (66, 153), (74, 163), (74, 169)]


def pas(y0, y1, n=12):
    """Poziomy pas na płaszczu (obręcz), lekko wygięty ku widzowi."""
    w = lambda y: float(np.interp(y, [p[1] for p in PROF], [p[0] for p in PROF]))
    luk = lambda y: [(w(y) * t, y + 6 * (1 - t * t)) for t in np.linspace(-1, 1, n)]
    return luk(y0) + luk(y1)[::-1]


def dzwon(w, h, hang, a, tony, k=1., serce=0., pekniety=False, obrys=6.):
    """Jeden dzwon; hang – zawieszenie, a – wychył [rad], k – skala, obrys – grubość konturu [px pliku]."""
    W, H = w * S, h * S
    img, alf = np.zeros((H, W, 3), np.float32), np.zeros((H, W), np.uint8)
    c, s = np.cos(a), np.sin(a)
    tr = lambda pts, b=0.: np.round([((hang[0] + k * (x * c + y * s)) * S, (hang[1] + k * (-x * s + y * c)) * S) for x, y in pts]).astype(np.int32)

    def maska(pts=None, kolo=None, linia=None, gr=0):
        m = np.zeros((H, W), np.uint8)
        if pts is not None:
            cv2.fillPoly(m, [tr(pts)], 1)
        if kolo is not None:
            x, y, rx, ry = kolo
            cv2.fillPoly(m, [tr([(x + rx * np.cos(t), y + ry * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 80)])], 1)
        if linia is not None:
            cv2.polylines(m, [tr(linia)], False, 1, max(1, int(gr * k * S)))
        return m

    def kladz(m, t, sw=0., ci=0., kontur=1.):
        nonlocal alf
        if kontur:
            r = max(1, int(obrys * S * kontur / 2))
            q = cv2.dilate(m, mat_look.disk(r))
            img[q > 0], alf = hx(INK), alf | q
        img[m > 0] = hx(t[1])
        for d, kol, z in ((ci, t[0], -1), (sw, t[2], 1)):                    # cień z prawej-dołu, światło z lewej-góry
            if d:
                d *= k * S
                q = cv2.warpAffine(m, np.float32([[1, 0, z * d], [0, 1, z * d * .35]]), (W, H), flags=cv2.INTER_NEAREST)
                img[(m > 0) & (q == 0)] = hx(kol)
        alf |= m

    kladz(maska(kolo=(0, 13, 11, 17)) & (1 - maska(kolo=(0, 13, 4.5, 9))), MARTWY if pekniety else UCHO, 2, 3, .8)
    kladz(maska(kolo=(0, 34, 13, 10)), MARTWY if pekniety else UCHO, 3, 4, .8)
    wnetrze = maska(kolo=(0, 167, 74, 20))
    kladz(wnetrze, ['#1d1521'] * 3)
    plaszcz = maska(PROF + [(74 * np.cos(t), 167 - 15 * np.sin(t)) for t in np.linspace(0, np.pi, 40)] + [(-x, y) for x, y in PROF[::-1]])
    kladz(plaszcz, tony, 24, 34)
    for y0, y1 in ((57, 61), (128, 133)):                                    # dwie obręcze: sama linia
        img[(maska(pas(y0, y1)) & plaszcz) > 0] = hx(tony[0])
    kladz(maska(kolo=(serce, 176, 14, 15)), [tony[0], tony[0], tony[1]], 9, 0)
    if pekniety:
        rysa = maska(linia=[(14, 172), (8, 150), (18, 134), (4, 116), (12, 97), (0, 80)], gr=6) | maska(linia=[(18, 134), (36, 126)], gr=4.5) | maska([(4, 172), (9, 150), (22, 153), (26, 172)])
        img[(rysa & (plaszcz | wnetrze)) > 0] = hx(INK)
    o = cv2.resize(np.dstack([img * alf[..., None], alf.astype(np.float32)]), (w, h), interpolation=cv2.INTER_AREA)
    o[..., :3] /= np.maximum(o[..., 3:], 1e-3)
    return o


def zapisz(n, im):
    m = (im[..., 3] > .004).astype(np.float32)                              # barwa sąsiadów pod przezroczystością
    q = cv2.GaussianBlur(im[..., :3] * m[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(m, (0, 0), 2), 1e-3)[..., None]
    c = np.dstack([np.where(m[..., None] > 0, im[..., :3], q), im[..., 3]])
    Image.fromarray(np.uint8(np.clip(c, 0, 1) * 255 + .5)).save(f'{CEL}/{n}.png', optimize=True)
    print(n, im.shape[1], im.shape[0])


def piers():
    """Pierwszy dzwon figury w pozie `dzwon`, czub w (24, 6): ta sama bryła i farba co taśmy, inne tony."""
    d, (w, h, ax, ay) = OUT + '/raw_dzwon', CFG['kadr']
    subprocess.run(['node', HERE + '/../_mat/bufory.mjs', HERE, d, 'dzwon:0'], check=True, capture_output=True)
    js = "import {registerHooks} from 'node:module';import {pathToFileURL as u} from 'node:url';registerHooks({resolve:(s,c,n)=>s==='three'?{url:u(process.env.THREE_DIR+'/build/three.module.js').href,shortCircuit:true}:n(s,c)});const F=await import(u(process.argv[1]).href);console.log(JSON.stringify(F.build('dzwon',0).spots[0]))"
    x, y = json.loads(subprocess.run(['node', '--input-type=module', '-e', js, HERE + '/figure.js'], check=True, capture_output=True, text=True).stdout)[:2]
    x, y, out = round(ax + x * 32), round(ay - y * 32), []
    for tony in (BIJE, MARTWY):
        g = {**CFG['grupy'], 'dzwony': {**CFG['grupy']['dzwony'], 'tony': tony[:3], 'krawedz': tony[3]}, 'serca': {**CFG['grupy']['serca'], 'tony': [tony[0], tony[0], tony[1]]}}
        b = mat_look.z_plikow(d + '/dzwon_0', w, h, json.load(open(d + '/meta.json'))['px'] // 32, HEAT=1., klatka=('dzwon', 0))
        out.append(mat_look.paint(b, {**CFG, 'grupy': g}, P, farba)[y - 6:y + 42, x - 24:x + 24].astype(np.float32) / 255)
    shutil.rmtree(d)
    a = cv2.resize(out[1], None, fx=8, fy=8, interpolation=cv2.INTER_LINEAR)  # pęknięcie grubą linią w kolorze konturu
    m = np.zeros(a.shape[:2], np.uint8)
    cv2.polylines(m, [np.int32([(25, 9), (22, 14), (27, 18), (24, 23), (27, 30)]) * 8, np.int32([(27, 18), (32, 21)]) * 8], False, 1, 14)
    a[m > 0, :3] = hx(INK)
    out[1] = np.dstack([cv2.resize(a, (48, 48), interpolation=cv2.INTER_AREA)[..., :3], out[1][..., 3]])
    return np.hstack(out)


if __name__ == '__main__':
    os.makedirs(CEL, exist_ok=True)
    wych = [np.sin((i - 4) / 4 * np.pi / 2) * .60 for i in range(9)]
    kl = [dzwon(320, 226, (160, 28), a, DZWON, .97, serce=-26 * a / .6 if abs(a) < .58 else 26 * np.sign(a)) for a in wych]
    zapisz('boss_fx_bell_bailiff_bell', np.hstack(kl + [dzwon(320, 226, (160, 28), 0, MARTWY, .97, pekniety=True)]))
    for n, t in (('icon', DZWON), ('icon_out', MARTWY)):
        zapisz('boss_fx_bell_bailiff_' + n, dzwon(96, 96, (48, 6), 0, t, .44, pekniety=n == 'icon_out', obrys=5.5))
    zapisz('boss_fig_bell_bailiff_bell', piers())
