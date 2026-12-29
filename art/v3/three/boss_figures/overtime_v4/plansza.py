#!/usr/bin/env python3
"""Plansza v4: ilustracja autora i małe demony (wzory), obecna figura, odrzucony C z v3, nowe A i B (skala ekranu ×4), na dole kadry z sali.
python3 plansza.py <robocze: gra_a|b.png, gra_c_v3.png, sala/> <chwila sali>  -> plansza.png, wariant_a|b.png (kontur gry)"""
import json, os, sys
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(f'{HERE}/../../../../..'); O, SH = sys.argv[1], sys.argv[2]
D = {x['id']: x for x in json.load(open(f'{ROOT}/data/assets.json'))['assets']}; UI = json.load(open(f'{ROOT}/data/balance.json'))['ui']; C, K = UI['creature_look'], UI['creature_outline']
tok = lambda n: next(np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)]) / 255 for t in json.load(open(f"{ROOT}/assets/palette/tokens.json"))["color"]["tokens"] if t["name"] == n)
VOID, BONE = tok("void"), tok("bone")


def ekran(im, k, z, gain, gamma, pad=10):
    """Odpowiednik shaders/creature.gdshader: im w skali k px ekranu na px pliku, powiększenie z."""
    a = np.asarray(im.convert('RGBA'), np.float32) / 255; a[..., :3] *= a[..., 3:]; s = k * z
    a = cv2.resize(a, None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR if s > 1 else cv2.INTER_AREA); p = pad * z; a = np.pad(a, ((p, p), (p, p), (0, 0)))
    al = a[..., 3]; rgb = np.clip(a[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 1) ** gamma * gain
    def at(dx, dy): return cv2.warpAffine(al, np.float32([[1, 0, -dx], [0, 1, -dy]]), al.shape[::-1])
    line = edge = far = below = 0
    for i in range(8):
        c, q = np.cos(np.pi * i / 4), np.sin(np.pi * i / 4); f = lambda r: at(-c * r * z, -q * r * z)
        line = line + f(K['line_px']); n = f(K['line_px'] + K['edge_px']); edge = edge + n; below = below + n * q; far = far + f(K['halo_px'])
    u = np.clip((below + 1.2) / 2.4, 0, 1); up = K['edge_low'] + (1 - K['edge_low']) * u * u * (3 - 2 * u)
    li = np.maximum(np.minimum(edge * .5, 1) * K['edge_alpha'], (edge + far) / 16 * K['halo_alpha']) * up; ink = np.minimum(line * .5, 1) * K['line_alpha']
    ba = ink + li * (1 - ink); bc = VOID * ink[..., None] + BONE * (li * (1 - ink))[..., None]; A = al + ba * (1 - al)
    c = (rgb * al[..., None] + bc * (1 - al)[..., None]) / np.maximum(A, 1e-3)[..., None]
    return Image.fromarray(np.uint8(np.clip(np.dstack([c, A]), 0, 1) * 255))


def paski(ims, n=16):
    P = np.concatenate([np.asarray(i)[np.asarray(i)[..., 3] > 200][:, :3] for i in ims]).astype(np.float32) / 255
    P = P[np.random.default_rng(1).permutation(len(P))[:40000]]; lab = cv2.cvtColor(P[None], cv2.COLOR_RGB2LAB)[0]; cv2.setRNGSeed(2)
    _, l, c = cv2.kmeans(lab, n, None, (3, 50, .1), 3, cv2.KMEANS_PP_CENTERS); w = np.bincount(l[:, 0], minlength=n) / len(l); o = np.argsort(c[:, 0])
    return [(tuple(int(v * 255) for v in cv2.cvtColor(c[i][None, None], cv2.COLOR_LAB2RGB)[0, 0]), w[i]) for i in o]


Z = 4; BG = (46, 43, 56, 255); W = 4000; T = (230, 215, 205); crop = lambda im: im.crop(im.getbbox()); BK = (443 / 544, Z, C['boss_gain'], C['boss_gamma'])
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); spl = Image.open(f"{ROOT}/{D['boss_splash_overtime']['file']}").convert('RGBA'); wyc = spl.crop((340, 60, 1380, 800))
V = {'stara': Image.open(f"{ROOT}/{D['boss_fig_overtime_idle']['file']}").convert('RGBA').crop((0, 0, 544, 366)), 'c': Image.open(f'{O}/gra_c_v3.png'), 'a': Image.open(f'{O}/gra_a.png'), 'b': Image.open(f'{O}/gra_b.png')}
opis = {'stara': 'OBECNA figura w grze', 'c': 'ODRZUCONY wariant C (v3)', 'a': 'NOWY A – ZWARTY: poza i sylwetka z ilustracji', 'b': 'NOWY B – ROZWIANY: sunie, dół rwie się na smugi'}
big = {k: crop(ekran(im, *BK)) for k, im in V.items()}
for v in 'ab': i = ekran(V[v], 1, 3, C['boss_gain'], C['boss_gamma']); t = Image.new('RGBA', i.size, (58, 56, 72, 255)); t.alpha_composite(i); t.convert('RGB').save(f'{O}/wariant_{v}.png')
small = [(n, crop(ekran(Image.open(f"{ROOT}/{D['victim_' + i]['file']}"), D['victim_' + i]['display_scale'] * 1.39, Z, C['gain'], C['gamma']))) for i, n in (('hardened', 'Zatwardziały'), ('heavy', 'Ciężki'), ('timebomb', 'Tykacz'))]
P = Image.new('RGBA', (W, 9000), BG); d = ImageDraw.Draw(P)


