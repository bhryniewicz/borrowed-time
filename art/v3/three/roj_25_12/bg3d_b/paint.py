#!/usr/bin/env python3
"""Warstwy światła z three.js -> obraz malowany (bg3d_b.png) i wersja pikselowa (bg3d_b_pix.png).
python3 paint.py <katalog raw> <katalog wyników>   – kolory świateł, mgła i pędzel są tu, bez ponownego renderu."""
import sys, os, numpy as np, cv2
from numba import njit
from PIL import Image
RAW, OUT = sys.argv[1], sys.argv[2]; W, H = 1548, 1080
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5))
L = lambda n: np.fromfile(f'{RAW}/{n}.f32', np.float32).reshape(H, W, 3)[::-1].copy()
c = lambda *v: np.array(v, np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); rs = np.random.default_rng(25)
def noise(sx, sy, seed=0):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(4):
        g = r.random((max(3, int(H / sy * 2**k)) + 3, max(3, int(W / sx * 2**k)) + 3)).astype(np.float32)
        o += a * cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC); t += a; a *= .5
    return o / t
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
blob = lambda x, y, rx, ry: np.exp(-(((xx - x) / rx)**2 + ((yy - y) / ry)**2))

# --- 1. światło (liniowo) ---
LIGHT = dict(amb=(c(.52, .47, .80), .19), green=(c(.30, .80, .27), .30), warm=(c(1, .46, .17), .13),
             red=(c(1, .07, .09), .30), cold=(c(.42, .42, .95), .20))
img = sum(L(k) * col * p for k, (col, p) in LIGHT.items())
em = L('emit'); lum = em.mean(2, keepdims=True); win = blob(1108, 110, 110, 130)[..., None]
em = em * (1 - win) + em * win * .30          # witraż świeci słabo, nie odciąga oka
lamp = em * (blob(612, 150, 60, 60) + blob(984, 150, 60, 60))[..., None]; em = em + lamp * 1.6 * c(1, .85, .6)
img += em * .8
for s_ in (9, 30): img += cv2.GaussianBlur(lamp, (0, 0), s_) * c(1.15, .56, .22) * (s_ / 9)**1.1
for s, k in ((14, .10), (50, .10)): img += cv2.GaussianBlur(em, (0, 0), s) * k     # poświata
shaft = ss(156, 164, xx) * ss(272, 264, xx) * ss(60, 80, yy) * ss(326, 316, yy) * (1 - .55 * ss(215, 330, yy)); img *= (1 - .80 * shaft)[..., None]   # głębia szybu
# --- 2. ton: ciemno, cień wpada w fiolet, światła zduszone ---
y0 = img.max(2, keepdims=True); img = img / (1 + .9 * y0) * .75 + img / (1 + .9 * img) * .25; g = np.clip(img, 0, 1)**(1 / 2.2)
floor = ss(335, 440, yy)[..., None]
calm = cv2.GaussianBlur(g, (0, 0), 7); g = g * (1 - .25 * floor) + calm * .25 * floor   # spokojniejsze pole gry
g = c(.068, .062, .092) + g * c(.80, .78, .86) * (1 - .10 * floor)
# --- 3. kontur z normalnych (tusz) ---
n = cv2.GaussianBlur(L('normal'), (0, 0), .8); e = np.sqrt(sum(cv2.Sobel(n[..., i], cv2.CV_32F, 1, 0)**2 + cv2.Sobel(n[..., i], cv2.CV_32F, 0, 1)**2 for i in range(3)))
ink = cv2.GaussianBlur(np.clip(e * .8 - .15, 0, 1), (0, 0), .9)[..., None] * (1 - .55 * floor)
g = g * (1 - .55 * ink) + c(.055, .048, .075) * .55 * ink
# --- 4. krzywizna ręki: miękkie wygięcie linii ---
dx = (noise(150, 150, 1) - .5) * 12 + (noise(34, 34, 2) - .5) * 3.5; dy = (noise(150, 150, 3) - .5) * 11 + (noise(34, 34, 4) - .5) * 4.5
g = cv2.remap(g, xx + dx, yy + dy, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
for x_ in (612, 984): g += (blob(x_, 146, 5.5, 11)[..., None] * c(.62, .46, .26))      # płomień lampy
# --- 5. mgła i winieta ---
f = ss(.30, .85, noise(620, 170, 7)) * 1.15; edge = np.clip(blob(0, 1000, 480, 260) + blob(1548, 700, 260, 330) + blob(20, 640, 260, 170) + blob(1250, 1090, 520, 120) + .45 * blob(720, 385, 700, 45), 0, 1)
fog = (f * edge * .62)[..., None]; g = g * (1 - fog) + c(.185, .168, .245) * fog
gf = (blob(200, 372, 270, 60) * .5 * (.5 + noise(200, 70, 9)))[..., None]; g += gf * c(.05, .12, .045)
g += (blob(1330, 385, 260, 60) * (.5 + noise(200, 70, 5)))[..., None] * c(.07, .008, .02)
g = np.where(g > 0, g + (g - .17) * .22 * (1 - .6 * floor), g)
v = 1 - .42 * ss(.55, 1.15, np.hypot((xx - 760) / 930, (yy - 560) / 640)); top = 1 - .15 * ss(110, -10, yy)
g = np.clip(g * (v * top)[..., None], .03, 1)

# --- 6. pędzel: pociągnięcia od szerokich do cienkich, wzdłuż form ---
@njit(cache=True)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed, op):
    np.random.seed(seed); h, w, _ = cv.shape; th, tw = tex.shape
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i]); a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .10; hue = jit[i, 4] * .012
        r0, r1, r2 = ref[y, x, 0] * k + hue, ref[y, x, 1] * k, ref[y, x, 2] * k - hue
        cu = jit[i, 5] * .25 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]   # włosie
                m = min(1., du * 3.2) * min(1., dv * b * .8) ; m = m * op * min(1., max(0., t * 1.9 + du * .9 - .55))
                s = 1 + (t - .5) * .10
                cv[q, p, 0] += (r0 * s - cv[q, p, 0]) * m; cv[q, p, 1] += (r1 * s - cv[q, p, 1]) * m; cv[q, p, 2] += (r2 * s - cv[q, p, 2]) * m
