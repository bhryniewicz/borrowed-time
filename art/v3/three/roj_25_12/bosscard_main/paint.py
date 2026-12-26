#!/usr/bin/env python3
"""Warstwy światła z three.js -> malowane warstwy planszy (tlo, boss, dym, przod) i całość.
python3 paint.py <raw> <wyniki> [skala rendera] [draft]   – kolory świateł, mgła i pędzel są tu, bez renderu."""
import sys, os, numpy as np, cv2
from numba import njit
from PIL import Image
RAW, OUT = sys.argv[1], sys.argv[2]; S = float(sys.argv[3]) if len(sys.argv) > 3 else 1.; DRAFT = 'draft' in sys.argv
W, H = round(1920 * S), round(1080 * S); os.makedirs(OUT, exist_ok=True); rs = np.random.default_rng(7)
c = lambda *v: np.array(v, np.float32)
L = lambda g, n: np.fromfile(f'{RAW}/{g}_{n}.f32', np.float32).reshape(H, W, 3)[::-1].copy()
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) / S      # współrzędne zawsze w px planszy 1920x1080
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
blob = lambda x, y, rx, ry: np.exp(-(((xx - x) / rx)**2 + ((yy - y) / ry)**2))
gb = lambda a, s: cv2.GaussianBlur(a, (0, 0), max(.3, s * S))
def noise(sx, sy, seed=0, oct=4, wrap=False):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(oct):
        nx, ny = max(2, round(1920 / sx * 2**k)), max(2, round(1080 / sy * 2**k)); g = r.random((ny + 3, nx + 3)).astype(np.float32)
        if wrap: g[:, nx:] = g[:, :3]                    # bezszwowo w poziomie
        o += a * cv2.remap(g, xx / 1920 * nx + (.0 if wrap else .5), yy / 1080 * ny + .5, cv2.INTER_LINEAR if wrap else cv2.INTER_CUBIC); t += a; a *= .5
    return o / t
AMB, KEY, RED, GRN, WRM = c(.40, .36, .66), c(.80, .74, .92), c(1, .085, .075), c(.22, .85, .36), c(1, .46, .17)
MIX = dict(bg=dict(amb=(AMB, .085), key=(KEY, .03), red=(RED, .30), green=(GRN, .70), warm=(WRM, .50)),
           boss=dict(amb=(AMB, .07), key=(KEY, .46), red=(RED, 1.45), green=(GRN, .62), warm=(WRM, .40)),
           front=dict(amb=(AMB, .06), key=(KEY, .05), red=(RED, .24), green=(GRN, .24), warm=(WRM, .1)))
HAZE = lambda: (c(.17, .012, .020) * (blob(960, 310, 400, 300))[..., None] + c(.055, .15, .085) * (blob(150, 560, 430, 420) * .9)[..., None]
                + c(.16, .035, .045) * (blob(1800, 560, 330, 330) * .7)[..., None] + c(.020, .018, .038))
def face(v, a):
    """Domalowana twarz: oczodoły, bruzdy, grymas, zapadnięte policzki (render daje tylko bryłę)."""
    def ln(pts, w, bl):
        m = np.zeros((H, W), np.float32); q = (np.array(pts, np.float32) * S * 16).round().astype(np.int32)
        cv2.polylines(m, [q], False, 1., max(1, round(w * S)), cv2.LINE_AA, 4); return gb(m, bl)
    mir = lambda p: [(1920 - x, y) for x, y in p]
    keep = 1 - ss(.45, .7, v[..., 0] - v[..., 2] * 1.1 + .25) * blob(960, 199, 34, 9)      # żar oczu zostaje
    d = .55 * (blob(941, 198, 15, 9) + blob(979, 198, 15, 9)) + .50 * (blob(933, 224, 9, 15) + blob(987, 224, 9, 15)) + .42 * blob(960, 142, 46, 17) + .30 * blob(960, 243, 34, 9)
    for p, w, k in (([(944, 231), (951, 227), (960, 225.5), (969, 227), (976, 231)], 3, .95), ([(950, 235), (960, 233), (970, 235)], 2, .4),
                    ([(955, 212), (957, 215)], 3, .7), ([(941, 171), (950, 175), (957, 183)], 2, .55), ([(938, 160), (950, 164), (958, 171)], 2, .4),
                    ([(949, 213), (943, 221), (940, 231)], 2, .6), ([(946, 238), (949, 245)], 2, .4)):
        d = d + k * ln(p, w, .9) + (0 if p[0][0] == 944 or p[0][1] == 235 else k * ln(mir(p), w, .9))
    d = (np.clip(d, 0, .88) * a * np.clip(keep, 0, 1))[..., None]
    hi = (.10 * blob(960, 206, 4, 12) + .09 * (blob(928, 209, 7, 4) + blob(992, 209, 7, 4)) + .07 * blob(960, 239, 13, 4))[..., None] * a[..., None]
    return np.clip(v * (1 - d) + c(.07, .035, .07) * d + hi * c(1, .86, .92), 0, 1)
