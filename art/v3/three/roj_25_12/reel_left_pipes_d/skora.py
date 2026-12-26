"""skora.py – wykonczenie nakladki tak, jak powstala rama panelu (gen_side_panel_v6.py):
komorki ~2,4 px -> LANCZOS do 519x1080 -> najblizszy token z rampy ramy -> plamy/obicia w siatce 1 px.
finish(L, A): L (450,216) float – jasnosc komorek 0..120 (ta sama skala co luma tokenow), A (450,216) bool – maska bryly.
Zwraca RGBA 519x1080 (alfa 0/255). Kontur, swiatlo na krawedzi i faktura sa w srodku."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
RAMP=['0d0c0f','141317','1b1a1d','201f24','24232a','2c2b37','353441','4b4a5a','8a6a6c']   # NIC jasniejszego
RGB=np.array([[int(h[i:i+2],16) for i in(0,2,4)] for h in RAMP]); LUM=RGB@np.array([.2126,.7152,.0722])
CW,CH,W,H=216,450,519,1080
def up(a,f=Image.LANCZOS): return np.asarray(Image.fromarray(a.astype(np.float32)).resize((CW*10,CH*10),0).resize((W,H),f))
def finish(L,A,seed=3,worn=.03,thin=False):  # thin: kontur 1 px (prety, ramiona), inaczej 2 px w cieniu; drugi px #141317, bo za rura jest ciemny kanal
    g=np.random.default_rng(seed)
    noise=lambda s,a:nd.gaussian_filter(g.normal(0,1,(H,W)),s)*a/ (1/(2*np.sqrt(np.pi)*s))
    m=up(A*1.)>.5
    l=up(np.where(A,L,nd.grey_dilation(np.where(A,L,0),3)))
    l=l+noise(2.2,4.0)+noise(.8,1.6)                      # plamy 5-9 px + ziarno 1-2 px
    i=np.abs(l[...,None]-LUM[:8]).argmin(-1)
    lit=m&(l>52); spot=noise(1.6,1.); cut=np.quantile(spot[lit],max(0,1-worn*m.sum()/max(1,lit.sum()))) if lit.any() else 9
    i[lit&(spot>cut)]=8                                  # obicia flesh-dark: plamki, tylko w swietle
    d=nd.distance_transform_edt(m); dy,dx=np.gradient(nd.gaussian_filter(m*1.,1.5)); shade=(-dy-dx)*-1  # <0 = strona cienia
    dark=dx+dy<0
    i[m&(d<=1)&~dark]=2; i[m&(d<=2)&dark&(not thin)]=1; i[m&(d<=1)&dark]=0              # kontur: 1 px void od swiatla, 2 px void-deep w cieniu
    out=np.zeros((H,W,4),np.uint8); out[m,:3]=RGB[i[m]]; out[m,3]=255
    return out
def shadow(pan,m,dx=5,dy=5,steps=2):
    """Cien na murze: sciemnienie o `steps` tony rampy (nie czarna alfa) z postrzepionym brzegiem. Zwraca maske+RGB."""
    s=np.zeros_like(m)
    for k in range(1,dx+1): s|=np.roll(np.roll(m,k,1),k*dy//dx,0)
    s&=~m; i=np.abs((pan@np.array([.2126,.7152,.0722]))[...,None]-LUM[:8]).argmin(-1)
    far=nd.distance_transform_edt(~m)
    return s,RGB[np.clip(i-np.where(far<3.5,steps+1,steps-1),0,7)]