def paint(src, layers):
    gr = cv2.GaussianBlur(src.mean(2), (0, 0), 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
    J = [cv2.GaussianBlur(q, (0, 0), 7) for q in (gx * gx, gy * gy, gx * gy)]; coh = np.hypot(J[0] - J[1], 2 * J[2])
    base = (noise(260, 200, 12) - .5) * 1.6 * floor[..., 0]; bw = 2.5e-4       # tam, gdzie płasko – lekko poziome mazy
    ang = .5 * np.arctan2(2 * J[2] * -1 + bw * np.sin(2 * base) * -1 * -1, (J[1] - J[0]) + bw * np.cos(2 * base)).astype(np.float32)
    tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7); tex = np.clip((tex - tex.mean()) / tex.std() * .22 + .5, 0, 1)
    cvs = cv2.GaussianBlur(src, (0, 0), 16).copy()
    for i, (wd, ln, step, thr, op) in enumerate(layers):
        ref = cv2.GaussianBlur(src, (0, 0), wd * .38); err = cv2.GaussianBlur(np.abs(cvs - ref).sum(2) / (ref.mean(2) * 2.2 + .15), (0, 0), wd * .4)
        a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step)); px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        keep = err[py.astype(int), px.astype(int)] > thr; px, py = px[keep], py[keep]; o = rs.permutation(len(px)); jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .45
        strokes(cvs, ref.astype(np.float32), ang, px[o], py[o], float(ln), float(wd), jit, tex, i, op); print('pędzel', wd, len(px))
    return cvs
