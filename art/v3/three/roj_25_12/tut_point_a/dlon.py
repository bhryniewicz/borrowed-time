"""Rzezba dloni (pola odleglosci, numba): kosci palcow z kinematyki -> wysokosc, normalna, id czesci, paznokiec."""
import numpy as np
from numba import njit, prange

def rot(ax, a):
    c, s = np.cos(a), np.sin(a); x, y, z = ax
    return np.array([[c+x*x*(1-c), x*y*(1-c)-z*s, x*z*(1-c)+y*s], [y*x*(1-c)+z*s, c+y*y*(1-c), y*z*(1-c)-x*s],
                     [z*x*(1-c)-y*s, z*y*(1-c)+x*s, c+z*z*(1-c)]])

LEN = {'i': (54, 33, 24), 'm': (55, 35, 24), 'r': (51, 33, 23), 'p': (39, 24, 20)}
MCP = {'i': (92, 26, 3), 'm': (97, 7, 7), 'r': (91, -12, 4), 'p': (81, -29, -2)}
RAD = {'i': (11.2, 9.6, 8.6, 6.6), 'm': (11.6, 10, 9, 7.2), 'r': (11, 9.6, 8.6, 7), 'p': (9.6, 8.4, 7.6, 6.2)}

def finger(k, flex, spread=0.):
    """flex: zgiecia MCP/PIP/DIP w stopniach; uklad (przod, bok-wskazujacy, grzbiet)"""
    p = np.array(MCP[k], float); d = np.array([1., 0, 0]); n = np.array([0, 0, 1.])
    R = rot((0, 0, 1), np.deg2rad(spread)); d = R@d; pts = [p]; ns = []
    ax = np.cross(n, d)
    for L, f in zip(LEN[k], flex):
        R = rot(ax, np.deg2rad(f)); d = R@d; n = R@n; p = p+d*L; pts.append(p); ns.append(n)
    return pts, ns

def build(pose):
    """lista stozkow: a, b, ra, rb, grupa, k_laczenia; paznokcie: srodek, kierunek, normalna"""
    C = []; N = []; g = 1
    add = lambda a, b, ra, rb, grp, k: C.append([*a, *b, ra, rb, grp, k])
    for k in 'imrp':
        m = np.array(MCP[k], float); base = np.array([4, m[1]*.52, 0])
        add(base, m-[6, 0, 3], 13, 12.5, 0, 13)                       # srodrecze
        add(base+[10, 0, 11.5], m+[-4, 0, 7.2], 2.0, 3.0, 0, 5)       # sciegno
        add(m+[0, 0, 1.5], m+[2, 0, 1.5], RAD[k][0]+1.2, RAD[k][0]+1, 0, 7)
    add((-60, 0, -2), (6, 0, -1), 21, 20, 0, 14); add((-60, 10, 0), (4, 9, 0), 17, 17, 0, 14)
    add((-6, -17, 8), (-4, -17, 8), 8, 8, 0, 9)                       # kostka lokciowa
    for k in 'imrp':
        pts, ns = finger(k, *pose[k]); r = RAD[k]
        for i in range(3):
            a, b = pts[i], pts[i+1]; mid = (a+b)/2
            add(a, mid, r[i]*1.02, (r[i]+r[i+1])/2*.90, g, 4); add(mid, b, (r[i]+r[i+1])/2*.90, r[i+1]*(1.05 if i < 2 else 1), g, 4)
        N.append([*(pts[3]-(pts[3]-pts[2])/LEN[k][2]*1.5), *((pts[3]-pts[2])/LEN[k][2]), *ns[2], r[3]*1.02, g]); g += 1
    T = [np.array(p, float) for p in pose['t']]; r = (13, 11, 9.6, 7.2)
    for i in range(3):
        mid = (T[i]+T[i+1])/2
        add(T[i], mid, r[i], (r[i]+r[i+1])/2*.93, g, 5 if i else 12); add(mid, T[i+1], (r[i]+r[i+1])/2*.93, r[i+1]*1.03, g, 5)
    add((14, 12, -8), T[1], 15, 12, g, 14)
    d = (T[3]-T[2])/np.linalg.norm(T[3]-T[2]); nn = np.array(pose.get('tn', (0, .7, .7)), float); nn -= d*(nn@d); nn /= np.linalg.norm(nn)
    N.append([*(T[3]-d*1.5), *d, *nn, r[3]*1.05, g])
    return np.array(C), np.array(N)

@njit(cache=True, fastmath=True)
def cone(px, py, pz, c):
    bx, by, bz = c[3]-c[0], c[4]-c[1], c[5]-c[2]; qx, qy, qz = px-c[0], py-c[1], pz-c[2]
    L = bx*bx+by*by+bz*bz; t = (qx*bx+qy*by+qz*bz)/L; t = min(1., max(0., t)); r = c[6]+(c[7]-c[6])*t
    return np.sqrt((qx-bx*t)**2+(qy-by*t)**2+(qz-bz*t)**2)-r

