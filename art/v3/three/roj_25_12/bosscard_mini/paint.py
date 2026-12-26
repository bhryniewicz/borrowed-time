#!/usr/bin/env python3
"""python3 paint.py <raw> <katalog wyników> – warstwy światła z three.js -> malowana plansza bosscard_mini.png i jej warstwy.
Kolory świateł, żar, dym i pędzel są tu: zmiana nastroju bez ponownego renderu."""
import sys, os, numpy as np, cv2
from numba import njit
from PIL import Image
RAW, OUT = sys.argv[1], sys.argv[2]; W, H = 1920, 1080
L = lambda n: np.fromfile(f'{RAW}/{n}.f32', np.float32).reshape(H, W, 3)[::-1].copy()
c = lambda *v: np.array(v, np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s).reshape(a.shape)
def noise(sx, sy, seed=0, wrap=False, oct=4):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(oct):
        nx, ny = max(3, round(W / sx * 2**k)), max(3, int(H / sy * 2**k)) + 3; g = r.random((ny, nx)).astype(np.float32); m = 3
        if wrap: g = np.concatenate([g[:, -m:], g, g[:, :m]], 1); s = round(W / nx * (nx + 2 * m)); q = cv2.resize(g, (s, H), interpolation=cv2.INTER_CUBIC); d = (s - W) // 2; q = q[:, d:d + W]
        else: q = cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC)
        o += a * q; t += a; a *= .5
    return o / t
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
blob = lambda x, y, rx, ry: np.exp(-(((xx - x) / rx)**2 + ((yy - y) / ry)**2))[..., None]
lerp = lambda a, b, t: a * (1 - t) + b * t
def tone(i, k=1.0):    # miękka kompresja, cień wpada w granat/fiolet
    i = i * k; y0 = i.max(2, keepdims=True); i = i / (1 + .8 * y0) * .7 + i / (1 + .8 * i) * .3; g = np.clip(i, 0, 1)**(1 / 2.2); return c(.052, .047, .075) + g * c(.93, .90, .95)
def ink(g, n, s=.75, w=1.0):
    n = blur(n, w * .8); e = np.sqrt(sum(cv2.Sobel(n[..., i], cv2.CV_32F, 1, 0)**2 + cv2.Sobel(n[..., i], cv2.CV_32F, 0, 1)**2 for i in range(3))); k = (blur(np.clip(e * .8 - .16, 0, 1), w) * (.55 + .7 * noise(90, 90, 77)))[..., None]; k = np.clip(k, 0, 1) * s
    return lerp(g, c(.045, .036, .06), k)
def bend(a, k, seed):  # krzywizna ręki
    dx = (noise(150, 150, seed) - .5) * 12 * k + (noise(34, 34, seed + 1) - .5) * 4.5 * k; dy = (noise(150, 150, seed + 2) - .5) * 11 * k + (noise(34, 34, seed + 3) - .5) * 4.5 * k
    return cv2.remap(a.astype(np.float32), xx + dx, yy + dy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)

@njit(cache=True)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed, op):
    np.random.seed(seed); h, w, _ = cv.shape; th, tw = tex.shape
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i]); a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .16; hue = jit[i, 4] * .02
        r0, r1, r2 = ref[y, x, 0] * k + hue, ref[y, x, 1] * k, ref[y, x, 2] * k - hue
        cu = jit[i, 5] * .25 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8); m = m * op * min(1., max(0., t * 1.9 + du * .9 - .55)); s = 1 + (t - .5) * .14
                cv[q, p, 0] += (r0 * s - cv[q, p, 0]) * m; cv[q, p, 1] += (r1 * s - cv[q, p, 1]) * m; cv[q, p, 2] += (r2 * s - cv[q, p, 2]) * m
