#!/usr/bin/env python3
"""Podmalówka (scene.npz) -> malowana plansza. python3 paint.py <katalog roboczy> <katalog wyniku> [nastrój,...] [draft]
Pędzel jak w planszy bossa (bosscard_main/paint.py): pociągnięcia wzdłuż form, tusz z krawędzi, spoiny kamienia."""
import sys
import cv2, numpy as np
from numba import njit
from PIL import Image
RAW, OUT = sys.argv[1], sys.argv[2]; DRAFT = 'draft' in sys.argv
MOODS = (sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] != 'draft' else 'zielony').split(',')
C = np.load(f'{RAW}/scene.npz')['c']; H, W = C.shape[:2]; S = W / 1920
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) / S
c = lambda *v: np.array(v, np.float32)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
gb = lambda a, s: cv2.GaussianBlur(a, (0, 0), max(.3, s * S))
blob = lambda x, y, rx, ry: np.exp(-(((xx - x) / rx) ** 2 + ((yy - y) / ry) ** 2))
def noise(sx, sy, seed=0, oct=4):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(oct):
        nx, ny = max(2, round(1920 / sx * 2 ** k)), max(2, round(1080 / sy * 2 ** k)); g = r.random((ny + 3, nx + 3)).astype(np.float32)
        o += a * cv2.remap(g, xx / 1920 * nx + .5, yy / 1080 * ny + .5, cv2.INTER_CUBIC); t += a; a *= .5
    return o / t
lit, amb, dep, nrm, mat, X, Y, Z, ao, bounce = C[..., 0], C[..., 1], C[..., 2], C[..., 3:6], C[..., 6], C[..., 7], C[..., 8], C[..., 9], C[..., 10], C[..., 12]
vol = gb(cv2.resize(C[::4, ::4, 11], (W, H), interpolation=cv2.INTER_CUBIC), 5)
dep = np.minimum(dep, 40)

# ---------- spoiny i ton kamieni (z punktu w świecie) ----------
def hashn(a, b, s=0): q = np.sin(a * 127.1 + b * 311.7 + s * 74.7) * 43758.5453; return (q - np.floor(q)).astype(np.float32)
def bricks(u, v, bw, bh, s=0):
    r = np.floor(v / bh); o = hashn(r, r * 0, s) * bw; k = np.floor((u + o) / bw)
    fu, fv = (u + o) / bw - k, v / bh - r; e = np.minimum(np.minimum(fu, 1 - fu) * bw, np.minimum(fv, 1 - fv) * bh); return e, hashn(k, r, s + 1)
wo = (noise(60, 60, 5, 3) - .5) * dep * .012; wv = (noise(60, 60, 6, 3) - .5) * dep * .012
U, V, Q = X + wo, Y + wv, Z + wo; ax = np.abs(X); nx, ny, nz = (np.abs(nrm[..., i]) for i in range(3))
ang = np.arctan2(np.maximum(Y - 2.7, 0), 9.6 - 7.4 + ax) * 9.6
e = np.full((H, W), 9, np.float32); tone = np.full((H, W), .5, np.float32)
def put(m, r): e[m] = r[0][m]; tone[m] = r[1][m]
wall = (mat == 0); put(wall & (nz >= nx), bricks(U, V, 1.05, .52)); put(wall & (nz < nx), bricks(Q, V, .95, .52, 3))
put(wall & (Y > 3.0) & (nz < .7), bricks(Q, ang + wv, .9, .5, 5))
rb = mat == 1; put(rb, bricks(ang * 0 + .5, ang + wv, 50, .72, 7))
pl = mat == 2; put(pl & (Y < 2.3) & (Y > .7), bricks(U * 0, V, 50, .8, 8))
fl = mat == 3; put(fl & (ny > .5), bricks(U, Q, 1.4, 1.1, 9)); put(fl & (ny <= .5) & (Y < 0), bricks(Q + X * nz, V, 1.15, .5, 10))
st = mat == 4; put(st, bricks(U, np.floor((3.2 - Z) / .93), 1.9, 1, 11)); pr = mat == 5; put(pr, bricks(Q, V * 0, 1.25, 50, 12))
po = mat == 6; th = np.arctan2(Y + 3.6, ax + .55) * 2.6; put(po & (Y > -3.6) & (Y < 0), bricks(U * 0, th + wv, 50, .5, 13)); put(po & (Y <= -3.6), bricks(U * 0, V, 50, .5, 14))
t2 = np.arctan2(np.maximum(Y - 1.4, 0), ax + 2.2) * 7.6 + np.minimum(Y - 1.4, 0); put(po & (Y > .7), bricks(U * 0, t2 + wv, 50, .7, 15))
px = dep / 1150; joint = 1 - ss(.012, .012 + .028, e / np.maximum(px * 11, .6) * .6); joint *= (noise(70, 70, 8) * 1.1 + .3) * np.clip(1.35 - dep / 34, .2, 1)
joint = np.clip(joint, 0, 1); alb = .72 + .42 * (tone - .5) + .30 * (noise(130, 90, 9) - .5) + .18 * (noise(22, 16, 10, 2) - .5)
alb *= np.where(mat == 7, .45, 1); iron = mat == 7