@njit(cache=True, fastmath=True)
def field(x, y, z, C, ng, ds):
    for g in range(ng): ds[g] = 1e3
    for i in range(C.shape[0]):
        g = int(C[i, 8]); d = cone(x, y, z, C[i]); k = C[i, 9]
        h = max(k-abs(ds[g]-d), 0.)/k; ds[g] = min(ds[g], d)-h*h*k*.25
    # palce wyrastaja z dloni, miedzy soba ostra szczelina
    best = ds[0]; idd = 0
    for g in range(1, ng):
        k = 7. if g < ng-1 else 12.; h = max(k-abs(ds[g]-ds[0]), 0.)/k; v = min(ds[g], ds[0])-h*h*k*.25
        if ds[g] < ds[0] and v < best+1e-6: idd = g
        best = min(best, v)
    return best, idd

@njit(cache=True, parallel=True, fastmath=True)
def march(w, h, sc, M, ox, oy, C, N, ng):
    Z = np.full((h, w), -999., np.float32); NR = np.zeros((h, w, 3), np.float32); ID = np.full((h, w), -1, np.int32); NL = np.zeros((h, w), np.float32); AO = np.ones((h, w), np.float32)
    for j in prange(h):
        ds = np.zeros(ng)
        for i in range(w):
            wx = i/sc-ox; wy = j/sc-oy; wz = 95.
            for _ in range(90):
                x = M[0, 0]*wx+M[1, 0]*wy+M[2, 0]*wz; y = M[0, 1]*wx+M[1, 1]*wy+M[2, 1]*wz; z = M[0, 2]*wx+M[1, 2]*wy+M[2, 2]*wz
                d, g = field(x, y, z, C, ng, ds)
                if d < .06 or wz < -110: break
                wz -= d*.92
            if d < .5 and wz > -110:
                Z[j, i] = wz; ID[j, i] = g; e = .7
                gx = field(x+e, y, z, C, ng, ds)[0]-field(x-e, y, z, C, ng, ds)[0]; gy = field(x, y+e, z, C, ng, ds)[0]-field(x, y-e, z, C, ng, ds)[0]; gz = field(x, y, z+e, C, ng, ds)[0]-field(x, y, z-e, C, ng, ds)[0]
                l = np.sqrt(gx*gx+gy*gy+gz*gz)+1e-9; gx /= l; gy /= l; gz /= l
                for a in range(3): NR[j, i, a] = M[a, 0]*gx+M[a, 1]*gy+M[a, 2]*gz
                o = 0.
                for q in (4., 9., 16.): o += max(0., q-field(x+gx*q, y+gy*q, z+gz*q, C, ng, ds)[0])/q
                AO[j, i] = max(0., 1-o*.5)
                for q in range(N.shape[0]):
                    if int(N[q, 10]) != g: continue
                    dx, dy, dz = x-N[q, 0], y-N[q, 1], z-N[q, 2]; r = N[q, 9]
                    u = dx*N[q, 3]+dy*N[q, 4]+dz*N[q, 5]; b = dx*N[q, 6]+dy*N[q, 7]+dz*N[q, 8]
                    s2 = max(0., dx*dx+dy*dy+dz*dz-u*u-b*b); uu = (u+r*.35)/(r*1.35)
                    if b > 0: NL[j, i] = max(NL[j, i], min(1., max(0., (1-(uu**4+(np.sqrt(s2)/(r*.78))**4))*3)))
    return Z, NR, ID, NL, AO

def sculpt(pose, w, h, sc, ox, oy, roll=35, yaw=0, pitch=0):
    """swiat: x w prawo (do rekawa), y w dol, z do widza; dlon wskazuje w lewo"""
    B = np.array([[-1, 0, 0], [0, -1, 0], [0, 0, 1.]])                 # przod->-x, bok wskazujacy->gora, grzbiet->widz
    M = rot((0, 0, 1), np.deg2rad(pitch))@rot((0, 1, 0), np.deg2rad(yaw))@rot((1, 0, 0), np.deg2rad(roll))@B
    C, N = build(pose)
    out = march(w, h, sc, M, ox, oy, C.astype(np.float64), N.astype(np.float64), 6)
    tip = M@finger('i', *pose['i'])[0][3]
    return out, (tip[0]+ox, tip[1]+oy)

REST = {'i': ((-4, 7, 5), 2), 'm': ((62, 98, 48), 0), 'r': ((68, 98, 46), 0), 'p': ((72, 92, 42), -3),
        't': [(16, 24, -12), (50, 44, -26), (84, 34, -34), (108, 16, -36)], 'tn': (0, .9, .3)}
if __name__ == '__main__':
    import cv2, sys
    rows = []
    for roll in (-40, 0, 25, 50):
        r = []
        for yaw in (-22, 0, 22):
            (Z, N, I, L, A), t = sculpt(REST, 640, 440, 2, 225, 110, roll, yaw)
            v = np.clip(N@np.array([-.2, -.75, .62]), 0, 1)*A*.8+.15; v = np.where(I >= 0, v+L*.25, .1); r.append(v)
        rows.append(np.hstack(r))
    cv2.imwrite('/tmp/claude-0/s/944135267093/scratchpad/samouczek/wgrze/tut_point_a/k.png', cv2.resize(np.vstack(rows)*255, None, fx=.6, fy=.6, interpolation=cv2.INTER_AREA))
