# Okno komunikatora Undevil (samouczek, 27.12.2026): tlo aplikacji (rozmyte), kafel dzwoniacej, okrag portretu, zielona
# sluchawka, duze okno rozmowy, maly kafel do rogu. Malowane: szum pedzla, krawedz swiatla z lewej-gory, drzacy tusz.
import sys, numpy as np, cv2
OUT=sys.argv[1]
def rgb(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],np.float32)/255
def blur(a,s): return cv2.GaussianBlur(np.asarray(a,np.float32),(0,0),s)
def noise(seed,sx,sy,sh):
    if min(sx,sy)>=20: return cv2.resize(noise(seed,sx/8,sy/8,(sh[0]//8+1,sh[1]//8+1)),(sh[1],sh[0]),interpolation=cv2.INTER_CUBIC)
    a=np.random.default_rng(seed).standard_normal(sh).astype(np.float32); a=cv2.GaussianBlur(a,(0,0),sigmaX=sx,sigmaY=sy); return a/(a.std()+1e-6)
INK,SLATE,DARK,RED,GREEN,BONE,PURP=[rgb(x) for x in('#0a090d','#4a4353','#131118','#8c1c28','#3f8a4e','#d9c7b8','#33283d')]
class P:
    def __init__(s,w,h,seed=1): s.w,s.h=w,h; s.c=np.zeros((h,w,3),np.float32); s.a=np.zeros((h,w),np.float32); s.seed=seed
    def n(s,sx,sy): s.seed+=1; return noise(s.seed,sx,sy,(s.h,s.w))
    def warp(s,m,amp=.8,sc=12):
        yy,xx=np.mgrid[0:s.h,0:s.w].astype(np.float32); return cv2.remap(m,xx+s.n(sc,sc)*amp,yy+s.n(sc,sc)*amp,cv2.INTER_LINEAR)
    def rect(s,x,y,w,h,cut=8):
        m=np.zeros((s.h,s.w),np.uint8); p=[(x+cut,y),(x+w-cut,y),(x+w,y+cut),(x+w,y+h-cut),(x+w-cut,y+h),(x+cut,y+h),(x,y+h-cut),(x,y+cut)]
        cv2.fillPoly(m,[np.array(p,np.int32)],255,cv2.LINE_AA); return m/np.float32(255)
    def circ(s,x,y,r):
        m=np.zeros((s.h,s.w),np.uint8); cv2.circle(m,(int(x*16),int(y*16)),int(r*16),255,-1,cv2.LINE_AA,4); return m/np.float32(255)
    def put(s,m,col,op=1.):
        m=np.clip(m*op,0,1); s.c=s.c*(1-m[...,None])+np.asarray(col)*m[...,None]; s.a=s.a*(1-m)+m
    def paint(s,m,col,bev=5,tex=.10,ink=2.2,sink=False,amp=.8,op=1.):
        """plama farby z krawedzia swiatla; sink = wneka (swiatlo odwrotnie)"""
        m=s.warp(m,amp); t=1+tex*(s.n(22,2.2)*.28+s.n(5,4)*.22+s.n(24,24)*.4+s.n(70,70)*.6)
        b=blur(m,bev); gx=cv2.Sobel(b,cv2.CV_32F,1,0); gy=cv2.Sobel(b,cv2.CV_32F,0,1); li=(gx*.6+gy)*bev*.28*(-1 if sink else 1)
        c=np.asarray(col)*t[...,None]; c=c*(1+np.clip(li,-.8,1.5)[...,None])+np.clip(li,0,1)[...,None]*np.array([.05,.045,.06])
        if ink: s.put(np.clip(blur(cv2.dilate(m,np.ones((3,3)),iterations=int(np.ceil(ink))),.7),0,1),INK,.95)
        s.put(m,np.clip(c,0,1),op); return m
    def glow(s,m,col,k,sig): g=blur(m,sig)*k; s.c=np.clip(s.c+g[...,None]*np.asarray(col),0,1); s.a=np.maximum(s.a,np.clip(g,0,1))
    def shadow(s,m,sig=12,dx=5,dy=9,op=.7): s.put(np.roll(blur(m,sig),(dy,dx),(0,1)),INK*.6,op)
    def hole(s,m): s.a=s.a*(1-m)
    def hood(s,x,y,r,col=PURP,op=1.):
        q=lambda p:np.round((np.array(p)*r+(x,y))*16).astype(np.int32)
        for pts,c in(([(0,-.95),(.38,-.62),(.52,-.1),(.5,.2),(.9,.55),(1.05,1.2),(-1.05,1.2),(-.9,.55),(-.5,.2),(-.52,-.1),(-.38,-.62)],col),([(0,-.55),(.27,-.25),(.3,.05),(.16,.34),(-.16,.34),(-.3,.05),(-.27,-.25)],INK*.4)):
            m=np.zeros((s.h,s.w),np.uint8); cv2.fillPoly(m,[q(pts)],255,cv2.LINE_AA,4); yield blur(m/np.float32(255),max(.8,r*.03)),c
    def save(s,name,pal=0):
        im=np.dstack([s.c[...,::-1],s.a]); im=(np.clip(im,0,1)*255+.5).astype(np.uint8); cv2.imwrite(f'{OUT}/{name}.png',im); return im
def lamp(p,x,y,r,on=True):
    p.paint(p.circ(x,y,r),SLATE*1.1,2,ink=1.6,amp=.4); p.put(p.circ(x,y,r*.62),(rgb('#59d06f') if on else rgb('#1d2a20')))
    p.put(blur(p.circ(x-r*.2,y-r*.24,r*.2),.8),BONE,.8 if on else .25)
    if on: p.glow(p.circ(x,y,r*.7),rgb('#59d06f'),.5,r*.9)
# ---------- TLO: caly komunikator, rozmyty ----------
def bg():
    p=P(1920,1080,10); p.paint(p.rect(-20,-20,1960,1120),rgb('#1c1823'),2,.14,0)
    p.paint(p.rect(0,0,1920,74),rgb('#4d1520'),4,.14); p.paint(p.rect(560,16,700,42),rgb('#2a141b'),3,sink=True)
    p.paint(p.rect(0,74,104,1006,0),rgb('#120f17'),4)
    for i in range(6): p.paint(p.rect(26,110+i*108,52,52,10),(RED if i==1 else rgb('#4b4256'))*1.0,4)
    p.paint(p.rect(104,74,430,1006,0),rgb('#25202e'),4)
    cols=['#6d2530','#3b5a43','#57476a','#6b5a50','#443a58','#6d2530','#3f5b47','#57476a']
    for i in range(8):
        y=112+i*116
        if i==2: p.paint(p.rect(112,y-10,414,108,8),rgb('#43364f'),4)
        p.paint(p.circ(172,y+44,38),rgb(cols[i]),4,ink=2)
        for m,c in p.hood(172,y+48,27,rgb('#17131c')): p.put(m*p.circ(172,y+44,37),c)
        for j,w in enumerate((190,250-(i*37)%90)): p.paint(p.rect(236,y+22+j*30,w,14,4),BONE*(.62 if j==0 else .36),2,ink=0)
        if i%3==0: p.paint(p.circ(492,y+44,13),rgb('#c02a36'),2,ink=0)
    p.paint(p.rect(534,74,1386,92,0),rgb('#2d2637'),4); p.paint(p.rect(570,104,330,28,6),BONE*.66,2,ink=0)
    y=206
    for i,(r,w,h) in enumerate(((0,620,110),(0,430,74),(1,560,128),(0,720,150),(1,400,78),(1,640,104))):
        x=1880-w if r else 640; p.paint(p.rect(x,y,w,h,12),rgb('#5a1a25') if r else rgb('#443b50'),5)
        for j in range(max(1,h//38)): p.paint(p.rect(x+26,y+20+j*34,w-60-(j*83)%170,13,4),BONE*.6,2,ink=0)
        if not r: p.paint(p.circ(590,y+34,30),rgb(cols[(i+2)%8]),3)
        y+=h+24
    p.paint(p.rect(570,980,1310,70,10),rgb('#16131b'),4,sink=True); p.paint(p.rect(1800,992,64,46,8),rgb('#2f6b3d'),4)
    yy,xx=np.mgrid[0:1080,0:1920].astype(np.float32); d=np.hypot((xx-960)/1200,(yy-540)/760)
    c=blur(p.c,13)
    c+=np.exp(-((xx-960)/620)**2-((yy-520)/420)**2)[...,None]*rgb('#5d3f70')*.16      # fioletowa poswiata jak przy klasach
    p.c=np.clip(c*.80*(1-.55*np.clip(d,0,1.2)**2)[...,None]+noise(5,1.2,1.2,(1080,1920))[...,None]*.004,0,1); p.a[:]=1; cv2.imwrite(f'{OUT}/tut_app_bg.png',(p.c[...,::-1]*255+.5).astype(np.uint8))
def frame(p,x,y,w,h,b,col=SLATE):
    m=p.rect(x,y,w,h,14); p.paint(m,col*.62,6,.13); 
    for i in range(1,max(2,w//210)): X=x+w*i//max(2,w//210); p.put(p.warp(p.rect(X,y+3,2,b-6,0)+p.rect(X+31,y+h-b+3,2,b-6,0),.8),INK,.55)
# ---------- KAFEL DZWONIACEJ 720x940 ----------
def tile():
    p=P(720,940,40); m=p.rect(24,20,664,880,18); p.shadow(m,14,4,12,.8); frame(p,24,20,664,880,18)
    p.paint(p.rect(42,38,628,844,12),rgb('#211c29'),6,.16,2,sink=True)
    p.paint(p.rect(42,38,628,54,8),rgb('#4a141e'),4,.14,2)
    yy,xx=np.mgrid[0:940,0:720].astype(np.float32); p.c=np.clip(p.c+(np.exp(-((xx-356)/230)**2-((yy-300)/210)**2)*p.a)[...,None]*rgb('#6a4a7c')*.30,0,1)
    lamp(p,72,65,12); p.save('tut_call_tile')
def ring():
    p=P(420,420,60); o,i=p.circ(210,210,200),p.circ(210,210,182); p.paint(o,SLATE*.95,5,.14)
    yy,xx=np.mgrid[0:420,0:420]-210.; an=np.degrees(np.arctan2(yy,xx)); r=np.hypot(xx,yy)
    seam=(np.abs((an+15)%30-15)<.45)*(r>180)*(r<202); p.put(blur(seam,.8),INK,.7)
    s=blur(i-p.circ(212,216,172),7)*i; p.hole(p.warp(i,.8)); keep=p.a.copy(); p.put(np.clip(s*1.3,0,1)*(1-keep),INK*.5,.9); p.save('tut_call_avatar')
    q=P(420,420,61); q.a=p.circ(210,210,186); q.c[:]=1; q.save('tut_call_avatar_mask')
# ---------- ZIELONA SLUCHAWKA 176x212 x3 ----------
def answer():
    F=[]
    for st in range(3):
        p=P(176,212,70); y=88+(3 if st==2 else 0); k=(1.,1.28,.74)[st]; m=p.circ(88,y,76); p.shadow(m,6,3,7 if st<2 else 3,.75)
        p.paint(m,SLATE*.85,4); p.paint(p.circ(88,y,65),rgb('#1d5631')*k,9,.13,2,amp=.8)
        p.c+=(blur(p.circ(72,y-24,24),14)*p.circ(88,y,62)*.18*k)[...,None]*BONE
        a=np.zeros((212*4,176*4),np.uint8); cx,cy=88*4,(y+13)*4     # sluchawka: luk + dwie muszle, przechylona
        cv2.ellipse(a,(cx,cy),(34*4,26*4),0,190,350,255,14*4,cv2.LINE_AA)
        for sx in(-1,1): cv2.ellipse(a,(cx+sx*32*4,cy+5*4),(15*4,11*4),sx*-14,0,360,255,-1,cv2.LINE_AA)
        a=cv2.warpAffine(a,cv2.getRotationMatrix2D((88*4,y*4),135*0-38,1),(a.shape[1],a.shape[0])); h=cv2.resize(a,(176,212),interpolation=cv2.INTER_AREA)/np.float32(255)
        p.put(np.roll(blur(h,2),(4,3),(0,1)),INK,.6); p.paint(h,BONE*min(1,.92*k),3,.07,1.4,amp=.5)
        if st==1: p.glow(m,rgb('#59d06f'),.22,10)
        F.append(np.dstack([p.c[...,::-1],p.a]))
    cv2.imwrite(f'{OUT}/tut_btn_answer.png',(np.clip(np.hstack(F),0,1)*255+.5).astype(np.uint8))
# ---------- OKNO ROZMOWY 1920x1080 ----------
def window():
    p=P(1920,1080,90); m=p.rect(0,0,1920,1080,0); p.paint(m,SLATE*.42,2,.14,0)
    p.paint(p.rect(14,12,1892,68,10),rgb('#45121b'),5,.14); p.paint(p.rect(1288,104,612,956,12),rgb('#1b1722'),6,.16,2,sink=True)
    v=p.rect(28,112,1240,930,10); frame(p,12,96,1272,962,16)
    s=1-blur(p.warp(v,.5),16); p.hole(v); k=p.a.copy(); p.put(np.clip(s*1.5,0,1)*v,INK*.5,.85); p.a=np.maximum(k*(1-v),p.a*v)
    lamp(p,50,46,15)
    # kafel nowego pracownika: kamera wylaczona, sama sylwetka
    p.paint(p.rect(1316,132,556,312,10),rgb('#2b2434'),6,.16,2)
    q=p.rect(1326,142,536,292,8); yy,xx=np.mgrid[0:1080,0:1920].astype(np.float32)
    p.c+=(np.exp(-((xx-1594)/170)**2-((yy-270)/130)**2)*q)[...,None]*rgb('#5f4470')*.45
    for h,c in p.hood(1594,310,118,rgb('#17131d')): p.put(p.warp(h,1.2)*q,c)
    p.save('tut_call_window')
# ---------- KAFEL W ROGU 232x268 x2, maska 188x232 ----------
def small():
    F=[]
    for on in(False,True):
        p=P(232,268,120); m=p.rect(12,8,208,248,10); p.shadow(m,5,2,5,.7); p.paint(m,SLATE*.80,4,.14,2)
        for y in(70,140,205): p.put(p.rect(12,y,11,2,0)+p.rect(209,y+18,11,2,0),INK,.6)
        p.paint(p.rect(14,10,204,26,7),rgb('#4a141e'),3,.12,1.5)
        v=p.rect(23,38,186,207,6); s=1-blur(v,6); p.hole(v); k=p.a.copy(); p.put(np.clip(s*1.4,0,1)*v,INK*.5,.8); p.a=np.maximum(k*(1-v),p.a*v); lamp(p,32,23,8,on)
        for x in(150,172,194): p.put(p.circ(x,23,3.4),BONE*.55,.8)
        F.append(np.dstack([p.c[...,::-1],p.a]))
    cv2.imwrite(f'{OUT}/tut_frame_small.png',(np.clip(np.hstack(F),0,1)*255+.5).astype(np.uint8))
    q=P(188,232); q.a=q.rect(0,18,188,211,4); q.c[:]=1; q.save('tut_frame_mask')
for f in(bg,tile,ring,answer,window,small):
    if len(sys.argv)<3 or f.__name__ in sys.argv[2:]: f()
