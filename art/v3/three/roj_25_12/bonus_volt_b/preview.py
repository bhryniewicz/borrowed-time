"""Podgląd na prawdziwych zrzutach: zwykła | bonus | bonus z pętlą, 4 klatki przemiany; kontrola krańców taśmy."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

W, OUT = Path(sys.argv[1]), Path(sys.argv[2])
P = OUT / 'bonus_volt_b_'
im = lambda n: Image.open(f'{P}{n}.png').convert('RGBA')
sh = lambda n: Image.open(W.parent / n).convert('RGBA').crop((1401, 0, 1920, 1080))
nor, bon = sh('stan_zwykly.png'), sh('stan_bonus.png')
cell = lambda t, i, w: t.crop((i * w, 0, (i + 1) * w, t.height))
# bęben i cyfry zegara wycięte ze zrzutu bonusu
b = np.array(bon)
dm = np.zeros((1080, 519), bool)
dm[232:578, 101:417] = True
red = (b[..., 0].astype(int) - b[..., 2] > 25)
for x in range(97, 421):
    dm[228:582, x] = True
b[530:582, 97:165] = b[530:582, 353:421][:, ::-1]        # kursor ze zrzutu
red = (b[..., 0].astype(int) - b[..., 2] > 12)
inner = np.zeros_like(dm); inner[244:566, 113:405] = True
dm &= ~(red & ~inner)
drum = b.copy()
drum[..., 3] = dm * 255
drum = Image.fromarray(drum)
paw = bon.crop((400, 385, 432, 427))
pa = np.array(paw); pa[..., 3] = np.where(pa[..., 0].astype(int) - pa[..., 2] > 12, 0, 255)
pa[:, :21, 3] = 255
paw = Image.fromarray(pa)
dig = np.array(bon.crop((190, 620, 330, 664)))
dig[..., 3] = np.where(dig[..., :3].min(-1) > 90, 255, 0)
dig = Image.fromarray(dig)


def bonus(i):
    c = Image.new('RGBA', (519, 1080))
    c.paste(im('frame'), (0, 0)); c.paste(im('bottom'), (0, 956))
    c.alpha_composite(im('wall'), (0, 694))
    c.alpha_composite(cell(im('idle'), i, 134), (192, 54))
    c.alpha_composite(drum); c.alpha_composite(cell(im('backlight'), i, 270), (124, 255)); c.alpha_composite(paw, (400, 385))
    lever(c)
    c.alpha_composite(cell(im('knob_glow'), i, 108).crop((0, 0, 81, 108)), (438, 355))
    c.alpha_composite(dig, (190, 620)); menu(c)
    return c


def lever(c):
    c.alpha_composite(im('lever'), (453, 421)); c.alpha_composite(im('lever_knob'), (470, 387))


def menu(c):
    c.paste(nor.crop((464, 10, 512, 57)), (464, 10))


def morph(i):
    c = nor.copy()
    x = GAP[i]
    if x:
        c.paste(drum.crop((x[0], 228, x[1], 582)), (x[0], 228), drum.crop((x[0], 228, x[1], 582)))
        if i >= 5:
            bl = Image.new('RGBA', (519, 1080)); bl.paste(cell(im('backlight'), i % 8, 270), (124, 255))
            bl = bl.crop((x[0], 228, x[1], 582)); c.alpha_composite(bl, (x[0], 228))
    if i >= 4:                                      # kaptur schowany (hide_hood_from)
        c.paste(Image.open(W / 'base/normal.png').convert('RGBA').crop((160, 56, 360, 197)), (160, 56))
    t = cell(im('morph'), i, 519)
    c.alpha_composite(t)
    if i >= 8:
        lever(c)
    else:
        k = nor.crop((450, 380, 519, 520)); a = np.array(k); a[..., 3] = np.where(a[..., :3].max(-1) > 62, 255, 0)
        k = Image.fromarray(a); c.alpha_composite(k, (450, 380))
    menu(c)
    return c


import json
J = json.loads((W / 'fragment.json').read_text())
GAP = [g['x'] for g in J['morph']['drum_gap']]
pics = [nor, bonus(1)]
o = Image.new('RGB', (519 * 2 + 12, 1080), (60, 60, 60))
for i, p in enumerate(pics):
    o.paste(p.convert('RGB'), (i * 531, 0))
fr = [2, 5, 7, 12]
q = Image.new('RGB', (4 * 531 - 12, 1080), (60, 60, 60))
for k, i in enumerate(fr):
    q.paste(morph(i).convert('RGB'), (k * 531, 0))
out = Image.new('RGB', (o.width + 12 + q.width, 1080), (60, 60, 60))
out.paste(o, (0, 0)); out.paste(q, (o.width + 12, 0))
out.save(W / 'podglad.png')
o.save(W / 'z_a.png'); q.save(W / 'z_b.png')
if '--gif' in sys.argv:
    seq = [nor] * 5 + [morph(i) for i in range(16)] + [bonus(i % 8) for i in range(16)] + [morph(i) for i in range(15, -1, -1)]
    seq = [s.convert('RGB').resize((346, 720), 1) for s in seq]
    seq[0].save(W / 'podglad.gif', save_all=True, append_images=seq[1:], duration=75, loop=0)
    a = Image.new('RGB', (16 * 260, 540))
    for i in range(16):
        a.paste(morph(i).convert('RGB').resize((258, 540), 1), (i * 260, 0))
    a.save(W / 'przemiana_16.png')
t0 = np.array(cell(im('morph'), 0, 519)); t1 = np.array(cell(im('morph'), 15, 519))
base = np.array(Image.open(W / 'base/normal.png').convert('RGBA'))
c = np.where(t1[..., 3:] > 0, t1, base)
f = np.array(Image.new('RGBA', (519, 1080)))
f[:956] = np.array(im('frame')); f[956:] = np.array(im('bottom'))
wl = np.array(im('wall')); m = wl[..., 3] > 0; f[694:1050][m] = wl[m]
d = np.abs(c.astype(int) - f).max(-1)
d[228:582, 97:421] = 0; d[612:673, 160:358] = 0
print('klatka 0 nieprzezroczystych px:', int((t0[..., 3] > 0).sum()), '| klatka 15 vs rama bonusu, różnych px:', int((d > 0).sum()))
