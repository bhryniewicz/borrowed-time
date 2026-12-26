"""Reka prowadzacej: rekaw habitu, blada dlon (dlon.py), lancuszek i identyfikator. Malarstwo: farba.py + szybki pedzel numba.
python3 reka.py [podglad]  -> _hand, _tap (+ _bare bez identyfikatora i osobny _badge)"""
import json, sys, numpy as np, cv2, farba as F
from numba import njit
from farba import rgb, sm, blur, ramp, spline, ink, over
import dlon
W, H, K = 1240, 340, 2; TW = 440; PX, PY = 262, 118                      # nadgarstek
F.W, F.H, F.K = W, H, K; F.Y, F.X = np.mgrid[0:H, 0:W].astype(np.float32); X, Y = F.X, F.Y
OUT = '/home/user/borrowed-time/assets/sprites/v3/roj/tut_point_a_'
TMP = '/tmp/claude-0/s/944135267093/scratchpad/samouczek/wgrze/tut_point_a/'
HAB = [(0, '#08060b'), (.22, '#120f18'), (.45, '#1e1826'), (.68, '#30273c'), (.88, '#4b3f58'), (1, '#6d5f74')]
SKIN = [(0, '#1c131b'), (.22, '#46343f'), (.45, '#7f6769'), (.68, '#b89d94'), (.87, '#e0cbbd'), (1, '#f5e6d8')]
BR = np.stack(F.BR)
L0 = np.array([-.22, -.80, .56]); L0 /= np.linalg.norm(L0)

@njit(cache=True, fastmath=True)
def stamp(out, br, P):
    h, w = out.shape[:2]
    for i in range(P.shape[0]):
        x, y, t, l, wd, op, c0, c1, c2, bi = P[i]; ca, sa = np.cos(t), np.sin(t); hx = abs(ca)*l/2+abs(sa)*wd/2+1; hy = abs(sa)*l/2+abs(ca)*wd/2+1
        b = br[int(bi)]
        for j in range(max(0, int(y-hy)), min(h, int(y+hy)+1)):
            for k in range(max(0, int(x-hx)), min(w, int(x+hx)+1)):
                u = (ca*(k-x)+sa*(j-y))/l*95+47.5; v = (-sa*(k-x)+ca*(j-y))/wd*31+15.5
                if u < 0 or v < 0 or u >= 95 or v >= 31: continue
                a, e = int(u), int(v); fu, fv = u-a, v-e
                s = ((b[e, a]*(1-fu)+b[e, a+1]*fu)*(1-fv)+(b[e+1, a]*(1-fu)+b[e+1, a+1]*fu)*fv)*op; q = 1-s
                out[j, k, 0] = out[j, k, 0]*q+s*c0; out[j, k, 1] = out[j, k, 1]*q+s*c1; out[j, k, 2] = out[j, k, 2]*q+s*c2; out[j, k, 3] = out[j, k, 3]*q+s

def paint2(C, A, th, passes, seed, jit=.05, base=None):
    """C, A, th juz na plotnie x2; pociagniecia tylko w srodku sylwetki"""
    r = np.random.default_rng(seed); hh, ww = A.shape
    a0 = blur(cv2.erode(A, np.ones((3, 3))), .6); out = np.dstack([C*a0[..., None], a0]).astype(np.float32) if base is None else base
    for Lp, Wp, step, op, sel in passes:
        gy, gx = np.mgrid[0:hh:step, 0:ww:step]; n = gy.size; y = gy.ravel()+r.integers(0, step, n); x = gx.ravel()+r.integers(0, step, n)
        R = r.random((n, 7)); G = r.normal(0, 1, (n, 5)); BI = r.integers(0, len(BR), n)
        ok = (y < hh) & (x < ww); y = np.minimum(y, hh-1); x = np.minimum(x, ww-1); ok &= A[y, x] > .6
        if sel is not None: ok &= sel[y, x] > R[:, 4]
        i = np.nonzero(ok)[0]; i = i[np.argsort(R[i, 5])]; c = C[y[i], x[i]]*(1+G[i, 0:1]*jit)+G[i, 1:4]*jit*.12
        P = np.column_stack([x[i], y[i], th[y[i], x[i]]+G[i, 4]*.13+np.pi*(R[i, 0] < .5), Lp*(.65+.7*R[i, 1]), Wp*(.7+.6*R[i, 2]), np.full(len(i), op), np.clip(c, 0, 1), BI[i]])
        stamp(out, BR, P.astype(np.float64))
    return out