def layer(g):
    n = L(g, 'depth'); a = np.clip(n[..., 1], 0, 1); d = np.where(a > .02, n[..., 0] / np.maximum(a, .02), 60)
    em = L(g, 'emit')
    if g == 'bg':        # rozeta: nierówne szkło, żar w środku; smugi światła przez dym
        w = blob(960, 313, 330, 330)[..., None]; em = em * (1 - w) + em * w * (.45 + 1.1 * noise(90, 90, 40))[..., None] * (1 + 2.2 * blob(960, 300, 190, 190))[..., None] * (c(1.1, 1.0, .9) + c(.45, 3.4, .5) * blob(960, 290, 210, 210)[..., None])
    cut = dict(red=(1 - .8 * blob(960, 660, 78, 230))[..., None]) if g == 'boss' else {}    # przepaska bez czerwonych łat
    img = sum(L(g, k) * col * p * cut.get(k, 1) for k, (col, p) in MIX[g].items()) ; img += em * dict(bg=1.0, boss=.55, front=1.1)[g]
    glow = sum(gb(em, s) * k for s, k in ((10, .22), (34, .20), (100, .16)))
    if g == 'bg':
        f = 1 - np.exp(-np.maximum(d - 17, 0) * .030); img = img * (1 - f * .55)[..., None] + HAZE() * (f * .55)[..., None]
        img += glow * 1.25; img = img * (.50 + .75 * blob(960, 330, 470, 330) + .30 * blob(200, 640, 260, 360) + .30 * blob(960, 800, 640, 80))[..., None]; img *= (1 - .55 * blob(960, 850, 420, 60))[..., None]     # cień pod bossem
        th = np.arctan2(yy - 313, xx - 960); rr = np.hypot(xx - 960, yy - 313); an = np.random.default_rng(5).random(90).astype(np.float32); an = np.interp((th / 6.2832 + .5) * 90, np.arange(91), np.r_[an, an[:1]])
        img += (ss(.45, .95, an) * np.exp(-rr / 430) * ss(170, 330, rr) * .16)[..., None] * c(1, .10, .07) * (.4 + noise(260, 260, 41))[..., None]
        img *= (1 - .55 * ss(800, 1040, yy))[..., None]
    elif g == 'boss':
        wg = ss(150, 235, np.abs(xx - 960)) * ss(700, 420, np.abs(xx - 960) * .25 + yy) ; img *= (1 - .30 * np.maximum(wg, 0))[..., None]
        rim = np.clip(a - np.roll(gb(a, 2.2), round(3 * S), 0), 0, 1) * a * ss(640, 420, yy); img += rim[..., None] * c(1, .10, .05) * .95     # czerwony kontur jak w sprite
        img += glow * .8 * a[..., None]; low = ss(690, 880, yy) * a
        img = img * (1 - .45 * low)[..., None] + HAZE() * (.16 * low)[..., None]
    else: img += glow * a[..., None] * .8
    prem = img if g != 'bg' else img                          # render jest już premultiplikowany
    y0 = prem.max(2, keepdims=True); img = prem / (1 + .8 * y0) * .72 + prem / (1 + .8 * prem) * .28
    A = a if g != 'bg' else np.ones_like(a); un = img / np.maximum(A, .05)[..., None]
    v = np.clip(un, 0, 1)**(1 / 2.2); v = c(.050, .044, .070) + v * c(.93, .90, .97)
    # tusz z normalnych i głębi
    nm = gb(L(g, 'normal'), .8); sob = lambda q: np.hypot(cv2.Sobel(q, cv2.CV_32F, 1, 0), cv2.Sobel(q, cv2.CV_32F, 0, 1)) * S
    e = np.sqrt(sum(sob(nm[..., i])**2 for i in range(3))); dl = sob(gb(np.log(np.maximum(d, 1)), .8))
    k = dict(bg=.34, boss=.46, front=.4)[g]; ink = np.clip(e * .62 - .22, 0, 1) * (np.clip(1.25 - np.maximum(d - 20, 0) / 34, .25, 1)) + np.clip(dl * 6 - .15, 0, 1) * .6
    ink = gb(np.clip(ink, 0, 1), .9)[..., None] * k; v = v * (1 - ink) + c(.045, .035, .062) * ink
    # kontrast S i lekko zgaszone cienie w fiolet
    lum = v.mean(2, keepdims=True); v = np.clip(v + (v - lum) * .10, 0, 1); v = v + (v - .22) * .16
    if g == 'boss': f = blob(960, 200, 60, 70)[..., None]; q = v - gb(v, 7); v = np.clip(v + q * (.35 + .45 * f) + .05 * f * a[..., None], 0, 1)     # twarz: mocniejsze bryły
    if g == 'boss':      # światłocień: skrzydła i dół szaty w cieniu, rogi czerwone jak w sprite, jasna tylko pierś i twarz
        v = np.clip(v + (v - .30) * .42, .02, 1); ax = np.abs(xx - 960)
        v *= (1 - .34 * ss(190, 330, ax) - .30 * ss(560, 860, yy) * ss(330, 200, ax))[..., None]
        hm = np.clip(ss(205, 185, yy) * ss(38, 50, ax) * ss(150, 130, ax), 0, 1)[..., None]
        hv = v.max(2, keepdims=True); v = v * (1 - hm) + np.clip(hv * 1.05 * c(1, .20, .17) + c(.10, 0, .01), 0, 1) * hm
        v = face(v, a)
    if g == 'bg': v = np.clip(v + (v - .27) * .32, .02, 1)
    if g == 'bg': v *= (1 - .68 * ss(.50, 1.12, np.hypot((xx - 960) / 1180, (yy - 470) / 720)))[..., None]
    return np.clip(v, .02, 1).astype(np.float32), A.astype(np.float32), d
