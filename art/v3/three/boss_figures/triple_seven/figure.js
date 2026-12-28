// Boss 7 – Potrójna Siódemka (hazardzista z automatem w piersi, ilustracja autora 7): bryła i pozy w stylu małych demonów.
// Jednostka = 32 px taśmy, stopy y=0, x w prawo, z do widza. Farba: ../../bossy/kit/toy.py + look_toy.json.
// Mat: 1 płaszcz, 2 mrok twarzy, 3 szpony, 4 żelazo, 5 bębny (żar A), 6 cyfry, 7 oczy (żar B), 8 czerwień, 9 skóra, 10 kapelusz,
// 11 mosiądz, 12 nogawki.
export const VIEW = { px: 64, pitch: .12, reach: [2.3, 1.5], body: [-6, 0, 5, 11] };
const wide = [-7.75, -.125, 7.75, 11];
export const TAPES = [
  { name: 'idle', frames: 10, fps: 7, loop: true, view: wide },
  { name: 'walk', frames: 20, fps: 10.41, loop: true, px_s: 35, view: wide },
  { name: 'attack', frames: 12, fps: 10, loop: true, view: [-7.75, -.125, 8.25, 11], hit: 7 },
  { name: 'hit', frames: 5, fps: 12, loop: false, view: wide, hit: 0 },
  { name: 'die', frames: 16, fps: 10, loop: false, view: [-8, -.125, 8.4375, 10.875], durations: [1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 1, 1, 1, 1, 1], hit: 8 },
];
const NC = 13;
export const GLSL = `
uniform vec2 uShift; uniform float uLean,uYaw,uRip,uRipA,uTrail,uFlare,uLever,uBlur,uDis,uHatR; uniform vec3 uReel,uHat,uHead,uFist,uElb,uShR;
uniform vec3 uArm[3],uFing[20],uLegA[3],uLegB[3]; uniform vec4 uChip[${NC}];
const float GY=.17;
vec3 body(vec3 p){vec2 q=p.xy-uShift-vec2(0.,3.4); float c=cos(uLean),s=sin(uLean); p.xy=vec2(q.x*c-q.y*s,q.x*s+q.y*c)+vec2(0.,3.4);
 c=cos(uYaw);s=sin(uYaw); p.xz=vec2(p.x*c-p.z*s,p.x*s+p.z*c); return p;}
float box(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
float seg(vec2 p,vec2 a,vec2 b){vec2 q=p-a,d=b-a; return length(q-d*clamp(dot(q,d)/dot(d,d),0.,1.));}
// poły płaszcza od pasa do ziemi, rozchylone z przodu
vec2 skirt(vec3 p){
 float t=clamp((4.7-p.y+uShift.y)/4.5,0.,1.2); vec2 q=p.xz-vec2(uShift.x*(1.-t*.7)-uTrail*t*t,-.15); float a=atan(q.x,q.y);
 float f=sin(a*7.+.9+sin(uRip)*.25)*.6+sin(a*12.-t*2.+uRip)*.25;
 float r=mix(1.7,2.95,pow(t,1.2))*(1.+(.02+.075*t)*f)+uFlare*t*t+uRipA*t*t*sin(a*2.+uRip); float l=length(q*vec2(1.,1.12));
 float d=(abs(l-r)-.17)*.6; float open=.50+.42*t; d=smax(d,(open-abs(a))*l*.6,.12);
 float hem=GY+.12+.85*pow(abs(sin(a*2.6+.5)),3.)+.25*vn(vec2(a*5.,3.)); d=max(d,max((hem-p.y)*.55,p.y-uShift.y-5.2));
 return vec2(d,l<r-.02?8.:1.);
}
vec2 sash(vec3 p){
 float t=clamp((4.4-p.y+uShift.y)/3.,0.,1.); vec3 q=p-vec3(uShift.x*(1.-t*.6)+.1-uTrail*t*.5+.12*t*sin(uRip-1.),0.,1.55+.12*sin(t*3.)); float w=.58+.24*t+.03*sin(p.y*5.);
 float hem=uShift.y+1.35+.45*abs(sin(q.x*3.6+.4)); q.z+=.07*cos(q.x*7.); return vec2(max(max(abs(q.x)-w,abs(q.z)-.13),max(hem-p.y,p.y-uShift.y-4.0))*.75,8.);
}
vec2 leg(vec3 p,vec3 h,vec3 k,vec3 f){
 float bd=min(cap(p,h,k,.9,.9),cap(p,k,f,.9,1.4)); if(bd>.8)return vec2(bd,12.);
 float d=smin(cap(p,h,k,.82,.66),cap(p,k,f+vec3(0,.7,-.1),.64,.56),.25); d+=.03*sin(p.y*7.+p.x*3.); vec2 r=vec2(d,12.);
 vec3 q=p-f; float s=sign(f.x-uShift.x+.001)*.18; q.xz*=rot(s);
 float b=smin(ell(q-vec3(0,.42,.45),vec3(.72,.58,1.02)),cap(q,vec3(0,.5,-.1),vec3(0,1.05,-.1),.62,.66),.25); b=smax(b,-q.y,.08);
 r=U(r,vec2(b,4.)); r=U(r,vec2(torY(q-vec3(0,1.12,-.1),.62,.15),11.)); r=U(r,vec2(box(q-vec3(0,.10,.42),vec3(.78,.11,1.08),.08),2.)); return r;
}
vec2 torso(vec3 p){
 float w=.045*sin(p.y*3.1+p.x*2.2+vn(p.xy*1.1)*4.)+.03*sin(p.x*5.-p.y*2.);
 float d=smin(ell(p-vec3(0,5.9,-.1),vec3(2.25,2.3,1.45)),cap(p,vec3(-1.9,7.15,-.15),vec3(1.9,7.15,-.15),.95,.95),.5);
 d=smin(d,cap(p,vec3(0,5.,-.1),vec3(0,3.7,-.1),1.65,1.7),.4); vec2 r=vec2((d+w)*.85,1.);
 // naramienniki: krótka peleryna z postrzępionym brzegiem
 for(int i=0;i<2;i++){float s=i==0?-1.:1.; vec3 q=p-vec3(s*2.25,7.35,-.05); float a=atan(q.z,q.x); float hem=-.55-.45*abs(sin(a*2.5+.6)); q.xy*=rot(s*.35);
  float e=ell(q,vec3(1.38,1.12,1.42)); e=smax(e,-ell(q+vec3(0,.35,0),vec3(1.2,1.0,1.24)),.05); e=max(e,(hem-q.y)*.7); r=U(r,vec2((e+w*.7)*.8,1.));}
 // kołnierz: rozchylony stożek, w środku czerwony
 {float t=(p.y-7.35)/1.45; vec2 q=p.xz-vec2(0,-.05); float a=atan(q.x,q.y),l=length(q),R=mix(1.05,1.75,t)+.05*sin(a*6.); float e=(abs(l-R)-.13)*.75;
  e=max(e,max((7.1-p.y),(p.y-8.45-.35*smoothstep(1.,2.6,abs(a))+.15*sin(a*7.))*.7)); e=smax(e,(.62-abs(a))*l*.7,.1); r=U(r,vec2(e,l<R-.02?8.:1.));}
 return r;
}
float seven(vec2 q){float d=min(seg(q,vec2(-.27,.44),vec2(.27,.44)),min(seg(q,vec2(.27,.44),vec2(-.04,-.02)),seg(q,vec2(-.04,-.02),vec2(-.12,-.50)))); return min(d,seg(q,vec2(-.27,.44),vec2(-.27,.30)))-.125;}
vec2 slot(vec3 p0){
 vec3 p=p0-vec3(.18,6.16,1.42); float bd=box(p-vec3(0,-.4,0),vec3(2.2,2.6,1.3),.1); if(bd>.8)return vec2(bd,4.);
 float hole=box(p-vec3(0,0,1.0),vec3(1.62,.92,.8),.08);
 float d=box(p,vec3(2.0,1.36,.72),.16); d=smax(d,-hole,.06); vec2 r=vec2(d,4.);
 float fr=max(box(p-vec3(0,0,.72),vec3(1.84,1.14,.13),.08),-hole); r=U(r,vec2(fr,11.));                  // mosiężna rama okna
 float ar=box(p-vec3(0,1.42+.10*cos(p.x*1.6),.22),vec3(2.12,.17,.72),.1); ar=min(ar,box(p-vec3(0,-1.42,.22),vec3(2.12,.17,.72),.1)); r=U(r,vec2(ar,11.));
 for(int i=0;i<2;i++){float s=i==0?-1.:1.; r=U(r,vec2(box(p-vec3(s*.54,0,.62),vec3(.085,1.0,.12),.04),11.)); r=U(r,vec2(min(length(p-vec3(s*1.9,1.0,.72)),length(p-vec3(s*1.9,-1.0,.72)))-.15,4.));}
 float cy=max(length(p.yz-vec2(0,-1.02))-1.5,abs(p.x)-1.66); if(cy<.05){                                     // bębny: walec o osi x
  float k=clamp(floor((p.x+1.62)/1.08),0.,2.),x=p.x+1.62-k*1.08-.54, o=k<.5?uReel.x:(k<1.5?uReel.y:uReel.z);
  float v=atan(p.y,p.z+1.02)*1.5; float per=1.9; v=mod(v+o*per+per*.5,per)-per*.5; v=clamp(v,-per,per);
  bool dig=uBlur>.5?(abs(x)<.30&&fract(v*1.05+.2*k+x*.4)>.42):seven(vec2(x,v))<0.; r=U(r,vec2(cy,dig?6.:5.));} else r=U(r,vec2(cy,5.));
 vec3 q=p-vec3(0,-1.98,.12); float tr=box(q,vec3(.98,.46,.62),.12); float in_=box(q-vec3(0,.02,.6),vec3(.68,.22,.42),.06); r=U(r,vec2(smax(tr,-in_,.05),4.)); r=U(r,vec2(max(box(q-vec3(0,0,.56),vec3(.84,.36,.10),.06),-in_),11.));
 r=U(r,vec2(box(q-vec3(0,0,.12),vec3(.66,.2,.12),.02),5.)); return r;
}
vec2 head(vec3 p0){
 vec3 p=p0-vec3(.10,8.55,.25)-uHead; float bd=length(p-vec3(0,.7,0))-3.4; if(bd>1.)return vec2(bd,10.);
 vec2 r=vec2(smin(ell(p,vec3(1.08,1.02,.95)),cap(p,vec3(0,-.5,-.2),vec3(0,-1.3,-.3),.7,.8),.3),2.);
 for(int i=0;i<3;i++){float k=float(i)-1.; vec3 q=p-vec3(k*.62+.03,-.02-.10*k,.92-.17*abs(k)); q.xy*=rot(.12); r=U(r,vec2((abs(q.x)*1.4+abs(q.y)*.85+abs(q.z)*1.-.34)*.5,7.));}
 vec3 h=p-vec3(0,.72,-.05)-uHat; h.xy*=rot(-.16+uHatR); float l=length(h.xz*vec2(1.,1.12)); h.y-=.085*h.x*h.x*(1.-.35*step(0.,h.x))+.05*h.z*h.z;
 float br=max(l-2.12-.05*sin(atan(h.x,h.z)*5.),abs(h.y)-.13)*.8; br=smax(l-2.12,abs(h.y)-.13,.1)*.8; vec2 k=vec2(br,10.);
 vec3 c=h; float cr=cone(c,1.18,.94,1.42); cr=smax(cr,-ell(c-vec3(0,1.62,.1),vec3(.36,.42,1.2)),.25); cr=smax(cr,-ell(c-vec3(.0,1.35,1.18),vec3(.42,.5,.22)),.12); k=U(k,vec2(cr,10.));
 k=U(k,vec2(cone(c-vec3(0,.10,0),1.25,1.19,.36),8.)); k=U(k,vec2(box(c-vec3(.35,.28,1.2),vec3(.24,.23,.12),.04),11.));
 return U(r,k);
}
vec2 armL(vec3 p){
 vec3 s=uArm[0],e=uArm[1],w=uArm[2]; float bd=min(min(cap(p,s,e,1.2,1.2),cap(p,e,w,1.3,1.2)),length(p-w)-2.6); if(bd>.9)return vec2(bd,1.);
 vec3 m=mix(e,w,.42); float f=.05*sin((p.x+p.y)*4.+vn(p.xy*1.3)*4.); float d=smin(cap(p,s,e,.86,.84),cap(p,e,m,.84,1.02),.3)+f;
 vec3 u=normalize(w-e); d=smax(d,dot(p-m,u)-.05+.30*sin(p.x*4.6+p.y*2.)*.6,.1); vec2 r=vec2(d*.75,1.);
 float in_=cap(p,e,m+u*.05,.60,.80); r=U(r,vec2(max(in_,dot(p-m,u)-.02),8.));
 float h=smin(cap(p,e,w,.44,.46),ell(p-w-u*.25,vec3(.74,.74,.62)),.25); float cl=9.;
 for(int i=0;i<5;i++){vec3 a=uFing[i*4],b=uFing[i*4+1],c=uFing[i*4+2],g=uFing[i*4+3]; h=smin(h,min(cap(p,a,b,.27,.25),cap(p,b,c,.27,.21)),.07); cl=min(cl,cap(p,c,g,.215,.05));}
 r=U(r,vec2(h,9.)); return U(r,vec2(cl,3.));
}
vec2 armR(vec3 p){
 vec3 s=uShR,e=uElb,w=uFist; float bd=min(cap(p,s,e,1.2,1.2),length(p-w)-3.6); if(bd>.9)return vec2(bd,1.); vec3 u=normalize(w-e),m=w-u*.62;
 float f=.05*sin((p.x-p.y)*4.+vn(p.xy*1.3+7.)*4.); vec2 r=vec2((smin(cap(p,s,e,.86,.84),smax(cap(p,e,m,.84,.88),dot(p-m,u),.1),.3)+f)*.8,1.);
 r=U(r,vec2(max(cap(p,e,m+u*.2,.7,.76),dot(p-m,u)-.24),8.));
 vec3 q=p-w; q.xy*=rot(uLever); float h=ell(q,vec3(.66,.62,.60)); h=smin(h,cap(p,m,w,.42,.46),.2);
 for(int i=0;i<4;i++){float y=.42-.28*float(i); h=smin(h,cap(q,vec3(-.42,y,.40),vec3(.40,y-.02,.50),.175,.165),.05);} r=U(r,vec2(h,9.));
 r=U(r,vec2(cap(q,vec3(0,-1.0,.12),vec3(0,2.1,.0),.17,.17),4.)); r=U(r,vec2(min(cyl(q-vec3(0,1.98,0),.34,.15),min(cyl(q-vec3(0,.86,.05),.29,.12),length(q-vec3(0,-1.05,.12))-.29)),11.));
 return U(r,vec2(length(q-vec3(0,2.60,0))-.64,8.));
}
vec2 chips(vec3 p){
 vec2 r=vec2(9.,8.); for(int i=0;i<${NC};i++){vec4 c=uChip[i]; if(c.y<-5.)continue; vec3 q=p-c.xyz; float l=length(q); if(l-.45>r.x)continue; if(l>1.2){r.x=min(r.x,l-.5);continue;}
  vec3 n=normalize(vec3(.75*cos(c.w),.35,.35+.9*abs(sin(c.w)))),a=normalize(cross(n,vec3(0,1,.1))),b=cross(n,a); float h=dot(q,n),x=dot(q,a),y=dot(q,b),rr=length(vec2(x,y)); float d=max(rr-.40,abs(h)-.10);
  bool nt=rr>.25&&fract(atan(y,x)*.6366+.25)<.42; r=U(r,vec2(d*.9,nt||rr<.13?3.:8.));} return r;
}
vec2 map(vec3 p0){
 if(p0.z>3.6)return vec2(p0.z-2.95,0.); if(p0.z<-3.6)return vec2(60.,0.);                  // poza postacią: szybki koniec promienia
 vec3 p=body(p0); vec2 r=skirt(p0); r=U(r,sash(p0));
 r=U(r,leg(p0,uLegA[0],uLegA[1],uLegA[2])); r=U(r,leg(p0,uLegB[0],uLegB[1],uLegB[2]));
 r=U(r,torso(p)); r=U(r,slot(p)); r=U(r,head(p)); r=U(r,armL(p0)); r=U(r,armR(p0));
 if(uDis>0.){float n=.62*vn(p0.xy*1.7+3.)+.38*vn(p0.xy*4.1+p0.z*.4); r.x=smax(r.x,(uDis*(1.1+.12*p0.y)-.02-n)*.35,.03);}
 r=U(r,chips(p0)); r.x=max(r.x,GY-p0.y); return r;
}
vec2 emit(vec3 p0,float m){
 if(m>4.5&&m<5.5){vec3 p=body(p0)-vec3(.18,6.16,1.42); float x=mod(p.x+1.62,1.08)-.54; if(p.y<-1.2)return vec2(.5,0.); return vec2(.74-.34*smoothstep(.35,.95,abs(p.y))-.12*smoothstep(.30,.5,abs(x)),0.);}
 if(m>5.5&&m<6.5)return vec2(.08,0.); if(m>6.5&&m<7.5)return vec2(0.,.78); return vec2(0.);
}`;
export const uniforms = (T) => { const v = (n) => ({ value: Array.from({ length: n }, () => new T.Vector3()) }), o = { uArm: v(3), uFing: v(20), uLegA: v(3), uLegB: v(3), uShift: { value: [0, 0] }, uChip: { value: new Array(NC * 4).fill(0) } };
  for (const k of ['uReel', 'uHat', 'uHead', 'uFist', 'uElb', 'uShR']) o[k] = { value: [0, 0, 0] };
  for (const k of ['uLean', 'uYaw', 'uRip', 'uRipA', 'uTrail', 'uFlare', 'uLever', 'uBlur', 'uDis', 'uHatR']) o[k] = { value: 0 }; return o; };
