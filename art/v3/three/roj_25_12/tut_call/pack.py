#!/usr/bin/env python3
"""pack.py <katalog roboczy> [części] - łączy warstwy światła w malowane PNG (bez pikselizacji)."""
import sys, os, json, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, uniform_filter as uf, grey_dilation as gd
RAW = sys.argv[1]; PARTS = sys.argv[2].split(',') if len(sys.argv) > 2 else ['office', 'window', 'small', 'incoming', 'buttons', 'ring', 'bubble']
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../../../assets/sprites/v3/roj')
T = dict(amb=(.40, .37, .50), key=(.80, .74, .84), green=(.22, 1.0, .40), red=(1.0, .20, .17), emit=(1, 1, 1))
def lay(i, n):
    w, h, _ = json.load(open(f'{RAW}/{i}.json')); return np.fromfile(f'{RAW}/{i}.{n}.f32', np.float32).reshape(h, w, 4)[::-1]
def bl(a, s): return gf(a, (s, s) + (0,) * (a.ndim - 2))
def srgb(x): x = np.clip(x, 0, 1); return np.where(x < .0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - .055)
def kuwahara(c, r):
    """pociągnięcia pędzla: średnia z najspokojniejszej z 4 ćwiartek"""
    l = c.mean(2); n = r + 1; best = None; o = r / 2
    for dy in (-1, 1):
        for dx in (-1, 1):
            org = (int(round(dy * o)), int(round(dx * o))); m = uf(l, n, origin=org); v = uf(l * l, n, origin=org) - m * m + 1e-5; w = v ** -3
            q = np.stack([uf(c[..., k], n, origin=org) for k in range(3)], 2) * w[..., None]; best = (q, w) if best is None else (best[0] + q, best[1] + w)
    return best[0] / best[1][..., None]
def light(i, k, bloom):
    em = lay(i, 'emit'); a = np.clip(lay(i, 'amb')[..., 3], 0, 1); c = sum(lay(i, n)[..., :3] * np.array(T[n], np.float32) * k.get(n, 1) for n in ('amb', 'key', 'green', 'red'))
    e = em[..., :3]; return c + e * k.get('emit', 1) + sum(bl(e, s) * g for s, g in bloom), a
def tone(c, ex): c = c * ex; return srgb(c * (1 + c / 6) / (1 + c))
def ui(i, ex=1.0, r=2, line=2.2, **k):
    kk = json.load(open(f'{RAW}/{i}.json'))[2]; k['key'] = k.get('key', 1) * kk; c, a = light(i, k, [(3, .5), (9, .55)]); A = np.maximum(a, 1e-3)[..., None]
    c = tone(c / A * (a > .02)[..., None], ex); g = (a > .5).astype(np.float32)[..., None]; fill = bl(c * g, 3) / (bl(g, 3) + 1e-4); c = np.where(g > 0, c, fill)
    q = kuwahara(c, r) if r else c; c = q * .72 + c * .28; c = c * (1 - .30) + .30 * np.clip(c + (c - bl(c, 4)) * 1.6, 0, 1)          # farba + lekkie wyostrzenie
    b = np.clip(bl(gd(a, size=(3, 3)), line / 2.6) * 1.9, 0, 1); b = np.maximum(a, b * .92); d = np.array([.052, .048, .060])     # ciemny obrys
    return np.dstack([c * a[..., None] + d * (1 - a[..., None]), b])
def save(n, im): im = Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)); im.save(f'{OUT}/{n}.png', optimize=True); print(n, im.size)
def niche(im, x, y, w, h, s=9, k=.75):
    """cień ramy na portrecie: przezroczysty otwór z ciemnym brzegiem"""
    m = np.zeros(im.shape[:2], np.float32); m[y:y + h, x:x + w] = 1; e = np.clip((1 - bl(m, s)) * 1.7 - .25, 0, 1) * k; e2 = np.roll(np.pad(e, 0), 3, 0); o = m > 0; im[o] = 0; im[o, 3] = np.maximum(e, e2)[o]; im[o, :3] = (.03, .028, .036); return im
