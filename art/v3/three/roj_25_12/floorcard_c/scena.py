#!/usr/bin/env python3
"""Podmalówka planszy piętra: brama kręgu i schody w dół, liczone polem odległości (numba).
python3 scena.py <bufory.npz> [skala]   – same bryły i światła; kolor, mgłę i pędzel daje maluj.py."""
import sys
import numpy as np
from numba import njit, prange
from math import sqrt, floor, cos, sin, atan2, exp

W, H = 1920, 640          # pas panoramy
F, HOR = 1060.0, 160.0    # ogniskowa, linia horyzontu (px pasa)
CAM = (0.0, 2.4, 0.0)
RISE, TREAD = 0.40, 2.0


@njit(fastmath=True)
def h3(x, y, z):
    n = sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453
    return n - floor(n)


@njit(fastmath=True)
def vn(x, y, z):
    ix, iy, iz = floor(x), floor(y), floor(z)
    f, g, h = x - ix, y - iy, z - iz
    f, g, h = f * f * (3 - 2 * f), g * g * (3 - 2 * g), h * h * (3 - 2 * h)
    r = 0.0
    for a in range(2):
        for b in range(2):
            for c in range(2):
                r += (f if a else 1 - f) * (g if b else 1 - g) * (h if c else 1 - h) * h3(ix + a, iy + b, iz + c)
    return r


@njit(fastmath=True)
def fb(x, y, z):
    return vn(x, y, z) * .55 + vn(x * 2.1 + 7, y * 2.1, z * 2.1) * .29 + vn(x * 4.7, y * 4.7 + 3, z * 4.7) * .16


@njit(fastmath=True)
def box(x, y, z, a, b, c):
    x, y, z = abs(x) - a, abs(y) - b, abs(z) - c
    o = sqrt(max(x, 0.) ** 2 + max(y, 0.) ** 2 + max(z, 0.) ** 2)
    return o + min(max(x, max(y, z)), 0.)


@njit(fastmath=True)
def arch(ax, y, w, s):
    """Ostrołuk: ujemne w środku otworu."""
    if y < s:
        return ax - w
    return sqrt((ax + .5 * w) ** 2 + (y - s) ** 2) - 1.5 * w


@njit(fastmath=True)
def stairs_y(z):
    return -RISE * floor(max(z, -3.) / TREAD)


@njit(fastmath=True)
def statue(x, y, z, side):
    """Zakapturzony strażnik; y = 0 u stóp, wysokość ok. 3.2."""
    r = sqrt(x * x + z * z)
    if r > 2.2 or y > 4.4 or y < -1.:
        return max(r - 1.6, y - 3.8, -.6 - y)
    th = atan2(x, -z)
    t = min(max(y / 2.35, 0.), 1.)
    rad = .80 - .30 * t - .10 * sin(t * 3.14) + .05 * cos(th * 9 + 2 * t) * (1 - t * .7)
    d = max(r - rad, y - 2.35, -y) * .8
    sh = sqrt((x / .68) ** 2 + ((y - 2.25) / .42) ** 2 + (z / .5) ** 2)          # barki
    d = min(d, (sh - 1) * .42)
    hy = y - 2.78
    hw = .40 - .20 * min(max(hy, 0.), 1.)                                        # kaptur ze szpicem
    hd = sqrt((x / hw) ** 2 + (hy / .66) ** 2 + ((z + .10) / .46) ** 2)
    hd = (hd - 1) * .34
    fc = (sqrt((x / .23) ** 2 + ((hy + .06) / .36) ** 2 + ((z + .52) / .34) ** 2) - 1) * .22
    d = min(d, max(hd, -fc))
    for s in (-1., 1.):                                                          # rękawy złożone na mieczu
        ux, uy, uz = x - s * .55, y - 2.05, z + .05
        vx, vy, vz = -s * .50, -.62, -.62
        k = min(max((ux * vx + uy * vy + uz * vz) / (vx * vx + vy * vy + vz * vz), 0.), 1.)
        d = min(d, (sqrt((ux - k * vx) ** 2 + (uy - k * vy) ** 2 + (uz - k * vz) ** 2) - .17 - .09 * k) * .8)
    d = min(d, box(x, y - .85, z + .84, .085, .85, .03), box(x, y - 1.62, z + .84, .34, .05, .05))
    return d


