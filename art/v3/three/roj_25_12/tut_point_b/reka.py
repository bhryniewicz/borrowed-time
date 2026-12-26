"""Dlon w urzedniczej rekawiczce z gesim piorem, dlugi rekaw. Plotno 1100x340, stalowka w lewo; swiatlo z gory."""
import sys, os
from farba import *
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/'
HAB = [(0,'#0b0910'),(.22,'#1a1622'),(.45,'#2f283b'),(.66,'#4b4059'),(.85,'#6d5e7a'),(1,'#96859a')]
GLOVE = [(0,'#17131b'),(.22,'#3a323d'),(.45,'#75686d'),(.7,'#b3a29b'),(.88,'#dccbbd'),(1,'#f3e6d6')]
CUFF = [(0,'#1c1820'),(.4,'#665c66'),(.75,'#aa9c98'),(1,'#dccfc4')]
GREEN = rgb('#5fa866'); RED = rgb('#b3202c')
MID = [(90,26,13,.78,0),(48,14,8,.8,0),(26,7,6,.85,.7)]
FINE = [(30,10,6,.8,0),(16,6,4,.85,.3)]
NIB = np.array((30., 282.)); ANG = 49.; LEN = 316.; WRIST = (318., 196.)

def lit(h, stops, g=1., key=1., amb=.12, red=.3, green=.3, occ=None):
    n = normals(h, g); v = amb + key*lam(n, (-.12,-.80,.58))**1.2*.92
    if occ is not None: v = v*occ
    q = v*8; v = (np.floor(q)+sm(.28,.72,q-np.floor(q)))/8*.8 + v*.2
    c = ramp(v, stops); o = 1 if occ is None else occ
    return np.clip(c + (lam(n,(0,.92,.12))**2.2*red*o)[...,None]*RED + (lam(n,(.3,-.95,-.05))**3*green*o)[...,None]*GREEN, 0, 1)

def bone(h, p, r, z=0., knob=1.28, dz=0.):
    """palec: cienkie paliczki i wyrazne guzy stawow"""
    n = len(p)-1
    for i in range(n):
        za, zb = z+dz*i, z+dz*(i+1)
        h = np.maximum(h, capsule(p[i], p[i+1], r*(1-.07*i), r*(1-.07*(i+1))*(.86 if i==n-1 else 1), za, zb))
    for i in range(1, n): h = np.maximum(h, capsule(p[i], (p[i][0]+.1,p[i][1]), r*knob*(1-.07*i), r*knob*(1-.07*i), z+dz*i-1, z+dz*i-1))
    return h

def hand_paint(h, seed, seams=(), stains=()):
    m = (h>-50).astype(np.float32); hh = np.where(h>-50, h, 0).astype(np.float32); a = blur(hh, .9)
    ao = np.clip(1-(blur(hh,6)-hh)*.085, .30, 1)
    c = lit(a, GLOVE, .85, 1.0, .13, .30, .16, ao*m+1-m)
    c *= (1+.05*noise(seed+3,1.1)*m)[...,None]                         # tkanina
    for x, y, r in stains:
        q = np.exp(-(((X-x)**2+(Y-y)**2)/r**2)**1.6)*np.clip(.8+.35*noise(seed+int(x),2.5),0,1)
        c = c*(1-.88*q[...,None]) + rgb('#0f0d14')*.88*q[...,None]
    L = paint(c, blur(m,.6), FINE, seed, jit=.05)
    M2 = (up(blur(m,1.1))>.5).astype(np.float32)
    out = np.clip(cv2.dilate(M2, cv2.getStructuringElement(2,(7,7)))-cv2.erode(M2, np.ones((2,2))), 0, 1)
    H2 = up(blur(hh,.5)); inn = cv2.erode(M2, cv2.getStructuringElement(2,(9,9)))
    st = cv2.morphologyEx(H2, cv2.MORPH_BLACKHAT, cv2.getStructuringElement(2,(17,17)))
    e = np.maximum(blur(out,.8)*np.clip(.85+.25*noise(seed,6,(H*K,W*K)),.4,1), blur(inn*sm(2,5.5,st),.7)*.9)
    L *= blur(np.maximum(M2,out),.7)[...,None]
    e = e[...,None]; L *= 1-e; L[...,:3] += e*rgb('#0c0a0f'); L[...,3:] += e
    for i, s in enumerate(seams): ink(L, s, 1.5, op=.72, seed=seed+i)
    return L

