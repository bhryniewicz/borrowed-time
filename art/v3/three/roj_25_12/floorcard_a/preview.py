#!/usr/bin/env python3
"""python3 preview.py <katalog z png> <plik> [nastrój] [tytuł] [numer] – napisy fontem gry (Grenze Gotisch 800 / Silkscreen PL)"""
import json, sys
from PIL import Image, ImageDraw, ImageFont
root = __file__.rsplit('/art/', 1)[0]; here = __file__.rsplit('/', 1)[0]
d, out = sys.argv[1:3]; md = sys.argv[3] if len(sys.argv) > 3 else ''; T = sys.argv[4] if len(sys.argv) > 4 else 'Krąg I · Otchłań'; N = sys.argv[5] if len(sys.argv) > 5 else 'Piętro 2'
tk = {t['name']: t['value'] for t in json.load(open(root + '/assets/palette/tokens.json'))['color']['tokens']}
fr = json.load(open(here + '/fragment.json'))['text']
im = Image.open(f'{d}/floorcard_a{"_" + md if md else ""}.png').convert('RGB'); im = im.resize((1920, 1080)) if im.width != 1920 else im; g = ImageDraw.Draw(im)
def put(key, txt, font, col, fit=False):
    x, y, w, h = fr[key]['rect']; s = fr[key]['size']
    while True:
        f = ImageFont.truetype(root + '/assets/fonts/' + font, s)
        if 'Gren' in font: f.set_variation_by_axes([800])
        if f.getlength(txt) <= w or s < 20: break
        s -= 2
    c = (x + w / 2, y + h / 2); a = f.getbbox('H', anchor='ls'); by = c[1] - a[1] / 2
    g.text((c[0], by + 5), txt, font=f, fill=tk['void-deep'], anchor='ms', stroke_width=5, stroke_fill=tk['void-deep'])
    g.text((c[0], by), txt, font=f, fill=tk[col], anchor='ms', stroke_width=4, stroke_fill=tk['void-deep']); print(key, s, f.getlength(txt))
put('title', T, 'GrenzeGotisch-Variable.ttf', 'bone'); put('number', N, 'GrenzeGotisch-Variable.ttf', 'flesh')
if len(sys.argv) > 6: put('subtitle', sys.argv[6], 'BTSilkscreenPL.ttf', 'flesh-dark')
im.save(out)
