"""Reka prowadzacej z firmowa pieczatka: warstwy malowane silnikiem farba.py (ten sam co portret w kapturze)."""
import sys, os; from farba import *
TMP=os.environ.get('TUT_TMP','/tmp')+'/'
OX,OY=34,50
def P(*q): return [(x+OX,y+OY) for x,y in q]
def p1(x,y): return (x+OX,y+OY)
HAB=[(0,'#0b0910'),(.22,'#1a1722'),(.45,'#2f2839'),(.66,'#4b3f57'),(.86,'#6d5d78'),(1,'#978699')]
SKIN=[(0,'#17121a'),(.22,'#3a2e38'),(.48,'#75626a'),(.74,'#b39c98'),(1,'#e6d2c6')]
WOOD=[(0,'#12060a'),(.3,'#360f18'),(.6,'#701a26'),(.85,'#a32f38'),(1,'#d6746c')]
IRON=[(0,'#0a090d'),(.35,'#1f1e27'),(.65,'#3d3b49'),(.88,'#686575'),(1,'#a49aa4')]
HORN=[(0,'#1d1719'),(.4,'#5f5155'),(.75,'#a8948f'),(1,'#e6d3c8')]
GREEN=rgb('#5fa866'); RED=rgb('#b3202c')
BIG=[(120,34,20,.8,0),(76,22,13,.8,0),(44,13,10,.82,.5),(22,7,8,.8,1.5)]
MID=[(56,16,10,.78,0),(30,9,7,.8,0),(16,5,5,.85,.7)]
FINE=[(28,9,6,.8,0),(15,5,4,.85,.3)]
def lit(h,rm,g=1.,key=1.,rim=.32,red=.22,amb=.12,occ=None):
    n=normals(h,g); v=amb+key*lam(n,(-.34,-.78,.54))**1.2*.95
    if occ is not None: v=v*occ
    q=v*8; v=(np.floor(q)+sm(.28,.72,q-np.floor(q)))/8*.8+v*.2
    c=ramp(v,rm); gr=lam(n,(.80,-.55,.05))**4*rim*.5; rd=lam(n,(-.25,.95,.10))**2.4*red
    if occ is not None: gr=gr*occ; rd=rd*(.4+.6*occ)
    return np.clip(c+gr[...,None]*GREEN+rd[...,None]*RED,0,1)
def new(): return np.zeros((H*K,W*K,4),np.float32)

# ---------- REKAW ----------
TOP=P((282,112),(330,104),(430,92),(560,86),(720,80),(880,78),(990,74))
BOT=P((990,238),(880,240),(760,246),(640,256),(540,272),(450,292),(380,298),(330,284),(300,246))
def sleeve():
    s=poly(TOP+P((1100,70),(1100,238))+BOT+P((284,180)))
    d=cv2.distanceTransform((s>.5).astype(np.uint8),2,5); h=78*np.sqrt(np.clip(1-(1-np.clip(d/92,0,1))**2,0,1))
    F=[((300,126),(420,176),(452,284),13,17),((318,112),(470,146),(600,250),15,20),((420,98),(560,118),(690,196),11,15),((316,196),(352,232),(372,290),11,12),
       ((560,222),(680,206),(790,150),13,17),((640,92),(752,130),(812,232),15,18),((800,84),(850,112),(960,136),9,13),((790,236),(880,204),(990,196),12,16),((330,236),(350,262),(352,284),7,8),
       ((880,92),(925,150),(935,232),12,14),((480,262),(520,240),(560,232),8,10)]
    for a,b,c,am,w in F: h=fold(h,P(a,b,c),am,w)
    occ=(.40+.60*sm(292+OY,150+OY,Y+.10*(X-400)))*(1-.55*sm(420+OX,960+OX,X))*(.62+.38*sm(300+OX,350+OX,X)); c=lit(h,HAB,1.05,.95,.55,.15,.09,occ)
    L=paint(c,s,BIG,131,jit=.10)
    L*=np.clip(blur(cv2.dilate(up(s),np.ones((5,5))),1.2),0,1)[...,None]
    for i,(a,b,c_,am,w) in enumerate(F): ink(L,[(x+1.5,y+1.5) for x,y in P(a,b,c_)],2.0,op=.62,seed=i)
    ink(L,TOP,2.8,seed=9,taper=False); ink(L,BOT,3.2,seed=10,taper=False)
    ink(L,[(x,y+5) for x,y in TOP[1:]],1.8,'#9c8ba2',.55,11); ink(L,[(x,y+9) for x,y in TOP[3:]],1.3,'#6fae74',.35,12)
    # wylot rekawa: ciemne wnetrze + czerwona lamowka
    e=P((290,108),(312,122),(324,170),(322,226),(306,252),(290,244),(278,190),(278,136)); m=poly(e)
    over(L,paint(ramp(.30*sm(300+OX,326+OX,X)+.02,[(0,'#050407'),(1,'#4a3345')]),m,MID,140,under=1))
    d,_,_=near(spline(e,10,True)); band=np.clip(sm(6.5,4.5,d),0,1)
    over(L,paint(lit(np.sqrt(np.clip(30-d*d,0,30)),WOOD,1.3,1.0,.15,.1,.22,.55+.45*sm(260+OY,120+OY,Y)),band,FINE,141,edge=.35))
    ink(L,e+e[:1],1.6,op=.8,seed=14,taper=False)
    ink(L,[(x-7,y+1) for x,y in e[4:]+e[:1]],1.8,seed=15)
    return L

