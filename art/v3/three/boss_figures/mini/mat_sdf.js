// Matowa bryła mini-bossa (mat_b2, narzędzie: ../_mat/sdf.py): te same pozy i kości co figure.js, bez żeber, pierścieni na rogach i drobnych zębów,
// grubsze pazury. Części: 1 tułów, 2–3 ręce, 4–5 nogi, 6 głowa, 7–8 rogi, 9 oczy, 10 paszcza i oczodoły, 11 zęby, 12 błona, 13 palce skrzydła,
// 14 pas, 15–16 przepaska, 17 ogon, 18 klamra, 19–22 pazury, 23 kałuża, 24 krople, 30–39 palce dłoni.
export const MAT = `
float skin(vec3 p){
 vec3 q=uMC*(p-uC),r=uMP*(p-uP),m=vec3(abs(q.x),q.yz); float bd=length((p-(uC+uP)*.5)*vec3(1.,.8,1.))-2.7; if(bd>.8)return bd;
 float d=ell(q,vec3(1.55,1.25,1.05)); d=smin(d,cap(p,uC,uP,1.12,.92),.45); d=smin(d,ell(r,vec3(1.12,.78,.86)),.3);
 d=smin(d,cap(m,vec3(.25,1.05,-.05),vec3(1.45,.72,0.),.55,.62),.3); d=smin(d,ell(m-vec3(1.25,-.55,-.05),vec3(.45,.95,.62)),.25);
 d=smin(d,ell(m-vec3(.76,.20,.84),vec3(.76,.58,.56)),.04); d=smax(d,-cap(m,vec3(0.,.60,1.42),vec3(0.,-1.9,1.25),.15,.11),.05);
 for(int i=0;i<2;i++)d=smin(d,ell(m-vec3(.37,-.72-.60*float(i),1.00-.05*float(i)),vec3(.36,.31,.34)),.02);
 return d;
}
float arm(vec3 p,int o){
 vec3 S=uArm[o],E=uArm[o+1],W=uArm[o+2]; float bd=min(length(p-(S+E)*.5)-1.7,length(p-(E+W)*.5)-1.6); if(bd>.7)return bd; vec3 f=vec3(0.,0.,1.);
 float d=ell(p-S-vec3(0.,.08,.05),vec3(.86)); d=smin(d,cap(p,S,E,.58,.46),.05); d=smin(d,cap(p,mix(S,E,.45)+f*.24,mix(S,E,.80)+f*.26,.42,.34),.03);
 d=smin(d,cap(p,E,mix(E,W,.40),.47,.64),.06); return smin(d,cap(p,mix(E,W,.40),W,.62,.38),.14);
}
vec2 hand(vec3 p,int o,int g,float c0){
 vec3 W=uArm[o+2]; float bd=length(p-(W+uFing[g+5])*.5)-1.5; if(bd>.7)return vec2(bd,c0); vec2 r=vec2(smin(length(p-W)-.38,ell(p-mix(W,uFing[g+5],.55),vec3(.50,.50,.48)),.2),c0); float c=9.;
 for(int i=0;i<5;i++){vec3 a=uFing[g+i*4],b=uFing[g+i*4+1],e=uFing[g+i*4+2],k=uFing[g+i*4+3]; float d=smin(r.x,min(cap(p,a,b,.24,.225),cap(p,b,e,.23,.20)),.04); if(d<r.x-.0001)r=vec2(d,28.+c0+float(g)*.2+float(i)); c=min(c,cap(p,e,k+(k-e)*.15,.19,.05));}
 return U(r,vec2(c,17.+c0));
}
vec2 leg(vec3 p,int o,int s,float c0){
 vec3 H=uLeg[o],K=uLeg[o+1],A=uLeg[o+2],F=uFoot[s]; float bd=min(length(p-(H+K)*.5)-1.6,length(p-(K+A)*.5)-1.85); if(bd>.7)return vec2(bd,c0);
 float d=cap(p,H,K,.88,.58); d=smin(d,cap(p,mix(H,K,.25)+vec3(.12,0.,.28),mix(H,K,.80)+vec3(.06,0.,.24),.54,.42),.05); d=smin(d,length(p-K-vec3(.05,.02,.20))-.46,.03);
 d=smin(d,cap(p,K,mix(K,A,.38),.48,.62),.05); d=smin(d,cap(p,mix(K,A,.38),A,.60,.38),.12); vec3 T=A+F,sd=normalize(cross(F,vec3(0.,1.,0.))); d=smin(d,cap(p,A+vec3(0.,-.10,0.),T,.44,.36),.12); float c=9.;
 for(int i=0;i<3;i++){vec3 a=T+sd*(float(i)-1.)*.36,b=a+normalize(F)*.30+sd*(float(i)-1.)*.08+vec3(0.,-.06,0.); d=smin(d,cap(p,a,b,.27,.23),.05); c=min(c,cap(p,b,b+normalize(F)*.44+vec3(0.,-.10,0.),.20,.07));}
 return U(vec2(d,c0),vec2(c,17.+c0));
}
vec2 head(vec3 p0){
 vec3 p=(uMH*(p0-uH))/1.12,m=vec3(abs(p.x),p.yz); float bd=length(p-vec3(0.,.7,0.))-2.7; if(bd>.7)return vec2(bd,6.);
 float d=ell(p-vec3(0.,.12,-.12),vec3(.86,.80,.86)); d=smin(d,ell(m-vec3(.50,-.10,.42),vec3(.36,.30,.36)),.12); d=smin(d,ell(p-vec3(0.,-.52,.38),vec3(.80,.52,.64)),.10);
 d=smin(d,cap(p,vec3(0.,.10,.72),vec3(0.,-.14,.90),.14,.20),.08); float so=ell(m-vec3(.38,.11,.80),vec3(.33,.22,.36)); d=smax(d,-so,.03); d=smin(d,cap(m,vec3(.10,.25,.88),vec3(.76,.54,.50),.18,.17),.05);
 float mo=ell(p-vec3(0.,-.55,.92),vec3(.62,.29,.58)); d=smax(d,-mo,.02); vec2 r=vec2(d,(so<.035||mo<.035)?10.:6.); float ey=smax(ell(m-vec3(.38,.07,.70),vec3(.30,.20,.19)),(m.y-.10-.42*(m.x-.34))*.9,.02); r=U(r,vec2(ey,9.));
 float t=min(cap(m,vec3(.17,-.28,1.02),vec3(.17,-.50,1.06),.12,.06),cap(m,vec3(.50,-.80,.80),vec3(.52,-.42,.94),.14,.05)); r=U(r,vec2(t,11.));
 vec2 e=vec2(smin(cap(m,vec3(.72,.02,-.1),vec3(1.12,.10,-.35),.21,.05),d,.05),6.); if(e.x<r.x)r=e;
 vec3 h[6]=vec3[6](vec3(.52,.55,-.05),vec3(1.08,.62,-.02),vec3(1.55,1.02,.02),vec3(1.50,1.50,.05),vec3(1.20,1.88,.0),vec3(1.32,2.27,-.06)); float w[6]=float[6](.40,.37,.31,.25,.18,.05),n=9.;
 for(int i=0;i<5;i++)n=smin(n,cap(m,h[i],h[i+1],w[i],w[i+1]),.10); r=U(r,vec2(n*.9,p.x<0.?7.:8.)); r.x*=1.12; return r;
}
float poly(vec2 p,vec2 v[11]){float d=dot(p-v[0],p-v[0]),s=1.; for(int i=0,j=10;i<11;j=i,i++){vec2 e=v[j]-v[i],w=p-v[i],b=w-e*clamp(dot(w,e)/dot(e,e),0.,1.); d=min(d,dot(b,b)); bvec3 c=bvec3(p.y>=v[i].y,p.y<v[j].y,e.x*w.y>e.y*w.x); if(all(c)||all(not(c)))s=-s;} return s*sqrt(d);}
vec2 wing(vec3 p){
 vec3 q=uMW*(p-uW); float bd=length(q-vec3(-1.6,-.6,0.))-3.9; if(bd>.6)return vec2(bd,12.); q.z+=.10*(q.x+1.6)*(q.x+1.6)-.2; q.x-=uSkew*q.y;
 vec2 v[11]=vec2[11](vec2(.2,-.1),vec2(-.80,2.05),vec2(-1.75,1.35),vec2(-2.60,.05),vec2(-3.10,-1.6),vec2(-3.15,-3.5),vec2(-2.45,-1.95),vec2(-1.95,-2.75),vec2(-1.45,-1.45),vec2(-.85,-1.9),vec2(.1,-1.1));
 float d=max(poly(q.xy,v),abs(q.z)-.07)*.8,b=cap(q,vec3(.2,-.1,0.),vec3(-.80,2.05,0.),.26,.20); b=min(b,cap(q,vec3(-.80,2.05,0.),vec3(-.98,2.36,0.),.18,.05));
 for(int i=1;i<5;i++)b=min(b,cap(q,vec3(v[i],0.),vec3(v[i+1],0.),.215-.032*float(i),.183-.032*float(i)));
 b=min(b,cap(q,vec3(-.80,2.05,0.),vec3(-1.62,-.2,.05),.15,.13)); b=min(b,cap(q,vec3(-1.62,-.2,.05),vec3(-1.95,-2.75,0.),.13,.07)); return U(vec2(d,12.),vec2(b*.9,13.));
}
float cloth(vec3 p,vec3 a,vec3 b,float w0,float w1,float ph){
 p.xy*=rot(uRoll);a.xy*=rot(uRoll);b.xy*=rot(uRoll); float L=length(b-a),bd=length(p-(a+b)*.5)-L*.5-.9; if(bd>.6)return bd; float t=dot(p-a,b-a)/dot(b-a,b-a); vec3 c=mix(a,b,t)+vec3(.10*sin(t*4.+ph)*t,0.,0.);
 float x=p.x-c.x,w=mix(w0,w1,clamp(t,0.,1.))*(1.-smoothstep(.72,1.02,t+.06*sin(x*7.))),z=p.z-c.z+.10*sin(x*7.+t*1.2+ph); return max(max(abs(x)-w,abs(z)-.11),max((t-1.)*L,-t*L))*.55;
}
vec2 red(vec3 p){
 vec3 r=uMP*(p-uP); float e=(length(vec2(r.x/1.20,(r.z-.02)/.98))-1.)*.95; vec2 d=vec2(max(abs(e)-.12,abs(r.y-.28-.10*r.x*r.x)-.23)*.8,14.); d=U(d,vec2(cloth(p,uCloth[0],uCloth[1]+vec3(0.,0.,.30),.52,.36,0.),15.)); d=U(d,vec2(cloth(p,uCloth[2],uCloth[3]+vec3(0.,0.,.30),.38,.26,1.7),16.));
 float t=9.; for(int i=0;i<8;i++)t=smin(t,cap(p,uTail[i],uTail[i+1],.35-.030*float(i),.35-.030*float(i+1)),.05); d=U(d,vec2(t,17.));
 vec3 k=r-vec3(.10,.24,1.10); return U(d,vec2(max(length(k.xy)-.31,abs(k.z)-.15),18.));
}
vec2 map(vec3 p){
 if(p.z>4.2)return vec2(p.z-3.9,1.); if(p.z<-3.6)return vec2(30.,1.);
 vec2 r=vec2(skin(p),1.); r=U(r,vec2(arm(p,0),2.)); r=U(r,vec2(arm(p,3),3.)); r=U(r,hand(p,0,0,2.)); r=U(r,hand(p,3,20,3.)); r=U(r,leg(p,0,0,4.)); r=U(r,leg(p,3,1,5.)); r=U(r,red(p)); r=U(r,wing(p)); r=U(r,head(p));
 if(uFade>0.){float n=vn(p.xy*1.35+7.)*.8+vn(p.xy*3.1+p.z*.3)*.2; r.x=max(r.x,(uFade-n)*.45);}
 r.x=max(r.x,uFloor-(p.y*.995-p.z*.0998)); if(uPool>0.)r=U(r,vec2(ell(p-vec3(.3,.30,-.3),vec3(3.1*uPool,.24,1.1*uPool))*.7,23.));
 float dr=9.; for(int i=0;i<16;i++)if(uDrop[i].w>0.)dr=min(dr,length(p-uDrop[i].xyz)-uDrop[i].w*1.2); return U(r,vec2(dr,24.));
}
vec2 seg(vec3 p,vec3 a,vec3 b,vec3 c){vec3 u=normalize(b-a),v=normalize(c-b),w=p-b; if(length(p-(a+b)*.5)<length(p-(b+c)*.5))v=u; return vec2(dot(w,normalize(cross(v,vec3(.01,0.,1.)))),dot(w,v));}
vec2 spocz(vec3 p,float c){
 if(c==2.||c==19.||(c>29.5&&c<34.5))return seg(p,uArm[0],uArm[1],uArm[2])+20.; if(c==3.||c==20.||c>34.5)return seg(p,uArm[3],uArm[4],uArm[5])+40.; if(c==4.||c==21.)return seg(p,uLeg[0],uLeg[1],uLeg[2])+60.; if(c==5.||c==22.)return seg(p,uLeg[3],uLeg[4],uLeg[5])+80.;
 if(c>5.5&&c<11.5)return (uMH*(p-uH)).xy+100.; if(c==12.||c==13.)return (uMW*(p-uW)).xy+120.; if(c>13.5&&c<18.5)return (uMP*(p-uP)).xy; if(c>22.5)return p.xy; return (uMC*(p-uC)).xy; }`;
