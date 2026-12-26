import sys; from farba import *
OUT='../out/'; REF='ref_automat.png'
HAB=[(0,'#08070b'),(.25,'#121017'),(.48,'#1f1b27'),(.68,'#352d40'),(.86,'#544860'),(1,'#7d6e80')]
SKIN=[(0,'#0d0b10'),(.25,'#221b24'),(.5,'#4a3c47'),(.75,'#83706f'),(1,'#b9a598')]
GREEN=rgb('#5fa866'); RED=rgb('#b3202c'); BONE=rgb('#d9c7b8')
BIG=[(120,38,20,.8,0),(76,25,13,.8,0),(46,15,10,.82,.5),(24,8,8,.8,1.6)]
MID=[(64,20,11,.75,0),(36,11,7,.8,0),(20,6,5,.85,.7)]
FINE=[(30,10,6,.8,0),(16,6,4,.85,.3)]
def lit(h,ramp_,g=1.,key=1.,rim=.55,red=.28,amb=.10,occ=None):
    n=normals(h,g); k=lam(n,(-.62,-.62,.50)); v=amb+key*k**1.25*.92
    if occ is not None: v=v*occ
    q=v*8; v=(np.floor(q)+sm(.28,.72,q-np.floor(q)))/8*.8+v*.2      # plaskie plamy farby zamiast gladkiego przejscia
    c=ramp(v,ramp_)
    gr=lam(n,(.93,-.18,.02))**3.4*rim*.52; rd=lam(n,(-.72,.62,.10))**2.4*red*.8
    if occ is not None: gr=gr*(.35+.65*occ); rd=rd*occ
    return np.clip(c+gr[...,None]*GREEN+rd[...,None]*RED,0,1)

# ---------- TLO: kamienne biuro kadr ----------
def background():
    v=.10+.10*np.exp(-((X-330)**2/230**2+(Y-190)**2/190**2)); c=np.zeros((H,W,3),np.float32)
    c+=ramp(v*2.2,[(0,'#121118'),(.35,'#231f2b'),(.65,'#3c3044'),(1,'#574661')])
    st=noise(3,14)*.012+noise(4,4)*.006; c+=st[...,None]
    def put(m,col,a=1.): 
        nonlocal c; m=(m*a)[...,None]; c=c*(1-m)+np.asarray(col)*m
    # luk sklepienia
    d,_,_=near(spline([(150,480),(150,190),(215,70),(322,10),(430,70),(494,190),(494,480)],16))
    put(np.exp(-(d/11)**4),rgb('#3a3343'),.75)
    for i,t in enumerate(np.linspace(0,1,17)):
        pass
    put(np.exp(-((d-13)/3.)**2),rgb('#0f0e14'),.8)
    # okno z prawej (ektoplazma)
    w=poly([(520,300),(520,130),(536,84),(566,52),(598,84),(614,130),(614,300)],False)
    glow=blur(w,38); c+=glow[...,None]*GREEN*.26
    gv=((.30+.42*sm(330,60,Y))*(.8+.2*np.clip(noise(31,12),-1,1)))[...,None]; put(w,rgb('#6aa673')*gv+.0)
    L=np.zeros((H,W),np.float32)
    for x in(551,583): L=np.maximum(L,np.exp(-((X-x)/3.4)**4))
    for y in(118,164,212,258): L=np.maximum(L,np.exp(-((Y-y-(X-566)*.05)/3.2)**4))
    put(L*w,rgb('#14181a'),.95)
    d2,_,_=near(np.array([(518,304),(518,130),(534,82),(566,48),(600,82),(616,130),(616,304)])); put(np.exp(-(d2/6)**4),rgb('#24222b'))
    # regal z segregatorami z lewej
    sh=poly([(0,70),(128,70),(128,480),(0,480)],False); put(sh,rgb('#15131a'),.9)
    r=np.random.default_rng(8)
    for sy in(150,232,314,396):
        x=2.
        while x<120:
            bw=r.uniform(9,17); bh=r.uniform(44,62); col=[rgb('#34202a'),rgb('#54202a'),rgb('#2b2833'),rgb('#3b3440'),rgb('#6a1f29')][r.integers(5)]
            lean=r.normal(0,2); m=poly([(x+lean,sy-bh),(x+bw-1.5+lean,sy-bh+2),(x+bw-1.5,sy),(x,sy)],False)
            lt=.75+.5*np.exp(-((X-96)**2+(Y-262)**2)/90**2); put(m,1,0); c=c*(1-m[...,None])+m[...,None]*col*lt[...,None]
            put(poly([(x+3+lean*.6,sy-bh*.62),(x+bw-5+lean*.6,sy-bh*.62),(x+bw-5+lean*.5,sy-bh*.38),(x+3+lean*.5,sy-bh*.38)],False),rgb('#8d7a76'),.55); x+=bw+.5
        put(((Y>sy)&(Y<sy+9)&(X<130)).astype(np.float32),rgb('#3a3340'))
        put(((Y>sy+9)&(Y<sy+14)&(X<130)).astype(np.float32),rgb('#0c0b10'))
    put(np.exp(-((X-131)/6)**4)*(Y>62),rgb('#2d2833'))
    # proporzec
    b=poly([(420,0),(480,0),(480,118),(464,104),(450,142),(436,106),(420,122)],False); put(b,rgb('#54131d')*(.5+.6*sm(0,130,Y))[...,None],.92)
    b2=poly([(150,0),(200,0),(200,66),(187,56),(175,88),(163,54),(150,70)],False); put(b2,rgb('#5a1520')*(.55+.6*sm(0,90,Y))[...,None],.85)
    # swieca
    def candle(x,y,s):
        nonlocal c
        put(poly([(x-6*s,y),(x+6*s,y),(x+7*s,y+34*s),(x-7*s,y+34*s)],False),rgb('#7a1a24'))
        g=np.exp(-((X-x)**2/(40*s)**2+(Y-y+8)**2/(56*s)**2)); c=c+g[...,None]*RED*.42
        fl=np.exp(-((X-x)**2/(4.2*s)**2+(Y-y+12*s)**2/(11*s)**2)); put(np.clip(fl*1.4,0,1),rgb('#ff6a52'))
    candle(143,268,1.0); put(poly([(112,302),(176,302),(168,314),(120,314)],False),rgb('#38313d'))
    # mgla + winieta
    fog=np.clip(noise(21,42)*.5+.5,0,1)*sm(210,430,Y); put(fog,rgb('#33283b'),.5)
    halo=np.exp(-((X-322)**2/165**2+(Y-170)**2/165**2)); c+=halo[...,None]*rgb('#6d5476')*.34
    c*=(1-.55*sm(.62,1.25,np.hypot((X-320)/360,(Y-225)/300)))[...,None]
    c=blur(c,1.6)
    return paint(np.clip(c,0,1),np.ones((H,W),np.float32),[(150,44,24,.7,0),(84,26,15,.6,0),(44,13,10,.62,.55),(22,7,8,.6,1.4)],11,jit=.055,under=1)

