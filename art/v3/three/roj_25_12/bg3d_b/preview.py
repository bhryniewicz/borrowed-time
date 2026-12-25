#!/usr/bin/env python3
"""python3 preview.py <zrzut gry> <katalog tła> <katalog podglądów>"""
import sys, os, numpy as np
from PIL import Image
shot, src, out = sys.argv[1:4]; R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5)); S = R + '/assets/sprites/v3/'
s = Image.open(shot).convert('RGB'); A = np.array(s).astype(int); old = Image.open(S + 'cellar/cellar_floor_v4.png').convert('RGB')
T = [f[8:-9] for f in sorted(os.listdir(S + 'roj')) if f.startswith('trap_v3_') and f.endswith('_idle.png')]
G0 = [(140, 440)] + [(x, y) for y in (440, 619, 797) for x in (444, 648, 851, 1053, 1255)]
pos = []
for x, y in G0:                 # która pułapka stoi w tym miejscu na zrzucie
    best = None
    for t in T:
        im = Image.open(f'{S}roj/trap_v3_{t}.png').convert('RGBA').resize((120, 120), Image.LANCZOS); a = np.array(im).astype(int); m = a[..., 3] > 200
        e = np.abs(A[y:y + 120, x:x + 120][m] - a[..., :3][m]).mean()
        if best is None or e < best[0]: best = (e, t, im)
    print(x, y, best[1], round(best[0], 1)); pos.append((best[2], x, y))
def game(bg):
    o = Image.new('RGB', (1920, 1080)); o.paste(bg, (0, 0)); [o.paste(i, (x, y), i) for i, x, y in pos]
    # napis i walizka: tylko piksele różne od dzisiejszego tła
    for b in ((425, 28, 985, 126), (20, 955, 138, 1068)):
        d = np.abs(A[b[1]:b[3], b[0]:b[2]] - np.array(old.crop(b)).astype(int)).max(2); o.paste(s.crop(b), b[:2], Image.fromarray(((d > 11) * 255).astype('u1')))
    red = np.zeros((1080, 60, 4), 'u1'); red[..., 0] = 150; red[..., 1:3] = 25; red[..., 3] = np.linspace(0, 1, 60)**2 * 120; r = Image.fromarray(red); o.paste(r, (1340, 0), r)
    o.paste(s.crop((1400, 0, 1920, 1080)), (1400, 0)); return o
a, b = [Image.open(f'{src}/{n}.png').convert('RGB') for n in ('bg3d_b', 'bg3d_b_pix')]; G = [s, game(a), game(b)]
o = Image.new('RGB', (1920, 3280), '#1b1a1d'); [o.paste(g, (0, i * 1100)) for i, g in enumerate(G)]; o.save(f'{out}/podglad_gra.png', optimize=True)
G[1].save(f'{out}/gra_malowana.png'); G[2].save(f'{out}/gra_pix.png')
o = Image.new('RGB', (1548, 2180), '#1b1a1d'); o.paste(a, (0, 0)); o.paste(b, (0, 1100)); o.save(f'{out}/podglad.png', optimize=True)