def quill():
    a = np.deg2rad(ANG); d = np.array([np.cos(a),-np.sin(a)]); n = np.array([-d[1],d[0]])
    at = lambda t,o: tuple(NIB+d*LEN*t+n*(o-30*max(t-.25,0)**2))
    edge_l = [at(.40,0),at(.46,-13),at(.58,-21),at(.74,-23),at(.90,-17),at(1.03,2)]
    edge_r = [at(.36,0),at(.44,9),at(.58,15),at(.74,17),at(.90,12),at(1.03,2)]
    m = poly(edge_l+edge_r[::-1][1:-1])
    dd,t,s = near(spline([at(0,0),at(.25,0),at(.5,0),at(.75,0),at(1.0,0)],12)); u = t*LEN
    barb = .5+.5*np.sin((u-dd*1.25)*.62)
    v = np.clip(.80-.26*(s>0)+.16*barb-.004*dd,0,1)
    c = ramp(v,[(0,'#2a222c'),(.45,'#7d6b73'),(.8,'#cdbab0'),(1,'#f0e2d4')])
    c = c*(1-.45*sm(.86,1.0,t)[...,None])                              # ciemny czubek lotki
    for k,(tt,sd) in enumerate(((.55,1),(.69,-1),(.83,1),(.9,-1))):    # wyszarpane zadziory
        q = (np.abs(u-dd*1.25-tt*LEN) < 1.2+dd*.14) & (s==sd) & (dd>4); m = m*(1-q)
    L = paint(c, m, FINE, 200, flow=(np.full((H,W),-a+.6,np.float32), np.full((H,W),.7,np.float32))); trim(L,m,1)
    r = np.random.default_rng(4)
    for i in range(26):                                                # promienie choragiewki tuszem
        tt = r.uniform(.46,.96); sd = r.choice((-1,1)); o = r.uniform(9,18)*sd
        ink(L,[at(tt,2*sd),at(tt+.025,o*.5),at(tt+.06,o)],.9,op=.55,seed=i)
    ink(L,[at(.02,0),at(.25,0),at(.5,0),at(.75,0),at(1.0,0)],6.4,'#0c0a0f',1,1,False)
    ink(L,[at(.03,0),at(.25,0),at(.5,0),at(.75,0),at(.97,0)],3.4,'#8d7568',1,2,False)
    ink(L,[at(.05,-.9),at(.25,-.9),at(.5,-.9),at(.75,-.8),at(.93,0)],1.4,'#ecdccb',1,3,False)
    ink(L,edge_l,2.2,seed=3); ink(L,edge_r,2.4,seed=4)
    # stalowka: ciemna obsadka, rozciety stalowy grot, na koncu jasny tusz
    nib = poly([at(-.004,0),at(.05,-5.5),at(.105,-6),at(.135,-3.2),at(.135,3.2),at(.105,6),at(.05,5.5)],False)
    ni = np.repeat(rgb('#8f8a98')[None],1,0)*np.ones((H,W,1),np.float32); ni = ni*(.55+.8*sm(6,-6,(X-NIB[0])*n[0]+(Y-NIB[1])*n[1]))[...,None]
    over(L, paint(np.clip(ni,0,1).astype(np.float32), blur(nib,.5), [(16,5,4,.9,0)], 77, jit=.08))
    ink(L,[at(0,0),at(.05,-5.8),at(.105,-6.4),at(.14,-3.4)],1.8,seed=5,taper=False)
    ink(L,[at(0,0),at(.05,5.8),at(.105,6.4),at(.14,3.4)],2.0,seed=6,taper=False)
    ink(L,[at(.01,0),at(.05,0),at(.085,0)],1.4,seed=7,taper=False)
    ink(L,[at(.135,-4.2),at(.135,4.2)],3.4,'#7c1b27',1,8,False)
    ink(L,[at(-.012,0),at(.012,0),at(.03,0)],3.6,'#0c0a0f',1,9); ink(L,[at(-.008,0),at(.012,0),at(.034,.4)],2.6,'#f3e2dc',1,10)
    return L

