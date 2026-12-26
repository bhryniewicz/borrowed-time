import numpy as np
from PIL import Image
P='/tmp/claude-0/s/944135267093/scratchpad/automat_lewa/reel_left_pipes_b/pelne'; a=np.array(Image.open(P+'.png')).astype(int)
Z=dict(kaptur=(130,0,390,196),okno=(108,240,412,576),licznik=(156,610,362,674),waluty=(106,690,416,826),zakladki=(104,802,418,1002),wajcha=(418,376,519,602),menu=(464,10,510,58),tabliczki=(108,196,412,240),krzyz1=(58,273,88,315),krzyz2=(55,710,84,750),proporzec1=(46,196,103,427),proporzec2=(42,637,96,848))
T={'':a}; 
for s in('_spin','_win'):
    t=np.array(Image.open(P+s+'.png')).astype(int); F=[t[:,i*519:(i+1)*519] for i in range(6)]; T|={s+str(i):f for i,f in enumerate(F)}
    d=np.any([(f!=F[0]).any(-1) for f in F],0); y,x=np.nonzero(d); print(s,t.shape,'px zmienne',d.sum(),'prostokat',x.min(),y.min(),x.max(),y.max(),'kl0==baza',(F[0]==a).all())
u=np.any([f[...,3]>0 for f in T.values()],0); print('pod nakladka %.2f%%, suma klatek %.2f%%'%((a[...,3]>0).mean()*100,u.mean()*100),'alfy',np.unique(a[...,3]))
c=np.concatenate([f[f[...,3]>0][:,:3] for f in T.values()]); print('zloto',((c[:,0]-c[:,2]>45)&(c[:,1]-c[:,2]>25)).sum(),'kolorow',len(np.unique(c,axis=0)))
print({k:int(u[y0:y1,x0:x1].sum()) for k,(x0,y0,x1,y1) in Z.items()})
