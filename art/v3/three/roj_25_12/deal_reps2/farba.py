"""Silnik malarski: pola wysokosci -> podmalowka -> pociagniecia pedzla -> tusz. Uklad 520x640 (kopia tut_hr2/farba.py), plotno x2."""
import numpy as np, cv2
W,H,K=520,640,2
Y,X=np.mgrid[0:H,0:W].astype(np.float32)
def rgb(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],np.float32)/255
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def blur(a,s): a=np.asarray(a,np.float32); return cv2.GaussianBlur(a,(0,0),s) if s>0 else a
def spline(p,n=24,closed=False):
    p=np.array(p,float); 
    q=np.vstack([p[-1],p,p[0],p[1]]) if closed else np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]])
    out=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3]
        for t in np.linspace(0,1,n,endpoint=False):
            out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    if not closed: out.append(q[-2])
    return np.array(out)
def poly(p,smooth=True,k=1):
    pts=spline(p,closed=True) if smooth else np.array(p,float)
    m=np.zeros((H*k,W*k),np.uint8)
    cv2.fillPoly(m,[np.round(pts*k*16).astype(np.int32)],255,cv2.LINE_AA,4)
    return m.astype(np.float32)/255
def noise(seed,s,shape=(H,W)):
    r=np.random.default_rng(seed); a=blur(r.standard_normal(shape).astype(np.float32),s)
    return a/(a.std()+1e-6)
def near(pts):
    """odleglosc do krzywej, parametr 0..1 i strona (znak)"""
    pts=np.array(pts,np.float32); best=np.full((H,W),1e9,np.float32); par=np.zeros((H,W),np.float32); side=np.zeros((H,W),np.float32)
    n=len(pts)-1
    for i in range(n):
        a,b=pts[i],pts[i+1]; d=b-a; L=d@d+1e-6
        t=np.clip(((X-a[0])*d[0]+(Y-a[1])*d[1])/L,0,1)
        dx,dy=X-a[0]-t*d[0],Y-a[1]-t*d[1]; q=dx*dx+dy*dy; m=q<best
        best=np.where(m,q,best); par=np.where(m,(i+t)/n,par); side=np.where(m,np.sign(d[0]*dy-d[1]*dx),side)
    return np.sqrt(best),par,side
def fold(h,p,amp,w,sharp=.35):
    """falda: lagodny garb po jednej stronie, ostre zalamanie po drugiej"""
    d,t,s=near(spline(p,8)); tap=np.sin(np.pi*np.clip(t,.03,.97))**.7
    ww=np.where(s>0,w,w*sharp)
    return h+amp*tap*np.exp(-(d/ww)**2)
def capsule(a,b,ra,rb,za=0,zb=0):
    a=np.array(a,float);b=np.array(b,float);d=b-a
    t=np.clip(((X-a[0])*d[0]+(Y-a[1])*d[1])/(d@d+1e-6),0,1); r=ra+(rb-ra)*t
    q=r*r-(X-a[0]-t*d[0])**2-(Y-a[1]-t*d[1])**2
    return np.where(q>0,np.sqrt(np.maximum(q,0))+za+(zb-za)*t,-99).astype(np.float32)
def normals(h,g=1.):
    h=h.astype(np.float32)
    gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8*g; gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8*g
    n=1/np.sqrt(gx*gx+gy*gy+1); return -gx*n,-gy*n,n
def lam(n,l,wrap=0.):
    l=np.array(l,float); l/=np.linalg.norm(l); d=n[0]*l[0]+n[1]*l[1]+n[2]*l[2]
    return np.clip((d+wrap)/(1+wrap),0,1)
def ramp(v,stops):
    v=np.clip(v,0,1); xs=[s[0] for s in stops]; cs=np.array([rgb(s[1]) for s in stops])
    return np.stack([np.interp(v,xs,cs[:,c]) for c in range(3)],-1).astype(np.float32)
def up(a): return cv2.resize(np.asarray(a,np.float32),(W*K,H*K),interpolation=cv2.INTER_CUBIC)

def brushes(seed=5,n=10):
    r=np.random.default_rng(seed); out=[]
    for _ in range(n):
        L,B=96,32
        br=np.clip(.62+.38*blur(r.standard_normal((B,1)).astype(np.float32),.9)*2.2,0,1)   # wlosie
        a=np.repeat(br,L,1); u=np.linspace(0,1,L)[None]; v=np.linspace(-1,1,B)[:,None]
        end=.80+.20*r.random((B,1)); st=.10*r.random((B,1))
        a=a*sm(0,.05,u-st)*(1-sm(-.06,.04,u-end))*(1-sm(.72,1,np.abs(v)+.12*blur(r.standard_normal((B,L)).astype(np.float32),3)*4))
        a*=1-.35*u
        out.append(a.astype(np.float32))
    return out
