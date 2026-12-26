#!/usr/bin/env python3
"""Podgląd: 3 klatki (zapalenie, pełny blask, drganie) + nazwa przykładowa fontem gry. python3 preview.py <katalog wyniku> <fragment.json> <plik>"""
import json, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
A, J, P = sys.argv[1], json.load(open(sys.argv[2])), sys.argv[3]; ROOT = __file__.rsplit('/art/', 1)[0]
bg, mk, tp = (Image.open(f'{A}/studio_b_{k}.png').convert('RGBA') for k in ('bg', 'mark', 'anim')); fw, fh = J['anim']['frame_size']
def shot(i, light, name):
    im = bg.copy(); r = J['mark']['rect']; im.alpha_composite(mk.resize((r[2], r[3]), Image.LANCZOS), (r[0], r[1])) if name >= 1 else 0
    if name: 
        x, y, w, h = J['name_rect']; f = ImageFont.truetype(f'{ROOT}/assets/fonts/GrenzeGotisch-Variable.ttf', 120); f.set_variation_by_axes([700]); t = 'Cambodgan Studios'
        L = Image.new('RGBA', im.size); d = ImageDraw.Draw(L); d.text((x + w / 2 + 3, y + h / 2 + 4), t, font=f, fill='#0d0c0f', anchor='mm'); d.text((x + w / 2, y + h / 2), t, font=f, fill='#d8b5b5', anchor='mm'); im.alpha_composite(L)
    im = Image.blend(Image.new('RGBA', im.size, '#000000'), im, light); im.alpha_composite(tp.crop((i * fw, 0, i * fw + fw, fh)), tuple(J['anim']['pos'])); return im.convert('RGB')
S = [shot(1, .12, 0), shot(2, .7, 1), shot(7, 1, 1)]; W = Image.new('RGB', (1920, 1620))
for k, s in enumerate(S[:2]): W.paste(s.resize((960, 540), Image.LANCZOS), (k * 960, 0))
W.paste(S[2], (0, 540)); W.save(P)
