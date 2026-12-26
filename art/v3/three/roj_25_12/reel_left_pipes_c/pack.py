"""python3 pack.py <kat. z surowymi przebiegami> – skóra panelu (recepta ANALIZA.md §3): komórki 2,4 px, rampa ramy, cień tonami muru.
Metal ma alfę 255, cień i zacieki 254 (żeby test zgodności mierzył sam metal)."""
import sys; import numpy as np
from PIL import Image
from scipy import ndimage as nd
RAW=sys.argv[1].rstrip('/')+'/'; import os; S=os.path.dirname(os.path.abspath(__file__))+'/'
sys.path.insert(0,S); from skora import RGB,LUM,CW,CH,W,H,up,shadow
OUT='/home/user/borrowed-time/assets/sprites/v3/roj/reel_left_pipes_c'
pan=np.array(Image.open(S+'panel_bazowy.png').convert('RGB')).astype(int)
LI=np.array([-.56,.50,.66])
hx=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],np.uint8)
YY,XX=np.mgrid[0:H,0:W]

# obicia: jedna smuga na bębnie i kołnierzu (jak u wajchy), reszta rzadko, manometr czysty
BIAS=np.zeros((H,W)); BIAS[486:600,42:98]=-1.1; BIAS[513:520,66:97]=1.; BIAS[494:500,73:80]=1.; BIAS[440:485,60:100]=-9
def shade(k):
    """hires -> (L, A) w komórkach + mapa części w px panelu"""
    f=lambda p:np.asarray(Image.open(f'{RAW}{k}_{p}.png').convert('RGBA')).astype(np.float32)
    q=f('id'); idd=np.rint(q[...,0]/20).astype(int); a=q[...,3]>127; n=f('nrm')[...,:3]/127.5-1; z=np.where(a,f('z')[...,0]/255*160,0)
    d=n@LI
    L=np.interp(d,[-.6,-.3,0,.35,.56,.66,.78,.87,1],[20,26,33,40,46,53,62,73,76])
    L[idd==6]=9; L[idd==2]+=8
    # cień części wyższej na niższą (z góry-lewej) i ciemna fuga przy styku
    for s,w in((6,13),(12,8),(18,5)): L-=w*np.clip((np.roll(np.roll(z,s,0),s,1)-z-2)/5,0,1)*a
    for ax in(0,1): L-=9*np.clip((np.roll(z,-6,ax)-z-3)/5,0,1)*a
    y=(np.arange(L.shape[0])/4)[:,None]; x=(np.arange(L.shape[1])/4)[None]
    if k=='base':                                        # obudowa gaśnie ku dołowi jak u wajchy
        L-=np.where((x>42)&(x<97.5)&(y>492),np.clip((y-532)/60,0,1)*9,0); L-=np.where(x<34,np.clip((y-430)/110,0,1)*5,0)
    if k=='base': L=np.where((x>42)&(x<97.5)&(y>495)&(idd!=6),np.maximum(L,25),L); L+=np.where((np.hypot(x-80,y-465)<18)&(idd==1),7,0)
    if k=='base': L-=np.where((z>58)&(z<66)&(y<406)&(x<44)&(idd==1),12,0)      # rozeta ciemna jak mur
    if k[:5]=='knurl': L+=7
    bx=lambda v:np.asarray(Image.fromarray(v.astype(np.float32)).resize((CW,CH),Image.BOX))
    c=bx(a*1.); return bx(L*a)/np.maximum(c,1e-3),c>.5,idd[2::4,2::4]

