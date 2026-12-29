#!/usr/bin/env python3
"""Farba „kreską małych demonów” w barwach ilustracji (potok z overtime_v4): płaskie plamy pędzla przyklejone do ciała (układ spoczynkowy), światło z góry-lewej,
nierówny tusz 1–3 px w szczelinach i od strony cienia, detal co 1 px pliku, ledwo widoczne ziarno.
python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> 544×460, stopy (272, 424); gra.png: jasność pod creature.gdshader, bez konturu"""
import ctypes, hashlib, json, os, subprocess, sys, tempfile
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); FH, FW = 460, 544
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32)
G = np.random.default_rng(7).random((512, 512)).astype(np.float32)


def _lib():
    p = os.path.join(tempfile.gettempdir(), f'farba_{hashlib.md5(open(HERE + "/farba.c", "rb").read()).hexdigest()[:10]}.so')
    if not os.path.exists(p): subprocess.run(['gcc', '-O3', '-march=native', '-shared', '-fPIC', '-o', f'{p}.{os.getpid()}', HERE + '/farba.c', '-lm'], check=True); os.replace(f'{p}.{os.getpid()}', p)
    return ctypes.CDLL(p)


C_ = _lib(); ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p); flo = lambda a, sh: np.ascontiguousarray(np.broadcast_to(np.asarray(a, np.float32), sh))


def vn(x, y, seed=0):
    """Gładki szum (farba.c)."""
    sh = np.broadcast_shapes(np.shape(x), np.shape(y)); x, y, o = flo(x, sh), flo(y, sh), np.empty(sh, np.float32); C_.vn(ptr(G), ptr(x), ptr(y), ctypes.c_float(seed), ctypes.c_int64(o.size), ptr(o)); return o


def shift(a, dy, dx, fill):
    o = np.full_like(a, fill); h, w = a.shape[:2]; o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]; return o


def dabs(t, x, y, part, ok, size, seed):
    """Średni ton w nieregularnej plamie (komórka w układzie ciała), osobno dla każdej części (farba.c)."""
    sh = t.shape; t, x, y, p, k, o = flo(t, sh), flo(x, sh), flo(y, sh), part.astype(np.int64), ok.astype(np.uint8), np.empty(sh, np.float32); C_.dabs(ptr(G), ptr(t), ptr(x), ptr(y), ptr(p), ptr(k), ctypes.c_float(size), seed, ctypes.c_int64(o.size), ptr(o)); return o


def load(pre):
    b = np.fromfile(pre + '.f32', np.float32).reshape(FH, FW, 13); pt = np.round(b[..., 12]).astype(int); return [b[..., :4].copy(), b[..., 4:8].copy(), b[..., 8:12].copy()], pt, pt > 0


