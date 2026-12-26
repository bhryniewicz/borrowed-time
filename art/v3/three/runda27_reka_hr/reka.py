"""Reka prowadzacej z Kadr (samouczek), wersja luzna: sam rekaw szaty i czarna dlon, kladzione wlosiem pedzla.
python3 reka.py <katalog wyjsciowy>  -> tut_point_a_hand(_bare).png 1240x340, tut_point_a_tap(_bare).png 8x440x340.
Czubki palca w klatkach = `tips` z data/assets.json (kod sie nie zmienia)."""
import sys, numpy as np, cv2
OUT = sys.argv[1].rstrip('/')+'/'; SS = 2; W, H = 1240, 340; PAD = 40; PW = W+PAD
TIPS = [(64.3, 89.2), (76, 81.7), (87.5, 75.3), (61.6, 87.4), (53.5, 93.9), (58.4, 88.5), (68.7, 85.3), (65.6, 88.3)]
r = np.random.default_rng(27)
C = lambda *a: np.array(a, np.float32)/255
INK, DEEP, MID, LIT, PALE, RED = C(9, 8, 11), C(27, 21, 33), C(58, 47, 69), C(98, 84, 112), C(140, 126, 152), C(112, 24, 28)
blur = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s*SS)

def spl(p, n=24):
    p = np.array(p, float); q = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); o = []
    for i in range(1, len(q)-2):
        a, b, c, d = q[i-1:i+3]; t = np.linspace(0, 1, n, endpoint=False)[:, None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.vstack(o+[q[-2:-1]])

def low(n, k): return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, k), r.normal(0, 1, k))

canvas = np.zeros((H*SS, PW*SS, 4), np.float32)  # premultiplikowane

