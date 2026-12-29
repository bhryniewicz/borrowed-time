#!/usr/bin/env python3
"""Plansza: koncept autora, wzór kreski, warianty A/B ×4 z paskami barw, poza próbna, rodzina bossów w jednej skali, sala.
python3 plansza.py <robocze: gra_A.png, gra_B.png, gra_proba_0.png, sala/>  -> plansza.png"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(f'{HERE}/../../../../..'); O = sys.argv[1]; DS = .80
g = {'__file__': HERE + '/../bell_bailiff_v4/plansza.py', '__name__': 'p'}; A0 = sys.argv; sys.argv = ['x', '.', '0']; exec(open(HERE + '/../bell_bailiff_v4/plansza.py').read().split('Z = 4;')[0], g); sys.argv = A0
ekran, paski, C, D = (g[k] for k in ('ekran', 'paski', 'C', 'D')); W, BG, T = 4000, (58, 56, 72), (230, 215, 205); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); crop = lambda i: i.crop(i.getbbox())
P = Image.new('RGB', (W, 9000), BG); d = ImageDraw.Draw(P); tyt = lambda x, y, t, s=38: d.text((x, y), t, font=F(s), fill=T); put = lambda im, x, y: P.paste(im, (int(x), int(y)), im.convert('RGBA'))
nowa = lambda n, z: crop(ekran(Image.open(f'{O}/gra_{n}.png').convert('RGBA'), DS, z, C['boss_gain'], C['boss_gamma']))


def pasek(x, y, w, im, n=18, h=54):
    for i, (c, _) in enumerate(paski([im.convert('RGBA')], n)): d.rectangle([x + i * w / n, y, x + (i + 1) * w / n, y + h], fill=c)


def boss(i, z):
    e = D[f'boss_fig_{i}_idle']; k = D[f'boss_fig_{i}'].get('look', {}); im = Image.open(f"{ROOT}/{e['file']}").convert('RGBA').crop((0, 0, *e['size'])); return crop(ekran(im, e['display_scale'], z, k.get('gain', C['boss_gain']), k.get('gamma', C['boss_gamma'])))


spl = Image.open(HERE + '/ilustracja_autora.png').convert('RGB'); wyc = spl.crop((200, 10, 1280, 941)); j = Image.fromarray(np.uint8(np.clip(np.asarray(wyc, np.float32) / 255 * 1.7, 0, 1) ** .85 * 255))
tyt(40, 24, 'KONCEPT AUTORA'); P.paste(spl.resize((1760, 990), 1), (40, 84)); pasek(40, 1090, 1760, wyc); tyt(1840, 24, 'ten sam, rozjaśniony (żeby widzieć budowę)', 32); P.paste(j.resize((1150, 991), 1), (1840, 84)); tyt(3060, 24, 'WZÓR KRESKI: małe demony ×3', 32); y = 84
for i in ('hardened', 'heavy', 'timebomb'): e = D['victim_' + i]; im = crop(ekran(Image.open(f"{ROOT}/{e['file']}"), e['display_scale'] * 1.39, 3, C['gain'], C['gamma'])); put(im, 3060 + (880 - im.width) / 2, y); y += im.height + 14
y = max(y, 1160) + 40
for i, (n, t) in enumerate((('A', 'A ×4: czerwony żar jak na koncepcie (POLECANA)'), ('B', 'B ×4: siarkowy żar (nazwa frakcji)'))): im = nowa(n, 4); tyt(40 + i * 1980, y, t); put(im, 40 + i * 1980 + (1940 - im.width) / 2, y + 60); pasek(40 + i * 1980, y + 80 + im.height, 1900, im); h = im.height
y += h + 180; tyt(40, y, 'RODZINA: wszyscy bossowie w jednej skali (×2), nowy pierwszy'); y += 70; L = [nowa('A', 2)] + [boss(i, 2) for i in 'iron_stoker bell_bailiff distiller overtime triple_seven turned_back boiler_warden the_clog'.split()]
for r in (L[:4], L[4:]):
    if sum(i.width for i in r) > W - 40: k = (W - 40) / sum(i.width for i in r); print('rząd za szeroki', k)
    h = max(i.height for i in r); s = (W - sum(i.width for i in r)) / (len(r) + 1); x = s
    for i in r: put(i, x, y + h - i.height); x += i.width + s
    y += h + 30
tyt(40, y, 'SALA, prawdziwy render gry ×2: A'); tyt(2020, y, 'B')
for i, v in enumerate('AB'): P.paste(Image.open(f'{O}/sala/iron_stoker_ring_0_{v}.png').convert('RGB').crop((440, 60, 1420, 560)).resize((1960, 1000), 0), (30 + i * 1980, y + 60))
y += 1100; tyt(40, y, 'PRÓBA MECHANIZMU ×2 (nie taśma): klapy na sztorc, pręty rozchylone, żar mocniej'); im = nowa('proba_0', 2); put(im, 40, y + 60); y += im.height + 100
P = P.crop((0, 0, W, y)); P.save(f'{O}/plansza.png'); P.resize((W // 2, y // 2), 1).save(f'{O}/plansza_mala.png'); print(P.size)