const TAU = Math.PI * 2, { sin, cos, abs, max, min, PI } = Math, D = PI / 180, GY = .17;
const add = (a, b, k = 1) => a.map((x, i) => x + b[i] * k), norm = (a) => { const l = Math.hypot(...a) || 1; return a.map((x) => x / l); }, cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const cl = (x, a = 0, b = 1) => min(b, max(a, x)), ss = (a, b, x) => { const t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const keys = (k, x) => { let i = 0; while (i < k.length - 1 && x >= k[i + 1][0]) i++; if (i === k.length - 1) return k[i][1]; if (x <= k[0][0]) return k[0][1]; return k[i][1] + (k[i + 1][1] - k[i][1]) * ss(k[i][0], k[i + 1][0], x); };
export const LOOP = 82.4 / (.819 * 32);                       // droga na pętlę marszu (px ekranu -> jednostki)
function foot(u) { const S = .56, half = LOOP * S / 2; u = ((u % 1) + 1) % 1; if (u < S) return [half - LOOP * u, 0]; const t = (u - S) / (1 - S); return [-half + 2 * half * t * t * (3 - 2 * t), .78 * sin(PI * t ** .8)]; }
// kąty w stopniach, reszta w jednostkach; claw = przesunięcie nadgarstka, curl = zgięcie szponów, lev = pięść z dźwignią
const REST = () => ({ sh: 0, bob: 0, lean: 0, yaw: 0, rip: 0, ripA: .06, trail: 0, flare: 0, lever: -4, blur: 0, dis: 0, hatR: 0, hat: [0, 0, 0], head: [0, 0, 0], reel: [0, 0, 0],
  claw: [0, 0, 0], elb: [0, 0, 0], lev: [0, 0, 0], curl: .42, spread: 1, fa: [-1.12, 0], fb: [1.12, 0], za: .15, zb: .15, glow: 1, eyes: 1, burst: -1, fall: 0 });
function state(name, i, u) {
  const p = REST(), a = u * TAU, K = (...k) => keys(k, i);
  if (name === 'idle') {
    p.bob = .09 * sin(a); p.sh = .05 * sin(a - .6); p.yaw = 2 * sin(a); p.claw = [.06 * sin(a - .9), .16 * sin(a - .9), 0]; p.elb = [0, .08 * sin(a - .6), 0]; p.curl += .14 * sin(a - 1.6);
    p.hatR = 1.5 * sin(a - 1); p.hat[1] = .03 * sin(a - .7); p.lever += 3 * sin(a - .5); p.lev[1] = .08 * sin(a - .5); p.glow = 1 + .12 * sin(a * 2); p.rip = a;
  } else if (name === 'walk') {                                 // kolebie się: cały ciężar na nogę, kapelusz i szpony z opóźnieniem
    const A = foot(u), B = foot(u + .5); p.fa = [A[0] - .42, A[1]]; p.fb = [B[0] + .42, B[1]]; p.za = .05; p.zb = .45;
    p.bob = -.24 * abs(cos(a + .15)) ** 1.6 + .02; p.sh = .30 * sin(a + .35); p.lean = 2.4 + 3.6 * sin(a + .2); p.yaw = 9 * cos(a + .1);
    p.claw = [.42 * cos(a - .5), .26 * cos(a - 1.1), 0]; p.elb = [.2 * cos(a - .4), .12 * cos(a - .8), 0]; p.curl += .2 * cos(a - 1.2);
    p.head = [.08 * sin(a - .2), .04 * cos(2 * a - .8), 0]; p.hatR = 3.5 * sin(a - .9); p.hat[1] = .05 * cos(2 * a - 1.4); p.lever += -8 * cos(a - .35); p.lev = [.12 * cos(a), .13 * cos(2 * a - .5), 0];
    p.reel = [3 * u, 4 * u, 5 * u]; p.glow = .95 + .12 * cos(2 * a); p.rip = a; p.ripA = .13; p.trail = .35;
  } else if (name === 'attack') {                               // zamach – szarpnięcie dźwigni w dół – 777 i wyrzut żetonów – powrót
    p.lever = K([0, -4], [2, -18], [5, -34], [6, 22], [7, 98], [8, 104], [9.5, 74], [12, -4]); p.lev = [K([0, 0], [5, -.3], [7, -.45], [9, -.3], [12, 0]), K([0, 0], [5, .95], [7, -.9], [9, -.6], [12, 0]), 0];
    p.lean = K([0, 0], [5, -7], [7, 9], [8, 7.5], [12, 0]); p.sh = K([0, 0], [5, -.32], [7, .42], [9, .25], [12, 0]); p.yaw = K([0, 0], [5, -12], [7, 11], [9, 7], [12, 0]); p.bob = K([0, 0], [5, -.12], [7, -.42], [8, -.3], [12, 0]);
    p.claw = [K([0, 0], [5, .35], [7, -.55], [9, -.3], [12, 0]), K([0, 0], [5, -.7], [7, 1.9], [8, 1.7], [12, 0]), 0]; p.elb = [0, K([0, 0], [5, -.25], [7, .7], [12, 0]), 0]; p.curl = K([0, .42], [5, .85], [7, .02], [9, .1], [12, .42]); p.spread = K([0, 1], [7, 1.35], [12, 1]);
    p.hatR = K([0, 0], [5, 4], [7, -8], [8, 5], [10, -2], [12, 0]); p.hat[1] = K([0, 0], [6, 0], [7, .34], [8, .15], [9, 0]);
    const r = [0, .6, 1.35, 2.25, 3.3, 4.4, 5.6, 7, 7, 7, 7, 7][i]; p.reel = [r, r, r]; p.blur = i > 1 && i < 7 ? 1 : 0; p.glow = [1, .9, .85, .9, 1, 1.12, 1.25, 1.75, 1.5, 1.3, 1.15, 1.05][i]; p.eyes = [1, 1, 1.05, 1.1, 1.15, 1.2, 1.25, 1.4, 1.3, 1.2, 1.1, 1][i];
    p.burst = i >= 7 ? i - 5.6 : -1; p.rip = a; p.ripA = K([0, .06], [7, .28], [12, .06]);
  } else if (name === 'hit') {
    const k = [1, .8, .45, .2, .05][i], s = [1, -.4, .5, -.2, 0][i];
    p.lean = -11 * k; p.sh = -.45 * k; p.bob = -.62 * k; p.yaw = -12 * k; p.hatR = 11 * s; p.hat = [-.15 * k, .5 * k * (i ? .8 : .6), 0]; p.head = [-.16 * k, 0, 0];
    p.claw = [.1 * k, 1.5 * k, 0]; p.elb = [0, .5 * k, 0]; p.curl = .42 - .4 * k; p.spread = 1 + .35 * k; p.lever = -4 - 24 * k; p.lev = [.1 * k, .35 * k, 0];
    p.glow = [1.6, .5, 1.25, .75, 1][i]; p.eyes = [.35, .6, .85, 1, 1][i]; p.reel = [.10 * k, -.08 * k, .16 * k]; p.rip = i; p.ripA = .06 + .14 * k;
  } else {                                                       // śmierć: szarpnięcie, bębny gasną po kolei, pada na kolana, kapelusz opada ostatni, rozsypuje się od góry
    const k = K([1, 0], [3, .10], [8, 1], [16, 1]); p.fall = k;
    p.bob = -.15 - 3.15 * k + (i === 9 ? .10 : 0); p.lean = K([0, -11], [2, -7], [6, 9], [8, 7], [16, 6]); p.sh = K([0, -.4], [3, .1], [7, .3], [16, .3]); p.yaw = K([0, -11], [4, 8], [16, 6]);
    p.fa = [-1.12 - .55 * k, 0]; p.fb = [1.12 + .55 * k, 0]; p.flare = 1.0 * k;
    p.claw = [K([0, .1], [4, .2], [8, -.5]), K([0, 1.5], [4, 1.0], [8, -.15], [16, -.15]), 0]; p.elb = [0, K([0, .5], [4, .3], [8, -.2]), 0]; p.curl = K([0, .02], [4, .7], [8, .25]);
    p.lever = K([0, -26], [3, -10], [6, 34], [8, 84], [9, 74], [10, 80]); p.lev = [K([3, 0], [8, -.25]), K([0, .35], [3, 0], [8, -.3]), 0];
    p.head = [K([3, 0], [8, .2]), K([3, 0], [8, -.28]), K([3, 0], [8, .3])]; p.hatR = K([0, 11], [3, -8], [6, 16], [9, -10], [10, -5]); p.hat = [K([3, 0], [9, .28]), K([0, .3], [3, .5], [6, 1.3], [8, .6], [9, 0], [10, .1], [11, 0]), 0];
    p.reel = [min(i, 3) * .7, min(i, 5) * .7, min(i, 7) * .7].map((x) => x + .9 * k); p.blur = i > 0 && i < 6 ? 1 : 0; p.glow = [1.6, .5, 1.4, .4, 1.1, .35, .8, .2, .45, .08, 0, 0, 0, 0, 0, 0][i]; p.eyes = [.5, 1.2, 1.1, 1, .9, .7, .55, .4, .2, .1, 0, 0, 0, 0, 0, 0][i];
    p.dis = [0, 0, 0, 0, 0, 0, 0, 0, 0, .08, .20, .32, .44, .55, .66, .76][i]; p.rip = i * .5; p.ripA = .1;
  }
  return p;
}
const HOVER = [[-4.7, 9.6, -.6], [-4.7, .95, 1.2], [5.9, 8.6, -.8], [6.1, 3.9, -.8], [4.6, 1.3, 1.2]];
export function pose(U, name, u, i) {
  const q = state(name, i, u), L = q.lean * D, Y = q.yaw * D;
  const W = (v) => { let [x, y, z] = v; [x, z] = [x * cos(Y) + z * sin(Y), -x * sin(Y) + z * cos(Y)]; y -= 3.4; return [x * cos(L) + y * sin(L) + q.sh, -x * sin(L) + y * cos(L) + 3.4 + q.bob, z]; };
  const set = (k, v) => U[k].value = v; set('uShift', [q.sh, q.bob]); set('uLean', L); set('uYaw', Y); set('uRip', q.rip); set('uRipA', q.ripA); set('uTrail', q.trail); set('uFlare', q.flare); set('uLever', q.lever * D); set('uBlur', q.blur); set('uDis', q.dis);
  set('uHatR', q.hatR * D); set('uHat', q.hat); set('uHead', q.head); set('uReel', q.reel);
  // nogi: biodra z ciała, stopy na posadzce, kolano wypada w przód
  for (const [n, f, z, s] of [['uLegA', q.fa, q.za, -1], ['uLegB', q.fb, q.zb, 1]]) { const h = W([s * .82, 3.7, 0]), t = [f[0], GY + f[1], z], m = [(h[0] + t[0]) / 2 + s * (.12 + .5 * q.fall), max((h[1] + t[1] + .7) / 2, GY + .8), z + .45 + f[1] * .5 + q.fall * .5]; [h, m, t].forEach((v, k) => U[n].value[k].set(...v)); }
  // ręce: nadgarstek nie schodzi pod posadzkę
  const s = W([-2.55, 7.2, .1]), e = add(W([-4.0, 6.0, .55]), q.elb), w = add(W([-4.75, 4.35, 1.1]), q.claw); w[1] = max(w[1], GY + 1.0); e[1] = max(e[1], GY + 1.5); [s, e, w].forEach((v, k) => U.uArm.value[k].set(...v));
  const sr = W([2.55, 7.1, .1]), er = add(W([3.45, 5.35, .5]), q.lev, .35), f = add(W([4.05, 6.25, 1.35]), q.lev); f[1] = max(f[1], GY + .75); er[1] = max(er[1], GY + 1.0); set('uShR', sr); set('uElb', er); set('uFist', f);
  const d = norm(add(norm(add(w, e, -1)), [-.25, -.15, .15])), side = norm(cross(d, [0, .25, 1])), dn = [.75, -.35, .45], o0 = add(w, d, .55);
  for (let j = 0; j < 5; j++) { const th = j === 4, o = th ? -1.25 : (j - 1.5) * .40; let dir = norm(add(d, side, -o * q.spread)), at = add(add(o0, side, th ? .35 : -(j - 1.5) * .34), d, th ? -.35 : 0); U.uFing.value[j * 4].set(...at);
    [th ? .45 : .62, th ? .42 : .56, th ? .55 : .80].forEach((l, k) => { dir = norm(add(dir, dn, q.curl * (k + .3) * .75)); at = add(at, dir, l); at[1] = max(at[1], GY + .12); U.uFing.value[j * 4 + k + 1].set(...at); }); }
  // żetony: pięć wisi wokół postaci i obraca się raz na pętlę, osiem wylatuje z podajnika po 777
  const C = [], slow = name === 'hit' || name === 'die' ? .08 * min(i, 4) : u;
  for (let j = 0; j < 5; j++) { const H = HOVER[j], t = slow * TAU + j * 1.9, dead = name === 'die' ? ss(2, 8, i) : 0; let y = H[1] + .16 * sin(t); y += (GY + .42 - y) * dead * dead; if (name === 'die' && i >= 12 + j % 4) y = -9; C.push(H[0] + .10 * cos(t), y, H[2], t + dead * 2); }
  for (let j = 0; j < 8; j++) { if (q.burst < 0) { C.push(0, -9, 0, 0); continue; } const t = q.burst * .16, sd = j % 2 ? 1 : -1, vx = sd * (6 + 2.2 * (j >> 1)), vy = 1.5 + 1.9 * ((j * 3) % 4), y = 3.7 + vy * t - 13 * t * t; C.push(.2 + vx * t, y < GY + .3 ? -9 : y, 2.2 + .2 * (j % 3), j + q.burst * 1.4); }
  set('uChip', C);
  U.uLightA.value.set(...W([.12, 6.0, 3.1])); U.uLightB.value.set(...W([.1, 8.75, 1.9]));
  const T = TAPES.find((t) => t.name === name); (T.info ??= [])[i] = { glow: [q.glow, q.eyes] }; return q;
}
{ const V = class { set() {} }, fake = uniforms({ Vector3: V }); fake.uLightA = fake.uLightB = { value: new V() }; for (const t of TAPES) for (let i = 0; i < t.frames; i++) pose(fake, t.name, i / t.frames, i); }
