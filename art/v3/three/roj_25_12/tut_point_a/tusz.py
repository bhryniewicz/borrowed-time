"""Tusz prowadzacej: petle rysujace sie wokol elementu, strzalka, ptaszek w kratce i pasek papieru.
python3 tusz.py -> _ring_s/_ring/_ring_t/_ring_w, _arrow, _check, _note  (+ tusz.json: punkt stalowki w kazdej klatce)"""
import json, sys, numpy as np, cv2
sys.path.insert(0, '/home/user/borrowed-time/art/v3'); import firm_sheet as fs
OUT = '/home/user/borrowed-time/assets/sprites/v3/roj/tut_point_a_'
TMP = '/tmp/claude-0/s/944135267093/scratchpad/samouczek/wgrze/tut_point_a/'
SS = 3; BONE = np.array([0xf3, 0xd8, 0xd8])/255.; VOID = np.array([0x0d, 0x0c, 0x0f])/255.; BLOOD = np.array([0xac, 0x17, 0x17])/255.; DINK = np.array([0x24, 0x1a, 0x22])/255.
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
blur = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)
def spl(p, n=30):
    p = np.array(p, float); q = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); o = []
    for i in range(1, len(q)-2):
        a, b, c, d = q[i-1:i+3]; t = np.linspace(0, 1, n, endpoint=False)[:, None]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.vstack(o+[q[-2:-1]])
def lowf(r, n, k): return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, k), r.normal(0, 1, k))

