"""Przedstawiciele obcych korporacji, malowani od nowa (bez renderu 3D) tym samym silnikiem co Kunegunda (tut_hr2).
python3 reps.py OUT [nimb|siarka]  ->  OUT/deal_heaven_rep.png, OUT/deal_hell_rep.png (1040x640, klatki 0 uprzejmy, 1 urazony)"""
import sys, numpy as np, cv2
from farba import *
BIG=[(110,34,18,.8,0),(70,22,12,.8,0),(42,14,9,.82,.5),(22,8,7,.8,1.5)]
MID=[(60,18,10,.75,0),(34,11,7,.8,0),(20,6,5,.85,.7)]
FINE=[(28,9,6,.8,0),(15,6,4,.85,.3)]
DARK='#0c0b0f'
TON=(np.clip(noise(301,22)+.6*noise(302,8),-1.6,1.6),np.clip(noise(303,10),-1.6,1.6))
def new(): return np.zeros((H*K,W*K,4),np.float32)
def lit(h,rp,g=1.,key=1.,rim=('#5fa866',.4),fill=('#b3202c',.2),amb=.10,occ=None,L=(-.62,-.62,.50)):
    n=normals(h,g); v=amb+key*lam(n,L)**1.25*.92
    if occ is not None: v=v*occ
    q=v*8; v=(np.floor(q)+sm(.28,.72,q-np.floor(q)))/8*.8+v*.2     # plamy farby zamiast gladkiego przejscia
    c=ramp(v,rp); o=1 if occ is None else .35+.65*occ
    c=c+(lam(n,(.93,-.18,.02))**3.2*rim[1]*o)[...,None]*rgb(rim[0])+(lam(n,(-.72,.62,.10))**2.4*fill[1]*o)[...,None]*rgb(fill[0])
    cold=rp in(ALB,FEA,SKN); c=c*(1+(.035 if cold else .10)*(TON[0]-(.5 if cold else 0))[...,None]*np.array([1.,.15,-.9])+.07*TON[1][...,None])
    return np.clip(c,0,1)
def dome(m,r,a): 
    d=cv2.distanceTransform((m>.5).astype(np.uint8),2,5); return a*np.sqrt(np.clip(1-(1-np.clip(d/r,0,1))**2,0,1)).astype(np.float32)
def folds(h,F,k=1.):
    for a,b,c,am,w in F: h=fold(h,(a,b,c),am*k,w)
    return h
def inkf(L,F,w=1.5,op=.6,s=0):
    for i,(a,b,c,_,_) in enumerate(F): ink(L,[(p[0]+1,p[1]+1.5) for p in(a,b,c)],w,op=op,seed=s+i)
def flat(L,p,rp,v,seed,smooth=False,ps=FINE,w=1.8,flow=None):
    """plaski przedmiot: kolor z rampy, pedzel, kontur"""
    m=poly(p,smooth); a=paint(ramp(v+noise(seed,5)*.04,rp),m,ps,seed,jit=.07,flow=flow)
    q=list(p)+[p[0]]
    if smooth: ink(a,q,w,seed=seed,taper=False)
    else:
        for i in range(len(p)): ink(a,[q[i],((q[i][0]+q[i+1][0])/2,(q[i][1]+q[i+1][1])/2),q[i+1]],w,seed=seed+i,taper=False)
    return over(L,a)
def shadow(dst,layer,dx,dy,s,op):
    """cien warstwy tylko na tym, co juz namalowane"""
    dst[...,:3]*=1-(blur(move(layer,0,dx=dx,dy=dy)[...,3],s*K)*op)[...,None]
def put(dst,layer,sh=(3,6,6,.6)): shadow(dst,layer,*sh); return over(dst,layer)
def glow(L,m,col,s,op):
    a=np.clip(blur(up(m),s*K)*op,0,.9)[...,None]; return over(L,np.dstack([a*rgb(col),a]).astype(np.float32))
def hand_paint(h,rp,seed,rim,fill):
    m=(h>-50).astype(np.float32); hh=np.where(h>-50,h,0); ao=np.clip(1-(blur(hh,5)-hh)*.09,.35,1)
    L=paint(lit(blur(hh,.7),rp,.95,1.,rim,fill,.13,ao*m+1-m),blur(m,.6),FINE,seed,jit=.05)
    M2=(up(blur(m,1.1))>.5).astype(np.float32); E=lambda n:cv2.getStructuringElement(2,(n,n))
    out=np.clip(cv2.dilate(M2,E(5))-cv2.erode(M2,np.ones((2,2))),0,1); H2=up(blur(hh,.5)); st=cv2.morphologyEx(H2,cv2.MORPH_BLACKHAT,E(13))
    e=np.maximum(blur(out,.8)*np.clip(.85+.25*noise(seed,5,(H*K,W*K)),.35,.97),blur(cv2.erode(M2,E(9))*sm(1.6,4.2,st),.7)*.88)[...,None]
    L*=blur(np.maximum(M2,out),.7)[...,None]; L*=1-e; L[...,:3]+=e*rgb(DARK); L[...,3:]+=e; return L
def fing(h,p,r,z=0,tp=.12):
    for i in range(len(p)-1): h=np.maximum(h,capsule(p[i],p[i+1],r*(1-tp*i),r*(1-tp*(i+1)),z,z))
    return h