def hand():
    """warstwa tylna (srodkowy, serdeczny, maly, srodrecze) i przednia (wskazujacy, kciuk)"""
    e = np.full((H,W),-99,np.float32)
    dl = poly([(300,170),(262,152),(224,146),(200,158),(196,190),(204,226),(222,246),(262,236),(302,222)])
    d = cv2.distanceTransform((dl>.5).astype(np.uint8),2,5); pal = np.where(dl>.5, 27*np.sqrt(np.clip(1-(1-np.clip(d/40,0,1))**2,0,1)), -99).astype(np.float32)
    for q in (((290,184),(256,172),(226,164)),((290,194),(256,190),(222,190)),((290,204),(256,212),(226,220))): pal = np.where(pal>-50, fold(pal,q,5.5,5,.8), pal)   # sciegna
    b = np.maximum(e, capsule(WRIST,(292,192),21,24,-2,0)); b = np.maximum(b, pal)
    b = bone(b,[(232,232),(196,252),(186,274),(214,276),(236,262)],9.2,-4)     # maly, podwiniety pod dlon
    b = bone(b,[(220,220),(174,238),(152,262),(186,272),(212,254)],10.2,0)     # serdeczny
    b = bone(b,[(208,194),(156,216),(118,238),(86,240)],10.4,4)                # srodkowy podpiera pioro
    B = hand_paint(b,141,[((284,178),(256,166),(230,158)),((284,190),(254,186),(226,186)),((284,202),(256,208),(232,216))],[(88,240,13)])
    f = np.maximum(e, capsule((250,170),(216,156),17,17,6,8)); f = bone(f,[(216,156),(156,140),(114,170),(90,208)],11.4,9)
    F1 = hand_paint(f,143,[((200,147),(180,140),(166,138))],[(91,206,15)])     # wskazujacy z gory
    t = np.maximum(e, capsule((280,216),(236,214),21,17,8,12)); t = bone(t,[(236,214),(170,206),(108,222)],12.0,14,1.2)
    F2 = hand_paint(t,145,[((222,206),(198,202),(180,203))],[(106,222,12)])    # kciuk z przodu
    return B, F1, F2

def cuff():
    s = poly([(300,158),(318,150),(352,150),(352,248),(318,246),(302,236),(296,198)])
    h = 34*np.sqrt(np.clip(1-((Y-199)/52)**2,0,1)); c = lit(h.astype(np.float32),CUFF,1,1,.12)
    L = paint(c,s,FINE,160); ink(L,[(300,156),(294,198),(302,240)],3,seed=2); ink(L,[(309,154),(303,198),(311,242)],1.1,op=.6,seed=3)
    ink(L,[(300,156),(318,149),(352,148)],2.6,seed=4); ink(L,[(302,239),(318,247),(352,250)],3,seed=5)
    q = blur((((X-318)**2+(Y-214)**2)<36).astype(np.float32),.6); over(L,np.dstack([up(q)[...,None]*rgb('#7c1b27'),up(q)])); ink(L,[(312,214),(318,208),(324,214),(318,220),(312,214)],1.4,seed=6,taper=False)
    return L