def finish(L,A,seed,worn=.03,keep=None):
    """skora.finish + zapamiętany próg obić (keep), żeby klatki różniły się tylko tym, co się rusza"""
    g=np.random.default_rng(seed); noise=lambda s,a:nd.gaussian_filter(g.normal(0,1,(H,W)),s)*a/(1/(2*np.sqrt(np.pi)*s))
    m=up(A*1.)>.5; l=up(np.where(A,L,nd.grey_dilation(np.where(A,L,0),3)))+noise(2.2,4.)+noise(.8,2.5)
    i=np.abs(l[...,None]-LUM[:8]).argmin(-1); lit=m&(l>52); spot=noise(1.6,1.)+BIAS
    if keep is None: keep=np.quantile(spot[lit],1-min(1,worn*m.sum()/max(1,lit.sum())))
    i[lit&(spot>keep)]=8
    d=nd.distance_transform_edt(m); dy,dx=np.gradient(nd.gaussian_filter(m*1.,1.5)); dark=dx+dy<0
    i[m&(d<=1)&~dark]=2; i[m&(d<=2)&dark]=1; i[m&(d<=1)&dark]=0
    o=np.zeros((H,W,4),np.uint8); o[m,:3]=RGB[i[m]]; o[m,3]=255; return o,i,l,keep

lay={k:shade(k) for k in ['base','cap']+[f'{p}{i}' for p in('knurl','arm') for i in range(6)]}
bL,bA,bid=lay['base']; _,BI,_,KEEP=finish(bL,bA,3)
RED=[hx(c) for c in('2a1517','3a1416','6e1719','ac1717')]
def over(o,p): m=p[...,3]>0; o[m]=p[m]
def paint(o,m,c): o[m&(o[...,3]>0),:3]=hx(c)
def line(x0,y0,x1,y1,w):
    t=np.clip(((XX-x0)*(x1-x0)+(YY-y0)*(y1-y0))/((x1-x0)**2+(y1-y0)**2),0,1); return np.hypot(XX-x0-t*(x1-x0),YY-y0-t*(y1-y0))<=w
DEG=[4,7,11,14,11,7]                                      # jak w scene.js
GL=np.random.default_rng(9).random((H,W))
GLS=nd.gaussian_filter(GL-.5,1.1)*3+.5
STEAM=np.random.default_rng(5)
puffs=[(STEAM.uniform(-3,3),STEAM.uniform(0,1),STEAM.uniform(2.1,3.3)) for _ in range(9)]

def frame(i,ang=-50,level=446,bub=(),steam=0.,glow=False,band=None):
    L=bL.copy()
    if band is not None:                                 # impuls ciśnienia: pas jaśniejszego metalu w rurze
        cx=(np.arange(CW)+.5)*W/CW; cy=(np.arange(CH)+.5)*2.4; L+=(np.exp(-((cx-band)/22)**2)[None]*22)*((cy>580)&(cy<602))[:,None]
    o,ix,l,_=finish(L,bA,3,keep=KEEP); o[(ix==8)&(BI!=8)&(o[...,3]>0),:3]=hx('4b4a5a')
    # tarcza manometru
    dial=bid==3; o[dial,:3]=hx('141317'); r=np.hypot(XX-80,YY-465)
    for t in range(-120,121,40):
        a=np.radians(t); paint(o,dial&line(80+9*np.sin(a),465-9*np.cos(a),80+10.5*np.sin(a),465-10.5*np.cos(a),.8),'4b4a5a')
    a=np.radians(ang); paint(o,dial&line(80,465,80+8*np.sin(a),465-8*np.cos(a),.95),'8a6a6c'); paint(o,r<=2.1,'353441')
    # wziernik
    gl=bid==5; o[gl,:3]=hx('0d0c0f'); liq=gl&(YY>=level); o[liq,:3]=hx('4f7751'); dk=liq&((XX>PXR)|(XX<18)|(YY>465)|(GL<.22)); o[dk,:3]=hx('36503c')
    paint(o,gl&(YY>=level)&(YY<level+2),'71b071')
    for bx,by in bub: paint(o,liq&(abs(XX-bx)<=1)&(abs(YY-by)<=1),'71b071')
    if glow: paint(o,liq&(XX>17)&(XX<21)&(GL<.6),'71b071')
    for x in(13,31): paint(o,(abs(XX-x+.5)<1)&(YY>434)&(YY<464),'353441'); paint(o,(XX==x-1)&(YY>434)&(YY<464)&(GL>.45),'4b4a5a')
    paint(o,gl&(XX==18)&(GL>.3),'353441')
    # części ruchome
    j=i%6
    over(o,finish(lay[f'knurl{j}'][0],lay[f'knurl{j}'][1],4,keep=9)[0])
    aL,aA,aid=lay[f'arm{j}']; p,_,al,_=finish(aL,aA,5,keep=KEEP*.9); p[nd.binary_dilation(aid==4,iterations=2)]=0; over(o,p)
    t=np.radians(DEG[j]); gx,gy=53-55*np.sin(t),526-55*np.cos(t); u,v=(XX-gx)/7,(YY-gy)/7; q=u*u+v*v     # gałka: tony gałki wajchy
    sh=(-.56*u-.5*v+.66*np.sqrt(np.clip(1-q,0,1)))+(GL-.5)*.22; o[q<=1.33]=[*hx('0d0c0f'),255]
    o[q<=1,:3]=np.array(RED)[np.digitize(sh[q<=1],[.28,.72,1.02])]; o[(abs(XX-gx+2.5)<1)&(abs(YY-gy+2.5)<1),:3]=hx('8a6a6c')
    over(o,finish(lay['cap'][0],lay['cap'][1],6,keep=KEEP)[0])
    o[~FREE]=0; m=o[...,3]==255
    # cień i zacieki tonami muru
    s,c=shadow(pan,m,5,5); s&=FREE; o[s,:3]=c[s]; o[s,3]=254
    st=STAIN&~m&~s&FREE; idx=np.abs((pan@np.array([.2126,.7152,.0722]))[...,None]-LUM[:8]).argmin(-1); o[st,:3]=RGB[np.clip(idx-1,0,7)][st]; o[st,3]=254
    if steam>0:
        den=np.zeros((H,W))
        for dx,ph,rr in puffs:
            t=(ph+i/6)%1; k=min(1,steam)*np.sin(np.pi*min(1,t*1.15+.05)) if t<.83 else 0
            if k>.05: den+=k*np.exp(-(((XX-42-dx*t*1.6-3*t)/rr/(.7+t))**2+((YY-400+24*t*max(1,steam))/rr/(.7+t))**2))
        den*=.5+1.*GLS; f=(o[...,3]<255)&(YY<403)&(XX>30)&(XX<60)
        o[f&(den>.42),:3]=hx('353441'); o[f&(den>.42),3]=254; h=f&(den>.85); o[h,:3]=hx('4b4a5a')
    return o