@njit(fastmath=True)
def chain(x, y, z, bot):
    """Łańcuch od góry do bot."""
    if abs(x) + abs(z) > .8:
        return max(sqrt(x * x + z * z) - .12, bot - y)
    p = .30
    k = floor(y / p)
    yy = y - (k + .5) * p
    if int(k) % 2:
        x, z = z, x
    q = sqrt(x * x + max(abs(yy) - .09, 0.) ** 2) - .085
    return max(sqrt(q * q + z * z) - .028, bot - y)


@njit(fastmath=True)
def scene(x, y, z):
    """Zwraca (odległość, materiał): 1 kamień, 2 stopnie, 3 posąg, 4 tkanina, 5 żelazo, 6 ogień, 7 daleka brama."""
    ax = abs(x)
    sd = 1. if x > 0 else -1.
    m, d = 2, 1e9
    # stopnie: ten i sąsiedni
    k = floor(max(z, -3.) / TREAD)
    wob = .035 * sin(x * 2.1 + k * 5.) + .03 * sin(x * 5.3 + k)
    a = y + RISE * k - .03 * sin(x * 1.3 + k * 3.) 
    b = max(y + RISE * (k - 1), (z + wob - k * TREAD))
    b = max(b, 0.) if b > 0 else b
    d = min(a, b if z > 0 else 1e9)
    dz = (k + 1) * TREAD - z
    d = min(d, max(a, .02)) if dz > 0 else d
    if ax > 5.4:
        d = min(1e9, y + 7.4)          # obok schodów przepaść z mgłą
    # policzki schodów: bloki schodzące co 3 m
    q = floor(z / 3.)
    for i in range(-1, 2):
        qq = q + i
        if qq > 5:
            continue
        top = -.6 * qq + .55
        e = box(ax - 5.1, y - (top - 5.), z - (qq * 3. + 1.5), .52, 5., 1.46) - .03
        e = min(e, box(ax - 5.1, y - (top + .02), z - (qq * 3. + 1.5), .64, .09, 1.5))
        if e < d:
            d, m = e, 1
    # mur z bramą
    if z > 15.5 and z < 26:
        s = -1.4
        w0 = 20. - z
        e = max(w0, z - 22.2)
        hole = max(arch(ax, y, 3.4, s), z - 20.45)
        hole = min(hole, max(arch(ax, y, 3.0, s), z - 20.95), arch(ax, y, 2.6, s))
        e = max(e, -hole)
        for w, zz in ((3.42, 20.05), (3.02, 20.5), (2.62, 21.0)):                # wałki ościeża
            g = arch(ax, y, w, s)
            e = min(e, sqrt(g * g + (z - zz) ** 2) - .135)
            for cy in (s, -3.62):
                e = min(e, box(ax - w, y - cy, z - zz, .22, .11, .22))
        g = arch(ax, y, 3.95, s)
        e = min(e, max(abs(g) - .20, box(0., 0., z - 19.95, 1., 1., .28), s - .1 - y))
        g2 = abs(g) - .10
        ang = atan2(y - s, ax + 2.)
        e = min(e, max(sqrt((g - .32) ** 2 + (z - 19.8) ** 2) - .17 - .09 * cos(ang * 34.), s + .1 - y))  # żabki
        # zwornik
        e = min(e, box(x, y - 4.15, z - 19.8, .34, .62, .34) - .04)
        # przypory
        bx = ax - 6.9
        c = floor(bx / 5.6 + .5)
        c = max(c, 0.)
        bx -= c * 5.6
        pr = 1.45 if y < -1.2 else (1.0 if y < 1.9 else .6)
        e = min(e, box(bx, y, z - 20., .72 if y < 1.9 else .52, 30., pr) * .8)
        for cy, pp in ((-1.2, 1.55), (1.9, 1.1)):
            e = min(e, box(bx, y - cy, z - 20., .82, .10, pp))
        # ślepe ostrołuki
        nx = ax - 6.9 - 2.8
        c2 = max(floor(nx / 5.6 + .5), 0.)
        nx = abs(nx - c2 * 5.6)
        g = arch(nx, y, 1.35, -.6)
        nis = max(g, z - 20.9, -3.1 - y)
        e = max(e, -nis)
        e = min(e, sqrt(g * g + (z - 20.) ** 2) - .11 if y > -3. else 9.)
        if z > 20.3:
            e = min(e, max(box(nx, y + .4, z - 20.8, .07, 3., .07), g))
            gg = abs(arch(abs(nx - .68), y, .64, -.2)) 
            e = min(e, max(sqrt(gg * gg + (z - 20.8) ** 2) - .06, g, -.2 - y))
        e = min(e, box(nx, y + 3.15, z - 20., 1.6, .12, .55))
        e = min(e, box(ax - 14., y - 5.2, z - 20., 9.8, .12, .42))
        if e < d:
            d, m = e, 1
        # proporce na przyporach
        for px, py, l in ((-6.9, 1.35, 3.3), (6.9, 1.35, 2.7), (-12.5, 1.3, 2.4), (12.5, 1.3, 3.1)):
            u = x - px
            if abs(u) < 1.2:
                zz = z - 18.36 - .07 * sin(u * 7. + y * .9) - .05 * sin(y * 2.3)
                bot = py - l - (.45 - abs(abs(u) - .0) * .8) 
                tear = .12 * sin(u * 23. + px)
                e = max(abs(u) - .60 + .02 * sin(y * 9.), abs(zz) - .02, y - py, bot + tear - y) * .7
                if e < d:
                    d, m = e, 4
                e = box(u, y - py - .03, z - 18.36, .74, .05, .06)
                if e < d:
                    d, m = e, 5
    elif z <= 15.5:
        e = max(15.6 - z + .3, .3) + 2.
        d = min(d, e)
    # posągi
    e = min(box(ax - 4.55, y + 3.6, z - 17.6, .95, .95, .95), box(ax - 4.55, y + 2.6, z - 17.6, 1.05, .12, 1.05))
    if e < d:
        d, m = e, 1
    e = statue(ax - 4.55, y + 2.48, z - 17.6, sd)
    if e < d:
        d, m = e, 3
    # samotny wędrowiec na schodach za bramą
    e = statue((x - .55) / .56, (y + RISE * 13) / .56, -(z - 26.9) / .56, 1.) * .56
    if e < d:
        d, m = e, 3
    # kolejne bramy w głębi
    if z > 22:
        for zz, w in ((32., 2.7), (45., 3.0)):
            fl = -RISE / TREAD * zz
            g = arch(ax, y, w, fl + 3.2)
            e = max(abs(z - zz) - .7, -g, y - fl - 11.)
            e = min(e, sqrt((g) ** 2 + (z - zz + .7) ** 2) - .3)
            if e < d:
                d, m = e, 7
        e = max(9.5 - ax + .8 * sin(z * .7) + .5 * sin(y * 1.1), 22.2 - z)      # skalne ściany czeluści
        if e * .7 < d:
            d, m = e * .7, 7
    # filary na pierwszym planie
    for px, pz, r in ((-7.35, 9.2, .62), (9.2, 11.4, .66)):
        u, v = x - px, z - pz
        c = sqrt(u * u + v * v)
        if c < 2.5:
            th = atan2(u, v)
            e = c - r - .10 * abs(cos(th * 4.))
            e = min(e, box(u, y + 1.6, v, r * 1.45, .16, r * 1.45), box(u, y + 6., v, r * 1.6, 4.2, r * 1.6))
            e *= .8
        else:
            e = c - 1.3
        if e < d:
            d, m = e, 1
    # łańcuchy z klatkami na świece
    for cx, cz, bot in ((-6.9, 14.5, 1.75), (6.1, 13.0, 2.0), (-2.2, 11.0, 2.35)):
        u, v = x - cx, z - cz
        if abs(u) + abs(v) > 1.6:
            e = sqrt(u * u + v * v) - .55
            e = max(e, bot - 1. - y)
        else:
            e = chain(u, y, v, bot)
            c = sqrt(u * u + v * v)
            for ry, rr in ((bot - .12, .13), (bot - .32, .30), (bot - .92, .27)):
                e = min(e, sqrt((c - rr) ** 2 + (y - ry) ** 2) - .035)
            th = atan2(u, v)
            th = (th / 1.0472 - floor(th / 1.0472 + .5)) * 1.0472
            e = min(e, max(sqrt((c * cos(th) - .29) ** 2 + (c * sin(th)) ** 2) - .025, abs(y - bot + .62) - .30))
            e = min(e, max(c - .27, abs(y - bot + .94) - .03))
            f = sqrt((u / .085) ** 2 + ((y - bot + .66) / .2) ** 2 + (v / .085) ** 2)
            f = (f - 1) * .08
            if f < d:
                d, m = f, 6
        if e < d:
            d, m = e, 5
    return d, m


