"""pack.py <raw> – warstwy three.js -> nakładka 519×1080 w skórze panelu (recepta: scratchpad automat_lewa/ANALIZA.md).
Szum, plamy i obicia liczone raz; klatki różnią się tylko w obszarze pokrętła, wziernika, dźwigni i pary."""
import sys; import numpy as np
from PIL import Image
from scipy import ndimage as nd
SC='/tmp/claude-0/s/944135267093/scratchpad/automat_lewa/'; sys.path.insert(0,SC+'narzedzia')
from skora import RGB,LUM,CW,CH,W,H,up,shadow
RAW=sys.argv[1]; OUT='/home/user/borrowed-time/assets/sprites/v3/roj/reel_left_pipes_b'; WORK=SC+'reel_left_pipes_b/'
PAN=np.array(Image.open(SC+'panel_rama_bez_wajchy_i_symboli.png').convert('RGB')).astype(int)
box=lambda a:np.asarray(Image.fromarray(a.astype(np.float32)).resize((CW,CH),Image.BOX))
def load(n):
    i=np.array(Image.open(f'{RAW}/{n}_id.png').convert('RGBA')).astype(int); k=np.array(Image.open(f'{RAW}/{n}_nrm.png').convert('RGBA')).astype(float)
    return np.where(i[...,3]>127,np.round(i[...,0]/20).astype(int),0),i[...,1]/255*100-40,k[...,:3]/255*2-1
LT=np.array([-.56,.50,.66]); LT/=np.linalg.norm(LT)
OFF={1:0,2:1,3:6,6:-14,7:-5,8:0,9:17,11:10}
def tone(d,z,n):
    l=np.interp(n@LT,[-.55,.08,.45,.64,.72,.82,.98],[20,29,42,51,57,71,75])
    for k,o in OFF.items(): l[d==k]+=o
    # głębiej = ciemniej; styk części: cień 2–3 px po stronie niższej
    l+=np.clip((z+4)*.22,-5,2)
    hi=nd.maximum_filter(z,13); lo=(hi-z>3.5)&(d>0); l[lo]-=np.clip((hi-z)[lo]*1.3,6,17)
    shifted=np.roll(np.roll(nd.maximum_filter(z,9),14,0),10,1); s=(shifted-z>5)&(d>0); l[s]-=9
    l[d==10]=11; l[d==5]=16; l[d==4]=40; l[d==12]=13
    return np.clip(l,8,78)
B=load('base'); LAY={n:load(n) for n in[f'knob{i}' for i in range(6)]+[f'lever{i}' for i in range(3)]}
def comp(k,v):
    d,z,n=(a.copy() for a in B)
    for q in(f'knob{k}',f'lever{v}'):
        e,y,m=LAY[q]; t=(e>0)&(y>z-1e-6)|((e>0)&(d==0)); d[t]=e[t]; z[t]=y[t]; n[t]=m[t]
    z[d==0]=-40; return d,z,n
g=np.random.default_rng(11)
noise=lambda s,a:nd.gaussian_filter(g.normal(0,1,(H,W)),s)*a*(2*np.sqrt(np.pi)*s)
N1,N2,N3,SPOT=noise(2.2,3.4),noise(.8,2.4),noise(5,2.6),noise(1.5,1.)+noise(9,.9)   # obicia skupiskami, nie równo
yy,xx=np.mgrid[0:H,0:W]
def near(d,k): return up(box((d==k)*1.))>.5
CUT=[None]
def finish(k,v):
    d,z,n=comp(k,v); L=tone(d,z,n); A=box((d>0)*1.); c=box(np.where(d>0,L,0))/np.maximum(A,1e-3); A=A>.5
    m=up(A*1.)>.5; l=up(np.where(A,c,nd.grey_dilation(np.where(A,c,0),3)))
    stone=near(d,6); hole=near(d,10)
    fine=near(d,9)|near(d,11)|near(d,12)|near(d,3)|near(d,8); l=l+(N1+N2)*(1-.55*fine)+N3*(1+stone*.6)
    l-=np.clip((yy-615)/60,0,1)*7                      # dół spustu gaśnie
    i=np.abs(l[...,None]-LUM[:8]).argmin(-1)
    lit=m&(l>55)&~stone&~near(d,9)&~near(d,12)&~near(d,11)
    if CUT[0] is None: CUT[0]=np.quantile(SPOT[lit],1-.027*(m&~stone).sum()/lit.sum())
    i[lit&(SPOT>CUT[0])]=8
    dt=nd.distance_transform_edt(m); dy,dx=np.gradient(nd.gaussian_filter(m*1.,1.5)); dark=dx+dy<0
    i[m&(dt<=1)&~dark]=2; i[m&(dt<=2)&dark&~stone]=0; i[m&(dt<=1)&dark&stone]=1
    i[hole]=np.minimum(i[hole],1)
    o=np.zeros((H,W,4),np.uint8); o[m,:3]=RGB[i[m]]; o[m,3]=255
    r=near(d,4)&m
    if r.any():                                       # gałka jak w wajsze: bordo, kontur w cieniu, blik kilka px
        ry,rx=np.nonzero(r); cy,cx=ry.mean(),rx.mean(); e=np.hypot(xx-cx,yy-cy); q=(xx-cx)*.6+(yy-cy)*.7
        o[(e>6.2)&near(d,4),:]=0
        r=e<=6.2; o[r,3]=255; m=o[...,3]>0
        for t,h in((99,'2a1517'),(2.4,'3a1416'),(-.8,'6e1719')): o[r&(q+N2*.2<t),:3]=[int(h[j:j+2],16) for j in(0,2,4)]
        o[r&(np.hypot(xx-cx+2.2,yy-cy+2.4)<1.5),:3]=(0xac,0x17,0x17); o[r&(e>5.1),:3]=RGB[2]; o[r&(e>4.6)&(q>1),:3]=RGB[0]
    return o,m,d