def paint(src, seed, keep_src, layers=((22, 66, 14, 0, .9), (11, 38, 7, .02, .9), (6, 22, 4.2, .032, .9), (3.2, 12, 2.5, .044, .9), (1.8, 7, 1.7, .055, .9)), where=None, fine=None):
    src = src.astype(np.float32)
    if os.environ.get('SZKIC'): return src.copy()      # szybki podgląd bez pędzla
    rs = np.random.default_rng(seed); gr = blur(src.mean(2), 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
    J = [blur(q, 7) for q in (gx * gx, gy * gy, gx * gy)]; base = (noise(260, 200, seed + 12) - .5) * 2.4; bw = 2.0e-4
    ang = .5 * np.arctan2(-2 * J[2] + bw * np.sin(2 * base), (J[1] - J[0]) + bw * np.cos(2 * base)).astype(np.float32)
    tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7); tex = np.clip((tex - tex.mean()) / tex.std() * .22 + .5, 0, 1)
    cvs = blur(src, 16).copy()
    for i, (wd, ln, step, thr, op) in enumerate(layers):
        ref = blur(src, wd * .38); err = blur(np.abs(cvs - ref).sum(2) / (ref.mean(2) * 2.2 + .15), wd * .4)
        a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step)); px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        k = err[py.astype(int), px.astype(int)] > thr
        if where is not None: k &= where[py.astype(int), px.astype(int)] > .02
        px, py = px[k], py[k]; o = rs.permutation(len(px)); jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .45
        strokes(cvs, ref, ang, px[o], py[o], float(ln), float(wd), jit, tex, i, op)
    p = lerp(cvs, src, keep_src if fine is None else keep_src + (.62 - keep_src) * fine); r = p.mean(2); rel = r - blur(r, 1.6); p += (np.roll(rel, (1, 1), (0, 1)) * -.4 + rel * .4)[..., None]   # impast
    lv = 22.; q = p.mean(2, keepdims=True); st = (np.floor(q * lv) + ss(.3, .7, q * lv % 1)) / lv; return np.clip(p * (1 + .6 * (st / np.maximum(q, .02) - 1)), 0, 1)
def spread(rgb, a, r=26):  # kolor poza obrysem, żeby pędzel nie wciągał czerni
    acc = rgb * a; w = a.copy(); o = np.where(a > .5, rgb, 0); done = (a > .5).astype(np.float32)
    for s in (2, 6, r): f = blur(rgb * a, s) / np.maximum(blur(a[..., 0], s)[..., None], 1e-4); ok = (blur(a[..., 0], s)[..., None] > .02) & (done < .5); o = np.where(ok, f, o); done = np.maximum(done, ok)
    return o * done + (1 - done) * c(.05, .045, .07)

