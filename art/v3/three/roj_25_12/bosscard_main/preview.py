#!/usr/bin/env python3
"""python3 preview.py <katalog warstw> <podglad.png> – całość + z napisem + rozsunięte warstwy (test paralaksy)."""
import sys, os; from PIL import Image, ImageDraw, ImageFont
D, O = sys.argv[1:3]; R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5)); o = lambda n: Image.open(f'{D}/bosscard_main{n}.png').convert('RGBA')
full = o(''); t = full.copy(); d = ImageDraw.Draw(t); f = lambda s: ImageFont.truetype(f'{R}/assets/fonts/BTSilkscreenPL.ttf', s)
for s, y, q, col in ((24, 893, 'PIĘTRO 3 · SALA 7', '#b9a89c'), (64, 925, 'AUDYTOR GENERALNY', '#e8dcc8')):
    for dx, dy, k in ((5, 5, '#1b1a1d'), (0, 0, col)): d.text((960 + dx, y + dy), q, k, f(s), anchor='mt')
def put(b, n, z, dx, dy):
    l = o(n); w, h = round(1920 * z), round(1080 * z); b.alpha_composite(l.resize((w, h), 1).crop(((w - 1920) // 2 - dx, (h - 1080) // 2 - dy, (w - 1920) // 2 - dx + 1920, (h - 1080) // 2 - dy + 1080)))
par = Image.new('RGBA', (1920, 1080)); put(par, '_bg', 1.05, -14, 0); put(par, '_boss', 1.05, 0, 0); put(par, '_smoke', 1.08, 30, 0); put(par, '_front', 1.12, 40, 0)
sh = Image.new('RGBA', (1920, 1080), '#5a5a66')
for i, n in enumerate(('_bg', '_boss', '_front', '_smoke')): l = o(n).resize((960, 540), 1); sh.alpha_composite(l, (960 * (i % 2), 540 * (i // 2)))
out = Image.new('RGB', (3840, 2160)); [out.paste(a.convert('RGB'), p) for a, p in ((full, (0, 0)), (t, (1920, 0)), (par, (0, 1080)), (sh, (1920, 1080)))]; out.save(O)