# ---------- KAPTUR ----------
HO=[(338,30),(376,56),(408,102),(427,160),(432,214),(440,262),(430,316),(322,340),(214,316),(208,262),(212,212),(217,160),(240,106),(286,58)]
HI=[(318,90),(350,112),(373,152),(381,200),(374,250),(352,298),(314,316),(276,298),(257,250),(251,202),(259,154),(284,112)]
def hood():
    mo,mi=poly(HO),poly(HI)
    do=cv2.distanceTransform((mo>.5).astype(np.uint8),2,5); di=cv2.distanceTransform((mi<.5).astype(np.uint8),2,5)
    t=blur(di/(di+do+1e-3),2.5)*(mo>0); h=62*np.cos(np.clip(t,0,1)*np.pi/2)**.8
    h=np.where(mo>.5,h,0)
    F=[((318,40),(296,74),(284,112),9,8),((330,38),(334,66),(326,96),7,6),((344,46),(366,82),(372,128),9,8),((372,60),(404,112),(400,176),10,10),
       ((286,56),(244,112),(236,176),11,11),((252,92),(218,160),(222,230),8,8),((430,150),(420,214),(388,262),11,10),((436,214),(420,262),(372,300),10,9),
       ((206,196),(222,250),(268,300),11,9),((214,240),(244,292),(300,318),9,8),((400,120),(424,180),(414,240),7,6),((240,190),(236,240),(258,280),7,6)]
    for a,b,c,am,w in F: h=fold(h,(a,b,c),am,w)
    dr,_,_=near(np.vstack([spline(HI,8,True),spline(HI,8,True)[:1]])); h=h+7*np.exp(-((dr-4)/4.)**2)*(mi<.5)     # rabek
    occ=.42+.58*sm(0,14,di); occ*=1-.45*sm(255,325,Y)
    c=lit(h,HAB,1.15,1.08,.60,.30,.10,occ)
    in_=(sm(.35,.75,mi))[...,None]
    deep=ramp(.12*np.exp(-((X-300)**2/60**2+(Y-290)**2/40**2)),[(0,'#050407'),(1,'#5a4a5e')])
    c=c*(1-in_)+deep*in_
    L=paint(np.clip(c,0,1),mo,BIG[1:],31,jit=.10)
    for i,(a,b,c_,am,w) in enumerate(F): ink(L,[tuple(np.array(q)+(1.5,1.5)) for q in(a,b,c_)],1.4,op=.55,seed=i)
    ink(L,HI[8:]+HI[:3],2.4,seed=30); ink(L,HI[2:9],3.0,seed=31)
    ink(L,HO[9:]+HO[:1],1.8,op=.8,seed=32); ink(L,HO[:6],2.2,op=.8,seed=33)
    # suche swiatla pedzlem na krawedzi (lewa-gora) i rabku
    ink(L,[(214,170),(238,112),(280,64),(318,42)],1.6,'#7d6e86',.5,40); ink(L,[(249,196),(258,154),(284,112),(312,90)],1.3,'#7e7086',.6,41)
    ink(L,[(389,206),(376,256),(350,292)],1.3,'#4c7350',.5,42); ink(L,[(414,112),(434,168),(434,220)],1.3,'#5d9462',.5,43)
    return L

