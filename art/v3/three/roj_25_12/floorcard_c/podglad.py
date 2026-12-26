#!/usr/bin/env python3
"""Plansze + przykładowe napisy krojem gry -> podgląd (napisów nie ma w plikach gry).
python3 podglad.py <katalog plansz> <podglad.png>"""
import json
import os
import sys
from PIL import Image, ImageDraw, ImageFont

here = os.path.dirname(os.path.abspath(__file__))
fonts = os.path.join(here, '../../../../../assets/fonts')
box = json.load(open(os.path.join(here, 'fragment.json')))['text']
g = ImageFont.truetype(f'{fonts}/GrenzeGotisch-Variable.ttf', 104)
g.set_variation_by_axes([800])
n = ImageFont.truetype(f'{fonts}/BTSilkscreenPL.ttf', 32)
e = ImageFont.truetype(f'{fonts}/SpecialElite-Regular.ttf', 26)
SAMPLE = [('', 'KRĄG I · OTCHŁAŃ', 'PIĘTRO 2'), ('_zielen', 'KRĄG III · OBŻARSTWO', 'PIĘTRO 1'),
          ('_czerwien', 'KRĄG VIII · OSZUSTWO', 'PIĘTRO 3')]
out = Image.new('RGB', (1920, 1080 * 3 + 40), (90, 90, 90))
for i, (m, t, f) in enumerate(SAMPLE):
    im = Image.open(f'{sys.argv[1]}/floorcard_c{m}.png').convert('RGB').resize((1920, 1080), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    for k, s, ft, col in (('number', f, n, '#8a6a6c'), ('title', t, g, '#d8b5b5'), ('subtitle', 'Klient czeka na dole.', e, '#8a6a6c')):
        x, y, w, h = box[k]
        d.text((x + w / 2, y + h / 2), s, font=ft, fill=col, anchor='mm')
    out.paste(im, (0, i * 1100))
out.save(sys.argv[2])
