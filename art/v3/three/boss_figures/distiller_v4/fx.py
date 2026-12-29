#!/usr/bin/env python3
"""Efekty umiejętności destylatora tą samą farbą co postać: szkło (puste, pełne), mapa kolby na klatkach taśm, oprawa, ssawka, wąż, opar, rozprysk.
THREE_DIR=<pakiet three> python3 fx.py <wynik z tasmy.py> [--gra]   --gra: assets/sprites/v3/boss_fx/ i `map` + `mouth` w data/boss_fx/distiller.json"""
import json, math, os, re, subprocess, sys
import cv2, numpy as np
from PIL import Image
import paint
from paint import hx, vn
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(HERE + '/../../../../..'); O = os.path.abspath(sys.argv[1]); L = json.load(open(HERE + '/look.json')); R, ID = L['ramp'], 'boss_fx_distiller'
WHOLE = 9  # tyle klatek śmierci ma całą kolbę
CELL, COLS, USED = 176, 8, ['idle', 'walk', 'attack', 'hit', 'die']
INK = hx('#0d0a10'); pick = lambda ramp, v: np.stack([hx(x) for x in ramp])[np.clip((v * len(ramp)).astype(int), 0, len(ramp) - 1)]


def glass(full):
    n = 256; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); x, y = ((xx + .5) / n * 2 - 1) * 1.04, -((yy + .5) / n * 2 - 1) * 1.04; r = np.hypot(x, y)
    Q = dict(level=1.35 if full else .12, slosh=0, ph=.6, boil=.4 if full else 0, flow=0, pulse=0, light=1 if full else .3, stir=.5, crack=0); c = paint.flask(x, y, Q, L['glass']); c[r > .97] = INK
    return np.dstack([np.clip(c, 0, 255), (r <= 1.02) * 255]).astype(np.uint8)


def mapa(boxes):
    cells, spots = [], {}
    for t in USED:
        spots[t] = []
        for i in range(WHOLE if t == 'die' else boxes[t]):
            z = np.load(f'{O}/kl/{t}_{i:02d}.npz'); a, gx, gy = z['on'], z['gx'], z['gy']; y, x = np.where(a); x0, y0 = int(x.min() + x.max() + 1) // 2 - CELL // 2, int(y.min() + y.max() + 1) // 2 - CELL // 2
            c = np.zeros((CELL, CELL, 4), np.float32); c[..., 2] = 1; c[y - y0, x - x0] = np.stack([gx[y, x] * .5 + .5, gy[y, x] * .5 + .5, np.ones(len(x)), np.ones(len(x))], 1)
            A = np.stack([x, y, np.ones(len(x))], 1); f = [np.linalg.lstsq(A, g[y, x], rcond=None)[0] for g in (gx, gy)]; at = lambda u, v: np.linalg.solve([f[0][:2], f[1][:2]], [u - f[0][2], v - f[1][2]]) - (272, 424)
            cells.append(c); n, m = at(-.2, 1.08), at(0, 0); spots[t].append([round(float(v), 1) for v in (x0 - 272, y0 - 424, *n, *m)])
    o = np.zeros((math.ceil(len(cells) / COLS) * CELL, COLS * CELL, 4), np.float32)
    for k, c in enumerate(cells): o[k // COLS * CELL:(k // COLS + 1) * CELL, k % COLS * CELL:(k % COLS + 1) * CELL] = c
    return np.round(np.clip(o, 0, 1) * 255).astype(np.uint8), spots


def kontur(o, r=3):
    a = (o[..., 3] > 0).astype(np.uint8); d = cv2.dilate(a, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1,) * 2)) > 0; o = o.copy(); k = d & (a == 0); o[k] = (*INK, 255); return o


def bryly():
    """Oprawa i ssawka z tych samych klocków co postać (gadget w figure.js)."""
    d = O + '/raw'; subprocess.run(['node', HERE + '/siatki.mjs', d, '128', 'mount:0', 'cup:0'], check=True); subprocess.run([d + '/raster', '128', d + '/mount_0', d + '/cup_0'], check=True)
    f = lambda n, x, y, w: kontur(paint.paint(f'{d}/{n}_0'))[y:y + w, x:x + w]
    return f('mount', 272 - 128, 424 - 224 - 128, 256), f('cup', 272 - 64, 424 - 224 - 64, 128)


def waz():
    """Odcinek węża, okres 96 px: karby co 16 px."""
    yy, xx = np.mgrid[0:60, 0:96].astype(np.float32); v = (yy - 29.5) / 25; per = lambda s, e: np.sin(xx / 96 * math.tau * e + s) ; bulge = np.abs(((xx + 2) % 16) - 8) / 8; h = 25 - 3.5 * bulge ** 2; k = np.abs(yy - 29.5) < h
    t = .60 - .38 * v - .42 * np.abs(v) ** 3 - .30 * bulge ** 3 + .07 * per(1.3, 3) * np.sin(yy * .5) + .10 * (vn(np.minimum(xx, 95 - xx) / 5, yy / 5, 5) - .5); o = np.zeros((60, 96, 4), np.uint8); o[..., :3] = pick(R['8'], np.clip(t, 0, .99)); o[..., 3] = k * 255; o[k & (((xx + 2) % 16) < 1.5)] = (*INK, 255)
    o = np.concatenate([o] * 3, 1); return kontur(o, 3)[:, 96:192]


