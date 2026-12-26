#!/usr/bin/env python3
"""Zlozenie z przykladowym tekstem: python3 podglad.py <wyj.png> [nastroj] [jezyk]"""
import sys, json, os
from PIL import Image, ImageDraw, ImageFont
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(H + '/../../../../..'); F = R + '/assets/fonts/'
sys.argv += ['', '', ''][:max(0, 4 - len(sys.argv))]
out, mood, lang = sys.argv[1], sys.argv[2] or 'base', sys.argv[3] or 'pl'
J = json.load(open(H + '/fragment.json')); B = R + '/assets/sprites/v3/roj/floorcard_b'
im = Image.open(B + ('' if mood == 'base' else '_' + mood) + '.png').convert('RGBA'); d = ImageDraw.Draw(im)
T = {'pl': ('PIĘTRO 2', 'KRĄG I · OTCHŁAŃ', 'KRĄG VIII · OSZUSTWO', 'ZLECENIE: OCZYSZCZENIE LOCHU'), 'en': ('FLOOR 2', 'CIRCLE I · LIMBO', 'CIRCLE VII · VIOLENCE', 'JOB: CLEAR THE DUNGEON')}[lang]
def fit(r, t, f, px, col):
    x, y, w, h = J['rects'][r]
    while ImageFont.truetype(F + f, px).getlength(t) > w: px -= 8
    d.fontmode = '1'; d.text((x, y + h // 2), t, font=ImageFont.truetype(F + f, px), fill=col, anchor='lm')
fit('number', T[0], 'BTSilkscreenPL.ttf', 40, '#6e1719'); fit('title', T[2 if mood == 'red' else 1], 'BTSilkscreenPL.ttf', 96, '#1b1a1d')
fit('subtitle', T[3], 'BTSilkscreenPL.ttf', 32, '#3a1416')
s = Image.open(f'{B}_stamp_{lang}.png'); k = J['stamp']; s = s.resize([round(q * k['display_scale']) for q in s.size], Image.LANCZOS).rotate(-k['rotation_deg'], Image.BICUBIC, True)
im.alpha_composite(s, (k['center'][0] - s.width // 2, k['center'][1] - s.height // 2)); im.convert('RGB').save(out)