# ---------- PIECZATKA (bryla toczona, lekko z gory) ----------
CX=150+OX
def lathe(prof,k=.22,cx=CX):
    ys=np.array([p[0] for p in prof],float)+OY; rs=np.array([p[1] for p in prof],float); h=np.full((H,W),-99,np.float32); y2=Y
    for _ in range(3):
        r=np.interp(y2,ys,rs); q=np.sqrt(np.maximum(r*r-(X-cx)**2,0)); y2=Y-k*q
    r=np.interp(y2,ys,rs); q=r*r-(X-cx)**2; ok=(q>0)&(y2>=ys[0])&(y2<=ys[-1]); h=np.where(ok,np.sqrt(np.maximum(q,0)),-99)
    return h.astype(np.float32),y2-OY
def stamp():
    L=new()
    # rogi galki
    for s in(-1,1):
        hh=np.full((H,W),-99,np.float32); q=[(CX+s*9,54+OY),(CX+s*21,47+OY),(CX+s*27,34+OY),(CX+s*23,20+OY)]; q=spline(q,5)
        for i in range(len(q)-1): t=i/len(q); hh=np.maximum(hh,capsule(q[i],q[i+1],6.2*(1-t)+1,6.0*(1-t)+.8))
        m=(hh>-50).astype(np.float32); over(L,paint(lit(np.where(m>0,hh,0),HORN,1.,1.05,.2,.2,.14),blur(m,.6),FINE,150+s))
        ink(L,[tuple(q[0]+(s*2,5)),tuple(q[8]+(s*3,3)),tuple(q[-1])],1.8,seed=20+s); ink(L,[tuple(q[0]+(-s*2,-5)),tuple(q[8]+(-s*4,-2)),tuple(q[-1])],1.6,seed=24+s)
    prof=[(42,2),(44,11),(50,17),(58,19),(66,16),(72,10),(78,9.5),(92,13),(130,15),(180,13.5),(196,10),(202,10),(203,17),(212,18),(214,14),(222,15),(234,26),(242,42),(246,50),(274,51),(276,47),(285,46)]
    h,y=lathe(prof); m=(h>-50).astype(np.float32); hh=np.where(m>0,h,0)
    occ=np.ones_like(y); occ*=1-.45*np.exp(-((y-74)/4)**2)-.5*np.exp(-((y-200)/4)**2)-.45*np.exp(-((y-218)/4)**2); occ*=1-.35*sm(268,284,y)
    # wielkosc lagodzona, zeby drum mial swiatlo z gory na ramieniu
    n=blur(np.where(m>0,hh-.9*np.maximum(0,0),0),.8)
    wood=lit(n,WOOD,.8,.88,.25,.2,.20,occ); iron=lit(n,IRON,.8,.92,.45,.38,.12,occ)*(1+.10*noise(9,2.2))[...,None]
    sh=np.exp(-((y-238)/7)**2)*.16*sm(CX+34,CX-26,X); iron=np.clip(iron+sh[...,None]*rgb('#cfc4cc'),0,1)
    c=np.where((y<202)[...,None],wood,iron)
    bd=((y>252)&(y<266)).astype(np.float32)[...,None]; c=c*(1-bd)+bd*lit(n,WOOD,.8,.85,.2,.2,.16,occ)
    rb=(y>276).astype(np.float32)[...,None]; c=c*(1-rb)+rb*(rgb('#a51621')*(.55+.6*sm(CX+40,CX-34,X))[...,None])
    over(L,paint(np.clip(c,0,1),blur(m,.5),FINE+[(9,3.4,3,.85,.8)],155,jit=.05))
    def ring(yy,r,w,col='#0c0b0f',op=.9,sd=0): ink(L,[(CX+r*np.cos(a),yy+OY+.22*r*np.sin(a)) for a in np.linspace(np.pi*.98,.02*np.pi,9)],w,col,op,sd,False)
    ring(203,17,1.7,sd=1); ring(213,17.5,1.8,sd=2); ring(246,50,1.7,sd=3); ring(252,51,1.3,sd=4); ring(266,51,1.3,sd=5); ring(276,49,2.2,sd=6); ring(248,49,1.3,'#d5c9cf',.65,7); ring(285,46,2.4,sd=8); ring(72,11,1.6,sd=9)
    for a in(150,118,90,62,30):    # nity
        a=np.deg2rad(a); x,yy=CX+50*np.cos(a),259+OY+.22*50*np.sin(a); cv2.ellipse(L,(int(x*K),int(yy*K)),(max(2,int(5*abs(np.sin(a)))),5),0,0,360,(.10,.07,.09,1),-1,cv2.LINE_AA); cv2.circle(L,(int(x*K)-1,int(yy*K)-2),2,(.80,.70,.72,1),-1,cv2.LINE_AA)
    # obrys
    for s,sd in((-1,30),(1,31)):
        pr=[(CX+s*r,yy+OY) for yy,r in prof if yy not in(203,214,276)]; 
        for i in range(len(pr)-1): ink(L,[pr[i],tuple((np.array(pr[i])+pr[i+1])/2),pr[i+1]],2.2 if s>0 else 1.9,seed=sd+i,taper=False)
    ink(L,[(CX-6,48+OY),(CX-12,54+OY),(CX-12,62+OY)],2.2,'#f0b9ae',.8,40); ink(L,[(CX-7,86+OY),(CX-8,130+OY),(CX-7,186+OY)],1.7,'#e59a90',.5,41)
    return L

