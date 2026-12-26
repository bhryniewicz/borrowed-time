#!/usr/bin/env python3
"""Skladanie grafik SIARKI z surowych renderow. python3 pack.py <raw> <wyjscie>"""
import sys, numpy as np, cv2
from scipy.ndimage import uniform_filter, gaussian_filter, binary_dilation, zoom
from PIL import Image
RAW, OUT = sys.argv[1], sys.argv[2]
def load(n):  # canvas oddaje kolor prosty; dalej licze na premultiplied
    a = np.asarray(Image.open(f'{RAW}/{n}.png').convert('RGBA')).astype(np.float32) / 255
    a = a.copy(); a[..., :3] *= a[..., 3:]; return a
def kuwahara(a, r):  # pociagniecia pedzla: srednia najspokojniejszej z 4 cwiartek
    if r < 1: return a
    g = a[..., :3].mean(-1); s = r + 1; best = None; o = r // 2 + r % 2
    for dy in (-o, o):
        for dx in (-o, o):
            f = lambda c: np.roll(uniform_filter(c, s, mode='nearest'), (dy, dx), (0, 1))
            m = np.stack([f(a[..., i]) for i in range(4)], -1); v = f(g * g) - f(g)**2
            if best is None: best, bv = m, v
            else: k = v < bv; best = np.where(k[..., None], m, best); bv = np.minimum(v, bv)
    return best
def grade(a, gam=1.25, sat=1.0, gain=1.0, shadow=(.012, .008, .016)):
    al = a[..., 3:]; c = np.clip(a[..., :3] / np.maximum(al, 1e-4), 0, 1)**gam * gain
    l = c @ np.array([.3, .59, .11], np.float32); c = l[..., None] + (c - l[..., None]) * sat; c = c + np.array(shadow) * (1 - l[..., None])
    return np.concatenate([np.clip(c, 0, 1) * al, al], -1)
def size(a, w, h): return cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
def outline(a, r, col=(.055, .040, .055), k=.9):  # miekki ciemny kontur jak w ilustracjach gry
    al = a[..., 3]; hard = (al > .85).astype(np.float32); d = np.clip(gaussian_filter(cv2.dilate(hard, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1,) * 2)), .6), 0, 1) * k
    na = al + d * (1 - al); rgb = a[..., :3] + np.array(col) * (d * (1 - al))[..., None]; return np.concatenate([rgb, na[..., None]], -1).astype(np.float32)
def save(a, n):
    al = a[..., 3:]; c = a[..., :3] / np.maximum(al, 1e-4); b = (np.clip(np.concatenate([c, al], -1), 0, 1) * 255 + .5).astype(np.uint8); b[b[..., 3] == 0] = 0
    Image.fromarray(b).save(f'{OUT}/{n}.png', optimize=True); print(n, b.shape[1], b.shape[0])
def fbm(w, h, s, seed, st=(1, 1)):
    r = np.random.RandomState(seed); o = np.zeros((h, w), np.float32); amp = .5
    for i in range(5):
        k = 2**i; g = r.rand(max(2, int(h / s * k * st[1])) + 3, max(2, int(w / s * k * st[0])) + 3).astype(np.float32); o += amp * cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC); amp *= .5
    return o / .97
def have(n):
    import os; return os.path.exists(f'{RAW}/{n}.png')
if have('rep_smile'):
    fr = []
    for n in ('rep_smile', 'rep_fury'):
        a = kuwahara(load(n), 2); fr.append(outline(size(grade(a, 1.42, 1.02, 1.0), 520, 640), 2, k=.8))
    save(np.concatenate(fr, 1), 'deal_hell_rep')
