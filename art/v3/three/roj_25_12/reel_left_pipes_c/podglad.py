"""Podgląd i pomiary: panel | panel z nakładką | zbliżenia ×3 | próbki kolorów; GIF."""
import sys,collections; import numpy as np
from PIL import Image,ImageDraw
import os; S=os.path.dirname(os.path.abspath(__file__))+'/'; O=sys.argv[1].rstrip('/')+'/'; R='/home/user/borrowed-time/assets/sprites/v3/roj/reel_left_pipes_c'
sys.path.insert(0,S); import test_zgodnosci as t
pan=Image.open(S+'panel_bazowy.png').convert('RGB'); P=np.array(pan)
def put(o): b=P.copy(); m=o[...,3]>0; b[m]=o[m][:,:3]; return Image.fromarray(b)
cut=lambda n:[a for a in np.split(np.array(Image.open(R+n)),6,1)]
o=np.array(Image.open(R+'.png')); m=o[...,3]>0; me=o[...,3]==255; new=put(o)
q=Image.new('RGB',(519*2+20+640+20,1500),(27,26,29)); q.paste(pan,(0,0)); q.paste(new,(529,0)); d=ImageDraw.Draw(q); y=0
for b in((0,370,125,610),(90,565,300,612),(390,480,519,612)):
    a=new.crop(b).resize(((b[2]-b[0])*3,(b[3]-b[1])*3),0); q.paste(a,(1068,y)); y+=a.height+10
def bar(arr,x,y,lab):
    c=collections.Counter(map(tuple,arr)); n=sum(c.values()); d.text((x,y),lab,fill='white')
    for k,(col,v) in enumerate(c.most_common(12)): d.rectangle([x+k*60,y+16,x+k*60+54,y+50],fill=tuple(int(z) for z in col)); d.text((x+k*60,y+54),f'{100*v/n:.0f}%',fill='white')
bar(o[me][:,:3],20,1110,'nakladka: metal'); bar(P[492:578,420:480].reshape(-1,3),20,1200,'panel: obudowa wajchy'); bar(P[430:505,460:485].reshape(-1,3),20,1290,'panel: drazek z tlem')
q.save(O+'podglad.png')
def cmpx(b): return new.crop(b).resize(((b[2]-b[0])*4,(b[3]-b[1])*4),0)
c=Image.new('RGB',(1000,1000)); c.paste(cmpx((0,370,120,615)),(0,0)); c.paste(cmpx((399,370,519,615)),(500,0)); c.save(O+'lustro_x4.png')
fr=[]
for n,rep in(('_spin.png',4),('_win.png',1)): fr+=[put(a).crop((0,360,519,620)).resize((1038,520),0) for a in cut(n)]*rep
fr[0].save(O+'podglad.gif',save_all=True,append_images=fr[1:],duration=110,loop=0)
def tasma(n):
    a=Image.new('RGB',(6*250+0,480))
    for i,f in enumerate(cut(n)): a.paste(put(f).crop((0,365,125,605)).resize((250,480),0),(i*250,0))
    return a
a=Image.new('RGB',(1500,970)); a.paste(tasma('_spin.png'),(0,0)); a.paste(tasma('_win.png'),(0,490)); a.save(O+'tasmy.png')
t.raport('NAKLADKA',o[...,:3],me)
Z=[(130,0,390,196),(108,240,412,576),(156,610,362,674),(106,690,416,826),(104,802,418,1002),(442,376,519,579),(418,492,519,602),(464,10,510,58)]
allf=[o]+cut('_spin.png')+cut('_win.png'); rgb=np.concatenate([f[f[...,3]>0][:,:3] for f in allf]).astype(int)
r,g,b=rgb.T; print('zloto px',int(((r-b>50)&(g-b>25)).sum()),'strefy zakazane px',max(sum(int((f[b0:d0+1,a0:c0+1,3]>0).sum()) for a0,b0,c0,d0 in Z) for f in allf))
print('panel pod nakladka %.2f%% (metal %.2f%%)'%(100*m.mean(),100*me.mean())); ys,xs=np.nonzero(m); print('zasieg',xs.min(),ys.min(),xs.max(),ys.max())
sp=cut('_spin.png'); df=np.any([np.any(f!=sp[0],-1) for f in sp],0); ys,xs=np.nonzero(df); print('spin kl.0==statyczna',(sp[0]==o).all(),'zmienne px',df.sum(),'obszar',xs.min(),ys.min(),xs.max(),ys.max())