# ---------- TULOW: pelerynka, habit ----------
def body():
    m=poly([(250,296),(322,320),(392,294),(452,322),(522,362),(568,420),(590,500),(50,500),(74,420),(122,358),(190,322)])
    h=np.zeros((H,W),np.float32); d=cv2.distanceTransform((poly([(250,296),(322,320),(392,294),(452,322),(522,362),(568,420),(600,700),(40,700),(74,420),(122,358),(190,322)])>.5).astype(np.uint8),2,5)
    h=60*np.sqrt(np.clip(1-(1-np.clip(d/90,0,1))**2,0,1))
    F=[((150,340),(322,420),(480,336),13,14),((112,372),(300,456),(500,356),14,15),((196,322),(322,388),(440,318),10,11),((86,404),(190,462),(330,474),13,14),
       ((548,400),(470,452),(340,470),13,14),((100,430),(130,460),(140,500),10,11),((548,420),(520,460),(508,500),11,12),((160,350),(200,392),(262,428),7,8),((478,346),(446,386),(396,416),7,8)]
    for a,b,c,am,w in F: h=fold(h,(a,b,c),am*.62,w*1.25)
    # postrzepiony brzeg pelerynki
    e=np.interp(X[0],[60,130,220,322,420,510,580],[430,446,462,470,460,444,428])+noise(9,3)[0]*3+4*np.abs(np.sin(X[0]*.09))
    low=sm(-3,3,Y-e[None]); h=h-low*6
    occ=(.40+.60*sm(292,352,Y+.10*np.abs(X-322)))*(1-.5*low); occ*=1-.35*sm(330,560,X)*sm(420,480,Y)
    c=lit(h,HAB,1.1,1.0,.62,.34,.09,occ)
    L=paint(c,m,BIG,51,jit=.10)
    for i,(a,b,c_,am,w) in enumerate(F): ink(L,[tuple(np.array(q)+(1,2)) for q in(a,b,c_)],1.5,op=.5,seed=60+i)
    ink(L,[(190,322),(122,358),(74,420),(54,480)],2.2,seed=80); ink(L,[(392,296),(452,322),(522,362),(568,420),(586,480)],2.2,seed=81)
    ink(L,[(400,299),(454,324),(520,363),(564,420)],1.3,'#5d9462',.45,82); ink(L,[(186,327),(124,362),(80,420)],1.5,'#85768d',.5,83)
    return L
def cowl():
    U=[(196,300),(238,300),(278,306),(318,314),(360,305),(402,297),(446,300)]
    m=poly(U+[(466,322),(446,346),(392,366),(326,380),(256,368),(196,348),(178,324)])
    t=np.clip((Y-np.interp(X,[p[0] for p in U],[p[1] for p in U]))/62,0,1); h=30*np.sqrt(np.clip(1-(2*t-1)**2,0,1))
    F=[((200,312),(318,342),(440,310),9,9),((214,328),(320,360),(424,328),9,9),((236,308),(262,322),(306,330),6,6),((410,304),(380,320),(340,328),6,6),((190,330),(230,352),(290,366),7,7)]
    for a,b,c,am,w in F: h=fold(h,(a,b,c),am,w)
    c=lit(h,HAB,1.15,1.05,.5,.3,.09,.6+.4*sm(0,.25,1-t)); L=paint(c,m,BIG[1:],58,jit=.10)
    for i,(a,b,c_,am,w) in enumerate(F): ink(L,(a,b,c_),1.4,op=.55,seed=i)
    ink(L,U,1.8,op=.8,seed=11); ink(L,[(206,303),(260,307),(316,317),(372,306)],1.3,'#7d6e86',.5,12); ink(L,[(180,326),(196,348),(256,368),(326,380),(392,366),(446,346),(464,324)],2.4,seed=13); return L

