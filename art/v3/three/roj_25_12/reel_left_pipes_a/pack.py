"""python3 pack.py <raw> – przebiegi three.js -> nakładka 519×1080 w skórze panelu (recepta: automat_lewa/ANALIZA.md).
Komórka 2,4 px -> LANCZOS -> rampa 9 tonów ramy. Szum, kontur i plamy liczone raz; między klatkami zmienia się tylko dźwignia, wskazówka, płyn i para."""
import sys, os; import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); RAW = sys.argv[1]
OUT = os.path.join(HERE, '../../../../../assets/sprites/v3/roj/reel_left_pipes_a')
CW, CH, W, H = 216, 450, 519, 1080
RAMP = ['0d0c0f', '141317', '1b1a1d', '201f24', '24232a', '2c2b37', '353441', '4b4a5a', '8a6a6c']
hx = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)]); LW = np.array([.2126, .7152, .0722])
RGB = np.array([hx(h) for h in RAMP]); LUM = RGB @ LW
RED = np.array([hx(h) for h in ('2a1517', '3a1416', '6e1719', 'ac1717')])
LIGHT = np.array([-.56, .50, .66]); LIGHT /= np.linalg.norm(LIGHT)
OFF = {1: 0, 2: 4, 3: 18, 4: 0, 5: 0, 6: 0, 7: 0, 8: 0, 9: -8}   # ton części względem profilu rury
g = np.random.default_rng(11)
noise = lambda s: (lambda n: n / n.std())(nd.gaussian_filter(g.normal(0, 1, (H, W)), s))
N1, N2, N3, N4 = noise(2.2), noise(.8), noise(1.25), noise(5)

def load(k):
    a = [np.asarray(Image.open(f'{RAW}/{k}_{p}.png').convert('RGBA')).astype(np.float32) for p in ('id', 'nrm', 'dep')]
    ident = np.where(a[0][..., 3] > 127, np.rint(a[0][..., 0] / 20), 0).astype(int)
    n = a[1][..., :3] / 127.5 - 1; n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-3)
    dep = np.where(ident > 0, a[2][..., 0] / 2.55 - 40, -40.)
    l = np.interp(n @ LIGHT, [-.6, -.1, .15, .45, .64, .78, .9], [20, 27, 34, 43, 53, 63, 72])
    sh = np.zeros_like(l)                                      # cień kontaktowy: co z góry-lewej wystaje, przyciemnia to, co niżej
    for k_ in range(1, 6):
        d = np.roll(np.roll(dep, 4 * k_, 0), 2 * k_, 1); sh = np.maximum(sh, (d > dep + 1.6 + .5 * k_) * (20 - 2 * k_))
    for a in (0, 1): sh = np.maximum(sh, (np.roll(dep, -4, a) > dep + 1.2) * 13)   # szew także od strony światła
    l += np.vectorize(lambda i: OFF.get(i, 0))(np.arange(10))[ident] - sh
    return ident, l
def shrink(a, w, h, f=Image.BOX): return np.asarray(Image.fromarray(a.astype(np.float32)).resize((w, h), f))
def up(a): return np.asarray(Image.fromarray(a.astype(np.float32)).resize((CW * 10, CH * 10), 0).resize((W, H), Image.LANCZOS))
near = lambda l: np.abs(l[..., None] - LUM[:8]).argmin(-1)

def skin(ident, l, worn=.026, amp=1.):
    """finish() ze skora.py + obicia ważone krawędzią złącz; zwraca indeksy rampy i maskę."""
    A = shrink(ident > 0, CW, CH) > .5; w = shrink(ident > 0, CW, CH)
    cl = shrink(np.where(ident > 0, l, 0), CW, CH) / np.maximum(w, 1e-3)
    cl = np.where(A, cl, nd.grey_dilation(np.where(A, cl, 0), 3)); m = up(A) > .5
    v = up(cl); mid = np.asarray(Image.fromarray(ident.astype(np.uint8)).resize((W, H), 0))
    v = v + (N1 * 3.6 + N2 * 2.4 + N4 * 2.2) * amp
    yy = np.mgrid[0:H, 0:W][0]; v -= np.clip((yy - 420) / 150, 0, 1) * 5
    i = near(v); d = nd.distance_transform_edt(m)
    hard = np.isin(mid, (2, 8)); edge = hard & ~np.roll(np.roll(hard, 2, 0), 2, 1)      # krawędź złącza od lewej-góry
    lit = m & (v > 50) & np.isin(mid, (1, 2, 8)); s = N3 + edge * 1.5; cut = np.quantile(s[lit], 1 - worn * m.sum() / lit.sum())
    i[lit & (s > cut)] = 8
    dy, dx = np.gradient(nd.gaussian_filter(m * 1., 1.5)); dark = dx + dy < 0
    i[m & (d <= 1) & ~dark] = 2; i[m & (d <= 2) & dark] = 0
    return i, m, mid

