#!/usr/bin/env python3
"""Bufory bryły z render.mjs -> klatki malowane pędzlem (RGBA, połowa rozdzielczości bufora).
python3 paint.py <katalog bossa> <raw> <wyniki> [taśma:klatka ...]   ok. 4 s na klatkę; bez renderu, więc kolory i mgłę stroi się tu."""
import sys, os, json, numpy as np, cv2
from multiprocessing import Pool
from numba import njit
from PIL import Image
cv2.setNumThreads(1)
c = lambda v: np.array(v, np.float32)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
gb = lambda a, s: cv2.GaussianBlur(a, (0, 0), max(.3, s))


def noise(X, Y, s, seed, oct=4):
    """Szum w jednostkach postaci – ten sam w każdej klatce, więc farba nie pływa."""
    X, Y = np.float32(X), np.float32(Y); g = np.random.default_rng(seed).random((256, 256)).astype(np.float32); o = np.zeros(X.shape, np.float32); a = 1; t = 0
    for k in range(oct):
        f = 2**k / s; o += a * cv2.remap(g, np.float32((X * f + 300 + k * 17.3) % 254), np.float32((Y * f + 300 + k * 9.1) % 254), cv2.INTER_LINEAR); t += a; a *= .5
    return o / t


@njit(cache=True)
def strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed, op):
    np.random.seed(seed); h, w, ch = cv.shape; th, tw = tex.shape; r = np.zeros(4)
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i]); ty = np.random.randint(th); tx = np.random.randint(tw)
        if ref[y, x, 3] < .01 and cv[y, x, 3] < .01: continue
        a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .16; hue = jit[i, 4] * .018 * ref[y, x, 3]
        r[0] = ref[y, x, 0] * k + hue; r[1] = ref[y, x, 1] * k; r[2] = ref[y, x, 2] * k - hue; r[3] = ref[y, x, 3]
        cu = jit[i, 5] * .30 / l
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8); m = m * op * min(1., max(0., t * 1.9 + du * .9 - .55)); s = 1 + (t - .5) * .18
                for j in range(3): cv[q, p, j] += (r[j] * s - cv[q, p, j]) * m
                cv[q, p, 3] += (r[3] - cv[q, p, 3]) * m


BR = [(15, 46, 9, 0, .9), (8.5, 28, 5.4, .02, .9), (5, 18, 3.5, .04, .88), (3, 11, 2.4, .09, .8)]
_t = cv2.GaussianBlur(np.random.default_rng(3).random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7); TEX = np.clip((_t - _t.mean()) / _t.std() * .24 + .5, 0, 1)


def brush(src, X, Y, seed=11):
    """Całość z pociągnięć wzdłuż form (jak plansze bossów, roj_25_12/bosscard_postacie/farba.py)."""
    H, W = src.shape[:2]; rs = np.random.default_rng(seed); f = src[..., :3].mean(2) + src[..., 3] * .12; gr = gb(f, 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
    J = [gb(q, 6) for q in (gx * gx, gy * gy, gx * gy)]; base = (noise(X, Y, 3., 12) - .5) * 3.2; bw = 1.2e-4
    ang = .5 * np.arctan2(-2 * J[2] + bw * np.sin(2 * base), (J[1] - J[0]) + bw * np.cos(2 * base)).astype(np.float32); cvs = gb(src, 9).copy()
    for i, (wd, ln, step, thr, op) in enumerate(BR):
        ref = gb(src, wd * .34); err = gb(np.abs(cvs - ref).sum(2) / (ref[..., :3].mean(2) * 2.2 + .15), wd * .4)
        a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step)); px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        o = rs.permutation(a.size); jit = np.clip(rs.normal(0, .33, (a.size, 6)), -.65, .65); jit[:, 0] *= .5; keep = err[py.astype(int), px.astype(int)][o] > thr; o = o[keep]
        strokes(cvs, ref.astype(np.float32), ang, px[o], py[o], float(ln), float(wd), jit[o], TEX, seed + i, op)
    return cvs


def ramp(r, t):
    r = np.array(r, np.float32); k = np.linspace(0, 1, len(r)); return np.stack([np.interp(t, k, r[:, i]) for i in range(3)], -1).astype(np.float32)


