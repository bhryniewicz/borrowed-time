#!/usr/bin/env python3
"""python3 preview.py <katalog warstw> <podglad.png> – całość z przykładowym napisem, kontrola składania i warstwy osobno."""
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFont
D, out = sys.argv[1:3]; F = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5)) + '/assets/fonts/'
o = lambda n: Image.open(f'{D}/bosscard_mini{n}.png'); full = o('').convert('RGB'); s = o('_tlo').convert('RGBA')
for n in ('_boss', '_dym', '_przod'): s.alpha_composite(o(n))
print('składanie warstw vs całość, max różnica:', np.abs(np.array(s.convert('RGB')).astype(int) - np.array(full)).max())
t = full.copy(); d = ImageDraw.Draw(t); f = lambda z: ImageFont.truetype(F + 'BTSilkscreenPL.ttf', z)
for (x, y, w, z, k) in ((212, 868, 'PIĘTRO 1 · SALA 4', 32, '#a89a8f'), (208, 908, 'MŁODSZY AUDYTOR', 64, '#e3d6c6')): d.text((x + 4, y + 4), w, '#1b1a1d', f(z)); d.text((x, y), w, k, f(z))
W = Image.new('RGB', (1920, 2720), '#5a5a64'); W.paste(t, (0, 0)); W.paste(full, (0, 1080))
for i, n in enumerate(('_tlo', '_boss', '_dym', '_przod')): a = o(n).convert('RGBA').resize((960, 540)).crop((0, 0, 960, 540)).resize((480, 270)); c = Image.new('RGBA', a.size, '#6a6a76'); c.alpha_composite(a); W.paste(c.convert('RGB').resize((476, 268)), (i * 480 + 2, 2170))
W = W.crop((0, 0, 1920, 2450)); W.save(out, optimize=True)
