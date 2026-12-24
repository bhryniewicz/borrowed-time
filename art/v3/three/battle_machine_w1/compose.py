"""Plansze wariantu 1 (z /src): python3 compose.py"""
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from pixel import rgb
from symbols import sym, ORDER
O = Path(__file__).resolve().parent.parent
R = Path('/home/user/borrowed-time')
SHOT = Image.open(O / 'shot00000009.png').convert('RGB'); TODAY = SHOT.crop((1400, 0, 1920, 1080)); T = np.asarray(TODAY).astype(int)
DEM = Image.open('/tmp/claude-0/s/944135267093/scratchpad/poprawki/demony_v2_gra_set3.png').convert('RGB')
DEM0 = Image.open('/tmp/claude-0/s/944135267093/scratchpad/poprawki/demony_gra_set3.png').convert('RGB')
C = lambda n: tuple(int(v) for v in rgb(n))
RAW = lambda n: Image.open(O / f'raw/px_{n}.png').convert('RGBA')
CX, CY = (160, 260, 360), (297, 406, 514)
BOX = [[(x0, y0, x1, y1) for x0, x1 in ((116, 204), (215, 304), (315, 404))] for y0, y1 in ((246, 348), (357, 456), (464, 565))]
SOCK = [(x, y) for y in (833, 918) for x in (112, 213, 314)]
IDLE = [['bolt', 'shield', 'rain'], ['torch', 'watch', 'curse'], ['rain', 'bolt', 'torch']]
WIN = [['shield', 'rain', 'torch'], ['bolt', 'bolt', 'bolt'], ['curse', 'watch', 'shield']]
CNT = {'bolt': 1, 'rain': 2, 'watch': 0, 'shield': 1, 'curse': 0, 'torch': 3}
def paste(d, s, p=(0, 0)): d.paste(s, p, s if s.mode == 'RGBA' else None)
def dil(m, n=1):
    for _ in range(n): p = np.pad(m, 1); m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return m
def cut(mask): return Image.fromarray(np.dstack([T, mask * 255]).astype(np.uint8), 'RGBA')

def live():
    """Żywe elementy z dzisiejszego panelu: kaptur, lampki, menu, zegar, waluty."""
    m = np.zeros((1080, 520), bool); yy, xx = np.mgrid[:1080, :520]
    h = np.asarray(Image.open(R / 'assets/ui/side_panel/hood/hood_b.png').getchannel('A')) > 120
    m[40:200, 161:361] |= h; m[196:] = False
    for i in range(8): m |= (xx - (202.5 + 17.05 * i)) ** 2 + (yy - 184.5) ** 2 < 56
    m |= (xx - 487.5) ** 2 + (yy - 33.5) ** 2 < 441
    lum = T.max(-1)
    for x0, y0, x1, y1, d in ((205, 618, 322, 666, 0), (122, 706, 204, 796, 3), (218, 706, 304, 796, 3), (318, 706, 400, 796, 3)):
        s = lum[y0:y1, x0:x1]; k = dil(s > 62, d) if d else (s > 48) | (s < 9)
        m[y0:y1, x0:x1] |= k
    return cut(m)
LIVE = live()

def lamp(on):
    im = Image.new('RGBA', (12, 12)); d = ImageDraw.Draw(im); d.rectangle((2, 0, 9, 11), fill=C('void' if on else 'panel')); d.rectangle((0, 2, 11, 9), fill=C('void' if on else 'panel'))
    d.rectangle((2, 2, 9, 9), fill=C('blood' if on else 'void-deep')); d.rectangle((4, 2, 7, 3), fill=C('alarm' if on else 'ash-light')); d.rectangle((2, 4, 3, 7), fill=C('alarm' if on else 'ash-light'))
    if on: d.rectangle((4, 4, 7, 7), fill=C('alarm')); d.rectangle((4, 4, 5, 5), fill=C('bone'))
    return im