# świece: (x, y, z) – stoją na policzkach schodów i parapetach
CANDLES = np.array([
    (-5.0, -1.10, 10.3), (-5.25, -1.22, 10.7), (-4.82, -1.26, 11.0), (5.05, -.52, 8.4), (5.3, -1.10, 9.6),
    (5.2, -1.72, 13.2), (4.95, -1.62, 13.7), (-5.15, -1.70, 14.0),
    (-9.9, -2.80, 19.9), (-9.45, -2.68, 20.0), (-9.1, -2.86, 19.85), (9.4, -2.74, 19.9), (9.95, -2.86, 19.95),
    (-15.1, -2.75, 19.9), (15.5, -2.80, 19.9), (15.0, -2.70, 19.9)])
CAGES = np.array([(-6.9, 1.09, 14.5), (6.1, 1.34, 13.0), (-2.2, 1.69, 11.0)])


@njit(fastmath=True)
def full(x, y, z):
    d, m = scene(x, y, z)
    for i in range(CANDLES.shape[0]):
        u, v, w = x - CANDLES[i, 0], y - CANDLES[i, 1], z - CANDLES[i, 2]
        c = sqrt(u * u + w * w)
        if c > 1.:
            d = min(d, c - .5) if c - .5 < d and abs(v) < 1. else d
            continue
        e = max(c - .075 - .01 * sin(v * 30), abs(v + .30) - .22)
        if e < d:
            d, m = e, 8
        f = (sqrt((u / .055) ** 2 + (v / .15) ** 2 + (w / .055) ** 2) - 1) * .05
        if f < d:
            d, m = f, 6
    return d, m