p = paint(g.astype(np.float32), [(20, 62, 13, 0, .9), (10, 34, 7, .018, .9), (5.5, 20, 4, .028, .9), (3, 11, 2.4, .040, .9), (1.7, 7, 1.6, .060, .9)])
mixk = .16 + .24 * (1 - floor); p = p * (1 - mixk) + g * mixk
# impast: włosie łapie światło z lewej-góry; miękka posteryzacja
r = p.mean(2); rel = r - cv2.GaussianBlur(r, (0, 0), 1.6); p += (np.roll(rel, (1, 1), (0, 1)) * -.35 + rel * .35)[..., None]
lv = 26.; q = p.mean(2, keepdims=True); st = (np.floor(q * lv) + ss(.3, .7, q * lv % 1)) / lv; p = p * (1 + .55 * (st / np.maximum(q, .02) - 1))
p = np.clip(p, 0, 1); full = (p * 255 + rs.uniform(-.5, .5, p.shape)).round().clip(0, 255).astype(np.uint8)
Image.fromarray(full).save(f'{OUT}/bg3d_b.png', optimize=True)

# --- 7. wersja pikselowa: piksel 6 px, paleta wyciągnięta z dzisiejszego tła ---
P = 6; old = np.array(Image.open(f'{ROOT}/assets/sprites/v3/cellar/cellar_floor_v4.png').convert('RGB'))
def lab(a): return cv2.cvtColor(np.asarray(a, np.float32).reshape(-1, 1, 3), cv2.COLOR_RGB2LAB).reshape(-1, 3)
small = cv2.resize(cv2.bilateralFilter((g * .75 + p * .25).astype(np.float32), 9, .06, 5), (W // P, H // P), interpolation=cv2.INTER_AREA)
blur = cv2.GaussianBlur(small, (0, 0), 1.2); small = np.clip(small + (small - blur) * .7 * (1 - .8 * cv2.resize(floor[..., 0], (W // P, H // P))[..., None]), 0, 1)
cv2.setRNGSeed(1); crit = (3, 40, .1); a = lab(old[::5, ::5] / 255.); b = lab(small)
_, _, ka = cv2.kmeans(a, 30, None, crit, 3, cv2.KMEANS_PP_CENTERS); w = 1 + np.abs(b[:, 1:]).max(1); hot = b[rs.choice(len(b), 9000, p=w / w.sum())]
_, _, kb = cv2.kmeans(hot.astype(np.float32), 22, None, crit, 3, cv2.KMEANS_PP_CENTERS); pal = np.vstack([ka, kb]).astype(np.float32)
d = np.sqrt(((b[:, None] - pal[None])**2).sum(2)); idx = d.argmin(1)
pix = cv2.cvtColor(pal[idx].reshape(H // P, W // P, 3), cv2.COLOR_LAB2RGB); pix = pix * .62 + small * .38   # tony płynne jak w dzisiejszym tle
big = np.kron((pix * 255).round().clip(0, 255).astype(np.uint8), np.ones((P, P, 1), np.uint8))
# jak w oryginale: mgła zostaje miękka na wierzchu pikseli
s = cv2.GaussianBlur(fog[..., 0], (0, 0), 10)[..., None] * .55; big = big * (1 - s) + cv2.GaussianBlur(p, (0, 0), 12) * 255 * s
Image.fromarray(big.round().clip(0, 255).astype(np.uint8)).save(f'{OUT}/bg3d_b_pix.png', optimize=True)
for nme, a in (('dzis', old), ('malowana', full), ('pix', big)): print(nme, 'pole gry średnia/odch.', [(round(float(a[y - 60:y + 60, 100:1400].mean()), 1), round(float(a[y - 60:y + 60, 100:1400].mean(2).std()), 1)) for y in (480, 650, 820)], 'ściana', round(float(a[:330, :1400].mean()), 1), np.percentile(a[:330, :1400].mean(2), [50, 95, 99]).round())