# ---------- IDENTYFIKATOR ----------
def badge():
    L=np.zeros((H*K,W*K,4),np.float32)
    for p,sd in(([(262,330),(284,356),(308,388)],1),([(384,328),(364,356),(330,388)],2)):
        q=spline(p,16); ink(L,p,3.4,'#0a090d',.9,sd,False)
        for i in range(0,len(q),2):
            cv2.ellipse(L,tuple(int(v*K) for v in q[i]),(4,3),float(i*47%180),0,360,(.52,.45,.50,1),1,cv2.LINE_AA)
    P=np.array([(292,392),(346,390),(349,464),(295,467)],float); m=poly(P,False)
    c=ramp(.62+.0*X-.0025*(X-292)-.0022*(Y-392)+noise(5,5)*.03,[(0,'#4a3b42'),(.5,'#8a7875'),(1,'#c2afa2')])
    def put(q,col,s=False): 
        nonlocal c; mm=poly(q,s)[...,None]; c=c*(1-mm)+rgb(col)*mm
    put([(292,392),(346,390),(347,403),(293,405)],'#7c1b27')
    put([(299,411),(323,410),(324,440),(300,441)],'#2a2430')
    put([(311,413),(318,421),(319,430),(323,439),(301,440),(304,430),(304,421)],'#0b0a0e',True)     # portret: tez kaptur
    Lb=paint(c,m,FINE,71,jit=.05)
    for y,x1 in((414,343),(420,340),(426,343),(432,337),(448,342),(455,330)): ink(Lb,[(328 if y<440 else 300,y+.6),(x1,y)],.9,'#4a3b45',.8,int(y),False)
    s=paint(ramp(.6-.03*(X-337)-.03*(Y-452),[(0,'#5a0f18'),(.6,'#7f1722'),(1,'#a83036')]),poly([(337,443),(344,447),(346,454),(342,461),(335,462),(329,457),(329,449)]),FINE,72); over(Lb,s)
    ink(Lb,[(337,448),(337,457)],1.2,'#5a0f18',.9,3); ink(Lb,[(333,451),(341,451)],1.2,'#5a0f18',.9,4)
    for a,b in zip(P,np.roll(P,-1,0)): ink(Lb,[tuple(a),tuple((a+b)/2),tuple(b)],2,op=.95,seed=int(a[0]),taper=False)
    ink(Lb,[(309,387),(330,386)],7,'#1a181f',.95,8,False); ink(Lb,[(311,384),(329,383)],1.6,'#85768d',.8,9)
    return over(L,Lb)

# ---------- SEGREGATOR + lewa dlon ----------
def binder():
    P=[(112,352),(236,372),(228,500),(98,500)]; m=poly(P,False)
    v=.62-.0016*(X-110)-.0024*(Y-350)+noise(6,6)*.035
    c=ramp(v,[(0,'#1d0a10'),(.45,'#3f121b'),(.8,'#651a25'),(1,'#8a2f35')])
    pg=poly([(236,372),(250,366),(243,500),(228,500)],False)[...,None]; lines=(.65+.35*np.sin((X+Y*.06)*1.9))[...,None]; c=c*(1-pg)+pg*rgb('#75676a')*lines
    tp=poly([(112,352),(128,345),(250,366),(236,372)],False)[...,None]; c=c*(1-tp)+tp*rgb('#7c6a68')
    pl=poly([(140,384),(208,395),(205,430),(136,421)],False)[...,None]; c=c*(1-pl)+pl*rgb('#8f7f7a')*(1.05-.004*(X[...,None]-140))
    M=np.maximum(m,np.maximum(pg[...,0],tp[...,0])); L=paint(np.clip(c,0,1),M,MID[1:],91,jit=.06)
    for p,s in(([(112,352),(174,361),(236,372)],1),([(236,372),(232,436),(228,482)],2),([(112,352),(104,420),(98,482)],3),([(112,352),(128,345),(190,355),(250,366),(246,430),(243,482)],4)): ink(L,p,2.2,seed=s,taper=False)
    for y in(396,404,412): ink(L,[(148,y-4),(172,y),(198 if y!=412 else 184,y+4)],1.3,'#3a2a33',.85,y,False)
    ink(L,[(126,358),(119,420),(113,480)],1.4,'#c25a55',.45,6)
    # dlon na krawedzi: cztery palce zachodza na okladke
    h=np.full((H,W),-99,np.float32)
    for i,(y,ln) in enumerate(((404,46),(421,52),(438,50),(455,40))):
        h=np.maximum(h,capsule((262,y+4),(262-ln*.55,y-2),9,8,0,4)); h=np.maximum(h,capsule((262-ln*.55,y-2),(262-ln,y+3),8,5.5,4,0))
    h=np.maximum(h,capsule((275,415),(280,452),18,20,-6,-6))
    hs=hand_paint(h,95); 
    # rekaw zachodzacy na nadgarstek
    s=poly([(262,398),(300,400),(330,500),(236,500),(262,470)]); hh=fold(fold(24*np.sqrt(np.clip(cv2.distanceTransform((s>.5).astype(np.uint8),2,5)/30,0,1)),((270,400),(284,440),(270,496)),8,8),((292,404),(304,450),(300,496)),8,8)
    sl=paint(lit(hh,HAB,1.1,.85,.3,.25,.08),s,MID,96); ink(sl,[(262,398),(266,434),(262,470),(240,500)],2.4,seed=5)
    over(L,hs); over(L,sl); return L