if __name__ == '__main__':
    U = dict(amb=.62, key=.78, green=.85, red=.42, emit=1.0)
    if 'window' in PARTS: save('tut_call_window', niche(ui('window', **U), 60, 72, 640, 480))
    if 'small' in PARTS: save('tut_call_small', niche(ui('small', r=1, line=1.6, **U), 30, 36, 240, 180, 5))
    if 'incoming' in PARTS: save('tut_call_incoming', niche(ui('incoming', **U), 36, 40, 192, 192, 7))
    if 'buttons' in PARTS:
        for n in ('answer', 'decline', 'close'): save('tut_btn_' + n, np.concatenate([ui(f'{n}_{s}', r=2 if n != 'close' else 1, line=1.6, **{**U, 'green': 1.1, 'red': 1.0}) for s in range(3)], 1))
    if 'ring' in PARTS:
        F = []; yy, xx = np.mgrid[0:160, 0:160].astype(np.float32)
        for f in range(8):
            im = ui(f'ring_{f}', r=1, line=1.8, **{**U, 'key': 1.0, 'amb': .8}); s = np.zeros((160, 160), np.float32)
            for side, x0, ph in ((1, 146, 0), (-1, 14, 4)):          # para z rurek: 4 kłęby w pętli, po stronie wychylenia dzwonu
                for j in range(4):
                    t = ((f + ph) / 8 + j / 4) % 1; pw = .55 + .45 * np.cos((f + ph - 2) / 8 * 6.2832); x = x0 - side * (4 + 16 * t * t) + 3 * np.sin(j * 2 + t * 5); y = 80 - 66 * t; R = 5 + 11 * t
                    s = 1 - (1 - s) * (1 - np.clip(np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (R * R) * 1.3) * (1 - t) ** 1.2 * .62 * pw, 0, 1))
            s *= np.clip(yy / 12, 0, 1); col = np.array([.72, .78, .78]); al = s + im[..., 3] * (1 - s); im = np.dstack([(col * s[..., None] + im[..., :3] * (im[..., 3] * (1 - s))[..., None]) / np.maximum(al, 1e-3)[..., None], al]); F.append(im)
        save('tut_call_ring', np.concatenate(F, 1))
    if 'bubble' in PARTS:
        for i, n, x0, x1, y0, y1 in (('bubble', 'tut_bubble', 60, 200, 32, 66), ('bubble_down', 'tut_bubble_down', 90, 200, 32, 98)):
            im = ui(i, r=2, line=1.6, amb=1.7, key=1.35); im[..., :3] *= (1.0, .965, .90)
            im[:, x0:x1] = np.median(im[:, x0:x1], 1, keepdims=True); im[y0:y1] = np.median(im[y0:y1], 0, keepdims=True); save(n, im)   # rozciągane pasy jednolite
    if 'office' in PARTS:
        i = 'office'; c, a = light(i, dict(amb=.16, key=.22, green=1.15, red=.62, emit=.9), [(5, .5), (22, .5), (70, .6)]); z = lay(i, 'depth')[..., 0]; H, W = z.shape; z = np.where(z < .1, 60, z)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); rng = np.random.default_rng(5); cl = sum(bl(rng.random((H, W)).astype(np.float32) - .5, s) * s * w for s, w in ((40, 1.6), (110, 2.4)))
        far = 1 - np.exp(-np.clip(z - 4.2, 0, 30) * .11); beam = np.exp(-((xx - 830 - (yy - 300) * .12) / 420) ** 2) * np.clip(1 - np.abs(yy - 480) / 520, 0, 1)
        fog = np.array([.018, .115, .045]) * (far * .8)[..., None] + np.array([.012, .062, .028]) * (beam * (.8 + cl) * np.clip((z - 1.4) / 2, 0, 1))[..., None] + np.array([.012, .010, .017]) * np.clip(1 + cl, 0, 2)[..., None] * np.clip((z - 1) / 2, .2, 1)[..., None]
        c = c * (1 - far * .55)[..., None] + np.maximum(fog, 0)
        s = tone(c, 1.25); s = kuwahara(s, 4) * .75 + s * .25; g = bl(rng.standard_normal((H, W)).astype(np.float32), 1.1) * .022; s = s + (g * (.3 + s.mean(2)))[..., None]
        v = 1 - .5 * np.clip(np.hypot((xx - 960) / 1150, (yy - 520) / 760), 0, 1.2) ** 2.4; s = s * v[..., None]; base = np.array([.075, .070, .085]); s = np.clip((s - .03) * 1.06, 0, 1); s = base * .6 + s * (1 - base * .6); save('tut_bg_office', s)