MOOD = dict(zielony=dict(k=c(.085, .66, .22), hot=c(.42, 1.0, .46), haze=c(.026, .030, .052), amb=c(.36, .37, .66)),
            czerwony=dict(k=c(.86, .050, .060), hot=c(1.0, .24, .14), haze=c(.040, .022, .048), amb=c(.44, .33, .64)),
            fioletowy=dict(k=c(.30, .15, .86), hot=c(.66, .50, 1.0), haze=c(.030, .026, .058), amb=c(.38, .36, .66)))
def light(M):
    k, hot = M['k'], M['hot']; inside = (Z < -11.05)
    L = np.minimum(lit, .5) * np.where(inside, .4, 1.5)
    fa = (noise(420, 200, 21) - .5) * .5 + 1
    nose = st & (lit > .02)                                       # noski stopni
    img = amb[..., None] * M['amb'] * .050 + (L * 1.0)[..., None] * k + (bounce * .42 * fa)[..., None] * (k * .62 + M['amb'] * .16) + (nose * lit * 1.6)[..., None] * hot
    fr = (3.2 - Z) / .93; fr = fr - np.floor(fr); near = np.exp(-np.maximum(Z + 10, 0) * .16)      # stopnie: krawędź łapie światło, wnęka ciemna
    img *= np.where(st & (Z > -10.75), .30 + 1.3 * fr ** 3, 1)[..., None]; img += (st * (Z > -10.75) * ss(.68, .95, fr) * near * .62 * np.exp(-(X / 2.6) ** 4))[..., None] * k
    img *= alb[..., None]; img *= (1 - .72 * joint)[..., None]
    img *= (.55 + .45 * ao)[..., None]
    f = 1 - np.exp(-np.maximum(dep - 9, 0) * .035); img = img * (1 - f * .5)[..., None] + M['haze'] * (f * .5)[..., None]
    sm = noise(260, 130, 22, 5); v = np.minimum(vol, 6); vv = np.clip(v - .55, 0, 9) * (.55 + .9 * sm)
    img += (vv * .026)[..., None] * k + (np.clip(vol - 3.2, 0, 7) ** 1.35 * .062 * (.55 + .9 * sm))[..., None] * hot
    core = np.exp(-(((xx - 960) / 105) ** 2 + ((yy - 805) / 85) ** 2)) * inside; img *= np.where(inside, .42, 1)[..., None]; img += (core * (.45 + .5 * sm))[..., None] * hot * .62    # żar korytarza: jasny środek, ciemne boki
    low = ss(560, 1000, yy) * ss(.42, .75, noise(520, 120, 23, 5)) * np.exp(-((xx - 960) / 700) ** 2); img += (low * .030)[..., None] * k       # snująca się para
    # spokój pod napisami
    calm = np.exp(-(((xx - 960) / 640) ** 4 + ((yy - 330) / 215) ** 4)); img *= (1 - .60 * calm)[..., None]
    y0 = img.max(2, keepdims=True); img = img / (1 + .75 * y0)
    v = np.clip(img, 0, 1) ** (1 / 2.2); v = c(.036, .032, .052) + v * c(.95, .95, .97); v += (v - .24) * .22
    sob = lambda q: np.hypot(cv2.Sobel(q, cv2.CV_32F, 1, 0), cv2.Sobel(q, cv2.CV_32F, 0, 1)) * S
    en = np.sqrt(sum(sob(gb(nrm[..., i], .8)) ** 2 for i in range(3))); dl = sob(gb(np.log(dep), .8))
    ink = np.clip(en * .55 - .25, 0, 1) * .75 + np.clip(dl * 5 - .15, 0, 1) * .8; ink = np.clip(gb(np.clip(ink, 0, 1), 1.0) * (.45 + .9 * noise(80, 80, 24)), 0, 1) * .62
    ink *= 1 - .9 * ss(3, 7, vol); v = v * (1 - ink[..., None]) + c(.040, .034, .058) * ink[..., None]
    cl = calm[..., None] * .45; v = v * (1 - cl) + np.dstack([gb(v[..., i], 14) for i in range(3)]) * cl
    # brzegi do jednego koloru (void-deep) – poza kadrem gra daje płaskie tło
    ed = np.clip(ss(500, 960, np.abs(xx - 960)) ** 1.5 + .55 * ss(210, 0, yy) + .62 * ss(900, 1080, yy), 0, 1)
    ed = np.maximum(ed, 1 - np.minimum(ss(0, 70, xx), ss(1920, 1850, xx)))[..., None]
    return np.clip(v * (1 - ed) + EDGE * ed, 0, 1).astype(np.float32)
