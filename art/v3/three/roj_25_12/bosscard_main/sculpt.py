#!/usr/bin/env python3
"""Rzeźba bossa (pola odległości -> siatki). python3 sculpt.py <raw> [krok]
Współrzędne ze sprite'a boss_main: x = (px-865)/100, y = (990-py)/100 dla podglądu x10; przód = +z."""
import sys, os, numpy as np
OUT = sys.argv[1]; STEP = float(sys.argv[2]) if len(sys.argv) > 2 else .04; os.makedirs(OUT, exist_ok=True)
V = lambda *a: np.array(a, np.float32)
def surface_nets(d):
    """Pole -> czworokąty (bez skimage): wierzchołek w komórce = średnia przecięć jej krawędzi."""
    ins = d < 0; C = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]; n = np.array(d.shape) - 1
    sl = lambda c: tuple(slice(c[a], c[a] + n[a]) for a in range(3)); cnt = sum(ins[sl(c)].astype(np.int8) for c in C)
    cell = np.argwhere((cnt > 0) & (cnt < 8)); idx = np.full(tuple(n), -1, np.int64); idx[tuple(cell.T)] = np.arange(len(cell))
    P = np.zeros((len(cell), 3), np.float32); w = np.zeros(len(cell), np.float32); val = {c: d[tuple((cell + c).T)] for c in C}
    for a in C:
        for ax in range(3):
            if a[ax]: continue
            b = tuple(1 if q == ax else a[q] for q in range(3)); va, vb = val[a], val[b]; m = (va < 0) != (vb < 0)
            t = np.where(m, va / np.where(m, va - vb, 1), 0); p = np.tile(np.array(a, np.float32), (len(cell), 1)); p[:, ax] = t; P[m] += p[m]; w += m
    P = P / w[:, None] + cell; F = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3; lo = [slice(1, -1)] * 3; hi = [slice(1, -1)] * 3; lo[ax] = slice(0, -1); hi[ax] = slice(1, None)
        a, b = ins[tuple(lo)], ins[tuple(hi)]; e = np.argwhere(a != b); o = np.ones(3, int); o[ax] = 0; e = e + o; flip = ~ins[tuple(e.T)]
        eu, ev = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[v]; q = [idx[tuple((e - x).T)] for x in (0 * eu, eu, eu + ev, ev)]
        Q = np.stack(q, 1); Q[flip] = Q[flip][:, ::-1]; F.append(Q)
    Q = np.concatenate(F); return P, np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
class G:
    def __init__(s, lo, hi, h):
        s.lo, s.h = np.array(lo, np.float32), h
        ax = [np.arange(l, u, h, dtype=np.float32) for l, u in zip(lo, hi)]
        s.x, s.y, s.z = np.meshgrid(*ax, indexing='ij', sparse=True); s.shape = tuple(len(a) for a in ax)
        s.d = np.full(s.shape, 9, np.float32)
    def ell(s, c, r, rot=0):
        x, y, z = s.x - c[0], s.y - c[1], s.z - c[2]
        if rot: ca, sa = np.cos(rot), np.sin(rot); x, y = x * ca + y * sa, -x * sa + y * ca
        k = np.sqrt((x / r[0])**2 + (y / r[1])**2 + (z / r[2])**2); return (k - 1) * min(r)
    def cap(s, a, b, ra, rb=None):
        rb = ra if rb is None else rb; a, b = V(*a), V(*b); ba = b - a
        px, py, pz = s.x - a[0], s.y - a[1], s.z - a[2]
        t = np.clip((px * ba[0] + py * ba[1] + pz * ba[2]) / (ba @ ba), 0, 1)
        return np.sqrt((px - t * ba[0])**2 + (py - t * ba[1])**2 + (pz - t * ba[2])**2) - (ra + (rb - ra) * t)
    def add(s, d, k=.12):
        h = np.clip(.5 + .5 * (s.d - d) / k, 0, 1); s.d = s.d * (1 - h) + d * h - k * h * (1 - h)
    def sub(s, d, k=.08):
        h = np.clip(.5 - .5 * (s.d + d) / k, 0, 1); s.d = s.d * (1 - h) - d * h + k * h * (1 - h)
    def save(s, name):
        v, f = surface_nets(s.d); gr = np.gradient(s.d); i = np.clip(v.round().astype(int), 0, np.array(s.shape) - 1)
        i0 = np.minimum(v.astype(int), np.array(s.shape) - 2); t = v - i0; n = np.zeros_like(v)
        for c in np.ndindex(2, 2, 2):
            w = np.prod([t[:, a] if c[a] else 1 - t[:, a] for a in range(3)], 0); n += np.stack([q[tuple((i0 + c).T)] for q in gr], 1) * w[:, None]
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; v = v * s.h + s.lo
        v.astype(np.float32).tofile(f'{OUT}/{name}.v'); n.astype(np.float32).tofile(f'{OUT}/{name}.n'); f.astype(np.uint32).tofile(f'{OUT}/{name}.i'); print(name, len(v), len(f))

