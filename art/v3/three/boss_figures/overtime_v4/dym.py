#!/usr/bin/env python3
"""Krok 2 taśm: ciało z dymu. Sylwetka z bufory.py jest ŹRÓDŁEM gęstości: dym się z niej rodzi, niesie go pole prędkości (wiatr lotu,
unoszenie, wiry z szumu bezźródłowego), rzednie z wiekiem. Pole i źródło są okresowe, a rozbieg trwa kilka okresów, więc pętla domyka się sama.
Potem kłęby (szum niesiony tym samym wiatrem) wygryzają gęstość, światło idzie z góry-lewej przez dym, barwa z rampy look.json → "dym".
Taśma: krycie 1 = lity atrybut, < 1 = dym (gęstość); progi krycia i kratkę robi w grze shaders/boss_smoke.gdshader.
python3 dym.py <wynik> [idle walk …]   -> <wynik>/kl/*.png, boss_fig_overtime_<taśma>.png"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
import paint
cv2.setNumThreads(2)
HERE = os.path.dirname(os.path.abspath(__file__)); W, H, Z = 544, 366, 2; GW, GH = W * Z, H * Z; TAU = 2 * np.pi; ID = 'boss_fig_overtime'
# fps; wiatr (px taśmy/s: x, y w górę), wiry, życie dymu w s, siła źródła
T = {'idle': dict(n=24, fps=10, loop=True), 'walk': dict(n=24, fps=12, loop=True), 'attack': dict(n=16, fps=14, loop=False), 'hit': dict(n=8, fps=24, loop=False), 'die': dict(n=24, fps=14, loop=False)}
WIATR = {'idle': (-20, 44), 'walk': (-125, 18), 'attack': (-40, 20), 'hit': (-30, 20), 'die': (-22, 42)}
SUB = 3; YY, XX = np.mgrid[0:GH, 0:GW].astype(np.float32); RNG = np.random.default_rng(12)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)


def fbm(n, cell, okt, seed, billow=False):
    """Kafel szumu n×n, zawijany; billow = okrągłe kłęby (odległość do najbliższego punktu) zamiast miękkich plam."""
    r = np.random.default_rng(seed); o = np.zeros((n, n), np.float32); a = 1.; s = 0.
    for k in range(okt):
        c = max(1, round(n / cell * 2 ** k))
        if billow:
            g = r.random((c, c, 2)); y, x = np.mgrid[0:n, 0:n] / n * c; iy, ix = y.astype(int), x.astype(int); d = np.full((n, n), 9.)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    p = g[(iy + dy) % c, (ix + dx) % c]; d = np.minimum(d, (iy + dy + p[..., 0] - y) ** 2 + (ix + dx + p[..., 1] - x) ** 2)
            v = 1 - np.sqrt(d)
        else:
            g = np.tile(r.random((c, c)).astype(np.float32), (3, 3)); v = cv2.resize(g, (3 * n, 3 * n), interpolation=cv2.INTER_CUBIC)[n:2 * n, n:2 * n]
        o += a * v; s += a; a *= .5
    lo, hi = np.percentile(o, (2, 98)); return np.clip((o - lo) / (hi - lo), 0, 1).astype(np.float32)


N = 1024; PSI1, PSI2 = fbm(N, 190, 2, 1), fbm(N, 80, 2, 2); KLB, KLB2, MGL = fbm(N, 92, 4, 5, True), fbm(N, 40, 3, 6, True), fbm(N, 210, 5, 7)
smp = lambda t, x, y: cv2.remap(t, np.mod(x, N).astype(np.float32), np.mod(y, N).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)


def wir(ph, sila, drobne=60):
    """Prędkość bezźródłowa (rotacja szumu): wzór krąży po okręgu, więc po okresie wraca dokładnie do siebie."""
    a = smp(PSI1, XX + 120 * np.cos(ph), YY + 120 * np.sin(ph)) * 190 + smp(PSI2, XX - 70 * np.sin(ph + 1), YY + 90 * np.cos(ph + 1)) * drobne; a = blur(a, 3 if drobne else 9)
    return np.gradient(a, axis=0) * sila, -np.gradient(a, axis=1) * sila


def niesiony(t, k, vx, vy, faza, ux=0, uy=0):
    """Szum niesiony wiatrem bez końca: dwie przesunięte o pół kopie, każda gaśnie, zanim odjedzie za daleko (skala k, wiatr w px na okres)."""
    o = 0
    for j in (0, .5):
        f = (faza + j) % 1; o = o + (1 - abs(2 * f - 1)) * smp(t, (XX - ux - vx * (f - .5)) * k + j * 611, (YY - uy - vy * (f - .5)) * k + j * 377)
    return o


class Dym:
    def __init__(s, O, name): s.O, s.name, s.t, s.C = O, name, T[name], {}

    def buf(s, n, i):
        if (n, i) not in s.C:
            f = np.load(f'{s.O}/buf/{n}_{i:02d}.npz'); s.C[n, i] = {k: f[k] for k in f.files}
        return {k: (v.astype(np.float32) / 255 if v.shape == (GH, GW) else v) for k, v in s.C[n, i].items()}

    def zrodlo(s, b, faza):
        """Gęstość rodzona w tej klatce: ciało gęstnieje i rzednie wędrującymi chmurami, końce płatów są rzadkie."""
        body = b['cloth'] * .85 + b['cape'] + b['void'] + b['bone'] + b['claw'] * .9; u = blur(b['u'] * body, 6) / np.maximum(blur(body, 6), .02)
        c = niesiony(MGL, 1.3, *s.krok, faza); gl = sm(420, 300, YY); d = np.maximum(np.minimum(blur(body, 10) * (1.25 + .5 * (1 - gl)), 1.05) * (1 - .6 * gl) + blur(body, 4) * .6 * gl, blur(b['bone'] + b['claw'], 5) * 1.6) * (1 - .35 * sm(.5, 1., u)) * (.38 + .34 * gl + (1 - .4 * gl) * c); return np.clip(d, 0, 1.2), blur(b['void'], 3), blur(b['smear'], 2.5)

    def start(s): s.D = np.zeros((GH, GW), np.float32); s.K = s.D.copy(); s.B = s.D.copy()

    def krokuj(s, b, ph, faza, ex):
        """Jedna klatka: przeniesienie, rozrzedzenie, dopływ."""
        dt = 1 / s.t['fps'] / SUB; wx, wy = WIATR[s.name]; ux, uy = wir(ph, 1.); q = ex.get('v'); src, dk, sb = s.zrodlo(b, faza); src = src * ex.get('src', 1)
        for _ in range(SUB):
            vx, vy = (wx + ux * ex.get('wir', 70)) * Z, (-wy + uy * ex.get('wir', 70)) * Z
            if q is not None: vx, vy = vx + q[0], vy + q[1]
            mx, my = XX - vx * dt, YY - vy * dt; f = np.exp(-dt / ex.get('zycie', 1.05))
            s.D, s.K, s.B = (cv2.remap(a, mx, my, cv2.INTER_LINEAR, borderValue=0) * g for a, g in ((s.D, f), (s.K, f), (s.B, np.exp(-dt / .16))))
            r = np.clip(ex.get('doplyw', 5.) * dt, 0, 1) * np.minimum(src * 1.5, 1); s.K += (dk * src - s.K) * r; s.D += np.maximum(src - s.D, 0) * r; s.B = np.maximum(s.B, sb)

    def rysuj(s, b, faza, ex):
        L = LOOK; D = s.D + s.B * .5; ux, uy = wir(TAU * faza / s.obieg, 5 * Z, 0); f = lambda t, k, j: niesiony(t, k, *s.krok, faza + j, ux, uy); k1, k2, m = f(KLB, .62, 0), f(KLB2, .8, .27), f(MGL, 1.8, .4)
        dk0 = sm(.12, .5, np.clip(s.K, 0, 1)); gz = .64 * k1 + .16 * k2 + .20 * m; rz = sm(.0, 1., D); gest = sm(.35, .85, blur(D, 7)); ro = np.clip(D * 1.45 - (1 - gz) * (1.62 - .66 * rz) * (1 - .52 * sm(310, 190, YY) * gest) * ex.get('gryz', 1), 0, None)
        ro = ro * sm(0, 46, np.minimum(np.minimum(XX, GW - 1 - XX), np.minimum(YY, GH - 1 - YY)))                    # krawędź kadru niczego nie ucina
        rdz = np.clip(blur(b['lit'], 44) * 9 + dk0 * .9 + gest * .9 * sm(330, 200, YY), 0, 1); al = np.clip(1 - np.exp(-ro * 2.3), 0, .93) * (.62 + .38 * rdz)      # gęsto tylko przy zegarze i w kapturze
        cien = np.zeros_like(ro); rr = blur(ro, 1.5)
        for j in range(1, 9): cien += cv2.warpAffine(rr, np.float32([[1, 0, j * 5], [0, 1, j * 8]]), (GW, GH)) / 8            # ile dymu leży od strony światła
        h = blur(np.minimum(ro, 1) * .5 + .34 * k1 * rz + .08 * k2 * rz, 5.2); gx, gy = np.gradient(h, axis=1), np.gradient(h, axis=0); nz = 1 / np.sqrt(1 + (gx * gx + gy * gy) * 900); lam = np.clip((1.15 * gx * .55 + gy * .72) * 32 * nz + .38 * nz, 0, 1)
        form = np.clip((b['nx'] - .5) * -1.1 + (b['ny'] - .5) * 1.3, -.6, .8) * blur(b['cape'] * .8 + b['cloth'] * .15, 5); form = blur(np.float32(form), 13)            # ślad ramion i kaptura pod dymem
        dk = np.clip(s.K / np.maximum(s.D, .05), 0, 1) * sm(.1, .5, D)
        t = .10 + .78 * lam * np.exp(-cien * .9) + .20 * np.exp(-cien * 2.2) + .80 * (gz - .45) + .22 * form - .50 * dk - .20 * gest * (1 - lam)
        lit = b['lit']; bl = np.clip(blur(lit, 60) * 11 + blur(lit, 18) * 2.2, 0, 1.4) * (.35 + .9 * gz) * (1 - .45 * dk) * b['dim'] + s.B * 1.3
        ramp = lambda R, v: np.stack([np.interp(np.clip(v, 0, 1) * (len(R) - 1), range(len(R)), np.stack([paint.hx(c) for c in R])[:, i]) for i in range(3)], -1)
        c = ramp(L['dym'], t); w = np.clip(bl - .16, 0, 1)[..., None]; c = c * (1 - .8 * w) + ramp(L['swiatlo'], bl * .75 + (t - .35) * .5) * .8 * w; return al, c

    def klatka(s, i, faza, ex):
        b = s.buf(s.name, i)
        if 'lit' not in b: g = np.isin(b['m'], (8, 9)) * 1.; b['lit'] = cv2.resize(g.astype(np.float32), (GW, GH))
        al, c = s.rysuj(b, faza, ex); al, c = blur(al, .8)[::Z, ::Z], blur(np.float32(c), .8)[::Z, ::Z]
        A = b['rgba'].astype(np.float32); m, z, so = b['m'], b['z'], b['rgba'][..., 3] > 0; rgb = A[..., :3]; o, a = c, al
        back = so & (z < -1); front = so & ~back & (m != 12); cl = so & (m == 12)
        over = al * .80; o = np.where(back[..., None], rgb * (1 - over[..., None]) + c * over[..., None], o); a = np.where(back, 1, a)     # zębatki za dymem
        ka = sm(.30, .62, b['au']) * cl; na = ka + a * (1 - ka); o = (rgb * ka[..., None] + o * (a * (1 - ka))[..., None]) / np.maximum(na, 1e-3)[..., None]; a = np.where(ka > .97, 1, np.where(a >= 1, 1, np.minimum(na, .97)))
        tusz = (cv2.dilate(np.uint8(front), np.ones((3, 3), np.uint8)) > 0) & ~front; o = np.where(tusz[..., None], paint.hx(LOOK['ink']), o); a = np.where(tusz, 1, a)
        o = np.where(front[..., None], rgb, o); a = np.where(front, 1, a); a = np.where(a < .02, 0, a)
        out = np.dstack([np.clip(o, 0, 255), a * 255]); return np.uint8(np.round(out))

    def graj(s):
        t = s.t; n = t['n']; okres = n / t['fps']; w = WIATR[s.name]; g = 2 if t['loop'] else 1; s.krok = (w[0] * Z * okres / g, -w[1] * Z * okres / g); s.start(); out = []; s.obieg = TW = 2 if t['loop'] else 1      # szum: 2 obiegi na okres pętli
        if t['loop']:
            for r in range(3):
                for i in range(n):
                    s.krokuj(s.buf(s.name, i), TAU * i / n, i / n * TW, {})
                    if r == 2: out.append(s.klatka(i, i / n * TW, {}))
        else:
            for i in range(-14, n):
                ex = EX[s.name](max(i, -1), s); s.krokuj(s.buf(s.name, max(i, 0)), i / n * TAU, i / n, ex if i >= 0 else {})
                if i >= 0: out.append(s.klatka(i, i / n, ex))
        return out


def od(cx, cy, sila, r):
    """Podmuch od punktu (px siatki)."""
    dx, dy = XX - cx, YY - cy; d = np.hypot(dx, dy) + 1; k = sila * np.exp(-(d / r) ** 2) * np.minimum(d / 60, 1); return dx / d * k, dy / d * k


def _atak(i, s):
    if 7 <= i <= 10: a, b = od(320 * Z, 170 * Z, 0, 1); k = {7: -200, 8: 700, 9: 1100, 10: 300}[i] * np.exp(-((YY - 180 * Z) / 170) ** 2); return {'v': (a + k, b), 'zycie': .6}
    return {}


def _cios(i, s):
    if i < 0: return {}
    k = [1500, 1100, 500, 60, -330, -520, -420, -150][i]; return {'v': od(285 * Z, 150 * Z, k, 330), 'src': [.25, .1, .12, .3, .55, .8, 1, 1][i], 'zycie': [.35, .3, .3, .4, .6, .7, .7, .7][i], 'gryz': [1.2, 1.35, 1.35, 1.25, 1.1, 1, 1, 1][i], 'wir': 80, 'doplyw': 5. if i < 4 else 16.}


def _smierc(i, s):
    u = max(0, i) / 23; k = 500 * max(0, 1 - i / 3); return {'v': od(285 * Z, 190 * Z, k + 50 * u, 420), 'src': float(1 - sm(.2, .8, u)), 'zycie': 1.15 - .45 * u, 'gryz': 1 + .25 * u, 'wir': 46 + 40 * u}


EX = {'attack': _atak, 'hit': _cios, 'die': _smierc}; LOOK = json.load(open(HERE + '/look.json'))
if __name__ == '__main__':
    O = os.path.abspath(sys.argv[1]); os.makedirs(O + '/kl', exist_ok=True)
    for name in sys.argv[2:] or T:
        K = Dym(O, name).graj(); t = np.concatenate([paint.unshade(k) for k in K], 1); Image.fromarray(t).save(f'{O}/{ID}_{name}.png')
        for i, k in enumerate(K): Image.fromarray(k).save(f'{O}/kl/{name}_{i:02d}.png')
        d = [np.abs(K[i].astype(int) - K[i - 1]).mean() for i in range(len(K))]; print(name, 'zmiana klatka→klatka (0 = zamknięcie pętli):', ' '.join(f'{x:.1f}' for x in d), flush=True)