def frame(job):
    boss, raw, out, name, i = job; L = json.load(open(f'{boss}/look.json')); M = json.load(open(f'{raw}/meta.json')); T = next(t for t in M['tapes'] if t['name'] == name); inf = T['info'][i]
    v, S = T['view'], M['px']; W, H = round((v[2] - v[0]) * S), round((v[3] - v[1]) * S)
    n, m, e = (np.fromfile(f'{raw}/{name}_{i}_{k}.f32', np.float32).reshape(H, W, 4)[::-1].copy() for k in range(3))
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); X = xx / S + v[0]; Y = v[3] - yy / S; a = n[..., 3]; ph = inf['ph']; ga, gc = inf['glow']
    blob = lambda x, y, rx, ry: np.exp(-(((X - x) / rx)**2 + ((Y - y) / ry)**2))
    # ton: światło z góry-lewej + zagłębienia + jasne smugi na grzbietach fałd
    mt = np.round(m[..., 2]).astype(int); ao, key = m[..., 0], m[..., 1]; soft = gb(a, 3)
    nx, ny = (gb(n[..., k] * a, 4) / np.maximum(gb(a, 4), .05) for k in (0, 1)); ridge = np.clip((cv2.Sobel(nx, cv2.CV_32F, 1, 0) - cv2.Sobel(ny, cv2.CV_32F, 0, 1)) * 4.2, -1, 1) * ss(.85, 1, soft)
    nz = noise(X, Y, 1.3, 5); dry = noise(X * .6 + Y * .2, Y * .18, .10, 8, 3)
    t = .02 + .24 * ao * (.6 + .4 * n[..., 1]) + .40 * key * (.35 + .65 * ao) + .13 * np.maximum(ridge, 0) - .15 * np.maximum(-ridge, 0) + (nz - .5) * .34 + (dry - .5) * .12
    t += .17 * ss(3.5, 8.5, Y) - .07; t = np.where(mt >= 5, np.where(mt == 7, t + .1, 0), t)
    glass = e[..., 2] * ga + e[..., 3] * gc * (.55 + .55 * nz + .5 * blob(inf['b'][0], inf['b'][1], .30, .42)); t = np.where((mt == 5) | (mt == 6), .12 + glass * .66, t); t = np.clip(t, 0, 1)
    q = t * 7 + (dry - .5) * .5; f = np.floor(q); t = t * .45 + (f + ss(.3, .7, q - f)) / 7 * .55      # plamy zamiast gładkich przejść
    img = np.zeros((H, W, 3), np.float32)
    for k, nm in L['mat'].items(): z = mt == int(k); img[z] = ramp(L['ramp'][nm], t[z])
    img *= 1 - ss(.35, .75, 1 - ao)[..., None] * .35 * (mt < 5)[..., None]
    st = np.clip(ridge * 1.5 - .40 + (nz - .5) * 1.8 + (dry - .5) * .7, 0, 1) * (mt == 1) * (.35 + .65 * key) * ss(1.2, 4.5, Y); img += (c(L['streak']) - img) * (st * .48)[..., None]
    la = (e[..., 0] * ga * L['power'][0])[..., None] * c(L['light_a']) + (e[..., 1] * gc * L['power'][1])[..., None] * c(L['light_b']); img += la * (.30 + img * 1.5) * (mt < 5)[..., None] * np.where(mt == 2, .45, 1)[..., None]
    lum = img.mean(2); edge = np.clip(gb(lum, 5) - lum, 0, 1); img *= (1 - np.clip(edge * 1.2, 0, .3))[..., None]
    # mgła: dół szaty rozpływa się, kłęby pod nią; `fade` = rozpad przy śmierci
    fade = inf['fade']; dr = np.array([np.cos(ph), np.sin(ph)]) * .55; roll = noise(X * .55 + dr[0] + inf['trail'] * .3, Y + dr[1], 1.0, 21); r2 = noise(X * .8 - dr[1], Y * 1.1 + dr[0], .55, 22)
    lo, hi = L['mist_y']; melt = ss(lo - .6, hi, Y + (roll - .5) * 5.2 + (r2 - .5) * 1.4); a2 = a * melt
    img = img * (.55 + .45 * melt)[..., None] + c(L['mist']) * (.45 * (1 - melt))[..., None]
    if fade: d = ss(fade * 1.25 - .28, fade * 1.25 + .04, noise(X * 1.1, Y * .7, 1.3, 33) * .8 + .1 + (10 - Y) * .012); a2 = a2 * d; img = img * (.6 + .4 * d)[..., None]
    p = np.dstack([img * a2[..., None], a2])
    cx = -.5 - inf['trail'] * .55; den = blob(cx, .75, 3.5 + inf['trail'] * .4, 1.5) * 1.3 + (.95 * blob(cx * .6, 3.4 - 1.2 * fade, 2.2, 3.4 - 1.4 * fade) * ss(0, .4, fade)) * ss(1.05, .8, fade); mist = np.clip(ss(.30, .72, roll * .65 + r2 * .35) * den, 0, 1) * (.72 if fade < .9 else .5)
    sh = np.clip(.5 + (roll - np.roll(roll, (-14, -8), (0, 1))) * 5, 0, 1)[..., None]; mc = c(L['mist_dark']) * (1 - sh) + c(L['mist']) * sh
    near = (blob(*inf['a'], 3.2, 2.6) * ga * .55 + blob(*inf['b'], 2.2, 2.6) * gc * .35)[..., None]; mc = mc + c(L['light_a']) * near * .45
    front = mist * ss(2.6, .2, Y + (r2 - .5) * 2)                                 # przed szatą tylko niski kłąb
    p = np.dstack([mc * mist[..., None], mist]) * (1 - p[..., 3:4]) + p; f1 = (front * .75)[..., None]; p = np.dstack([mc, np.ones((H, W), np.float32)]) * f1 + p * (1 - f1)
    # cios: łuk i wybuch zielonego ognia przy latarni
    b = inf['burst']; em = c(L['light_a']); hot = c([.86, 1., .72])
    if b:
        x0, y0 = inf['a']; th = np.arctan2(Y - y0, X - x0); rr = np.hypot(X - x0, (Y - y0) * 1.1); ray = noise(np.cos(th) * 1.2 + 9 + rr * .10, np.sin(th) * 1.2 + b - rr * .14, .42, 41, 3); R = 1.5 + 2.7 * b * ray
        fl = ss(R, R * .15, rr) * b * (.7 + .6 * roll) * (1 - .75 * a * ((mt == 4) | (mt == 5))); col = em * (1 - ss(.5, 1, fl))[..., None] + hot * ss(.5, 1, fl)[..., None]; fl = np.clip(fl * 1.1, 0, .92)[..., None]; p = np.dstack([col, np.ones((H, W), np.float32)]) * fl + p * (1 - fl)
    p = np.clip(p, 0, 1).astype(np.float32)
    dx, dy = (noise(X, Y, .9, 51) - .5) * 9, (noise(X, Y, .9, 52) - .5) * 9; p = cv2.remap(p, xx + dx, yy + dy, cv2.INTER_LINEAR)      # ręka, nie linijka
    s = brush(p, X, Y); det = np.clip(gb(((mt >= 3) * a2).astype(np.float32), 2) * .34 + .06, 0, 1)[..., None]; s = s * (1 - det) + p * det
    g = gb(e[..., 2] * ga * (mt == 5) + e[..., 3] * gc, 10) * .30 + gb(e[..., 2] * ga * (mt == 5) + 1.4 * e[..., 3] * gc, 42) * .55 + b * .30 * blob(*inf['a'], 2.6, 2.4); g = (g * (1 - fade))[..., None]      # poświata
    s[..., :3] += em * g * .55; s[..., 3] = np.maximum(s[..., 3], np.clip(g[..., 0] * .55, 0, .5)); ex = np.minimum(xx, W - 1 - xx); s *= (ss(0, 34, np.minimum(yy, H - 1 - yy)) * ss(6, np.where(Y < 3, 150, 60), ex))[..., None]     # mgła gaśnie przed brzegiem kadru
    o = cv2.resize(np.clip(s, 0, 1), (W // 2, H // 2), interpolation=cv2.INTER_AREA); al = np.clip((o[..., 3:] - .02) / .95, 0, 1); rgb = np.clip(o[..., :3] / np.maximum(o[..., 3:], .01), 0, 1)
    Image.fromarray((np.dstack([rgb, al]) * 255).round().astype(np.uint8)).save(f'{out}/{name}_{i:02d}.png'); return f'{name} {i}'


if __name__ == '__main__':
    boss, raw, out, *only = sys.argv[1:]; os.makedirs(out, exist_ok=True); M = json.load(open(f'{raw}/meta.json'))
    jobs = [(j.split(':')[0], int(j.split(':')[1])) for j in only] or [(t['name'], i) for t in M['tapes'] for i in range(t['frames'])]
    with Pool(3) as P:
        for r in P.imap(frame, [(boss, raw, out, *j) for j in jobs]): print(r, flush=True)