BR=brushes()
def paint(col,alpha,passes,seed=1,flow=None,jit=.05,edge=0.5,under=.75):
    """col HxWx3 (640), alpha HxW -> premultiplied RGBA na plotnie x2, z prawdziwych pociagniec"""
    r=np.random.default_rng(seed); C=up(col); A=np.clip(up(alpha),0,1); hh,ww=H*K,W*K
    lum=blur(C.mean(-1)*A+.30*A,2.6)
    gx=cv2.Sobel(lum,cv2.CV_32F,1,0);gy=cv2.Sobel(lum,cv2.CV_32F,0,1)
    aa,bb,cc=blur(gx*gx,9),blur(gy*gy,9),blur(gx*gy,9)
    th=.5*np.arctan2(2*cc,aa-bb)+np.pi/2                       # wzdluz formy
    if flow is not None:
        f=up(flow[0].astype(np.float32)); w=up(flow[1].astype(np.float32))
        vx=(1-w)*np.cos(2*th)+w*np.cos(2*f); vy=(1-w)*np.sin(2*th)+w*np.sin(2*f); th=.5*np.arctan2(vy,vx)
    wob=noise(seed+7,3,(hh,ww))*1.3; 
    a0=np.clip(A*(under),0,1)*(cv2.erode(A,np.ones((3,3)))>.5)
    out=np.dstack([C*a0[...,None],a0]).astype(np.float32)
    det=blur(np.sqrt(gx*gx+gy*gy),4); det/=np.percentile(det[A>.4],96)+1e-6 if (A>.4).any() else 1
    for Lp,Wp,step,op,dmin in passes:
        ys,xs=np.mgrid[0:hh:step,0:ww:step]; ys=ys.ravel()+r.integers(0,step+1,ys.size); xs=xs.ravel()+r.integers(0,step+1,xs.size)
        ok=(ys<hh)&(xs<ww); ys,xs=ys[ok],xs[ok]; ok=(A[ys,xs]>edge)&(det[ys,xs]>=dmin*r.random(ys.size)); ys,xs=ys[ok],xs[ok]
        for i in r.permutation(len(ys)):
            y,x=ys[i],xs[i]; l=Lp*(.65+.7*r.random()); w=Wp*(.7+.6*r.random()); t=th[y,x]+r.normal(0,.13)
            if r.random()<.5: t+=np.pi
            c=C[y,x]*(1+r.normal(0,jit))+r.normal(0,jit*.07,3)
            R=int(max(l,w)*.62)+3; x0,x1,y0,y1=max(0,x-R),min(ww,x+R),max(0,y-R),min(hh,y+R)
            b=BR[r.integers(len(BR))]; ca,sa=np.cos(t),np.sin(t)
            # patch(px,py) -> pedzel(u,v)
            M=np.array([[ca*96/l,sa*96/l,48-(ca*(x-x0)+sa*(y-y0))*96/l],[-sa*32/w,ca*32/w,16-(-sa*(x-x0)+ca*(y-y0))*32/w]],np.float32)
            s=cv2.warpAffine(b,M,(x1-x0,y1-y0),flags=cv2.INTER_LINEAR|cv2.WARP_INVERSE_MAP)*op
            s=s[...,None]; p=out[y0:y1,x0:x1]; p*=1-s; p[...,:3]+=s*c; p[...,3:]+=s
    lim=blur(cv2.dilate((A>.5).astype(np.float32),np.ones((5,5))),1.1)*1.0   # wlosie nie wychodzi poza sylwetke
    return out*np.clip(lim,0,1)[...,None]
def ink(layer,pts,w,col='#0c0b0f',op=.95,seed=0,taper=True,k=K):
    """kreska tuszem o zmiennej grubosci, lekko drzaca i sucha na koncach (premultiplied)"""
    r=np.random.default_rng(abs(int(seed))); p=spline(pts,20)*k; n=len(p); t=np.linspace(0,1,n)
    ww=w*k*(np.sin(np.pi*np.clip(t,.02,.98))**.6 if taper else 1)*(1+.28*np.interp(t,np.linspace(0,1,9),r.normal(0,1,9)))
    j=np.stack([np.interp(t,np.linspace(0,1,12),r.normal(0,.5,12)) for _ in range(2)],1)*k*.6; p=p+j
    m=np.zeros(layer.shape[:2],np.uint8)
    for i in range(n-1): cv2.line(m,tuple(np.round(p[i]*8).astype(int)),tuple(np.round(p[i+1]*8).astype(int)),255,max(1,int(round(ww[i]))),cv2.LINE_AA,3)
    a=(blur(m.astype(np.float32)/255,.6)*op)[...,None]; layer*=1-a; layer[...,:3]+=a*rgb(col); layer[...,3:]+=a
def over(dst,src):
    a=src[...,3:]; dst[...,:3]=dst[...,:3]*(1-a)+src[...,:3]; 
    if dst.shape[2]==4: dst[...,3:]=dst[...,3:]*(1-a)+a
    return dst
def move(layer,ang=0,c=(320,300),dx=0,dy=0,sx=1,sy=1):
    if not(ang or dx or dy) and sx==sy==1: return layer
    M=cv2.getRotationMatrix2D((c[0]*K,c[1]*K),ang,1); S=np.array([[sx,0,c[0]*K*(1-sx)],[0,sy,c[1]*K*(1-sy)],[0,0,1]])
    M=(np.vstack([M,[0,0,1]])@S)[:2]; M[0,2]+=dx*K; M[1,2]+=dy*K
    return cv2.warpAffine(layer,M,(layer.shape[1],layer.shape[0]),flags=cv2.INTER_LINEAR)