@njit(fastmath=True)
def shadow(x, y, z, lx, ly, lz, k):
    dx, dy, dz = lx - x, ly - y, lz - z
    L = sqrt(dx * dx + dy * dy + dz * dz)
    dx, dy, dz = dx / L, dy / L, dz / L
    t, r = .08, 1.
    for _ in range(70):
        d, m = scene(x + dx * t, y + dy * t, z + dz * t)
        if m != 6:
            r = min(r, k * d / t)
        if r < .01:
            return 0.
        t += min(max(d * .85, .03), 1.2)
        if t > L:
            break
    return r


GLOW = (0.0, -5.6, 58.0)     # światło bijące z dołu, zza bramy
KEYL = (-16.0, 15.0, 2.0)    # chłodne światło z lewej góry


@njit(parallel=True, fastmath=True)
def render(S):
    w, h = int(W * S), int(H * S)
    o = np.zeros((h, w, 12), np.float32)   # n.xyz, głębia, materiał, amb, brama, klucz, świece, faktura, spoina, x
    for j in prange(h):
        for i in range(w):
            rx, ry, rz = ((i + .5) / S - W / 2) / F, -((j + .5) / S - HOR) / F, 1.
            n = sqrt(rx * rx + ry * ry + 1)
            rx, ry, rz = rx / n, ry / n, rz / n
            t, m, hit = 3., 0, False
            for _ in range(260):
                x, y, z = CAM[0] + rx * t, CAM[1] + ry * t, CAM[2] + rz * t
                d, m = full(x, y, z)
                if d < .0012 * t * .7:
                    hit = True
                    break
                t += d * .72
                if t > 90:
                    break
            o[j, i, 3] = min(t, 90)
            if not hit:
                continue
            e = .003 + .0006 * t
            nx = full(x + e, y, z)[0] - full(x - e, y, z)[0]
            ny = full(x, y + e, z)[0] - full(x, y - e, z)[0]
            nz = full(x, y, z + e)[0] - full(x, y, z - e)[0]
            q = sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
            nx, ny, nz = nx / q, ny / q, nz / q
            o[j, i, 0], o[j, i, 1], o[j, i, 2], o[j, i, 4] = nx, ny, nz, m
            # faktura i spoiny muru
            tx = fb(x * 1.7, y * 1.7, z * 1.7)
            o[j, i, 9] = tx
            sp = 0.
            if m == 1 or m == 7:
                u = x if abs(nz) > .6 else z
                ro = floor(y / .62)
                uu = u / 1.25 + .5 * (int(ro) % 2) + .22 * h3(ro, 3., 1.)
                fu, fv = uu - floor(uu), y / .62 - ro
                sp = min(min(fu, 1 - fu) * 1.25, min(fv, 1 - fv) * .62)
                sp = exp(-(sp / .035) ** 2)
                o[j, i, 11] = h3(floor(uu), ro, 9.)
            elif m == 2:
                uu = x / 1.7 + .37 * floor(z / TREAD)
                fu = uu - floor(uu)
                sp = exp(-(min(fu, 1 - fu) * 1.7 / .03) ** 2)
                o[j, i, 11] = h3(floor(uu), floor(z / TREAD), 4.)
            o[j, i, 10] = sp
            bx = (fb(x * 3 + .1, y * 3, z * 3) - fb(x * 3 - .1, y * 3, z * 3)) * 1.6
            by = (fb(x * 3, y * 3 + .1, z * 3) - fb(x * 3, y * 3 - .1, z * 3)) * 1.6
            bz = (fb(x * 3, y * 3, z * 3 + .1) - fb(x * 3, y * 3, z * 3 - .1)) * 1.6
            nx, ny, nz = nx + bx, ny + by, nz + bz
            q = sqrt(nx * nx + ny * ny + nz * nz)
            nx, ny, nz = nx / q, ny / q, nz / q
            px, py, pz = x + nx * .03, y + ny * .03, z + nz * .03
            ao, sc = 0., 1.
            for a in range(1, 6):
                l = .14 * a * a * .6
                ao += (l - full(px + nx * l, py + ny * l, pz + nz * l)[0]) * sc / l * .3
                sc *= .8
            ao = min(max(1 - ao, 0.), 1.)
            o[j, i, 5] = ao * (.55 + .45 * ny)
            for c, (L, r0) in enumerate(((GLOW, 40.), (KEYL, 40.))):
                lx, ly, lz = L[0] - x, L[1] - y, L[2] - z
                q = sqrt(lx * lx + ly * ly + lz * lz)
                nl = (nx * lx + ny * ly + nz * lz) / q
                if c == 0:
                    nl = nl * .8 + .2
                if nl > 0:
                    s = shadow(px, py, pz, L[0], L[1], L[2], 7.)
                    sh = 0.
                    if c == 0:       # mokry połysk pod światło
                        hx, hy, hz = lx / q - rx, ly / q - ry, lz / q - rz
                        hq = sqrt(hx * hx + hy * hy + hz * hz)
                        sh = max((nx * hx + ny * hy + nz * hz) / hq, 0.) ** 18 * 1.6
                    o[j, i, 6 + c] = s * (nl + sh) / (1 + (q / r0) ** 2)
            v = 0.
            for cc in (CANDLES, CAGES):
                for a in range(cc.shape[0]):
                    lx, ly, lz = cc[a, 0] - x, cc[a, 1] + .06 - y, cc[a, 2] - z
                    q2 = lx * lx + ly * ly + lz * lz
                    if q2 < 30:
                        nl = (nx * lx + ny * ly + nz * lz) / sqrt(q2)
                        v += max(nl * .85 + .15, 0.) / (.10 + q2) * (1 - q2 / 30)
            o[j, i, 8] = v * (.3 + .7 * ao)
    return o


