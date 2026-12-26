#!/usr/bin/env python3
"""preview.py <wynik.png> – makieta: połączenie przychodzące / okno rozmowy na rozmytym biurze; niżej taśmy 1:1."""
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../../..'); S = B + '/assets/sprites/v3/roj/'; g = lambda n: Image.open(S + n + '.png').convert('RGBA')
F = lambda n, s: ImageFont.truetype(f'{B}/assets/fonts/{n}', s); T, X = F('GrenzeGotisch-Variable.ttf', 32), F('PixelifySans-Variable.ttf' if os.path.exists(B + '/assets/fonts/PixelifySans-Variable.ttf') else 'GrenzeGotisch-Variable.ttf', 24)
bg = g('tut_bg_office'); bl = Image.blend(bg.filter(ImageFilter.GaussianBlur(9)), Image.new('RGBA', bg.size, '#1b1a1d'), .3); fr = lambda n, w, i: (lambda m: m.crop((i * w, 0, i * w + w, m.height)))(g(n)); bone = '#f3d8d8'
def nine(im, w, h, m):
    l, t, r, b = m; W, H = im.size; o = Image.new('RGBA', (w, h)); xs, ys = [(0, l, 0, l), (l, W - r, l, w - r), (W - r, W, w - r, w)], [(0, t, 0, t), (t, H - b, t, h - b), (H - b, H, h - b, h)]
    for a, c, p, q in xs:
        for d, e, u, v in ys: o.paste(im.crop((a, d, c, e)).resize((q - p, v - u)), (p, u))
    return o
A = bl.copy(); d = ImageDraw.Draw(A); x, y = 640, 370; A.alpha_composite(g('tut_call_incoming'), (x, y)); d.rectangle((x + 36, y + 40, x + 227, y + 231), fill='#6a6a72'); A.alpha_composite(g('tut_call_incoming'), (x, y)); A.alpha_composite(fr('tut_call_ring', 160, 2), (x + 240, y - 146))
for n, px in (('answer', 48), ('decline', 352)): A.alpha_composite(fr('tut_btn_' + n, 240, 0), (x + px, y + 260))
d.text((x + 280, y + 80), 'Kunegunda Stempel', font=T, fill=bone); d.text((x + 280, y + 125), 'Kadry · dzwoni…', font=X, fill='#d8b5b5'); d.text((x + 128, y + 288), 'ODBIERZ', font=X, fill=bone); d.text((x + 432, y + 288), 'ODRZUĆ', font=X, fill=bone)
C = bl.copy(); d = ImageDraw.Draw(C); x, y = 250, 220; d.rectangle((x + 60, y + 72, x + 699, y + 551), fill='#6a6a72'); C.alpha_composite(g('tut_call_window'), (x, y)); C.alpha_composite(fr('tut_btn_close', 40, 0), (x + 664, y + 17)); d.text((x + 126, y + 17), 'Rozmównica – Kadry', font=F('GrenzeGotisch-Variable.ttf', 26), fill=bone)
C.alpha_composite(nine(g('tut_bubble'), 600, 210, (60, 32, 32, 94)), (1010, 440)); d.multiline_text((1068, 474), 'Dzień dobry, Kunegunda Stempel, kadry.\nOdczyniamy demony z cudzych pomieszczeń,\na to jest pierwsze zlecenie.', font=X, fill='#24232a', spacing=10)
C.alpha_composite(g('tut_call_small'), (1500, 780)); C.alpha_composite(nine(g('tut_bubble_down'), 420, 160, (90, 32, 32, 62)), (1450, 640))
O = Image.new('RGBA', (1920, 1080 * 3 + 480), '#1b1a1d'); O.paste(bg, (0, 0)); O.paste(A, (0, 1080)); O.paste(C, (0, 2160)); y = 3260
for n in ('tut_call_ring', 'tut_btn_answer', 'tut_btn_decline'): O.alpha_composite(g(n), (20, y)); y += g(n).height + 10
O.alpha_composite(g('tut_bubble'), (1340, 3260)); O.alpha_composite(g('tut_bubble_down'), (1600, 3260)); O.alpha_composite(g('tut_btn_close'), (1340, 3440)); O.convert('RGB').save(sys.argv[1], optimize=True)
