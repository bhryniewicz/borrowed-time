#!/usr/bin/env python3
"""Układ pomieszczenia (metry) -> geo.json: kamienie ściany, łuki, płyty posadzki. python3 geo.py <katalog>
Ściana = płaszczyzna z=0, podłoga y=0, kamera od +z. px ekranu -> metry: X(px)."""
import json, math, sys
import numpy as np
from scipy.spatial import Voronoi
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union
rng = np.random.default_rng(7)
S = 82.0; CX = 740
X = lambda px: (px - CX) / S
TOP = 4.5; W = 10.6

# --- opis pomieszczenia (wymienny) ---
ARCHES = [  # x px, pół-szerokość, wys. wezgłowia, ostrość (0 = pełny łuk), próg, rodzaj
    dict(x=137, w=.86, s=2.62, k=0.0, y0=0, kind='stairs'),
    dict(x=322, w=.78, s=2.25, k=.5, y0=0, kind='passage'),
    dict(x=688, w=.60, s=1.95, k=.6, y0=.52, kind='niche'),
    dict(x=911, w=.78, s=2.20, k=.5, y0=0, kind='gate'),
    dict(x=1250, w=.62, s=2.50, k=.6, y0=.12, kind='blind'),
    dict(x=1392, w=.50, s=1.95, k=.6, y0=.52, kind='niche'),
]
COLUMNS = [48, 226, 418, 598, 820, 1002, 1172, 1320, 1515]

def curve(w, s, k, y0, n=48):
    """linia łuku od lewej podstawy do prawej"""
    R = w * (1 + k); c = R - w                       # środki łuków przesunięte o c
    a1 = math.acos(c / R)
    L = [(-w, y0), (-w, s)] + [(c - R * math.cos(t), s + R * math.sin(t)) for t in np.linspace(0, a1, n)[1:]]
    return L + [(-x, y) for x, y in L[::-1][1:]]

def resample(P, step):
    P = np.array(P, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    n = max(2, round(d[-1] / step)); t = np.linspace(0, d[-1], n * 6 + 1)
    return np.c_[np.interp(t, d, P[:, 0]), np.interp(t, d, P[:, 1])]

def ring(P, th, step, gap=.012):
    Q = resample(P, step); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    N = np.c_[-T[:, 1], T[:, 0]]; out = []
    for i in range(0, len(Q) - 6, 6):
        j = slice(i, i + 7); t = th * rng.uniform(.9, 1.12)
        g = Polygon(np.r_[Q[j], (Q[j] + N[j] * t)[::-1]]).buffer(0).buffer(-gap)
        if g.geom_type == 'Polygon' and g.area > .004: out.append(pts(g))
    return out

def pts(g, tol=.006):
    return [[round(a, 4), round(b, 4)] for a, b in g.simplify(tol).exterior.coords[:-1]]

arches, holes = [], []
for a in ARCHES:
    P = curve(a['w'], a['s'], a['k'], a['y0']); x = X(a['x'])
    inner = Polygon(P); out = inner.buffer(.21)
    holes.append(Polygon([(px + x, py) for px, py in inner.buffer(.2).exterior.coords]))
    P2 = curve(a['w'] - .13, a['s'], a['k'], a['y0'])
    arches.append(dict(a, x=x, hole=pts(Polygon(P)), outer=ring(P, .22, .36), inner=ring(P2, .12, .5)))
hole = unary_union(holes)

wall = []; y = -.05
while y < TOP:
    h = rng.uniform(.25, .36); x = -W - rng.uniform(0, .5)
    while x < W:
        w = rng.uniform(.42, .85); g = box(x, y, x + w, y + h).buffer(-.03).buffer(.018, join_style=1, quad_segs=2)
        g = g.difference(hole)
        for q in getattr(g, 'geoms', [g]):
            q = q.buffer(-.008)
            if q.geom_type == 'Polygon' and q.area > .012: wall.append(pts(q))
        x += w
    y += h

# posadzka: relaksowany Voronoi, płyty szersze niż głębsze
DEEP = 15.6; P = []
for i, z in enumerate(np.arange(-5.5, DEEP + 2, 1.02)):
    for x in np.arange(-W - 2, W + 2, 1.42):
        if rng.random() < .16: continue                       # brak punktu = większa płyta
        p = (x + (i % 2) * .71 + rng.uniform(-.42, .42), z + rng.uniform(-.34, .34)); P.append(p)
        if rng.random() < .14: P.append((p[0] + rng.choice((-1, 1)) * rng.uniform(.45, .65), p[1] + rng.uniform(-.35, .35)))   # drobna obok
P = np.array(P); room = box(-W - 1.5, -5, W + 1.5, DEEP + 1)
def cells(P):
    v = Voronoi(P); r = []
    for i in range(len(P)):
        reg = v.regions[v.point_region[i]]
        r.append(Polygon(v.vertices[reg]) if reg and -1 not in reg else None)
    return r
for _ in range(1):
    P = np.array([(np.array(c.centroid.coords[0]) + p) / 2 if c is not None and c.area < 6 else p for p, c in zip(P, cells(P))])
GRATE = [X(722), 1.15, .95, .42]                     # x, z, pół-szer., pół-głęb.
gb = box(GRATE[0] - GRATE[2] - .1, GRATE[1] - GRATE[3] - .1, GRATE[0] + GRATE[2] + .1, GRATE[1] + GRATE[3] + .1)
pud = [(X(560), 1.75, .75, .36), (X(1195), 1.9, 1.0, .42), (X(345), 2.6, .9, .4), (X(150), 5.7, .8, .4),
       (X(330), 9.9, .8, .36)]
pg = unary_union([Polygon([(x + rx * (1 + .22 * math.sin(3 * t + i) + .13 * math.sin(5 * t + 2 * i)) * math.cos(t),
      z + rz * (1 + .22 * math.sin(3 * t + i) + .13 * math.sin(5 * t + 2 * i)) * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 60)[:-1]]) for i, (x, z, rx, rz) in enumerate(pud)])
floor = []
for c in cells(P):
    if c is None: continue
    q = c.intersection(room).difference(gb).buffer(-.15, join_style=2).buffer(.122, quad_segs=3)
    if q.is_empty: continue
    if rng.random() < .16 and q.geom_type == 'Polygon':   # płyta pęknięta
        (cx, cy), t = q.centroid.coords[0], rng.uniform(0, math.pi)
        L = LineString([(cx + s * math.cos(t) + d * -math.sin(t), cy + s * math.sin(t) + d * math.cos(t)) for s, d in zip(np.linspace(-1.4, 1.4, 9), rng.uniform(-.09, .09, 9))])
        q = q.difference(L.buffer(.014))
    for g in getattr(q, 'geoms', [q]):
        if g.geom_type != 'Polygon' or g.area < .05: continue
        n = g.centroid; wet = pg.buffer(.1).intersection(g).area / g.area
        floor.append(dict(p=pts(g, .012), c=[n.x, n.y], h=float(rng.normal(0, .02) - (.05 if wet > .45 else 0)),
                          t=[float(rng.normal(0, .010)), float(rng.normal(0, .010))], v=float(rng.uniform(.84, 1.14))))
json.dump(dict(arches=arches, wall=wall, floor=floor, columns=[X(c) for c in COLUMNS], grate=GRATE,
               puddles=[pts(g, .01) for g in pg.geoms], banners=[X(492), X(1076), X(1466)], S=S, CX=CX), open(sys.argv[1] + '/geo.json', 'w'))
print(len(wall), len(floor))