def hood(HO,HI,F,rp,rim,fill,seed,depth='#050407',hi=('#7d6e86','#5d9462'),amb=.10):
    mo,mi=poly(HO),poly(HI); do=cv2.distanceTransform((mo>.5).astype(np.uint8),2,5); di=cv2.distanceTransform((mi<.5).astype(np.uint8),2,5)
    t=blur(di/(di+do+1e-3),2.5)*(mo>0); h=np.where(mo>.5,58*np.cos(np.clip(t,0,1)*np.pi/2)**.8,0); h=folds(h,F)
    q=spline(HI,8,True); dr,_,_=near(np.vstack([q,q[:1]])); h=h+7*np.exp(-((dr-4)/4.)**2)*(mi<.5)
    y1=max(p[1] for p in HO); occ=(.42+.58*sm(0,14,di))*(1-.45*sm(y1-80,y1-10,Y)); c=lit(h,rp,1.15,1.08,rim,fill,amb,occ)
    i_=sm(.35,.75,mi)[...,None]; c=c*(1-i_)+rgb(depth)*i_
    L=paint(c,mo,BIG[1:],seed,jit=.09); inkf(L,F,1.5,.6,seed); n=len(HI); m=len(HO)
    ink(L,HI[n//2:]+HI[:2],2.6,seed=seed+30); ink(L,HI[1:n//2+2],3.0,seed=seed+31)
    ink(L,HO[m//2:]+HO[:1],2.4,op=.9,seed=seed+32); ink(L,HO[:m//2+1],2.6,op=.9,seed=seed+33)
    ink(L,[(p[0]-5,p[1]-4) for p in HI[-n//2+1:]+HI[:1]],1.4,hi[0],.6,seed+41); ink(L,[(p[0]-5,p[1]+3) for p in HO[1:m//2-1]],1.4,hi[1],.55,seed+43)
    return L
def lower_face(px,py,s,rp,seed,op=0.,wid=1.,curve=.007,lips=.5,top=218,skew=0.):
    """zuchwa i usta wylaniajace sie z cienia kaptura; curve>0 usmiech, <0 grymas, op – otwarcie"""
    x=(X-px)/s; y=(Y-py)/s+254; y0=y; y=y+skew*x
    f=np.sqrt(np.clip(1-(x/(41*wid**.4))**2-((y0-212)/(78+op))**2,0,1))*44*s; b=np.sqrt(np.clip(1-(x/17)**2-((y0-(274+op))/14)**2,0,1))*5*s
    li=np.exp(-((y-(249-(curve+.003)*x*x))/2.3)**2)*sm(18*wid,9*wid,np.abs(x)); lo=np.exp(-((y-(259+.85*op-curve*x*x))/2.6)**2)*sm(13*wid,7*wid,np.abs(x))
    h=blur(f+b,1.8)+(2.4*li+2.8*lo)*s
    v=(.05+1.02*lam(normals(h),(-.42,.55,.55))**1.45)*sm(top,top+48,y0)*(f>1)
    gap=np.exp(-((y-(254.5+.5*op-curve*x*x*1.15))/(1.5+.6*op))**2)*sm(20*wid,13*wid,np.abs(x))
    v=v*(1-.97*gap); c=ramp(v,rp); c=c*(1-(lips*np.clip(li+lo,0,1)*(1-gap))[...,None]*np.array([.15,1,.8]))
    L=paint(np.clip(c,0,1),(v>.05).astype(np.float32),[(24,8,5,.7,0),(13,5,4,.7,0)],seed,jit=.07,edge=.4,under=.6)
    return L*up(blur(sm(.05,.2,v)*.94,1.5))[...,None].clip(0,1), up(blur(gap,.4))
def line(L,p,w,rp,seed,flex=0):
    """metalowy pret: kontur, kolor, blik"""
    ink(L,p,w+3.6,DARK,.97,seed,False); ink(L,p,w,rp[1],.97,seed,False); ink(L,[(a-w*.22,b-w*.22) for a,b in p],w*.32,rp[2],.85,seed+1,False); return L
def disc(L,x,y,r,rp,seed,w=1.8):
    p=[(x+r*np.cos(a),y+r*np.sin(a)) for a in np.linspace(0,2*np.pi,9)[:-1]]
    return flat(L,p,rp,.62-.018*(X-x)*12/r-.018*(Y-y)*12/r,seed,True,[(14,6,4,.8,0)],w)
PAPER=noise(77,.8,(H*K,W*K))*.6+noise(78,2.0,(H*K,W*K))*.5
def done(L,sat=.93,gain=1.):
    a=np.clip(L[...,3:],1e-4,1); c=np.clip(L[...,:3]/a,0,1); g=c.mean(-1,keepdims=True); c=np.clip((g+(c-g)*sat)*gain*(1+.035*PAPER[...,None]),0,1)
    q=np.dstack([c*a,a*(L[...,3:]>0)]); q=cv2.resize(q,(W,H),interpolation=cv2.INTER_AREA); a=q[...,3:]; return np.dstack([np.where(a>.003,q[...,:3]/np.maximum(a,.003),0),a])

# ====================== PAN KLEMENS (NIMB) ======================
ALB=[(0,'#101119'),(.22,'#1f212d'),(.45,'#3c404f'),(.66,'#676a7a'),(.85,'#989aa6'),(1,'#c9c6c6')]
FEA=[(0,'#14151f'),(.3,'#2f3444'),(.6,'#646b7e'),(.85,'#a0a5b0'),(1,'#d2d0cd')]
SKN=[(0,'#0d0b10'),(.25,'#2a222b'),(.5,'#574853'),(.75,'#94807f'),(1,'#c9b5a8')]
NAVY=[(0,'#0c1224'),(.4,'#1a2b55'),(.75,'#2f4d8c'),(1,'#5b7dba')]
LIN=[(0,'#2c2c37'),(.4,'#6d6c78'),(.8,'#b8b2b0'),(1,'#ddd4cb')]
STEEL=['#0c0b0f','#565c6b','#b4bcc6']; STL=[(0,'#1c1f28'),(.5,'#5d6473'),(1,'#c0c7cf')]
NR=('#6d9be0',.42); NF=('#4a3a62',.22)
def wing(sx,droop):
    """skrzydlo z trzech rzedow lotek; sx=-1 lewe, 1 prawe"""
    P=lambda x,y:(260+sx*(x*.93 if x<195 else 181+(x*.93-181)*.58),y); c=np.zeros((H,W,3),np.float32); A=np.zeros((H,W),np.float32); E=np.zeros((H*K,W*K),np.float32); r=np.random.default_rng(3+(sx>0)); hi=new(); F=[]
    arm=spline([(78,350),(128,252),(176,196),(214,196),(236,232)],14)
    rows=[(15,235,17,.42,.35,1.0),(12,150,16,.58,.18,.86),(10,84,15,.75,.02,.8)]
    for n,ln,w,val,st,e in rows:
        for i in range(n):
            t=st+(e-st)*i/(n-1); b=arm[int(t*(len(arm)-1))]; l=ln*(.52+.62*np.sin(np.pi*(.18+.6*t)))*r.uniform(.93,1.07); a=np.deg2rad(98-26*t+droop+r.normal(0,2)); d=np.array([np.cos(a),np.sin(a)]); q=np.array([-d[1],d[0]])
            at=lambda u,o:P(*(b+d*l*u+q*o*w+np.array([10*u*u,0])))
            p=[at(0,-.45),at(.4,-.62),at(.8,-.55),at(1,.05),at(.85,.5),at(.4,.6),at(0,.45)]
            m=poly(p); m2=poly(p,k=K); dd,_,sd=near(np.array([at(0,0),at(.5,0),at(1,0)]))
            v=val*(1.12-.35*((X-at(.5,0)[0])*d[0]*sx+(Y-at(.5,0)[1])*d[1])/l)+.13*(sd*sx<0)-.008*dd+r.normal(0,.035); v=v*(.72 if sx>0 else 1)
            c=c*(1-m[...,None])+m[...,None]*ramp(v,FEA); A=np.maximum(A,m); ed=np.clip(m2-cv2.erode(m2,cv2.getStructuringElement(2,(5,5))),0,1); E=np.maximum(E*(1-m2),ed*r.uniform(.6,.95))
            F.append([at(.12,0),at(.5,0),at(.86,0)])
    fl=(np.full((H,W),np.pi/2-sx*.18,np.float32),np.full((H,W),.75,np.float32)); L=paint(np.clip(c,0,1),A,MID,5+sx,flow=fl,jit=.09)
    # poszarpane konce piór + kontur
    e=(blur(E,.7)*np.clip(.85+.3*noise(9+sx,6,(H*K,W*K)),.3,1))[...,None]; L*=1-e; L[...,:3]+=e*rgb(DARK); L[...,3:]+=e
    for i,f in enumerate(F[15:]): ink(L,f,.9,'#c9cbd0' if sx<0 else '#6f8fc4',.35,i)
    bar=[P(*p) for p in [(66,372),(84,330),(122,252),(172,192),(214,184),(240,214),(238,240),(214,216),(182,222),(142,276),(110,352),(90,384)]]
    m=poly(bar); h=dome(m,15,15)+noise(6,4)*.5; B=paint(lit(h,FEA,1.,1.,NR,NF,.16),m,MID,15+sx); ink(B,bar[:6],2.6,seed=1); ink(B,bar[6:],2.2,seed=2); 
    ink(B,[(x+3,y+4) for x,y in bar[1:4]],1.4,'#d9dbdc',.55,3); 
    for i in range(9): p=arm[10+i*4]; ink(B,[P(p[0]-6,p[1]+2),P(p[0]-1,p[1]+11),P(p[0]+7,p[1]+13)],1.1,'#23252f',.6,20+i)
    return put(L,B,(0,8,5,.6))
def halo(on,tilt):
    """aureola = swietlowka na stalowym wysiegniku"""
    L=new(); c,s=np.cos(np.deg2rad(tilt)),np.sin(np.deg2rad(tilt)); el=lambda a,rx=92,ry=23:(258+rx*np.cos(a)*c-ry*np.sin(a)*s,62+rx*np.cos(a)*s+ry*np.sin(a)*c)
    ring=np.array([el(a) for a in np.linspace(0,2*np.pi,49)]); d,_,_=near(ring); lam_=sm(8.5,7,d)
    if on: glow(L,lam_,'#cfe4fb',13,1.6); 
    v=.86-.05*d+.10*np.sin((X-258)/30)+noise(8,4)*.05 if on else .42-.03*d-.0011*(X-258)*1.2+noise(8,4)*.07
    R=paint(ramp(v,[(0,'#27365a'),(.45,'#6f94cc'),(.75,'#c3dbf2'),(1,'#f3f6f2')] if on else [(0,'#171b28'),(.4,'#3d475d'),(.8,'#6f7c91'),(1,'#97a0ab')]),lam_,[(26,8,5,.8,0),(14,5,4,.8,0)],21)
    for k_,w,sd in((9.5,2.4,1),(-9.5,1.8,2)): ink(R,[el(a,92+k_,23+k_*.82) for a in np.linspace(.2,2*np.pi+.2,18)],w*.8,'#141a2a' if on else DARK,.9,sd,False)
    for a0 in(1.0,2.2,4.1,5.35):
        for w,col,o in((9,DARK,12.5),(5.5,'#4b5263',10),(1.6,'#b4bcc6',8)): ink(R,[el(a0-(.012 if w<2 else 0),92+u*o,23+u*o*.82) for u in(-1,0,1)],w,col,.95,int(a0*9),False)
    if not on: ink(R,[el(2.9),el(3.1,88,20),el(3.2,95,26),el(3.4)],1.2,DARK,.9,6)
    return over(L,R),el(5.35)
def klemens(up_):
    L=new(); 
    for sx in(-1,1): over(L,wing(sx,-7 if up_ else 0))
    hl,tip=halo(not up_,13 if up_ else -4); boom=new(); line(boom,[(382,372),(394,300),(384,226)],8,STEEL,1); line(boom,[(384,226),(368,140),tip],6,STEEL,3); line(boom,[(391,222),(376,142),(tip[0]+7,tip[1]+4)],2.6,STEEL,5); disc(boom,385,226,11,STL,7); disc(boom,tip[0],tip[1],7,STL,8)
    for i in range(6): ink(boom,[(385,250+i*13),(392,254+i*13),(399,250+i*13)],2,'#1b1c24',.9,i)
    put(L,boom,(4,6,5,.5))
    # habit: peleryna, rozciecie z koszula i krawatem
    BP=[(196,330),(260,350),(326,328),(388,350),(446,394),(478,470),(488,560),(470,640),(470,700),(50,700),(50,640),(32,560),(42,470),(74,394),(132,350)]; m=poly(BP); h=dome(m,86,58)
    F=[((120,372),(92,450),(96,560),12,13),((160,356),(128,452),(142,560),11,12),((400,372),(428,450),(424,560),12,13),((362,356),(392,452),(378,560),11,12),((206,372),(178,470),(202,590),10,11),((318,372),(344,470),(318,590),10,11),
       ((62,440),(120,520),(230,560),13,13),((458,440),(400,520),(292,560),13,13),((48,530),(110,580),(200,592),11,12),((472,530),(410,580),(320,592),11,12)]
    h=folds(h,F,.75); occ=(.42+.58*sm(330,392,Y+.12*np.abs(X-260)))*(1-.25*sm(560,640,Y)); B=paint(lit(h,ALB,1.0,.92,NR,NF,.13,occ),m,BIG+[(15,5,5,.8,1.2)],51,jit=.13); inkf(B,F,1.7,.62,60); B*=up(1-sm(610,622,Y))[...,None]
    ink(B,BP[-1:]+BP[:1],2,seed=1); ink(B,[(132,350),(74,394),(42,470),(32,560),(46,632)],2.0,op=.8,seed=2); ink(B,[(388,350),(446,394),(478,470),(488,560),(474,632)],2.0,op=.8,seed=3)
    ink(B,[(126,358),(74,402),(48,474),(39,552)],1.6,'#d0cfd0',.55,4); ink(B,[(392,356),(440,400),(470,474)],1.5,'#7ba3e0',.55,5); put(L,B,(0,-3,8,.5))
    S=new(); flat(S,[(214,346),(306,346),(296,430),(263,556),(228,430)],LIN,.62-.0026*(X-240)-.0010*(Y-350),31,ps=MID)
    for a,b in(((236,400),(248,500)),((290,398),(276,500))): ink(S,[a,((a[0]+b[0])/2+2,450),b],1.2,'#4b4b58',.6,a[0])
    flat(S,[(247,372),(275,372),(272,394),(283,500),(263,540),(243,500),(251,394)],NAVY,.66-.010*(X-252)-.0006*(Y-380),32); ink(S,[(250,394),(262,398),(273,393)],2,seed=3); ink(S,[(255,402),(251,450),(250,498)],1.6,'#7f9dd0',.5,4)
    for i in range(4): ink(S,[(248-i*.6,418+i*26),(262,426+i*26),(276+i,414+i*26)],1.4,'#101a35',.65,i+9)
    put(L,S,(0,0,3,.4)); 
    G=new()   # klapy habitu nad koszula
    for sx in(-1,1):
        q=[(260+sx*44,338),(260+sx*72,372),(260+sx*56,430),(260+sx*6,566),(260+sx*22,440)]; mm=poly(q,False); hh=dome(mm,14,12); g=paint(lit(hh,ALB,1.,1.,NR,NF,.16),mm,MID,33+sx)
        for a,b in zip(q,q[1:]+q[:1]): ink(g,[a,((a[0]+b[0])/2+sx,(a[1]+b[1])/2),b],2,seed=int(b[1]),taper=False)
        over(G,g)
    put(L,G,(3,5,4,.6))
    # identyfikator z kluczem-chmurka
    Bd=new(); ink(Bd,[(148,440),(156,430),(160,420)],2.2,'#1a1c26',.95,1); flat(Bd,[(128,442),(178,438),(182,508),(133,512)],LIN,.72-.003*(X-130)-.002*(Y-440),35); flat(Bd,[(128,442),(178,438),(179,451),(129,455)],NAVY,.6,36,w=1)
    for x,y,r in((149,473,6),(158,469,7.5),(166,475,6),(157,478,7)): cv2.circle(Bd,(int(x*K),int(y*K)),int(r*K),(*map(float,rgb('#24427c')),1.),-1,cv2.LINE_AA)
    ink(Bd,[(158,480),(158,490),(159,500)],3.4,'#24427c',1,2,False); ink(Bd,[(159,493),(163,493),(166,492)],2.6,'#24427c',1,3,False); ink(Bd,[(159,499),(163,499),(165,498)],2.6,'#24427c',1,4,False); ink(Bd,[(148,440),(153,438),(159,438)],6,'#3a3f4d',.95,5,False)
    put(L,Bd,(3,4,3,.6))
    # kaptur + loki peruki + twarz w cieniu
    HO=[(262,86),(306,98),(342,132),(362,182),(370,238),(372,296),(352,346),(260,368),(166,346),(148,296),(150,238),(160,182),(180,132),(216,98)]
    HI=[(258,132),(290,142),(314,172),(324,216),(322,262),(306,308),(260,334),(212,308),(196,262),(194,216),(204,172),(226,142)]
    HF=[((258,92),(238,112),(222,142),8,8),((272,92),(296,116),(306,144),8,8),((214,104),(180,156),(176,230),10,10),((190,132),(160,200),(162,280),8,8),((312,106),(346,160),(348,230),10,10),((338,136),(362,200),(360,280),8,8),((160,290),(186,328),(240,358),9,9),((362,290),(334,328),(280,358),9,9)]
    hd=hood(HO,HI,HF,ALB,NR,NF,71,'#06060a',('#d6d5d4','#86ade8'),.13)
    W_=new()
    for i,(x,y,r) in enumerate(((207,263,12),(213,285,12.5),(222,306,11.5),(313,263,12),(307,285,12.5),(298,306,11.5))):
        mm=poly([(x+r*1.15*np.cos(a),y+r*.86*np.sin(a)) for a in np.linspace(0,2*np.pi,9)[:-1]]); d=np.hypot((X-x)/1.15,(Y-y)/.86)/r; an=np.arctan2(Y-y,X-x)
        v=(.60 if x<260 else .42)*(1.15-.55*d)+.10*np.sin(an+d*9)-.12*(Y-y)/r; g=paint(ramp(v,LIN),mm,FINE,80+i); 
        ink(g,[(x+r*1.15*np.cos(a),y+r*.86*np.sin(a)) for a in np.linspace(0,6.6,12)],2.0,seed=i); sp=[(x+r*u*np.cos(5.5*u*1.6+2),y+r*.8*u*np.sin(5.5*u*1.6+2)) for u in np.linspace(.1,.85,9)]; ink(g,sp,1.4,'#1c1c26',.85,i+5); over(W_,g)
    inn=up(poly(HI))[...,None]
    fc,_=lower_face(260,290,1.0,SKN,181,0,.85 if up_ else 1.05,-.010 if up_ else .013); FL=over(new(),fc)
    for i,x in enumerate((231,289)):     # okulary: jedyne swiatlo
        R=23; cy=217+(4 if up_ else 0); r=np.hypot(X-x,(Y-cy)*1.05); lens=sm(R-1,R-3,r); lx,ly=(X-x)/R,(Y-cy)/R; s_=1 if i==0 else -1
        g=lens*sm(0,.12,ly-.02-.34*lx*s_) if up_ else lens*sm(.0,.14,.40-ly+.38*lx*(1 if i else .6))*sm(.95,.84,np.hypot(lx,ly))*(1-.72*np.maximum(np.exp(-((lx+.16-.1*ly)/.06)**4),np.exp(-((ly+.10+.1*lx)/.05)**4)))
        col=ramp(np.clip(.86-.30*lx-.40*ly+.10*noise(180+i,3),0,1),[(0,'#26364f'),(.45,'#6488b4'),(.8,'#b9d0e4'),(1,'#eef0ea')]); P=paint(col,(g>.5).astype(np.float32),[(18,7,4,.85,0),(10,4,3,.8,0)],160+i,jit=.08,edge=.6,under=.5)
        FL[...,:3]+=(up(blur(g,8))*.30)[...,None]*rgb('#6f9bd6'); over(FL,P); t=np.linspace(0,2*np.pi,14); c=[(x+R*np.cos(a+2.2),cy+R*.97*np.sin(a+2.2)) for a in t]; ink(FL,c,2.4,'#4e5564',.95,170+i,False); ink(FL,c[:6],1.5,'#b4bcc6',.85,172+i)
    y=215+(4 if up_ else 0); ink(FL,[(256,y),(260,y-4),(264,y)],2.4,'#8b94a2',.95,175,False); over(FL,W_); FL[...,3:]=np.clip(FL[...,3:],0,1); over(hd,FL*np.clip(inn*1.1,0,1))
    ink(hd,HI[6:]+HI[:2],2.4,seed=30); ink(hd,HI[1:7],2.3,op=.9,seed=31)
    hd=move(hd,-4 if up_ else 5,(260,350),2 if up_ else 0,7 if up_ else 0); put(L,hd,(3,10,8,.7))
    # biala koloratka i kolnierz nad kapturem
    C=new()
    for sx in(-1,1): flat(C,[(260+sx*4,362),(260+sx*50,344),(260+sx*62,362),(260+sx*30,398)],LIN,(.80 if sx<0 else .55)-.004*(Y-350),90+sx,w=2.2)
    put(L,C,(2,5,4,.6)); over(L,hl)
    # splecione dlonie na blacie, szerokie rekawy
    h=np.full((H,W),-99,np.float32); h=np.maximum(h,capsule((214,606),(246,604),20,20,-6,-4))
    for i in range(3): h=fing(h,[(228,588+i*13),(252,584+i*13),(276,590+i*13)],8,-3+i)
    h=np.maximum(h,capsule((312,606),(290,604),20,21,0,0))
    for i in range(4): h=fing(h,[(300,588+i*11.5),(270,583+i*11.5),(243,591+i*11.5)],7.8-.25*i,8+i*1.5)
    h=fing(h,[(304,590),(282,574),(256,572)],8.4,9); hs=hand_paint(h,SKN,95,NR,NF)
    if up_: hs=move(hs,0,(262,600),0,1)
    ct=glow(new(),((np.abs(X-260)<200)&(np.abs(Y-627)<4)).astype(np.float32),'#0a0b14',4.5,1.1); over(L,ct); put(L,hs,(2,5,5,.5))
    for sx in(-1,1):
        q=[(260+sx*50,574),(260+sx*92,546),(260+sx*160,528),(260+sx*216,548),(260+sx*226,600),(260+sx*198,626),(260+sx*120,631),(260+sx*56,628),(260+sx*46,604)]; mm=poly(q); hh=dome(mm,36,32)
        FF=[((260+sx*62,580),(260+sx*120,574),(260+sx*190,548),9,9),((260+sx*58,604),(260+sx*120,606),(260+sx*204,584),9,10),((260+sx*70,628),(260+sx*130,622),(260+sx*196,618),7,8)]
        g=paint(lit(folds(hh,FF),ALB,1.0,.92,NR,NF,.13,(.55+.45*sm(20,44,np.abs(X-260)-28))*(1-.45*sm(596,630,Y))),mm,MID+[(16,6,5,.8,1.2)],97+sx,jit=.13); inkf(g,FF,1.6,.6,sx+3); ink(g,q[:5],2.6,seed=6); ink(g,q[4:],2.3,op=.9,seed=7); ink(g,q[-3:]+q[:1],3,seed=8)
        ink(g,[(260+sx*57,632),(260+sx*49,606),(260+sx*53,580)],4,'#2a4579',.9,9); put(L,g,(3,4,5,.55))
    return done(L,.95,.90 if up_ else .95)

# ====================== MLODSZY SYN (SIARKA) ======================
SUT=[(0,'#0a070a'),(.25,'#171014'),(.48,'#2a1a1f'),(.70,'#46292c'),(.87,'#6b3d39'),(1,'#9b6250')]
RED=[(0,'#12070a'),(.3,'#33101a'),(.6,'#631a22'),(.85,'#93302e'),(1,'#c05a45')]
RSK=[(0,'#0e0709'),(.25,'#3a1217'),(.5,'#75261f'),(.78,'#b0503a'),(1,'#dc8a63')]
HRN=[(0,'#0b090b'),(.35,'#28211f'),(.7,'#5a4a41'),(1,'#a08a74')]
PAP=[(0,'#2b1d1f'),(.4,'#6e5450'),(.8,'#b59a88'),(1,'#d8c3ae')]
SR=('#ff6a2c',.50); SF=('#7a1424',.30)
def horn(sx,hot):
    P=lambda x,y:(260+sx*x,y); c=spline([P(58,128),P(98,108),P(122,72),P(116,34),P(98,8)],10); h=np.full((H,W),-99,np.float32); n=len(c)-1
    for i in range(n): h=np.maximum(h,capsule(c[i],c[i+1],19*(1-i/n)**.8+2.5,19*(1-(i+1)/n)**.8+2.5))
    d,t,_=near(c); m=(h>-50).astype(np.float32); hh=np.where(h>-50,h,0)+2.6*np.abs(np.sin(t*30))*(1-t*.6); q=lit(blur(hh,.6),HRN,1.05,1.,SR,SF,.12)
    if hot: q=q+(sm(.45,1,t)*m)[...,None]*rgb('#d8481c')*.75
    L=paint(np.clip(q,0,1),blur(m,.6),FINE,40+sx,jit=.07)
    for i in range(1,10):
        k=i/10.4; j=int(k*n); a=c[min(j+1,n)]-c[max(j-1,0)]; a=np.array([-a[1],a[0]])/np.hypot(*a); r=19*(1-k)**.8+2; b=c[j]; ink(L,[tuple(b-a*r),tuple(b+a*0+(c[min(j+2,n)]-b)*-.6),tuple(b+a*r)],1.7,DARK,.85,i)
    o=[];o2=[]
    for j in range(0,n,4): a=c[j+1]-c[j]; a=np.array([-a[1],a[0]])/np.hypot(*a); r=19*(1-j/n)**.8+2.5; o.append(tuple(c[j]+a*r)); o2.append(tuple(c[j]-a*r))
    ink(L,o+[tuple(c[-1])],2.4,seed=1); ink(L,o2+[tuple(c[-1])],2.4,seed=2); return L
def smoke(pts,seed,op,wd=10,col='#6d5a5e'):
    d,t,_=near(spline(pts,12)); w=wd*(.35+1.6*t); a=np.clip(np.exp(-(d/w)**2)*(1-t)**.8*(1.15+.45*noise(seed,6)),0,1); v=.5+.25*noise(seed+1,5); L=paint(ramp(v,[(0,'#2b2226'),(.5,col),(1,'#a08c88')]),(a>.12).astype(np.float32),[(30,12,7,.6,0),(16,7,6,.6,0)],seed,jit=.1,under=.3)
    return L*(up(blur(a,2)).clip(0,1)*op)[...,None]
def syn(up_):
    L=new()
    BP=[(190,336),(260,352),(330,336),(404,330),(474,352),(496,366),(484,430),(496,540),(502,640),(502,700),(18,700),(18,640),(24,540),(36,430),(24,366),(46,352),(116,330)]; m=poly(BP); h=dome(m,64,50)
    F=[((96,372),(66,460),(72,600),11,12),((424,372),(454,460),(448,600),11,12),((140,352),(112,470),(124,620),10,12),((380,352),(408,470),(396,620),10,12),((60,430),(110,470),(176,480),9,10),((460,430),(410,470),(344,480),9,10),((48,560),(110,590),(190,594),9,11),((474,560),(410,590),(330,594),9,11)]
    h=folds(h,F,.8); occ=(.40+.60*sm(334,396,Y+.10*np.abs(X-260)))*(1-.35*sm(560,640,Y)); q=lit(h,SUT,1.1,1.05,SR,SF,.10,occ)
    B=paint(q,m,BIG,51,jit=.10)
    for i,x in enumerate(range(-222,223,26)):      # prazek: pociagniecia kreda, przerywane faldami
        if abs(x)<70: continue
        r=np.random.default_rng(i); a=[(260+x*.92,352+.10*abs(abs(x)-150)),(260+x*1.0+r.normal(0,3),430),(260+x*1.03+r.normal(0,4),530),(260+x*1.05,634)]; ink(B,a,1.7,'#93302e' if x<0 else '#b0452e',.62,i,False)
    inkf(B,F,1.9,.7,60); ink(B,[(116,330),(46,352),(24,366),(36,430),(24,540),(18,636)],2.4,op=.9,seed=1); ink(B,[(404,330),(474,352),(496,366),(484,430),(496,540),(502,636)],2.4,op=.9,seed=2); ink(B,[(112,337),(54,356),(36,370)],1.8,'#b06a50',.6,3); ink(B,[(410,337),(466,356),(486,372),(478,430),(488,520)],1.9,'#ff7a3c',.6,4); over(L,B)
    # kamizelka, zabot, klapy
    S=new(); flat(S,[(206,350),(314,350),(300,470),(262,640),(220,470)],RED,.42-.0016*(X-230)-.0008*(Y-350),31,ps=MID)
    for i in range(5): 
        for j in(-1,1): ink(S,[(260+j*4,470+i*30),(260+j*16,486+i*30),(260+j*(34-5*i),492+i*30)],1.3,'#150a0e',.6,i*2+j)
    disc(S,261,520,4.5,PAP,5,1.4); disc(S,262,560,4.5,PAP,6,1.4)
    put(L,S,(0,0,3,.3)); G=new()
    for sx in(-1,1):
        q=[(260+sx*52,338),(260+sx*96,372),(260+sx*108,424),(260+sx*84,430),(260+sx*88,448),(260+sx*4,612),(260+sx*36,470)]; mm=poly(q,False); g=paint(lit(dome(mm,16,14),RED,1.,1.05,SR,SF,.18),mm,MID,33+sx)
        for a,b in zip(q,q[1:]+q[:1]): ink(g,[a,((a[0]+b[0])/2+sx,(a[1]+b[1])/2),b],2.3,seed=int(b[1]),taper=False)
        ink(g,[(260+sx*88,376),(260+sx*99,418)][:1]+[(260+sx*95,398),(260+sx*99,418)],1.5,'#d8735a',.5,7); over(G,g)
    put(L,G,(3,6,5,.6))
    J=new()
    for i,q in enumerate(([(238,366),(286,366),(304,450),(284,484),(262,470),(240,486),(222,450)],[(240,362),(284,362),(294,418),(276,440),(262,428),(244,442),(230,418)],[(244,352),(280,352),(284,388),(262,402),(240,390)])):
        mm=poly(q); hh=folds(dome(mm,14,12),[((262-j,360),(262-j*1.5,410),(262-j*1.9,470),5,5) for j in(-16,-5,7,17)]); g=paint(lit(hh,PAP,1.,.85,SR,SF,.10,.8+0*X),mm,FINE,60+i); ink(g,q+[q[0]],2.1,seed=i,taper=False)
        for j in(-14,0,14): ink(g,[(262+j*.6,q[0][1]+14),(262+j,q[0][1]+44),(262+j*1.2,q[-3][1]-4)],1.2,'#2b1d1f',.6,j+20)
        put(J,g,(0,5,3,.55))
    ink(J,[(252,392),(253,404),(262,410),(271,404),(272,391)],5.4,DARK,1,1,False); ink(J,[(262,410),(262,422),(262,430)],5.4,DARK,1,2,False); ink(J,[(252,392),(253,404),(262,410),(271,404),(272,391)],2.6,'#a7a3a4',1,1,False); ink(J,[(262,410),(262,422),(262,429)],2.6,'#a7a3a4',1,2,False); put(L,J,(3,6,5,.6))
    # rogi, kaptur, twarz
    HO=[(262,50),(292,78),(322,112),(348,160),(362,214),(376,268),(388,316),(352,352),(260,372),(168,352),(132,316),(144,268),(158,214),(172,160),(198,112),(230,78)]
    HI=[(259,104),(282,126),(306,166),(318,212),(314,262),(296,306),(260,338),(222,306),(204,262),(200,212),(212,166),(236,126)]
    HF=[((260,56),(242,84),(234,122),9,8),((266,58),(280,90),(290,128),8,8),((228,84),(188,150),(182,226),11,11),((192,124),(156,216),(154,296),9,9),((298,88),(338,156),(340,226),11,11),((330,124),(364,216),(368,296),9,9),((146,300),(186,334),(246,362),10,10),((374,300),(334,334),(276,362),10,10),((172,240),(182,290),(212,326),7,7),((350,240),(338,290),(308,326),7,7)]
    hd=hood(HO,HI,HF,SUT,SR,SF,71,'#060304',('#a86a55','#ff8a4a'),.11)
    fc,gap=lower_face(260,282,1.08,RSK,181,9 if up_ else 0,1.0 if up_ else 1.25,-.006 if up_ else .012,.35,212,0 if up_ else .16); FL=over(new(),fc)
    # zeby: brudna kosc w szczelinie ust, bez polysku
    if up_:
        tw=20 if up_ else 21; yy=(Y-282)/1.08; xx=(X-260)/1.08; cv_=-.006 if up_ else .015; op=9 if up_ else 1.5; mid=.5+.5*op-cv_*xx*xx*1.15
        tm=sm(3.0+.55*op,1.6+.45*op,np.abs(yy-mid))*sm(tw,tw-4,np.abs(xx)); g=paint(ramp(.60-.018*np.abs(xx)-.012*(X-260)+noise(5,3)*.06,PAP),(tm>.4).astype(np.float32),[(9,5,3,.85,0)],7,edge=.5); over(FL,g)
        for i,x in enumerate(np.arange(-17,18,5.6)): yc=282+1.08*(.5+.5*op-cv_*x*x*1.15); ln=2+op*.55; ink(FL,[(260+x*1.08,yc-ln),(260+x*1.09,yc),(260+x*1.08,yc+ln)],1.1,'#1a0d0f',.9,i,False)
        ink(FL,[(240,287),(260,287),(280,287)],1.3,'#1a0d0f',.9,33,False)
        e=[(260+x*1.08,282+1.08*(.5+.5*op-cv_*x*x*1.15-(2.6+.55*op)*(1-(x/22)**2))) for x in np.linspace(-22,22,7)]; ink(FL,e,1.8,'#12070a',.95,41); e=[(260+x*1.08,282+1.08*(.5+.5*op-cv_*x*x*1.15+(2.6+.55*op)*(1-(x/22)**2))) for x in np.linspace(-22,22,7)]; ink(FL,e,1.6,'#12070a',.95,42)
    else: ink(FL,[(283,270),(289,266),(293,261)],1.6,'#12070a',.9,44); ink(FL,[(286,273),(293,271),(297,265)],1.1,'#d07a55',.5,45)
    for sx in(-1,1):   # cienki was i kozia brodka
        u=-6 if not up_ else 7; ink(FL,[(260+sx*2,270),(260+sx*18,267),(260+sx*32,266+u*.6),(260+sx*41,262+u)],3.6,'#0a0608',.98,50+sx); 
    for i in(-5,0,5): ink(FL,[(260+i,304+(5 if up_ else 0)),(260+i*.8,322),(260+i*.1,346)],4.5,'#0a0608',.96,60+i)
    ink(FL,[(257,308),(257,324),(259,340)],1.1,'#7a3a2c',.6,66)
    for i,sx in enumerate((-1,1)):   # oczy: jedyne wlasne swiatlo
        x,y=260+sx*25,216+(3 if up_ else 0); wd,ht=(20,11) if up_ else (17,7.5); lx,ly=(X-x)/wd*sx,(Y-y)/ht; g=sm(1,.8,np.abs(ly+.45*lx+.05)*1.0+lx*lx*.95)*sm(-.95,-.6,ly+(.75 if up_ else .35)*lx+ .0+(.55 if up_ else .5))
        col=ramp(np.clip((.92 if up_ else .80)-.52*np.hypot(lx*.95,ly*.8)-.16*ly+noise(20+i,2.5)*.09,0,1),[(0,'#5a1008'),(.35,'#a82a12'),(.62,'#dc5f22'),(.85,'#f0a050'),(1,'#f6cf95')]); FL[...,:3]+=(up(blur(g,10))*(.62 if up_ else .42))[...,None]*rgb('#d8401a'); FL[...,3]=np.maximum(FL[...,3],up(blur(g,10)).clip(0,.6))
        over(FL,paint(col,(g>.5).astype(np.float32),[(12,5,3,.85,0),(7,3,2,.8,0)],30+i,edge=.5)); ink(FL,[(x-sx*1,y-ht*.75),(x-sx*1.2,y),(x-sx*1,y+ht*.75)],3,'#120608',.97,35+i)
        br=(-4 if not up_ else 2); ink(FL,[(260+sx*7,y+br-3),(260+sx*24,y-14+br*.6),(260+sx*43,y-22)],4.2,'#050304',1,38+i); ink(FL,[(260+sx*9,y+br-6),(260+sx*24,y-17+br*.6),(260+sx*40,y-24)],1.1,'#a23a20',.55,39+i)
    inn=up(poly(HI))[...,None]; over(hd,FL*np.clip(inn*1.1,0,1)); ink(hd,HI[6:]+HI[:2],2.6,seed=30); ink(hd,HI[1:7],2.9,seed=31)
    kap=new()
    for sx in(-1,1): over(kap,horn(sx,up_))
    slit=new()
    over(kap,hd)
    for sx in(-1,1):    # rog przebija kaptur: rozciecie z szwem
        hn=horn(sx,up_); mk=up(sm(148,122,np.hypot((X-(260+sx*58)),(Y-132)*1.0)+ (Y>136)*200+0*X))[...,None]; near_=up(sm(0,3,(X-260)*sx-47-4*np.cos((Y-126)/13.)-noise(6,3)))[...,None]; over(kap,hn*near_)
        ink(kap,[(260+sx*44,102),(260+sx*51,114),(260+sx*52,128),(260+sx*48,142),(260+sx*45,152)],4.2,DARK,.97,70+sx); ink(kap,[(260+sx*52,146),(260+sx*66,143),(260+sx*80,138)],2.6,DARK,.8,72)
        for i in range(4): ink(kap,[(260+sx*(40+(i in(1,2))*3),109+i*11),(260+sx*(48+(i in(1,2))*3),110+i*11),(260+sx*(56+(i in(1,2))*3),108+i*11)],1.8,'#a23f30',.9,75+i)
    kap=move(kap,-3 if up_ else 5,(260,360),0,8 if up_ else 7)
    if up_:
        for sx in(-1,1): over(L,smoke([(260+sx*92,226),(260+sx*140,206),(260+sx*180,166),(260+sx*222,150)],90+sx,.85,13))
    put(L,kap,(3,11,8,.75))
    # ksiega na biurku, lewa dlon z piorem kontraktu
    K1=new(); sh=glow(new(),((np.abs(X-256)<215)&(np.abs(Y-630)<4)).astype(np.float32),'#060304',7,1.); over(L,sh)
    flat(K1,[(66,596),(250,590),(256,632),(44,638)],PAP,.62-.0012*(X-60)+.003*(Y-600),101,ps=MID,w=2.4); flat(K1,[(44,632),(256,626),(256,637),(42,639)],RED,.5,103,w=1.6)
    for i in range(4): ink(K1,[(92-i*3,602+i*7),(140,601+i*7),(150+20*(i%2),600+i*7)],1.2,'#4a2c2a',.7,i)
    put(L,K1,(0,-3,5,.6))
    h=np.full((H,W),-99,np.float32); h=np.maximum(h,capsule((150,574),(166,592),20,22,0,2))
    for i,(x,y) in enumerate(((150,626),(167,630),(184,628),(199,620))): h=fing(h,[(152+i*11,592-i*2),(154+i*13,606-i*2),(x,y)],7.8,6+i)
    h=fing(h,[(148,584),(134,600),(128,614)],8,5); hl=hand_paint(h,RSK,95,SR,SF)
    for x,y,a in((150,630,0),(167,634,0),(184,632,2),(200,624,4),(127,618,-3)): ink(hl,[(x-1,y-6),(x,y),(x+a*.6,y+6)],5.6,'#0b0709',1,x,False)
    put(L,hl,(3,5,5,.6))
    q=[(70,530),(118,512),(164,536),(188,572),(170,590),(132,600),(84,612),(40,600),(38,560)]; mm=poly(q); FF=[((60,556),(110,556),(168,574),9,9),((60,586),(110,580),(150,588),8,8),((96,520),(130,540),(176,566),8,8)]
    g=paint(lit(folds(dome(mm,34,30),FF),SUT,1.1,1.05,SR,SF,.11),mm,MID,97,jit=.1); inkf(g,FF,1.7,.65,3); ink(g,q[:5],2.3,op=.9,seed=6); ink(g,q[4:]+q[:1],2.3,op=.9,seed=7); ink(g,[(189,566),(170,586),(136,597)],12,DARK,.97,9,False); ink(g,[(189,566),(170,586),(136,597)],8.5,'#5c1a20',.97,9,False); ink(g,[(186,565),(167,583),(135,594)],1.8,'#b0503a',.7,19); pass; put(L,g,(3,5,5,.6))
    # maszynka liczaca z kominkiem
    M=new(); IRN=[(0,'#120e11'),(.4,'#332a2e'),(.75,'#655256'),(1,'#a08a86')]
    flat(M,[(368,480),(392,478),(393,508),(369,510)],IRN,.72-.02*(X-368),110,w=2.2); flat(M,[(363,474),(397,472),(397,483),(364,485)],IRN,.8-.015*(X-364),111,w=2.2)
    flat(M,[(300,518),(414,502),(430,622),(312,640)],IRN,.66-.0022*(X-300)-.0022*(Y-505),112,ps=MID,w=2.8); flat(M,[(292,524),(300,518),(312,640),(303,636)],IRN,.35,113,w=2)
    flat(M,[(310,528),(406,514),(410,546),(314,560)],[(0,'#160507'),(1,'#5a1416')],.35+.3*np.exp(-((X-360)/40)**2),114,w=2.2)
    zz=[(320,549),(336,540),(350,546),(366,530),(380,538),(400,523)] if not up_ else [(320,528),(336,534),(350,530),(366,543),(380,540),(400,546)]
    gl=new()
    for a,b in zip(zz,zz[1:]): ink(gl,[a,((a[0]+b[0])/2,(a[1]+b[1])/2),b],2.4,'#ff7a35',.95,int(a[0]),False)
    M[...,:3]+=blur(gl[...,3],7)[...,None]*rgb('#d8401a')*.8; over(M,gl)
    for j in range(3):
        for i in range(4): x=326+i*24+j*3; y=576+j*20-i*3.2; disc(M,x,y+2,7.5,[(0,'#0e0a0c'),(1,'#241a1d')],120,1.2); disc(M,x,y,6.8,PAP if (i,j)!=(3,0) else RED,121+i+j*4,1.4)
    over(L,smoke([(380,470),(376,436),(392,402),(382,360)] if up_ else [(380,470),(384,446),(376,424)],98,.9 if up_ else .7,9)); put(L,M,(4,6,6,.65))
    # prawa dlon obejmuje maszynke
    h=np.full((H,W),-99,np.float32); h=np.maximum(h,capsule((446,560),(450,606),20,22,-4,-4))
    for i in range(4): y=548+i*18; h=fing(h,[(442,y+2),(424,y-5),(404-(i==1)*5+(i==3)*6,y+3)],9-.3*i,8-i)
    hr=hand_paint(h,RSK,96,SR,SF)
    for i in range(4): y=548+i*18; x=404-(i==1)*5+(i==3)*6; ink(hr,[(x+3,y+2),(x-3,y+4),(x-9,y+7)],5.4,'#0b0709',1,i,False)
    put(L,hr,(3,5,5,.6)); q=[(440,520),(478,508),(500,548),(504,600),(500,637),(438,637),(462,600),(464,560)]; mm=poly(q); FF=[((470,520),(478,570),(462,628),8,9),((486,530),(494,580),(486,630),8,8)]
    g=paint(lit(folds(dome(mm,24,24),FF),SUT,1.1,1.,SR,SF,.11),mm,MID,99,jit=.1); inkf(g,FF,1.7,.65,3); ink(g,q[:5],2.3,op=.9,seed=6); ink(g,q[4:]+q[:1],2.3,op=.9,seed=7); ink(g,[(444,524),(465,560),(463,600),(444,630)],12.5,DARK,.97,9,False); ink(g,[(444,524),(465,560),(463,600),(444,630)],9,'#5c1a20',.97,9,False); ink(g,[(447,526),(468,561),(466,598)],1.8,'#b0503a',.7,19); put(L,g,(-2,4,5,.55))
    return done(L,.92,1.)
def save(p,a): cv2.imwrite(p,(np.clip(a,0,1)[...,[2,1,0,3]]*255+.5).astype(np.uint8))
if __name__=='__main__':
    out=sys.argv[1]; w=sys.argv[2:] or ['nimb','siarka']
    if 'nimb' in w: save(out+'/deal_heaven_rep.png',np.hstack([klemens(False),klemens(True)]))
    if 'siarka' in w: save(out+'/deal_hell_rep.png',np.hstack([syn(False),syn(True)]))