def flask(gx, gy, Q, C):
    """Wnętrze kolby w układzie szkła (−1…1): kopuła, lustro z ciemnym pasem i sączącą się strugą, jasny kłąb nad cieczą, osad na dnie."""
    h, w = gx.shape; o = np.zeros((h, w, 3), np.float32); R = np.hypot(gx, gy); pick = lambda ramp, v: np.stack([hx(x) for x in ramp])[np.clip((np.nan_to_num(v) * len(ramp)).astype(int), 0, len(ramp) - 1)]
    n1, n2 = vn(gx * 4.5, gy * 4.5, 51), vn(gx * 11, gy * 11, 52); ph = Q['ph']
    v = .34 + .30 * (n1 - .5) + .22 * (n2 - .5) + .26 * np.clip(-gy, 0, 1) - .25 * np.clip(gx, 0, 1) * (gy > -.3); o[:] = pick(C['in'], v)
    ring = .48 - .10 * gx ** 2 - .06 * gx; up = gy > ring; o[up] = pick(C['up'], .40 + .5 * (n1 - .5) + .3 * (n2 - .5) + .35 * (-gx * .6 + gy * .5 - .2))[up]     # kopuła nad lejkiem
    band = (gy <= ring) & (gy > ring - .17 + .03 * (n1 - .5)); o[band] = pick(C['band'], n1)[band]
    top = -.78 + 1.3 * Q['level'] + Q['slosh'] * gx + .025 * np.sin(gx * 7 + ph * 2) + .05 * (n2 - .5); cx = -.06; dx = np.abs(gx - cx)
    glow = Q['light'] * (np.exp(-(dx / .55) ** 2) * np.clip(1 - (gy - top) / (.42 + .2 * Q['stir'] * n1), 0, 1) * (gy > top)); v = glow * 1.15 + .35 * (n2 - .5) + .2 * (n1 - .5); k = (gy > top) & ~up & ~band & (v > .22); o[k] = pick(C['liq'], np.clip((v - .22) * 1.15, 0, .99))[k]
    dip = np.minimum(top - .20, -.56) - .10 * (n1 - .5); k = (gy <= top) & (gy > dip); o[k] = pick(C['liq'], .52 * Q['light'] + .3 - .75 * np.abs(gx + .05) + .5 * (n2 - .5))[k]
    k = gy <= dip; o[k] = pick(C['dreg'], .5 + .5 * (n1 - .5) + .4 * (n2 - .5) - .35 * gx + .5 * (gy + .75))[k]
    if Q['boil'] > 0:                                                                       # bąble: jasny brzeg, ciemny środek
        for i in range(int(3 + 14 * Q['boil'])):
            a, b, e = G[i, 3], G[i, 9], G[i, 17]; u = (b + ph / 6.28319 * (1 + i % 2)) % 1; bx, by, br = -.6 + 1.1 * a + .03 * np.sin(ph * 2 + i), dip * 0 - .80 + u * (.80 + 1.3 * Q['level'] - .78 + .1), .035 + .045 * e; d = np.hypot((gx - bx), (gy - by) * 1.32); f = (gy < top + .04) & ~band
            o[(d < br) & f] = hx(C['liq'][3]); o[(d < br * .55) & f] = hx(C['liq'][1])
    fl = Q['flow']                                                                           # struga w kolbie: kropla przy lustrze, nić, rozbryzg
    if fl > .02:
        wd = (.022 + .012 * np.sin(gy * 14 + ph * 3) + .075 * np.exp(-((gy - ring + .10) / .07) ** 2) + .10 * np.exp(-((gy - top) / .13) ** 2)) * fl; k = (dx < wd + .012) & (gy < ring) & (gy > top - .02); o[k] = pick(C['liq'], .62 + .35 * (n2 - .5) + .3 * (gx < cx))[k]
    k = np.abs(gy - ring) < .022 + .012 * n1; o[k] = pick([C['in'][4], C['rim'], C['liq'][3]], .45 + .7 * (n2 - .5) + .4 * np.exp(-(dx / .4) ** 2))[k]
    e = R > .93; o[e] = pick([C['band'][1], C['in'][3], C['rim']], .40 + .5 * (gx * .75 + gy * .45) + .5 * (n2 - .5))[e]                           # brzeg szkła
    k = (R > .80) & (R < .86) & (gx > .35) & (n1 > .30) & (gy > -.6); o[k] = o[k] * .55 + hx(C['rim']) * .45
    if Q.get('crack', 0) > 0:                                                                # śmierć: szkło pęka od środka
        kx, ky = gx - .1, gy - .05; r = np.hypot(kx, ky); a = np.arctan2(ky, kx) * 1.75 + .55 * vn(kx * 2.6 + 5, ky * 2.6 + 5, 71) + .10 * vn(kx * 9, ky * 9, 72); ray = np.abs(a - np.floor(a) - .5) * r
        net = np.abs(vn(kx * 4.2 + 9, ky * 4.2 + 9, 73) - .5) * .35; k = (np.minimum(ray, net + .012) < .017) & (r < Q['crack'] * 1.5); o[shift(k, 1, 1, False)] = hx(C['band'][0]); o[k] = hx(C['shine'])
    k = np.hypot((gx + .30) / .17, (gy - .76) / .075) + .5 * (n2 - .5) < 1; o[k] = hx(C['shine']); k2 = np.hypot((gx + .30) / .30, (gy - .74) / .15) + .6 * (n2 - .5) < 1; o[k2 & ~k] = hx(C['up'][3]) * .6 + hx(C['shine']) * .4
    k = (np.abs(R - .84) < .035) & (gx < -.45) & (gy > -.15) & (gy < .42) & (n1 > .35); o[k] = hx(C['up'][3])
    return o


