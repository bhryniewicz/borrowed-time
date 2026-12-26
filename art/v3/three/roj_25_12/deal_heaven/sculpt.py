#!/usr/bin/env python3
"""Pan Klemens, NIMB (pola odległości -> siatki). python3 sculpt.py <raw>
1 jednostka = 100 px; blat y=0, przód = +z. Głowa ma własny układ (środek czaszki = 0), obraca ją rep.js."""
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


smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def poly2(g, pts):
    """Odległość ze znakiem od wielokąta w płaszczyźnie xy (do lamp klap, kołnierza, kamizelki)."""
    x, y = g.x, g.y; d = np.full(np.broadcast(x, y).shape, 1e9, np.float32); ins = np.zeros(d.shape, bool); n = len(pts)
    for i in range(n):
        ax, ay = pts[i]; bx, by = pts[(i + 1) % n]; ex, ey = bx - ax, by - ay; wx, wy = x - ax, y - ay
        t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, (wx - ex * t)**2 + (wy - ey * t)**2)
        c = (y >= ay) & (y < by) & (ex * wy > ey * wx) | (y < ay) & (y >= by) & (ex * wy < ey * wx); ins ^= c
    d = np.sqrt(d); return np.where(ins, -d, d)
# --- tors ---
LO, HI = (-2.6, -.35, -1.2), (2.6, 3.6, 1.75)
def body(g):
    g.add(g.ell((0, 1.75, 0), (1.18, 1.35, .74)), .1); g.add(g.ell((0, .3, -.02), (1.05, 1.3, .72)), .3)
    g.add(g.cap((-1.02, 2.42, -.10), (1.02, 2.42, -.10), .40), .25); g.add(g.cap((0, 2.45, -.08), (0, 3.0, -.02), .46, .34), .22)
g = G(LO, HI, .032); body(g); TORSO = g.d.copy(); jacket = np.maximum(TORSO, -(poly2(g, [(-.44, 3.3), (.44, 3.3), (.07, .75), (-.07, .75)]) + 0) * 1.0)
jacket = np.where(g.z > 0, jacket, TORSO); g.d = jacket.astype(np.float32)
for s in (-1, 1):
    sh, el, wr = (s * 1.36, 2.28, -.06), (s * 1.80, .72, .22), (s * .62, .34, 1.12)
    g.add(g.ell((s * 1.34, 2.38, -.06), (.50, .44, .50), s * -.3), .12); g.add(g.cap(sh, el, .40, .33), .10); g.add(g.cap(el, wr, .33, .27), .10)
    for t, a in ((.30, .5), (.52, -.4), (.74, .5), (.9, -.3)):                                  # fałdy rękawa
        c = V(*sh) * (1 - t) + V(*el) * t; g.sub(g.cap(c + V(-s * .30, a * .2, .30), c + V(s * .22, -a * .2, .36), .018), .07)
    for t in (.1, .32, .55): c = V(*el) * (1 - t) + V(*wr) * t; g.sub(g.cap(c + V(-.06 * s, .30, .02), c + V(.12 * s, -.12, .33), .018), .07)
    # klapa: dwuczęściowa, wyraźna grubość
    lap = [(s * .36, 3.05), (s * .74, 2.72), (s * .80, 2.36), (s * .62, 2.28), (s * .86, 2.12), (s * .10, .72), (s * .03, .74)]
    g.add(np.maximum(np.abs(TORSO - .055) - .035, poly2(g, lap)), .015)
    g.add(np.maximum(np.abs(TORSO - .03) - .03, poly2(g, [(s * .62, 1.02), (s * 1.02, 1.06), (s * 1.02, .92), (s * .62, .88)])), .01)   # patka kieszeni
    g.add(np.maximum(np.maximum(np.abs(g.cap(el, wr, .33, .27) - .02) - .03, -(g.x * s - .60)), (g.x * s - .92)), .015)     # mankiet
