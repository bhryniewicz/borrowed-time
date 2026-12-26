import cv2, numpy as np, os
from PIL import Image, ImageDraw, ImageFont
R='/home/user/borrowed-time/'; A=R+'assets/sprites/v3/roj/'; S='/tmp/claude-0/s/944135267093/scratchpad/'
C=lambda n:Image.open(A+'tut_point_c_'+n+'.png').convert('RGBA')
def fr(n,i,w): a=C(n); return a.crop((i*w,0,i*w+w,a.height))
def put(d,s,x,y,clip=None):
    t=Image.new('RGBA',d.size); t.paste(s,(int(x),int(y)))
    if clip: m=Image.new('RGBA',d.size); m.paste(t.crop(clip),clip[:2]); t=m
    d.alpha_composite(t)
def arm(d,strip,i,tip,ang,clip=None,flip=False,anchor=(60,163)):
    """cala reka z kadrem gestu na poczatku; kotwica = opuszka"""
    h=C('hand'); f=fr(strip,i,560) if strip else None
    if f: h=h.copy(); h.paste(f,(0,0))
    big=Image.new('RGBA',(2400,2400)); big.paste(h,(1200-anchor[0],1200-anchor[1])); 
    if flip: big=big.transpose(Image.FLIP_LEFT_RIGHT)
    big=big.rotate(ang,Image.BICUBIC).resize((1872,1872),Image.LANCZOS); put(d,big,tip[0]-936,tip[1]-936,clip)
def fit(im,w,h): return im.resize((w,h),Image.LANCZOS)
def nine(im,w,h,L,T,Rr,B):
    o=Image.new('RGBA',(w,h)); W,H=im.size; xs=[(0,L,0,L),(L,W-Rr,L,w-Rr),(W-Rr,W,w-Rr,w)]; ys=[(0,T,0,T),(T,H-B,T,h-B),(H-B,H,h-B,h)]
    for a,b,c,d in xs:
        for e,f,g,k in ys: o.paste(im.crop((a,e,b,f)).resize((d-c,k-g),Image.BILINEAR),(c,g))
    return o
def F(n,s): 
    import glob
    g=[p for p in glob.glob(R+'assets/fonts/**/*',recursive=True) if n in p.lower() and p.endswith(('ttf','otf'))]; return ImageFont.truetype(g[0],s)
base=Image.open(S+'automat_fx/_scalenie/uderzenie__pull.png').convert('RGBA')
PAN=(0,0,1402,1080)
def scene(kind):
    g=base.copy(); dim=np.array(g).astype(np.float32); yy,xx=np.mgrid[0:1080,0:1920]
    cx,cy,rx,ry=(706,490,150,140) if kind=='trap' else (1660,640,200,110)
    k=1-.42*np.clip((np.hypot((xx-cx)/rx,(yy-cy)/ry)-.8)/.9,0,1); dim[...,:3]*=k[...,None]; g=Image.fromarray(dim.astype(np.uint8))
    if kind=='trap':
        put(g,fit(fr("ring",9,300),232,214),598,385); arm(g,'tap',4,(826,506),-26,PAN)
    else:
        put(g,fit(fr('ring_w',9,560),300,112),1510,584); arm(g,None,0,(1802,662),-34)
    n=nine(C('note'),390,230,52,44,124,104); put(g,n,14,560); d=ImageDraw.Draw(g)
    try: f=F('special',22) 
    except Exception: f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf',19)
    t='Pułapki pracują same,\nmy mamy opróżnić salę.' if kind=='trap' else 'To czas piętra.\nSchodzi także w przerwie.'
    d.text((62,612),t,(40,24,30),f,spacing=5)
    p=Image.open(S+'samouczek/hr2/hr_a/out/hr_a_neutral.png').convert('RGBA').resize((300,225)); put(g,p,30,810)
    if kind=='trap': put(g,fit(fr('check_paper',7,132),119,101),14+390-72-59,560+230-62-50)
    return g
def sheet():
    o=Image.new('RGBA',(1920,1600),(27,26,29,255)); y=0
    for n,s in(('tap',560),('stamp',560)): a=C(n); a=a.resize((1920,int(a.height*1920/a.width)),Image.LANCZOS); put(o,a,0,y); y+=140
    for n in('ring','ring_s','ring_w'): a=C(n); k=min(1,1900/a.width); a=a.resize((int(a.width*k),int(a.height*k)),Image.LANCZOS); put(o,a,10,y); y+=a.height+10
    a=C('check'); put(o,a.resize((a.width*3//2,a.height*3//2),Image.LANCZOS),10,y); y+=180
    put(o,C('arrow'),10,y); put(o,C('note'),260,y); put(o,nine(C('note'),360,190,52,44,124,104),720,y); put(o,nine(C('note'),640,260,52,44,124,104),1120,y); return o.crop((0,0,1920,y+270))
def press():
    fs=[]
    for i,(st,ck) in enumerate(((2,None),(4,None),(6,2),(7,7))):
        g=base.crop((560,360,1040,760)); q=Image.new('RGBA',(1920,1080)); put(q,fit(fr("ring",9,300),232,214),38,25)
        if ck is not None: put(q,fit(fr('check',ck,132),103,87),250-51,262-43)
        h=Image.new('RGBA',(1000,400)); H=C('hand'); H.paste(fr('stamp',st,560),(0,0)); H=H.resize((780,312),Image.LANCZOS); put(q,H,int(250-184*.78),int(262-357*.78)); g.alpha_composite(q.crop((0,0,480,400))); fs.append(g)
    o=Image.new('RGBA',(1920,400)); [o.paste(f,(480*i,0)) for i,f in enumerate(fs)]; return o
a,b,c=scene('trap'),scene('clock'),sheet(); o=Image.new('RGB',(1920,2560+c.height)); o.paste(a.convert('RGB'),(0,0)); o.paste(b.convert('RGB'),(0,1080)); o.paste(c.convert('RGB'),(0,2560))
e=press(); o.paste(e.convert('RGB'),(0,2160)); D=S+'samouczek/wgrze/tut_point_c/'; o.save(D+'podglad.png')