def opar(i):
    """Opar z dzioba przy zakrztuszeniu: kłęby w prawo i w górę, rzedną dziurami."""
    n, t = 192, i / 7; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n; d = np.full((n, n), 9., np.float32)
    for dx, dy, r in ((0, 0, .9), (.3, -.2, .85), (.52, .06, 1), (.78, -.28, .95), (.98, .02, .8), (.62, -.46, .6)): d = np.minimum(d, np.hypot(xx - .14 - dx * (.18 + .52 * t ** .6), (yy - (.6 + dy * (.3 + .6 * t) - .2 * t * t)) * 1.2) / (r * (.09 + .15 * t ** .7)))
    f = .6 * vn(xx * 16 - t * 2, yy * 16 + t * 4, 3) + .4 * vn(xx * 38, yy * 38 + t * 5, 4); k = (d + (f - .5) * .9 < 1) & (f > -.1 + 1.0 * max(0, t - .25) ** 1.2); o = np.zeros((n, n, 4), np.uint8); o[..., :3] = pick(R['13'], np.clip(.62 - .30 * d + .5 * (f - .4) - .25 * (yy - .45), 0, .99)); o[..., 3] = k * 255; return kontur(o, 2)


def rozprysk(i):
    """Rozbita pełna kolba: odłamki i krople z (0,5; 0,42) kadru."""
    n, r = 352, np.random.default_rng(9); o = np.zeros((n, n, 4), np.uint8); u, t, fl = 35., .05 + i * .075, -4.6; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); P = lambda x, y: (n / 2 + x * u, n * .42 - y * u)
    if i < 3:                                                                                # pierwszy chlust
        x, y = xx - n / 2, yy - n * .42; an = np.arctan2(y, x); rr = np.hypot(x, y) / (u * (1.5 + i * .8)) + .55 * (vn(np.cos(an) * 5 + 9, np.sin(an) * 5 + 9, 31 + i) - .5); k = (rr < 1) & (rr > -.35 + .42 * i); o[k] = np.dstack([pick(R['15'], np.clip(1.05 - rr * .8, 0, .99)), np.full((n, n), 255.)]).astype(np.uint8)[k]
    for j in range(90):
        a, v, q = r.uniform(-.5, 3.6), r.uniform(1.5, 8), r.uniform(.03, .11) * u; y = math.sin(a) * v * t - 14 * t * t; vx, vy = math.cos(a) * v * 1.2, math.sin(a) * v - 28 * t; land = y < fl; p = P(vx * t, max(fl, y)); s = math.hypot(vx, vy); q *= max(0, 1 - .22 * max(0, i - 4))
        if q > .8: cv2.ellipse(o, (int(p[0]), int(p[1])), (max(1, int(q * (1.8 if land else 1.5))), max(1, int(q * (.5 if land else .8)))), 0 if land else math.degrees(math.atan2(-vy, vx)), 0, 360, (*map(int, hx(R['15'][2 + j % 3])), 255), -1)
    for j in range(26):
        a, v, q = r.uniform(0, math.tau), r.uniform(2, 7.5), r.uniform(.16, .42) * u * (1 - .12 * max(0, i - 4)); x, y = P(math.cos(a) * v * t * 1.3, max(fl, .2 + math.sin(a) * v * t - 13 * t * t)); b = r.uniform(0, 6) + i * .8; p = np.array([[x + math.cos(b + e) * q * z, y + math.sin(b + e) * q * z] for e, z in ((0, 1.2), (2.3, .6), (3.6, .9))])
        cv2.fillPoly(o, [p.astype(np.int32)], (*map(int, hx(R['14'][2 + j % 3])), 255)); cv2.line(o, *[tuple(map(int, z)) for z in p[:2]], (*map(int, hx(R['14'][4])), 255), 1)
    return kontur(o, 2)


if __name__ == '__main__':
    B = {t: m['frames'] for t, m in json.load(open(O + '/tasmy.json')).items()}; M, spots = mapa(B); mount, cup = bryly(); game = '--gra' in sys.argv; out = ROOT + '/assets/sprites/v3/boss_fx' if game else O
    for n, a in dict(glass=np.concatenate([glass(0), glass(1)], 1), map=M, mount=mount, cup=cup, hose=waz(), puff=np.concatenate([opar(i) for i in range(8)], 1), burst=np.concatenate([rozprysk(i) for i in range(8)], 1)).items(): Image.fromarray(a.astype(np.uint8)).save(f'{out}/{ID}_{n}.png'); print(n, a.shape)
    if game:
        f = ROOT + '/data/boss_fx/distiller.json'; d = json.load(open(f)); d['map'] = {'cell': CELL, 'cols': COLS, 'order': USED, 'spots': spots}; d['mouth'] = [79, -93]; d['note'] = d['note'].split(' map:')[0] + ' map: miejsca kolby na taśmach postaci (pisze art/v3/three/boss_figures/distiller_v4/fx.py) – spots: [x, y wycinka, x, y szyjki, x, y środka], px taśmy od stóp; śmierć tylko do pęknięcia kolby'
        open(f, 'w').write(re.sub(r'\[\s+([-\d.,\s]+?)\s+\]', lambda m: '[' + re.sub(r'\s+', ' ', m[1]) + ']', json.dumps(d, ensure_ascii=False, indent=2)) + '\n')
