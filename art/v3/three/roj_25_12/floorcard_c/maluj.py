#!/usr/bin/env python3
"""Podmalówka (scena.py) -> malowana plansza piętra 1920x1080.
python3 maluj.py <bufory.npz> <katalog wyników> [nastroje: neutral,zielen,czerwien]
Pociągnięcia pędzla wg bosscard_main/paint.py (ten sam pędzel co na planszy bossa)."""
import sys
import numpy as np
import cv2
from numba import njit
from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
MOODS = sys.argv[3].split(',') if len(sys.argv) > 3 else ['neutral', 'zielen', 'czerwien']
q = np.load(SRC)
b, beams = q['b'], q['beams']
H, W = b.shape[:2]
S = W / 1920
BAND = 76                                   # góra pasa na planszy (px)
VOID = np.array((0x0d, 0x0c, 0x0f), np.float32) / 255
c = lambda *v: np.array(v, np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) / S
ss = lambda a, z, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (z - a), 0, 1))
gb = lambda a, s: cv2.GaussianBlur(a, (0, 0), max(.3, s * S))
blob = lambda x, y, rx, ry: np.exp(-(((xx - x) / rx) ** 2 + ((yy - y) / ry) ** 2))
rs = np.random.default_rng(7)


def noise(sx, sy, seed, octv=4, shape=None):
    h, w = shape or (H, W)
    r, o, a, t = np.random.default_rng(seed), np.zeros((h, w), np.float32), 1., 0.
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) / S
    for k in range(octv):
        g = r.random((int(1100 / sy * 2 ** k) + 5, int(1920 / sx * 2 ** k) + 5)).astype(np.float32)
        o += a * cv2.remap(g, x / sx * 2 ** k + 1, y / sy * 2 ** k + 1, cv2.INTER_CUBIC)
        t += a
        a *= .5
    return o / t


N, D, M = b[..., :3], b[..., 3], b[..., 4]
amb, gate, key, cand, tex, joint, brick = (b[..., i] for i in range(5, 12))
bm = cv2.resize(beams, (W, H), interpolation=cv2.INTER_CUBIC)
rx, ry = (xx - 960) / 1060, -(yy - 160) / 1060
nn = np.sqrt(rx * rx + ry * ry + 1)
Y, Z = 2.4 + ry / nn * D, D / nn            # świat: wysokość i głębia
X = rx / nn * D
is_ = lambda m: (np.abs(M - m) < .5).astype(np.float32)

MOOD = dict(
    neutral=dict(glow=c(.52, .43, .70), core=c(.66, .52, .66), fog=c(.080, .070, .118), cand=c(1., .085, .075),
                 amb=c(.40, .36, .60), side=c(.10, .24, .14), hot=c(1., .42, .36)),
    zielen=dict(glow=c(.13, .52, .23), core=c(.36, .72, .40), fog=c(.040, .076, .062), cand=c(1., .085, .075),
                amb=c(.34, .40, .48), side=c(.13, .09, .20), hot=c(1., .42, .36)),
    czerwien=dict(glow=c(.78, .06, .065), core=c(.80, .22, .17), fog=c(.092, .034, .056), cand=c(.80, .52, .50),
                  amb=c(.44, .32, .50), side=c(.10, .08, .20), hot=c(1., .82, .78)))
ALB = {1: c(.42, .40, .46), 2: c(.46, .44, .50), 3: c(.20, .19, .25), 4: c(.55, .05, .07), 5: c(.20, .19, .23),
       6: c(0, 0, 0), 7: c(.36, .34, .40), 8: c(.70, .55, .55)}