GR=[np.array([int(h[j:j+2],16) for j in(0,2,4)]) for h in('4f7751','71b071')]
GX,GY=53.5,533.5
def glass(o,f,win=0):
    R=np.hypot(xx-GX,yy-GY); a=R<=8.2; ph=f*np.pi/3
    o[a,:3]=RGB[0]; lev=GY-0-win*2.4+np.round(1.1*np.sin((xx-GX)*.5+ph)); q=a&(yy>=lev)&(R<=7.4)
    o[q,:3]=GR[0]; o[q&(yy==lev),:3]=GR[1]; o[q&(yy>lev+3)&((xx-GX)*.5+(yy-GY)*.6>3.2),:3]=RGB[4]
    for x0,s in((-2,0),(2,3)):                        # bąble: 6 kl. pełny cykl
        t=((f+s)%6)/6; by=round(GY+6-6.5*t); bx=round(GX+x0)
        if (yy>=lev)[by,bx]: o[by:by+2,bx:bx+2][q[by:by+2,bx:bx+2]]=np.r_[GR[1],255]
    o[a&(np.abs(xx-GX+3.5)<.8)&(yy>GY-5)&(yy<GY-1),:3]=RGB[7]
def steam(o,f,amp):
    """jedno sapnięcie z króćca: kl. 0 pusta, kl. 1–5 dwa kłęby w górę; gasną ubytkiem pikseli, nie alfą"""
    for lag in(0,1.6):
        t=(f-lag)/6
        if t<=0: continue
        cx=18.5-4*t+1.6*np.sin(t*6+lag); cy=534-amp*t; r=2.4+4.2*np.sin(np.pi*min(1,t+.1))
        e=np.minimum(np.hypot(xx-cx,yy-cy),np.hypot(xx-cx+r*.7,yy-cy+r*.55)+r*.35); q=(e+N1*.12<r*(1-.25*t))&(o[...,3]==0)
        o[q,:3]=RGB[6 if t<.6 else 5]; o[q&((xx-cx)+(yy-cy)<-r*.35),:3]=RGB[7 if t<.5 else 6]; o[q&((xx-cx)+(yy-cy)>r*.7),:3]=RGB[4]; o[q,3]=255
def seat(m,d):
    """osadzenie: cień na murze tonami, ciemna wnęka wokół kamieni, zacieki pod kołnierzami"""
    s,sc=shadow(PAN,m,4,5); s&=~((xx>=108)&(xx<412)&(yy>=240)&(yy<576)); idx=lambda a:np.abs((a@np.array([.2126,.7152,.0722]))[...,None]-LUM[:8]).argmin(-1); p=idx(PAN)
    o=np.zeros((H,W,4),np.uint8); o[s,:3]=sc[s]; o[s,3]=255
    for x,y0,n,w in((33,607,14,2),(46,607,8,1),(98,607,20,2),(106,607,9,1),(126,682,5,1),(144,682,6,2),(17,558,17,2),(21,558,9,1),(30,560,12,1)):
        for y in range(y0,y0+n):
            for q in range(x,x+(w if y<y0+n*.6 else 1)):
                if not m[y,q]: o[y,q]=[*RGB[max(0,(np.abs(o[y,q,:3]@np.array([.2126,.7152,.0722])-LUM[:8]).argmin() if o[y,q,3] else p[y,q])-1)],255]
    # jasna warga niszy w gzymsie
    for x in(259,358):
        b=(yy>=601)&(yy<=602)&(np.abs(xx-x)<22); o[b]=[*RGB[5],255]; o[b&(N3>.5)]=[*RGB[6],255]
    return o
SEAT={}                                               # cień liczony osobno dla położenia dźwigni
def frame(k,v,f,win=0,amp=0):
    o,m,d=finish(k,v)
    if v not in SEAT: SEAT[v]=(seat(m,d),m,d)
    glass(o,f,win); u=SEAT[v][0].copy(); q=o[...,3]>0; u[q]=o[q]
    if amp: steam(u,f,amp)
    return u,o
base,_=frame(0,0,0)
KN=np.hypot(xx-83,yy-534)<15; GL=np.hypot(xx-GX,yy-GY)<9; LV=(xx>92)&(xx<152)&(yy>584)&(yy<642); ST=(xx<32)&(yy>470)&(yy<540)
def lock(a,z): r=base.copy(); r[z]=a[z]; return r
spin=[lock(frame(i,0,i,0,20)[0],KN|GL|ST) for i in range(6)]
wv=[0,1,2,2,1,0]; win=[lock(frame(i,wv[i],i,[0,.6,1,1,.6,0][i],[0,30,34,34,30,0][i])[0],KN|GL|ST|LV) for i in range(6)]
save=lambda a,p:Image.fromarray(a).save(p,optimize=True)
# do gry – sama komórka 384×230 od (6, 460) panelu (`at` w data/assets.json); pełne 519×1080 zostają w WORK
cell=lambda a:a[460:690,6:390]
for s,fr in(('',[base]),('_spin',spin),('_win',win)): save(np.hstack(fr),WORK+'pelne'+s+'.png'); save(np.hstack([cell(a) for a in fr]),OUT+s+'.png')
_,M0,D0=SEAT[0]; metal=M0; stone=near(D0,6)|near(D0,10); mt=base.copy(); mt[stone|~M0]=0; save(mt,WORK+'metal.png')