def pasek(x, y, w, ims, h=54, n=16):
    cur = x; cols = paski(ims, n)
    for c, s in cols: k = w / len(cols); d.rectangle([cur, y, cur + k, y + h], fill=c); cur += k


d.text((40, 24), 'WZÓR POSTACI I BARW: ilustracja autora (wycinek)', font=F(38), fill=T); iw = 2260; ih = round(iw * wyc.height / wyc.width); P.alpha_composite(wyc.resize((iw, ih), Image.LANCZOS), (40, 84)); pasek(40, 84 + ih + 14, iw, [wyc], n=20)
x = 2360; d.text((x, 24), 'ta sama ilustracja, tylko rozjaśniona (żeby widzieć budowę)', font=F(32), fill=T); a = np.asarray(wyc.convert('RGB'), np.float32) / 255; j = Image.fromarray(np.uint8(np.clip(a * 2.2, 0, 1) ** .85 * 255)).convert('RGBA'); jh = round(1600 * wyc.height / wyc.width); P.alpha_composite(j.resize((1600, jh), Image.LANCZOS), (x, 84))
y = 84 + jh + 30; d.text((x, y), 'WZÓR KRESKI (nie barw): małe demony autora, ×4', font=F(32), fill=T); cx = x
for n, im in small: P.alpha_composite(im, (cx + (533 - im.width) // 2, y + 50)); cx += 533
y = max(84 + ih + 110, y + 60 + max(i.height for _, i in small) + 30); hb = max(i.height for i in big.values())
for i, (k, im) in enumerate(big.items()):
    x0, y0 = 40 + (i % 2) * (W // 2), y + (i // 2) * (hb + 190); P.alpha_composite(im, (x0 + (W // 2 - 80 - im.width) // 2, y0 + 60 + hb - im.height)); d.text((x0, y0), opis[k], font=F(38), fill=T); pasek(x0, y0 + hb + 76, W // 2 - 80, [im])
y += 2 * (hb + 190); d.text((40, y), 'W SALI: prawdziwy render gry (×2); po lewej A, po prawej B', font=F(38), fill=T); y += 60; bx = [int(q) for q in os.environ.get('KADR', '440,130,1420,560').split(',')]
for i, k in enumerate('ab'): s = Image.open(f'{O}/sala/overtime_ring_{SH}_{k}.png').convert('RGBA').crop(bx); s = s.resize((s.width * 2, s.height * 2), 0); P.alpha_composite(s, (40 + i * 1970, y))
P = P.crop((0, 0, W, y + (bx[3] - bx[1]) * 2 + 40)).convert('RGB'); P.save(f'{O}/plansza.png'); print(P.size)
