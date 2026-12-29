#!/usr/bin/env python3
"""Klatki w barwach ekranu z konturem gry. python3 podglad.py <wynik> <plik.png> <skala> <kolumny> taśma:klatki …"""
import sys, os, numpy as np
sys.argv, A = ['x', '.', '0'], sys.argv
import importlib.util
Z = os.path.dirname(os.path.abspath(__file__)) + '/../bell_bailiff_v4/plansza.py'; src = open(Z).read().split("def paski")[0]; g = {'__file__': Z, '__name__': 'p'}; exec(src, g); ekran, C, Image, ImageDraw, ImageFont = (g[k] for k in ('ekran', 'C', 'Image', 'ImageDraw', 'ImageFont'))
if __name__ == '__main__':
    O, out, k, cols = A[1], A[2], float(A[3]), int(A[4]); T = []
    for a in A[5:]:
        n, i = a.split(':'); T += [(n, int(x)) for x in i.split(',')]
    W, H = int(672 * k), int(500 * k); P = Image.new('RGB', (W * cols, H * -(-len(T) // cols)), (58, 56, 72))
    for j, (n, i) in enumerate(T):
        im = ekran(Image.open(f'{O}/kl/{n}_{i:02d}.png'), k, 1, C['boss_gain'], C['boss_gamma'], 0); x, y = j % cols * W, j // cols * H; P.paste(im, (x, y), im); ImageDraw.Draw(P).text((x + 4, y + 2), f'{n} {i}', fill=(230, 215, 205))
    P.save(out)