def hand_paint(h,seed):
    m=(h>-50).astype(np.float32); hh=np.where(h>-50,h,0); a=blur(hh,.7)
    ao=np.clip(1-(blur(hh,5)-hh)*.09,.35,1)
    c=lit(a,SKIN,.95,1.0,.30,.30,.13,ao*m+1-m); L=paint(c,blur(m,.6),FINE,seed,jit=.05)
    # tusz: cienki obrys sylwetki i szczeliny miedzy palcami (skok glebokosci wewnatrz)
    M2=(up(blur(m,1.1))>.5).astype(np.float32); out=np.clip(cv2.dilate(M2,cv2.getStructuringElement(2,(5,5)))-cv2.erode(M2,np.ones((2,2))),0,1)
    H2=up(blur(hh,.5)); inn=cv2.erode(M2,cv2.getStructuringElement(2,(9,9))); st=cv2.morphologyEx(H2,cv2.MORPH_BLACKHAT,cv2.getStructuringElement(2,(13,13)))
    e=np.maximum(blur(out,.8)*np.clip(.80+.25*noise(seed,5,(H*K,W*K)),.3,.95),blur(inn*sm(1.6,4.2,st),.7)*.85)
    L*=blur(np.maximum(M2,out),.7)[...,None]
    e=e[...,None]; L*=1-e; L[...,:3]+=e*rgb('#0c0a0f'); L[...,3:]+=e; return L

# ---------- PRAWA DLON + PIORO ----------
def fing(h,p,r,z=0):
    for i in range(len(p)-1): h=np.maximum(h,capsule(p[i],p[i+1],r*(1-.10*i),r*(1-.10*(i+1)),z,z)); 
    return h
def quill(tip,ang,ln=150,seed=0):
    """lotka: stosina + chorągiewka; tip = stalowka, ang = kierunek do gory"""
    a=np.deg2rad(ang); d=np.array([np.cos(a),-np.sin(a)]); n=np.array([-d[1],d[0]]); tip=np.array(tip,float)
    at=lambda t,o:tuple(tip+d*ln*t+n*(o+14*(t**2)))
    m=poly([at(.36,0),at(.45,-9),at(.62,-14),at(.82,-13),at(1.02,1),at(.88,10),at(.70,13),at(.50,9)])
    dd,_,s=near(spline([at(0,0),at(.4,0),at(.7,0),at(1.0,0)],10)); u=(X-tip[0])*d[0]+(Y-tip[1])*d[1]; v=(X-tip[0])*n[0]+(Y-tip[1])*n[1]
    barb=.5+.5*np.sin((u-np.abs(v-14*(u/ln)**2)*1.1)*.75)
    c=ramp(np.clip(.70-.22*(s>0)+.12*barb-.006*dd,0,1),[(0,'#2a222c'),(.45,'#75646b'),(.8,'#c3afa6'),(1,'#e6d8ca')])
    m=m*(1-(np.sin(u*.21+1)>.93)*(dd>5)); L=paint(c,m,FINE,seed+200,flow=(np.full((H,W),-a+.6,np.float32),np.full((H,W),.7,np.float32)))
    ink(L,[at(0,0),at(.35,0),at(.7,0),at(1.0,0)],2.6,'#17141a',.95,1,False); ink(L,[at(.05,-.6),at(.35,-.6),at(.7,-.6),at(.95,-.6)],1.3,'#d9c7b8',.95,2,False)
    e=[at(.36,0),at(.45,-9),at(.62,-14),at(.82,-13),at(1.02,1)]; ink(L,e,1.6,seed=3); ink(L,[at(.36,0),at(.50,9),at(.70,13),at(.88,10),at(1.02,1)],1.8,seed=4)
    ink(L,[at(-.03,0),at(.03,0)],2.4,'#1a181f',1,5,False); return L
