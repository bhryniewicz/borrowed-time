"""Obrys, strzalka, ptaszek i papier. Tusz = wlosie pedzla rysowane wzdluz sciezki (suchy pedzel), bez renderu."""
import sys, json, numpy as np, cv2
OUT = sys.argv[1]; Z = 4
def rgb(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],np.float32)/255
VOID, BONE, BLOOD = rgb('#121015'), rgb('#f3d8d8'), rgb('#8e2030')
def blur(a,s): return cv2.GaussianBlur(np.asarray(a,np.float32),(0,0),s)
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def smooth(r,n,k): return np.interp(np.linspace(0,1,n),np.linspace(0,1,k),r.normal(0,1,k))
def spline(p,n=40):
    p=np.array(p,float); q=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); o=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3]; t=np.linspace(0,1,n,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.vstack(o+[q[-2][None]])
def resample(p,step=1.2):
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; n=max(8,int(s[-1]/step)); u=np.linspace(0,s[-1],n)
    return np.c_[np.interp(u,s,p[:,0]),np.interp(u,s,p[:,1])]

def stroke(shape, path, w, upto=1., seed=0, dry=.55, tail=.10, head=.02):
    """maska 0..1 (w skali Z). path w px, w = szerokosc, upto = narysowana czesc"""
    r=np.random.default_rng(seed); p=resample(path); n=len(p); t=np.linspace(0,1,n); d=np.gradient(p,axis=0); d/=np.hypot(*d.T)[:,None]+1e-6
    nn=np.c_[-d[:,1],d[:,0]]; press=.40+1.0*np.abs(np.sin(np.arctan2(d[:,1],d[:,0])+.62))**1.3+.10*smooth(r,n,11)   # stalowka scieta: gruba w dol, cienka w poprzek
    ww=w*np.clip(press,.34,1.6)*(.55+.45*sm(0,head,t))*(1-.86*sm(1-tail,1,t))
    m=np.zeros((shape[0]*Z,shape[1]*Z),np.uint8); B=19; e=int(np.ceil(n*upto)); jag=.35*np.array([smooth(r,n,int(n/5)+3) for _ in range(2)])
    for j in r.permutation(B):
        v=(j/(B-1)-.5); load=r.uniform(.28,1.25)*(1-.25*abs(v)*2)
        gap=load-(dry*sm(.35,1,t)+.14)+.17*smooth(r,n,int(n/22)+3)
        q=p+nn*((v*ww+jag[j%2]*(abs(v)>.38))[:,None]); th=np.maximum(1,(ww/B*1.75*Z)).astype(int); on=gap>.0; ej=e-int(r.uniform(0,1.6)*w/1.2*(upto<1)*(.3+2*abs(v)))
        pts=np.round(q*Z*8).astype(int)
        for i in range(min(max(ej,2),n)-1):
            if on[i]: cv2.line(m,tuple(pts[i]),tuple(pts[i+1]),255,int(th[i]),cv2.LINE_AA,3)
    return m.astype(np.float32)/255, p, e
def blob(m, c, rad, seed):
    """kleks: nieregularne serce, kilka wypustek i kropel obok"""
    r=np.random.default_rng(seed); a=np.linspace(0,2*np.pi,40,endpoint=False); k=1+.16*np.sin(a*3+r.uniform(0,6))+.12*np.sin(a*5+r.uniform(0,6))+.05*np.sin(a*8+r.uniform(0,6))
    pts=np.c_[c[0]+np.cos(a)*rad*k,c[1]+np.sin(a)*rad*k*.92]; cv2.fillPoly(m,[np.round(pts*Z*8).astype(np.int32)],1.,cv2.LINE_AA,3)
    for _ in range(int(3+rad)):
        b=r.uniform(0,2*np.pi); l=rad*r.uniform(1.5,3.0); q=(c[0]+np.cos(b)*l,c[1]+np.sin(b)*l); cv2.circle(m,tuple(int(v*Z*8) for v in q),int(max(.75,rad*r.uniform(.12,.34))*Z*8),1.,-1,cv2.LINE_AA,3)
def lay(m, col=BONE, under=True, seed=0, uw=2.0, op=.80):
    """maska -> RGBA: jasny tusz z ciemna obwodka (czytelny na ciemnym i na jasnym), nierowno kryjacy"""
    h,w=m.shape; r=np.random.default_rng(seed+5); g=blur(r.standard_normal((h,w)),5*Z); g/=g.std(); f=blur(r.standard_normal((h,w)),.8*Z); f/=f.std()
    m=np.clip(blur(m,.28*Z),0,1); body=np.clip(blur(m,1.6*Z),0,1); tone=np.clip(.95+.035*g+.02*f-.16*(1-sm(.35,.95,body)),.5,1.04)
    C=col*tone[...,None]; a=m*np.clip(.97+.03*g,.85,1); P=np.dstack([C*a[...,None],a])
    if under:
        k=int(uw*Z)*2+1; u=np.clip(blur(cv2.dilate(m,cv2.getStructuringElement(2,(k,k))),.9*Z)*op+blur(m,5*Z)*.34,0,.9)[...,None]
        P=P+np.dstack([VOID*u,u])*(1-P[...,3:])
    P=cv2.resize(P.astype(np.float32),(w//Z,h//Z),interpolation=cv2.INTER_AREA); al=P[...,3:]; P[...,:3]=np.where(al>1e-3,P[...,:3]/np.maximum(al,1e-3),0)
    return (np.clip(P,0,1)*255+.5).astype(np.uint8)
def save(n,a): cv2.imwrite(OUT+n,cv2.cvtColor(a,cv2.COLOR_RGBA2BGRA))

# ---------- PETLE ----------
PROG=[.02,.14,.31,.49,.66,.81,.93,1,1,1]
def loop(fw,fh,rx,ry,seed,sq):
    r=np.random.default_rng(seed); a=np.linspace(0,1,260)*2*np.pi*1.14+np.deg2rad(202); u=np.linspace(0,1,260)
    c,s=np.cos(a),np.sin(a); k=(np.abs(c)**sq+np.abs(s)**sq)**(-1/sq)             # miedzy elipsa a miekkim prostokatem, nigdy ramka
    wob=1+.030*np.sin(a*2+r.uniform(0,6))+.018*np.sin(a*3.3+r.uniform(0,6)); drift=(-9+18*u+13*sm(.90,1,u))
    x=c*k*wob; y=s*k*wob; tilt=np.deg2rad(-2.5); X=x*(rx+drift); Y=y*(ry+drift*.85)
    return np.c_[fw/2+X*np.cos(tilt)-Y*np.sin(tilt),fh/2+X*np.sin(tilt)+Y*np.cos(tilt)]
def ring(fw,fh,rx,ry,w,seed,sq,blots):
    path=loop(fw,fh,rx,ry,seed,sq); F=[]; tips=[]
    for i,q in enumerate(PROG):
        m,p,e=stroke((fh,fw),path,w,q,seed); tips.append([round(float(v),1) for v in p[min(e,len(p))-1]])
        blob(m,p[int(len(p)*.012)],w*.62*min(1,.6+.2*i),seed+1)
        for j,(t,off,rad,late) in enumerate(blots):
            if q>=t and i>=late:
                k=int(t*(len(p)-1)); d=p[min(k+2,len(p)-1)]-p[max(k-2,0)]; d/=np.hypot(*d)+1e-6; o=np.array((d[1],-d[0]))*off
                g=min(1.,.55+.25*(i-max(late,next(z for z,v in enumerate(PROG) if v>=t)))); blob(m,p[k]+o,rad*g,seed+10+j)
        if i>=8:                                                      # zaciek z najnizszego kleksa
            k=int(blots[0][0]*(len(p)-1)); c=p[k]; l=(7,13)[i-8]; q0=(c*Z).astype(int); cv2.line(m,tuple(q0),(q0[0]+Z//2,q0[1]+int((l+w*.5)*Z)),1.,int(1.7*Z),cv2.LINE_AA); cv2.circle(m,(q0[0]+Z//2,q0[1]+int((l+w*.5)*Z)),int(1.5*Z),1.,-1,cv2.LINE_AA)
        F.append(lay(m,seed=seed))
    return np.hstack(F),tips
RINGS=dict(small=(184,184,56,56,9.5,31,2.0,[(.60,3,5.0,0),(.36,13,3.0,0),(.98,9,2.2,7)]),
           medium=(300,300,112,112,13.5,47,2.35,[(.60,3,7.5,0),(.30,17,4.2,0),(.47,15,2.8,0),(.985,12,3.2,7)]),
           wide=(480,220,202,72,12.5,58,2.7,[(.66,3,6.8,0),(.26,15,4.0,0),(.47,14,3.0,0),(.985,11,3.0,7)]))
def rings():
    rows=[]; info={}; y=0; WW=max(v[0] for v in RINGS.values())*len(PROG)
    for k,v in RINGS.items():
        im,tips=ring(*v); pad=np.zeros((v[1],WW,4),np.uint8); pad[:,:im.shape[1]]=im; rows.append(pad)
        info[k]=dict(y=y,frame=[v[0],v[1]],hole=[2*v[2]-30,2*v[3]-30],nib=tips); y+=v[1]
    save('tut_point_b_ring.png',np.vstack(rows)); return info
# ---------- STRZALKA (grot w lewo) ----------
def arrow():
    H,W=150,280; sh=spline([(262,36),(212,74),(146,92),(80,86),(24,72)]); m,_,_=stroke((H,W),sh,13,1,71,.45,.30,.05)
    for i,(p,w) in enumerate((([(19,73),(44,58),(76,34)],19),([(20,70),(42,90),(56,120)],9))): m=np.maximum(m,stroke((H,W),spline(p),w,1,80+i,.3,.55,.05)[0])
    blob(m,(262,36),6,3); blob(m,(150,122),2.6,5); blob(m,(24,71),4.4,6); save('tut_point_b_arrow.png',lay(m,seed=71)); return dict(frame=[W,H],tip=[17,70],tail=[264,34])
# ---------- KRATKA I PTASZEK ----------
def check():
    S=72; F=[]
    box=[(12,24),(13,40),(12,59)],[(9,58),(28,59),(49,57)],[(47,61),(48,42),(46,22)],[(50,25),(30,23),(9,25)]
    b=np.zeros((S*Z,S*Z),np.float32)
    for i,q in enumerate(box): b=np.maximum(b,stroke((S,S),spline(q),3.6,1,90+i,.3,.12,.08)[0])
    base=lay(b,rgb('#241d26'),False,3)
    tick=np.vstack([spline([(17,36),(23,43),(28,53)]),spline([(28,53),(40,30),(64,8)])[1:]])
    for i,q in enumerate((0,.14,.36,.68,1,1,1)):
        im=base.astype(np.float32)/255
        if q:
            m,p,_=stroke((S,S),tick,6.2,q,97,.45,.22,.25); blob(m,(28,53),2.4 if q>.3 else .1,4)
            if i>=5: blob(m,(62,24),1.6,8); blob(m,(38,62),(0,1.3,2.0)[i-4],9)
            t=lay(m,BLOOD,False,5).astype(np.float32)/255; a,ab=t[...,3:],im[...,3:]; o=a+ab*(1-a); im=np.dstack([(t[...,:3]*a+im[...,:3]*ab*(1-a))/np.maximum(o,1e-3),o])
        F.append((im*255+.5).astype(np.uint8))
    save('tut_point_b_check.png',np.hstack(F)); return dict(frame=[S,S],frames=7)
# ---------- PAPIER 9-PATCH: srodek 400x128 jest okresowy, wiec da sie go kafelkowac ----------
def note():
    PX,PY,L,T,RR,B=400,128,40,36,40,40; W,H=PX+L+RR,PY+T+B; r=np.random.default_rng(12)
    def per(s,sx=None):
        n=np.tile(r.standard_normal((PY,PX)).astype(np.float32),(3,3)); n=cv2.GaussianBlur(n,(0,0),sx or s,sigmaY=s)[PY:2*PY,PX:2*PX]; n=n/n.std()
        return n[np.ix_((np.arange(H)-T)%PY,(np.arange(W)-L)%PX)]
    def edge(n,p,o,amp):
        k=np.tile(r.standard_normal(p),3); f=sum(a*(lambda q:q/q.std())(cv2.GaussianBlur(k.astype(np.float32)[None],(0,0),s,sigmaY=.1)[0][p:2*p]) for a,s in amp); return f[(np.arange(n)-o)%p]
    Y,X=np.mgrid[0:H,0:W].astype(np.float32); top=8+edge(W,PX,L,((1.9,9),(.7,1.2))); bot=H-15+edge(W,PX,L,((2.6,12),(.8,1.2))); le=6+edge(H,PY,T,((.7,6),(.35,1))); ri=W-8+edge(H,PY,T,((.7,6),(.35,1)))
    # naddarty prawy dolny rog i postrzepiony lewy gorny (tylko w naroznikach)
    bot=bot-np.where(np.arange(W)>W-RR,(np.arange(W)-(W-RR))*.42+1.2*np.sin(np.arange(W)*.9),0); top=top+np.where(np.arange(W)<L,(L-np.arange(W))*.16,0)
    sd=np.minimum(np.minimum(Y-top[None],bot[None]-Y),np.minimum(X-le[:,None],ri[:,None]-X)); a=sm(-.7,.7,sd)
    c=np.full((H,W,3),1,np.float32)*rgb('#dccbc6')
    c*=(1+.050*per(16,30)+.022*per(5)+.018*per(.5)+.016*per(.4,5)+.012*per(5,.4))[...,None]
    st=per(11,20); c=c*(1-.22*sm(.9,2.4,st)[...,None]*(1-rgb('#a08482')))
    c*=(1-.30*np.exp(-np.maximum(sd,0)/11))[...,None]; c*=(1-.10*sm(H-70,H,Y))[...,None]
    fib=np.exp(-(np.maximum(sd,0)/2.0)**2)[...,None]*(.55+.45*(per(.7)>0))[...,None]; c=c*(1-fib*.75)+rgb('#efe5dd')*fib*.75     # jasne wlokno na rozdarciu
    c*=(1-.22*np.exp(-((sd-3.8)/1.3)**2))[...,None]
    for x0,w0,o in ((20,1.1,.75),(24.5,.7,.5)):
        q=np.exp(-((X-x0-.35*per(3)*.5)/w0)**2)*o*np.clip(.85+.2*per(1.5),0,1)*(sd>3); c=c*(1-q[...,None])+rgb('#8e2030')*q[...,None]
    for _ in range(22):
        x,y,q=r.integers(L,L+PX),r.integers(T,T+PY),r.uniform(.5,1.1); c*=(1-.45*np.exp(-((X-x)**2+(Y-y)**2)/q**2))[...,None]
    m=np.zeros((H*Z,W*Z),np.float32); blob(m,(W-20,20),4.2,33); q=cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA)[...,None]*.88; c=c*(1-q)+rgb('#1d1720')*q
    shd=np.roll(np.roll(blur(a,4),5,0),2,1)*.55*(1-a); al=a+shd; c=np.where(al[...,None]>1e-3,(c*a[...,None]+VOID*.4*shd[...,None])/np.maximum(al,1e-3)[...,None],0)
    save('tut_point_b_note.png',(np.clip(np.dstack([c,al]),0,1)*255+.5).astype(np.uint8)); return dict(size=[W,H],patch=dict(left=L,top=T,right=RR,bottom=B),content=dict(left=34,top=22,right=24,bottom=30))
if __name__=='__main__':
    json.dump(dict(ring=rings(),arrow=arrow(),check=check(),note=note()),open(OUT+'tusz.json','w'))
