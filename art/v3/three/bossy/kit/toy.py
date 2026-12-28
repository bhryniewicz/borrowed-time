#!/usr/bin/env python3
"""Farba „jak małe demony” dla figur bossów (29.12.2026): bufory bryły z render.mjs -> klatki z twardych plam tonu.
Zamiast paint.py: siatka komórek 2×2 px taśmy (ziarno małych demonów na ekranie), 5 tonów na materiał, tusz między częściami
i na uskokach, twarda alfa, bez mgły, poświaty i pędzla. Kolory w look_toy.json to barwy NA EKRANIE – odwrotność shadera
stworów (gain, gamma z balance.json albo `look` wpisu) liczy się tu.
python3 toy.py <katalog bossa> <raw> <wyniki> <id grafiki> [taśma:klatka …]      ok. 1 s na klatkę"""
import json, os, sys
import cv2, numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../../..'))
CELL = 2                      # px taśmy na komórkę; bufor ma 2 px na px taśmy
NB = ((0, 1), (0, -1), (1, 0), (-1, 0))


def entries():
    out = {}
    def walk(o):
        if isinstance(o, dict):
            if 'id' in o and 'file' in o: out[o['id']] = o
            for v in o.values(): walk(v)
        elif isinstance(o, list):
            for v in o: walk(v)
    walk(json.load(open(f'{ROOT}/data/assets.json'))); return out


def noise(X, Y, s, seed):
    """Szum przyklejony do układu postaci, więc plamy nie skaczą między klatkami."""
    g = np.random.default_rng(seed).random((256, 256)).astype(np.float32)
    return cv2.remap(g, np.float32((X / s + 300) % 254), np.float32((Y / s + 300) % 254), cv2.INTER_LINEAR)


def shift(a, d, fill):
    o = np.full_like(a, fill); h, w = a.shape[:2]; y, x = d
    o[max(0, y):h + min(0, y), max(0, x):w + min(0, x)] = a[max(0, -y):h + min(0, -y), max(0, -x):w + min(0, -x)]; return o


def paint(n, ao, key, mt, z, glow, lit, X, Y, L):
    """Wszystko w px bufora, wiersz 0 = góra. n: normalna + krycie, mt: numer materiału (0 = nic), z: głębia (dalej = więcej),
    glow: żar materiałów świecących 0–1, lit: barwny blask na ciele [(maska, kolor)], X, Y: układ postaci. -> RGBA px taśmy."""
    B = CELL * 2; H, W = mt.shape[0] // B * B, mt.shape[1] // B * B; h, w = H // B, W // B
    mean = lambda a: cv2.resize(np.float32(a[:H, :W]), (w, h), interpolation=cv2.INTER_AREA)
    a = n[..., 3] > .5; mt = np.where(a, mt, 0); ids = sorted(int(k) for k in L['mat'])
    share = np.stack([mean(mt == k) for k in ids]); boost = np.array([L.get('keep', {}).get(str(k), 1.) for k in ids])[:, None, None]
    m = np.array(ids)[np.argmax(share * boost, 0)]; solid = mean(a) >= L.get('cover', .42); m = np.where(solid, m, 0)
    cov = np.maximum(mean(a), 1e-3); avg = lambda v: mean(np.where(a, v, 0)) / cov
    zz, nx, ny, cao, ck, x, y = avg(z), avg(n[..., 0]), avg(n[..., 1]), avg(ao), avg(key), mean(X), mean(Y)
    # ton: światło z góry-lewej, duże plamy, na końcu równe stopnie
    t = .10 + .22 * cao * (.6 + .4 * ny) + .62 * ck * (.4 + .6 * cao) + (noise(x, y, .75, 5) - .5) * .26 + (noise(x, y, .22, 6) - .5) * .13
    t = t * (.80 + .20 * np.clip(y / L.get('height', 11), 0, 1)); g = avg(glow)
    img = np.zeros((h, w, 3), np.float32); top = np.zeros((h, w), int)
    for k in ids:
        r = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in L['ramp'][L['mat'][str(k)]]], np.float32); s = m == k
        v = g if k in L.get('glow', []) else np.clip(t + L.get('lift', {}).get(str(k), 0), 0, .999)
        q = np.clip((np.clip(v, 0, .999) * len(r)).astype(int), 0, len(r) - 1)
        lone = np.ones((h, w), bool)                                              # samotna komórka przejmuje ton sąsiada
        for d in NB: lone &= shift(q, d, 0) != q
        q = np.where(lone, shift(q, (0, 1), 0), q); img[s] = r[q[s]]
    # tusz: uskok głębi i granica materiałów po dalszej stronie, wklęsłe załamanie, cień pod sylwetką
    ink = np.zeros((h, w), bool); edge = np.zeros((h, w), bool); dz = L.get('ink_depth', .34)
    for d in NB:
        zn, mn = shift(zz, d, 99.), shift(m, d, 0)
        ink |= solid & (mn > 0) & (zz - zn > dz)
        ink |= solid & (mn > 0) & (mn != m) & (zz - zn > .02) & ~np.isin(m, L.get('glow', []))
        out = solid & (mn == 0); ink |= out & ((d[0] == -1) | (d[1] == -1))       # brzeg od dołu i od prawej
        edge |= out & ((d[0] == 1) | (d[1] == 1))
    fold = solid & (cao < L.get('ink_ao', .30)) & ~np.isin(m, L.get('glow', [])); ink |= fold
    for mask, col in lit:                                                          # blask latarni, pieca: dwa twarde stopnie
        v = np.clip(avg(mask), 0, 1); st = (np.floor(v * 3 + (noise(x, y, .3, 9) - .5) * .5).clip(0, 2) / 2)[..., None]
        img += np.array(col, np.float32) * 255 * st * (~np.isin(m, L.get('glow', [])))[..., None] * (.10 + img.mean(2, keepdims=True) / 255 * .9)
    edge &= ~ink & (nx * -.6 + ny * .7 > .1) & ~np.isin(m, L.get('glow', []))      # jasny grzbiet od światła
    img[edge] = img[edge] * 1.28 + 10; img[ink] = np.array([int(L.get('ink', '#100b12')[i:i + 2], 16) for i in (1, 3, 5)])
    # okruchy: pojedyncze komórki poza ciałem
    cnt, lab, st, _ = cv2.connectedComponentsWithStats(solid.astype(np.uint8), connectivity=8)
    for i in range(1, cnt):
        if st[i, cv2.CC_STAT_AREA] < 4: solid[lab == i] = False
    o = np.dstack([np.clip(img, 0, 255), solid * 255.]); o[~solid] = 0
    return np.repeat(np.repeat(o, CELL, 0), CELL, 1)


