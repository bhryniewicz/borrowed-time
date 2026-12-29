#!/usr/bin/env python3
"""Klatki w barwach ekranu gry, bez konturu (dym go nie ma). python3 podglad.py <wynik> <plik.png> <skala> <kolumny> <tło: kadr sali.png | kratka | #rrggbb> taśma:klatki …"""
import json, os, sys
import cv2, numpy as np
from PIL import Image, ImageDraw
C = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/../../../../../data/balance.json'))['ui']['creature_look']; EKR = .8011; BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16                     # px ekranu na px taśmy


def ekran(im, s, nast=None, w=0., ziarno=None, steps=6, tones=12):
    """Odpowiednik shaders/boss_smoke.gdshader (bez falowania): dym w kratce `ziarno` px pliku, lite części bez zmian; nast, w – droga do następnej klatki."""
    a = np.asarray(im.convert('RGBA'), np.float32) / 255; lite = a[..., 3] > .97; g = ziarno or 2 / EKR; h, W_ = a.shape[:2]; dim = (round(W_ / g), round(h / g))
    def dym(b): b = b * (b[..., 3:] <= .97); b[..., :3] *= b[..., 3:]; return cv2.resize(b, dim, interpolation=cv2.INTER_LINEAR)
    d = dym(a.copy());
    if nast is not None: b = dym(np.asarray(nast.convert('RGBA'), np.float32) / 255); d = d * (1 - w) + b * w
    y, x = np.mgrid[0:dim[1], 0:dim[0]]; by = BAYER[y % 4, x % 4]; al = np.minimum(np.floor(d[..., 3] * steps + by) / steps, 1); c = np.clip(d[..., :3] / np.maximum(d[..., 3], 4e-3)[..., None], 0, 1) ** C['boss_gamma'] * C['boss_gain']; lum = c.max(-1); c = c * (np.maximum(np.floor(lum * tones + BAYER[(y + 1) % 4, (x + 2) % 4]) / tones, .04) / np.maximum(lum, .02))[..., None]
    out = (round(W_ * s), round(h * s)); u = lambda m, i: cv2.resize(m.astype(np.float32), out, interpolation=i); al, c = u(al, cv2.INTER_NEAREST), u(c, cv2.INTER_NEAREST); L = np.dstack([a[..., :3] ** C['boss_gamma'] * C['boss_gain'] * lite[..., None], lite]); L = u(L, cv2.INTER_LINEAR if s > 1 else cv2.INTER_AREA); m = L[..., 3]
    A = m + al * (1 - m); rgb = (L[..., :3] + (c * al[..., None]) * (1 - m)[..., None]) / np.maximum(A, 1e-3)[..., None]; return Image.fromarray(np.uint8(np.clip(np.dstack([rgb, A]), 0, 1) * 255))


def tlo(co, w, h, s, at=(700, 420)):
    if co.startswith('#'): return Image.new('RGB', (w, h), co)
    if co == 'kratka': y, x = np.mgrid[0:h, 0:w] // 12; return Image.fromarray(np.where(((x + y) % 2)[..., None], np.uint8([84, 82, 98]), np.uint8([58, 56, 72])))
    k = s / EKR; return Image.open(co).convert('RGB').crop((at[0], at[1], at[0] + round(w / k), at[1] + round(h / k))).resize((w, h), Image.BILINEAR)


if __name__ == '__main__':
    O, out, k, cols, bg = sys.argv[1], sys.argv[2], float(sys.argv[3]), int(sys.argv[4]), sys.argv[5]; T = [(a.split(':')[0], int(x)) for a in sys.argv[6:] for x in a.split(':')[1].split(',')]
    Wk, Hk = int(616 * k), int(449 * k); P = Image.new('RGB', (Wk * cols, Hk * -(-len(T) // cols))); b = tlo(bg, Wk, Hk, k)
    for j, (n, i) in enumerate(T): x, y = j % cols * Wk, j // cols * Hk; P.paste(b, (x, y)); im = ekran(Image.open(f'{O}/kl/{n}_{i:02d}.png'), k); P.paste(im, (x, y), im); ImageDraw.Draw(P).text((x + 4, y + 2), f'{n} {i}', fill=(230, 215, 205))
    P.save(out)
