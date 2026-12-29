#!/usr/bin/env python3
"""Klatki w barwach ekranu z konturem gry. python3 podglad.py <wynik> <plik.png> <skala> <kolumny> taśma:klatki …"""
import sys, os, numpy as np
sys.argv, A = ['x', '.', '0'], sys.argv
import importlib.util
src = open(os.path.dirname(os.path.abspath(__file__)) + '/../overtime_v4/plansza.py').read().split("def paski")[0]; g = {'__file__': os.path.abspath(__file__), '__name__': 'p'}; exec(src, g); ekran, C, Image, ImageDraw, ImageFont = (g[k] for k in ('ekran', 'C', 'Image', 'ImageDraw', 'ImageFont'))
LK = {**dict(gain=C['boss_gain'], gamma=C['boss_gamma']), **g['D']['boss_fig_turned_back'].get('look', {})}
if __name__ == '__main__':
    O, out, k, cols = A[1], A[2], float(A[3]), int(A[4]); T = []
    for a in A[5:]:
        n, i = a.split(':'); T += [(n, int(x)) for x in i.split(',')]
    W, H = int(544 * k), int(398 * k); P = Image.new('RGB', (W * cols, H * -(-len(T) // cols)), (58, 56, 72))
    for j, (n, i) in enumerate(T):
        im = ekran(Image.open(f'{O}/kl/{n}_{i:02d}.png'), k, 1, LK['gain'], LK['gamma'], 0); x, y = j % cols * W, j // cols * H; P.paste(im, (x, y), im); ImageDraw.Draw(P).text((x + 4, y + 2), f'{n} {i}', fill=(230, 215, 205))
    P.save(out)