def sleeve():
    s=poly([(452,402),(486,392),(524,404),(560,446),(600,500),(438,500),(436,446)])
    d=cv2.distanceTransform((s>.5).astype(np.uint8),2,5); h=34*np.sqrt(np.clip(1-(1-np.clip(d/44,0,1))**2,0,1))
    F=[((470,404),(476,450),(462,500),9,9),((500,402),(516,450),(508,500),10,10),((526,412),(550,456),(556,500),9,9)]
    for a,b,c,am,w in F: h=fold(h,(a,b,c),am,w)
    c=lit(h,HAB,1.1,1.0,.62,.3,.09,.45+.55*sm(396,424,Y)); L=paint(c,s,MID,131)
    for i,(a,b,c_,am,w) in enumerate(F): ink(L,(a,b,c_),1.8,op=.7,seed=i)
    ink(L,[(438,482),(436,446),(452,402),(486,392),(524,404),(560,446),(586,482)],2.8,seed=9); ink(L,[(454,410),(486,400),(522,411)],3,'#7c1b27',.9,10)
    return L
def hand(kind):
    h=np.full((H,W),-99,np.float32); back=None; front=[]
    w=(486,404)
    h=np.maximum(h,capsule(w,(484,376),15,17,-3,0))
    if kind=='pen':
        h=np.maximum(h,capsule((478,366),(496,362),19,18,0,0))
        for i,(y,x) in enumerate(((333,448),(348,444),(363,447),(377,454))): h=fing(h,[(502,y+5),(474,y-2),(x,y+3),(x+13,y+7)],8.4-.4*i,10-2*i)
        h=fing(h,[(502,366),(490,338),(468,320)],8.0,15)
        back=quill((452,392),66,196,1)
    elif kind=='wave':
        h=np.maximum(h,capsule((476,362),(498,360),20,19,0,0))
        for b,a,l in(((464,350),114,52),((478,344),100,63),((492,344),86,60),((505,350),72,48)):
            a=np.deg2rad(a); h=fing(h,[b,(b[0]+np.cos(a)*l*.5,b[1]-np.sin(a)*l*.5),(b[0]+np.cos(a+.08)*l,b[1]-np.sin(a+.08)*l)],6.6,3)
        h=fing(h,[(470,378),(450,362),(438,344)],8,5)
    elif kind=='point':
        h=np.maximum(h,capsule((478,368),(498,364),20,18,0,0))
        h=fing(h,[(468,352),(463,318),(465,278)],7.4,6)
        for i,(x,y) in enumerate(((484,342),(499,345),(512,352))): h=fing(h,[(x+2,y+14),(x,y-4),(x-3,y+12),(x-3,y+22)],8.4,9-2*i)
        h=fing(h,[(504,384),(486,372),(470,364)],8.4,14)
    elif kind=='fear':
        h=np.maximum(h,capsule((476,366),(496,362),19,18,0,0))
        for p in([(462,354),(440,338),(426,318)],[(474,346),(462,318),(446,296)],[(490,344),(488,312),(476,290)],[(503,350),(512,322),(506,300)]): h=fing(h,p,6.6,4)
        h=fing(h,[(466,376),(444,370),(426,358)],7.8,5)
    L=np.zeros((H*K,W*K,4),np.float32)
    if back is not None: over(L,back)
    over(L,hand_paint(h,{'pen':141,'wave':142,'point':143,'fear':144}[kind])); return L

# ---------- W CIENIU: okulary i podbrodek ----------
def rough(m,seed,a=1.6):
    n1,n2=noise(seed,2.2,(H*K,W*K))*a,noise(seed+1,2.2,(H*K,W*K))*a; yy,xx=np.mgrid[0:H*K,0:W*K].astype(np.float32)
    return cv2.remap(m,xx+n1.astype(np.float32),yy+n2.astype(np.float32),cv2.INTER_LINEAR)
def glasses(mood):
    L=np.zeros((H*K,W*K,4),np.float32); cx=(286,346); cy=196; R=25 if mood!='scared' else 27
    XX,YY=X,Y
    for i,x in enumerate(cx):
        r=np.hypot(XX-x,(YY-cy)*1.04); lens=sm(R-1,R-3,r); lx,ly=(XX-x)/R,(YY-cy)/R
        if mood=='smile': g=lens*sm(0,.16,-(ly-.10-.75*lx*lx)+.12)*sm(.02,.2,.98-np.hypot(lx,ly))*sm(-.16,.0,(ly+.62-.55*lx*lx)+.0)
        elif mood=='impatient': s=1 if i==0 else -1; g=lens*sm(0,.12,ly-.08-.20*lx*s)
        elif mood=='scared': g=lens*sm(.95,.8,np.hypot(lx,ly))
        else: g=lens*sm(.0,.14,.42-ly-.35*lx)*sm(.95,.84,np.hypot(lx,ly))
        shade=np.clip(.80-.34*lx-.46*ly+.10*noise(180+i,3),0,1); col=ramp(np.clip(shade,0,1),[(0,'#24382c'),(.45,'#5f7f66'),(.8,'#a9bca2'),(1,'#d8d6c2')] if mood!='scared' else [(0,'#3d6348'),(.5,'#8fb592'),(1,'#e4ecd6')])
        # szprosy okna odbite w szkle
        bar=np.maximum(np.exp(-((lx-.18+.12*ly)/.06)**4),np.exp(-((ly+.05-.1*lx)/.05)**4)) if mood in('neutral','scared') else 0*lx
        g=g*(1-.72*bar)
        P=paint(col,(g>.5).astype(np.float32),[(18,7,4,.85,0),(10,4,3,.8,0)],160+i,jit=.08,edge=.6,under=.5)
        gl=up(blur(g,7))*.30; L[...,:3]+=gl[...,None]*rgb('#7fae86')
        dk=up(lens*.55); L[...,:3]*=1-dk[...,None]*0; over(L,P)
        t=np.linspace(0,2*np.pi,14); c=[(x+R*np.cos(a+2.2),cy+R*.97*np.sin(a+2.2)) for a in t]
        ink(L,c,2.0,'#3b3139',.95,170+i,False); ink(L,c[:6],1.5,'#94827d',.8,172+i)
    ink(L,[(311,194),(316,189),(321,194)],2.2,'#7b6a70',.95,175,False)
    ink(L,[(261,192),(250,188)],1.8,'#4b3f49',.9,176); ink(L,[(371,192),(382,188)],1.8,'#4b3f49',.9,177)
    return L
