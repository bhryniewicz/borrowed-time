"""python3 podglad.py <katalog roboczy> – podgląd na prawdziwym kadrze, GIF i pomiary."""
import sys, os; import numpy as np
from PIL import Image, ImageDraw
D = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__)); O = os.path.join(HERE, '../../../../../assets/sprites/v3/roj/reel_left_pipes_a')
pan = Image.open(D + '/../panel_bazowy.png').convert('RGB'); sheet = lambda n: (lambda s: [s.crop((519 * i, 0, 519 * i + 519, 1080)) for i in range(6)])(Image.open(O + n).convert('RGBA'))
def on(f): p = pan.copy(); p.paste(f, (0, 0), f); return p
sp, wi = sheet('_spin.png'), sheet('_win.png'); st = Image.open(O + '.png').convert('RGBA'); now = on(st)
o = Image.new('RGB', (519 * 2 + 20 + 780, 1840), '#1b1a1d'); o.paste(pan, (0, 0)); o.paste(now, (529, 0))
z = lambda b, k=3: now.crop(b).resize(((b[2] - b[0]) * k, (b[3] - b[1]) * k), 0)
o.paste(z((0, 30, 125, 270)), (1058, 0)); o.paste(z((0, 425, 125, 625)), (1440, 0)); o.paste(z((100, 565, 230, 625)), (1440, 620)); o.paste(z((410, 480, 519, 612)), (1440, 820))
o.paste(z((0, 425, 200, 625), 5).crop((0, 0, 1000, 1000)).resize((740, 740), 0), (0, 1090))
me = np.asarray(Image.open(D + '/metal.png')); b = np.asarray(pan)
def sw(px, y, t):
    d = ImageDraw.Draw(o); u, c = np.unique(px, axis=0, return_counts=True); s = np.argsort(-c)[:9]; x = 760; d.text((760, y), t, fill='white')
    for k in s: w = int(1000 * c[k] / len(px)); d.rectangle([x, y + 14, x + w, y + 64], fill=tuple(int(v) for v in u[k])); x += w
sw(me[me[..., 3] == 255][:, :3], 1100, 'metal rury'); sw(b[494:578, 422:466].reshape(-1, 3), 1180, 'metal panelu: obudowa wajchy')
for i in range(6): o.paste(on(sp[i]).crop((0, 410, 110, 550)).resize((165, 210), 0), (760 + 170 * i, 1270)); o.paste(on(wi[i]).crop((0, 410, 110, 550)).resize((165, 210), 0), (760 + 170 * i, 1490))
o.save(D + '/podglad.png')
q = [on(f).crop((0, 380, 400, 640)).resize((800, 520), 0) for f in sp * 3 + wi]; q[0].save(D + '/podglad.gif', save_all=True, append_images=q[1:], duration=130, loop=0)
A = np.array([np.asarray(f) for f in sp + wi]); al = A[..., 3].max(0) > 0; s0 = np.asarray(st); a0 = s0[..., 3] > 0
print('alfa', np.unique(A[..., 3]), 'spin0==static', (A[0] == s0).all(), 'win0==static', (A[6] == s0).all())
print('pokrycie % z cieniem', round(100 * a0.mean(), 2), 'metal %', round(100 * (me[..., 3] > 0).mean(), 2))
print('zmienne px spin', int((A[:6] != A[0]).any(-1).any(0).sum()), 'win', int((A[6:] != A[0]).any(-1).any(0).sum()))
c = A[..., :3].astype(int); print('zloto px', int(((c[..., 0] > c[..., 2] + 35) & (c[..., 1] > c[..., 2] + 20) & (A[..., 3] > 0)).sum()))
Z = dict(kaptur=(130, 0, 390, 196), tabliczki=(108, 196, 412, 240), bebny=(108, 240, 412, 576), licznik=(156, 610, 362, 674), waluty=(106, 690, 416, 826), zakladki=(104, 802, 418, 1002), wajcha=(418, 376, 519, 602), gzyms_pod_oknem=(108, 576, 412, 580), menu=(464, 10, 510, 58), krzyz1=(58, 273, 88, 315), krzyz2=(55, 710, 84, 750), proporzec1=(46, 196, 103, 427), proporzec2=(42, 637, 96, 848))
print('strefy', {k: int(al[y0:y1, x0:x1].sum()) for k, (x0, y0, x1, y1) in Z.items()})
r_ = np.asarray(pan).astype(int)[196:427, 46:103]; cloth = r_[..., 0] - r_[..., 1] > 18
print('zasłonięte px materiału proporca: spoczynek', int((a0[196:427, 46:103] & cloth).sum()), 'z animacją', int((al[196:427, 46:103] & cloth).sum()))