def stroke(p, wid, col, op=.9, dry=.4, taper=(.12, .3), jit=.12):
    """pociagniecie: pasma wlosia o wlasnym odcieniu, schnace ku koncowi"""
    p = np.asarray(p, float)*SS; seg = np.hypot(*np.diff(p, axis=0).T); d = np.r_[0, np.cumsum(seg)]; n = max(6, int(d[-1]/5))
    t = np.linspace(0, d[-1], n); u = t/d[-1]; x = np.interp(t, d, p[:, 0]); y = np.interp(t, d, p[:, 1])
    dx, dy = np.gradient(x), np.gradient(y); l = np.hypot(dx, dy)+1e-6; nx, ny = -dy/l, dx/l
    w = wid*SS*np.clip(.35+u/taper[0]*.65, 0, 1)*np.clip(.2+(1-u)/taper[1]*.8, 0, 1)*(1+.12*low(n, 5))
    nb = int(np.clip(wid*SS/2.2, 4, 34)); m = int(wid*SS)+6
    x0, y0 = max(0, int(x.min())-m), max(0, int(y.min())-m); x1, y1 = min(PW*SS, int(x.max())+m), min(H*SS, int(y.max())+m)
    if x1-x0 < 2 or y1-y0 < 2: return
    a = np.zeros((y1-y0, x1-x0), np.uint8); v = np.zeros_like(a)
    for b in r.permutation(nb):
        o = b/(nb-1)-.5; load = r.uniform(.55, 1.5)-abs(o)*.5; s0 = int(n*max(0, r.normal(0, .03))); s1 = int(n*np.clip(r.uniform(.72, 1.1)-abs(o)*.12, .3, 1))
        gap = low(n, max(4, n//7))*.35; tone = int(np.clip(128+r.normal(0, 1)*jit*300, 20, 235)); tw = max(1, int(round(wid*SS/nb*1.6)))
        pts = np.stack([(x+nx*o*w-x0)*8, (y+ny*o*w-y0)*8], 1).astype(np.int32)
        for i in range(s0, max(s0, s1-1)):
            k = np.clip((load-dry*u[i]*1.5+gap[i])*2.2, 0, 1)
            if k < .12: continue
            cv2.line(a, tuple(map(int, pts[i])), tuple(map(int, pts[i+1])), int(255*k), tw, cv2.LINE_AA, 3)
            cv2.line(v, tuple(map(int, pts[i])), tuple(map(int, pts[i+1])), tone, tw, cv2.LINE_AA, 3)
    A = cv2.GaussianBlur(a.astype(np.float32)/255, (0, 0), .8)*op; T = 1+(cv2.GaussianBlur(v.astype(np.float32), (0, 0), .8)/128-1)*.55
    c = np.clip(col*np.clip(T, .5, 1.6)[..., None], 0, 1); s = canvas[y0:y1, x0:x1]; k = A[..., None]
    s[..., :3] = s[..., :3]*(1-k)+c*k; s[..., 3] = s[..., 3]*(1-A)+A

def poly(pts):
    m = np.zeros((H*SS, PW*SS), np.uint8); cv2.fillPoly(m, [np.int32(np.asarray(pts)*SS*8)], 255, cv2.LINE_AA, 3); return m/255.
def ramp(v):
    v = float(np.clip(v, 0, 1)); s = (0, .28, .55, .8, 1); k = (INK, DEEP, MID, LIT, PALE); return sum(np.interp(v, s, np.eye(5)[i])*k[i] for i in range(5))

E = PW+4
TOP = spl([(292, 74), (350, 60), (440, 70), (545, 54), (640, 66), (735, 48), (850, 58), (960, 40), (1090, 52), (E, 38)])
BOT = spl([(300, 212), (330, 246), (372, 232), (440, 214), (530, 238), (610, 262), (690, 246), (790, 270), (880, 296), (980, 276), (1100, 290), (E, 300)])
tx = lambda x: np.interp(x, TOP[:, 0], TOP[:, 1]); bx = lambda x: np.interp(x, BOT[:, 0], BOT[:, 1])
sleeve = np.vstack([TOP, BOT[::-1], spl([(300, 212), (280, 160), (279, 110), (292, 74)])])
# faldy ciagna sie ukosem: od gory-lewej ku dolowi-prawej, z workami przy lokciu
FOLDS = [[(352, 74), (420, 118), (520, 152), (650, 176)], [(330, 150), (400, 178), (500, 196), (600, 236)], [(470, 74), (560, 112), (690, 140), (800, 150)],
         [(560, 178), (670, 206), (780, 218), (890, 268)], [(650, 74), (740, 116), (860, 142), (1000, 152)], [(790, 176), (900, 200), (1040, 214), (1180, 262)],
         [(860, 66), (960, 104), (1090, 132), (E, 142)], [(980, 172), (1090, 188), (1200, 196), (E, 214)], [(330, 104), (380, 146), (440, 164), (500, 168)],
         [(1070, 62), (1150, 90), (E, 100)], [(330, 212), (392, 206), (450, 188)]]
FOLDS = [spl(f) for f in FOLDS]
yy, xx = np.mgrid[0:H*SS, 0:PW*SS].astype(np.float32)/SS
t_, b_ = np.interp(xx[0], TOP[:, 0], TOP[:, 1]), np.interp(xx[0], BOT[:, 0], BOT[:, 1]); q = np.clip((yy-t_)/(b_-t_), 0, 1)
V = .80-.72*q**.85
for f in FOLDS:
    d, li = np.zeros((H*SS, PW*SS), np.float32), np.zeros((H*SS, PW*SS), np.float32)
    n = len(f); cv2.polylines(d, [np.int32(f*SS)], False, 1., 9*SS); cv2.polylines(li, [np.int32((f+[3, -15])*SS)], False, 1., 11*SS)
    V += -blur(d, 6)*.55+blur(li, 7)*.26
V = np.clip(V+blur(r.standard_normal(V.shape), 12)*1.6, .04, .95)
at = lambda x, y: float(V[int(np.clip(y*SS, 0, H*SS-1)), int(np.clip(x*SS, 0, PW*SS-1))])
def slope(x, y):
    """kierunek pociagniec: wzdluz najblizszych fald, przy krawedzi wzdluz krawedzi"""
    g, s = .22*.02, .02
    for f in FOLDS:
        i = int(np.argmin((f[:, 0]-x)**2+(f[:, 1]-y)**2)); i = min(max(i, 1), len(f)-2); w = np.exp(-((f[i, 0]-x)**2+(f[i, 1]-y)**2)/900.); d = f[i+1]-f[i-1]; g += w*d[1]/max(d[0], 1); s += w
    return g/s
def flow(x, y, L):
    p = [(x, y)]
    for _ in range(6): m = slope(x, y); k = L/6/np.hypot(1, m); x, y = x+k, y+k*m; p.append((x, y))
    return p

def paint_sleeve():
    M = blur(poly(sleeve), .8); canvas[..., :3] = DEEP*.75*M[..., None]; canvas[..., 3] = M
    for wid, L, n, op in ((30, 150, 330, .9), (17, 105, 700, .85), (8, 70, 620, .75)):
        for _ in range(n):
            x = r.uniform(286, PW-10); y = r.uniform(tx(x)+wid*.32, bx(x)-wid*.32); p = [a for a in flow(x-L*.4, y-slope(x, y)*L*.4, L*r.uniform(.6, 1.3)) if a[0] > 283]
            p = [(a, np.clip(b, tx(a)+wid*.28, bx(a)-wid*.22)) for a, b in p]
            if len(p) > 2: stroke(p, wid*r.uniform(.7, 1.2), ramp(at(x, y)*r.uniform(.82, 1.12)), op, .45)
    for f in FOLDS:  # cien w faldzie jednym pociagnieciem
        stroke(f+r.normal(0, 1.5, 2), r.uniform(7, 12), INK, .85, .55, (.1, .6)); stroke(f[4:-8]+[4, -9], r.uniform(3, 6), LIT, .55, .8, (.2, .5))
    # kontur: kilka urwanych kresek, nie ciagla linia
    for K, s in ((TOP, -1), (BOT, 1)):
        i = 0
        while i < len(K)-8:
            j = min(len(K), i+int(r.uniform(26, 60))); stroke(K[i:j]+[0, s*r.uniform(-1.5, 1.)], r.uniform(4, 8), INK, .95, .3, (.1, .35)); i = j-int(r.uniform(3, 9))
    for a in range(12): x = r.uniform(300, 1150); stroke([(k, tx(k)+7+r.uniform(-1, 1)) for k in np.linspace(x, x+r.uniform(50, 130), 7)], r.uniform(2.5, 5), PALE, .6, .8)
    for x in (322, 336, 352, 604, 622, 884, 902): stroke([(x, bx(x)-5), (x+r.uniform(-3, 5), bx(x)+r.uniform(3, 8)), (x+r.uniform(-5, 7), bx(x)+r.uniform(10, 19))], r.uniform(3, 6), INK, .9, .5, (.1, .8))

def paint_cuff():
    hole = spl([(296, 78), (281, 110), (281, 160), (302, 212), (316, 188), (319, 130), (311, 88), (296, 78)]); M = blur(poly(hole), .8)[..., None]
    canvas[..., :3] = canvas[..., :3]*(1-M)+INK*M; canvas[..., 3] = np.maximum(canvas[..., 3], M[..., 0])
    lip = spl([(299, 74), (316, 92), (325, 138), (322, 188), (306, 218)]); stroke(lip, 13, MID, .95, .3, (.1, .25)); stroke(lip[:60]+[2, 0], 6, LIT, .7, .7)
    stroke(lip[8:]+[7, 2], 5, RED, .9, .75, (.1, .4)); stroke(spl([(296, 74), (281, 108), (280, 160), (301, 214)]), 6, INK, .95, .3)
    stroke(lip+[13, 1], 4, INK, .8, .7)

HAND = spl([(64, 88), (80, 80), (112, 81), (146, 82), (166, 72), (190, 66), (222, 74), (258, 84), (306, 92), (312, 140), (266, 138), (236, 156), (212, 172), (186, 170), (166, 164), (146, 156),
            (138, 142), (124, 134), (126, 116), (142, 106), (112, 102), (80, 99), (64, 92)])
def paint_hand():
    g = HAND+np.stack([low(len(HAND), 40), low(len(HAND), 40)], 1)*.9; M = blur(poly(g), .8); k = M[..., None]
    canvas[..., :3] = canvas[..., :3]*(1-k)+INK*1.1*k; canvas[..., 3] = canvas[..., 3]*(1-M)+M
    # luzna plama: pociagniecia wychodza poza ksztalt
    for p, w in (([(296, 112), (240, 104), (190, 92), (150, 92)], 30), ([(290, 126), (230, 130), (176, 134)], 30), ([(206, 110), (170, 126), (150, 148)], 22), ([(220, 130), (200, 150), (190, 168)], 20),
                 ([(174, 92), (130, 92), (92, 91), (65, 89)], 16), ([(170, 118), (146, 118), (128, 124)], 17)): stroke(spl(p), w, INK*1.2, .95, .35, (.1, .25), .2)
    c1, c2 = C(76, 66, 90), C(118, 106, 130)  # swiatlo: kilka suchych musniec, bez rysowania palcow
    for p, w, c, o in (([(70, 85), (100, 85), (140, 86), (160, 80)], 5, c2, .8), ([(160, 79), (186, 72), (220, 80), (262, 92)], 9, c1, .9), ([(170, 75), (190, 70), (214, 76)], 5, c2, .85),
                       ([(184, 86), (220, 96), (276, 104)], 14, c1*.8, .6), ([(134, 124), (150, 114), (176, 118), (196, 136)], 11, c1*.75, .55)): stroke(spl(p), w, c, o, .8, (.15, .5), .2)

paint_sleeve(); paint_cuff(); paint_hand()

def finish(im):
    """cienki wloskowaty jasniejszy brzeg pod spodem: czarna dlon czytelna i na czarnym"""
    a = im[..., 3]; y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)/SS; n = blur(np.random.default_rng(5).standard_normal(a.shape), 3); n /= n.std()
    g = np.clip(blur(np.clip(a*1.2, 0, 1), 2.6)*2.6, 0, 1)*np.clip(.86+.26*n, .3, 1)*np.clip((330-x)/40, 0, 1); k = (g*(1-a))[..., None]
    im = im.copy(); im[..., :3] += C(138, 122, 148)*k; im[..., 3] += k[..., 0]; return im
def save(names, im):
    a = im[..., 3:]; o = np.dstack([np.where(a > .003, im[..., :3]/np.maximum(a, 1e-4), .05)[..., ::-1], a]); o = (np.clip(o, 0, 1)*255+.5).astype(np.uint8)
    for n in names: cv2.imwrite(OUT+'tut_point_a_'+n+'.png', o, [cv2.IMWRITE_PNG_COMPRESSION, 9])
def down(im, w): return cv2.resize(im[:, :w*SS], (w, H), interpolation=cv2.INTER_AREA)

full = finish(canvas); save(('hand', 'hand_bare'), down(full, W)); fr = []
for i, (px, py) in enumerate(TIPS):
    dx, dy = px-TIPS[0][0], py-TIPS[0][1]; f = np.clip((430-xx)/170, 0, 1); f = f*f*(3-2*f)
    im = cv2.remap(full, (xx-dx*f)*SS, (yy-dy*f)*SS, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    if i in (4, 5):  # stukniecie: trzy krotkie musniecia koscia
        keep = canvas; canvas = np.zeros_like(keep); r = np.random.default_rng(3)
        for an in (-2.45, np.pi, 2.45):
            v = np.array([np.cos(an), np.sin(an)]); s = 13+5*(i-4); e = 27+8*(i-4); stroke([(px, py)+v*s, (px, py)+v*(s+e)/2, (px, py)+v*e], 7-2*(i-4), C(243, 216, 216), .95-.35*(i-4), .5)
        im = im+canvas*(1-im[..., 3:]); canvas = keep
    fr.append(down(im, 440))
save(('tap', 'tap_bare'), np.hstack(fr))