RAMP = [rgb(n) for n in ('void-deep', 'iron-shadow', 'void', 'pause-stripe', 'void-2', 'wall-seam', 'panel', 'ash-light', 'flesh-dark', 'flesh', 'bone-shade', 'bone')]
def lower(im, steps=2, red=None):
    """Przygaszenie po tokenach (stopnie rampy w dół; czerwienie → niższa czerwień)."""
    a = np.asarray(im.convert('RGBA')).copy(); c = a[..., :3].astype(float)
    rr = np.array([C(n) for n in ('void-deep', 'scab-deep', 'scab-dark', 'scab', 'blood', 'alarm')], float); G = np.array(RAMP)
    isr = c[..., 0] - c[..., 1:].max(-1) > 45
    gi = np.maximum(np.abs(c[..., None, :] - G).sum(-1).argmin(-1) - steps, 0); ri = np.maximum(np.abs(c[..., None, :] - rr).sum(-1).argmin(-1) - 2, 0)
    a[..., :3] = np.where(isr[..., None], rr[ri], G[gi]); return Image.fromarray(a)

def sockets(cnt, active=None):
    im = Image.new('RGBA', (520, 1080)); d = ImageDraw.Draw(im); f = RAW('all')
    for k, (x, y) in zip(ORDER, SOCK):
        s = sym(k).resize((56, 56), 0); n = cnt[k]
        if k == active:
            for yy in range(y + 6, y + 76, 2):
                for xx in range(x + 6, x + 90, 2):
                    q = ((xx - x - 47) / 46) ** 2 + ((yy - y - 41) / 40) ** 2 + random.Random(xx * 999 + yy).random() * .3
                    d.rectangle((xx, yy, xx + 1, yy + 1), fill=C('blood' if q < .3 else 'scab' if q < .75 else 'scab-dark'))
            for e, w in (('alarm', 0), ('bone', 2)):
                d.polygon([(x + 7, y + w), (x + 88, y + w), (x + 95 - w, y + 7), (x + 95 - w, y + 75), (x + 88, y + 82 - w), (x + 7, y + 82 - w), (x + w, y + 75), (x + w, y + 7)], outline=C(e), width=2)
        elif n == 0: s = lower(s, 4)
        paste(im, s, (x + 19, y + 5))
        for i in range(3): paste(im, lamp(i < n), (x + 23 + i * 18, y + 64))
    return im

def tiles(im, grid, dimmed=()):
    for r in range(3):
        for c in range(3):
            s = sym(grid[r][c]).resize((84, 84), 0)
            if (r, c) in dimmed:
                b = tuple(BOX[r][c]); t = im.crop(b); im.paste(lower(t, 2).convert('RGB'), b[:2]); s = lower(s, 5)
            paste(im, s, (CX[c] - 42, CY[r] - 42))

def jag(pts, seed, amp=9, step=14):
    rn = random.Random(seed); o = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        n = max(1, int(np.hypot(bx - ax, by - ay) / step)); L = np.hypot(bx - ax, by - ay) or 1
        for i in range(n): j = 0 if i == 0 else rn.uniform(-amp, amp); o.append((ax + (bx - ax) * i / n - (by - ay) / L * j, ay + (by - ay) * i / n + (bx - ax) / L * j))
    return o + [pts[-1]]