# --- tors i ramiona ---
def torso(g):
    g.add(g.ell((0, 6.55, 0), (1.12, 1.0, .68)), .1); g.add(g.ell((0, 5.5, -.02), (.72, 1.05, .48)), .30); g.add(g.ell((0, 4.75, 0), (.92, .6, .58)), .3)
    g.add(g.cap((-1.1, 7.35, -.12), (1.1, 7.35, -.12), .34), .25); g.add(g.cap((0, 7.2, -.1), (0, 7.95, .08), .33, .29), .22)
    for s in (-1, 1):
        g.add(g.cap((s * .25, 7.85, -.1), (s * 1.35, 7.3, -.12), .2, .3), .25)                       # kaptur
        g.add(g.ell((s * .53, 6.76, .50), (.57, .43, .36), s * -.18), .06)                            # pierś
        g.add(g.ell((s * .98, 6.1, .05), (.30, .85, .42), s * .12), .16)                              # najszerszy
        for i in range(4): g.add(g.ell((s * .235, 6.12 - i * .37, .50 - i * .012), (.215, .165, .16)), .035)   # brzuch
        for i in range(4): g.add(g.ell((s * (.72 - i * .02), 6.10 - i * .25, .38 - i * .02), (.27, .085, .15), s * .5), .04)  # żebra
        g.add(g.ell((s * .66, 5.05, .30), (.20, .42, .18), s * -.4), .10)
g = G((-3.4, 2.6, -1.4), (3.4, 8.2, 1.6), STEP); torso(g)
for s in (-1, 1):
    sh, el, wr = (s * 1.60, 7.05, .02), (s * 2.12, 5.35, -.10), (s * 2.50, 4.12, .28)
    g.add(g.ell((s * 1.60, 7.02, .04), (.55, .66, .52), s * .28), .10)                            # bark
    g.add(g.cap(sh, el, .36, .27), .10); g.add(g.ell((s * 1.88, 6.2, .18), (.30, .56, .30), s * .3), .08); g.add(g.ell((s * 1.98, 6.15, -.24), (.29, .58, .27), s * .3), .08)
    g.add(g.cap(el, wr, .28, .20), .10); g.add(g.ell((s * 2.27, 4.98, .06), (.32, .58, .29), s * .28), .10); g.add(g.ell((s * 2.10, 5.02, .14), (.17, .50, .2), s * .2), .07)
    h = V(s * 2.60, 3.72, .40)                                                                    # pięść
    g.add(g.ell(h, (.33, .34, .27)), .10)
    for i in range(4):
        q = h + V(0, .13 - i * .045, .30 - i * .185) if 0 else h + V(s * (.20 - i * .142), -.22 + abs(i - 1.4) * .03, .22)
        g.add(g.cap(q + V(0, .28, .06), q + V(0, 0, .10), .082, .080), .015); g.add(g.cap(q + V(0, 0, .10), q + V(0, -.08, -.18), .080, .065), .015)
    g.add(g.cap(h + V(-s * .30, .16, .10), h + V(-s * .10, -.10, .40), .10, .085), .04)
g.sub(g.cap((0, 7.0, .92), (0, 5.0, .67), .07), .10); g.sub(g.ell((0, 5.12, .60), (.05, .07, .10)), .06)
g.save('skin')

