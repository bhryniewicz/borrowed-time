"""Kantorki: Siarka – stary render przemalowany pedzlem i tuszem, blat wydobyty z ciemnosci; NIMB – zloto -> zimna stal.
python3 booth.py STARE OUT   (STARE = katalog z deal_hell_booth.png i deal_heaven_booth.png sprzed zmiany)"""
import sys, numpy as np, cv2, farba as f
A,O=sys.argv[1:3]
f.W,f.H,f.K=1400,1080,1; f.Y,f.X=np.mgrid[0:1080,0:1400].astype(np.float32); X,Y=f.X,f.Y; N=lambda s,k:f.noise(s,k,(1080,1400))
src=cv2.imread(A+'/deal_hell_booth.png',-1); al=src[...,3:]; c=src[...,2::-1].astype(np.float32)/255
c=cv2.bilateralFilter(c,9,.12,7); l=c.mean(-1,keepdims=True)
q=np.sqrt(l)*9; q=(np.floor(q)+f.sm(.3,.7,q-np.floor(q)))/9; c=c*(.35+.65*(q*q+.004)/(l+.004)); c=c*1.12+.012
# drewno: sloje i plamy
gr=N(1,1.2); gr=cv2.GaussianBlur(N(2,.6),(0,0),sigmaX=.8,sigmaY=26); gr/=gr.std(); gh=cv2.GaussianBlur(N(3,.6),(0,0),sigmaX=34,sigmaY=.9); gh/=gh.std(); w=(Y<845)
c*=(1+.10*np.clip(np.where(w,gr,gh),-2,2)+.10*np.clip(N(4,26),-2,2))[...,None]; c+=(np.clip(N(5,16),-1.5,1.5)*.012)[...,None]*np.array([.5,.1,.9])
# blat: tylna krawedz, listwa, swiatlo od lampy
pole=1-((np.abs(X-252)<11)&(Y<900)); left=(X>168-0*Y); d=f.sm(844,850,Y)*left*pole
li=(.55+.9*np.exp(-((X-420)/420)**2)); c+=(d*np.exp(-(Y-846)/70)*li*.17)[...,None]*np.array([1,.38,.27]); c+=(np.exp(-((Y-850)/3.2)**2)*left*pole*li*.26)[...,None]*np.array([1,.46,.32])
c*=(1-.62*f.sm(846,852,Y)*np.exp(-np.clip(Y-852,0,999)/20)*f.sm(425,475,X)*f.sm(980,930,X))[...,None]   # cien siedzacego
c=np.clip(c,0,1); L=f.paint(c,np.ones((1080,1400),np.float32),[(90,26,17,.75,0),(52,16,11,.75,0),(30,10,8,.78,.5),(17,6,6,.82,1.3)],11,jit=.06,under=1)[...,:3]
L=L*.8+c*.2
# tusz po krawedziach oryginalu (szczelina ciemniejsza po stronie cienia)
g=cv2.GaussianBlur(l[...,0],(0,0),1.4); e=np.hypot(cv2.Sobel(g,5,1,0),cv2.Sobel(g,5,0,1))/(g+.10); k=np.exp(-.7*(g>cv2.GaussianBlur(g,(0,0),4))); m=f.sm(.16,.42,e*k)*np.clip(.8+.35*N(7,7),0,1); m=cv2.GaussianBlur(m,(0,0),.8)
L*=(1-.80*m)[...,None]; l2=np.zeros((1080,1400,4),np.float32)
for i,(y,x0,x1,ww) in enumerate(((845,168,1290,3.4),(857,170,1285,1.8))):
    xs=np.linspace(x0,x1,12); n=np.random.default_rng(i).normal(0,.8,12); f.ink(l2,[(x,y+v) for x,v in zip(xs,n)],ww,'#0b0508',.9,i,False)
a=l2[...,3:]*(pole*1.)[...,None]; L=L*(1-a)+l2[...,:3]*(pole*1.)[...,None]
gy=L.mean(-1,keepdims=True); L=gy+(L-gy)*.88; L*=(1+.03*N(9,.8))[...,None]
cv2.imwrite(O+'/deal_hell_booth.png',np.dstack([(np.clip(L[...,::-1],0,1)*255+.5).astype(np.uint8),al]))
h=cv2.imread(A+'/deal_heaven_booth.png',-1); b=h[...,:3].astype(np.float32)/255; hsv=cv2.cvtColor(b,cv2.COLOR_BGR2HSV)
z=((hsv[...,0]>14)&(hsv[...,0]<62)&(hsv[...,1]>.12)).astype(np.float32); z=cv2.GaussianBlur(cv2.dilate(z,np.ones((3,3))),(0,0),1.6)[...,None]
v=b.max(-1,keepdims=True); st=v*np.array([1.02,.84,.74],np.float32)*.98; b=b*(1-z)+st*z
cv2.imwrite(O+'/deal_heaven_booth.png',np.dstack([(np.clip(b,0,1)*255+.5).astype(np.uint8),h[...,3]]))
