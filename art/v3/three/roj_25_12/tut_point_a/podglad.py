"""Podglad na prawdziwym zrzucie gry: python3 podglad.py -> TMP/podglad.png"""
import json, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
P = '/home/user/borrowed-time/assets/sprites/v3/roj/tut_point_a_'; S = '/tmp/claude-0/s/944135267093/scratchpad/'; T = S+'samouczek/wgrze/tut_point_a/'
J = json.load(open(T+'tusz.json')); TP = json.load(open(T+'tips.json'))['tips']; o = lambda n: Image.open(P+n+'.png').convert('RGBA')
FT = lambda n, s: ImageFont.truetype(n, s)
def fr(n, i): w = J[n]['frame'][0]; return o(n).crop((i*w, 0, i*w+w, J[n]['frame'][1]))
def loop(im, n, i, box):
    """petla dopasowana do elementu: clear_rect -> box"""
    j = J[n]; cx, cy, cw, ch = j['clear_rect']; sx, sy = (box[2]-box[0])/cw, (box[3]-box[1])/ch; a = fr(n, i); a = a.resize((round(a.width*sx), round(a.height*sy)), Image.LANCZOS); im.alpha_composite(a, (max(0, round(box[0]-cx*sx)), max(0, round(box[1]-cy*sy)))); return sx, sy
def arm(im, f, at, ang=0., clip=None, tap=True):
    bare = abs(ang) > 25; a = o('hand_bare' if bare else 'hand'); t = o('tap_bare' if bare else 'tap').crop((f*440, 0, f*440+440, 340)); a.paste(t, (0, 0))
    c = Image.new('RGBA', (2800, 2800)); tx, ty = TP[4]; c.paste(a, (round(1400-tx), round(1400-ty))); c = c.rotate(-ang, Image.BICUBIC)
    lay = Image.new('RGBA', im.size); lay.paste(c, (at[0]-1400, at[1]-1400))
    if bare:
        import math; px, py = 257-tx, 142-ty; q = math.radians(ang); bx, by = at[0]+px*math.cos(q)-py*math.sin(q), at[1]+px*math.sin(q)+py*math.cos(q); b = o('badge'); lay.alpha_composite(b, (round(bx-45), round(by-8)))
    sh = lay.getchannel('A').filter(ImageFilter.GaussianBlur(9)).point(lambda v: v*.6); k = Image.new('RGBA', im.size, (13, 12, 15, 255)); k.putalpha(ImageChops.offset(sh, 6, 16))
    for l in (k, lay):
        if clip: m = Image.new('L', im.size, 0); ImageDraw.Draw(m).rectangle(clip, fill=255); l.putalpha(ImageChops.multiply(l.getchannel('A'), m))
        im.alpha_composite(l)
def dim(im, spots, op=.42):
    m = Image.new('L', im.size, int(255*op)); d = ImageDraw.Draw(m)
    for s in spots: d.ellipse((s[0]-60, s[1]-60, s[2]+60, s[3]+60), fill=0)
    k = Image.new('RGBA', im.size, (13, 12, 15, 255)); k.putalpha(m.filter(ImageFilter.GaussianBlur(45))); im.alpha_composite(k)
def nine(n, w, h, L=56, TT=44, R=48, B=44):
    a = o(n); W, H = a.size; r = Image.new('RGBA', (w, h)); xs = (0, L, W-R, W); ys = (0, TT, H-B, H); xd = (0, L, w-R, w); yd = (0, TT, h-B, h)
    for i in range(3):
        for j in range(3): r.paste(a.crop((xs[i], ys[j], xs[i+1], ys[j+1])).resize((xd[i+1]-xd[i], yd[j+1]-yd[j]), Image.LANCZOS), (xd[i], yd[j]))
    return r
def note(im, x, y, w, h, lines, task, k):
    a = nine('note', w, h); d = ImageDraw.Draw(a); f = FT(FONT, 22); d.text((62, 22), lines[0], font=FT(FONT, 16), fill='#6e1719'); yy = 50
    for l in lines[1:]: d.text((40, yy), l, font=f, fill='#1b1a1d'); yy += 28
    a.alpha_composite(fr('check', k), (32, yy+2)); d.text((104, yy+22), task, font=f, fill='#6e1719'); im.alpha_composite(a, (x, y))
import glob; FONT = [g for g in glob.glob('/home/user/borrowed-time/assets/fonts/**/*.ttf', recursive=True) if 'Elite' in g or 'elite' in g or 'pecial' in g][0]
bg = Image.open(S+'sciezka/_ui/start.png').convert('RGBA'); 
# 1: pulapka (palec stuka), 2: wajcha + pas monet (petla w trakcie rysowania)
A = bg.copy(); box = (1048, 436, 1156, 562); dim(A, [box]); loop(A, 'ring', 9, box); arm(A, 4, (1196, 520), 8, (0, 0, 1401, 1080)); note(A, 24, 640, 372, 222, ['Punkt 5 z 19', 'Pułapki pracują same, my', 'mamy opróżnić salę.'], 'Pokonaj demona', 0)
B = bg.copy(); box = (1836, 392, 1912, 580); dim(B, [box, (1520, 700, 1800, 800)]); loop(B, 'ring_t', 9, box); loop(B, 'ring_w', 5, (1524, 706, 1800, 794)); arm(B, 0, (1858, 636), 82); note(B, 24, 640, 372, 222, ['Punkt 3 z 19', 'Automat to nasz dział', 'finansów. 5 s za obrót.'], 'Pociągnij wajchę', 5)
B.alpha_composite(o('arrow'), (1290, 760)); a = o('arrow')
D = Image.new('RGBA', (1920, 2160+270), (36, 35, 42, 255)); D.paste(A, (0, 0)); D.paste(B, (0, 1080))
t = o('tap'); t = t.resize((1920, round(340*1920/3520)), Image.LANCZOS); D.alpha_composite(t, (0, 2190)); D.convert('RGB').save(T+'podglad.png', optimize=True)
A.crop((880, 330, 1480, 730)).convert('RGB').resize((1200, 800), Image.LANCZOS).save(T+'k_a.png'); B.crop((1240, 340, 1920, 1080)).convert('RGB').save(T+'k_b.png')