RED, HOT, GRN, VIO = c(1, .075, .085), c(1, .30, .13), c(.27, 1, .33), c(.42, .38, .74)
WX, WY = 1015, 330      # środek żaru w oknie
# ---------- 1. TŁO ----------
em = L('room_emit'); win = ((np.abs(em - em.mean(2, keepdims=True)).max(2) < .02) & (em.mean(2) > .02))[..., None].astype(np.float32) * em.mean(2, keepdims=True)
other = em * (win < .02); sm = noise(420, 260, 31)[..., None]; heat = np.exp(-(((xx - WX) / 330)**2 + ((yy - WY) / 420)**2))[..., None]
fire = lerp(RED * .10, RED * .85, heat) + HOT * c(1, 1.15, .9) * heat**2 * 1.5; fire = fire * (.30 + 1.25 * ss(.28, .72, sm)) * lerp(1, .40, ss(520, 800, yy)[..., None])
grn = other * (other[..., 1:2] > other[..., :1] * 1.05); lamp = other - grn
room = L('room_amb') * VIO * .115 + L('room_red') * RED * .24 + L('room_green') * GRN * .24 + L('room_warm') * c(1, .48, .18) * 1.1
fl = ss(700, 860, yy)[..., None]; room = room * (1 - .25 * fl)
room = room * c(.86, .9, 1) * (1 - .62 * ss(.40, 1.05, np.hypot((xx - 1000) / 1100, (yy - 560) / 700))[..., None]) + win * fire * 1.25 + grn * c(.34, .95, .42) * .46 + lamp * c(1.2, .8, .45)
room += blur(win * fire, 22) * RED * .16 + blur(win * fire, 110) * RED * .12 + blur(grn, 30) * GRN * .30 + blur(lamp, 14) * c(1.2, .5, .2) * 3 + blur(lamp, 60) * c(1.2, .45, .18) * 5
ray = win * fire; ray = ray.astype(np.float32)      # snopy światła z okna
for i in range(6): sc = 1 + .016 * 2**i; M = np.array([[sc, 0, WX * (1 - sc)], [0, sc, (WY - 60) * (1 - sc)]], np.float32); ray = (ray + cv2.warpAffine(ray, M, (W, H))) / 2
room += ray * RED * .12
g = tone(room, 1.35); hh = np.clip(heat**1.3 * (.35 + 1.15 * ss(.26, .70, sm)) * lerp(1, .5, ss(520, 800, yy)[..., None]) + .10, 0, 1)
fd = lerp(lerp(c(.17, .025, .05), c(.74, .10, .085), ss(.05, .62, hh)), c(.98, .50, .24), ss(.62, 1.0, hh)); g = lerp(g, fd, np.clip(win * 1.0, 0, 1)); g = ink(g, L('room_normal'), .72); g = bend(g, 1, 1)
hz = (np.exp(-((yy - 790) / 95)**2) * (.35 + .9 * noise(380, 90, 9)) * np.exp(-((xx - 1010) / 620)**2))[..., None]; g = lerp(g, c(.34, .075, .10), np.clip(hz * .55, 0, .8))      # dym w głębi
up = (ss(.42, .8, noise(520, 200, 14)) * np.exp(-((xx - WX) / 560)**2) * ss(640, 120, yy))[..., None]; g = lerp(g, c(.50, .13, .13), up * .20)
bm = L('boss_mask'); ba = bm[..., :1]
for x, y, rx, ry in ((1005, 912, 120, 24), (1300, 912, 110, 22), (1150, 915, 330, 34)): g *= 1 - .55 * blob(x, y, rx, ry)        # cień pod stopami
halo = blur(ba[..., 0], 34)[..., None]; g = g + c(.10, .012, .012) * halo * (1 - ba)     # oddzielenie od tła
g = g + (g - .22) * .16; TMP = f'{RAW}/tlo.npy'
if os.environ.get('TLO') == 'stare' and os.path.exists(TMP): bg = np.load(TMP)
else: bg = paint(np.clip(g, .02, 1), 25, .22); np.save(TMP, bg)
# ---------- 2. BOSS ----------
wing = np.clip(bm[..., 1:2], 0, 1); cl = np.clip(bm[..., 2:3], 0, 1); n = L('boss_normal')
key, rim, gr, am, be = (L('boss_' + k) for k in ('key', 'red', 'green', 'amb', 'emit'))
N = n * 2 - 1; nx, ny, nz = N[..., :1], N[..., 1:2], np.clip(N[..., 2:3], 0, 1); mass = blur(ba, 5)
sil = np.maximum(ss(.99, .72, blur(ba * (1 - wing), 13)) * (1 - wing), ss(.99, .72, blur(ba, 13)) * .6); fk = (.05 + .90 * np.exp(-(((xx - 1010) / 260)**2 + ((yy - 330) / 250)**2)) + .75 * np.exp(-(((xx - 1215) / 95)**2 + ((yy - 300) / 100)**2)))[..., None]      # klucz tylko na bark i twarz, reszta tonie
b = am * VIO * .055 + key * c(.92, .66, .62) * .36 * np.clip(fk, 0, 1.05) + rim * c(1, .13, .08) * 1.6 + gr * GRN * .10 * ss(1150, 1400, xx)[..., None]
f1 = (1 - nz)**1.15 * ba * sil * (1 - cl)     # kontra: tylko przy sylwetce
rr = np.clip(f1 * ss(-.45, .55, -nx * .7 + ny * .8) * lerp(1.25, .55, ss(480, 900, yy)[..., None]), 0, 1); rg = np.clip(f1 * ss(.0, .8, nx) * ss(330, 560, yy)[..., None] * ss(1080, 1300, xx)[..., None] * 1.2, 0, 1); rr = rr * (1 - rg)
b = b * (1 - .45 * wing) + wing * ba * c(.40, .015, .025) * (.25 + 1.0 * noise(50, 170, 41))[..., None] * ss(760, 200, yy)[..., None] + cl * (key + .3 * am) * c(.30, .008, .012) * .8
lum = key.mean(2) + am.mean(2); cav = np.clip((blur(lum, 9) - lum) / (blur(lum, 9) + .08), -.5, 1)[..., None]; b *= np.clip(1 - .85 * cav, .22, 1.35)      # bryła rzeźbiona cieniem
bt = tone(b, 1.2); bt = np.where(ba > .01, bt, 0); bt = ink(bt, n, .8, 1.15)
lit = np.clip(fk + .25 * cl + .35 * wing, 0, 1); bt = np.clip(c(.045, .036, .06) + np.clip(bt - .13, 0, 1)**1.12 * 1.42 * lerp(.74, 1.12, lit) * lerp(c(.94, .90, 1.0), c(1.08, .98, .93), lit), 0, 1); bt = lerp(bt.mean(2, keepdims=True), bt, .86)     # głębokie cienie, ciepłe światło
bt = lerp(bt, bt * c(.66, .42, .60), wing); bt = lerp(bt, c(1, .27, .13), rr * .88); bt = lerp(bt, c(.36, .88, .42), rg * .6)
eye = np.clip(be.max(2, keepdims=True), 0, 1); bt = bt * (1 - eye) + eye * c(1, .62, .30); bt += (blur(eye, 5) * .9 * c(1, .12, .05) + blur(eye, 22) * 2.2 * c(.8, .05, .03)) * ba
k = [bend(a, .7, 61) for a in (spread(bt, ba), ba)]; ba2 = k[1] if k[1].ndim == 2 else k[1][..., 0]
face = (.95 * np.exp(-(((xx - 1215) / 120)**2 + ((yy - 285) / 130)**2)))[..., None]; bp = paint(np.clip(k[0], .02, 1), 7, .24, fine=face, where=blur(ba2, 6))
edge = noise(9, 9, 88, oct=2); ba3 = np.clip((blur(ba2, .9) - .5 + (edge - .5) * .35) * 2.2 + .5, 0, 1)[..., None]
# ---------- 3. PIERWSZY PLAN ----------
fa = L('front_mask')[..., :1]; fe = L('front_emit'); f = L('front_amb') * VIO * .045 + L('front_red') * RED * .20 + L('front_green') * GRN * .16; f = f + np.clip(fe, 0, 1) * c(.55, 1, .6) * .9 + blur(np.clip(fe, 0, 1), 16) * GRN * .22
ft = ink(tone(f, 1.2), L('front_normal'), .8, 1.3); ft = c(.03, .027, .045) + (ft - c(.052, .047, .075)) * .95
k = [bend(a, 1.0, 71) for a in (spread(ft, fa), fa)]; fa2 = k[1] if k[1].ndim == 2 else k[1][..., 0]; fp = paint(np.clip(k[0], .015, 1), 9, .2, where=blur(fa2, 6)); fa3 = np.clip((blur(fa2, 1.0) - .5 + (edge - .5) * .3) * 2 + .5, 0, 1)[..., None]
# winieta i ciemny dół pod napis siedzą w warstwie pierwszego planu (półprzezroczyste)
v = np.clip(.80 * ss(.62, 1.12, np.hypot((xx - 1060) / 1080, (yy - 480) / 760)) + .70 * ss(880, 1050, yy) + .45 * blob(420, 950, 520, 130)[..., 0], 0, .93)[..., None]; vc = c(.040, .034, .056)
oa = fa3 + v * (1 - fa3) * (1 - 0); fc = (fp * (1 - .35 * v) * fa3 + vc * v * (1 - fa3)) / np.maximum(oa, 1e-4)
gl = (blur(np.clip(fe, 0, 1), 60).mean(2, keepdims=True)) * 3.2; ga = np.clip(gl * .5, 0, .35) * (1 - fa3); fc = (fc * oa + c(.16, .55, .22) * ga) / np.maximum(oa + ga * (1 - oa), 1e-4); oa = oa + ga * (1 - oa); fc = np.clip(fc, 0, 1)
# ---------- 4. DYM (bezszwowy w poziomie: można przesuwać w pętli) ----------
w1, w2 = noise(640, 150, 51, True, 5), noise(384, 120, 52, True, 5); wsp = ss(.42, .74, w1 * .6 + w2 * .4 + .06 * np.sin((yy * .02))); low = np.exp(-((yy - 885) / 110)**2) + .30 * np.exp(-((yy - 700) / 170)**2)
da = np.clip(wsp * low * 1.15, 0, .78)[..., None]; t = (.5 + .5 * np.cos((xx - 1010) / W * 2 * np.pi))[..., None]; dc = lerp(c(.24, .40, .30), c(.60, .22, .23), t) * (.8 + .5 * w2[..., None])
# ---------- składanie ----------
def save(n, rgb, a=None):
    q = (np.clip(rgb, 0, 1) * 255).round().astype(np.uint8)
    if a is not None: A = (np.clip(a, 0, 1) * 255).round().astype(np.uint8); q = np.where(A > 0, q, 0); q = np.dstack([q, A])
    Image.fromarray(q).save(f'{OUT}/bosscard_mini{n}.png', optimize=True)
full = bg
for rgb, a in ((bp, ba3), (dc, da), (fc, oa)): full = lerp(full, rgb, a)
save('', full); save('_tlo', bg); save('_boss', bp, ba3); save('_dym', dc.astype(np.float32), da); save('_przod', fc, oa)
