"""Elementy nalozone na zrzut gry (1920x1080) + tasmy pod spodem."""
import sys, json, numpy as np, cv2
D,GRA=sys.argv[1:3]; J=json.load(open(D+'tusz.json')); rd=lambda n:cv2.imread(D+f'tut_point_b_{n}.png',-1)
g=cv2.imread(GRA)[:,:,:3].astype(np.float32); hd,tap,rg,ar,ch,nt=[rd(n) for n in('hand','tap','ring','arrow','check','note')]
NIB=(24,226)
def put(im,x,y,clip=None):
    x,y=int(round(x)),int(round(y)); h,w=im.shape[:2]; x0,y0,x1,y1=max(x,0),max(y,0),min(x+w,g.shape[1]),min(y+h,g.shape[0])
    if clip: x1=min(x1,clip)
    p=im[y0-y:y1-y,x0-x:x1-x].astype(np.float32); a=p[...,3:]/255; g[y0:y1,x0:x1]=g[y0:y1,x0:x1]*(1-a)+p[...,:3]*a
def ring(k,cx,cy,f):
    q=J['ring'][k]; w,h=q['frame']; put(rg[q['y']:q['y']+h,f*w:f*w+w],cx-w/2,cy-h/2); n=q['nib'][f]; return cx-w/2+n[0],cy-h/2+n[1]
def hand(x,y,ang=0,flip=False,clip=None,im=hd):
    h,w=im.shape[:2]; S=1300; M=cv2.getRotationMatrix2D(NIB,ang,1); M[0,2]+=S-NIB[0]; M[1,2]+=S-NIB[1]; pm=im.astype(np.float32); pm[...,:3]*=pm[...,3:]/255
    r=cv2.warpAffine(pm,M,(2*S,2*S),flags=cv2.INTER_LINEAR); r[...,:3]/=np.maximum(r[...,3:]/255,1e-3)
    if flip: r=r[:,::-1]
    put(r,x-S,y-S,clip)
def note(x,y,w,h):
    p=J['note']['patch']; L,T,R_,B=p['left'],p['top'],p['right'],p['bottom']; H,W=nt.shape[:2]
    ix=np.r_[np.arange(L),L+np.arange(w-L-R_)%(W-L-R_),np.arange(W-R_,W)]; iy=np.r_[np.arange(T),T+np.arange(h-T-B)%(H-T-B),np.arange(H-B,H)]; put(nt[np.ix_(iy,ix)],x,y)
def text(t,x,y,s,col=(38,28,32)):
    from PIL import Image,ImageDraw,ImageFont
    import glob; f=ImageFont.truetype(sorted(glob.glob('/home/user/borrowed-time/assets/fonts/SpecialElite*.ttf')+glob.glob('/home/user/borrowed-time/assets/fonts/*.ttf'))[0] if not FONT else FONT,s)
    im=Image.fromarray(g[...,::-1].clip(0,255).astype(np.uint8)); ImageDraw.Draw(im).text((x,y),t,font=f,fill=col[::-1]); g[:]=np.asarray(im)[...,::-1].astype(np.float32)
FONT=sys.argv[3] if len(sys.argv)>3 else ''
# automat: szeroka petla wokol walut, reka z prawej w polowie rysowania; pulapka: gotowa petla, reka zza muru
x,y=ring('wide',1661,750,5); hand(x,y,-22)
ring('medium',708,503,9); hand(842,566,0,clip=1401)
ring('small',479,50,9); put(ar,142,910)
note(40,640,450,190); text('Pasek nad demonem to jego życie.\nPułapki pracują same, my mamy\nopróżnić salę.',82,672,22); put(ch[:,6*72:],78,744); text('Pokonaj demona',158,768,22,(142,32,48)[::-1])
A=[g]; bg=(58,42,40)
def strip(im,w): 
    s=np.full((im.shape[0]+16,1920,3),bg,np.float32); k=min(1,1920/im.shape[1]); im=cv2.resize(im,None,fx=k,fy=k,interpolation=cv2.INTER_AREA) if k<1 else im
    p=im.astype(np.float32); a=p[...,3:]/255; h,w=im.shape[:2]; s=s[:h+16]; s[8:8+h,:w]=s[8:8+h,:w]*(1-a)+p[...,:3]*a; return s
A+=[strip(tap[:,:1408],0),strip(tap[:,1408:],0)]
for k,q in J['ring'].items(): A.append(strip(rg[q['y']:q['y']+q['frame'][1],:q['frame'][0]*10],0))
r=strip(nt,0); q=np.full((nt.shape[0]+16,1920,3),bg,np.float32); q[:r.shape[0]]=r
def on(im,x,y,c=None):
    p=im.astype(np.float32); a=p[...,3:]/255; h,w=im.shape[:2]
    if c is not None: q[y:y+h,x:x+w]=c
    q[y:y+h,x:x+w]=q[y:y+h,x:x+w]*(1-a)+p[...,:3]*a
on(ch,520,30,(198,203,220)); on(ar,1080,30); A.append(q); cv2.imwrite(D+'podglad.png',np.vstack(A).clip(0,255).astype(np.uint8)); cv2.imwrite(D+'v1.png',A[0].clip(0,255).astype(np.uint8))