TOP = [(334,128),(384,108),(452,112),(540,126),(640,118),(740,132),(860,124),(960,136),(1060,130),(1130,134)]
BOT = [(352,306),(388,326),(424,306),(486,312),(560,286),(640,292),(720,272),(820,280),(920,266),(1020,274),(1130,264)]
def sleeve():
    inner = poly([(334,128),(326,170),(326,220),(336,270),(354,306),(384,300),(384,140)])
    L = paint(np.ones((H,W,3),np.float32)*rgb('#100d15')+(.10*sm(300,390,X)*sm(300,200,Y))[...,None]*rgb('#7c1b27'), inner, MID, 170)
    ink(L,[(334,128),(326,170),(326,220),(336,270),(354,306)],3.4,seed=11); 
    # brzeg rekawa (przednia krawedz jest cofnieta)
    s = poly(np.vstack([spline(TOP,10),spline(BOT,10)[::-1],spline([(352,306),(368,262),(370,210),(358,160),(334,128)],8)[1:-1]]),False)
    ty = np.interp(X[0],*np.array(TOP,float).T); by = np.interp(X[0],*np.array(BOT,float).T); mid=(ty+by)/2; hw=(by-ty)/2
    h = (72*np.sqrt(np.clip(1-((Y-mid)/(hw+4))**2,0,1))).astype(np.float32)
    F = [((372,146),(440,166),(520,150),12,11),((374,196),(470,226),(590,206),13,13),((388,300),(430,262),(560,262),13,12),((410,118),(470,150),(560,214),12,11),
         ((556,132),(606,176),(640,252),13,12),((600,128),(690,170),(742,250),12,12),((650,226),(780,196),(900,214),11,11),((744,138),(800,176),(846,262),13,12),
         ((850,132),(900,188),(980,226),12,11),((952,142),(1000,184),(1030,252),12,12),((930,238),(1020,206),(1120,212),11,11)]
    for a,b,c,am,w in F: h = fold(h,(a,b,c),am,w)
    o = .62+.38*sm(338,440,X); c = lit(h,HAB,1.0,1.02,.11,.34,.34,o.astype(np.float32))
    S = trim(paint(c,s,MID,131),s,2)
    r = np.random.default_rng(8)
    for i,(a,b,c_,am,w) in enumerate(F):
        ink(S,(a,b,c_),2.6,op=.78,seed=i)
        for j in range(5):                                             # kreskowanie w cieniu faldy
            q = r.uniform(.2,.8); p = (np.array(a)*(1-q)**2+2*np.array(b)*q*(1-q)+np.array(c_)*q*q); ink(S,[tuple(p+(4,5)),tuple(p+(15,10)),tuple(p+(27,12))],1.2,op=.5,seed=j+i*9)
    [ink(S,[tuple(v) for v in spline(Q,8)[i:i+j][::4]],wd,seed=i) for Q,wd in ((TOP,3.4),(BOT,4.4)) for i,j in ((0,17),(13,21),(32,18),(47,25)) if len(spline(Q,8)[i:i+j][::4])>2]
    E = [(334,128),(358,160),(370,210),(368,262),(352,306)]
    E2 = [(x+9,y) for x,y in E]; ink(S,E2,13,'#0c0a0f',.95,12,False); ink(S,E2,8,'#8e2030',1,13,False); ink(S,[(x+7,y) for x,y in E],2,'#d2555a',.7,14,False)
    for i in range(9):                                                 # szwy lamowki
        q=spline(E2,3)[2+i]; ink(S,[(q[0]-4,q[1]-2),(q[0]+4,q[1]+2)],1.2,op=.6,seed=30+i,taper=False)
    for i in range(16):                                                # strzepy u dolu
        x = r.uniform(360,1080); y = np.interp(x,X[0],by); ink(S,[(x,y-3),(x+r.uniform(-5,5),y+4),(x+r.uniform(-9,9),y+r.uniform(8,15))],1.6,'#1a1622',.95,40+i)
    over(L,S); return L

def warp(layer, ang=0, dx=0, dy=0, bend=0., c=WRIST):
    """obrot wokol nadgarstka + ugiecie lotki rosnace z odlegloscia od stalowki"""
    yy,xx = np.mgrid[0:H*K,0:W*K].astype(np.float32); cx,cy=c[0]*K,c[1]*K; a=np.deg2rad(ang)
    x,y = xx-cx-dx*K, yy-cy-dy*K; sx=np.cos(a)*x-np.sin(a)*y+cx; sy=np.sin(a)*x+np.cos(a)*y+cy
    if bend:
        an=np.deg2rad(ANG); d=(np.cos(an),-np.sin(an)); u=((sx-NIB[0]*K)*d[0]+(sy-NIB[1]*K)*d[1])/(LEN*K); k=np.clip(u-.38,0,1)**2*bend*K
        sx=sx+d[1]*k; sy=sy-d[0]*k
    return cv2.remap(layer,sx.astype(np.float32),sy.astype(np.float32),cv2.INTER_LINEAR)
def trim(L, m, px):
    """pociagniecia pedzla moga wyjsc poza kontur tylko o px"""
    k = cv2.dilate((m>.5).astype(np.uint8),cv2.getStructuringElement(2,(2*px+1,2*px+1))).astype(np.float32); L *= up(np.clip(blur(k,.8),0,1))[...,None]; return L