def underpaint(m):
    """Kolor światła i mgły -> obraz 0..1 (sRGB)."""
    alb = np.zeros((H, W, 3), np.float32)
    for k, v in ALB.items():
        alb += is_(k)[..., None] * v
    t = (.55 + 1.0 * tex) * (1 + .50 * (brick - .5) * (is_(1) + is_(2) + is_(7)))
    alb = gb(alb, .6) * t[..., None] * (1 - .70 * gb(joint, .8))[..., None]
    # stopnie: wytarta, mokra krawędź łapie światło, zaraz pod nią cień
    u = Z / 2. - np.floor(Z / 2.)
    st = is_(2) * ss(6.2, 5., np.abs(X))
    lip, under = ss(.72, .97, u) * st, ss(.40, .0, u) * st
    lit = amb[..., None] * m['amb'] * .11 + key[..., None] * (m['amb'] * .22 + m['glow'] * .03)
    lit = lit + (gate * (1 - .62 * under) * (1 + 1.5 * lip))[..., None] * m['glow'] * 1.75
    lit = lit + (gb(cand, 1.2) * .22)[..., None] * m['cand']
    img = alb * lit + (is_(4) * (.022 + .04 * key + .02 * amb))[..., None] * c(1, .09, .12)
    img = img + (lip * .035 * np.exp(-((X / 4.5) ** 2)))[..., None] * m['glow']
    # powietrze: dymna głębia i światło z bramy
    f = 1 - np.exp(-np.maximum(D - 9, 0) * .042)
    f = np.clip(f * (.70 + .6 * noise(420, 150, 3)), 0, .93)
    f = f * (.50 + .30 * ss(21., 26., Z) - .22 * gb(is_(3), .8))
    fog = m['fog'] * (.16 + .55 * blob(960, 400, 560, 330))[..., None]
    fog = fog + m['glow'] * (.16 * blob(960, 380, 330, 230))[..., None]
    fog = fog + m['side'] * (.42 * blob(250, 330, 260, 260) + .22 * blob(1690, 300, 240, 240))[..., None]
    img = img * (1 - f)[..., None] + fog * f[..., None]
    B = gb(bm, 2) / 14.
    smoke = .55 + .9 * noise(130, 90, 21, 4)
    img = img + (B * .27 * smoke)[..., None] * m['glow'] + (np.clip(B - .5, 0, 1) ** 1.6 * .62 * smoke * (.45 + .75 * ss(170, 400, yy)))[..., None] * m['core']
    B2 = gb(B, 26) * .55 + gb(B, 110) * .75
    img = img + B2[..., None] * m['glow'] * (.15 + .10 * f[..., None])
    # mgła snująca się nisko: przepaść po bokach i podnóże bramy
    low = np.exp(-np.maximum(Y + 6.6, 0) * .75) * (np.abs(X) > 5.4) * .95 + blob(960, 508, 420, 34) * .38 * (D > 14)
    low = low + ss(470, 640, yy) * .28 * (np.abs(xx - 960) > 300)
    w = np.clip(gb(low, 9) * ss(.26, .66, noise(330, 80, 9, 5)), 0, .85)
    lc = m['fog'] * 1.05 + m['glow'] * (.16 * blob(960, 500, 460, 160))[..., None]
    img = img * (1 - w)[..., None] + lc * w[..., None]
    ban = gb(is_(4), .8)                                                      # tkanina zostaje bordowa także w zieleni
    img[..., 1] = img[..., 1] * (1 - ban) + np.minimum(img[..., 1], img[..., 0] * .16) * ban
    img[..., 2] = img[..., 2] * (1 - ban) + np.minimum(img[..., 2], img[..., 0] * .26) * ban
    fold = .5 + .5 * np.sin(X * 11. + 1.5 * noise(90, 200, 31))
    img = img * (1 - ban * (.74 - .34 * fold - .16 * ss(200, 420, yy)))[..., None]
    # pasma dymu przed murem
    wisp = gb(ss(.42, .80, noise(330, 110, 41, 5)), 7) * (1 - .75 * gb(is_(4), 6)) * ss(12, 16, D) * blob(960, 350, 800, 260) * .42 * (1 - .8 * blob(960, 370, 90, 110))
    img = img * (1 - wisp)[..., None] + (m['fog'] * .95 + m['glow'] * (.20 * blob(960, 380, 360, 220))[..., None]) * wisp[..., None]
    # płomienie i ich aureole
    fl = is_(6)
    img = img + fl[..., None] * m['hot'] * 1.0
    gl = gb(fl, 7) * 2.0 + gb(fl, 20) * 3.6 + gb(fl, 60) * 7.
    img = img + np.minimum(gl, 1.6)[..., None] * m['cand'] * .30
    img = img * (.55 + .62 * blob(960, 360, 760, 420))[..., None]
    img = img / (1 + .55 * img.max(2, keepdims=True))
    v = np.clip(img, 0, 1) ** (1 / 2.2)
    # tusz: kontury z głębi i normalnych, giną we mgle
    sob = lambda a: np.hypot(cv2.Sobel(a, cv2.CV_32F, 1, 0), cv2.Sobel(a, cv2.CV_32F, 0, 1)) * S
    e = np.sqrt(sum(sob(gb(N[..., i].copy(), .8)) ** 2 for i in range(3)))
    dl = sob(gb(np.log(D), .8))
    k = np.clip(e * .35 - .22, 0, 1) * .55 + np.clip(dl * 5 - .12, 0, 1) * .75
    k = gb(np.clip(k, 0, 1), .9) * np.clip(1.15 - f * 1.05, .08, 1) * (1 - np.clip(gl, 0, 1) * .6)
    v = v * (1 - .62 * k)[..., None] + c(.045, .038, .060) * (.62 * k)[..., None]
    v = v + (v - .30) * .30 * (1 - ss(.60, 1.0, v))          # głębsze cienie
    lum = v.mean(2, keepdims=True)
    return np.clip(v + (v - lum) * .16, .02, 1).astype(np.float32)


