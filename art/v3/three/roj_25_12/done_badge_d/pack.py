#!/usr/bin/env python3
"""Obróbka renderów odznaki: python3 pack.py <raw> <katalog wyjściowy>. Render 24 px na 1 px celu."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAW, OUT = sys.argv[1:3]
K, W, H = 24, 48, 52
hexc = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
VOID, BONE, GRACE, GDARK, ALARM = map(hexc, ('#1b1a1d', '#f3d8d8', '#71b071', '#4f7751', '#ef1a1a'))
# rampa żelaza poziomu 1 (tokeny): czerń -> void -> panel -> ash-light -> steel-dark -> steel
RAMP = [(0, '#0d0c0f'), (.10, '#1b1a1d'), (.30, '#353441'), (.52, '#4b4a5a'), (.78, '#74778a'), (1, '#a9adb8')]


def load(n):
    return np.asarray(Image.open(f'{RAW}/{n}.png').convert('RGBA'), float) / 255


def disk(r):
    y, x = np.mgrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r + r * .5


def grow(m, u):       # poszerzenie maski o u jednostek (przez odległość – szybciej niż dilate)
    return nd.distance_transform_edt(~m) <= u * K


def shift(m, dx, dy):
    return nd.shift(m.astype(np.uint8), (dy * K, dx * K), order=0).astype(bool)


def soft(m, s=.12):
    return nd.gaussian_filter(m.astype(float), s * K)


def over(dst, rgb, a):    # nakłada kolor o kryciu a na RGBA (niepremultiplikowane)
    a = np.clip(a, 0, 1)[..., None]
    A = a + dst[..., 3:] * (1 - a)
    c = (rgb * a + dst[..., :3] * dst[..., 3:] * (1 - a)) / np.maximum(A, 1e-6)
    return np.concatenate([c, A], 2)


def body(pose, lv, small, bright=1.0):
    im, mk = load(f'{pose}_body'), load(f'{pose}_mask')
    on = mk[..., 3] > .5
    r, g, b = (mk[..., i] > .5 for i in range(3))
    em, sh, leaf, rib = on & r & ~b, on & g, on & b & ~r, on & r & b
    c = im[..., :3].copy()
    if lv == 1:
        l = (c @ [.3, .59, .11]) ** (.72 if small else .80) * (1.35 if small else 1.22)
        l = np.where(em, l * (1.32 if small else 1.18) + .03, l)      # godło jaśniejsze od pola
        c = np.stack([np.interp(l, [k for k, _ in RAMP], [hexc(h)[i] for _, h in RAMP]) for i in range(3)], 2)
    else:
        c = np.clip(c, 0, 1) ** .86 * 1.06
        g_ = c.mean(2, keepdims=True); c = np.clip(g_ + (c - g_) * 1.05, 0, 1)
    out = np.concatenate([c, on[..., None].astype(float)], 2)
    # ręczne kontury: godło na polu, tarcza na listkach, wstęga na wszystkim
    for m, w, a in ((em, .75 if small else .55, .92), (sh | em, .7 if small else .5, .85), (rib, .6 if small else .45, .9)):
        if not m.any(): continue
        ring = grow(m, w) & ~m & on & (~em if m is not em else True)
        if m is em: ring &= sh
        elif m is not rib: ring &= leaf
        out[..., :3] += (VOID * .6 - out[..., :3]) * (soft(ring) * a)[..., None]
    # bliki na krawędziach od światła (z lewej-góry)
    hi = hexc('#74778a') if lv == 1 else BONE
    t = .55 if small else .38
    for m, a in ((sh | em, .75 if lv == 1 else .8), (em, .55), (rib, .35), ):
        if m.any(): out[..., :3] += (np.maximum(hi, out[..., :3]) - out[..., :3]) * (soft(m & ~shift(m, t, t), .08) * a)[..., None]
    if bright != 1: out[..., :3] = 1 - (1 - np.clip(out[..., :3], 0, 1)) ** bright
    return out, dict(em=em, sh=sh, leaf=leaf, rib=rib, on=on)


def finish(out, on, small, flame=None, heat=1.0):
    """Obrys zewnętrzny void + płomyki z ciemnozielonym konturem i poświatą."""
    res = np.zeros_like(out)
    res = over(res, VOID, soft(grow(on, .95 if small else .75), .10))
    res = over(res, out[..., :3], soft(on, .04) * out[..., 3])
    if flame is not None:
        f = load(flame); fm = f[..., 3] > .5
        gl = nd.gaussian_filter(fm.astype(float), 1.7 * K)
        res = over(res, GRACE, gl * .42 * heat)
        res = over(res, hexc('#1f3a26'), soft(grow(fm, .7 if small else .5), .1))
        res = over(res, f[..., :3], soft(fm, .06))
    return res


def down(im, k):
    a = im[..., 3:]; lin = np.clip(im[..., :3], 0, 1) ** 2.2 * a
    p = np.concatenate([lin, a], 2)
    h, w = im.shape[0] // k, im.shape[1] // k
    f = np.dstack([np.asarray(Image.fromarray(p[..., i].astype('f4')).resize((w, h), Image.LANCZOS)) for i in range(4)])
    a = np.clip(f[..., 3:], 0, 1)
    c = np.clip(f[..., :3] / np.maximum(f[..., 3:], 1e-4), 0, 1) ** (1 / 2.2)
    bl = np.dstack([nd.gaussian_filter(c[..., i] * a[..., 0], .8) for i in range(3)]) / np.maximum(nd.gaussian_filter(a[..., 0], .8), 1e-3)[..., None]
    c = np.clip(c + (c - bl) * (.55 if k == K else .35), 0, 1)      # odzyskanie ostrości po zmniejszeniu
    a[a < 6 / 255] = 0
    return np.concatenate([c * (a > 0), a], 2)


def save(a, n):
    Image.fromarray((a * 255 + .5).astype('u1'), 'RGBA').save(f'{OUT}/{n}.png', optimize=True)


def spark(im, x, y, r, col, a=1.0, thin=.35):   # czteroramienny błysk; x, y w jednostkach (0,0 = środek)
    yy, xx = np.mgrid[:im.shape[0], :im.shape[1]] / K
    dx, dy = np.abs(xx - (x + W / 2)), np.abs(yy - (H / 2 - y))
    s = np.clip(1 - (dx / r) ** .55 - (dy / r) ** .55, 0, 1) ** .7 * a
    halo = np.exp(-(dx ** 2 + dy ** 2) / (r * .45) ** 2) * .5 * a
    return over(over(im, col, halo), np.clip(col * .4 + .62, 0, 1), np.clip(s * 1.8, 0, 1))


def empty(small):
    mk = load('L1_mask'); on = mk[..., 3] > .5; em = on & (mk[..., 0] > .5)
    im = np.zeros(on.shape + (4,))
    d_in = nd.distance_transform_edt(on) / K
    im = over(im, hexc('#4b4a5a'), soft(on) * .10)
    im = over(im, hexc('#8a6a6c'), soft((d_in > 0) & (d_in < (1.0 if small else .7))) * .55)
    im = over(im, hexc('#8a6a6c'), soft((d_in > 2.9) & (d_in < 3.3)) * .22)
    im = over(im, hexc('#8a6a6c'), soft(em) * .20)
    return im


def gain(i, small):
    if i == 0:
        b, m = body('L1', 1, small); im = finish(b, m['on'], small)
        return spark(im, 0, 18.2, 4.5, GRACE, .95)
    if i == 1:                                     # szkliwo wlewa się od dołu
        a, m = body('L1', 1, small); b, _ = body('N2', 2, small)
        yy = np.mgrid[:a.shape[0], :a.shape[1]][0] / K; xx = np.mgrid[:a.shape[0], :a.shape[1]][1] / K
        line = 25 + 1.1 * np.sin(xx * .55)
        k = np.clip((yy - line) / .8, 0, 1)[..., None]
        o = a * (1 - k) + b * k
        seam = np.exp(-((yy - line) / 1.5) ** 2) * m['on']
        o[..., :3] += (ALARM - o[..., :3]) * np.clip(np.exp(-((yy - line) / 4.0) ** 2) * .55, 0, 1)[..., None]
        o[..., :3] += (BONE - o[..., :3]) * (seam * .95)[..., None]
        return spark(finish(o, m['on'], small), 0, 18.2, 3.2, GRACE, .8)
    if i == 2:                                     # błysk: listki i wstęga wyskakują
        b, m = body('G2', 2, small, 2.1)
        b[..., :3] += (BONE - b[..., :3]) * .28
        im = finish(b, m['on'], small)
        d = nd.distance_transform_edt(~m['on']) / K
        yy, xx = np.mgrid[:d.shape[0], :d.shape[1]] / K
        edge = np.clip((np.minimum.reduce([xx, yy, W - xx, H - yy]) - .4) / 2, 0, 1)      # aureola gaśnie przed brzegiem klatki
        im = over(im, BONE, np.exp(-((d - 1.7) / .5) ** 2) * (d > 0) * .8 * edge)
        return spark(im, -13.5, 11.5, 8, BONE)
    if i == 3:
        b, m = body('G3', 2, small, 1.25); im = finish(b, m['on'], small, 'G3_flame', 1.0)
        return spark(im, 11, -4, 5.5, BONE, .9)
    b, m = body('G4', 2, small, 1.08); im = finish(b, m['on'], small, 'G4_flame', 1.7)
    for x, y, r in ((-13.5, 21, 2.4), (13.8, 20.5, 2.0), (-4.6, 23.6, 1.8), (5.2, 23.2, 2.2)): im = spark(im, x, y, r, GRACE, .95)
    return im


for small, k, suf in ((False, K // 2, ''), (True, K, '_s')):
    b, m = body('L1', 1, small); save(down(finish(b, m['on'], small), k), f'done_badge_d_1{suf}')
    b, m = body('L2', 2, small); two = down(finish(b, m['on'], small, 'L2_flame'), k); save(two, f'done_badge_d_2{suf}')
    save(down(empty(small), k), f'done_badge_d_empty{suf}')
    if '--nogain' not in sys.argv:
        save(np.concatenate([down(gain(i, small), k) for i in range(5)] + [two], 1), f'done_badge_d_2_gain{suf}')
if '--big' in sys.argv:                 # duży wzór do podglądu (384×416), poza grą
    OUT = RAW
    b, m = body('L1', 1, False); save(down(finish(b, m['on'], False), 3), 'big_1')
    b, m = body('L2', 2, False); save(down(finish(b, m['on'], False, 'L2_flame'), 3), 'big_2')
