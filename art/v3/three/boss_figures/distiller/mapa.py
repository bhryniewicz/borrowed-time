#!/usr/bin/env python3
"""Mapa kolby (R, G = punkt na szkle, A = widoczne szkło) z tych samych buforów co figura i szkło w płaskich tonach.
python3 mapa.py <raw> <katalog> [--gra]     --gra: assets/sprites/v3/boss_fx/ i `map` w data/boss_fx/distiller.json"""
import json, math, re, sys
from pathlib import Path

import cv2
import numpy as np
from maluj import RAMP, U, load, screen, toy

ID, CELL, COLS, USED = 'boss_fx_distiller', 152, 8, {'idle': 8, 'walk': 16, 'attack': 9, 'hit': 4, 'die': 4}
ROOT = Path(toy.ROOT)


def cell(raw, t, i):
    o, b, v = screen(raw, t, i); big = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)  # noqa: E731
    seen = (o[..., 3] > 128) & np.any([np.all(o[..., :3] == c, 2) for c in RAMP['glass']], 0)  # tylko komórki szkła, bez tuszu, łap i dłoni
    own = np.round(b[1][..., 2]) == 5; h, w = seen.shape; q = np.where(own[..., None], b[2][..., 2:4], 0)
    k = cv2.resize(own.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA); q = cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA) / np.maximum(k, 1e-3)[..., None]
    seen &= k > .2; q, a = big(q), big(seen); ax, ay = round(-v[0] * U), round(v[3] * U)
    y, x = np.where(a); x0, y0 = (int((s.min() + s.max() + 1) / 4) * 2 - CELL // 2 for s in (x, y))
    pad = lambda s: np.pad(s, ((CELL, CELL), (CELL, CELL)) + ((0, 0),) * (s.ndim - 2))[y0 + CELL:y0 + 2 * CELL, x0 + CELL:x0 + 2 * CELL]  # noqa: E731
    n0 = a.sum(); q, a = pad(q), pad(a); assert a.sum() == n0, 'szkło nie mieści się w komórce'
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(np.float32); A = np.stack([xx[a], yy[a], np.ones(a.sum())], 1)
    fit = [np.linalg.lstsq(A, q[..., c][a], rcond=None)[0] for c in (0, 1)]
    for c in (0, 1): q[..., c] = np.where(a, q[..., c], np.clip(fit[c][0] * xx + fit[c][1] * yy + fit[c][2], 0, 1))
    m = np.array([fit[0][:2], fit[1][:2]]); at = lambda s, r: np.linalg.solve(m, np.array([s, r]) - np.array([fit[0][2], fit[1][2]]))  # noqa: E731
    n, c = at(.47, 1.), at(.5, .5); x0, y0 = x0 - ax, y0 - ay
    return np.dstack([q, np.ones_like(a), a]).astype(np.float32), [round(float(s), 1) for s in (x0, y0, x0 + n[0], y0 + n[1], x0 + c[0], y0 + c[1])]


def glass(full):
    """Szkło na wprost: płaskie plamy, twardy blask; poziom, taflę i wrzenie dokłada shader gry."""
    n = 1024; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); x, y = ((xx + .5) / n * 2 - 1) * 1.04, -((yy + .5) / n * 2 - 1) * 1.04; r = np.hypot(x, y)
    n1, n2 = toy.noise(x, y, .34, 3) - .5, toy.noise(x, y, .13, 4) - .5
    if full:
        G = RAMP['green']; t = .74 - .62 * np.hypot(x + .12, y + .28) + n1 * .3 + n2 * .1; c = G[np.clip((t * 5).astype(int), 0, 3)]
        s = y < -.66 + .12 * np.exp(-(x * 3.2) ** 2) + n2 * .1; c[s] = [104, 64, 74]; c[s & (y < -.8 + n2 * .1)] = [66, 38, 56]
    else:
        G = RAMP['glass']; t = .5 - .3 * r + .25 * y + n1 * .25; c = G[np.clip((t * 5).astype(int), 0, 3)]
    d = np.hypot(x + .08, y - .08) > .93; c[d] = RAMP['green'][0] if full else G[0]
    c[(np.hypot((x + .42) * .8, y - .5) < .17) | (np.hypot(x + .62, y - .16) < .07)] = [232, 246, 226] if full else [150, 176, 164]
    c[(abs(r - .84) < .035) & (x > .3) & (y < .1) & (y > -.62)] = RAMP['green'][3] if full else RAMP['glass'][4]; c[r > .97] = [16, 11, 18]
    a = (r <= 1.03).astype(np.float32) * 255; p = cv2.resize(np.dstack([c * (a[..., None] / 255), a]), (256, 256), interpolation=cv2.INTER_AREA)
    p[..., :3] /= np.maximum(p[..., 3:] / 255, 1e-3); return p


if __name__ == '__main__':
    raw, out = sys.argv[1:3]; game = '--gra' in sys.argv; out = ROOT / 'assets/sprites/v3/boss_fx' if game else Path(out); spots, cells = {}, []
    for t, n in USED.items():
        spots[t] = []
        for i in range(n): c, s = cell(raw, t, i); cells.append(c); spots[t].append(s)
    at = np.zeros((math.ceil(len(cells) / COLS) * CELL, COLS * CELL, 4), np.float32)
    for k, c in enumerate(cells): at[k // COLS * CELL:(k // COLS + 1) * CELL, k % COLS * CELL:(k % COLS + 1) * CELL] = c
    bgr = lambda p: np.clip(p[..., [2, 1, 0, 3]], 0, 255).round().astype(np.uint8)  # noqa: E731
    cv2.imwrite(str(out / f'{ID}_map.png'), bgr(at * 255)); cv2.imwrite(str(out / f'{ID}_glass.png'), bgr(np.concatenate([glass(0), glass(1)], 1)))
    if game:
        f = ROOT / 'data/boss_fx/distiller.json'; d = json.loads(f.read_text()); d['map'] = {'cell': CELL, 'cols': COLS, 'order': list(USED), 'spots': spots}
        f.write_text(re.sub(r'\[\s+([-\d.,\s]+?)\s+\]', lambda m: '[' + re.sub(r'\s+', ' ', m[1]) + ']', json.dumps(d, ensure_ascii=False, indent=2)) + '\n')
    print(json.dumps(spots))