def chin(open_=0,wid=1.,smile=0):
    """dolny zarys twarzy wylaniajacy sie z cienia: zuchwa, wypukly podbrodek, przerwa warg"""
    o=open_; f=np.sqrt(np.clip(1-((X-316)/(41*wid**.4))**2-((Y-212)/(78+o))**2,0,1))*44
    b=np.sqrt(np.clip(1-((X-316)/17)**2-((Y-(274+o))/14)**2,0,1))*(5.5-2.5*smile); h=blur(f+b,1.8)
    li=np.exp(-((Y-(249+.25*o+(-.010 if not smile else -.016)*(X-316)**2))/2.3)**2)*sm(17*wid,9*wid,np.abs(X-316)); lo=np.exp(-((Y-(259+.85*o-.006*(X-316)**2))/2.6)**2)*sm(13*wid,7*wid,np.abs(X-316))
    h=h+2.4*li+2.8*lo
    n=normals(h,1.); v=(.05+1.02*lam(n,(-.35,.62,.55))**1.45)*sm(218,268,Y)*(f>1)  # recenzja: jasniejsze usta, zeby bylo widac mowienie
    gap=np.exp(-((Y-(254.5+.55*o-(.007+.022*smile)*(X-316)**2))/(1.5+.62*o))**2)*sm(16*wid+4*smile,11*wid+3*smile,np.abs(X-316)); gap=gap if o==0 else np.exp(-(((X-316)/(13.5*wid))**2+((Y-(254.5+.52*o))/(1.6+.62*o))**2)**1.8)  # otwarte usta: owal
    li=li*(1-gap); lo=lo*(1-gap); v=v*(1-.97*gap)
    a=sm(.05,.20,v)*.92; c=ramp(v,SKIN)*np.array([1.06,.93,.97]); c=c*(1-(.62*np.clip(li+lo,0,1))[...,None]*np.array([.15,1,.8])); L=paint(np.clip(c,0,1),(v>.05).astype(np.float32),[(24,8,5,.7,0),(13,5,4,.7,0)],180,jit=.07,edge=.4,under=.6)
    return L*up(blur(a,1.5))[...,None].clip(0,1)

# ---------- SKLADANIE ----------
def grade(c,mood):
    c=c.copy()
    c=c*.90*(.94+.12*c.mean(-1,keepdims=True)/.35).clip(.94,1.14)
    if mood=='impatient': c*=np.array([1.04,.95,.95])
    if mood=='scared': c*=np.array([.93,1.06,.98])
    if mood=='smile': c*=np.array([1.06,1.01,.98])
    g=c.mean(-1,keepdims=True); c=g+(c-g)*.93
    c*=(1+.035*PAPER[...,None]); return np.clip(c,0,1)
