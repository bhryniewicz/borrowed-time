#!/usr/bin/env python3
"""Plansza Zatora v4: ilustracja autora, małe demony (kreska), obecna figura, nowa figura (skala ekranu ×4), dwie próbne pozy, kadry z sali.
python3 plansza.py <robocze: gra_rest|gora|dol.png, sala/>  -> plansza.png, wariant.png"""
import json, os, sys
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(f'{HERE}/../../../../..'); O = sys.argv[1]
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


Z = 4; BG = (46, 43, 56, 255); W = 4000; T = (230, 215, 205); crop = lambda im: im.crop(im.getbbox()); BK = (447 / 552, Z, C['boss_gain'], C['boss_gamma'])
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); wyc = Image.open(f"{ROOT}/{D['boss_splash_the_clog']['file']}").convert('RGBA').crop((250, 40, 1480, 900))
old = Image.open(f"{ROOT}/{D['boss_fig_the_clog_idle']['file']}").convert('RGBA').crop((0, 0, 552, 400)); ol = D['boss_fig_the_clog'].get('look', {})
big = {'stara': crop(ekran(old, 447 / 552, Z, ol.get('gain', C['boss_gain']), ol.get('gamma', C['boss_gamma']))), 'nowa': crop(ekran(Image.open(f'{O}/gra_rest.png'), *BK))}
opis = {'stara': 'OBECNA figura w grze', 'nowa': 'NOWA figura (v4): postać i barwy z ilustracji, kreska małych demonów'}
i = ekran(Image.open(f'{O}/gra_rest.png'), 1, 3, C['boss_gain'], C['boss_gamma']); t = Image.new('RGBA', i.size, (58, 56, 72, 255)); t.alpha_composite(i); t.convert('RGB').save(f'{O}/wariant.png')
small = [crop(ekran(Image.open(f"{ROOT}/{D['victim_' + i]['file']}"), D['victim_' + i]['display_scale'] * 1.39, Z, C['gain'], C['gamma'])) for i in ('hardened', 'heavy', 'timebomb')]
P = Image.new('RGBA', (W, 9000), BG); d = ImageDraw.Draw(P)


def pasek(x, y, w, ims, h=54, n=16):
    cur = x; cols = paski(ims, n)
    for c, s in cols: k = w / len(cols); d.rectangle([cur, y, cur + k, y + h], fill=c); cur += k


d.text((40, 24), 'WZÓR POSTACI I BARW: ilustracja autora (wycinek)', font=F(38), fill=T); iw = 2260; ih = round(iw * wyc.height / wyc.width); P.alpha_composite(wyc.resize((iw, ih), Image.LANCZOS), (40, 84)); pasek(40, 84 + ih + 14, iw, [wyc], n=20)
x = 2360; d.text((x, 24), 'ta sama ilustracja, tylko rozjaśniona', font=F(32), fill=T); a = np.asarray(wyc.convert('RGB'), np.float32) / 255; j = Image.fromarray(np.uint8(np.clip(a * 1.9, 0, 1) ** .8 * 255)).convert('RGBA'); jh = round(1600 * wyc.height / wyc.width); P.alpha_composite(j.resize((1600, jh), Image.LANCZOS), (x, 84))
y = 84 + jh + 30; d.text((x, y), 'WZÓR KRESKI (nie barw): małe demony, ×4', font=F(32), fill=T)
for k, im in enumerate(small): P.alpha_composite(im, (x + k * 533 + (533 - im.width) // 2, y + 50))
y = max(84 + ih + 110, y + 80 + max(i.height for i in small)); hb = max(i.height for i in big.values())
for i, (k, im) in enumerate(big.items()): x0 = 40 + i * (W // 2); P.alpha_composite(im, (x0 + (W // 2 - 80 - im.width) // 2, y + 60 + hb - im.height)); d.text((x0, y), opis[k], font=F(38), fill=T); pasek(x0, y + hb + 76, W // 2 - 80, [im])
y += hb + 190; d.text((40, y), 'W SALI: prawdziwy render gry (×2); po lewej obecna, po prawej nowa', font=F(38), fill=T); y += 60; bx = (440, 130, 1420, 560)
for i, k in enumerate(('stara', 'rest')): s = Image.open(f'{O}/sala/the_clog_ring_0_{k}.png').convert('RGBA').crop(bx); P.alpha_composite(s.resize((s.width * 2, s.height * 2), 0), (40 + i * 1970, y))
y += 2 * (bx[3] - bx[1]) + 40; d.text((40, y), 'Próba modelu (nie taśmy): ciśnienie rośnie · masa osiada', font=F(38), fill=T); y += 60; hh = 0
for i, k in enumerate(('gora', 'dol')): s = ekran(Image.open(f'{O}/gra_{k}.png'), 447 / 552, 3, C['boss_gain'], C['boss_gamma']); s = s.crop((0, 90, s.width, s.height)); P.alpha_composite(s, (40 + i * 1970 + 300, y)); hh = s.height
P = P.crop((0, 0, W, y + hh + 30)).convert('RGB'); P.save(f'{O}/plansza.png'); print(P.size)
