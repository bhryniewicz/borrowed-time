"""Moneta firmy do rzutu (CoinToss), wersja prosta w kolorach ikony monety (uwagi autora 27-28.12.2026: bez liczb i liter).
python3 moneta.py <katalog wyjsciowy> -> coin_toss.png: 17 klatek 480x480 w rzedzie. 0-15 = pelny obrot wokol osi poziomej
co 22,5 st. (0 = korona, wygrana; 8 = demon, przegrana), 16 = cien. Lico: plaskie plamy tonow jak na icon_coin – rant,
rowek, lico z jasna plama od lewej-gory, ciemny wybity znak z jasna krawedzia od dolu; bok skladany z warstw."""
import sys, numpy as np, cv2
OUT = sys.argv[1].rstrip('/')+'/'; N = 900; CELL = 480; FR = 16; SS = 2; R = N*.49
INK = (27, 26, 29)
MARK = (45, 20, 26)  # znak na ikonie
RAMP = np.array([[27, 26, 29], [82, 62, 36], [124, 98, 48], [160, 126, 62], [196, 160, 80], [222, 186, 148], [240, 216, 208]], np.float32)
DARK, LOW, MID, GOLD, LIGHT, SHINE = (tuple(map(float, c)) for c in RAMP[1:])
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); X, Y = (xx-N/2)/R, (yy-N/2)/R; D = np.hypot(X, Y); A = np.arctan2(Y, X)