pan = np.asarray(Image.open(os.path.join(HERE, 'rama.png')).convert('RGB')).astype(int); pi = near(pan @ LW)
ident, l = load('base'); I, M, MID = skin(ident, l)
hi = lambda k: shrink(ident == k, W, H) > .5                   # maska części w siatce 1 px
back, stone, face, glass = hi(7) & M, hi(9) & M, hi(4), hi(5)
yy, xx = np.mgrid[0:H, 0:W]
# wnęka: czerń z cieniem od lewej-góry, kamień wnęki tonami trzonu filara
I[back] = np.where(N1[back] + (xx[back] - 82) / 9 + (yy[back] - 520) / 45 > .9, 1, 0)
sv = l_ = up(shrink(np.where(ident == 9, l, 40), CW, CH)) * .85 + N1 * 3 + N2 * 2; I[stone] = np.clip(near(sv)[stone], 1, 7)
base = np.zeros((H, W, 4), np.uint8); base[M, :3] = RGB[I[M]]; base[M, 3] = 255
# tarcza manometru
C = (79.5, 495.)
base[face, :3] = RGB[2]
for a in range(-120, 121, 40):
    t = np.radians(a); x, y = int(round(C[0] + 7 * np.sin(t) - .5)), int(round(C[1] - 7 * np.cos(t) - .5)); base[y, x, :3] = RGB[7]
base[face & (yy < 490), :3] = np.where((base[face & (yy < 490), :3] == RGB[2]).all(-1)[:, None], RGB[4], base[face & (yy < 490), :3])
# retusz: obwódka manometru i ramka wziernika muszą się odciąć od płaszcza kociołka (jasno od lewej-góry, szew dookoła)
rr = np.hypot(xx + .5 - C[0], yy + .5 - C[1]); lit_ = (-(xx + .5 - C[0]) - (yy + .5 - C[1])) / np.maximum(rr, 1) / 1.414
rim = (rr <= 11.4) & ~face & (rr > 7); base[rim, :3] = RGB[near(58 + 20 * lit_ + N1 * 4 + N2 * 3)[rim]]
base[(rr > 11.4) & (rr <= 12.7) & M, :3] = RGB[1]
gd = nd.distance_transform_edt(~glass); fr_ = (gd > 0) & (gd <= 2.3); side = np.where((xx < 79) | (yy < 520), 72, 48)
base[fr_, :3] = RGB[near(side + N1 * 4 + N2 * 3)[fr_]]; base[(gd > 2.3) & (gd <= 3.3), :3] = RGB[1]
metal = M.copy()

# LEWA warstwa cienia: przyciemniony kamień (1–2 tony), zacieki i brud pod obejmami
def ground(mask):
    s = np.zeros_like(mask)
    for k in range(1, 6): s |= np.roll(np.roll(mask, k, 1), k, 0)
    s &= ~mask; far = nd.distance_transform_edt(~mask); st = np.where(far < 2.2, 2, 1) + (N2 > 1.1) * 1
    for x, y, n in [(9, 145, 17), (35, 145, 11), (8, 265, 12), (36, 265, 19), (10, 388, 15), (34, 388, 10), (9, 563, 12), (30, 88, 14), (41, 516, 13), (209, 602, 0), (116, 602, 9), (308, 602, 0)]:
        for q in range(n):
            xs = x + (q > n * .6 and N2[y, x] > 0); p = slice(xs, xs + (2 if q < n * .5 else 1))
            k = ~mask[y + q, p] & ~s[y + q, p]; s[y + q, p] |= k; st[y + q, p] = np.where(k, 1, st[y + q, p])
    s[(xx > 100) & (yy < 576)] = 0; s[yy > 603] &= xx[yy > 603] < 130
    return s, RGB[np.clip(pi - st, 0, 7)]
S_, SC = ground(M); full = base.copy(); full[S_, :3] = SC[S_]; full[S_, 3] = 255