if have('booth'):
    a = kuwahara(load('booth'), 4); a = size(a, 1400, 1080); c = grade(a, 1.18, .78, .92, (.030, .016, .026))[..., :3]
    y, x = np.mgrid[0:1080, 0:1400].astype(np.float32); y /= 1080; x /= 1400
    c *= (1 - .42 * np.exp(-(((x - .5) / .20)**2 + ((y - .42) / .36)**2)))[..., None]      # przyciemniony srodek pod postac
    f = fbm(1400, 1080, 420, 5, (1, 1.6)); w = cv2.remap(f, (x * 1400 + 90 * (fbm(1400, 1080, 300, 8) - .5) * 4).astype(np.float32), (y * 1080 + 260 * (fbm(1400, 1080, 260, 9) - .5)).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    sm = np.clip((w - .46) * 3.0, 0, 1); top = np.exp(-(y / .30)**2); mid = np.exp(-((y - .60) / .13)**2) * .75
    s = (sm * (top * .55 + mid * .5))[..., None]; hot = np.exp(-(((x - .13) / .22)**2 + ((y - .42) / .3)**2)) + .6 * np.exp(-(((x - .87) / .2)**2 + ((y - .4) / .3)**2))
    tint = np.array([.30, .17, .19]) + hot[..., None] * np.array([.42, .17, .06]); c = c * (1 - s) + tint * s
    c += (hot[..., None] * np.array([.085, .026, .008]))
    c *= (1 - .50 * np.clip(((x - .5) / .62)**2 * .8 + ((y - .52) / .62)**2 * .8, 0, 1)**1.6)[..., None]
    c += (np.random.RandomState(3).rand(1080, 1400, 1) - .5) * .012
    save(np.concatenate([np.clip(c, 0, 1), np.ones((1080, 1400, 1))], -1), 'deal_hell_booth')
if have('seal0'): save(np.concatenate([outline(size(grade(kuwahara(load(f'seal{i}'), 2), 1.38, 1.02), 320, 320), 1, k=.75) for i in range(3)], 1), 'deal_hell_seal')
if have('paper'): save(size(grade(load('paper'), 1.0, 1.0, 1.0, (0, 0, 0)), 420, 560), 'deal_hell_paper')

def tick(w):  # stempel "zalatwione": pierscien i ptaszek
    y, x = np.mgrid[0:w, 0:w].astype(np.float32) / w; X, Y = x - .69, y - .70
    seg = lambda ax, ay, bx, by: (lambda t: np.hypot(X - ax - (bx - ax) * t, Y - ay - (by - ay) * t))(np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax)**2 + (by - ay)**2), 0, 1))
    r = np.hypot(X, Y); s = lambda d: np.clip(.5 - d * w / 2.2, 0, 1); t = np.minimum(seg(-.085, .005, -.025, .070), seg(-.025, .070, .095, -.070)) - .021
    return s(r - .195), s(np.abs(r - .172) - .011), s(t)
def icon(raw, st):
    a = grade(kuwahara(raw, 1), 1.30, 1.08, 1.06); w = a.shape[0]; k = w // 144
    a = outline(a, 2 * k, k=.95)
    if st == 'done': a = grade(a, 1.15, .18, .62)
    if st == 'next': a = grade(a, 1.05, .92, .92)
    if st == 'locked': a = grade(a, 1.25, .10, .30, (.055, .050, .070))
    if st == 'done':
        disc, ring, tk = (m[..., None] for m in tick(w)); ink = np.array([.95, .85, .85]); red = np.array([.43, .09, .10])
        rgb = a[..., :3] * (1 - disc) + red * disc; m = np.maximum(ring * .85, tk); rgb = rgb * (1 - m) + ink * m; a = np.concatenate([rgb, np.maximum(a[..., 3:], disc)], -1).astype(np.float32)
    if st == 'current':
        al = a[..., 3]; bone = np.array([.95, .85, .85]); warm = np.array([.94, .25, .16])
        rim = np.clip(gaussian_filter(cv2.dilate((al > .5).astype(np.float32), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (4 * k + 1,) * 2)), .8 * k), 0, 1)
        gl = np.clip(gaussian_filter(rim, 5 * k) * .95, 0, 1); y, x = np.mgrid[0:w, 0:w] / w; gl *= np.clip(np.minimum.reduce([x, 1 - x, y, 1 - y]) / .10, 0, 1)
        g = gl * .75 * (1 - rim); under = warm * g[..., None] + bone * rim[..., None]; ua = g + rim; a = np.concatenate([a[..., :3] + under * (1 - al)[..., None], (al + ua * (1 - al))[..., None]], -1).astype(np.float32)
    return size(a, 144, 144)
if have('event'):
    e = load('event')
    for st in ('done', 'current', 'next', 'locked'): save(icon(e, st), f'route_event_{st}')