def strand(im, pts, k=1, cols=(('blood', 5), ('alarm', 3), ('bone', 1))):
    """Wyładowanie na siatce 2 px."""
    w, h = im.size; l = Image.new('RGBA', (w // 2, h // 2)); d = ImageDraw.Draw(l); q = [(x / 2, y / 2) for x, y in pts]
    for c, ww in cols: d.line(q, fill=C(c), width=max(1, round(ww * k)))
    paste(im, l.resize((w, h), 0))

def battle(grid=IDLE, cnt=CNT, active=None, win=None):
    im = RAW('all').convert('RGB'); paste(im, LIVE)
    dim = [(r, c) for r in range(3) for c in range(3) if win is not None and r != win]
    tiles(im, grid, dim); paste(im, sockets(cnt, active))
    if win is not None:
        d = ImageDraw.Draw(im)
        for c in range(3):
            x0, y0, x1, y1 = BOX[win][c]; a = np.asarray(im).copy(); f = a[y0 + 10:y1 - 10, x0 + 10:x1 - 10]
            for t, n in (('panel', 'scab'), ('wall-seam', 'scab-dark'), ('ash-light', 'scab'), ('void-2', 'scab-dark')): f[(f == C(t)).all(-1)] = C(n)
            im = Image.fromarray(a); d = ImageDraw.Draw(im)
            for e, col in ((3, 'blood'), (1, 'alarm'), (-1, 'alarm'), (-3, 'bone')):
                k = 12; X0, Y0, X1, Y1 = x0 - e, y0 - e, x1 + e, y1 + e
                d.polygon([(X0 + k, Y0), (X1 - k, Y0), (X1, Y0 + k), (X1, Y1 - k), (X1 - k, Y1), (X0 + k, Y1), (X0, Y1 - k), (X0, Y0 + k)], outline=C(col), width=2)
        for i, (a, b) in enumerate(((190, 232), (290, 332))): strand(im, jag([(a, 400), (b, 408)], 4 + i, 7, 9), .8)
        x, y = SOCK[ORDER.index(active)]
        strand(im, jag([(128, 440), (111, 470), (110, 590), (106, 690), (110, 820), (x + 22, y + 22)], 11, 5, 15), .8)
        strand(im, jag([(408, 400), (430, 392), (455, 372)], 8, 5, 10), .5)
    return im

def field(demons=True):
    im = SHOT.copy()
    im.paste(DEM.crop((400, 18, 1012, 134)), (400, 18))
    im.paste(DEM0.crop((398, 268, 541, 314)), (398, 268)); im.paste(SHOT.crop((551, 268, 566, 324)), (536, 268)); im.paste(im.crop((398, 302, 552, 311)), (398, 311)); im.paste(DEM.crop((398, 320, 552, 326)), (398, 320))
    if demons:
        for b in ((436, 318, 514, 426), (570, 318, 660, 426), (690, 316, 816, 426)): im.paste(DEM.crop(b), b[:2])
    return im

def strikes(im):
    a = np.asarray(im).astype(float); fl = np.zeros(a.shape[:2])
    for i, (x, f) in enumerate(((474, 4), (614, 4), (752, 5))):
        t = Image.open(R / f'assets/sprites/v3/skill_bolt/bolt_{i}.png').convert('L'); w, h = t.width // 4, t.height // 3
        g = np.asarray(t.crop((f % 4 * w, f // 4 * h, f % 4 * w + w, f // 4 * h + h))).astype(float) / 255; ys, xs = np.where(g[-160:] > g[-160:].max() * .8); g = g[:h - 160 + ys.max() + 1]; fx = int(xs[ys > ys.max() - 8].mean())
        k = 0.5; g = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((int(w * k) // 3, int(g.shape[0] * k) // 3), Image.BOX).resize((int(w * k) // 3 * 3, int(g.shape[0] * k) // 3 * 3), 0)).astype(float) / 255
        X, Y = int(x - fx * k), 420 - g.shape[0]; y0 = max(0, -Y); y1 = min(1080, Y + g.shape[0]); fl[max(Y, 0):y1, X:X + g.shape[1]] = np.maximum(fl[max(Y, 0):y1, X:X + g.shape[1]], g[y0:y0 + y1 - max(Y, 0)])
        yy, xx = np.mgrid[:1080, :1920]; e = np.clip(1 - np.hypot((xx // 6 * 6 - x) / 150, (yy // 6 * 6 - 420) / 40), 0, 1); a += e[..., None] ** 2 * np.array([120, 70, 75])
    v = fl[..., None]; v = v * .95; core = np.clip((v - .4) / .3, 0, 1); a = a * (1 - core) + rgb('bone') * core + np.clip(v, 0, .5) * rgb('alarm') * .9 * (1 - core)
    a[:, 1400:] = np.asarray(im)[:, 1400:]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

F = lambda s, b='BTSilkscreenPL.ttf': ImageFont.truetype(str(R / 'assets/fonts' / b), s)
def text(d, p, t, s=16, col='bone', font='BTSilkscreenPL.ttf', w=None, lh=None):
    d.fontmode = '1' if font != BODY else 'L'; f = F(s, font); x, y = p
    if w:
        out, ln = [], ''
        for q in t.split(' '):
            if f.getlength((ln + ' ' + q).strip()) > w: out.append(ln); ln = q
            else: ln = (ln + ' ' + q).strip()
        for l in out + [ln]: d.text((x, y), l, C(col), f); y += lh or s + 6
        return y
    d.text(p, t, C(col), f)
BODY = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
DESC = {'bolt': ('PIORUNY', 'Trzy pioruny biją w najsilniejsze demony na mapie – także w bossa.'),
 'rain': ('DESZCZ KRWI', 'Przez kilka sekund pada krew: demony tracą życie, a każdy zabity daje więcej Krwi.'),
 'watch': ('DODATKOWY CZAS', 'Dolicza sekundy do zegara piętra; demony na chwilę stają w miejscu.'),
 'shield': ('ZAPORA', 'Żelazna krata odgradza Maszyny i pomocników – pochłania kilka następnych ciosów.'),
 'curse': ('KLĄTWA', 'Demony na mapie słabną: biją lżej i dostają większe obrażenia od Maszyn.'),
 'torch': ('ŚWIĘTY OGIEŃ', 'Pas podłogi staje w ogniu i pali każdego demona, który przez niego idzie.')}

def board_symbols():
    im = Image.new('RGB', (1720, 1500), C('void')); d = ImageDraw.Draw(im); tile = RAW('all').convert('RGB').crop((114, 244, 206, 350))
    text(d, (40, 24), 'SYMBOLE BITEWNE – 28×28 KOMÓREK, 21 TOKENÓW', 32); text(d, (40, 68), 'Duże: symbol ×2 względem gry (×6 komórki). Obok: na kamieniu 1:1 i w gnieździe zaklęcia.', 22, 'bone-shade', BODY)
    for i, k in enumerate(ORDER):
        x, y = 40 + i % 3 * 560, 120 + i // 3 * 690
        d.rectangle((x, y, x + 520, y + 650), fill=C('void-2'), outline=C('panel'), width=4); d.rectangle((x + 20, y + 20, x + 379, y + 379), fill=C('panel'))
        s = sym(k); b = s.resize((336, 336), 0); im.paste(b, (x + 32, y + 32), b)
        im.paste(tile, (x + 404, y + 20)); b = s.resize((84, 84), 0); im.paste(b, (x + 404 + 4, y + 20 + 11), b)
        b = s.resize((56, 56), 0); im.paste(b, (x + 422, y + 150), b)
        text(d, (x + 20, y + 400), DESC[k][0], 32, 'bone'); text(d, (x + 20, y + 450), DESC[k][1], 24, 'bone-shade', BODY, 480, 34)
        if k in ('bolt', 'rain'): text(d, (x + 20, y + 612), 'rysunek z wcześniejszej propozycji (sym_%s)' % k, 16, 'flesh-dark', BODY)
    im.save(O / 'w1_symbole_x6.png')

# --- scenorys przemiany ---
TOP = Image.open(R / 'assets/ui/side_panel/v6/side-panel-top-wall.png').convert('RGBA')
P = {n: RAW(n) for n in ('crown', 'jaw_top', 'jaw_bottom', 'arm_left', 'arm_right', 'clock', 'spells', 'lever', 'banners', 'stone')}
OLD = [[(1, 'soul')] * 3] * 3
def oldtile(r, c): return TODAY.crop(BOX[r][c])
NEWP = None
def newtile(r, c): return NEWP.crop(BOX[r][c])
def window(im, tl):
    """tl[c] = (kto, wysokość 0..1) na kolumnę; tło – żar."""
    a = np.asarray(RAW('all').convert('RGB')).copy(); bg = Image.fromarray(a)
    im.paste(bg.crop((112, 236, 409, 572)), (112, 236)); d = ImageDraw.Draw(im)
    for c in range(3):
        for r in range(3):
            who, k = tl[c]; b = BOX[r][c]; d.rectangle((b[0], b[1], b[2] - 1, b[3] - 1), fill=C('scab-dark'))
            for q in range(b[1], b[3], 4): d.rectangle((b[0] + (q * 7) % 60, q, b[0] + (q * 7) % 60 + 20, q + 1), fill=C('scab'))
            t = (oldtile if who == 'old' else newtile)(r, c); h = max(4, int((b[3] - b[1]) * k) // 2 * 2); t = t.resize((t.width, h), 0)
            if k < .7: t = lower(t, 1).convert('RGB')
            y = (b[1] + b[3] - h) // 2; im.paste(t, (b[0], y)); d.rectangle((b[0], y - 2, b[2] - 1, y - 1), fill=C('ink')); d.rectangle((b[0], y + h, b[2] - 1, y + h + 1), fill=C('ink'))
def banners_up(im, k):
    """k = ile sztandaru górnego zostało (1 → 0): materiał zwija się pod belkę."""
    st = P['stone'].convert('RGB')
    for x0, x1 in ((46, 104), (418, 474)):
        y0, y1 = 200, 432; keep = int((y1 - y0) * k)
        src = TODAY.crop((x0, y0, x1, y1)); im.paste(st.crop((x0, 232, x1, y1)), (x0, 232)); 
        if keep > 34: im.paste(src.crop((0, 0, x1 - x0, 32)), (x0, y0)); a = src.crop((0, y1 - y0 - keep + 32, x1 - x0, y1 - y0)); m = np.asarray(a).astype(int); m = (m[..., 0] - m[..., 1] > 12); im.paste(a, (x0, 232), Image.fromarray((m * 255).astype(np.uint8)))
        else: im.paste(st.crop((x0, 200, x1, 232)), (x0, 200))
def bay(im, tabs=None, spells=None, sc=None):
    """Dolna wnęka: tabs = zjazd tabliczek w px, spells = zjazd gniazd w px (0 = na miejscu)."""
    box = (112, 832, 409, 1000); v = Image.new('RGB', (297, 168), C('void-deep'))
    if tabs is not None: v.paste(TODAY.crop((112, 832, 409, 956)), (0, tabs)); 
    if tabs is not None and tabs: ImageDraw.Draw(v).rectangle((0, 0, 297, min(tabs, 168)), fill=C('void-deep'))
    if spells is not None:
        l = RAW('all').convert('RGB'); paste(l, sockets(CNT)); v.paste(l.crop(box), (0, spells))
    im.paste(v, box[:2])
def sparks(im, pts, seed=3, n=7, L=22):
    rn = random.Random(seed); d = ImageDraw.Draw(im)
    for x, y in pts:
        for i in range(n):
            a = rn.uniform(0, 6.28); r0, r1 = rn.uniform(4, 9), rn.uniform(10, L); c = rn.choice(('bone', 'bone', 'alarm', 'flesh'))
            for t in np.arange(r0, r1, 2): X, Y = int(x + np.cos(a) * t) // 2 * 2, int(y + np.sin(a) * t) // 2 * 2; d.rectangle((X, Y, X + 1, Y + 1), fill=C(c))
        d.rectangle((x - 3, y - 3, x + 3, y + 3), fill=C('bone'))
def iron(im, k, spells=False):
    """Okucia rozsunięte o k·droga (0 = zatrzaśnięte)."""
    for n, (dx, dy) in dict(crown=(0, -70), arm_left=(-64, 0), arm_right=(64, 0), jaw_top=(0, -34), jaw_bottom=(0, 34), clock=(0, 0)).items():
        if n == 'clock' and k > .2: continue
        paste(im, P[n], (int(dx * k) // 2 * 2, int(dy * k) // 2 * 2))
SLAM = [(104, 212), (417, 212), (104, 590), (417, 590), (78, 356), (443, 356), (260, 60), (40, 620), (482, 620)]
def redraw_live(im):
    m = Image.new('1', (520, 1080)); d = ImageDraw.Draw(m); d.ellipse((472, 388, 513, 430), fill=1); d.line((465, 517, 490, 425), fill=1, width=17); d.rectangle((424, 488, 500, 592), fill=1)
    im.paste(TODAY, (0, 0), m); paste(im, LIVE)

def story():
    global NEWP
    NEWP = battle(); new, old = NEWP, TODAY.copy(); S = []
    a = old.copy(); S.append((a, '0,00 s', 'ZWYKŁA', 'Fala rusza: uderza dzwon, bębny stają.'))
    a = old.copy(); window(a, [('old', 1)] * 3); banners_up(a, .5); bay(a, 40); S.append((a, '0,12 s', 'ŻAR W FUGACH', 'Między kamieniami zapala się żar. Górne sztandary zwijają się, tabliczki zakładek zjeżdżają w cokół.'))
    a = old.copy(); window(a, [('new', .3), ('old', .45), ('old', .85)]); banners_up(a, 0); bay(a, 104); iron(a, .8); redraw_live(a); S.append((a, '0,28 s', 'OBRÓT KAMIENI', 'Dziewięć kamieni obraca się wokół poziomej osi, kolumna po kolumnie (co 0,06 s). Okucia nadjeżdżają z boków.'))
    a = old.copy(); window(a, [('new', 1), ('new', .75), ('new', .35)]); banners_up(a, 0); bay(a, None, 92); iron(a, .25); redraw_live(a); S.append((a, '0,44 s', 'OKUCIA SIADAJĄ', 'Na rewersach są symbole bitewne. Z cokołu wysuwają się gniazda zaklęć.'))
    a = new.copy(); bay(a, None, 14); sparks(a, SLAM); b = Image.new('RGB', a.size, C('void-deep')); b.paste(a, (0, 4)); S.append((b, '0,58 s', 'ZATRZASK', 'Szczęki, łuk i słupy zatrzaskują się naraz: iskry w zamkach, panel siada o 4 px, jeden ciężki dźwięk.'))
    S.append((new.copy(), '0,80 s', 'BITEWNA', 'Gotowa. Kręcić można już od 0,58 s – koniec to tylko gasnące iskry.'))
    B = [(new.copy(), '0,00 s', 'KONIEC HORDY', 'Ostatni demon pada, żar przygasa.')]
    a = new.copy(); window(a, [('new', .5), ('new', .9), ('new', 1)]); a2 = old.copy(); a2.paste(a.crop((112, 236, 409, 572)), (112, 236)); banners_up(a2, 0); bay(a2, None, 80); iron(a2, .3); redraw_live(a2); B.append((a2, '0,15 s', 'ZAMKI PUSZCZAJĄ', 'Okucia odskakują, gniazda zaklęć chowają się w cokół.'))
    a = old.copy(); window(a, [('old', 1), ('old', .6), ('old', .3)]); banners_up(a, .45); bay(a, 60); B.append((a, '0,32 s', 'POWRÓT KAMIENI', 'Kamienie obracają się na zwykłe symbole, sztandary opadają, tabliczki wjeżdżają.'))
    B.append((old.copy(), '0,50 s', 'ZWYKŁA', 'Faza przygotowania – bez dymu i błysku.'))
    cw, x0 = 310, 38; im = Image.new('RGB', (1920, 1560), C('void')); d = ImageDraw.Draw(im)
    text(d, (x0, 22), 'PRZEMIANA W BITEWNĄ – 0,8 s', 32)
    def row(fr, y, total, gap=0):
        d.rectangle((x0 + 4, y + 8, x0 + cw * len(fr) - 54, y + 11), fill=C('panel'))
        for i, (f, t, h, s) in enumerate(fr):
            x = x0 + i * cw; d.rectangle((x, y, x + 9, y + 19), fill=C('alarm')); d.rectangle((x + 10, y - 2, x + 20 + F(24).getlength(t), y + 22), fill=C('void')); text(d, (x + 16, y - 5), t, 24)
            d.rectangle((x - 3, y + 31, x + 262, y + 576), fill=C('ink')); im.paste(f.resize((260, 540), Image.BOX), (x, y + 34))
            text(d, (x, y + 584), h, 16, 'bone'); text(d, (x, y + 607), s, 15, 'bone-shade', BODY, 270, 20)
    row(S, 80, .8); text(d, (x0, 806), 'POWRÓT DO ZWYKŁEJ – 0,5 s', 32); row(B, 864, .5)
    x = x0 + 4 * cw + 10; text(d, (x, 880), 'ZASADY RUCHU', 24)
    y = 922
    for t in ('Zegar, waluty, kaptur i wajcha są na swoich miejscach przez całą przemianę – gracz nie gubi wzroku.', 'Ruszają się tylko okucia, kamienie i dolna strefa.', 'Okucia to osobne grafiki. Kamień pod spodem podmienia się w chwili zatrzasku, więc podmiany nie widać.', '„Ogranicz ruch”: jedna podmiana obrazu, bez lotu okuć i iskier.'):
        d.rectangle((x, y + 9, x + 5, y + 14), fill=C('alarm')); y = text(d, (x + 18, y), t, 19, 'bone-shade', BODY, 560, 27) + 12
    im.save(O / 'w1_przemiana_klatki.png'); S[2][0].save(O / 'k3.png'); S[4][0].save(O / 'k5.png')

if __name__ == '__main__':
    p = battle(); p.resize((1040, 2160), 0).save(O / 'w1_panel_x2.png')
    f = field(); f.paste(p, (1400, 0)); f.save(O / 'w1_caly_kadr.png')
    w = battle(WIN, dict(CNT, bolt=2), 'bolt', 1); g = field(); g.paste(w, (1400, 0)); strikes(g).save(O / 'w1_trojka_zaklecie.png')
    s = Image.new('RGB', (1100, 1140), C('void')); s.paste(TODAY, (20, 50)); s.paste(p, (560, 50)); d = ImageDraw.Draw(s); text(d, (20, 10), 'DZIŚ – PRZYGOTOWANIE', 24); text(d, (560, 10), 'BITEWNA – HORDA', 24); s.save(O / 'w1_obok_dzisiejszego.png')
    board_symbols(); story()