# ---------- DLON ----------
def hand_paint(h,seed):
    m=(h>-50).astype(np.float32); hh=np.where(h>-50,h,0); a=blur(hh,.7)
    ao=np.clip(1-(blur(hh,6)-hh)*.075,.38,1); c=lit(a,SKIN,.95,1.05,.34,.34,.16,ao*m+1-m)
    # zaczerwienione klykcie
    for x,y in(KN): c=c*(1-(.22*np.exp(-((X-x-OX)**2+(Y-y-OY)**2)/8**2))[...,None]*np.array([0,.9,.75]))
    L=paint(np.clip(c,0,1),blur(m,.6),FINE+[(9,3.6,3,.85,.8)],seed,jit=.05)
    M2=(up(blur(m,1.1))>.5).astype(np.float32); out=np.clip(cv2.dilate(M2,cv2.getStructuringElement(2,(7,7)))-cv2.erode(M2,np.ones((2,2))),0,1)
    H2=up(blur(hh,.5)); inn=cv2.erode(M2,cv2.getStructuringElement(2,(9,9))); st=cv2.morphologyEx(H2,cv2.MORPH_BLACKHAT,cv2.getStructuringElement(2,(15,15)))
    e=np.maximum(blur(out,.8)*np.clip(.86+.22*noise(seed,5,(H*K,W*K)),.35,.97),blur(inn*sm(1.8,4.8,st),.7)*.88)
    L*=blur(np.maximum(M2,out),.7)[...,None]; e=e[...,None]; L*=1-e; L[...,:3]+=e*rgb('#0c0a0f'); L[...,3:]+=e; return L