g.save('jacket')
k = G(LO, HI, .034); body(k); k.d = np.maximum(k.d + .06, poly2(k, [(-.5, 2.3), (.5, 2.3), (.12, .3), (-.12, .3)])); k.d = np.maximum(k.d, -k.z); k.save('vest')
# koszula, wysoki sztywny kołnierz, krawat
c = G((-1, 1.9, -.9), (1, 3.75, 1.4), .022); body(c); T = c.d.copy(); c.d = np.maximum(T + .05, poly2(c, [(-.5, 3.3), (.5, 3.3), (.3, 1.95), (-.3, 1.95)])); c.d = np.maximum(c.d, -c.z + .1)
r = np.sqrt(c.x**2 + ((c.z + .0) / .92)**2); col = np.maximum(np.abs(r - .47 + .04 * (c.y - 3)) - .035, np.abs(c.y - 3.02 - .10 * c.z) - .30); notch = poly2(c, [(-.02, 2.86), (-.30, 3.5), (.30, 3.5), (.02, 2.86)])
c.add(np.maximum(col, -np.where(c.z > 0, notch, 9)), .02); c.save('shirt')
t = G((-.6, .6, 0), (.6, 3.2, 1.4), .02); body(t); T = t.d.copy(); t.d = np.maximum(np.abs(T + .0) - .07, poly2(t, [(-.10, 2.62), (.10, 2.62), (.25, 1.35), (0, .95), (-.25, 1.35)])).astype(np.float32)
t.add(np.maximum(t.ell((0, 2.72, .46), (.24, .24, .15)), poly2(t, [(-.17, 2.86), (.17, 2.86), (.10, 2.58), (-.10, 2.58)])), .03); t.save('tie')
# --- splecione dłonie w rękawiczkach na blacie ---
h = G((-1.1, -.2, .5), (1.1, 1.1, 2.0), .016)
for s in (-1, 1):
    h.add(h.cap((s * .72, .34, 1.08), (s * .34, .33, 1.28), .20, .22), .08); h.add(h.ell((s * .26, .34, 1.32), (.30, .27, .22)), .08)
    h.add(np.maximum(np.abs(h.cap((s * .72, .34, 1.08), (s * .5, .335, 1.2), .235, .235)) - .03, np.abs(h.x * s - .60) - .05), .01)
for i in range(4):                                                                              # palce na przemian
    y = .50 - i * .125
    for s in (-1, 1): h.add(h.cap((s * .20, y + s * .03, 1.50 - i * .01), (-s * .17, y - .02 + s * .03, 1.56 - i * .01), .072, .066), .018)
for s in (-1, 1): h.add(h.cap((s * .20, .56, 1.34), (-s * .06, .69 + s * .035, 1.42), .085, .07), .025)
h.save('hands')