def shadow_in(dst, layer, dx, dy, s, op):
    """cien rzucany tylko na to, co juz namalowane"""
    a = np.roll(np.roll(layer[...,3],int(dy*K),0),int(dx*K),1); a = (blur(a,s*K)*op)[...,None]; dst[...,:3] *= 1-a
def splash(k):
    """kropla jasnego tuszu przy stuknieciu"""
    L = np.zeros((H*K,W*K,4),np.float32); r = np.random.default_rng(21); x0,y0 = NIB
    for grow,col in ((1.5,'#0c0a0f'),(0,'#f3e2dc')):
        r = np.random.default_rng(21); m = np.zeros((H*K,W*K),np.uint8)
        for i in range(13):
            a = np.deg2rad(r.uniform(165,375)); l = r.uniform(8,30)*k; q = (x0+np.cos(a)*l, y0+np.sin(a)*l*.75+6*k*k)
            rad = r.uniform(.8,2.7)*(1.1-.45*k); long = 1+1.6*(1-k)
            if q[0]-rad*long < 3: continue
            cv2.ellipse(m,(int(q[0]*K*8),int(q[1]*K*8)),(int((rad*long+grow)*K*8),int((rad+grow)*K*8)),np.degrees(a),0,360,255,-1,cv2.LINE_AA,3)
        p = (m/255.*(1-.25*k)).astype(np.float32); over(L,np.dstack([p[...,None]*rgb(col),p]))
    return L

def compose(LY, ang=0, bend=0., pinch=0., dy=0, sp=0):
    q,(B,F1,F2),cu,sl = LY; L = np.zeros((H*K,W*K,4),np.float32); w = lambda l,b=0.: warp(l,ang,0,dy,b)
    bb,qq,f1,f2 = w(B),w(q,bend),w(F1),w(F2)
    over(L,bb); shadow_in(L,qq,3,5,3,.45); over(L,qq); shadow_in(L,f1,2,6,4,.5); over(L,f1); shadow_in(L,f2,1,6,4,.5); over(L,f2)
    if sp: over(L,splash(sp))
    c2 = warp(cu,ang*.45,0,dy*.5); shadow_in(L,c2,-4,3,4,.5)
    sh = L.copy(); back = sl.copy()
    # wnetrze rekawa za nadgarstkiem, przod rekawa nad nim
    P = np.zeros_like(L); inner = back.copy(); inner[:, 384*K:] = 0
    over(P, sl); over(P, L)
    over(P, c2)
    front = sl*up(front_mask())[...,None]; shadow_in(P,front,-7,3,6,.62); over(P,front)
    return P
def front_mask():
    e = spline([(334,126),(358,160),(370,210),(368,262),(352,310)],12); ex = np.interp(Y[:,0],e[:,1],e[:,0]); return sm(-1,1.5,X-ex[:,None]+.5)
SC = .8   # rozmiar w grze: 880x272
def finish(L, w=W):
    w = round(w*SC); a = np.clip(cv2.resize(L,(round(W*SC),round(H*SC)),interpolation=cv2.INTER_AREA),0,1); al = a[...,3:]; a[...,:3] = np.where(al>1e-3,a[...,:3]/np.maximum(al,1e-3),0)
    return (np.clip(a[:,:w],0,1)*255+.5).astype(np.uint8)
def save(p,a): cv2.imwrite(p,cv2.cvtColor(a,cv2.COLOR_RGBA2BGRA))
TAP = [dict(),dict(ang=-4.5,bend=16),dict(ang=-8.5,bend=8),dict(ang=-5,bend=-26),dict(ang=.6,bend=-34,sp=.45),dict(ang=1.0,bend=14,sp=.8),dict(ang=.2,bend=18,sp=1.),dict(ang=0,bend=-7)]
if __name__ == '__main__':
    LY = (quill(),hand(),cuff(),sleeve()); FW = 440
    save(OUT+'tut_point_b_hand.png', finish(compose(LY)))
    if len(sys.argv) > 2: save(OUT+'tut_point_b_tap.png', np.hstack([finish(compose(LY,**p),FW) for p in TAP]))