import json
_t = {t['name']: t['value'] for th_ in [json.load(open(__file__.rsplit('/art/', 1)[0] + '/assets/palette/tokens.json'))] for t in th_['color']['tokens']}
hexc = lambda n: np.array([int(_t[n][i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)
EDGE = hexc('void-deep')

@njit(cache=True)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed, op):
    np.random.seed(seed); h, w, ch = cv.shape; th, tw = tex.shape; r = np.zeros(3)
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i]); a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .15; hue = jit[i, 4] * .014
        r[0] = ref[y, x, 0] * k + hue; r[1] = ref[y, x, 1] * k; r[2] = ref[y, x, 2] * k - hue
        cu = jit[i, 5] * .30 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8) * op * min(1., max(0., t * 1.9 + du * .9 - .55)); s = 1 + (t - .5) * .15
                for j in range(3): cv[q, p, j] += (r[j] * s - cv[q, p, j]) * m
LAYERS = [(24, 72, 14, 0, .9), (12, 38, 7.5, .02, .9), (6.5, 21, 4.6, .034, .9), (3.3, 12, 2.7, .055, .88), (1.9, 7.5, 1.9, .09, .85)]
def paint(src, seed=11):
    rs = np.random.default_rng(seed); gr = gb(src.mean(2) - .0, 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
    J = [gb(q, 7) for q in (gx * gx, gy * gy, gx * gy)]; base = (noise(300, 240, 12) - .5) * 3.2; bw = 8e-5
    an = .5 * np.arctan2(-2 * J[2] + bw * np.sin(2 * base), (J[1] - J[0]) + bw * np.cos(2 * base)).astype(np.float32)
    tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7); tex = np.clip((tex - tex.mean()) / tex.std() * .24 + .5, 0, 1)
    cvs = gb(src, 12).copy()
    for i, (wd, ln, step, thr, op) in enumerate(LAYERS):
        wd, ln, step = max(1.2, wd * S), max(4, ln * S), max(1.2, step * S); ref = cv2.GaussianBlur(src, (0, 0), max(.3, wd * .34))
        err = cv2.GaussianBlur(np.abs(cvs - ref).sum(2) / (ref.mean(2) * 2.2 + .15), (0, 0), wd * .4)
        a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step)); px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        keep = err[py.astype(int), px.astype(int)] >= thr; px, py = px[keep], py[keep]; o = rs.permutation(len(px)); jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .5
        strokes(cvs, ref.astype(np.float32), an, px[o], py[o], float(ln), float(wd), jit, tex, seed + i, op)
    return cvs

