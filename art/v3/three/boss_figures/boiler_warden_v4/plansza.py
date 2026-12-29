#!/usr/bin/env python3
"""Plansza do pokazania autorowi. python3 plansza.py <wynik> <stara taśma idle.png> <kadr sali.png> <kadr=opis …>  (kadry 1920×1080 z prawdziwej gry; kadr@x,y – środek wycinka) -> <wynik>/plansza.png"""
import sys
from podglad import EKR, Image, ImageDraw, ekran, tlo
from PIL import ImageFont
O, STARA, SALA, *KADRY = sys.argv[1:]; F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); T = (230, 215, 205); BG = (58, 56, 72); W = 4000
kl = lambda n, i: Image.open(f'{O}/kl/{n}_{i:02d}.png')
P = Image.new('RGB', (W, 7600), BG); d = ImageDraw.Draw(P); pis = lambda x, y, t: d.text((x, y), t, font=F(36), fill=T)
def daj(im, x, y, s, bg=None, crop=None):
    w, h = int(616 * s), int(449 * s); b = tlo(bg, w, h, s) if bg else Image.new('RGB', (w, h), BG); e = ekran(im, s); b.paste(e, (0, 0), e); P.paste(b if not crop else b.crop(crop), (x, y))
import os
il = Image.open(os.path.dirname(os.path.abspath(__file__)) + '/../../../../../assets/sprites/v3/boss_splash/boss_splash_boiler_warden.png').convert('RGB').crop((420, 20, 1360, 860)).resize((1007, 900)); pis(40, 20, 'ILUSTRACJA AUTORA'); P.paste(il, (40, 80))
pis(1130, 20, 'PRZED – płaszcz'); daj(Image.open(STARA).crop((0, 0, 616, 449)), 1130, 80, 2.0); pis(2560, 20, 'PO – istota z dymu, ta sama skala'); daj(kl('idle', 2), 2560, 80, 2.0)
y = 1040; pis(40, y, 'NOWA ×4 na ciemnym tle'); pis(2030, y, 'NOWA ×4 na posadzce sali – tło przeświecuje'); s = 4 * EKR; daj(kl('idle', 2), 40, y + 60, s, '#17151d'); daj(kl('walk', 3), 2030, y + 60, s, SALA); y += 60 + int(449 * s) + 40
pis(40, y, 'SPOCZYNEK ×3 – 6 kolejnych klatek (co 0,1 s)'); s = 3 * EKR; w, h = 1300, int(449 * s)
for i in range(6): daj(kl('idle', i), 40 + i % 3 * (w + 10), y + 60 + i // 3 * (h - 90), s, SALA, (90, 0, 90 + w, h - 100))
y += 60 + 2 * (h - 90) + 30; pis(40, y, 'PRAWDZIWA GRA'); w = 970
for i, k in enumerate(KADRY):
    f, op = k.split('='); f, at = f.split('@'); cx, cy = map(int, at.split(',')); im = Image.open(f).convert('RGB').crop((cx - 242, cy - 230, cx + 243, cy + 230)).resize((w, 920), Image.NEAREST); x = 40 + i % 4 * (w + 12); yy = y + 110 + i // 4 * 990; P.paste(im, (x, yy)); d.text((x, yy - 46), op, font=F(32), fill=T)
y += 110 + -(-len(KADRY) // 4) * 990; P.crop((0, 0, W, y)).save(f'{O}/plansza.png')
