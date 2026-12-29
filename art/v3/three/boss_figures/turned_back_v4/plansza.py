#!/usr/bin/env python3
"""Plansza Odwróconego: ilustracja autora, małe demony (wzór kreski), obecna figura, nowa figura (skala ekranu ×4) i kadr z sali.
python3 plansza.py <robocze: gra_nowa.png, sala/> <chwila sali>  (KADR=x0,y0,x1,y1)"""
import os
src = open(os.path.dirname(os.path.abspath(__file__)) + '/../overtime_v4/plansza.py').read().split('Z = 4;')[0]; exec(src)
Z = 4; W = 4000; T = (230, 215, 205); LK = D['boss_fig_turned_back'].get('look', {}); BK = OLD = (D['boss_fig_turned_back_idle']['display_scale'], Z, LK.get('gain', C['boss_gain']), LK.get('gamma', C['boss_gamma']))
crop = lambda im: im.crop(im.getbbox()); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
wyc = Image.open(f"{ROOT}/{D['boss_splash_turned_back']['file']}").convert('RGBA').crop((440, 0, 1260, 941))
new = crop(ekran(Image.open(f'{O}/gra_nowa.png'), *BK)); old = crop(ekran(Image.open(f"{ROOT}/{D['boss_fig_turned_back_idle']['file']}").convert('RGBA').crop((0, 0, 312, 363)), *OLD))
P = Image.new('RGBA', (W, 6000), (46, 43, 56, 255)); d = ImageDraw.Draw(P)


def pasek(x, y, w, im, n=16):
    k = w / n
    for i, (c, _) in enumerate(paski([im], n)): d.rectangle([x + i * k, y, x + (i + 1) * k, y + 54], fill=c)


iw = 1280; ih = round(iw * wyc.height / wyc.width); d.text((40, 24), 'WZÓR POSTACI I BARW: ilustracja autora', font=F(36), fill=T); P.alpha_composite(wyc.resize((iw, ih), Image.LANCZOS), (40, 84)); pasek(40, 84 + ih + 14, iw, wyc)
a = np.asarray(wyc.convert('RGB'), np.float32) / 255; j = Image.fromarray(np.uint8(np.clip((a - .04) * 2.4, 0, 1) ** .8 * 255)).convert('RGBA')
d.text((1360, 24), 'ta sama, tylko rozjaśniona (żeby widzieć budowę)', font=F(36), fill=T); P.alpha_composite(j.resize((iw, ih), Image.LANCZOS), (1360, 84))
d.text((2700, 24), 'WZÓR KRESKI (nie barw): małe demony, ×4', font=F(36), fill=T); cy = 84
for i, n in (('hardened', 'Zatwardziały'), ('heavy', 'Ciężki'), ('timebomb', 'Tykacz')):
    im = crop(ekran(Image.open(f"{ROOT}/{D['victim_' + i]['file']}"), D['victim_' + i]['display_scale'] * 1.39, Z, C['gain'], C['gamma'])); P.alpha_composite(im, (3300 - im.width // 2, cy)); cy += im.height + 14
y = max(84 + ih + 110, cy + 20); hb = max(new.height, old.height)
for k, (t, im) in enumerate((('OBECNA figura w grze (×4)', old), ('NOWA figura (×4, z konturem gry)', new))):
    x0 = 40 + k * 2000; d.text((x0, y), t, font=F(40), fill=T); P.alpha_composite(im, (x0 + (1900 - im.width) // 2, y + 70 + hb - im.height)); pasek(x0, y + hb + 90, 1900, im)
y += hb + 190; bx = [int(q) for q in os.environ.get('KADR', '440,130,1420,560').split(',')]; d.text((40, y), 'W SALI: prawdziwy render gry (×2); po lewej obecna, po prawej NOWA', font=F(40), fill=T)
for i, k in enumerate(('stara', 'nowa')): s = Image.open(f'{O}/sala/turned_back_ring_{SH}_{k}.png').convert('RGBA').crop(bx); P.alpha_composite(s.resize((s.width * 2, s.height * 2), 0), (40 + i * 1970, y + 64))
P = P.crop((0, 0, W, y + 64 + (bx[3] - bx[1]) * 2 + 40)).convert('RGB'); P.save(f'{O}/plansza.png'); print(P.size)
