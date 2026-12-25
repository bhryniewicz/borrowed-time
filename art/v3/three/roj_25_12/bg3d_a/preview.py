#!/usr/bin/env python3
"""podglad_gra.png i podglad.png. python3 preview.py <katalog roboczy> <katalog wyniku> <zrzut gry>"""
import sys
from PIL import Image
O, OUT, SHOT = sys.argv[1:4]; R = OUT + '/trap_v3_%s.png'; shot = Image.open(SHOT).convert('RGB')
T = [('sin_archive', 205, 502), ('horn_crusher', 507, 502), ('exorcism_bell', 709, 502), ('relic_mill', 910, 502), ('salt_pump', 1111, 502), ('fear_condenser', 1316, 502),
     ('penance_clock', 507, 680), ('sacred_light', 700, 680), ('sigil_projector', 909, 680), ('ecto_still', 1112, 680), ('mist_compressor', 1320, 680),
     ('resonance_cage', 504, 860), ('soul_separator', 707, 860), ('cleansing_furnace', 912, 860), ('curse_splitter', 1113, 860), ('seal_generator', 1316, 860)]
def game(f):
    a = Image.open(f).convert('RGB').crop((0, 0, 1400, 1080)); c = Image.new('RGB', (1920, 1080)); c.paste(a, (0, 0)); c.paste(shot.crop((1400, 0, 1920, 1080)), (1400, 0))
    for n, x, y in T: t = Image.open(R % n).convert('RGBA').resize((120, 120), Image.LANCZOS); c.paste(t, (x - 60, y - 60), t)
    return c
A = [f'{OUT}/bg3d_a.png', f'{OUT}/bg3d_a_pix.png']; g = [game(f) for f in A]
for n, i in zip(('gra_malowane', 'gra_pix'), g): i.save(f'{O}/{n}.png')
s = Image.new('RGB', (1920 * 3 + 40, 1080), (90, 90, 90))
for i, m in enumerate([shot] + g): s.paste(m, (i * 1940, 0))
s.save(f'{O}/podglad_gra.png')
s = Image.new('RGB', (1548 * 2 + 20, 1080), (90, 90, 90))
for i, f in enumerate(A): s.paste(Image.open(f), (i * 1568, 0))
s.save(f'{O}/podglad.png')