NID = {}
for a in (38, 48, 58, 66, 74, 84): NID[a] = load(f'lever{a}')
def frame(lev=38, press=-70, level=.55, bub=None, puff=None, hot=0):
    o = full.copy(); mm = metal.copy()
    # płyn we wzierniku
    y0, y1 = 518.5, 537.5; ys = y1 - (y1 - y0) * level
    o[glass, :3] = RGB[1]; liq = glass & (yy >= ys); o[liq, :3] = hx('4f7751'); o[liq & (xx >= 81), :3] = hx('3a5740')
    if hot: o[liq & (N2 > .9 - hot), :3] = hx('71b071')
    o[glass & (yy == int(np.ceil(ys))), :3] = hx('71b071')
    if bub:
        for bx, by in bub:
            if ys + 1 < by < y1: o[int(by), int(bx), :3] = hx('71b071')
    # wskazówka
    im = Image.new('L', (W * 4, H * 4)); t = np.radians(press)
    ImageDraw.Draw(im).line([(C[0] * 4 - 6 * np.sin(t), C[1] * 4 + 6 * np.cos(t)), (C[0] * 4 + 30 * np.sin(t), C[1] * 4 - 30 * np.cos(t))], fill=255, width=6)
    nm = np.asarray(im.resize((W, H), Image.BOX)) > 105; o[nm & face, :3] = RGB[8]; o[int(C[1]), int(C[0]), :3] = RGB[7]
    # dźwignia
    idn, ll = NID[lev]; k = shrink(idn > 0, W, H) > .5; ball = shrink(idn == 6, W, H) > .5
    sh = np.zeros_like(k)
    for q in range(1, 5): sh |= np.roll(np.roll(k, q, 1), q, 0)
    sh &= ~k; cur = near(o[..., :3].astype(int) @ LW); o[sh, :3] = RGB[np.clip(cur[sh] - 2, 0, 7)]; o[sh, 3] = 255
    v = shrink(ll, W, H) + N2 * 2.5 + N1 * 2; e = nd.distance_transform_edt(k); rod = k & ~ball
    o[rod, :3] = RGB[near(v)[rod]]; o[ball, :3] = RED[np.digitize(v, [36, 56, 69.5])[ball]]
    o[k & (e <= 1), :3] = RGB[0]; o[k, 3] = 255
    if puff:                                                  # para: strzępy komórek 2,4 px, tony #353441/#4b4a5a
        c = np.zeros((CH, CW))
        for px, py, pr in puff: Y_, X_ = np.mgrid[0:CH, 0:CW]; c = np.maximum(c, 1.25 - np.hypot((X_ + .5) * 2.4 - px, ((Y_ + .5) * 2.4 - py) * 1.2) / pr)
        c = up(c); near_ = c > .15; c = c + N1 * .16; pm = near_ & (c > .45); free = pm & (~mm) & ~k
        o[free, :3] = np.where((c > .85)[free][:, None], RGB[7], RGB[6]); o[free, 3] = 255
    return o
P = lambda *a: list(a)
SPIN = [dict(), dict(lev=48, press=-55, level=.58, bub=P((78, 533)), puff=P((43, 445, 4))),
        dict(lev=58, press=-30, level=.62, bub=P((78, 529), (80, 535)), puff=P((44, 444, 5), (48, 439, 4.5))),
        dict(lev=66, press=-10, level=.66, bub=P((79, 526), (80, 531)), puff=P((46, 441, 5), (50, 434, 5))),
        dict(lev=58, press=-28, level=.62, bub=P((80, 528)), puff=P((50, 432, 4.5), (47, 438, 3))),
        dict(lev=48, press=-52, level=.58, bub=P((79, 533)), puff=P((51, 427, 3.2)))]
WIN = [dict(), dict(lev=66, press=0, level=.72, bub=P((78, 530), (80, 534)), puff=P((44, 445, 6)), hot=.2),
       dict(lev=84, press=70, level=.9, bub=P((79, 526), (80, 532)), puff=P((45, 443, 7), (50, 436, 7)), hot=.7),
       dict(lev=84, press=110, level=.95, bub=P((78, 524), (80, 530)), puff=P((46, 442, 6), (51, 432, 8), (49, 424, 5)), hot=.7),
       dict(lev=74, press=60, level=.8, bub=P((80, 527)), puff=P((50, 430, 7), (48, 421, 6)), hot=.3),
       dict(lev=58, press=-20, level=.65, bub=P((79, 531)), puff=P((50, 421, 4)))]
fr = [frame(**k) for k in SPIN]; wi = [frame(**k) for k in WIN]
Image.fromarray(fr[0]).save(OUT + '.png'); Image.fromarray(np.hstack(fr)).save(OUT + '_spin.png'); Image.fromarray(np.hstack(wi)).save(OUT + '_win.png')
mt = fr[0].copy(); mt[S_ | back] = 0; mt[stone] = 0; Image.fromarray(mt).save(os.path.join(RAW, '../metal.png'))   # sam metal do testu zgodności