def flow_of(lum, s=7):
    gx = cv2.Sobel(lum, cv2.CV_32F, 1, 0); gy = cv2.Sobel(lum, cv2.CV_32F, 0, 1)
    return .5*np.arctan2(2*blur(gx*gy, s), blur(gx*gx, s)-blur(gy*gy, s))+np.pi/2

def shade(n, occ, rmp, key=1., amb=.10, wob=None, steps=7, rk=.42):
    v = amb+key*np.clip((n@L0+.12)/1.12, 0, 1)**1.15*.95
    v = v*occ+(0 if wob is None else wob)
    q = v*steps; v = (np.floor(q)+sm(.25, .75, q-np.floor(q)))/steps*.72+v*.28
    c = ramp(v, rmp); red = np.clip(n@np.array([-.35, .88, .30]), 0, 1)**2.6*occ
    return np.clip(c+red[..., None]*rgb('#7a1c26')*rk, 0, 1), v

# ---------------------------------------------------------------- DLON
def hand(pose, dx=0, dy=0, pitch=0, seed=3):
    sc = K*2                                                               # rzezba x2 gestsza niz plotno
    (Z, N, I, NL, AO), tip = dlon.sculpt(pose, 330*sc, 300*sc, sc, PX+dx, PY+dy, 19, 15, pitch)
    f = lambda a, m=cv2.INTER_AREA: cv2.resize(a, (330*K, 300*K), interpolation=m)
    m = f((I >= 0).astype(np.float32)); N = f(np.where((I >= 0)[..., None], N, 0)); AO = f(AO); NL = f(NL)
    zz = np.where(I >= 0, Z, -60.).astype(np.float32)
    # tusz: krawedzie glebi i granice palcow
    st = np.maximum(np.abs(zz-cv2.copyMakeBorder(zz, 0, 2, 0, 0, cv2.BORDER_REPLICATE)[2:]), np.abs(zz-cv2.copyMakeBorder(zz, 0, 0, 0, 2, cv2.BORDER_REPLICATE)[:, 2:]))
    inn = ((st > 3.2) & (cv2.erode((I >= 0).astype(np.uint8), np.ones((9, 9))) > 0)).astype(np.uint8)
    hh, ww = m.shape; yy, xx = np.mgrid[0:hh, 0:ww]/K
    wob = F.noise(seed, 9, (hh, ww))*.022+F.noise(seed+1, 2.2, (hh, ww))*.012
    # cien palcow na dloni: przesuniete w dol maksimum glebi
    zs = blur(f(zz), 1.5); sh = np.zeros_like(zs)
    for k in (6, 12, 18, 26): sh = np.maximum(sh, sm(4, 11, np.roll(np.roll(zs, k, 0), k//3, 1)-zs-k*.35))
    occ = np.clip(AO, .25, 1)**.9*(1-.50*blur(sh, 1.6))
    occ = occ*(1-.86*sm(286, 322, xx))                                      # ginie w glebi rekawa
    c, v = shade(N, occ, SKIN, 1.04, .15, wob)
    # stawy i opuszki lekko sine-rozowe, zyly
    joint = np.clip(F.noise(seed+2, 14, (hh, ww)), 0, 2)*.05; c = np.clip(c*(1-joint[..., None]*np.array([.2, 1.2, 1.0])), 0, 1)
    nl = blur((NL > .45).astype(np.float32), .8); c = c*(1-nl[..., None]*.85)+nl[..., None]*.85*np.clip(ramp(v*.85+.10, [(0, '#2a1a22'), (.5, '#86605f'), (1, '#d9b3a4')]), 0, 1)
    th = flow_of(blur(c.mean(-1), 1.4)+.5*blur(m, 3), 6)
    L = paint2(c, m, th, [(46, 15, 9, .7, None), (26, 9, 6, .75, None), (15, 5, 4, .75, None)], seed, .035)
    # kreskowanie w cieniu
    dark = sm(.42, .16, v)*m; ce = np.zeros_like(c)+rgb('#120c13')
    L = paint2(ce, m, np.full(m.shape, 2.2, np.float32)+.25*F.noise(seed+4, 30, (hh, ww)), [(20, 2.6, 5, .62, dark*.55)], seed+9, .0, L)
    hi = sm(.84, .97, v)*m; L = paint2(np.zeros_like(c)+rgb('#fbeee0'), m, th, [(16, 3.2, 6, .6, hi*.5)], seed+11, .0, L)
    M = blur((m > .5).astype(np.float32), .7)
    var = np.clip(1+.45*F.noise(seed+5, 12, (hh, ww)), .35, 2)
    d_out = cv2.distanceTransform((m < .5).astype(np.uint8), 2, 5); e_out = sm(3.4*var+.9, 3.4*var-.7, d_out)*(m < .75)
    d_in = cv2.distanceTransform(1-cv2.resize(inn, (ww, hh), interpolation=cv2.INTER_AREA if False else cv2.INTER_NEAREST), 2, 5); e_in = sm(1.7*var+.8, 1.7*var-.6, d_in)*M
    nr = np.abs(blur((NL > .45).astype(np.float32), 1.0)-.5); e_n = sm(.40, .15, nr)*(blur((NL > .45).astype(np.float32), 1.0) > .08)*.75*M
    e = np.maximum(np.maximum(e_out, e_in), e_n)*sm(334, 316, xx)
    L *= np.maximum(M, 0)[..., None]; e = blur(e, .55)[..., None]*.96; L *= 1-e; L[..., :3] += e*rgb('#0f0a10'); L[..., 3:] += e
    G = np.zeros((H*K, W*K, 4), np.float32); G[:hh, :ww] = L
    # zmarszczki na stawach palca wskazujacego
    return G, tip

# ---------------------------------------------------------------- REKAW
CX, CY, RX, RY, TILT = 306, 142, 30, 73, -.13
def ell(k=1., a0=0, a1=2*np.pi, n=60):
    a = np.linspace(a0, a1, n); u, v = np.cos(a)*RX*k, np.sin(a)*RY*k; return np.stack([CX+u*np.cos(TILT)-v*np.sin(TILT), CY+u*np.sin(TILT)+v*np.cos(TILT)], 1)
def sleeve():
    xs = np.linspace(CX, W+30, 40); r = np.random.default_rng(12)
    lump = lambda s, a: np.interp(xs, np.linspace(CX, W+30, 15), np.random.default_rng(s).normal(0, a, 15))
    t = (xs-CX)/(W-CX); top = 70-22*t+lump(1, 4.)*np.clip(t*8, 0, 1); bot = 214+70*np.clip(t*1.9, 0, 1)**.7+lump(2, 6.)*np.clip(t*8, 0, 1)
    right = ell(1, np.pi/2, -np.pi/2, 30)
    edge = np.vstack([np.stack([xs, top], 1)[1:], np.stack([xs, bot], 1)[::-1][:-1], right])
    s = F.poly(edge, False, K); s = blur(s, .7)
    ys, xx = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K; T = np.interp(xx[0], xs, top); B = np.interp(xx[0], xs, bot)
    q = np.clip((ys-T)/(B-T), 0, 1); R = (B-T)/2; h = R*np.sqrt(np.clip(1-(2*q-1)**2, 0, 1))*.75
    # faldy: skosne, zbiegaja sie przy mankiecie i lokciu; ostre zalamanie po dolnej stronie
    fs = []
    for i in range(30):
        x0 = 300+i*32+r.normal(0, 14); ln = r.uniform(170, 380); q0 = r.uniform(.05, .75); q1 = np.clip(q0+r.uniform(.05, .42), 0, 1.02); fs.append((x0, ln, q0, q1, r.uniform(7, 15), r.uniform(10, 21)))
    for x0, ln, q0, q1 in ((302, 330, .12, .30), (304, 420, .34, .66), (308, 300, .60, .93), (300, 240, .82, 1.0)): fs.append((x0, ln, q0, q1, 15, 17))
    lines = []
    for x0, ln, q0, q1, am, wd in fs:
        u = (xx-x0)/ln; yc = (T+(B-T)*(q0+(q1-q0)*u**1.25 if False else 0))
        uu = np.clip(u, 0, 1); yc = T+(B-T)*(q0+(q1-q0)*uu**1.3)+5*np.sin(uu*5+x0)
        d = ys-yc; tap = np.clip(np.sin(np.pi*uu), 0, 1)**.6*((u > 0) & (u < 1)) if x0 > 312 else np.sqrt(np.clip(1-uu, 0, 1))*(u > -.2)
        h = h+am*tap*np.where(d < 0, np.exp(-(d/wd)**2), np.exp(-(d/(wd*.36))**2)); lines.append((x0, ln, q0, q1, am))
    h = h+F.noise(31, 26, h.shape)*1.4+F.noise(32, 5, h.shape)*.16
    h = blur(h, 1.1); n = np.stack(F.normals(h, K*.95), -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    cav = np.clip(1-(blur(h, 15)-h)*.075, .28, 1.12)
    edge_d = xx-(CX+RX*np.sqrt(np.clip(1-((ys-CY)/RY)**2, 0, 1)))
    c, v = shade(n, cav, HAB, 1.0, .11, F.noise(33, 7, h.shape)*.025, rk=.22)
    # czerwona lamowka przy mankiecie
    lam = sm(5, 6.5, edge_d)*sm(16.5, 15, edge_d)
    th = flow_of(blur(v, 2)+.2*blur(s, 4), 10)
    L = paint2(c, s, th, [(110, 24, 13, .7, None), (62, 13, 8, .75, None), (32, 6, 5, .7, None)], 21, .06)
    lb = blur(((edge_d > 4) & (edge_d < 17)).astype(np.float32), .7)*(s > .5); tr = ramp(v*1.0+.06, [(0, '#17060a'), (.4, '#4a1017'), (.75, '#871b25'), (1, '#b8343a')])
    Lt = paint2(tr, lb, 1.57+.25*(ys-CY)/RY*-3, [(26, 8, 5, .8, None), (14, 4, 4, .8, None)], 22, .06); Lt *= lb[..., None]; over(L, Lt)
    dark = sm(.34, .10, v)*s; L = paint2(np.zeros_like(c)+rgb('#08060b'), s, th, [(40, 3.0, 6, .7, dark*.55)], 23, 0, L)
    hi = sm(.62, .85, v)*s*(1-lam); L = paint2(np.zeros_like(c)+rgb('#7d6e86'), s, th, [(34, 2.6, 7, .5, hi*.5)], 24, .06, L)
    for i, (x0, ln, q0, q1, am) in enumerate(lines):
        if am < 9: continue
        uu = np.linspace(.04, .8, 7); px = x0+uu*ln; py = np.interp(px, xs, top)+np.interp(px, xs, bot-top)*(q0+(q1-q0)*uu**1.3)+5*np.sin(uu*5+x0)+am*.42
        ok = (px < W+20) & (px > CX+RX*.6); 
        if ok.sum() > 3: ink(L, list(zip(px[ok], py[ok])), 2.0+am*.08, '#07050a', .85, i)
    L *= blur((s > .4).astype(np.float32), .8)[..., None]
    P = [(x, y) for x, y in zip(xs[::3], top[::3]) if x > CX+4]; ink(L, [tuple(ell(1, -np.pi/2, -np.pi/2, 1)[0])]+P, 3.4, '#08060b', .97, 40, False)
    P = [(x, y) for x, y in zip(xs[::3], bot[::3]) if x > CX+4]; ink(L, [tuple(ell(1, np.pi/2, np.pi/2, 1)[0])]+P, 4.2, '#08060b', .97, 41, False)
    for g in (4.2, 17): ink(L, [(x+g, y) for x, y in ell(1, -np.pi/2, np.pi/2, 9)][1:-1], 1.8, '#08060b', .85, 45+int(g), False)
    ink(L, [tuple(p) for p in ell(1, -np.pi/2, np.pi/2, 9)], 3.2, '#08060b', .97, 42, False)
    # wnetrze: daleka strona mankietu + lamowka
    U = np.zeros_like(L); m = blur(F.poly(ell(1.0), False, K), .7); lv = .05+.34*sm(CX+4, CX-RX, xx)*sm(CY-RY*1.1, CY+RY, ys)+F.noise(35, 6, h.shape)*.02
    c = ramp(lv, HAB); U = paint2(c, m, np.full(m.shape, 1.45, np.float32), [(50, 14, 8, .7, None), (28, 6, 5, .7, None)], 25, .07)
    U *= m[..., None]; ink(U, [tuple(p) for p in ell(.95, np.pi*.52, np.pi*1.48, 9)], 6.5, '#741620', .95, 43, False); ink(U, [tuple(p) for p in ell(1.0, np.pi*.48, np.pi*1.52, 9)], 3, '#08060b', .97, 44, False)
    for i, (x, y) in enumerate(ell(1, np.pi*.42, np.pi*.62, 6)): ink(U, [(x, y), (x-2+i, y+7), (x-4+i*2, y+12+i % 3*4)], 1.6, '#1a141f', .9, 50+i)  # nitki
    clip = np.where(xx < CX, 1., (edge_d < 0).astype(np.float32)); clip = blur(clip, .7)
    return U, L, clip

# ---------------------------------------------------------------- LANCUSZEK I IDENTYFIKATOR
def links(L, pts, r=(4.6, 3.1), step=6.2, lit_=1.):
    q = spline(pts, 40); d = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; n = int(d[-1]/step)
    for i in range(n+1):
        x, y = [np.interp(i*step, d, q[:, a]) for a in (0, 1)]; x2, y2 = [np.interp(i*step+1, d, q[:, a])-np.interp(i*step-1, d, q[:, a]) for a in (0, 1)]; a = np.degrees(np.arctan2(y2, x2))
        rr = (r[0]*K, (r[1] if i % 2 else 1.3)*K); c = (int(x*K*8), int(y*K*8)); ax = (int(rr[0]*8), int(rr[1]*8))
        for col, w, off in (((.035, .03, .045, 1), 7, 0), ((.40, .39, .45, 1), 3, 0), ((.86, .84, .86, 1), 1, -6)):
            cv2.ellipse(L, (c[0]+off, c[1]+off), ax, a, 0 if w > 1 else 170, 360 if w > 1 else 290, tuple(v*(lit_ if w < 7 else 1) for v in col[:3])+(1,), w, cv2.LINE_AA, 3)
PIV = (257, 142)                                                            # zaczep identyfikatora na spodzie nadgarstka
def bracelet(dx=0, dy=0):
    L = np.zeros((H*K, W*K, 4), np.float32); a = np.linspace(-1.25, 1.35, 9); links(L, [(PX-13+dx+19*np.cos(t)+3*np.sin(t), PY+1+dy+26*np.sin(t)) for t in a]); return L
def badge():
    """plotno 90x150, zaczep w (45, 8)"""
    o = (F.W, F.H, F.X, F.Y); F.W, F.H = 90, 150; F.Y, F.X = np.mgrid[0:150, 0:90].astype(np.float32); x, y = F.X, F.Y
    L = np.zeros((150*K, 90*K, 4), np.float32); links(L, [(45, 8), (44, 24), (45, 45)])
    P = np.array([(16, 50), (74, 47), (76, 128), (19, 131)], float); m = F.poly(P, False)
    c = ramp(.80-.0022*(x-16)-.0030*(y-50)+F.noise(5, 5, (150, 90))*.03, [(0, '#4a3b42'), (.5, '#9d8a83'), (1, '#e2d0c1')])
    def put(q, col, s=False):
        nonlocal c; mm = F.poly(q, s)[..., None]; c = c*(1-mm)+rgb(col)*mm
    put([(16, 50), (74, 47), (75, 61), (17, 64)], '#7c1a25'); put([(22, 70), (50, 68.5), (51, 103), (23, 104)], '#6f6272')
    HD = [(36, 73), (43, 80), (45, 90), (49.5, 101), (24, 103), (28, 91), (29.5, 80)]
    b = F.paint(c, m, [(30, 10, 6, .8, 0), (14, 5, 4, .85, .3)], 71, jit=.04)
    b = np.ascontiguousarray(b)
    b *= blur(F.poly(P, False, K), .6)[..., None]; a = F.poly(HD, True, K)[..., None]; b = b*(1-a)+a*np.append(rgb('#1a1420'), 1); a = F.poly([(36.3, 79), (41, 85), (41, 93), (37, 98), (32.5, 93), (32, 85)], True, K)[..., None]; b = b*(1-a)+a*np.array([.01, .01, .015, 1])
    for q in ((34.2, 88), (39.2, 87.6)): cv2.circle(b, (int(q[0]*K*8), int(q[1]*K*8)), int(2*K*8), (.72, .86, .74, 1), -1, cv2.LINE_AA, 3)
    b = b.astype(np.float32); ink(b, [(22, 70), (50, 68.5), (51, 103), (23, 104), (22, 70)], 1.4, '#17121b', .95, 6, False)
    for yy, x1 in ((74, 69), (81, 66), (88, 70), (95, 62), (113, 49), (121, 43)): ink(b, [(55 if yy < 100 else 25, yy+.8), (x1, yy)], 1.5, '#4a3b45', .85, int(yy), False)
    put_ = F.poly([(62, 104), (69, 107), (72, 114), (69, 122), (61, 124), (54, 120), (53, 112), (56, 106)]); s = F.paint(ramp(.62-.025*(x-62)-.03*(y-114), [(0, '#5a0f18'), (.6, '#861a24'), (1, '#b03036')]), put_, [(14, 6, 4, .85, 0)], 72); over(b, s)
    ink(b, [(62.5, 109), (62.5, 119)], 1.8, '#4a0b13', .95, 3); ink(b, [(58, 112.5), (67, 112.5)], 1.8, '#4a0b13', .95, 4)
    for A, B in zip(P, np.roll(P, -1, 0)): ink(b, [tuple(A), tuple((A+B)/2+.6), tuple(B)], 3, '#0b090d', .97, int(A[0]), False)
    ink(b, [(36, 49), (54, 48)], 9, '#14121a', .97, 8, False); ink(b, [(38, 46), (52, 45.2)], 2.2, '#9a97a6', .9, 9); over(L, b)
    F.W, F.H, F.X, F.Y = o; return L
def place(B, ang, dx=0, dy=0):
    M = cv2.getRotationMatrix2D((45*K, 8*K), ang, 1); M[0, 2] += (PIV[0]+dx-45)*K; M[1, 2] += (PIV[1]+dy-8)*K
    return cv2.warpAffine(B, M, (W*K, H*K), flags=cv2.INTER_CUBIC).clip(0, 1)

def drop(dst, layer, dx, dy, s, op):
    a = np.roll(np.roll(blur(layer[..., 3], s*K), int(dy*K), 0), int(dx*K), 1)*op*dst[..., 3]; dst[..., :3] *= (1-a)[..., None]
def small(L):
    a = cv2.resize(np.clip(L, 0, 1), (L.shape[1]//K, L.shape[0]//K), interpolation=cv2.INTER_AREA); return a
def save(name, a):
    al = np.maximum(a[..., 3:], 1e-4); c = np.where(a[..., 3:] > .004, a[..., :3]/al, .04); im = np.dstack([c[..., ::-1], a[..., 3:]]); cv2.imwrite(name, (np.clip(im, 0, 1)*255+.5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])

R = dlon.REST
def pose(i, t=0., rest=0.):
    p = dict(R); p['i'] = (i, 2)
    for k, g in (('m', 1), ('r', .8), ('p', .6)): a, s = R[k]; p[k] = (tuple(v+rest*g for v in a), s)
    T = [np.array(q, float) for q in R['t']]; T[2] = T[2]+[-3*t, 4*t, 0]; T[3] = T[3]+[-6*t, 8*t, 0]; p['t'] = T; return p
#            zgiecie palca         dx   dy  pochyl kciuk piesc badge
TAP = [((-4, 7, 5),              0,   0,   0,   0,   0,  0),
       ((-13, 20, 12),           8,  -2,  1.5, .6,  -3, -5),
       ((-21, 34, 18),          14,  -4,   3,  1,   -6, -11),
       ((-6, 6, 3),             -4,   0,   0,  .3,   2,  4),
       ((3, 0, -9),            -10,   1,  -1, -.4,   4, 15),
       ((-2, 4, -2),            -6,   0,   0,   0,   2, 12),
       ((-8, 13, 8),             3,  -1,  .8,  .3,  -1, -7),
       ((-5, 9, 6),              1,   0,  .3,  .1,   0, -4)]
def marks(L, tip, k):
    """kreski stukniecia: krotkie pociagniecia jasnego tuszu przed palcem"""
    for i, a in enumerate((122, 158, 196, 234)):
        a = np.deg2rad(a); d = np.array([np.cos(a), -np.sin(a)]); r0, r1 = (13, 30+(i in (1, 2))*7) if k == 0 else (25, 37+(i in (1, 2))*6); p = np.array(tip)+[5, 1]
        q = [tuple(p+d*r0), tuple(p+d*(r0+r1)/2+[0, .8]), tuple(p+d*r1)]; ink(L, q, 6.2-1.6*k, '#0d0c0f', .85, i); ink(L, q, 3.4-k, '#f3d8d8', 1, i)

if __name__ == '__main__':
    quick = 'podglad' in sys.argv; U, S, clip = sleeve(); B = badge(); full = []; bare = []; tips = []
    for f in ([0, 4] if quick else range(len(TAP))):
        i, dx, dy, pt, t, fist, ba = TAP[f]; hnd, tip = hand(pose(i, t, fist), dx, dy, pt); tips.append([round(float(v), 1) for v in tip])
        br = bracelet(dx, dy); drop(hnd, br, 1, 4, 1.6, .7); over(hnd, br); hnd *= clip[..., None]
        L = U.copy(); drop(L, hnd, 4, 9, 6, .75); over(L, hnd); S2 = S.copy(); over(L, S2)
        if f in (4, 5): marks(L, tip, f-4)
        bare.append(small(L)); bd = place(B, ba, dx, dy); drop(L, bd, 4, 7, 3, .6); over(L, bd); full.append(small(L))
    n = TMP+'q_' if quick else OUT
    save(n+'hand.png', full[0]); save(n+'tap.png', np.hstack([a[:, :TW] for a in full]))
    if not quick: save(n+'hand_bare.png', bare[0]); save(n+'tap_bare.png', np.hstack([a[:, :TW] for a in bare])); save(n+'badge.png', small(B))
    json.dump({'tips': tips}, open(TMP+'tips.json', 'w')); print(tips)
