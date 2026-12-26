import sys; import numpy as np
from PIL import Image,ImageDraw
SC='/tmp/claude-0/s/944135267093/scratchpad/automat_lewa/'; O='/home/user/borrowed-time/assets/sprites/v3/roj/reel_left_pipes_b'; K=SC+'reel_left_pipes_b/'
pan=Image.open(SC+'panel_bazowy.png').convert('RGB'); a=Image.open(O+'.png'); b=pan.copy(); b.paste(a,(0,0),a)
im=Image.new('RGB',(1940,1080),(27,26,29)); im.paste(pan,(0,0)); im.paste(b,(530,0))
for (x,y,w,h),p in(((8,455,130,165),(1070,0)),((95,572,150,120),(1470,0)),((225,565,170,50),(1470,380)),((400,480,119,110),(1070,520))): im.paste(b.crop((x,y,x+w,y+h)).resize((w*3,h*3),0),p)
d=ImageDraw.Draw(im)
def sw(img,box,y):
    c=np.array(img.crop(box).convert('RGBA')).reshape(-1,4); c=c[c[:,3]==255][:,:3]; u,n=np.unique(c,axis=0,return_counts=True); o=np.argsort(-n)[:12]; x=1500
    for j in o: w=max(3,int(420*n[j]/n.sum())); d.rectangle((x,y,x+w-1,y+50),fill=tuple(int(q) for q in u[j])); x+=w
sw(pan,(422,494,466,578),800); sw(Image.open(K+'metal.png'),(0,0,519,1080),860)
d.text((1500,785),'obudowa wajchy (gora) / metal nakladki (dol)',fill=(200,200,200)); im.save(K+'podglad.png')
b.crop((0,420,519,700)).resize((1038,560),0).save(K+'srodek.png')
A=[np.array(Image.open(O+s+'.png')) for s in('_spin','_win')]; F=[]
for t in A:
    for rep in range(3 if t is A[0] else 1):
        for i in range(6): f=pan.copy(); q=Image.fromarray(t[:,i*519:i*519+519]); f.paste(q,(0,0),q); F.append(f.crop((0,420,260,700)).resize((780,840),0))
F[0].save(K+'podglad.gif',save_all=True,append_images=F[1:],duration=125,loop=0)
s=Image.new('RGB',(6*330,2*420))
for r,o in((0,0),(1,18)):
    for i in range(6): s.paste(F[o+i].crop((0,120,450,660)).resize((330,396),0),(i*330,r*420))
s.save(K+'klatki.png')