@njit(cache=True)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed, op):
    np.random.seed(seed); h, w, ch = cv.shape; th, tw = tex.shape; r = np.zeros(4)
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i])
        if ref[y, x, 3] < .02 and cv[y, x, 3] < .02: continue
        a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .13; hue = jit[i, 4] * .016 * ref[y, x, 3]
        r[0] = ref[y, x, 0] * k + hue; r[1] = ref[y, x, 1] * k; r[2] = ref[y, x, 2] * k - hue; r[3] = ref[y, x, 3]
        cu = jit[i, 5] * .30 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8); m = m * op * min(1., max(0., t * 1.9 + du * .9 - .55)); s = 1 + (t - .5) * .14
                for j in range(3): cv[q, p, j] += (r[j] * s - cv[q, p, j]) * m
                cv[q, p, 3] += (r[3] - cv[q, p, 3]) * m
def paint(src, layers, seed):
    """src = RGBA premultiplikowane; krawędź sylwetki też powstaje z pociągnięć."""
    f = src[..., :3].mean(2) + src[..., 3] * .15; gr = gb(f, 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
    J = [gb(q, 7) for q in (gx * gx, gy * gy, gx * gy)]; base = (noise(300, 240, 12) - .5) * 3.2; bw = 1.2e-4
    ang = .5 * np.arctan2(-2 * J[2] + bw * np.sin(2 * base), (J[1] - J[0]) + bw * np.cos(2 * base)).astype(np.float32)
    tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7); tex = np.clip((tex - tex.mean()) / tex.std() * .24 + .5, 0, 1)
    cvs = gb(src, 12).copy()
    for i, (wd, ln, step, thr, op) in enumerate(layers):
        wd, ln, step = max(1.2, wd * S), max(4, ln * S), max(1.2, step * S); ref = cv2.GaussianBlur(src, (0, 0), max(.3, wd * .34))
        err = cv2.GaussianBlur(np.abs(cvs - ref).sum(2) / (ref[..., :3].mean(2) * 2.2 + .15), (0, 0), wd * .4)
        a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step)); px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        keep = err[py.astype(int), px.astype(int)] > thr; px, py = px[keep], py[keep]; o = rs.permutation(len(px)); jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .5
        strokes(cvs, ref.astype(np.float32), ang, px[o], py[o], float(ln), float(wd), jit, tex, seed + i, op)
    return cvs
BR = dict(bg=[(26, 78, 15, 0, .9), (13, 42, 8, .02, .9), (7, 24, 5, .032, .9), (3.6, 13, 2.8, .05, .88), (2, 8, 1.9, .085, .85)],
          boss=[(17, 52, 10, 0, .9), (9, 30, 6, .018, .9), (5, 18, 3.6, .026, .9), (2.7, 10, 2.1, .036, .9), (1.6, 6, 1.4, .05, .9)],
          front=[(24, 70, 14, 0, .9), (12, 38, 7.5, .02, .9), (6, 20, 4.4, .035, .9), (3, 11, 2.6, .06, .88), (1.8, 7, 1.8, .09, .85)])