PXR=25
ZONES=[(130,0,390,196),(108,240,412,576),(156,610,362,674),(106,690,416,826),(104,802,418,1002),(442,376,519,579),(418,492,519,602),(464,10,510,58)]
FREE=np.ones((H,W),bool)
for a,b,c,d in ZONES: FREE[b:d+1,a:c+1]=0
STAIN=np.zeros((H,W),bool)
for x,y,n,w in((13,404,16,2),(27,406,11,1),(33,520,15,1),(48,580,18,2),(58,580,11,1),(80,597,12,2),(91,597,8,1),(209,599,6,2),(308,599,5,2),(103,601,11,1),(412,601,9,1)): STAIN[y:y+n,x:x+w]=1
STAIN&=np.random.default_rng(2).random((H,W))>.15

f0=frame(0); Image.fromarray(f0).save(OUT+'.png')
sheet=lambda fs,n:Image.fromarray(np.concatenate(fs,1)).save(OUT+n)
spin=[f0]+[frame(i,ang=a,level=v,bub=b,steam=s) for i,a,v,b,s in((1,-38,445,[(21,462)],.8),(2,-22,444,[(21,457),(25,464)],1),(3,-12,443,[(20,452),(25,459)],1),(4,-24,444,[(25,454)],1),(5,-40,445,[(24,449)],.7))]
sheet(spin,'_spin.png')
win=[frame(i,ang=a,level=v,steam=s,glow=g,band=b,bub=u) for i,a,v,s,g,b,u in((0,-10,443,.8,0,110,[(21,460)]),(1,40,439,1.2,1,190,[(24,455),(20,463)]),(2,85,436,1.5,1,270,[(21,450)]),(3,70,437,1.4,1,350,[(24,458)]),(4,25,440,1,0,420,[(20,452)]),(5,-25,444,.7,0,None,[]))]
sheet(win,'_win.png')