@njit(cache=True)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tx_, seed, op):
    np.random.seed(seed)
    h, w, _ = cv.shape
    th, tw = tx_.shape
    r = np.zeros(3)
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i])
        a = ang[y, x] + jit[i, 0]
        l, bb = ln * (1 + jit[i, 1]), wd * (1 + jit[i, 2] * .6)
        ca, sa, R = np.cos(a), np.sin(a), int(max(l, bb)) + 2
        k, hue = 1 + jit[i, 3] * .13, jit[i, 4] * .014
        r[0], r[1], r[2] = ref[y, x, 0] * k + hue, ref[y, x, 1] * k, ref[y, x, 2] * k - hue
        cu, oy, ox = jit[i, 5] * .30 / l, np.random.randint(th), np.random.randint(tw)
        for j in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (j - y) * sa
                v = -(p - x) * sa + (j - y) * ca - cu * u * u
                du, dv = 1 - abs(u) / l, 1 - abs(v) / bb
                if du <= 0 or dv <= 0:
                    continue
                t = tx_[(oy + int(v * 1.3 + 500)) % th, (ox + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * bb * .8) * op * min(1., max(0., t * 1.9 + du * .9 - .55))
                s = 1 + (t - .5) * .14
                for n in range(3):
                    cv[j, p, n] += (r[n] * s - cv[j, p, n]) * m


LAYERS = [(24, 74, 14, 0, .9), (13, 42, 8, .02, .9), (7, 24, 5, .03, .9), (3.8, 14, 2.9, .045, .88), (2, 8, 1.9, .07, .85)]


def paint(src):
    g = gb(src.mean(2), 2)
    gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1)
    J = [gb(a, 7) for a in (gx * gx, gy * gy, gx * gy)]
    base, bw = (noise(300, 240, 12) - .5) * 3.2, 1.0e-4
    ang = (.5 * np.arctan2(-2 * J[2] + bw * np.sin(2 * base), (J[1] - J[0]) + bw * np.cos(2 * base))).astype(np.float32)
    tx = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7)
    tx = np.clip((tx - tx.mean()) / tx.std() * .24 + .5, 0, 1)
    cvs = gb(src, 12).copy()
    for i, (wd, ln, step, thr, op) in enumerate(LAYERS):
        wd, ln, step = max(1.2, wd * S), max(4, ln * S), max(1.2, step * S)
        ref = cv2.GaussianBlur(src, (0, 0), max(.3, wd * .34))
        err = cv2.GaussianBlur(np.abs(cvs - ref).sum(2) / (ref.mean(2) * 2.2 + .15), (0, 0), wd * .4)
        a, z = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step))
        px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1)
        py = np.clip(z.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        keep = err[py.astype(int), px.astype(int)] > thr
        px, py = px[keep], py[keep]
        o = rs.permutation(len(px))
        jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65)
        jit[:, 0] *= .5
        strokes(cvs, ref, ang, px[o], py[o], float(ln), float(wd), jit, tx, 11 + i, op)
    return cvs


def board(strip):
    """Pas na czarnej planszy: górna i dolna krawędź urwana pędzlem, boki giną w ciemności."""
    h = round(1080 * S)
    n = noise(150, 9, 51, 3) * 26 + noise(520, 60, 52, 2) * 26
    e = ss(6, 34, yy - n * .9) * ss(6, 40, (H / S - yy) - (noise(170, 9, 53, 3) * 30 + noise(480, 60, 54, 2) * 30) * .9)
    sx = np.minimum(xx, 1920 - xx) + (noise(60, 210, 55, 4) - .5) * 210
    e = e * ss(20, 250, sx) * ss(4, 90, np.minimum(xx, 1920 - xx))
    out = np.broadcast_to(VOID, (h, W, 3)).copy()
    y0 = round(BAND * S)
    out[y0:y0 + H] = out[y0:y0 + H] * (1 - e[..., None]) + strip * e[..., None]
    return out


for name in MOODS:
    rs = np.random.default_rng(7)
    v = underpaint(MOOD[name])
    dx = (noise(150, 150, 1) - .5) * 9 + (noise(34, 34, 2) - .5) * 3      # ręka, nie linijka
    dy = (noise(150, 150, 5) - .5) * 9 + (noise(34, 34, 4) - .5) * 3
    v = cv2.remap(v, (xx + dx) * S, (yy + dy) * S, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    p = paint(v) * .88 + v * .12
    r = p.mean(2)
    rel = r - gb(r, 1.6)
    p = p + ((rel - np.roll(rel, (1, 1), (0, 1))) * .4)[..., None]
    o = board(np.clip(p, 0, 1))
    o8 = np.clip(o * 255 + rs.uniform(-.5, .5, o.shape[:2] + (1,)), 0, 255)
    flat = np.abs(o * 255 - VOID * 255).max(2) < .3                       # czyste pole pod napis bez szumu
    o8[flat] = VOID * 255
    Image.fromarray(np.rint(o8).astype(np.uint8)).save(
        f"{OUT}/floorcard_c{'' if name == 'neutral' else '_' + name}.png", optimize=S >= 1)
    print(name, flush=True)
