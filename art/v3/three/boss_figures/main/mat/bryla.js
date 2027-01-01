// Matowa bryła głównego bossa: te same pozy (../figure.js) i ten sam obrys, ale gładko – bez fałdek, słojów i drobnicy.
// `map` zwraca (odległość, kod): kod = 400·część + 20·podczęść + materiał; reszta 20 = materiał (numery jak w ../figure.js, 14 = żar rozpadu).
import { GLSL as OLD } from '../figure.js';
const cut = (name) => { const s = OLD.search(new RegExp(`^(vec2|float) ${name}\\(`, 'm')), line = OLD.slice(s, OLD.indexOf('\n', s)); return '\n' + (line.endsWith('}') ? line : OLD.slice(s, OLD.indexOf('\n}', s) + 2)); };
const TAIL = `float tail(vec3 p){float d=9.,bd=length(p-vec3(-3.6,2.0,-.9))-3.4; if(bd>1.)return bd; for(int i=0;i<6;i++){float a=.36-.04*float(i); d=smin(d,cap(p,uTail[i],uTail[i+1],a,a-.04),.12);}
 vec3 t=uTail[6],u=normalize(t-uTail[5]); vec3 q=p-t; float g=dot(q,u); return min(d,max(length(q-u*g)-mix(.46,.0,clamp((g+.1)/.85,0.,1.)),max(-g-.12,g-.85))*.7);}`;
