"""Moneta firmy do rzutu (CoinToss): stary, bity, brudny pieniadz kladziony pociagnieciami pedzla.
python3 moneta.py <katalog wyjsciowy> -> coin_toss.png: 17 klatek 340x340 w rzedzie. 0-15 = pelny obrot wokol osi poziomej
co 22,5 st. (0 = awers: rogaty demon i x2, 8 = rewers: melonik kontrolera), 16 = cien na druku. Bez renderu 3D: relief to mapa
wysokosci, z niej swiatlo z lewej-gory, na nim pociagniecia i urwany kontur; bok monety skladany z warstw."""
import sys, numpy as np, cv2
OUT = sys.argv[1].rstrip('/')+'/'; N = 900; CELL = 340; FR = 16; SS = 2; R = N*.49
r = np.random.default_rng(2712)
RAMP = np.array([[10, 8, 12], [34, 23, 26], [74, 49, 33], [124, 85, 41], [176, 130, 62], [218, 178, 102], [244, 222, 164]], np.float32)
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); X, Y = (xx-N/2)/R, (yy-N/2)/R; D = np.hypot(X, Y)

def noise(cell, seed):
    g = np.random.default_rng(seed).standard_normal((N//cell+3, N//cell+3)).astype(np.float32); n = cv2.resize(g, (N, N), interpolation=cv2.INTER_CUBIC); return n/n.std()
def ramp(v): i = np.linspace(0, 1, len(RAMP)); return np.stack([np.interp(v, i, RAMP[:, k]) for k in range(3)], -1).astype(np.float32)
def spl(p, n=16, closed=True):
    p = np.array(p, float); q = np.vstack([p[-1], p, p[0], p[1]]) if closed else np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); o = []
    for i in range(1, len(q)-2):
        a, b, c, d = q[i-1:i+3]; t = np.linspace(0, 1, n, endpoint=False)[:, None]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.vstack(o)
px = lambda p: np.asarray(p, float)*R+N/2
mir = lambda p: [(-x, y) for x, y in p]
def mask(p): m = np.zeros((N, N), np.uint8); cv2.fillPoly(m, [np.int32(px(p)*8)], 255, cv2.LINE_AA, 3); return m

class Face:
    def __init__(s, seed):
        s.h = noise(60, seed)*.0045+noise(17, seed+1)*.002; s.lines = []; s.seed = seed; s.lift = np.zeros((N, N), np.float32)
        s.h += np.clip(1-np.abs(D-.935)/.05, 0, 1)**.5*.10  # rant
        for a in np.linspace(0, 2*np.pi, 60, endpoint=False):  # perelki
            c = np.hypot(X-.835*np.cos(a), Y-.835*np.sin(a)); s.h += np.sqrt(np.clip(1-(c/.026)**2, 0, 1))*.035
        for q in (.885, .985): s.lines.append(np.array([(q*np.cos(a), q*np.sin(a)) for a in np.linspace(0, 2*np.pi, 260)]))
    def up(s, p, h=.10, w=.10, line=True, curve=True, glow=.13):
        p = spl(p) if curve else np.array(p, float); d = cv2.distanceTransform((mask(p) > 127).astype(np.uint8), cv2.DIST_L2, 5)/R
        s.h += np.sqrt(1-(1-np.clip(d/w, 0, 1))**2)*h
        if h > 0: s.lift = np.maximum(s.lift, mask(p)/255.*glow)
        if line: s.lines.append(np.vstack([p, p[:1]]))
    def cut(s, p, h=.09, w=.03, line=True, curve=True): s.up(p, -h, w, line, curve)
    def groove(s, p, w=.012, h=.05):
        m = np.zeros((N, N), np.float32); cv2.polylines(m, [np.int32(px(spl(p, closed=False))*8)], False, 1., max(1, int(w*R*2)), cv2.LINE_AA, 3); s.h -= blur(m, 3)*h

    def paint(s):
        H = blur(s.h, 2.2)*R; gx, gy = cv2.Sobel(H, cv2.CV_32F, 1, 0)/8, cv2.Sobel(H, cv2.CV_32F, 0, 1)/8
        nz = 1/np.sqrt(1+gx*gx+gy*gy); L = np.array([-.52, -.62, .59]); lam = (-gx*L[0]-gy*L[1]+L[2])*nz
        cav = blur(s.h, 16)-blur(s.h, 3)  # brud w zaglebieniach
        v = .26+blur(s.lift.astype(np.float32), 2)+.10*(D > .885)+(lam-.59)*.95-np.clip(cav, 0, 1)*4.2+np.clip(-cav, 0, 1)*1.7+(-X-Y)*.09+noise(90, s.seed+3)*.03+noise(24, s.seed+4)*.016
        v = np.clip(v, .05, .97); a, b, c = blur(gx*gx, 7), blur(gx*gy, 7), blur(gy*gy, 7); th = .5*np.arctan2(2*b, a-c)+np.pi/2; e = np.clip((a+c)*30, 0, 1)
        th = np.where(e > .25, th, -.7+.35*noise(200, s.seed+5)); g = np.random.default_rng(s.seed+9); im = ramp(v*.8)
        for wid, ln, n, op in ((26, 80, 1500, .9), (13, 46, 5200, .9), (6, 26, 11000, .85)):
            src = blur(v, wid*.28)
            for x, y in g.uniform(0, N-1, (n, 2)):
                if np.hypot(x-N/2, y-N/2) > R: continue
                t = th[int(y), int(x)]; dx, dy = np.cos(t), np.sin(t); l = ln*g.uniform(.5, 1.2)/2; w = wid*g.uniform(.6, 1.2); tone = src[int(y), int(x)]*g.uniform(.86, 1.14)
                nb = max(2, int(w/3)); bend = g.normal(0, .12)*l
                for k in range(nb):  # wlosie
                    o = (k/(nb-1)-.5)*w; l2 = l*g.uniform(.6, 1.1); ox, oy = x-dy*o, y+dx*o
                    if g.random() < .12: continue
                    pts = np.array([(ox-dx*l2, oy-dy*l2), (ox-dy*bend, oy+dx*bend), (ox+dx*l2, oy+dy*l2)])
                    cv2.polylines(im, [np.int32(pts*8)], False, tuple(map(float, ramp(np.clip(tone*g.uniform(.9, 1.1), 0, 1)))), max(1, int(w/nb*1.4)), cv2.LINE_AA, 3)
        for p in s.lines:  # urwany kontur tuszem, grubszy od strony cienia
            q = px(p); i = 0
            while i < len(q)-2:
                j = min(len(q)-1, i+int(g.uniform(14, 40))); seg = q[i:j+1]+g.normal(0, 1.2, 2); m = seg.mean(0); i = j if g.random() < .8 else j+3
                cv2.polylines(im, [np.int32(seg*8)], False, tuple(map(float, RAMP[0]+[4, 3, 4])), int(g.uniform(3, 8)), cv2.LINE_AA, 3)
        hi = np.clip((lam-.8)*6, 0, 1)*np.clip(noise(9, s.seed+7)*.7+.6, 0, 1); im += (ramp(np.full_like(v, .97))-im)*(blur(hi, 1.2)*.75)[..., None]
        for _ in range(26):  # rysy i obicia
            a0, q = g.uniform(0, 6.28), g.uniform(0, .9); p0 = px((q*np.cos(a0), q*np.sin(a0))); t = g.uniform(-1, .4); l = g.uniform(12, 70); p1 = p0+[np.cos(t)*l, np.sin(t)*l]
            cv2.line(im, tuple(map(int, p0*8)), tuple(map(int, p1*8)), tuple(map(float, RAMP[1])), 2, cv2.LINE_AA, 3); cv2.line(im, tuple(map(int, (p0+[1.5, 2])*8)), tuple(map(int, (p1+[1.5, 2])*8)), tuple(map(float, RAMP[4])), 1, cv2.LINE_AA, 3)
        return np.clip(im, 0, 255).astype(np.float32)

def demon():
    global px
    f = Face(100); keep = px; px = lambda p: keep(np.asarray(p, float)*.92+[0, -.075])
    for M in (list, mir):  # rogi, uszy
        f.up(M([(.13, -.36), (.27, -.40), (.44, -.38), (.56, -.50), (.56, -.66), (.47, -.74), (.62, -.67), (.72, -.52), (.69, -.32), (.52, -.18), (.32, -.16), (.18, -.20)]), .12, .09)
        for a in ((.30, -.41, .33, -.15), (.40, -.40, .46, -.17), (.50, -.44, .60, -.24), (.56, -.52, .70, -.38)): f.groove(M([(a[0], a[1]), ((a[0]+a[2])/2+.03, (a[1]+a[3])/2), (a[2], a[3])]), .010, .07)
        f.up(M([(.28, -.12), (.44, -.12), (.60, -.03), (.44, .02), (.29, .02)]), .06, .05)
    f.up([(0, -.44), (.17, -.38), (.30, -.22), (.32, -.02), (.25, .13), (.17, .24), (.09, .37), (0, .42), (-.09, .37), (-.17, .24), (-.25, .13), (-.32, -.02), (-.30, -.22), (-.17, -.38)], .13, .16)
    for M in (list, mir):
        f.up(M([(.03, -.12), (.13, -.19), (.27, -.24), (.29, -.18), (.16, -.10), (.05, -.05)]), .05, .035)  # brwi
        f.cut(M([(.06, -.03), (.14, -.10), (.25, -.13), (.23, -.03), (.14, .02)]), .13, .03)  # oczy
        f.up(M([(.12, -.02), (.16, -.08), (.20, -.07), (.17, -.02)]), .07, .02, False)
        f.groove(M([(.24, .06), (.17, .10), (.15, .20)]), .012, .08); f.cut(M([(.02, .15), (.06, .12), (.07, .16), (.03, .18)]), .08, .02, False)
        f.up(M([(.035, .235), (.075, .235), (.06, .31)]), .08, .02)  # kly
    f.up([(0, -.08), (.045, .06), (.07, .14), (0, .18), (-.07, .14), (-.045, .06)], .05, .05, False)
    f.cut([(-.16, .21), (0, .235), (.16, .21), (.09, .27), (0, .28), (-.09, .27)], .10, .02); f.groove([(0, -.40), (.01, -.30), (0, -.20)], .012, .07)
    px = keep; f.lines = f.lines[:2]+[l*.92+[0, -.075] for l in f.lines[2:]]
    # x2 pod broda brody w dolnej tarczy
    f.up(np.array([(-.33, .43), (-.26, .43), (-.185, .515), (-.11, .43), (-.04, .43), (-.145, .56), (-.03, .70), (-.105, .70), (-.185, .605), (-.265, .70), (-.34, .70), (-.225, .56)])*[1.22, 1.22]+[.0, -.105], .13, .035, curve=False, glow=.36)
    f.up(np.array([(.03, .46), (.09, .38), (.20, .36), (.31, .42), (.31, .52), (.22, .61), (.155, .665), (.33, .665), (.33, .74), (.02, .74), (.02, .67), (.18, .53), (.22, .47), (.18, .43), (.12, .44), (.09, .49)])*[1.22, 1.22]+[.01, -.105], .13, .035, curve=False, glow=.36)
    return f.paint()

def controller():
    f = Face(200)
    f.up([(-.66, .74), (-.60, .50), (-.36, .38), (-.16, .33), (0, .36), (.16, .33), (.36, .38), (.60, .50), (.66, .74), (0, .80)], .10, .14)
    f.up([(-.23, -.14), (.23, -.14), (.24, .10), (.18, .26), (.08, .37), (-.08, .37), (-.18, .26), (-.24, .10)], .11, .13)
    f.up([(-.40, -.17), (-.39, -.42), (-.29, -.62), (-.11, -.71), (.11, -.71), (.29, -.62), (.39, -.42), (.40, -.17), (0, -.12)], .15, .18)  # melonik
    f.cut([(-.40, -.27), (0, -.215), (.40, -.27), (.405, -.17), (0, -.12), (-.405, -.17)], .05, .02)
    f.up([(-.68, -.20), (-.56, -.17), (-.30, -.125), (0, -.11), (.30, -.125), (.56, -.17), (.68, -.20), (.60, -.08), (.32, .0), (0, .02), (-.32, .0), (-.60, -.08)], .15, .05)
    for q in (-.115, .115):  # okulary
        c = np.hypot(X-q, Y-.105); f.h -= np.clip((.075-c)/.02, 0, 1)*.10; f.h += np.clip(1-np.abs(c-.085)/.016, 0, 1)*.06
        f.lines.append(np.array([(q+.098*np.cos(a), .105+.098*np.sin(a)) for a in np.linspace(0, 6.3, 50)])); f.groove([(q-.04, .13), (q+.01, .07)], .006, -.05)
    f.groove([(-.09, .265), (0, .255), (.09, .265)], .014, .10); f.groove([(-.02, .16), (0, .20), (.025, .165)], .008, .05)
    for M in (list, mir): f.up(M([(.02, .42), (.17, .35), (.22, .47), (.12, .58)]), .06, .03); f.groove(M([(.22, .40), (.27, .56), (.12, .76)]), .012, .09)
    f.up([(-.055, .42), (.055, .42), (.04, .50), (.09, .70), (0, .78), (-.09, .70), (-.04, .50)], .08, .04)  # krawat
    return f.paint()

faces = demon(), controller()
if len(sys.argv) > 2: cv2.imwrite(OUT+'faces.png', np.hstack(faces)[..., ::-1])
S = CELL*SS; Rc = 148*SS; TH = 26*SS; u, w = np.mgrid[0:S, 0:S].astype(np.float32)[::-1]; cx = S/2
edge_n = np.interp(np.linspace(-1, 1, S), np.linspace(-1, 1, 90), np.random.default_rng(4).uniform(-.10, .10, 90))
def frame(i):
    a = 2*np.pi*i/FR; ca, sa = np.cos(a), np.sin(a); im = np.zeros((S, S, 4), np.float32); front = ca >= 0; k = max(abs(ca), .02)
    if abs(ca) < 1e-6: ca = 0.
    side = np.sign(sa) if abs(sa) > 1e-6 else 0
    # widoczna tarcza wysuwa sie przeciwnie do boku; bok: warstwy elips
    q = np.clip((u-cx)/Rc, -1, 1); phi = np.arcsin(q); reed = np.sin(phi*62)
    for z in np.linspace(-.5, .5, 60):
        oy = cx+z*TH*abs(sa)*(1 if ((sa > 0) == front) else -1); m = np.clip((1-np.hypot((u-cx)/Rc, (w-oy)/(Rc*k)))*Rc*k/1.5 if k > .05 else (1-np.abs(u-cx)/Rc)*Rc*(np.abs(w-oy) < 3)/1.5, 0, 1)
        v = .33+.24*np.cos(phi+.55)*(.55 if oy > cx else 1)+.07*reed+edge_n[None]*(1+0*u)-.20*(abs(z) > .44)-.1*z; c = np.dstack([ramp(np.clip(v, .03, .9)), np.full((S, S), 255, np.float32)])
        im = im*(1-m[..., None])+c*m[..., None]
    if k > .05:
        oy = cx+.5*TH*abs(sa)*(1 if ((sa > 0) == front) else -1); src = faces[0 if front else 1]; m = np.clip((1-np.hypot((u-cx)/Rc, (w-oy)/(Rc*k)))*Rc*k/1.5, 0, 1)
        mx, my = (u-cx)/Rc*R+N/2, (w-oy)/(Rc*k)*R+N/2; s = cv2.remap(cv2.GaussianBlur(src, (0, 0), 1.), mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR)
        tilt = sa*ca  # odchylona ku swiatlu – jasniej, od swiatla – ciemniej; smuga blasku przechodzi po tarczy
        b = 1+.42*tilt*(1 if front else 1); band = np.exp(-(((mx+my)/N-1-tilt*1.6)/.16)**2)*(.0 if abs(sa) < .1 else .55)
        s = s*b+(s*.9+18)*band[..., None]; im = im*(1-m[..., None])+np.dstack([s, np.full((S, S), 255, np.float32)])*m[..., None]
    A = im[..., 3]/255; wob = cv2.resize(np.random.default_rng(6).standard_normal((60, 60)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)*.8
    im = cv2.remap(im.astype(np.float32), (u+wob).astype(np.float32), (w+wob.T).astype(np.float32), cv2.INTER_LINEAR); A = im[..., 3]/255
    o = np.clip(blur(A, 2.2*SS)*3.0-.25, 0, 1)*np.clip(.92+wob*.1, .6, 1); A2 = np.maximum(A, o)  # obrys tuszem o nierownej grubosci
    rgb = im[..., :3]*A[..., None]+RAMP[0]*(1-A[..., None]); p = np.dstack([rgb*A2[..., None], A2*255]); p = cv2.resize(p, (CELL, CELL), interpolation=cv2.INTER_AREA)
    al = p[..., 3:]/255; return np.dstack([p[..., :3]/np.maximum(al, 1e-3), p[..., 3]])
def shadow():
    d = np.hypot(u-cx, w-cx)/Rc; n = cv2.resize(np.random.default_rng(8).standard_normal((40, 40)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)
    a = np.clip((1.02+n*.012-d)*9, 0, 1)*.7; return cv2.resize(np.dstack([np.broadcast_to(RAMP[0], (S, S, 3)), a*255]).astype(np.float32), (CELL, CELL), interpolation=cv2.INTER_AREA)
strip = np.hstack([frame(i) for i in range(FR)]+[shadow()]); cv2.imwrite(OUT+'coin_toss.png', np.clip(strip[..., [2, 1, 0, 3]]+.5, 0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