# --- głowa: długa, wypielęgnowana twarz; m=0 uprzejma, m=1 urażona ---
def face(m):
    g = G((-.95, -1.25, -1.0), (.95, 1.05, 1.0), .0135)
    g.add(g.ell((0, .22, -.06), (.56, .62, .66)), .1); g.add(g.ell((0, -.28, .14), (.40, .56, .42)), .18)
    g.add(g.cap((0, -.66, .40), (0, -.76, .42), .15, .11), .12); g.add(g.cap((0, -.3, -.2), (0, -1.2, -.25), .30, .32), .1)
    for s in (-1, 1):
        g.add(g.cap((s * .10, .22, .54), (s * .40, .24, .38), .075, .07), .08)                     # łuk brwiowy
        g.add(g.ell((s * .33, -.10 + (.03 if m == 0 else 0), .38), (.14, .10, .13)), .09)           # policzek
        g.add(g.cap((s * .42, -.18, .06), (s * .16, -.70, .32), .09, .09), .12)
        g.sub(g.ell((s * .225, .075, .60), (.135, .085, .10)), .06); g.sub(g.ell((s * .36, -.38, .40), (.06, .20, .08), s * .25), .09)
        g.add(g.ell((s * .57, .02, -.06), (.07, .19, .13), s * -.15), .03); g.sub(g.ell((s * .625, .03, -.03), (.03, .11, .06)), .03)
        g.add(g.ell((s * .215, .075, .455), (.118, .095, .10)), .008)                                # powieka
    g.add(g.cap((0, .20, .56), (0, -.17, .76), .060, .085), .05); g.add(g.ell((0, -.20, .755), (.085, .075, .085)), .04)
    for s in (-1, 1): g.add(g.ell((s * .085, -.215, .68), (.055, .05, .07)), .03); g.sub(g.ell((s * .05, -.265, .73), (.025, .025, .035)), .015)
    g.sub(g.cap((0, -.31, .64), (0, -.37, .625), .02), .04)
    Y = -.475
    if m == 0:   # wąski, wyćwiczony uśmiech; oczy zmrużone w łuk
        P = [(-.31, Y + .13, .40), (-.25, Y + .05, .46), (-.13, Y - .007, .565), (0, Y - .022, .60), (.13, Y - .007, .565), (.25, Y + .05, .46), (.31, Y + .13, .40)]
        for s in (-1, 1): g.sub(g.cap((s * .15, -.23, .60), (s * .31, -.42, .46), .016), .055); g.add(g.ell((s * .33, -.27, .44), (.10, .09, .08)), .07)
    else:        # kąciki w dół, wydęta dolna warga, bruzdy
        P = [(-.21, Y - .085, .47), (-.12, Y - .005, .565), (0, Y + .022, .60), (.12, Y - .005, .565), (.21, Y - .085, .47)]
        for s in (-1, 1): g.sub(g.cap((s * .13, -.24, .61), (s * .27, -.62, .44), .018), .05); g.sub(g.cap((s * .045, .24, .62), (s * .035, .36, .60), .015), .03)
        g.add(g.cap((-.09, Y - .08, .575), (.09, Y - .08, .575), .042), .03)
    g.add(g.cap((-.12, Y + .045, .555), (.12, Y + .045, .555), .035), .04); g.add(g.cap((-.09, Y - .055, .56), (.09, Y - .055, .56), .04), .04)
    for a, b in zip(P, P[1:]): g.sub(g.cap(a, b, .017), .018)
    for s in (-1, 1):                                                                              # szczelina oka
        if m == 0: E = [(.115, .055), (.165, .105), (.225, .118), (.285, .10), (.335, .045)]; w = .015
        else: E = [(.115, .075), (.17, .080), (.225, .080), (.28, .075), (.33, .055)]; w = .022
        for a, b in zip(E, E[1:]): g.sub(g.cap((s * a[0], a[1], .545), (s * b[0], b[1], .545), w, w), .010); 
    g.save(f'face{m}')
    b = G((-.6, .05, .2), (.6, .65, .85), .012)                                                    # brwi
    for s in (-1, 1):
        if m == 0: B = [(.07, .265, .615), (.20, .345, .585), (.33, .325, .51), (.43, .235, .40)]
        elif s < 0: B = [(.06, .185, .63), (.20, .235, .61), (.33, .265, .53), (.44, .225, .40)]
        else: B = [(.07, .31, .60), (.20, .42, .575), (.33, .425, .50), (.44, .32, .38)]            # jedna brew wysoko
        for i in range(3): b.add(b.cap(tuple(np.multiply(B[i], (s, 1, 1))), tuple(np.multiply(B[i + 1], (s, 1, 1))), (.045, .05, .036)[i], (.05, .036, .012)[i]), .02)
    b.save(f'brow{m}')
face(0); face(1)
# --- włosy: ulizane do tyłu z przedziałkiem, loki nad uszami ---
q = G((-.95, -.5, -1.1), (.95, 1.15, .8), .015)
d = np.maximum(np.maximum(q.ell((0, .27, -.10), (.63, .69, .73)), -q.ell((0, .10, .30), (.54, .60, .60))), -(q.y + .30 + .1 * q.z)); q.add(d, .03)
for i in range(11):      # pasma od przedziałka
    a = -.42 + i * .092; s = 1 if a > -.18 else -1
    P = [(a * .75 - .03, .66 - abs(a) * .25, .47 - abs(a) * .35), (a * .95 + s * .03, .92 - abs(a) * .42, .16), (a * 1.18 + s * .05, .90 - abs(a) * .62, -.28), (a * 1.2 + s * .04, .55 - abs(a) * .6, -.66)]
    for u, v, r0, r1 in zip(P, P[1:], (.045, .078, .085), (.078, .085, .07)): q.add(q.cap(u, v, r0, r1), .022)
for s in (-1, 1):
    for j, (x, y, z, r) in enumerate(((.57, .33, .20, .11), (.64, .19, .06, .12), (.66, .03, -.16, .13), (.61, -.13, -.30, .12), (.62, .36, -.05, .13), (.54, -.27, -.42, .11))):
        q.add(q.ell((s * x, y, z), (r, r * 1.05, r * 1.15)), .03); q.sub(q.ell((s * (x + r * .75), y - .01, z + r * .75), (.035, .035, .035)), .03)
q.save('hair')
