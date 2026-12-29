#!/usr/bin/env python3
"""Klatki w barwach ekranu z konturem gry. python3 podglad.py <wynik> <plik.png> <skala> <kolumny> taśma:klatki …"""
import json, os, sys
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
A = sys.argv
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(f'{HERE}/../../../../..')
D = {x['id']: x for x in json.load(open(f'{ROOT}/data/assets.json'))['assets']}; UI = json.load(open(f'{ROOT}/data/balance.json'))['ui']; C, K = UI['creature_look'], UI['creature_outline']
tok = lambda n: next(np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)]) / 255 for t in json.load(open(f"{ROOT}/assets/palette/tokens.json"))["color"]["tokens"] if t["name"] == n)
VOID, BONE = tok("void"), tok("bone")


def ekran(im, k, z, gain, gamma, pad=10):
    """Odpowiednik shaders/creature.gdshader: im w skali k px ekranu na px pliku, powiększenie z."""
    a = np.asarray(im.convert('RGBA'), np.float32) / 255; a[..., :3] *= a[..., 3:]; s = k * z
    a = cv2.resize(a, None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR if s > 1 else cv2.INTER_AREA); p = pad * z; a = np.pad(a, ((p, p), (p, p), (0, 0)))
    al = a[..., 3]; rgb = np.clip(a[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 1) ** gamma * gain
    def at(dx, dy): return cv2.warpAffine(al, np.float32([[1, 0, -dx], [0, 1, -dy]]), al.shape[::-1])
    line = edge = far = below = 0
    for i in range(8):
        c, q = np.cos(np.pi * i / 4), np.sin(np.pi * i / 4); f = lambda r: at(-c * r * z, -q * r * z)
        line = line + f(K['line_px']); n = f(K['line_px'] + K['edge_px']); edge = edge + n; below = below + n * q; far = far + f(K['halo_px'])
    u = np.clip((below + 1.2) / 2.4, 0, 1); up = K['edge_low'] + (1 - K['edge_low']) * u * u * (3 - 2 * u)
    li = np.maximum(np.minimum(edge * .5, 1) * K['edge_alpha'], (edge + far) / 16 * K['halo_alpha']) * up; ink = np.minimum(line * .5, 1) * K['line_alpha']
    ba = ink + li * (1 - ink); bc = VOID * ink[..., None] + BONE * (li * (1 - ink))[..., None]; A = al + ba * (1 - al)
    c = (rgb * al[..., None] + bc * (1 - al)[..., None]) / np.maximum(A, 1e-3)[..., None]
    return Image.fromarray(np.uint8(np.clip(np.dstack([c, A]), 0, 1) * 255))


if __name__ == '__main__':
    O, out, k, cols = A[1], A[2], float(A[3]), int(A[4]); T = []
    for a in A[5:]:
        n, i = a.split(':'); T += [(n, int(x)) for x in i.split(',')]
    W, H = int(544 * k), int(460 * k); P = Image.new('RGB', (W * cols, H * -(-len(T) // cols)), (58, 56, 72))
    for j, (n, i) in enumerate(T):
        im = ekran(Image.open(f'{O}/kl/{n}_{i:02d}.png'), k, 1, C['boss_gain'], C['boss_gamma'], 0); x, y = j % cols * W, j // cols * H; P.paste(im, (x, y), im); ImageDraw.Draw(P).text((x + 4, y + 2), f'{n} {i}', fill=(230, 215, 205))
    P.save(out)