def noise(cell, seed):
    g = np.random.default_rng(seed).standard_normal((N//cell+3, N//cell+3)).astype(np.float32); n = cv2.resize(g, (N, N), interpolation=cv2.INTER_CUBIC); return n/n.std()
def ramp(v): i = np.linspace(0, 1, len(RAMP)); return np.stack([np.interp(v, i, RAMP[:, k]) for k in range(3)], -1).astype(np.float32)
def poly(p, holes=()):
    m = np.zeros((N, N), np.uint8); q = lambda a: np.int32((np.asarray(a, float)*R+N/2)*8)
    cv2.fillPoly(m, [q(p)]+[q(h) for h in holes], 255, cv2.LINE_AA, 3); return blur(m.astype(np.float32)/255, 1)
soft = lambda d, w=.004: np.clip(d/w+.5, 0, 1).astype(np.float32)  # krawedz plamy
def put(im, m, c): im += (np.asarray(c, np.float32)-im)*m[..., None]
def rounded(p, n=14, r=.35):  # scina narozniki lukiem
    p = np.array(p, float); o = []
    for a, b, c in zip(np.roll(p, 1, 0), p, np.roll(p, -1, 0)):
        s, e = b+(a-b)*r*min(1, .09/np.hypot(*(a-b))/r), b+(c-b)*r*min(1, .09/np.hypot(*(c-b))/r); t = np.linspace(0, 1, n)[:, None]; o.append((1-t)**2*s+2*t*(1-t)*b+t*t*e)
    return np.vstack(o)

def face(mark):
    w = noise(120, 3)*.012+noise(40, 4)*.004; im = np.zeros((N, N, 3), np.float32)+GOLD
    lit = np.cos(A+2.36)  # 1 = od lewej-gory
    # rant: jasny od swiatla, ciemny od cienia
    rim = soft(D-.84); put(im, rim*soft(.35-lit+w*4, .02), MID); put(im, rim*soft(-.45-lit+w*4, .02), LOW); put(im, rim*soft(lit-.5+w*4, .02), LIGHT); put(im, rim*soft(lit-.9+w*3, .02), SHINE)
    put(im, soft(.05-np.abs(D-.80)), LOW); put(im, soft(.05-np.abs(D-.80))*soft(-lit-.2+w*3, .02), LIGHT); put(im, soft(.007-np.abs(D-.845)), DARK)
    # lico: jasna plama od lewej-gory, cien u dolu z prawej
    inn = soft(.75-D); put(im, inn*soft(.60-np.hypot(X+.24+w, Y+.30+w), .006), LIGHT); put(im, inn*soft(np.hypot(X+.22+w, Y+.24+w)-.76, .006), MID)
    put(im, inn*soft(.045-np.abs((X+Y)*.7071+.62+w), .006)*soft(.72-D), SHINE)
    s = 7; e = np.roll(mark, (s, s), (0, 1)); put(im, np.clip(e-mark, 0, 1), LIGHT); e = np.roll(mark, (-s, -s), (0, 1)); put(im, np.clip(e-mark, 0, 1), DARK)
    put(im, mark, MARK); put(im, mark*np.clip(1-np.roll(mark, (-10, -10), (0, 1)), 0, 1)*.8, (78, 40, 40))
    put(im, soft(D-.975), INK); return im

def crown():  # wygrana: korona – trzy zeby z kulami, pusta szpara nad obrecza
    k = lambda p: [(x*1.02, y*1.02+.02) for x, y in p]
    body = [(-.40, .20), (-.52, -.26), (-.25, -.04), (0, -.44), (.25, -.04), (.52, -.26), (.40, .20)]; band = [(-.40, .28), (.40, .28), (.38, .44), (-.38, .44)]
    m = np.maximum(poly(rounded(k(body), r=.25)), poly(rounded(k(band), r=.2)))
    for x, y, r in ((-.53, -.33, .075), (0, -.53, .085), (.53, -.33, .075)): m = np.maximum(m, blur(soft(r-np.hypot(X-x*1.02, Y-y*1.02-.02)), 1))
    gem = [(0, -.16), (.08, -.02), (0, .12), (-.08, -.02)]; return m*(1-poly(k(gem)))

def demon():  # ta sama rogata czaszka co na ikonie monety (icons_painted/coin.js)
    h = [(0, .22), (.22, .23), (.35, .29), (.40, .44), (.41, .64), (.52, .56), (.58, .36), (.54, .14), (.43, .02), (.42, -.18), (.34, -.29), (.27, -.33), (.26, -.58), (.16, -.60), (.16, -.42), (.07, -.42), (.07, -.60)]
    eye = [(.09, -.03), (.14, .07), (.31, .12), (.32, -.04), (.24, -.14), (.12, -.12)]; nose = [(0, -.11), (.08, -.29), (0, -.25), (-.08, -.29)]
    k = lambda p, s=1: [(x*s*1.06, -y*1.06) for x, y in p]
    return poly(rounded(k(h)[1:]+k(h, -1)[:0:-1], r=.3), [rounded(k(eye), r=.3), rounded(k(eye, -1), r=.3), k(nose)])

faces = face(crown()), face(demon())
if len(sys.argv) > 2: cv2.imwrite(OUT+'faces.png', np.hstack(faces)[..., ::-1])
S = CELL*SS; Rc = 210*SS; TH = 36*SS; u, w = np.mgrid[0:S, 0:S].astype(np.float32)[::-1]; cx = S/2
def frame(i):
    a = 2*np.pi*i/FR; ca, sa = np.cos(a), np.sin(a); im = np.zeros((S, S, 4), np.float32); front = ca >= 0; k = max(abs(ca), .02)
    if abs(ca) < 1e-6: ca = 0.
    side = np.sign(sa) if abs(sa) > 1e-6 else 0
    # widoczna tarcza wysuwa sie przeciwnie do boku; bok: warstwy elips
    q = np.clip((u-cx)/Rc, -1, 1); phi = np.arcsin(q); reed = np.sin(phi*62)
    for z in np.linspace(-.5, .5, 60):
        oy = cx+z*TH*abs(sa)*(1 if ((sa > 0) == front) else -1); m = np.clip((1-np.hypot((u-cx)/Rc, (w-oy)/(Rc*k)))*Rc*k/1.5 if k > .05 else (1-np.abs(u-cx)/Rc)*Rc*(np.abs(w-oy) < 4)/1.5, 0, 1)
        v = .46+.26*np.cos(phi+.55)*(.6 if oy > cx else 1)+.08*reed-.20*(abs(z) > .44)-.1*z; c = np.dstack([ramp(np.clip(v, .03, .9)), np.full((S, S), 255, np.float32)])
        im = im*(1-m[..., None])+c*m[..., None]
    if k > .05:
        oy = cx+.5*TH*abs(sa)*(1 if ((sa > 0) == front) else -1); src = faces[0 if front else 1]; m = np.clip((1-np.hypot((u-cx)/Rc, (w-oy)/(Rc*k)))*Rc*k/1.5, 0, 1)
        mx, my = (u-cx)/Rc*R+N/2, (w-oy)/(Rc*k)*R+N/2; s = cv2.remap(cv2.GaussianBlur(src, (0, 0), 1.), mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR)
        tilt = sa*ca  # odchylona ku swiatlu – jasniej, od swiatla – ciemniej; smuga blasku przechodzi po tarczy
        b = 1+.42*tilt*(1 if front else 1); band = np.exp(-(((mx+my)/N-1-tilt*1.6)/.16)**2)*(.0 if abs(sa) < .1 else .55)
        s = s*b+(s*.35+18)*band[..., None]; im = im*(1-m[..., None])+np.dstack([s, np.full((S, S), 255, np.float32)])*m[..., None]
    wob = cv2.resize(np.random.default_rng(6).standard_normal((60, 60)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)*.35
    im = cv2.remap(im.astype(np.float32), (u+wob).astype(np.float32), (w+wob.T).astype(np.float32), cv2.INTER_LINEAR); A = im[..., 3]/255
    o = np.clip(blur(A, 2.2*SS)*3.0-.25, 0, 1)*np.clip(.92+wob*.1, .6, 1); A2 = np.maximum(A, o)  # obrys tuszem o nierownej grubosci
    rgb = im[..., :3]*A[..., None]+RAMP[0]*(1-A[..., None]); p = np.dstack([rgb*A2[..., None], A2*255]); p = cv2.resize(p, (CELL, CELL), interpolation=cv2.INTER_AREA)
    al = p[..., 3:]/255; return np.dstack([p[..., :3]/np.maximum(al, 1e-3), p[..., 3]])
def shadow():
    d = np.hypot(u-cx, w-cx)/Rc; n = cv2.resize(np.random.default_rng(8).standard_normal((40, 40)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)
    a = np.clip((1.02+n*.012-d)*9, 0, 1)*.7; return cv2.resize(np.dstack([np.broadcast_to(RAMP[0], (S, S, 3)), a*255]).astype(np.float32), (CELL, CELL), interpolation=cv2.INTER_AREA)
strip = np.hstack([frame(i) for i in range(FR)]+[shadow()]); cv2.imwrite(OUT+'coin_toss.png', np.clip(strip[..., [2, 1, 0, 3]]+.5, 0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