@njit(parallel=True, fastmath=True)
def beams(depth, S, step):
    """Smugi światła z bramy we mgle (mała siatka)."""
    w, h = int(W * S), int(H * S)
    o = np.zeros((h, w), np.float32)
    for j in prange(h):
        for i in range(w):
            rx, ry = ((i + .5) / S - W / 2) / F, -((j + .5) / S - HOR) / F
            n = sqrt(rx * rx + ry * ry + 1)
            a, t = 0., 4. + step * h3(i, j, 1.)
            while t < min(depth[j, i], 75.):
                x, y, z = rx / n * t, CAM[1] + ry / n * t, t / n
                s = shadow(x, y, z, GLOW[0], GLOW[1], GLOW[2], 5.)
                q = (x - GLOW[0]) ** 2 + (y - GLOW[1]) ** 2 + (z - GLOW[2]) ** 2
                a += s * step / (1 + q / 700.) * (.45 + 1.1 * vn(x * .35, y * .6, z * .35))
                t += step
            o[j, i] = a
    return o


if __name__ == '__main__':
    S = float(sys.argv[2]) if len(sys.argv) > 2 else 1.
    ss = 2 if S >= 1 else 1
    b = render(S * ss)
    if ss == 2:
        near = b[::2, ::2, 4:5].copy()
        b = b.reshape(b.shape[0] // 2, 2, b.shape[1] // 2, 2, 12).mean((1, 3))
        b[..., 4:5] = near
    r = 4 if S >= 1 else 2
    bm = beams(b[r // 2::r, r // 2::r, 3].copy(), S / r, .8)
    np.savez(sys.argv[1], b=b.astype(np.float32), beams=bm)
