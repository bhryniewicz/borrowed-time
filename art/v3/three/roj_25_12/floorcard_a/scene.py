#!/usr/bin/env python3
"""Podmalówka: sklepienie lochu nad schodami w dół (sphere tracing w numba, osobne warstwy światła).
python3 scene.py <katalog roboczy> [skala]  ->  scene.npz (kanały: 0 światło, 1 otoczenie, 2 głębia, 3-5 normalna, 6 materiał, 7-9 punkt, 10 ao, 11 mgła, 12 odbicie)"""
import sys
import numpy as np
from numba import njit, prange
OUT = sys.argv[1]; S = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
W, H = round(1920 * S), round(1080 * S)
F, HZ = 1150.0, 430.0                       # ogniskowa i horyzont w px planszy (przesunięty obiektyw: piony są pionowe)
EY, EZ = 2.6, 6.0                           # oko
HW, YS, R, BAY, ZW = 7.4, 2.7, 9.6, 6.0, -11.0   # pół szerokości, wezgłowie łuku, promień, przęsło, ściana końcowa
SX, Z0, RUN, RISE, N = 2.9, 3.2, .93, .31, 14    # schody
PX, PB, PS, PR = 1.95, -4.36, -3.6, 2.5     # portal: pół szer., próg, wezgłowie, promień
LX, LY, LZ = 0.0, -2.3, -13.6               # jedyne światło: w korytarzu za portalem


@njit(cache=True, fastmath=True)
def arch(x, y, w, ys, r):                   # >0 wewnątrz ostrołuku
    ax = abs(x)
    if y < ys: return w - ax
    return r - np.hypot(ax + r - w, y - ys)


@njit(cache=True, fastmath=True)
def box(x, y, z, a, b, c):
    qx, qy, qz = abs(x) - a, abs(y) - b, abs(z) - c
    return np.sqrt(max(qx, 0.) ** 2 + max(qy, 0.) ** 2 + max(qz, 0.) ** 2) + min(max(qx, qy, qz), 0.)


@njit(cache=True, fastmath=True)
def chain(x, y, z, cx, cz, y0, y1):
    dx, dz = x - cx - .05 * np.sin(y * 1.3 + cx), z - cz
    if dx * dx + dz * dz > .25: return np.sqrt(dx * dx + dz * dz) - .2
    p = .36; k = np.floor(y / p); ly = y - (k + .5) * p
    if int(k) % 2: dx, dz = dz, dx
    q = max(abs(ly) - .11, 0.); d = np.hypot(np.hypot(dx, q) - .10, dz) - .032
    ly2 = p - abs(ly); q2 = max(ly2 - .11, 0.); d = min(d, np.hypot(np.hypot(dz, q2) - .10, dx) - .032)
    return max(d, y0 - y, y - y1)


@njit(cache=True, fastmath=True)
def scene(x, y, z):
    """odległość, materiał: 0 sklepienie/ściana 1 żebro 2 filar 3 posadzka 4 schody 5 murek 6 portal 7 żelazo"""
    ax = abs(x); zc = z - (np.floor((z + 11.) / BAY + .5) * BAY - 11.)          # granice przęseł: -11, -5, 1, 7
    zm = BAY * .5 - abs(zc)                 # odległość od środka przęsła
    dl = arch(ax, y, HW, YS, R)
    dc = min(arch(zm, y, BAY * .5 - .25, YS + .5, 4.3), HW + 1.5 - ax)
    d = max(dl, dc); m = 0
    q = np.sqrt((dl - dc) ** 2 * .5 + max(dl, dc) ** 2) - .20        # żebra krzyżowe
    if y > YS + .3 and q < d: d = q; m = 1
    q = max(dl - .42, abs(zc) - .34); q = max(q, YS - y)             # gurty
    q2 = max(dl - .60, abs(zc) - .17, YS - y); q = min(q, q2)
    if q < d: d = q; m = 1
    # filary: pęk służek, baza, głowica
    px = ax - HW - .1; rr = np.hypot(px, zc)
    q = rr - .46; q = min(q, np.hypot(px + .52, zc) - .19, np.hypot(px + .30, abs(zc) - .42) - .17)
    q = min(q, box(px, y - YS, zc, .80, .16, .72), box(px, y - YS + .30, zc, .68, .10, .60), box(px, y - .22, zc, .92, .24, .84), box(px, y - .58, zc, .76, .12, .68))
    if y < YS + .3 and q < d: d = q; m = 2
    # posadzka z wycięciem na schody
    hole = max(ax - SX, z - Z0)
    q = max(y, -hole) if y < .5 else y
    if y < 0. and hole < 0.: q = -hole
    if q < d: d = q; m = 3
    if hole < .3 and y < .6:                # stopnie
        n = np.floor((Z0 - z) / RUN); q = 9.
        for j in range(-1, 2):
            i = min(max(n + j, 0.), float(N)); top = -(i + 1.) * RISE; zf = Z0 - i * RUN; ln = RUN if i < N else 9.
            wob = .025 * np.sin(x * 2.1 + i * 1.7) + .02 * np.sin(x * 5.3 + i * 3.1) - .05 * np.exp(-(x * x) * .5)     # wydeptane
            q = min(q, box(0., y - top - wob * .8 + 2., z - (zf - ln * .5 + .03), 9., 2., ln * .5 + .03 + wob * .5) - .035)
        if q < d: d = q * .8; m = 4
    q = box(ax - SX - .22, y - .30, z - (Z0 + ZW) * .5 - .1, .20, .34, (Z0 - ZW) * .5) - .03       # murek
    q = min(q, box(ax - SX - .22, y - .68, z - (Z0 + ZW) * .5 - .1, .30, .07, (Z0 - ZW) * .5 + .05) - .02)
    pz = z + 1.6; q2 = min(box(ax - SX - .22, y - .55, pz, .19, .60, .30), box(ax - SX - .22, y - 1.2, pz, .28, .08, .38)) - .03
    q = min(q, q2, (abs(ax - SX - .22) + abs(y - 1.62) * .62 + abs(pz) - .36) * .6)
    if q < d: d = q; m = 5
    # ściana końcowa z portalem i korytarzem
    a = arch(x, y, PX, PS, PR); fr = z - ZW
    q = max(fr, -max(-a, -(z + 40.)))
    if q < d: d = q; m = 0
    for j in range(3):                       # uskoki archiwolty
        q = max(abs(a + .14 + .28 * j) - .15, fr - .52 + .17 * j, -fr - 1.)
        if q < d: d = q; m = 6
    # ślepy ostrołuk nad portalem (cicha wnęka pod tytuł)
    a2 = arch(x, y, 5.4, 1.4, 7.6); q = max(abs(a2) - .17, fr - .26, -fr - 1., .75 - y)
    if q < d: d = q; m = 6
    # krata podniesiona w portalu
    bx = x - np.floor(x / .48 + .5) * .48; e = -2.35 - .05 * np.cos(x * 4.)
    q = max(np.hypot(bx, z - ZW + .35) - .05 * min(1., max(.05, (y - e) * 4.)), e - y, -a - .1)
    q = min(q, max(max(abs(y + 1.85), abs(z - ZW + .35)) - .055, -a - .1))
    if q < d: d = q; m = 7
    q = min(chain(x, y, z, -5.6, -3.2, 2.2, 9.), chain(x, y, z, 6.1, -1.2, 3.0, 9.), chain(x, y, z, 5.2, -7.6, 1.7, 9.))
    if q < d: d = q; m = 7
    return d, m