def unshade(o, art, E=None):
    """Barwa na ekranie -> barwa w pliku (shaders/creature.gdshader: pow(c, gamma) * gain)."""
    C = json.load(open(f'{ROOT}/data/balance.json'))['ui']['creature_look']; k = (E or entries())[art].get('look', {})
    gain, gamma = k.get('gain', C['boss_gain']), k.get('gamma', C['boss_gamma']); o = o.copy()
    o[..., :3] = np.clip(o[..., :3] / 255 / gain, 0, 1) ** (1 / gamma) * 255; return np.round(o).astype(np.uint8)


def frame(boss, raw, name, i):
    L = json.load(open(f'{boss}/look_toy.json')); M = json.load(open(f'{raw}/meta.json')); T = next(t for t in M['tapes'] if t['name'] == name)
    v, S = T['view'], M['px']; W, H = round((v[2] - v[0]) * S), round((v[3] - v[1]) * S)
    n, m, e = (np.fromfile(f'{raw}/{name}_{i}_{k}.f32', np.float32).reshape(H, W, 4)[::-1].copy() for k in range(3))
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); ga, gc = T['info'][i]['glow'] if 'info' in T else (1, 1)
    # siatka komórek zakotwiczona w stopach (0,0), żeby ziarno nie zależało od kadru taśmy
    lit = [(e[..., 0] * ga * L['power'][0], L['light_a']), (e[..., 1] * gc * L['power'][1], L['light_b'])]
    return paint(n, m[..., 0], m[..., 1], np.round(m[..., 2]).astype(int), m[..., 3], e[..., 2] * ga + e[..., 3] * gc, lit, xx / S + v[0], v[3] - yy / S, L)


if __name__ == '__main__':
    boss, raw, out, art, *only = sys.argv[1:]; os.makedirs(out, exist_ok=True); M = json.load(open(f'{raw}/meta.json')); E = entries()
    for t, i in [(j.split(':')[0], int(j.split(':')[1])) for j in only] or [(t['name'], i) for t in M['tapes'] for i in range(t['frames'])]:
        Image.fromarray(unshade(frame(boss, raw, t, i), art, E)).save(f'{out}/{t}_{i:02d}.png'); print(t, i, flush=True)