FL = ['level', 'slosh', 'ph', 'boil', 'flow', 'pulse', 'light', 'stir', 'crack']


def paint(pre, glass=None):
    L = json.load(open(f'{HERE}/look.json')); (n, r, c), part, ok = load(pre); Q = dict(zip(FL, np.fromfile(pre + '_3.f32', np.float32))); m = np.where(ok, np.round(n[..., 3]).astype(int), 0); z = np.where(ok, r[..., 2], -9.).astype(np.float32)
    rx, ry, s, q, u = r[..., 0] * 32, r[..., 1] * 32, c[..., 0] * 32, c[..., 1] * 32, c[..., 2]; own = m >= 13; rx, ry = np.where(own, s, rx), np.where(own, q, ry); h, w = ok.shape; yy, xx = np.mgrid[0:h, 0:w]; cloth = np.isin(m, L['cloth'])
    for i in range(3): n[..., i] = np.where(ok, n[..., i], 0)
    lam = np.clip(n[..., 0] * -.55 + n[..., 1] * .62 + n[..., 2] * .55, 0, 1)
    sh = np.zeros((h, w), np.float32)                                                      # cień rzucony: marsz po głębi w stronę światła
    for k in range(2, 26, 2): sh = np.maximum(sh, np.clip((shift(z, k, int(k * .7), -9.) - z - k * .012) * 5, 0, 1) * (1 - k / 34))
    ao = np.zeros((h, w), np.float32)
    for R in (3, 7, 14): zz = np.where(ok, z, np.nan); f = np.where(ok, z, -2.5); ao += np.clip((cv2.GaussianBlur(f.astype(np.float32), (0, 0), R) - z) * .9, 0, 1) / 3
    streak = .6 * vn(s / 40, q / 10, 3) + .4 * vn(s / 22, q / 4.5, 4)                      # włókna materii wzdłuż płata
    t = .10 + .62 * lam * (1 - .62 * sh) + .16 * (1 - ao) - .34 * ao; t = np.where(cloth, t + (streak - .5) * .30 - .13 * np.clip(u - .35, 0, 1), t)
    t = np.where(m == 8, t + np.where((s % 5.2) < 1.5, -.22, .03), t)                       # wąż: karby
    t = np.where(m == 10, t * .5 + .30 + .12 * np.sin(s * .5 - Q['ph'] * 6 + 5 * vn(q / 2, s / 30, 31)), t); t = np.where(m == 7, t * .8 + .12 + (vn(rx / 5, ry / 3, 19) - .5) * .3, t); t = np.where(cloth, t + (vn(rx / 26, ry / 40, 61) - .5) * .22, t)
    t = np.where(m == 13, .36 + .30 * (vn(rx / 7, ry / 7, 77) - .5) - .012 * q, t); t = np.where(m == 16, .40 + .5 * (vn(rx / 26, ry / 9, 78) - .5) - .22 * (u > .86) + .42 * ((vn(rx / 30, ry / 5, 79) > .66) & (u < .8)), t)
    big = dabs(t, rx, ry, part, ok, 14, 11); sm = dabs(t, rx, ry, part, ok, 6, 23); d = np.where(cloth, .50 * big + .36 * sm + .14 * t, .25 * big + .30 * sm + .45 * t) + (vn(rx / 9, ry / 9, 6) - .5) * .09
    # zielone światło z kolby na brzegach szaty
    gl = (m == 9) * np.clip((-c[..., 1] / 2.34 - .1) * 1.6, 0, 1) * Q['light']; H8 = cv2.GaussianBlur(gl.astype(np.float32), (0, 0), 10) * 1.5; H8 = dabs(H8 * (.35 + .9 * lam) * (1 - .4 * ao), rx, ry, part, ok, 6, 41)
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .16) / .66 * 5).astype(int), 0, 4)][g]
    lit = np.isin(m, (1, 2, 3)) & (H8 > .16); lv = np.clip((H8 - .12) / .45, 0, 1)[..., None]; img[lit] = (img * (1 - .60 * np.round(lv * 3) / 3) + hx(L['glow']) * .60 * np.round(lv * 3) / 3)[lit]
    g = m == 9
    if g.any(): img[g] = flask(c[..., 0] / 1.768, c[..., 1] / 2.34, Q, L['glass'])[g]
    # brudnoróżowy brzeg (poświata za plecami z ilustracji), przerywany
    out = ~ok; up = (shift(out, 1, 0, True) | shift(out, 0, 1, True) | shift(out, 1, 1, True)); up2 = up | shift(up, 1, 1, False); on = vn(rx / 13, ry / 13, 9)
    rim = ok & np.isin(m, (1, 2, 3)) & ((up2 & (on > .60)) | (up & (on > .36))); img[rim] = np.where((on > .68)[..., None], hx(L['rim'][0]), np.where((m == 3)[..., None], hx(L['rim'][2]), hx(L['rim'][1])))[rim]
    # tusz: skok głębi (rysuje dalsza część), od strony cienia grubszy
    ink = np.zeros((h, w), bool); soft = ink.copy(); wob = vn(rx / 6, ry / 6, 15)
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn, mn = shift(z, dy, dx, -9.), shift(part, dy, dx, 0), shift(m, dy, dx, 0); e = ok & (pn != part) & (pn > 0) & (zn - z > .05); e &= (wob > (.0, .18, .45, .66)[th]); both = cloth & np.isin(mn, L['cloth'])
        fine = np.isin(m, (10, 13, 15, 16)); ink |= e & ~fine & (~both | (zn - z > .22)); soft |= e & ~fine & both
    soft |= cloth & (m != 4) & (streak < .23) & (wob > .35) & (u > .12); soft &= ~ink
    dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); ink |= ok & cloth & dn & (wob > .5)
    img[soft & (m != 4)] = hx(L['soft']); img[ink & (m != 4)] = hx(L['ink'])
    img += ((G[(ry.astype(int)) % 512, rx.astype(int) % 512] - .5) * 7)[..., None] * (m != 4)[..., None]
    cn, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8); al = ok & (st[lab, cv2.CC_STAT_AREA] >= 14)
    ho, hl, hs, _ = cv2.connectedComponentsWithStats((~al).astype(np.uint8), connectivity=4)               # dziurki mniejsze niż kontur = tusz
    k = ~al & (hs[hl, cv2.CC_STAT_AREA] < 22); al[k] = True; img[k] = hx(L['ink'])
    if glass is not None: glass.update(gx=c[..., 0] / 1.768, gy=c[..., 1] / 2.34 - Q['slosh'] * c[..., 0] / 1.768, on=(m == 9) & al & ~ink)   # dla mapa.py
    o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.clip(img, 0, 255); o[..., 3] = al * 255; o[~al] = 0; return o


def unshade(o):
    """Barwa na ekranie -> barwa w pliku gry (odwrotność shaders/creature.gdshader dla bossa)."""
    C = json.load(open(f'{HERE}/../../../../../data/balance.json'))['ui']['creature_look']; o = o.copy()
    o[..., :3] = np.round(np.clip(o[..., :3] / 255 / C['boss_gain'], 0, 1) ** (1 / C['boss_gamma']) * 255); return o


if __name__ == '__main__':
    pre, out, game = sys.argv[1:]; o = paint(pre); Image.fromarray(o).save(out); Image.fromarray(unshade(o)).save(game)