@njit(cache=True, fastmath=True)
def shadow(x, y, z, k, LX=LX, LY=LY, LZ=LZ):
    dx, dy, dz = LX - x, LY - y, LZ - z; D = np.sqrt(dx * dx + dy * dy + dz * dz); dx /= D; dy /= D; dz /= D
    t = .05; r = 1.
    for i in range(70):
        d, _ = scene(x + dx * t, y + dy * t, z + dz * t)
        r = min(r, k * d / min(t, D - t + .3) + .0)
        if r < .005: return 0.
        t += min(max(d, .035), .9)
        if t > D - .5: break
    return max(0., min(1., r))


@njit(cache=True, parallel=True, fastmath=True)
def render(W, H, S):
    col = np.zeros((H, W, 13), np.float32)
    for j in prange(H):
        for i in range(W):
            X = ((i + .5) / S - 960.) / F; Y = (HZ - (j + .5) / S) / F; n = np.sqrt(X * X + Y * Y + 1.)
            dx, dy, dz = X / n, Y / n, -1. / n; t = .5; m = 0
            for s in range(220):
                d, m = scene(dx * t, EY + dy * t, EZ + dz * t)
                if d < .0006 * t or t > 60.: break
                t += d * .82
            x, y, z = dx * t, EY + dy * t, EZ + dz * t; e = .004
            gx = scene(x + e, y, z)[0] - scene(x - e, y, z)[0]; gy = scene(x, y + e, z)[0] - scene(x, y - e, z)[0]; gz = scene(x, y, z + e)[0] - scene(x, y, z - e)[0]
            g = np.sqrt(gx * gx + gy * gy + gz * gz) + 1e-9; gx /= g; gy /= g; gz /= g
            lx, ly, lz = LX - x, LY - y, LZ - z; D = np.sqrt(lx * lx + ly * ly + lz * lz); nl = (gx * lx + gy * ly + gz * lz) / D
            sh = shadow(x + gx * .03, y + gy * .03, z + gz * .03, 7.) if nl > -.25 else 0.
            ao = 1.
            for a in (.12, .35, .9): ao -= .28 * (a - scene(x + gx * a, y + gy * a, z + gz * a)[0]) / a
            ao = max(0., ao); wrap = max(0., nl * .85 + .15)
            col[j, i, 0] = wrap * sh / (1. + .028 * D * D); col[j, i, 1] = ao * (.45 + .30 * gy + .16 * gz - .14 * gx)
            col[j, i, 2] = t; col[j, i, 3] = gx; col[j, i, 4] = gy; col[j, i, 5] = gz; col[j, i, 6] = m
            col[j, i, 7] = x; col[j, i, 8] = y; col[j, i, 9] = z; col[j, i, 10] = ao
            bx, by, bz = -x, -.8 - y, -7. - z; B = np.sqrt(bx * bx + by * by + bz * bz); nb = (gx * bx + gy * by + gz * bz) / B    # odbicie z klatki schodowej
            if nb > 0.: col[j, i, 12] = nb * shadow(x + gx * .03, y + gy * .03, z + gz * .03, 4., 0., -.8, -7.) / (1. + .03 * B * B)
            if i % 4 == 0 and j % 4 == 0:           # światło w mgle
                v = 0.; K = 46; o = ((i * 7 + j * 13) // 4 % 16) / 16.; q = min(t, 26.)
                for s in range(K):
                    u = (s + o) / K * q; a, b, c = dx * u, EY + dy * u, EZ + dz * u; r2 = (a - LX) ** 2 + (b - LY) ** 2 + (c - LZ) ** 2
                    v += shadow(a, b, c, 14.) / (1. + .10 * r2) * q / K * (1. + .5 * np.exp(-max(b + 3.5, 0.) * .8))
                col[j, i, 11] = v
    return col


C = render(W, H, S)
np.savez(f'{OUT}/scene.npz', c=C)