KN=[(198,112),(118,103),(68,105),(196,140),(196,161),(192,181),(126,140),(127,161),(132,180)]
def seg(h,q,rr,zz):
    for i in range(len(q)-1): h=np.maximum(h,capsule(p1(*q[i]),p1(*q[i+1]),rr[i],rr[i+1],zz[i],zz[i+1]))
    for (x,y),r,z in list(zip(q,rr,zz))[1:-1]: h=np.maximum(h,capsule(p1(x-.5,y-1),p1(x+.5,y-1),r+1.3,r+1.3,z,z))   # staw
    return h
def hand(kind):
    h=np.full((H,W),-99,np.float32)
    h=np.maximum(h,capsule(p1(206,128),p1(262,158),25,24,2,-2)); h=np.maximum(h,capsule(p1(200,160),p1(262,170),25,22,0,-3)); h=np.maximum(h,capsule(p1(255,164),p1(330,178),25,27,-2,-6))
    for (x,y) in((198,113),(197,139),(196,161),(192,180)): h=np.maximum(h,capsule(p1(x,y),p1(x+30,y*.6+64),12,8,14,8))   # sciegna / klykcie
    for y,x,r in((181,132,10),(161,126,11),(140,124,11.4)):
        h=seg(h,[(196,y-1),(158,y-3),(x,y+1),(x+3,y+5)],[11.6,r+.4,r,r*.86],[14,16,11,0])
    if kind=='point': h=seg(h,[(200,113),(118,102),(68,104),(30,112)],[12.8,11.4,10.2,8.0],[16,19,17,15])
    else: h=seg(h,[(198,115),(158,113),(125,119),(129,124)],[12.4,11.6,11,9],[17,19,13,0])
    # kciuk oparty na trzonku od gory
    if kind=='point': h=seg(h,[(232,124),(200,95),(166,88)],[13,10.6,8.6],[4,3,3])
    else: h=seg(h,[(232,124),(196,86),(166,70)],[13,10.6,8.8],[4,5,8])
    L=hand_paint(h,{'point':143,'grip':145}[kind])
    # paznokiec i kreski skory
    if kind=='point':
        ink(L,P((29,104),(37,102),(47,101)),2.6,'#f3e3d8',.75,1); ink(L,P((48,99),(50,103),(48,108)),1.1,op=.6,seed=2)
        ink(L,P((116,95),(119,101),(118,109)),1.3,op=.55,seed=3); ink(L,P((121,96),(124,102),(123,108)),1.0,op=.45,seed=4); ink(L,P((67,98),(69,104),(68,110)),1.1,op=.5,seed=5)
        ink(L,P((190,106),(150,99),(112,94),(70,97)),1.7,'#f6e6da',.5,6)
    for y in(140,161,181): ink(L,P((160,y-10),(163,y-3),(160,y+4)),1.0,op=.35,seed=y)
    ink(L,P((228,142),(246,152),(262,158)),1.4,op=.4,seed=7); ink(L,P((226,162),(244,168),(262,172)),1.4,op=.4,seed=8)
    return L
def shade(dst,layer,dx,dy,s,op):
    M=np.float32([[1,0,dx*K],[0,1,dy*K]]); a=blur(cv2.warpAffine(layer[...,3],M,(W*K,H*K)),s*K)*op; dst[...,:3]*=1-a[...,None]
def pose(kind):
    c=new(); s=sleeve(); over(c,s); st=stamp(); hd=hand(kind)
    # dlon wychodzi z ciemnego wylotu rekawa
    cut=up(sm(322+OX,296+OX,X)); hd=hd*np.clip(cut,0,1)[...,None]; fade=up(sm(316+OX,282+OX,X)*.75+.25)[...,None]; hd[...,:3]*=fade
    shade(st,hd,1,6,4,.65); over(c,st); shade(c,hd,3,7,5,.5); over(c,hd); return np.clip(c,0,1)
if __name__=='__main__':
    for k in(sys.argv[1:] or ['point','grip']): np.save(TMP+k+'.npy',pose(k).astype(np.float16))