const head = OLD.slice(0, OLD.indexOf('float tooth(')) + ['tooth', 'box', 'seg2'].map(cut).join('') + `
` + TAIL;
export const GLSL = head + `
vec2 robe(vec3 p){
 float t=clamp((5.6-p.y)/5.5,0.,1.1),cx=-uTrail*pow(t,1.8)+.10*sin(t*3.-uPh)*t*uSway;
 vec2 q=p.xz-vec2(cx,0.); float a=atan(q.x,q.y);
 float f=sin(a*6.+.35*sin(uPh)), w=smoothstep(.25,.7,abs(a));
 float r=mix(1.22,2.55,pow(max(t-.22,0.)/.78,1.05))*(1.+(.005+.075*t)*f*w);
 float b=(length(q*vec2(1.,1.2))-r)*.7; if(b>1.)return vec2(b,1.);
 float hem=.20+.36*tooth(a*1.6+.2+.05*sin(uPh))+uFlat*1.5*tooth(a*1.35+.2);
 b=smax(b,p.y-5.9,.4); vec2 s=vec2(q.x,p.y);
 vec2 res=vec2(smax(b,(hem-p.y)*.7,.06),1.);
 if(q.y>0.){
  if(p.y<3.7){float hw=mix(.60,1.0,t); float d=max(b-.13,(abs(s.x)-hw)*.9); d=max(d,(.26+.20*tooth(s.x*.9+.5)-p.y)*.7);
   res=U(res,vec2(d,abs(s.x)>hw-.27?6.:7.));}
  else {float d=max(max(b-.12,abs(s.x)-.62),p.y-5.1); res=U(res,vec2(d,6.));}
 }
 return U(res,vec2(max(b-.22,abs(p.y-3.55)-.31),4.));
}
vec2 buckle(vec3 p){
 vec3 q=p-vec3(0.,3.55,1.62); float R=length(q.xy); if(length(q)>1.8)return vec2(length(q)-.8,7.);
 vec2 r=vec2(torZ(q,.58,.20),7.); r=U(r,vec2(max(R-.54,abs(q.z)-.05),2.));
 float m=min(box(q-vec3(0.,.19,.10),vec3(.32,.11,.09),.02),box(q-vec3(0.,-.06,.10),vec3(.11,.32,.09),.02)); return U(r,vec2(m,6.));
}
float cape(vec3 p){
 float t=clamp((6.35-p.y)/2.4,0.,1.2); vec2 q=p.xz; float a=atan(q.x,q.y);
 float r=mix(.75,2.80,pow(t,.50)),d=(length(q*vec2(1.,1.55))-r)*.6; if(d>1.)return d;
 float hem=4.05+.62*tooth(a*1.5+.5+.03*sin(uPh))+.55*exp(-a*a*9.);
 return smax(smax(d,(hem-p.y)*.65,.06),p.y-6.6,.3);
}
vec2 head(vec3 p){
 vec3 q=p-vec3(.10,6.85,.40); float bd=length(q-vec3(0.,.8,0.))-2.9; if(bd>1.)return vec2(bd,11.);
 q.xy*=rot(uNod); q.xz*=rot(-uYaw);
 vec3 h=q; h.x=abs(h.x);
 float d=ell(q,vec3(1.22,1.38,1.20)); d=smin(d,cap(q,vec3(0.,.7,-.1),vec3(0.,1.52,-.35),.55,.12),.5); d=smin(d,cap(q,vec3(0.,-.9,0.),vec3(0.,-1.25,-.1),1.05,1.25),.4);
 float in_=ell(q-vec3(0.,-.10,1.0),vec3(.84,1.08,1.25)); float o=smax(d,-in_,.08); vec2 r=vec2(o*.9,in_<.04?2.:11.);
 vec3 e=h-vec3(.34,.0,.74); e.xy*=rot(-.50); r=U(r,vec2(max(ell(e,vec3(.37,.19,.16)),e.y-.05),h.x==q.x?5.:25.));
 float n=cap(h,vec3(.98,.28,.05),vec3(1.62,.36,.10),.38,.36); n=smin(n,cap(h,vec3(1.62,.36,.10),vec3(1.92,1.05,.12),.36,.29),.12);
 n=smin(n,cap(h,vec3(1.92,1.05,.12),vec3(1.72,1.80,.08),.29,.20),.12); n=smin(n,cap(h,vec3(1.72,1.80,.08),vec3(1.22,2.42,.0),.20,.06),.12);
 return U(r,vec2(n*.9,h.x==q.x?9.:29.));
}
vec2 armR(vec3 p){
 vec3 s=uArm[0],e=uArm[1],w=uArm[2],k=uArm[3]; float bd=min(cap(p,s,e,1.2,1.2),cap(p,e,k,1.2,2.1)); if(bd>.9)return vec2(bd,1.);
 vec3 d=normalize(w-e); vec3 q=p-mix(e,w,.84); float g=dot(q,d),R=length(q-d*g);
 float sl=smin(cap(p,s,e,.80,.68),cap(p,e,w,.64,.80),.3); sl=max(sl,g); sl=max(sl,-max(R-.56,-g-.35));
 vec2 r=vec2(sl*.85,1.); r=U(r,vec2(max(abs(R-.70)-.16,abs(g)-.20)*.95,6.));
 r=U(r,vec2(smin(cap(p,e,w,.32,.35),cap(p,w,k,.40,.52),.12),3.));
 for(int j=0;j<5;j++){int i=j*3; vec3 a=uFing[i+1],b=uFing[i+2],m=mix(a,b,.42); float c=float(j+1)*20.;
  r=U(r,vec2(smin(cap(p,uFing[i],a,.25,.225),cap(p,a,m,.225,.20),.05),3.+c)); r=U(r,vec2(cap(p,m,b,.185,.06),10.+c));}
 return r;
}
vec2 armL(vec3 p){
 float bd=length(p-vec3(-2.1,3.9,1.))-3.1; if(bd>.9)return vec2(bd,1.); vec3 w=uArmL[2],s=uArmL[0],e=uArmL[1];
 float d=smin(cap(p,s,e,.80,.66),cap(p,e,mix(e,w,.82),.62,.72),.3); vec3 c=mix(e,w,.80);
 d=smin(d,cap(p,mix(e,w,.35),c+vec3(-.12,-1.05,-.1),.55,.16),.45); vec2 r=vec2(d*.85,1.);
 vec3 q=p-(w+vec3(.22,1.08,.42)); q.xy*=rot(-.16); q.xz*=rot(-.18);
 r=U(r,vec2(box(q,vec3(.86,1.14,.32),.08),6.+120.)); r=U(r,vec2(box(q-vec3(-.02,.40,.33),vec3(.56,.40,.06),.03),7.+120.));
 r=U(r,vec2(min(box(q-vec3(-.02,.55,.39),vec3(.36,.065,.03),.0),box(q-vec3(-.02,.27,.39),vec3(.36,.065,.03),.0)),2.+120.));
 r=U(r,vec2(smin(cap(p,mix(uArmL[1],w,.7),w,.32,.34),ell(p-(w+vec3(.25,-.12,.45)),vec3(.62,.36,.46)),.2),3.));
 for(int j=0;j<4;j++){float k=float(j); vec3 a=w+vec3(-.20+.32*k,-.02+.03*k,.82),b=a+vec3(.05,.42,.12),g=b+vec3(.05,.34,-.02); r=U(r,vec2(min(cap(p,a,b,.21,.19),cap(p,b,g,.19,.14)),3.+20.*(k+1.)));}
 return r;
}
vec2 wing(vec3 p,int o){
 float z=p.z+1.35; if(abs(z)-.5>1.)return vec2(abs(z)-.5,8.);
 vec2 q=p.xy; int A=o*NP,B=o*NB; float d=dot(q-uWing[A],q-uWing[A]),s=1.;
 for(int i=0,j=NP-1;i<NP;j=i,i++){vec2 e=uWing[A+j]-uWing[A+i],w=q-uWing[A+i],b=w-e*clamp(dot(w,e)/dot(e,e),0.,1.); d=min(d,dot(b,b));
  bvec3 c=bvec3(q.y>=uWing[A+i].y,q.y<uWing[A+j].y,e.x*w.y>e.y*w.x); if(all(c)||all(not(c)))s=-s;}
 float m=s*sqrt(d)-.05,bn=9.;
 for(int i=0;i<10;i++){float ra=i<2?.38-.05*float(i):i<5?.28-.055*float(i-2):i==9?.22:(i%2==1?.20:.165),rb=i<2?.33:i<5?(i==4?.06:.225-.055*float(i-2)):i==9?.06:(i%2==1?.165:.08);
  bn=smin(bn,length(vec2(max(seg2(q,uBone[B+i*2],uBone[B+i*2+1],ra,rb)+ra,0.),z-.12))-ra,.06);}
 return U(vec2(max(m*.9,(abs(z)-.07)*.75),8.),vec2(bn*.85,9.));
}
vec2 boot(vec3 p,vec4 b){
 vec3 q=p-vec3(b.x,b.y,b.w); if(length(q)-1.6>1.)return vec2(length(q)-1.6,3.); q.xy*=rot(b.z); q.xz*=rot(.35);
 float d=smin(ell(q-vec3(.0,.38,.25),vec3(.58,.44,.80)),cap(q,vec3(0.,.4,-.1),vec3(0.,1.4,-.2),.38,.42),.2); vec2 r=vec2(9.,10.);
 for(int i=0;i<3;i++){float k=float(i)-1.; d=smin(d,ell(q-vec3(k*.36,.26,.88),vec3(.22,.25,.30)),.05); r=U(r,vec2(cap(q,vec3(k*.38,.20,1.08),vec3(k*.42,.12,1.42),.165,.07),10.+20.*float(i)));}
 return U(r,vec2(d,q.y>.92?1.:3.));
}
float hood(vec3 p){vec3 q=p-vec3(.10,6.85,.40); q.xy*=rot(uNod); q.xz*=rot(-uYaw); return ell(q-vec3(0.,-.10,1.0),vec3(.84,1.08,1.25));} // wnętrze kaptura – wolne od kołnierza
vec2 P(vec2 a,vec2 b,float id){return a.x<b.x?a:vec2(b.x,b.y+400.*id);}
vec2 map(vec3 p0){
 vec3 g=whole(p0),p=body(g),t=p; t.xz*=rot(-uTurn);
 vec2 r=vec2(99.,1.); float hd=.03-hood(p); vec2 rb=robe(t); rb.x=max(rb.x,hd); r=P(r,rb,1.); r=P(r,buckle(t),2.); r=P(r,vec2(max(cape(t),hd),11.),3.); r=P(r,head(p),4.); r=P(r,armR(p),5.); r=P(r,armL(p),6.); r=P(r,wing(p,0),7.); r=P(r,wing(p,1),8.); r=P(r,vec2(tail(p)-.03,9.),9.);
 vec2 bt=boot(g,uBoot[0]); r=P(r,bt,bt.y==1.?1.:10.); bt=boot(g,uBoot[1]); r=P(r,bt,bt.y==1.?1.:11.);
 float gy=p0.y*cos(uPitch)-p0.z*sin(uPitch);
 r.x=max(r.x/(1.+uFlat),.135-gy);
 if(uAsh>0.){vec2 c=vec2(p0.x,gy); float n=.72*vn(c*.95+7.)+.28*vn(c*1.9+3.)-uAsh*.93-.035*gy; r.x=max(r.x*.8,-n*.45); if(n<.05&&mod(r.y,20.)!=5.)r.y=400.*14.+14.;}
 if(uBlood>0.)for(int i=0;i<8;i++)r=P(r,vec2(cap(p0,uDrop[i].xyz,uDrop[i].xyz-vec3(normalize(uDrop[i].xy-vec2(-.6,5.)),0.)*(.35+.9*uDrop[i].w),uDrop[i].w*1.15,.03),12.),13.);
 return r;
}`;