def finish(g):
    v, a, d = layer(g); src = np.dstack([v * a[..., None], a])
    dx = (noise(150, 150, 1) - .5) * 9 + (noise(34, 34, 2) - .5) * 3; dy = (noise(150, 150, 3) - .5) * 9 + (noise(34, 34, 4) - .5) * 3    # ręka, nie linijka
    if g == 'boss': fade = 1 - .55 * blob(956, 175, 90, 100); dx, dy = dx * .5 * fade, dy * .5 * fade
    src = cv2.remap(src, (xx + dx) * S, (yy + dy) * S, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    if DRAFT: p = src
    else:
        p = paint(src, BR[g], 11); k = dict(bg=.12, boss=.20 + .62 * blob(960, 195, 62, 70)[..., None], front=.12)[g]; p = p * (1 - k) + src * k
        r = p[..., :3].mean(2); rel = np.clip(r - gb(r, 1.6), -.12, .12); p[..., :3] += (np.roll(rel, (1, 1), (0, 1)) * -.40 + rel * .40)[..., None]
        q = p[..., :3].mean(2, keepdims=True); lv = 22.; st = (np.floor(q * lv) + ss(.3, .7, q * lv % 1)) / lv; p[..., :3] *= 1 + .5 * (st / np.maximum(q, .02) - 1)
    if g == 'boss': p[..., :] *= (1 - .85 * ss(838, 905, yy))[..., None]        # stopy giną w dymie
    p = np.clip(p, 0, 1).astype(np.float32); p[..., 3] = 1 if g == 'bg' else np.clip((p[..., 3] - .06) / .88, 0, 1); return p
def smoke():
    n = noise(480, 190, 21, 5, True); m = noise(240, 110, 22, 5, True); sh = ss(.34, .64, n * .62 + m * .38)
    band = np.clip(blob(960, 905, 4000, 130) * .95 + ss(860, 1080, yy) * .55, 0, 1); rise = blob(230, 640, 260, 300) * .32 + blob(1700, 690, 260, 260) * .30
    a = np.clip(sh * band * .80 + ss(.5, .85, n) * rise, 0, .86); lit = np.clip(.5 + (np.roll(gb(n, 6), (round(9 * S), round(5 * S)), (0, 1)) - gb(n, 6)) * -7, .2, 1.1)
    col = c(.205, .175, .265) + c(.06, .25, .13) * (blob(200, 800, 520, 330))[..., None] + c(.30, .035, .055) * (blob(1180, 820, 560, 260) + .6 * blob(1800, 800, 300, 260))[..., None]
    p = np.dstack([col * (.55 + .7 * lit)[..., None] * a[..., None], a]).astype(np.float32)
    if not DRAFT: p = paint(p, [(34, 110, 18, 0, .8), (18, 60, 11, .02, .7), (9, 32, 7, .03, .6)], 31) * .55 + p * .45
    e = ss(0, 60, xx) * ss(1920, 1860, xx); return np.clip(p, 0, 1).astype(np.float32)
over = lambda b, t: t + b * (1 - t[..., 3:4])
LY = {}
for g in (['bg', 'boss', 'front'] if len(sys.argv) < 6 or DRAFT else sys.argv[5].split(',')): LY[g] = finish(g); print(g, flush=True)
LY['dym'] = smoke(); LY = {dict(bg='tlo', front='przod').get(k, k): p for k, p in LY.items()}
# pierwszy plan niesie winietę i ciemny dół pod napis (nie jeździ z salą)
vg = np.clip(.80 * ss(.62, 1.10, np.hypot((xx - 960) / 1010, (yy - 470) / 800)) + .66 * ss(840, 1010, yy), 0, .90)
V = np.dstack([c(.055, .045, .075) * vg[..., None], vg]).astype(np.float32); LY['przod'] = np.clip(over(V, LY['przod'] * c(.82, .82, .86, 1)), 0, 1)
def save(p, n, rgb=False):
    a = p[..., 3:4]; q = np.dstack([np.where(a > .004, p[..., :3] / np.maximum(a, .004), p[..., :3]), a]); q = (np.clip(q, 0, 1) * 255 + rs.uniform(-.5, .5, (H, W, 1))).round().clip(0, 255).astype(np.uint8)
    q[..., 3][a[..., 0] < .004] = 0; Image.fromarray(q[..., :3] if rgb else q).save(f'{OUT}/bosscard_main{n}.png', optimize=not DRAFT)
full = LY['tlo']
for k in ('boss', 'dym', 'przod'): full = over(full, LY[k])
save(full, '', True)
if not DRAFT:
    for k, p in LY.items(): save(p, '_' + k, k == 'tlo')