PAPER=noise(77,.8,(H*K,W*K))*.6+noise(78,2.0,(H*K,W*K))*.5
POSE={ # kaptur: obrot, dx, dy, skala y | okulary dx,dy,obrot | dlon
 'neutral':dict(a=0,dx=0,dy=0,sy=1,g=(0,0,0),hand='pen'),
 'smile':dict(a=7,dx=-4,dy=2,sy=1,g=(0,2,0),hand='wave',ch=dict(smile=1)),
 'impatient':dict(a=-4,dx=3,dy=13,sy=.95,g=(-2,17,-3),hand='point',ch=dict(open_=0,wid=.82)),
 'scared':dict(a=-3,dx=5,dy=-9,sy=1.03,g=(3,-2,-11),hand='fear',ch=dict(open_=9,wid=.8)),
}
LY={}
def lay(k,f,*a,**kw):
    if k not in LY:   # pamiec warstw na dysku (kasowana po pracy)
        import inspect,hashlib,os
        src=inspect.getsource(f)+repr((a,sorted(kw.items())))+(inspect.getsource(hand_paint) if f in(hand,binder) else '')+str((HO,HI,HAB,SKIN))+open('farba.py').read()
        p='_c_%s_%s.npy'%(k,hashlib.md5(src.encode()).hexdigest()[:8])
        if not os.path.exists(p): np.save(p,f(*a,**kw).astype(np.float16))
        LY[k]=np.load(p).astype(np.float32)
    return LY[k]
def shadow(dst,layer,dx,dy,s,op):
    a=blur(move(layer,0,dx=dx,dy=dy)[...,3],s*K)*op; dst[...,:3]*=1-a[...,None]
def compose(mood,talk=0,bob=0,handrot=0):
    p=POSE[mood]; c=lay('bg',background)[...,:3].copy()
    B=lay('body',body); shadow(c,B,0,-4,9,.55); over(c,B)
    H_=move(lay('hood',hood),p['a'],(322,318),p['dx'],p['dy']+bob,1,p['sy'])
    shadow(c,H_,5,12,8,.72)
    HL=lay('hood',hood).copy(); ck=dict(p.get('ch',{})); 
    if talk: ck=[None,dict(open_=5),dict(open_=11,wid=.95),dict(open_=8,wid=.62)][talk]
    over(HL,chin(**ck)); G=move(lay('g_'+mood,glasses,mood),p['g'][2],(316,196),p['g'][0],p['g'][1]); 
    inn=rough(up(poly(HI)),3)[...,None]; HL=over(HL,G*np.clip(inn*1.2,0,1))
    over(c,move(HL,p['a'],(322,318),p['dx'],p['dy']+bob,1,p['sy']))
    cw=lay('cowl',cowl); shadow(c,cw,0,-5,5,.55); shadow(c,cw,2,8,7,.6); over(c,cw)
    bd=move(lay('badge',badge),.6*p['a']*.4,(322,312),0,0); shadow(c,bd,3,4,3,.6); over(c,bd)
    bn=move(lay('binder',binder),0,dx=-34,dy=16); shadow(c,bn,4,3,5,.6); over(c,bn)
    if mood=='scared': q=move(lay('fly',quill,(560,330),118,150,7),0,dx=0,dy=0); over(c,q)
    hd=move(lay('h_'+p['hand'],hand,p['hand']),handrot,(488,410)); shadow(c,hd,4,4,5,.5); over(c,hd); over(c,lay('sl',sleeve))
    return cv2.resize(grade(c,mood),(W,H),interpolation=cv2.INTER_AREA)
def save(p,a): cv2.imwrite(p,(np.clip(a,0,1)[...,::-1]*255+.5).astype(np.uint8))
if __name__=='__main__':
    only=sys.argv[1:] ; R={}
    for m in POSE: 
        if not only or m in only: R[m]=compose(m); save(OUT+f'hr_a_{m}.png',R[m])
    if only: sys.exit()
    T=[R['neutral'],compose('neutral',1,.5,1.2),compose('neutral',2,1.5,2.2),compose('neutral',3,1,1)]
    save(OUT+'hr_a_talk.png',np.hstack(T)); save(OUT+'hr_a_thumb.png',cv2.resize(R['neutral'][24:324,120:520],(160,120),interpolation=cv2.INTER_AREA))
    ref=cv2.imread(REF)[...,::-1].astype(np.float32)/255; S=np.full((1500,1310,3),.11,np.float32)
    for i,m in enumerate(('neutral','smile','impatient','scared')): y,x=10+490*(i//2),10+650*(i%2); S[y:y+480,x:x+640]=R[m]
    for i,t in enumerate(T): S[1000:1200,10+277*i:277+277*i]=cv2.resize(t,(267,200),interpolation=cv2.INTER_AREA)
    S[1000:1120,1125:1285]=cv2.imread(OUT+'hr_a_thumb.png')[...,::-1]/255.
    S[1210:1490,10:374]=cv2.resize(ref,(364,280),interpolation=cv2.INTER_AREA); S[1210:1490,384:757]=cv2.resize(R['neutral'],(373,280),interpolation=cv2.INTER_AREA)
    a=cv2.imread('/home/user/borrowed-time/assets/sprites/characters/screen/char_screen_penitent.png')[...,::-1]/255.
    S[1210:1490,767:1300]=cv2.resize(a[100:920,400:1960][:, :1560],(533,280),interpolation=cv2.INTER_AREA)
    save('../podglad.png',S)
