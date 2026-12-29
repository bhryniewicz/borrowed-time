#!/usr/bin/env python3
"""Plansza anioła NIMB v4: koncept autora, wzór kreski, figura ×4, stawy, rodzina bossów w jednej skali, dwie aury w prawdziwej sali.
python3 plansza.py <robocze: gra_a.png, pr/kl/, aura_A/B.png, sala/{a_A,a_B,a_0,cios_A}.png> 0 -> plansza.png"""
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


BG = (46, 43, 56, 255); W = 4000; T = (230, 215, 205); SK = .76                             # px ekranu na px pliku
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); crop = lambda im: im.crop(im.getbbox())
def boss(i, z):
    e = D[f'boss_fig_{i}_idle']; K_ = D[f'boss_fig_{i}'].get('look', {}); w, h = e['size']; return crop(ekran(Image.open(f"{ROOT}/{e['file']}").convert('RGBA').crop((0, 0, w, h)), e['display_scale'], z, K_.get('gain', C['boss_gain']), K_.get('gamma', C['boss_gamma'])))
nowa = lambda f, z: crop(ekran(Image.open(f), SK, z, C['boss_gain'], C['boss_gamma']))


if __name__ == '__main__':
    P = Image.new('RGBA', (W, 12000), BG); d = ImageDraw.Draw(P); y = 24; tyt = lambda x, y, t, s=38: d.text((x, y), t, font=F(s), fill=T)
    def pasek(x, y, w, im, n=18, h=54):
        c = paski([im], n); k = w / len(c)
        for i, (q, _) in enumerate(c): d.rectangle([x + i * k, y, x + (i + 1) * k, y + h], fill=q)
    def wklej(im, x, y): P.alpha_composite(im, (int(x), int(y)))
    I = Image.open(f'{HERE}/ilustracja_autora.png').convert('RGBA'); tyt(40, y, 'KONCEPT AUTORA (pasek barw postaci)'); wklej(I.resize((2000, round(2000 * I.height / I.width)), Image.LANCZOS), 40, y + 60); h = round(2000 * I.height / I.width); wyc = I.crop((180, 10, 1420, 880)); pasek(40, y + 74 + h, 2000, wyc)
    a = np.asarray(wyc.convert('RGB'), np.float32) / 255; j = cv2.cvtColor(a, cv2.COLOR_RGB2LAB); lo, hi = np.percentile(j[..., 0], (1, 97)); j[..., 0] = np.clip((j[..., 0] - lo) / (hi - lo), 0, 1) ** .8 * 95; j[..., 1:] *= 1.5; j = Image.fromarray(np.uint8(np.clip(cv2.cvtColor(j, cv2.COLOR_LAB2RGB), 0, 1) * 255)).convert('RGBA'); tyt(2100, y, 'ta sama postać rozjaśniona'); jh = round(1860 * j.height / j.width); wklej(j.resize((1860, jh), Image.LANCZOS), 2100, y + 60)
    y += max(h + 160, jh + 90); big = nowa(f'{O}/gra_a.png', 4); tyt(40, y, 'NOWA FIGURA ×4 (barwy z ekranu gry)'); wklej(big, 40, y + 60); pasek(40, y + 80 + big.height, big.width, big); x = 40 + big.width + 80; tyt(x, y, 'WZÓR KRESKI (nie barw): małe demony autora ×4', 32); yy = y + 60
    for i, n in (('hardened', ''), ('heavy', ''), ('timebomb', '')): s = crop(ekran(Image.open(f"{ROOT}/{D['victim_' + i]['file']}"), D['victim_' + i]['display_scale'] * 1.39, 4, C['gain'], C['gamma'])); wklej(s, x, yy); x += s.width + 40; H = s.height
    x = 40 + big.width + 80; yy += 640; tyt(x, yy, 'GŁOWA I KRYSZTAŁ ×8', 32); g = ekran(Image.open(f'{O}/gra_a.png').crop((365, 200, 545, 420)), SK, 8, C['boss_gain'], C['boss_gamma'], 0); g = g.resize((round(g.width * .92), round(g.height * .92)), 0); wklej(g, x, yy + 50)
    y += max(big.height + 180, 640 + 60 + g.height + 60); tyt(40, y, 'STAWY ×2: zamach w górę · uderzenie w dół · uniesiona laska z piorunem · dwie klatki szkicu lotu'); x = 20; hh = 0
    for n in ('gora_00', 'dol_00', 'cios_00', 'idle_06', 'idle_16'): s = nowa(f'{O}/pr/kl/{n}.png', 2); s = s.resize((round(s.width * .70), round(s.height * .70)), Image.LANCZOS); wklej(s, x, y + 60); x += s.width + 20; hh = max(hh, s.height)
    y += hh + 100; tyt(40, y, 'RODZINA (jedna skala ekranu, ×2)'); y += 60; L = [boss(i, 2) for i in 'overtime the_clog distiller bell_bailiff turned_back'.split()], [nowa(f'{O}/gra_a.png', 2)] + [boss(i, 2) for i in 'triple_seven boiler_warden iron_stoker'.split()]
    for r in L:
        hh = max(i.height for i in r); gap = min(120, (W - 80 - sum(i.width for i in r)) // (len(r) - 1)); x = 40
        for i in r: wklej(i, x, y + hh - i.height); x += i.width + gap
        y += hh + 40
    y += 20; bx = (330, 0, 1130, 560); w = 1960; q = round(w * 560 / 800)
    for i, (k, t) in enumerate((('a_A', 'SALA, prawdziwy render: AURA A – poświata za sylwetką (polecana)'), ('a_B', 'AURA B – świetlista mandorla'), ('a_0', 'bez aury'), ('cios_A', 'cios z aurą A'))):
        X, Y = 30 + i % 2 * 1980, y + i // 2 * (q + 70); tyt(X, Y, t, 34); P.paste(Image.open(f'{O}/sala/{k}.png').convert('RGB').crop(bx).resize((w, q), Image.LANCZOS), (X, Y + 50))
    y += 2 * (q + 70) + 10; P = P.crop((0, 0, W, y)).convert('RGB'); P.save(f'{O}/plansza.png'); print(P.size)
