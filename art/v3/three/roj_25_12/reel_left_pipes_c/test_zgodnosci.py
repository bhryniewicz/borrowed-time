"""python3 test_zgodnosci.py <nakladka 519x1080 RGBA, klatka 0> – czy metal pasuje do metalu panelu. Kod wyjscia 0 = OK."""
import sys; import numpy as np
from PIL import Image
from scipy import ndimage as nd
import os; P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'panel_bazowy.png')
RAMP=['0d0c0f','141317','1b1a1d','201f24','24232a','2c2b37','353441','4b4a5a','8a6a6c']
hx=lambda h:[int(h[i:i+2],16) for i in(0,2,4)]
W=np.array([.2126,.7152,.0722])
def bieg(l,m,ax):
    a=np.take(l,range(1,l.shape[ax]),ax);b=np.take(l,range(l.shape[ax]-1),ax)
    k=np.take(m,range(1,l.shape[ax]),ax)&np.take(m,range(l.shape[ax]-1),ax); return k.sum()/max(1,((a!=b)&k).sum())
def miary(rgb,m):
    c=rgb.astype(int); red=(c[...,0]-c[...,1]>40)&m; gr=(c[...,1]-c[...,0]>14)&m; me=m&~nd.binary_dilation(red|gr,iterations=2)
    v=c[me]; l=v@W; inr=np.isin(v@[65536,256,1],[int(h,16) for h in RAMP]); q=c@W
    inside=nd.binary_erosion(me,iterations=3); s=[q[i:q.shape[0]-3+i,j:q.shape[1]-3+j] for i in range(4) for j in range(4)]
    b2=0
    for oy in(0,1):
        for ox in(0,1):
            t=q[oy:,ox:];h,w=t.shape[0]//2*2,t.shape[1]//2*2; u=t[:h,:w].reshape(h//2,2,w//2,2); k=me[oy:,ox:][:h,:w].reshape(h//2,2,w//2,2).all((1,3))
            if k.any(): b2=max(b2,((u==u[:,:1,:,:1]).all((1,3))&k).sum()/k.sum())
    return dict(poza_rampa=1-inr.mean(),L_sr=l.mean(),ponad113=(l>114).mean(),L_wnetrza=q[inside].mean() if inside.any() else 0,
      jasne75=(l>70).mean(),blik113=(l>100).mean(),void_deep=(l<13).mean(),bloki2x2=b2,bieg_y=bieg(q,inside,0),bieg_x=bieg(q,inside,1),
      czerwien=red.sum()/m.sum(),zielen=gr.sum()/m.sum())
# widelki skalibrowane tak, zeby przeszla obudowa wajchy i drazek z panelu
GR=dict(poza_rampa=(0,.02),L_sr=(34,54),ponad113=(0,.003),jasne75=(.02,.28),blik113=(0,.05),void_deep=(.01,.15),bloki2x2=(.25,.65),bieg_y=(0,8),bieg_x=(0,8),czerwien=(0,.04),zielen=(0,.03))
def raport(n,rgb,m):
    r=miary(rgb,m); ok=True; print('==',n)
    for k,v in r.items():
        g=GR.get(k); z='' if not g else ('ok' if g[0]<=v<=g[1] else 'ZLE'); ok&=z!='ZLE'; print(f'  {k:11s}{v:8.3f}  {g or ""} {z}')
    print('  WYNIK','ZGODNE' if ok else 'NIEZGODNE'); return ok
if __name__=='__main__':
    a=np.array(Image.open(sys.argv[1]).convert('RGBA'))[:, :519]
    sys.exit(0 if raport(sys.argv[1],a[...,:3],a[...,3]==255) else 1)
