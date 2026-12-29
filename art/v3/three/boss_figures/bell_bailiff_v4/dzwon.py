#!/usr/bin/env python3
"""Nakładka na dzwon figury (scripts/ui/boss_fx/bell_bailiff.gd): klatka 0 – bije (jaśniejszy), 1 – pęknięty. Barwy ekranu, zawieszenie w środku góry (24, 6).
THREE_DIR=<pakiet three> node render.mjs . <raw> dzwon:0 && python3 dzwon.py <raw>/dzwon_0 <plik.png>"""
import sys, numpy as np, paint
from PIL import Image, ImageDraw
o = paint.paint(sys.argv[1]); P = np.fromfile(sys.argv[1] + '_spots.f32', np.float32).reshape(3, 4)[0]; x, y = round(240 + P[0] * 32), round(396 - P[1] * 32)
im = Image.fromarray(o).crop((x - 24, y - 6, x + 24, y + 42)); a = np.asarray(im).astype(float); lit, cold = a.copy(), a.copy()
lit[..., :3] = np.clip(a[..., :3] * 1.45 + np.array([18, 10, 4]), 0, 255) * (a[..., 3:] > 0); g = a[..., :3].mean(-1, keepdims=True); cold[..., :3] = (g * .62 + np.array([6, 5, 9])) * (a[..., 3:] > 0)
c = Image.fromarray(cold.astype(np.uint8)); al = c.getchannel('A'); d = ImageDraw.Draw(c); d.line([(26, 8), (23, 13), (27, 17), (24, 22), (28, 30)], fill=(10, 8, 13, 255), width=2); d.line([(27, 17), (32, 20)], fill=(10, 8, 13, 255)); d.line([(25, 13), (28, 17), (26, 22)], fill=(122, 114, 130, 255)); c.putalpha(al)
s = Image.new('RGBA', (96, 48)); s.paste(Image.fromarray(lit.astype(np.uint8)), (0, 0)); s.paste(c, (48, 0)); s.save(sys.argv[2]); print(s.getbbox(), im.getbbox())