# --- głowa: pochylona, patrzy z góry na wchodzącego ---
def head(g, k, pitch=.30):
    # układ głowy pochylony w przód: oko jest nisko, a twarz ma patrzeć wprost na patrzącego
    X, Y, Z = np.broadcast_arrays(g.x, g.y, g.z); y, z = Y - 8.38, Z - .30; cp_, sp_ = np.cos(pitch), np.sin(pitch)
    g.x, g.y, g.z = X / k, (y * cp_ + z * sp_) / k, (z * cp_ - y * sp_) / k; e = g.ell; cp = g.cap
    g.add(e((0, .27, -.10), (.50, .50, .56)), .1); g.add(e((0, -.10, .10), (.42, .46, .42)), .12); g.add(e((0, -.36, .20), (.30, .34, .32)), .10)
    g.add(cp((-.10, -.60, .38), (.10, -.60, .38), .13), .08)                      # broda
    for s in (-1, 1):
        g.add(cp((s * .10, .10, .50), (s * .46, .33, .26), .085, .06), .05)        # łuk brwiowy: gniewny skos
        g.add(cp((s * .30, -.10, .40), (s * .47, .02, .10), .085, .08), .06)       # kość policzkowa
        g.add(cp((s * .42, -.10, .02), (s * .20, -.56, .30), .10, .09), .08)       # żuchwa
        g.sub(e((s * .225, .035, .53), (.155, .095, .15), s * .42), .035)          # oczodół
        g.sub(e((s * .33, -.32, .34), (.075, .17, .12), s * -.30), .06)            # zapadły policzek
        g.add(cp((s * .46, .06, -.08), (s * .86, .30, -.26), .12, .015), .05)      # ucho
        g.add(cp((s * .36, .33, -.12), (s * .47, .35, -.13), .185, .20), .05)        # nasada rogu
        g.sub(cp((s * .075, -.155, .60), (s * .035, -.09, .62), .032, .015), .02)  # nozdrze
        g.sub(cp((s * .10, -.20, .58), (s * .21, -.38, .48), .016), .03)           # bruzda
        g.sub(cp((0, -.365, .575), (s * .17, -.35, .50), .026), .025); g.sub(cp((s * .17, -.35, .50), (s * .245, -.43, .38), .022, .01), .025)   # usta w podkowę
        for q in range(2): g.sub(cp((s * .04, .26 + q * .10, .52 - q * .04), (s * .24, .34 + q * .08, .44 - q * .05), .014, .006), .025)          # zmarszczki czoła
        g.sub(cp((s * .035, .24, .56), (s * .03, .12, .60), .016), .02)
    g.add(cp((0, .10, .54), (0, -.09, .61), .045, .060), .05)
    g.x, g.y, g.z = X, Y, Z; g.d = g.d * k
h = G((-1.2, 7.2, -.9), (1.2, 9.5, 1.4), STEP * .45); head(h, 1.12); h.save('head')
# --- rogi: w bok, potem w górę i do środka ---
r = G((-1.6, 8.3, -.6), (1.6, 10.2, .8), STEP * .5)
for s in (-1, 1):
    P = [(.42, 8.80, .28), (.78, 8.80, .30), (1.02, 8.98, .30), (1.12, 9.26, .27), (1.06, 9.54, .22), (.88, 9.78, .18), (.76, 9.98, .17)]; R = [.21, .205, .18, .15, .115, .07, .015]
    for i in range(6):
        a, b = P[i], P[i + 1]; r.add(r.cap((s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), R[i], R[i + 1]), .03)
        for t in (0, .5):   # pierścienie
            c = [a[j] + (b[j] - a[j]) * t for j in range(3)]; rr = R[i] + (R[i + 1] - R[i]) * t
            if i < 5: r.add(r.ell((s * c[0], c[1], c[2]), (rr * 1.05, rr * 1.05, rr * 1.05)), .01)
r.save('horns')
# --- naramienniki, kołnierz, pas (ciemne żelazo i skóra) ---
a = G((-2.8, 4.1, -1.3), (2.8, 8.5, 1.4), STEP * .9)
for s in (-1, 1):
    for i in range(3):   # zachodzące blachy
        c = (s * (1.42 + i * .20), 7.36 - i * .30, -.02); d = a.ell(c, (.74 - i * .05, .52, .72 - i * .04), s * -.35)
        d = np.maximum(d, -a.ell((c[0] - s * .03, c[1] - .07, c[2]), (.68 - i * .05, .46, .66 - i * .04), s * -.35)); d = np.maximum(d, (c[1] - .10 + s * -.35 * (a.x - c[0])) - a.y); a.add(d, .02)
    a.add(a.cap((s * 1.70, 7.80, .05), (s * 2.02, 8.28, -.02), .12, .015), .05)
    if s < 0: t = G((-2.8, 4.1, -1.3), (2.8, 8.5, 1.4), STEP * .9); torso(t); t = t.d - .055   # rozpięty dublet: ciemne boki, blady mostek
    a.add(np.maximum(np.maximum(np.maximum(t, .50 + .10 * np.abs(a.y - 6.3) + .02 * np.sin(a.y * 9) - s * a.x), a.y - 7.5), 4.7 - a.y), .02)
    for q in range(5): a.add(a.ell((s * (.62 + .10 * abs(6.9 - q * .45 - 6.3)), 6.9 - q * .45, .66 - q * .035), (.06, .06, .05)), .01)   # guzy
    a.add(np.abs(a.cap((s * 2.02, 5.72, -.03), (s * 2.07, 5.55, -.05), .32)) - .05, .02)
d = np.sqrt((a.x / 1.05)**2 + ((a.z - .0) / .82)**2); a.add(np.maximum(np.abs(d - .78) - .09, np.abs(a.y - 7.50 - .28 * d + .52 * a.z) - .24), .08)
d = np.sqrt(a.x**2 + (a.z / .72)**2); a.add(np.maximum(np.abs(d - .98) - .07, np.abs(a.y - 4.72) - .22), .05)
for q in (4.52, 4.92): a.add(np.maximum(np.abs(d - 1.03) - .05, np.abs(a.y - q) - .035), .03)
a.save('armor')