# ---------- kreska z pieczęcią firmy (lak, znak „odwrócone U” z animacji pieczątki) ----------
SEAL = (960, 524, 38)
def seal(p):
    sx, sy, r = SEAL; Z4 = 4; n = 160; m = n * Z4; g = np.mgrid[0:m, 0:m].astype(np.float32) / Z4 - n / 2; Y0, X0 = g
    th = np.arctan2(Y0, X0); rr = np.hypot(X0, Y0); rad = r * (1 + .055 * np.sin(th * 3 + .6) + .04 * np.sin(th * 5 + 2) + .025 * np.sin(th * 9 + 1)); d = rad - rr
    a = np.clip(d + .5, 0, 1); inner = r * .70
    hgt = np.clip(d / 5, 0, 1) ** .6 * 5 - 3.2 * np.clip((inner - rr) / 3 + .5, 0, 1)
    ax_ = np.abs(X0); u = np.where(Y0 < -4, np.abs(np.hypot(X0, Y0 + 4) - 9), np.abs(ax_ - 9)); u = np.where(Y0 > 11, 99, u); foot = np.where((np.abs(Y0 - 11.5) < 2.0) & (np.abs(ax_ - 9.5) < 5.5), 0, 99); u = np.minimum(u, foot)
    bar = np.maximum(np.abs(Y0 - 18) - .9, ax_ - 13); hgt += 2.6 * np.clip(3.6 - u, 0, 1) + 1.6 * np.clip(.8 - bar, 0, 1)
    hgt = cv2.GaussianBlur(hgt.astype(np.float32), (0, 0), 3.2); gx, gy = cv2.Sobel(hgt, 5, 1, 0) * .5, cv2.Sobel(hgt, 5, 0, 1) * .5
    sh = np.clip(.42 + (-gx * .6 - gy) * -1.0 * -.55 * 2.4 * -1, .0, 1.25)      # światło z lewej-góry
    dk, md, hi = hexc('void-deep'), hexc('scab'), hexc('blood'); col = dk + (md - dk) * np.clip(sh * 1.5, 0, 1)[..., None] + (hi - md) * np.clip(sh * 1.6 - .75, 0, 1)[..., None]
    col *= .85 * (.90 + .2 * cv2.GaussianBlur(np.random.default_rng(3).random((m, m)).astype(np.float32), (0, 0), 5) * 1)[..., None]
    edge = np.clip(1 - np.abs(d - .8) / 1.8, 0, 1)[..., None]; col = col * (1 - edge * .6) + dk * edge * .6
    small = lambda q: cv2.resize(q.astype(np.float32), (round(n * S),) * 2, interpolation=cv2.INTER_AREA)
    a, col = small(a), small(col); x0, y0 = round((sx - n / 2) * S), round((sy - n / 2) * S); w = a.shape[0]
    # kreska: dwa pociągnięcia pędzlem, cienkie na końcach, z przerwą na pieczęć
    t = np.abs(xx - sx); hw = np.clip(1.9 * ss(430, 90, t) + .5, 0, 3) * (t > r + 14) * (t < 430); jy = (noise(180, 1080, 51, 3) - .5) * 5
    la = np.clip(hw - np.abs(yy - sy - jy) + .5, 0, 1) * np.clip(noise(40, 1080, 52, 3) * 1.5 + .1, 0, 1) * ss(430, 330, t)
    dm = np.maximum(np.abs(t - r - 26) + np.abs(yy - sy - jy) - 5, 0); la = np.maximum(la, np.clip(1 - dm, 0, 1) * .9)
    p = p * (1 - .5 * gb(la, 3)[..., None]) ; p = p * (1 - la[..., None] * .85) + hexc('flesh-dark') * la[..., None] * .85
    sha = gb(blob(sx + 2, sy + 7, r * .95, r * .95), 3)[..., None]; p = p * (1 - .75 * sha)
    b = p[y0:y0 + w, x0:x0 + w]; b[:] = b * (1 - a[..., None]) + col * a[..., None]; return p

for md in MOODS:
    v = light(MOOD[md])
    dx = (noise(150, 150, 1) - .5) * 9 + (noise(34, 34, 2) - .5) * 3; dy = (noise(150, 150, 3) - .5) * 9 + (noise(34, 34, 4) - .5) * 3        # ręka, nie linijka
    v = cv2.remap(v, (xx + dx) * S, (yy + dy) * S, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    if not DRAFT:
        p = paint(v); p = p * .86 + v * .14; r = p.mean(2); rel = r - gb(r, 1.6); p += (np.roll(rel, (1, 1), (0, 1)) * -.4 + rel * .4)[..., None]
        q = p.mean(2, keepdims=True); lv = 24.; stp = (np.floor(q * lv) + ss(.3, .7, q * lv % 1)) / lv; p = p * (1 + .45 * (stp / np.maximum(q, .02) - 1))
    else: p = v
    p = seal(p); b = np.maximum(1 - np.minimum(ss(0, 60, xx), ss(1920, 1860, xx)), 0)[..., None]; p = p * (1 - b) + EDGE * b
    o = (np.clip(p, 0, 1) * 255 + np.random.default_rng(1).uniform(-.4, .4, (H, W, 1)) * (b < 1)).round().clip(0, 255).astype(np.uint8)
    Image.fromarray(o).save(f'{OUT}/floorcard_a{"" if md == "zielony" else "_" + md}.png', optimize=True); print(md, o.mean((0, 1)))
