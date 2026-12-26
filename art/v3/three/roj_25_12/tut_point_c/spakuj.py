"""Tasmy PNG: reka, stukniecie, przybicie, petle tuszu, strzalka, stempel OK, kartka. Wejscie: point.npy, grip.npy z reka.py."""
import os, json, numpy as np, cv2
ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),*['..']*5))
OUT=os.path.join(ROOT,'assets/sprites/v3/roj','tut_point_c_'); TMP=os.environ.get('TUT_TMP','/tmp')+'/'
def rgb(h): return np.array([int(h[i:i+2],16) for i in(1,3,5)],np.float32)/255
VOID,BONE,BLOOD=rgb('#0b0a0e'),rgb('#f3d8d8'),rgb('#c01a22')
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def blur(a,s): return cv2.GaussianBlur(np.asarray(a,np.float32),(0,0),s)
def noise(seed,s,sh): a=blur(np.random.default_rng(seed).standard_normal(sh),s); return a/(a.std()+1e-6)
def half(a): return cv2.resize(a,(a.shape[1]//2,a.shape[0]//2),interpolation=cv2.INTER_AREA)
def save(name,a):                                      # a premultiplied, skala docelowa
    al=np.clip(a[...,3:],0,1); c=np.where(al>.003,a[...,:3]/np.maximum(al,.003),0); o=np.dstack([np.clip(c,0,1)[...,::-1],al])
    cv2.imwrite(OUT+name+'.png',(o*255+.5).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
def over(d,c,a): a=np.clip(a,0,1)[...,None]; d[...,:3]=d[...,:3]*(1-a)+c*a; d[...,3:]=d[...,3:]*(1-a)+a

# ---------- RUCH REKI ----------
CW,CH=560,400
def warp(a,dx,dy,ang=0,bend=0,squash=0):
    """sztywny ruch dloni wygaszany w rekawie (x 350..552), bend = ugiecie palca wokol klykcia"""
    h,w=CH*2,CW*2; yy,xx=np.mgrid[0:h,0:w].astype(np.float32); X,Y=xx/2,yy/2
    k=1-sm(350,552,X); t=np.deg2rad(ang)*k; cx,cy=330,215
    x=X-dx*k; y=Y-dy*k; u,v=x-cx,y-cy; x2=cx+np.cos(t)*u+np.sin(t)*v; y2=cy-np.sin(t)*u+np.cos(t)*v
    if bend:
        b=np.deg2rad(bend)*sm(200,120,x2)*sm(186,172,y2)*sm(112,124,y2+(x2-60)*.0); ux,uy=x2-196,y2-160
        x2,y2=196+np.cos(b)*ux+np.sin(b)*uy,160-np.sin(b)*ux+np.cos(b)*uy
    return cv2.remap(a[:h,:w],(x2*2).astype(np.float32),(y2*2).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
def dash(L,p,q,w,seed):
    n=26; r=np.random.default_rng(seed); 
    for col,ex,op in((VOID,5,.8),(BONE,0,.95)):
        m=np.zeros(L.shape[:2],np.uint8)
        for i in range(n):
            t=i/n; a=np.array(p)*(1-t)+np.array(q)*t; b=np.array(p)*(1-t-1/n)+np.array(q)*(t+1/n); cv2.line(m,tuple(np.int32(a*2)),tuple(np.int32(b*2)),255,max(1,int((w*2*np.sin(np.pi*(.12+.8*t))+ex))),cv2.LINE_AA)
        over(L,col,blur(m/255.,.7)*op)
def hand():
    p,g=[np.load(TMP+k+'.npy').astype(np.float32) for k in('point','grip')]
    save('hand',half(p))
    tap=[(0,0,0,0),(5,-1,1,-3),(11,-3,2,-7),(2,0,0,-2),(-11,2,-1,5),(-8,1.5,-.6,3.5),(-3,.5,0,1),(0,0,0,0)]
    fr=[]
    for i,(dx,dy,a,b) in enumerate(tap):
        f=warp(p,dx,dy,a,b)
        if i in(4,5):                                 # drobne kreski uderzenia przed opuszkiem
            e=(i-4)*9; c=np.array([45.,166.])
            for j,d in enumerate((128,176,226)): v=np.array([np.cos(np.deg2rad(d)),np.sin(np.deg2rad(d))]); dash(f,c+v*(17+e*.8),c+v*(36+e*.7),5.0-(i-4)*1.6,j)
        fr.append(half(f))
    save('tap',np.hstack(fr)); st=[(p,0,0,0),(g,1,-14,2),(g,3,-40,5),(g,1,-8,1),(g,0,22,-1.2),(g,0,22,-1.2),(g,1,-22,2),(p,0,-6,.5)]
    save('stamp',np.hstack([half(warp(a,dx,dy,an)) for a,dx,dy,an in st]))

# ---------- KRESKA SUCHEGO PEDZLA ----------
def stroke(shape,path,width,upto,seed,wet=.35):
    """zwraca alfe: pasma wlosia wzdluz sciezki, luki tam, gdzie pedzel schnie; upto = 0..1 dlugosci"""
    m=np.zeros(shape,np.float32); d=np.gradient(path,axis=0); n=np.stack([-d[:,1],d[:,0]],1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-6
    N=len(path); t=np.linspace(0,1,N); r=np.random.default_rng(seed); B=15; end=max(2,int(N*upto)); buf=np.zeros(shape,np.uint8)
    for b in range(B):
        v=(b+.5)/B*2-1; off=v*width/2*(.80+.20*r.random()); dry=np.interp(t,np.linspace(0,1,34),r.random(34)); lim=sm(.18,.95,t)*(1-wet)*(.62+.60*abs(v))+.16*abs(v)
        p=path+n*off[:,None]+np.stack([np.interp(t,np.linspace(0,1,30),r.normal(0,.5,30))]*2,1); on=(dry>lim)&(t>.012*r.random()*abs(v)*3)&(t<1-.05*r.random()*abs(v)); th=np.maximum(1,np.round(width/B*1.45)).astype(int)
        for i in range(0,end-1):
            if on[i]: cv2.line(buf,tuple(np.int32(p[i]*8)),tuple(np.int32(p[i+1]*8)),255,int(th[i]),cv2.LINE_AA,3)
    return blur(buf/255.,.75)
def blot(shape,x,y,r0,seed):
    r=np.random.default_rng(seed); a=np.linspace(0,2*np.pi,40,endpoint=False); q=r0*(1+.16*np.interp(a,np.linspace(0,2*np.pi,8),np.r_[(z:=r.normal(0,1,7)),z[0]]))
    m=np.zeros(shape,np.uint8); cv2.fillPoly(m,[np.int32(np.stack([x+q*np.cos(a),y+q*np.sin(a)],1)*8)],255,cv2.LINE_AA,3); return blur(m/255.,.6)
def lay(alpha,col,grain):
    L=np.zeros(alpha.shape+(4,),np.float32); over(L,VOID,np.clip(blur(cv2.dilate(alpha,cv2.getStructuringElement(2,(7,7))),1.6)*.92,0,1)); over(L,VOID,blur(alpha,9)*.55)
    over(L,1,0*alpha); over(L,col*(1-.05*np.clip(grain,0,2))[...,None],alpha); return L
def ring(name,w,h,wd,seed,F=10):
    H,W=h*2,w*2; T=1.12; N=520; t=np.linspace(0,1,N); r=np.random.default_rng(seed); a=np.deg2rad(-62)-t*T*2*np.pi       # rusza u gory z prawej, przeciwnie do zegara
    e=2.0 if w<h*1.4 else 2.15; m=23*2; rx,ry=W/2-m,H/2-m; c,s=np.cos(a),np.sin(a)
    x=np.sign(c)*np.abs(c)**(2/e); y=np.sign(s)*np.abs(s)**(2/e); wob=1+.034*np.sin(2*a+1.3)+.030*np.sin(3*a+seed)+np.interp(t,np.linspace(0,1,60),np.convolve(r.normal(0,.010,62),[.25,.5,.25],'valid')); k=(.855+.125*t)*wob
    k=k-.10*sm(.07,0,t)+.05*sm(.93,1,t); p=np.stack([W/2+x*rx*k,H/2+y*ry*k],1); p[:,1]+=.05*ry*np.sin(a*1+.6)
    d=np.gradient(p,axis=0); ang=np.arctan2(d[:,1],d[:,0]); width=wd*2*(.50+.62*np.abs(np.sin(ang-.75))**1.2)*(.35+.65*sm(0,.05,t))*(1-.62*sm(.86,1,t))*(1+.10*np.interp(t,np.linspace(0,1,14),r.normal(0,1,14)))
    bl=[]
    for tt,rr,o in((.004,wd*.62,0),(.02,1.5,-13),(.33,2.8,-12),(.36,1.5,-17),(.61,wd*.62,-1.5),(.63,3.0,-12),(.81,1.3,-13)):
        i=min(N-1,int(tt*N)); nn=np.array([-d[i,1],d[i,0]]); nn/=np.linalg.norm(nn); bl.append((tt,p[i]-nn*o*2,rr*2))
    fr=[]; g=noise(seed+3,3,(H,W))
    for f in range(F):
        q=[.05,.17,.31,.46,.60,.73,.85,.94,1,1][f]; al=stroke((H,W),p,width,q,seed)
        for j,(tt,xy,rr) in enumerate(bl):
            if q>=tt: al=np.maximum(al,blot((H,W),*xy,rr*(.7 if q-tt<.05 and f<9 else 1),seed+j))
        if f<8: i=int(q*N)-1; al=np.maximum(al,blot((H,W),*p[i],width[i]*.62,seed+40+f))        # mokra glowka
        if f==9:                                                                                    # sciekajaca kropla
            i=int(.5*N); i=int(np.argmax(p[:,1]*(t<.9))); q0=p[i]+(W*.05,0); lp=np.stack([np.full(30,q0[0]),np.linspace(q0[1],q0[1]+13,30)],1); al=np.maximum(al,stroke((H,W),lp,np.linspace(5,3,30),1,3,1)); al=np.maximum(al,blot((H,W),q0[0],q0[1]+14,3.6,77))
        fr.append(half(lay(al,BONE,g)))
    save(name,np.hstack(fr))
def arrow():
    w,h=220,130; H,W=h*2,w*2; t=np.linspace(0,1,260)[:,None]; b=lambda q,t:(1-t)**3*q[0]+3*(1-t)**2*t*q[1]+3*(1-t)*t*t*q[2]+t**3*q[3]
    q=np.array([(204,30),(150,6),(86,30),(30,92)],float)*2; p=b(q,t); p+=np.stack([np.interp(t[:,0],np.linspace(0,1,12),np.random.default_rng(s).normal(0,1.3,12)) for s in(1,2)],1)
    tt=t[:,0]; al=stroke((H,W),p,2*(4.2+5.2*sm(0,.55,tt)-2.6*sm(.75,1,tt)),1,5)
    u=np.linspace(0,1,110)[:,None]
    for i,qq in enumerate(([(66,40),(44,56),(34,76),(26,96)],[(24,98),(42,94),(62,92),(84,98)])): al=np.maximum(al,stroke((H,W),b(np.array(qq,float)*2,u),2*(8.5-4.8*u[:,0]) if i else 2*(3.6+5*u[:,0]),1,8+i,.6))
    for x,y,r in((25,98,5.4),(205,30,4),(118,46,2.2),(110,54,1.3),(92,110,1.8)): al=np.maximum(al,blot((H,W),x*2,y*2,r*2,int(x)))
    save('arrow',half(lay(al,BONE,noise(4,3,(H,W)))))

# ---------- STEMPEL OK ----------
def check(name='check',paper=0):
    w,h=132,112; H,W=h*2,w*2; m=np.zeros((H*2,W*2),np.uint8); c=(W,H)
    def L(p,q,t): cv2.line(m,tuple(int(v*4) for v in p),tuple(int(v*4) for v in q),255,int(t*4),cv2.LINE_8)
    cv2.ellipse(m,c,(46*4,36*4),0,0,360,255,int(4.6*4),cv2.LINE_AA); cv2.ellipse(m,c,(39*4,29.5.__int__()*4),0,0,360,255,int(1.6*4),cv2.LINE_AA)
    cv2.ellipse(m,(int(51*4),56*4),(int(9.5*4),int(12*4)),0,0,360,255,int(7.4*4),cv2.LINE_AA)
    L((73,41),(73,71),7.6); L((91,42),(76,57),6.8); L((78,54),(92,71),7.2)
    for x,y0,y1 in((69,40.5,40.5),(69,71.5,71.5)): L((x,y0),(x+8,y0),3.2)
    m=cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA)/255.; M=cv2.getRotationMatrix2D((W/2,H/2),9,1); m=cv2.warpAffine(m.astype(np.float32),M,(W,H))
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); m=cv2.remap(m,xx+noise(1,2.4,(H,W))*1.1,yy+noise(2,2.4,(H,W))*1.1,cv2.INTER_LINEAR)
    r=np.random.default_rng(12); sp=[]
    for i in range(9): a=r.random()*2*np.pi; d=1.03+r.random()**2*.20; sp.append((W/2+np.cos(a)*49*2*d,H/2+np.sin(a)*39*2*d,1.0+1.5*r.random()**2,i))
    gap=.62*noise(5,1.2,(H,W))+.8*noise(6,9,(H,W))+.35*noise(7,.7,(H,W)); el=np.hypot((xx-W/2)/98,(yy-H/2)/78); fr=[]
    for f in range(8):
        th=[-9,-9,-2.6,-2.0,-1.7,-1.5,-1.4,-1.4][f]; al=m*sm(th-.25,th+.35,-gap+.0) if f>1 else m
        al=np.clip(al,0,1)
        if f==0: al=np.maximum(blur(m,2.6)*1.5,sm(1.0,.86,el)*.55*(.7+.3*np.clip(noise(8,2,(H,W)),-1,1))).clip(0,1)
        if f==1: al=np.maximum(np.clip(blur(m,1.1)*1.35,0,1),sm(1.02,.9,el)*.24)
        k=[.0,.55,.85,1,1,1,1,1][f]
        if f:
            for x,y,rr,s in sp: al=np.maximum(al,blot((H,W),W/2+(x-W/2)*(.82+.18*k),H/2+(y-H/2)*(.82+.18*k),rr*2*(.75 if f>2 else 1.15),s))
        col=BLOOD*np.array([1.32,1.25,1.2,1.12,1.06,1.03,1,1][f])+np.array([.05,.10,.10])*([1,.8,.45,.2,.1,0,0,0][f])
        Q=np.zeros((H,W,4),np.float32)
        if paper: col=col*.80
        else: over(Q,VOID,sm(1.18,.80,el)*[.35,.5,.55,.55,.55,.55,.55,.55][f]); over(Q,VOID,blur(cv2.dilate(al,np.ones((5,5))),1.4)*.8)
        over(Q,(col*(1+.10*noise(9,4,(H,W)))[...,None]).astype(np.float32),al)
        ed=np.clip(al-cv2.erode(al,np.ones((3,3))),0,1); over(Q,np.minimum(col*1.35+.06,1).astype(np.float32),ed*.35)      # tusz zbiera sie na krawedzi
        if f<3:                                                                                                    # kurz spod gumy
            dr=[1.02,1.13,1.24][f]; du=np.exp(-((el-dr)/.055)**2)*sm(-.1,1.1,noise(20+f,4,(H,W)))*[.8,.6,.3][f]; over(Q,BONE,du)
        fr.append(half(Q))
    save(name,np.hstack(fr))

# ---------- KARTKA ----------
def note():
    w,h=420,220; H,W=h*2,w*2; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); r=np.random.default_rng(3)
    def edge(n,amp,seed): return sum(np.interp(np.arange(n),np.linspace(0,n,k),np.random.default_rng(seed+k).normal(0,a,k)) for k,a in((n//90,amp),(n//22,amp*.55),(n//6,amp*.28)))
    l,rr,t,b=22+edge(H,1.6,1),W-22-edge(H,1.8,2),30+edge(W,2.4,3),H-26-edge(W,3.4,4)
    def mask(i): return sm(-1,1,xx-l[:,None]-i)*sm(-1,1,rr[:,None]-i-xx)*sm(-1,1,yy-t[None]-i)*sm(-1,1,b[None]-i-yy)
    A=mask(0); inr=blur(mask(0),1); core=sm(-2,2,xx-l[:,None]-5)*sm(-2,2,rr[:,None]-5-xx)*sm(-2,2,yy-t[None]-5+noise(9,3,(H,W)))*sm(-2,2,b[None]-8+2*noise(8,4,(H,W))-yy)
    v=.0*xx+  .020*noise(11,60,(H,W))+.018*noise(12,16,(H,W))+.012*noise(13,1.0,(H,W))
    fib=cv2.GaussianBlur(np.random.default_rng(4).standard_normal((H,W)).astype(np.float32),(0,0),sigmaX=9,sigmaY=.7); v+=.010*fib/fib.std()
    c=rgb('#d9c9c0')*(1+v)[...,None]; dirt=np.clip(noise(14,22,(H,W))*.4-.12,0,.7); c=c*(1-dirt[...,None]*np.array([.14,.20,.20]))
    brd=np.minimum(np.minimum(xx-l[:,None],rr[:,None]-xx),np.minimum(yy-t[None],b[None]-yy)); c=c*(1-.26*np.exp(-np.maximum(brd-8,0)/16))[...,None]
    c=c*core[...,None]+rgb('#f1e6de')*(1-core)[...,None]*(1-.06*np.abs(noise(15,1.2,(H,W))))[...,None]        # jasny naderwany brzeg
    # nadruk: podwojna linia marginesu, linia naglowka, przerywany owal na stempel
    dry=sm(-1.5,-.2,noise(16,1.6,(H,W))); red=rgb('#8c1f28')
    def pr(m,a=.8): nonlocal c; m=(m*a*dry*core)[...,None]; c=c*(1-m)+red*m
    j=np.interp(np.arange(H),np.linspace(0,H,20),r.normal(0,.5,20))[:,None]; pr(np.exp(-((xx-66-j)/1.3)**4),.7); pr(np.exp(-((xx-74-j)/.9)**4),.5)
    j=np.interp(np.arange(W),np.linspace(0,W,30),r.normal(0,.5,30))[None]; pr(np.exp(-((yy-74-j)/1.4)**4)*(xx>66)*(xx<W-40),.6)
    ex,ey=W-144,H-124; an=np.arctan2((yy-ey)/70,(xx-ex)/90); er=np.hypot((xx-ex)/90,(yy-ey)/70); pr(np.exp(-((er-1)/.020)**4)*sm(-.15,.15,np.sin(an*22)),.75); pr(np.exp(-((er-.86)/.010)**4),.35)
    L=np.zeros((H,W,4),np.float32); sh=blur(cv2.warpAffine(A,np.float32([[1,0,4],[0,1,8]]),(W,H)),6); over(L,VOID,sh*.7); rim=cv2.dilate(A,cv2.getStructuringElement(2,(5,5))); over(L,VOID,rim*.9); over(L,np.clip(c,0,1).astype(np.float32),A)
    # kleks i zagiety rog
    for x,y,q in((W-60,96,5),(W-46,110,2.4),(W-70,112,1.6),(100,H-52,3.2)): over(L,rgb('#3a1c26'),blot((H,W),x,y,q*1.5,int(x))*.75)
    # pinezka z laku
    px,py,R=70,34,17; over(L,VOID,blur(blot((H,W),px+7,py+15,R*.95,1),4)*.65); q=blot((H,W),px,py,R,5); over(L,VOID,cv2.dilate(q,cv2.getStructuringElement(2,(5,5))))
    d=np.clip(1-((xx-px)/R)**2-((yy-py)/R)**2,0,1); nz=np.sqrt(d); lt=np.clip(-.42*(xx-px)/R-.60*(yy-py)/R+.55*nz,0,1); lt=np.floor(lt*6+.35*noise(17,1.6,(H,W)))/6
    over(L,(rgb('#3d0c14')+(rgb('#c4343c')-rgb('#3d0c14'))*np.clip(lt*1.25,0,1)[...,None]).astype(np.float32),q); over(L,rgb('#f3c3b8'),blur(np.exp(-(((xx-px+6)/4.2)**2+((yy-py+8)/2.4)**2)**2),.6)*.85)
    save('note',half(L))
if __name__=='__main__':
    import sys
    A=sys.argv[1:] or ['hand','rings','arrow','check','note']
    if 'hand' in A: hand()
    if 'rings' in A: ring('ring',300,240,9.5,3); ring('ring_s',160,150,6.8,11); ring('ring_w',560,190,10.5,21)
    if 'arrow' in A: arrow()
    if 'check' in A: check(); check('check_paper',1)
    if 'note' in A: note()