def stroke(shape, pts, wid, seed, dry=.80, blob=1.5, taper=(.02, .16)):
    """kreska pedzlem z wlosiem: (alfa, postep s 0..1) na plotnie x SS; wlosie gubi tusz pod koniec"""
    h, w = shape[0]*SS, shape[1]*SS; r = np.random.default_rng(seed); p = spl(pts)*SS; seg = np.hypot(*np.diff(p, axis=0).T); d = np.r_[0, np.cumsum(seg)]; n = int(d[-1]/2)
    t = np.linspace(0, d[-1], n); x, y = np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1]); u = t/d[-1]
    x += lowf(r, n, max(4, n//45))*.55*SS; y += lowf(r, n, max(4, n//45))*.55*SS                       # drzenie reki
    dx, dy = np.gradient(x), np.gradient(y); a = np.arctan2(dy, dx); l = np.hypot(dx, dy)+1e-6; nx, ny = -dy/l, dx/l
    W = wid*SS*(.44+.72*np.abs(np.sin(a-.62))**1.3)*(1+.16*lowf(r, n, max(4, n//60)))                       # stalowka sciete ostrze: grubosc zalezy od kierunku
    W *= np.clip(.30+u/taper[0]*.7, 0, 1)*np.clip((1-u)/taper[1], .10, 1)**.75; W *= 1+(blob-1)*np.exp(-(u/.018)**2)
    A = np.zeros((h, w), np.float32); S = np.full((h, w), 9., np.float32); nb = 17
    for b in range(nb):
        o = (b/(nb-1)-.5); ink_ = r.uniform(.30, 1.35)-abs(o)*.30; gap = lowf(r, n, max(5, n//60))*.34+lowf(r, n, max(8, n//16))*.16
        al = np.clip((ink_+.45-dry*u**1.3*1.25+gap)*3.4, 0, 1); bw = max(1., 1)*W/nb*1.35
        for i in range(n-1):
            if al[i] < .06: continue
            q0 = (int((x[i]+nx[i]*o*W[i])*8), int((y[i]+ny[i]*o*W[i])*8)); q1 = (int((x[i+1]+nx[i+1]*o*W[i+1])*8), int((y[i+1]+ny[i+1]*o*W[i+1])*8))
            tw = max(1, int(round(bw[i]))); x0, x1 = max(0, min(q0[0], q1[0])//8-tw-1), max(q0[0], q1[0])//8+tw+2; y0, y1 = max(0, min(q0[1], q1[1])//8-tw-1), max(q0[1], q1[1])//8+tw+2
            if x1 <= 0 or y1 <= 0 or x0 >= w or y0 >= h: continue
            m = np.zeros((min(y1, h)-y0, min(x1, w)-x0), np.uint8); cv2.line(m, (q0[0]-x0*8, q0[1]-y0*8), (q1[0]-x0*8, q1[1]-y0*8), 255, tw, cv2.LINE_AA, 3)
            v = m/255.*al[i]; sl = (slice(y0, min(y1, h)), slice(x0, min(x1, w))); A[sl] = np.maximum(A[sl], v); S[sl] = np.where((v > .02) & (S[sl] > 8), u[i], S[sl])
    A = sm(.22, .66, blur(A, .7))
    return A, S, (np.stack([x, y], 1)/SS, u)

def splat(A, S, r, c, rad, s, tail=None):
    """kleks: nieregularna plamka z kropelkami; pojawia sie przy postepie s"""
    m = np.zeros(A.shape, np.uint8); a = np.linspace(0, 2*np.pi, 26); rr = rad*SS*(1+.22*np.interp(a, np.linspace(0, 2*np.pi, 9), np.r_[(q := r.normal(0, 1, 8)), q[0]]))
    P = np.stack([c[0]*SS+rr*np.cos(a), c[1]*SS+rr*np.sin(a)], 1); cv2.fillPoly(m, [np.int32(P*8)], 255, cv2.LINE_AA, 3)
    for _ in range(int(2+rad)):
        an = r.uniform(0, 6.28) if tail is None else tail+r.normal(0, .5); d = rad*r.uniform(1.6, 3.6); cv2.circle(m, (int((c[0]+d*np.cos(an))*SS*8), int((c[1]+d*np.sin(an))*SS*8)), int(max(.5, rad*r.uniform(.10, .34))*SS*8), 255, -1, cv2.LINE_AA, 3)
    v = m/255.; new = (v > .02) & (A < .02); A[:] = np.maximum(A, v); S[new] = s

def down(a): return cv2.resize(a.astype(np.float32), (a.shape[1]//SS, a.shape[0]//SS), interpolation=cv2.INTER_AREA)
def bake(A, col, back=.78, spread=2.6):
    """jasny tusz + ciemny podklad (czytelny i na jasnym, i na czarnym)"""
    a = down(A); b = np.clip(blur(down(np.minimum(1, A*1.4)), spread)*1.9, 0, 1)*back if back else a*0; al = a+b*(1-a)
    c = (col*a[..., None]+VOID*(b*(1-a))[..., None])/np.maximum(al, 1e-4)[..., None]; return np.dstack([np.where(al[..., None] > .004, c, .05), al])
def save(name, im): cv2.imwrite(OUT+name+'.png', (np.clip(np.dstack([im[..., 2], im[..., 1], im[..., 0], im[..., 3]]), 0, 1)*255+.5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])

def ring(name, w, h, mx, my, wid, seed, n=10):
    """petla 1,12 okrazenia; prostokat w srodku (mx,my od brzegu) zostaje czysty; zwraca punkt stalowki per klatka"""
    r = np.random.default_rng(seed); cx, cy = w/2, h/2; e = 2.3; rx, ry = w/2-15-wid*.5, h/2-15-wid*.5
    f = lambda v: np.sign(v)*np.abs(v)**(2/e); a = np.linspace(0, 2*np.pi, 2000); q = np.stack([rx*f(np.cos(a)), ry*f(np.sin(a))], 1)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; turns = 1.17; m = 21; st = (.655+np.linspace(0, turns, m)) % 1*d[-1]
    p = np.stack([np.interp(st, d, q[:, 0]), np.interp(st, d, q[:, 1])], 1); k = np.linspace(.0, 13, m)-9.5+r.normal(0, 1.5, m); k[-3:] += [0, 2, 5]
    L = np.linalg.norm(p/[rx, ry]**np.array(2.), axis=1)[:, None]; nn = p/np.array([rx, ry])**2/L; pts = p+nn*k[:, None]
    pts = np.stack([cx+pts[:, 0]+pts[:, 1]*.05*min(1, w/h/2), cy+pts[:, 1]-pts[:, 0]*.05*min(1, h/w*1.2)], 1)
    A, S, (P, u) = stroke((h, w), pts, wid, seed); at = lambda s: P[np.searchsorted(u, s)]
    for s, rad in ((.006, wid*.62), (.31, wid*.30), (.60, wid*.42), (.985, wid*.22)):
        c = at(s); v = c-[cx, cy]; v /= np.linalg.norm(v)+1e-6; o = c+v*(wid*.9 if s > .01 else 0); splat(A, S, r, np.clip(o, 7, [w-7, h-7]), rad, min(s+.02, .99), np.arctan2(v[1], v[0]))
    ease = lambda t: 1-(1-t)**1.7; fr = []; tip = []
    for i in range(n):
        p = ease((i+1)/(n-1)) if i < n-1 else 1.; p = min(p, 1); M = A*sm(p+.004, p-.002, S) if p < 1 else A
        fr.append(bake(M, BONE)); q = at(min(p, .9999)); tip.append([round(float(q[0]), 1), round(float(q[1]), 1)])
    save(name, np.hstack(fr)); return {'frame': [w, h], 'frames': n, 'clear_rect': [mx, my, w-2*mx, h-2*my], 'nib': tip}

def arrow():
    w, h = 220, 150; A, S, (P, u) = stroke((h, w), [(204, 128), (168, 124), (120, 104), (78, 74), (36, 38)], 9, 5, .45, 1.6, (.02, .05)); r = np.random.default_rng(4)
    for i, q in enumerate(([(66, 27), (48, 30), (27, 28)], [(28, 28), (33, 48), (45, 70)])):
        B, _, _ = stroke((h, w), q, 8.5, 20+i, .35, 1.2, (.05, .25)); A = np.maximum(A, B)
    splat(A, S, r, (198, 114), 2.6, 0); splat(A, S, r, (112, 88), 1.6, 0); save('arrow', bake(A, BONE)); return {'size': [w, h], 'tip': [26, 27]}

def check():
    w, h, n = 72, 64, 7; B = np.zeros((h*SS, w*SS), np.float32)
    for i, q in enumerate(([(11, 17), (30, 15), (49, 16)], [(48, 14), (49, 34), (47, 55)], [(49, 54), (28, 55), (10, 54)], [(12, 56), (11, 36), (13, 14)])): B = np.maximum(B, stroke((h, w), q, 3.2, 60+i, .30, 1.1, (.04, .2))[0])
    T, S, _ = stroke((h, w), [(16, 32), (21, 38), (28, 48), (39, 30), (64, 8)], 8.5, 74, .35, 1.3, (.03, .3)); r = np.random.default_rng(9); splat(T, S, r, (57, 26), 1.7, .97); splat(T, S, r, (33, 57), 1.2, .5); fr = []
    for i in range(n):
        p = (0, .20, .42, .62, .82, 1, 1)[i]; b = bake(B, DINK, 0); t = bake(T*(sm(p+.02, p-.005, S) if p < 1 else 1) if i else T*0, BLOOD*(1.12 if i < 6 else 1), 0)
        al = t[..., 3:]+b[..., 3:]*(1-t[..., 3:]); fr.append(np.dstack([(t[..., :3]*t[..., 3:]+b[..., :3]*b[..., 3:]*(1-t[..., 3:]))/np.maximum(al, 1e-4), al]))
    save('check', np.hstack(fr)); return {'frame': [w, h], 'frames': n}

def note():
    """papier drukow firmy (firm_sheet) bez paska: szary, poszarpany, z linia marginesu, zagieciem i cieniem"""
    w, h, cut = 420, 220, 64; p = fs.torn(fs.paper(w, h+cut, 263).crop((0, cut, w, h+cut)), 37); im = np.asarray(p.convert('RGBA')).astype(np.float32)/255
    r = np.random.default_rng(3); y, x = np.mgrid[0:h, 0:w].astype(np.float32); a = im[..., 3]
    d = cv2.distanceTransform((a > .5).astype(np.uint8), 2, 5); v = .93-.20*sm(26, 0, d)-.07*sm(.4, 1, y/h)
    n = blur(r.standard_normal((h, w)), 9); n /= n.std(); v = v*(1+.025*n); im[..., :3] *= (v[..., None]*np.array([1., .985, .97]))
    fold = np.abs(y-(h*.52+3*np.sin(x/90))); im[..., :3] *= (1-.10*np.exp(-(fold/1.1)**2)+.05*np.exp(-((y-h*.52-3-3*np.sin(x/90))/1.6)**2))[..., None]   # slad zlozenia
    # tusz po brzegu i twardy cien arkusza
    ed = blur(((d < 1.6) & (a > .4)).astype(np.float32), .6)*np.clip(.55+.3*n, .1, .9); im[..., :3] *= (1-ed*.75)[..., None]
    pad = 8; W, H2 = w+pad, h+pad; o = np.zeros((H2, W, 4), np.float32); o[:h, :w] = im; sh = np.zeros((H2, W), np.float32); sh[6:6+h, 5:5+w] = a; sh = blur(sh, 1.4)*.70
    A = o[..., 3]; al = A+sh*(1-A); o[..., :3] = (o[..., :3]*A[..., None]+VOID*(sh*(1-A))[..., None])/np.maximum(al, 1e-4)[..., None]; o[..., 3] = al
    # pinezka z laku (w lewym gornym rogu, nie rozciaga sie)
    s3 = 4; P = cv2.resize(o, None, fx=s3, fy=s3, interpolation=cv2.INTER_LINEAR); yy, xx = np.mgrid[0:P.shape[0], 0:P.shape[1]]/s3; cx, cy = 34., 19.; wob = lambda t, q: 1+.05*np.sin(3*t+q)+.03*np.sin(5*t-q)
    def disc(cx, cy, R, q): t = np.arctan2(yy-cy, xx-cx); return sm(R*wob(t, q)+.4, R*wob(t, q)-.4, np.hypot(xx-cx, yy-cy))[..., None]
    k = disc(cx+5, cy+9, 9.5, 1)*.5*(P[..., 3:] > .5); P[..., :3] = P[..., :3]*(1-k)+VOID*k
    def put(m, c): P[..., :3] = P[..., :3]*(1-m)+c*m; P[..., 3:] = np.maximum(P[..., 3:], m)
    put(disc(cx, cy, 12.2, 1), VOID); l = np.clip(.62-.035*(xx-cx)*.6-.055*(yy-cy), 0, 1)[..., None]; q = np.floor(l*6)/6*.6+l*.4; put(disc(cx, cy, 10.4, 1), np.array([.24, .05, .07])*(1-q)+np.array([.74, .15, .16])*q)
    put(disc(cx-.4, cy-1, 6.2, 2)*.9, VOID*1.5); put(disc(cx-.4, cy-1.6, 5.4, 2), np.array([.33, .05, .08])*(1-q)+np.array([.86, .24, .22])*q); put(disc(cx-2.2, cy-4.2, 1.5, 3)*.9, np.array([.96, .80, .76]))
    return np.clip(cv2.resize(P, (W, H2), interpolation=cv2.INTER_AREA), 0, 1)

if __name__ == '__main__':
    J = {}
    im = note(); save('note', im); J['note'] = {'size': [im.shape[1], im.shape[0]]}
    J['ring_s'] = ring('ring_s', 160, 160, 34, 34, 8, 41); J['ring'] = ring('ring', 260, 220, 38, 36, 9, 43); J['ring_t'] = ring('ring_t', 160, 280, 34, 42, 8.5, 53); J['ring_w'] = ring('ring_w', 520, 180, 44, 38, 9.5, 47)
    J['arrow'] = arrow(); J['check'] = check(); json.dump(J, open(TMP+'tusz.json', 'w'), indent=1)
