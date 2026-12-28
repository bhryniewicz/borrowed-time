// Boss główny – figura w sali „jak małe demony” (29.12.2026), wg planszy bosscard_main i medalionu: kaptur z żarzącymi
// oczami, czerwone rogi, skrzydła, peleryna w zęby, jasna stuła z czerwonym lamowaniem, klamra, księga, szponiasta dłoń, ogon.
// Bryła (SDF) i pozy dla ../../bossy/kit/render.mjs. 1 j. = 32 px taśmy, stopy y=0, z do widza, zwrot w prawo.
// Mat: 1 szata, 2 mrok kaptura, 3 skóra, 4 pas i buty, 5 żar (oczy, węgle), 6 czerwień (księga, lamówki), 7 jasna stuła, 8 błona,
// 9 rogi i kości skrzydeł, 10 szpony, 11 peleryna i kaptur, 12 krew.
export const VIEW = { px: 64, pitch: .2, reach: [1.7, 1.0], body: [-8, 0, 8, 9.5] };
const v = (x, y) => [-x, 0, x, y];
export const TAPES = [
  { name: 'idle', frames: 8, fps: 6, loop: true, view: v(10.5, 10.25) },
  { name: 'walk', frames: 12, fps: 7.2, loop: true, view: v(10.5, 10.25) },
  { name: 'attack', frames: 6, fps: 10, loop: true, view: v(11.25, 10.875), durations: [2, 2, 1, 1, 2, 1], hit: 3 },
  { name: 'hit', frames: 3, fps: 12, loop: false, view: v(10.5, 10.25), hit: 0 },
  { name: 'die', frames: 8, fps: 10, loop: false, view: v(13.125, 10.5), durations: [1, 1, 1, 1, 1, 2, 2, 2], hit: 4 },
];
export const GLSL = `
const int NP=22,NB=20;
uniform float uPh,uBob,uLean,uShift,uTrail,uSway,uNod,uYaw,uTurn,uFall,uFlat,uAsh,uBlood,uPool; uniform vec2 uPiv;
uniform vec2 uWing[44],uBone[40]; uniform vec3 uArm[4],uFing[15],uArmL[3],uTail[7]; uniform vec4 uBoot[2],uDrop[8];
vec3 whole(vec3 p){p.y-=.5; p.y*=1.+uFlat; p.xy-=uPiv; p.xy*=rot(uFall); return p;}
vec3 body(vec3 p){p.y-=uBob; float k=clamp(p.y/9.,0.,1.1); p.x-=uLean*k*k+uShift*clamp(p.y/3.5,0.,1.); return p;}
float tooth(float x){return abs(fract(x)-.5)*2.;}
float box(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
vec2 robe(vec3 p){
 float t=clamp((5.6-p.y)/5.5,0.,1.1),cx=-uTrail*pow(t,1.8)+.14*sin(t*4.-uPh)*t*uSway;
 vec2 q=p.xz-vec2(cx,0.); float a=atan(q.x,q.y);
 float f=sin(a*7.+t*1.2+.3*sin(uPh+p.y*.7))*.6+sin(a*12.-t*1.6+1.)*.3, w=smoothstep(.25,.7,abs(a));
 float r=mix(1.22,2.55,pow(max(t-.22,0.)/.78,1.05))*(1.+(.02+.085*t)*f*w);
 float b=(length(q*vec2(1.,1.2))-r)*.7; if(b>1.)return vec2(b,1.);
 float hem=.20+.40*tooth(a*2.4+.2+.05*sin(uPh))+uFlat*1.5*tooth(a*1.35+.2);
 b=smax(b,p.y-5.9,.4); vec2 s=vec2(q.x,p.y);
 vec2 res=vec2(max(b,(hem-p.y)*.7),1.);
 if(q.y>0.){
  if(p.y<3.7){float hw=mix(.58,.98,t); float hs=.22+.34*tooth(s.x*1.35+.25); float d=max(b-.13,(abs(s.x)-hw)*.9); d=max(d,(hs-p.y)*.7);
   res=U(res,vec2(d,abs(s.x)>hw-.24?6.:7.));}
  else {float d=max(max(b-.12,abs(s.x)-.62),p.y-5.1); res=U(res,vec2(d,abs(s.x)<.27?6.:7.));}
 }
 res=U(res,vec2(max(b-.22,abs(p.y-3.55)-.29),4.));
 return res;
}
vec2 buckle(vec3 p){
 vec3 q=p-vec3(0.,3.55,1.62); float R=length(q.xy); if(length(q)>1.8)return vec2(length(q)-.8,7.);
 vec2 r=vec2(torZ(q,.56,.17),7.); r=U(r,vec2(max(R-.52,abs(q.z)-.05),2.));
 float m=min(box(q-vec3(0.,.17,.10),vec3(.30,.085,.09),.02),box(q-vec3(0.,-.05,.10),vec3(.085,.30,.09),.02)); return U(r,vec2(m,6.));
}
float cape(vec3 p){
 float t=clamp((6.35-p.y)/2.4,0.,1.2); vec2 q=p.xz; float a=atan(q.x,q.y);
 float f=sin(a*8.+.5)*.6+sin(a*13.-t*2.)*.3, r=mix(.75,2.80,pow(t,.50))*(1.+(.015+.05*t)*f);
 float d=(length(q*vec2(1.,1.55))-r)*.6; if(d>1.)return d;
 float hem=4.10+.62*tooth(a*2.23+.28+.03*sin(uPh))+.75*exp(-a*a*9.);
 return smax(max(d,(hem-p.y)*.65),p.y-6.6,.3);
}
vec2 head(vec3 p){
 vec3 q=p-vec3(.10,6.85,.40); float bd=length(q-vec3(0.,.8,0.))-2.9; if(bd>1.)return vec2(bd,11.);
 q.xy*=rot(uNod); q.xz*=rot(-uYaw);
 vec3 h=q; h.x=abs(h.x);
 float d=ell(q,vec3(1.22,1.38,1.20)); d=smin(d,cap(q,vec3(0.,.7,-.1),vec3(0.,1.52,-.35),.55,.12),.5); d=smin(d,cap(q,vec3(0.,-.9,0.),vec3(0.,-1.25,-.1),1.05,1.25),.4);
 float in_=ell(q-vec3(0.,-.10,1.0),vec3(.80,1.08,1.25)); float o=smax(d,-in_,.08); vec2 r=vec2(o*.9,in_<.04&&q.z<.92?2.:11.);
 vec3 e=h-vec3(.33,.02,.70); e.xy*=rot(-.50); r=U(r,vec2(ell(e,vec3(.30,.125,.16)),5.));
 vec3 m=q-vec3(0.,-.50,.32); r=U(r,vec2(smin(ell(m,vec3(.34,.42,.42)),ell(m-vec3(0.,-.1,.2),vec3(.24,.26,.32)),.1),13.));
 float n=cap(h,vec3(.98,.28,.05),vec3(1.62,.36,.10),.36,.33); n=smin(n,cap(h,vec3(1.62,.36,.10),vec3(1.92,1.05,.12),.33,.26),.08);
 n=smin(n,cap(h,vec3(1.92,1.05,.12),vec3(1.72,1.80,.08),.26,.17),.08); n=smin(n,cap(h,vec3(1.72,1.80,.08),vec3(1.22,2.42,.0),.17,.03),.08);
 n+=.014*sin((h.y*1.1+h.x*.5)*13.)*smoothstep(1.,1.4,h.x); return U(r,vec2(n*.9,9.));
}
float sleeve(vec3 p,vec3 s,vec3 e,vec3 w,float drape){
 float d=smin(cap(p,s,e,.80,.66),cap(p,e,mix(e,w,.82),.62,.72),.3); vec3 c=mix(e,w,.80);
 d=smin(d,cap(p,mix(e,w,.35),c+vec3(-.12,-drape,-.1),.55,.16),.45);
 d+=.045*sin((p.x*.9+p.y*1.2)*4.2+2.*vn(p.xy*1.2)); return d*.85;
}
vec2 armR(vec3 p){
 vec3 s=uArm[0],e=uArm[1],w=uArm[2],k=uArm[3]; float bd=min(cap(p,s,e,1.2,1.2),cap(p,e,k,1.2,2.1)); if(bd>.9)return vec2(bd,1.);
 vec3 d=normalize(w-e); vec3 q=p-mix(e,w,.84); float g=dot(q,d),R=length(q-d*g);
 float sl=smin(cap(p,s,e,.80,.68),cap(p,e,w,.64,.80),.3)+.045*sin((p.x*.9+p.y*1.2)*4.2+2.*vn(p.xy*1.2)); sl=max(sl,g); sl=max(sl,-max(R-.56,-g-.35));
 vec2 r=vec2(sl*.85,1.); r=U(r,vec2(max(abs(R-.70)-.14,abs(g)-.16)*.95,6.));
 float f=smin(cap(p,e,w,.30,.33),cap(p,w,k,.38,.50),.12),n=9.;
 for(int j=0;j<5;j++){int i=j*3; f=smin(f,cap(p,uFing[i],uFing[i+1],.235,.20),.05); vec3 a=uFing[i+1],b=uFing[i+2],m=mix(a,b,.45); f=smin(f,cap(p,a,m,.21,.18),.03); n=min(n,cap(p,m,b,.175,.03));}
 return U(U(r,vec2(f,3.)),vec2(n,10.));
}
vec2 armL(vec3 p){
 float bd=length(p-vec3(-2.1,3.9,1.))-3.1; if(bd>.9)return vec2(bd,1.); vec3 w=uArmL[2];
 vec2 r=vec2(sleeve(p,uArmL[0],uArmL[1],w,1.05),1.);
 vec3 q=p-(w+vec3(.22,1.08,.42)); q.xy*=rot(-.16); q.xz*=rot(-.18);
 vec2 b=vec2(max(box(q,vec3(.84,1.12,.32),.04),-box(q-vec3(.12,-.1,0.),vec3(.84,1.14,.20),.0)),6.); b=U(b,vec2(box(q-vec3(.02,.0,0.),vec3(.76,1.04,.22),.02),7.));
 b=U(b,vec2(box(q-vec3(-.12,.42,.33),vec3(.52,.36,.05),.02),7.)); b=U(b,vec2(min(box(q-vec3(-.12,.56,.38),vec3(.34,.05,.03),.0),box(q-vec3(-.12,.29,.38),vec3(.34,.05,.03),.0)),2.)); r=U(r,b);
 float f=smin(cap(p,mix(uArmL[1],w,.7),w,.32,.34),ell(p-(w+vec3(.25,-.12,.45)),vec3(.62,.36,.46)),.2),n=9.;
 for(int j=0;j<4;j++){float k=float(j); vec3 a=w+vec3(-.16+.29*k,-.02+.03*k,.82),c=a+vec3(.05,.42,.12),e=c+vec3(.05,.42,-.02); f=smin(f,min(cap(p,a,c,.19,.17),cap(p,c,mix(c,e,.4),.17,.15)),.04); n=min(n,cap(p,mix(c,e,.4),e,.15,.04));}
 return U(U(r,vec2(f,3.)),vec2(n,10.));
}
float seg2(vec2 p,vec2 a,vec2 b,float ra,float rb){vec2 q=p-a,d=b-a;float h=clamp(dot(q,d)/dot(d,d),0.,1.);return length(q-d*h)-mix(ra,rb,h);}
vec2 wing(vec3 p,int o){
 float z=p.z+1.35; if(abs(z)-.5>1.)return vec2(abs(z)-.5,8.);
 vec2 q=p.xy; int A=o*NP,B=o*NB; float d=dot(q-uWing[A],q-uWing[A]),s=1.;
 for(int i=0,j=NP-1;i<NP;j=i,i++){vec2 e=uWing[A+j]-uWing[A+i],w=q-uWing[A+i],b=w-e*clamp(dot(w,e)/dot(e,e),0.,1.); d=min(d,dot(b,b));
  bvec3 c=bvec3(q.y>=uWing[A+i].y,q.y<uWing[A+j].y,e.x*w.y>e.y*w.x); if(all(c)||all(not(c)))s=-s;}
 float m=s*sqrt(d),bn=9.,rib=9.;
 for(int i=0;i<10;i++){float ra=i<2?.36-.05*float(i):i<5?.25-.055*float(i-2):i==9?.20:(i%2==1?.17:.12),rb=i<2?.30:i<5?(i==4?.03:.20-.055*float(i-2)):i==9?.03:(i%2==1?.12:.04);
  float g=seg2(q,uBone[B+i*2],uBone[B+i*2+1],ra,rb); bn=min(bn,length(vec2(max(g+ra,0.),z-.12))-ra+max(0.,ra-rb)*clamp(dot(q-uBone[B+i*2],uBone[B+i*2+1]-uBone[B+i*2])/dot(uBone[B+i*2+1]-uBone[B+i*2],uBone[B+i*2+1]-uBone[B+i*2]),0.,1.)); if(i>1&&i<9)rib=min(rib,g+ra);}
 float sag=.30*smoothstep(.0,.75,rib)+.07*sin(q.x*4.+q.y*2.6+(o==1?0.:2.)); vec2 r=vec2(max(m*.9,(abs(z+sag)-.07)*.75),m>-.20?6.:8.);
 return U(r,vec2(bn*.85,9.));
}
float tail(vec3 p){float d=9.,bd=length(p-vec3(-3.6,2.0,-.9))-3.4; if(bd>1.)return bd; for(int i=0;i<6;i++){float a=.34-.045*float(i); d=smin(d,cap(p,uTail[i],uTail[i+1],a,a-.045),.05);}
 vec3 t=uTail[6],u=normalize(t-uTail[5]); vec3 q=p-t; float g=dot(q,u); return min(d,max(length(q-u*g)-mix(.42,.0,clamp((g+.1)/.8,0.,1.)),max(-g-.12,g-.8))*.7);}
vec2 boot(vec3 p,vec4 b){
 vec3 q=p-vec3(b.x,b.y,b.w); if(length(q)-1.6>1.)return vec2(length(q)-1.6,3.); q.xy*=rot(b.z); q.xz*=rot(.35);
 float d=smin(ell(q-vec3(.0,.36,.25),vec3(.52,.40,.78)),cap(q,vec3(0.,.4,-.1),vec3(0.,1.4,-.2),.36,.4),.2),n=9.;
 for(int i=0;i<3;i++){float k=float(i)-1.; d=smin(d,ell(q-vec3(k*.32,.26,.86),vec3(.20,.24,.30)),.05); n=min(n,cap(q,vec3(k*.34,.22,1.05),vec3(k*.38,.10,1.40),.14,.03));}
 return U(vec2(d,3.),vec2(n,10.));
}
float grain(vec3 p){vec2 c=floor(p.xy*5.)/5.; return .72*vn(c*1.7+7.)+.28*h21(c+3.);}
vec2 map(vec3 p0){
 vec3 g=whole(p0),p=body(g),t=p; t.xz*=rot(-uTurn);
 vec2 r=robe(t); r=U(r,buckle(t)); r=U(r,vec2(cape(t),11.)); r=U(r,head(p)); r=U(r,armR(p)); r=U(r,armL(p)); r=U(r,wing(p,0)); r=U(r,wing(p,1)); r=U(r,vec2(tail(p),9.));
 r=U(r,boot(g,uBoot[0])); r=U(r,boot(g,uBoot[1]));
 float gy=p0.y*cos(uPitch)-p0.z*sin(uPitch);
 r.x=max(r.x/(1.+uFlat),.135-gy);
 if(uAsh>0.){float n=grain(p0)-uAsh-.035*p0.y; r.x=max(r.x*.8,-n*.5); if(n<.06&&r.y!=5.)r.y=5.;}
 if(uPool>0.){vec2 b=vec2(p0.x-uPiv.x*.1-.7,(gy-.50)*10.5); r=U(r,vec2(max(max((length(b)-uPool*(1.+.09*sin(atan(b.y,b.x)*5.+1.)))*.09,abs(p0.z-2.6)-.12),.135-gy),12.));}
 if(uBlood>0.)for(int i=0;i<8;i++)r=U(r,vec2(length(p0-uDrop[i].xyz)-uDrop[i].w,12.));
 return r;
}
vec2 emit(vec3 p0,float m){
 if(m<4.5||m>5.5)return vec2(0.); if(uAsh>0.)return vec2(0.,.2+.65*h21(floor(p0.xy*5.)));
 return vec2(.70-.9*smoothstep(.0,1.,length(p0.xy-uLightA.xy)-.3)*.25,0.);
}`;
const F = ['uPh', 'uBob', 'uLean', 'uShift', 'uTrail', 'uSway', 'uNod', 'uYaw', 'uTurn', 'uFall', 'uFlat', 'uAsh', 'uBlood', 'uPool'];
export const uniforms = (T) => {
  const a = (n, C) => ({ value: Array.from({ length: n }, () => new C()) });
  const o = { uWing: a(44, T.Vector2), uBone: a(40, T.Vector2), uArm: a(4, T.Vector3), uFing: a(15, T.Vector3), uArmL: a(3, T.Vector3), uTail: a(7, T.Vector3), uBoot: a(2, T.Vector4), uDrop: a(8, T.Vector4), uPiv: { value: new T.Vector2() } };
  for (const k of F) o[k] = { value: 0 }; return o;
};
const TAU = Math.PI * 2, D = Math.PI / 180, mix = (a, b, t) => a + (b - a) * t, clamp = (x) => Math.min(1, Math.max(0, x));
const ss = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const key = (l, u) => { for (let i = 1; i < l.length; i++) if (u <= l[i][0]) return mix(l[i - 1][1], l[i][1], ss(l[i - 1][0], l[i][0], u)); return l[l.length - 1][1]; };
// chód: stopa w podporze cofa się równo z marszem (pętla 2,1875 j. = loop_px 70)
const STANCE = .62, STRIDE = 2.1875 * STANCE / 2, thud = (p) => { p = ((p % 1) + 1) % 1; return p < .16 ? ss(0, .16, p) : 1 - ss(.16, .62, p); };
const foot = (p) => { p = ((p % 1) + 1) % 1; if (p < STANCE) return [mix(STRIDE, -STRIDE, p / STANCE), 0, 0];
  const u = (p - STANCE) / (1 - STANCE); return [mix(-STRIDE, STRIDE, u * u * (3 - 2 * u)), Math.sin(u * Math.PI) ** .9 * .42, 0]; };
// skrzydło (prawe): obrys błony i kości; nasada (1, 5.7)
const ROOT = [1.0, 5.7], W = [3.75, 8.75];
const WING = [[1, 5.9], [2.5, 6.9], W, [5.15, 8.25], [6.4, 6.95], [7.25, 5.1], [7.6, 3.1], [7.35, .9], [7.0, 3.0], [6.65, 4.4], [6.3, 4.5], [5.85, 3.2], [5.6, 4.6], [5.15, 5.0], [4.75, 4.7], [4.3, 3.1], [4.1, 4.7], [3.7, 5.2], [3.3, 5.0], [2.95, 4.0], [2.65, 5.1], [1.8, 5.2]];
const BONE = [[ROOT, [2.5, 6.75]], [[2.5, 6.75], W], [W, [5.7, 7.75]], [[5.7, 7.75], [7.25, 5.0]], [[7.25, 5.0], [7.4, .9]], [W, [5.3, 6.3]], [[5.3, 6.3], [5.85, 3.2]], [W, [4.35, 5.9]], [[4.35, 5.9], [4.3, 3.1]], [W, [3.0, 9.1]]];
const flap = ([x, y], w, s) => { const X = (x - ROOT[0]) * w[2], Y = y - ROOT[1], k = Math.hypot(X, Y) / 7, a = (w[0] * (.45 + .55 * k) + w[1] * k * k) * D, c = Math.cos(a), n = Math.sin(a); return [s * (ROOT[0] + X * c - Y * n), ROOT[1] + X * n + Y * c]; };
// skrzydło: [uniesienie °, spóźnienie końców °, rozpiętość 1 = pełna]
const rest = () => ({ bob: 0, lean: 0, shift: 0, trail: .15, sway: .5, nod: 0, yaw: .34, turn: .20, fall: 0, flat: 0, ash: 0, blood: 0, pool: 0, piv: [0, 0], eyes: 1, wl: [0, 0, 1], wr: [0, 0, 1],
  R: [30, 12, 4], curl: .8, spread: 1, L: [0, 0], tail: 0, legs: [[.85, 0, 0], [-.75, 0, 0]] });
export function pose(U, name, u, i) {
  const q = rest(), s = (k, o = 0) => Math.sin((u * k + o) * TAU), K = (...l) => key(l, i); let ph = u * TAU;
  if (name === 'idle') {
    q.bob = .07 * s(1); q.nod = .03 * s(1, -.16); q.sway = .7; q.wl = q.wr = [2.6 * s(1, -.1), 3.4 * s(1, -.3), 1 - .015 * s(1)]; q.R = [30 + 1.5 * s(1, -.1), 12 + 3 * s(1, -.2), 4 + 5 * s(1, -.28)];
    q.curl = .8 + .16 * s(1, -.32); q.L = [0, .05 * s(1, -.12)]; q.tail = s(1, -.2); q.eyes = 1 + .12 * s(2);
  } else if (name === 'walk') {
    const a = thud(u), b = thud(u + .5); q.legs = [foot(u), foot(u + .5)].map(([x, y, t], k) => [x + (k ? -.62 : .62), y, t]);
    q.bob = -.17 * a - .13 * b + .05; q.lean = .22 + .22 * a + .10 * b; q.shift = .13 * s(1, .06); q.nod = .07 * thud(u - .08) + .05 * thud(u + .42) - .03; q.trail = .45 + .10 * s(2, -.1); q.sway = 1.2; q.turn = .24 + .10 * s(1, .2);
    q.wl = q.wr = [5 * s(2, -.02) + 1, 6 * s(2, -.2), .985 + .03 * s(2, .2)]; q.R = [29 - 12 * s(1, .22), 14 - 9 * s(1, .12), 4 - 8 * s(1, .06)]; q.curl = .8 + .15 * s(1, .05); q.L = [.05 * s(1), .07 * s(2, -.15)]; q.tail = 1.6 * s(1, -.1);
  } else if (name === 'attack') { // 0–1 zamach (skrzydła i szpony w górę), 2 cios, 3 trafienie, 4 trzyma, 5 powrót
    ph = i / 6 * TAU; q.lean = [-.35, -.85, .45, 1.45, 1.2, .4][i]; q.shift = [-.15, -.35, .2, .55, .5, .15][i]; q.bob = [.03, .06, -.12, -.42, -.36, -.1][i]; q.nod = [-.06, -.16, .05, .17, .14, .04][i]; q.trail = [.1, -.1, .5, .95, .8, .35][i]; q.sway = 1;
    q.R = [[58, 92, 100], [104, 150, 168], [84, 96, 92], [58, 40, 20], [50, 32, 10], [34, 18, 8]][i]; q.curl = [.6, .5, .4, .75, 1.0, .9][i]; q.spread = [1.2, 1.5, 1.4, 1.25, 1.1, 1][i]; q.turn = [.08, -.05, .3, .45, .4, .25][i];
    q.wl = [[8, 6, 1], [15, 8, .98], [2, 24, 1.03], [-14, 10, .98], [-10, -6, .97], [-3, -4, .99]][i]; q.wr = [[8, 6, 1], [15, 8, .95], [2, 24, 1], [-14, 8, .96], [-10, -6, .96], [-3, -4, .99]][i]; q.tail = [.6, 1.5, 0, -2, -1.4, -.4][i]; q.eyes = [1.05, 1.15, 1.2, 1.2, 1.1, 1][i];
    q.legs = [[[.85, 0, 0], [-.75, 0, 0]], [[.95, .30, 0], [-.75, 0, 0]], [[1.35, .30, 0], [-.75, 0, 0]], [[1.75, 0, 0], [-.7, 0, 0]], [[1.75, 0, 0], [-.7, 0, 0]], [[1.2, .15, 0], [-.75, 0, 0]]][i];
  } else if (name === 'hit') {
    const a = [1, .6, .2][i]; ph = i; q.shift = -.45 * a; q.lean = -1.05 * a; q.nod = -.28 * a; q.bob = -.2 * a; q.trail = .15 - .5 * a; q.R = [30 + 24 * a, 12 + 54 * a, 4 + 80 * a]; q.curl = .8 - .7 * a; q.spread = 1 + .5 * a; q.L = [-.1 * a, .12 * a];
    q.wl = q.wr = [[-10, 16, .86], [6, -8, .95], [1, 3, 1]][i]; q.tail = [2.2, -1, .4][i]; q.blood = i + 1; q.eyes = [.55, .8, 1][i]; q.turn = .2 - .2 * a;
  } else { // śmierć: odrzut, kolana, runięcie w prawo (4), odbicie, rozpad w popiół i żar
    ph = i * .7; q.lean = [-1.0, -.4, .7, .8, .5, .5, .5, .5][i]; q.nod = [-.3, .15, .4, .45, .4, .45, .45, .45][i]; q.bob = [-.5, -1.5, -2.2, -1.5, -.4, -.4, -.4, -.4][i]; q.fall = [0, .02, .12, .72, 1.40, 1.33, 1.40, 1.40][i];
    q.piv = [[0, 0], [0, 0], [-.4, 0], [-2.6, .2], [-4.3, .85], [-4.3, 1.0], [-4.3, .75], [-4.3, .65]][i]; q.flat = [0, 0, 0, .1, .30, .24, .34, .45][i]; q.trail = [-.3, .2, .5, .5, .1, .1, .1, .1][i];
    q.R = [[50, 64, 82], [40, 20, 10], [40, 10, -5], [90, 100, 90], [150, 168, 172], [150, 166, 170], [150, 168, 172], [150, 168, 172]][i]; q.curl = [.1, .5, .8, .5, .7, .8, .9, 1][i];
    q.wl = [[-8, 14, .88], [-14, -6, .82], [-20, -14, .72], [2, 22, .66], [-22, 6, .60], [-20, 2, .60], [-25, -8, .58], [-27, -10, .56]][i]; q.wr = [[-8, 14, .88], [-14, -6, .82], [-20, -14, .72], [-26, -10, .6], [-30, -10, .5], [-30, -10, .5], [-30, -10, .5], [-30, -10, .5]][i];
    q.legs = [[.7, 0, 0], [-.7, 0, 0]].map(([x]) => [x, q.bob * .35, 0]); q.ash = [0, 0, 0, 0, 0, .10, .34, .56][i]; q.blood = [1, 2, 3, 0, 0, 0, 0, 0][i]; q.pool = [0, 0, 0, 1.6, 2.6, 3.2, 3.6, 3.8][i]; q.eyes = [.6, 1, .8, .7, .5, .3, .1, 0][i]; q.tail = [2, 1, 0, 1, -1, 0, 0, 0][i];
  }
  for (const k of ['bob', 'lean', 'shift', 'trail', 'sway', 'nod', 'yaw', 'turn', 'fall', 'flat', 'ash', 'blood', 'pool']) U['u' + k[0].toUpperCase() + k.slice(1)].value = q[k];
  U.uPh.value = ph; U.uPiv.value.set(...q.piv);
  [[q.wl, -1], [q.wr, 1]].forEach(([w, sd], o) => { WING.forEach((p, k) => U.uWing.value[o * 22 + k].set(...flap(p, w, sd))); BONE.forEach((b, k) => b.forEach((p, m) => U.uBone.value[o * 20 + k * 2 + m].set(...flap(p, w, sd)))); });
  // prawa ręka: kąty od pionu w dół (°), palce z hakami
  const go = (p, a, l, z = 0) => [p[0] + Math.sin(a * D) * l, p[1] - Math.cos(a * D) * l, p[2] + z];
  { const S = [1.75, 5.45, .25], A = q.R, e = go(S, A[0], 1.45, .3), w = go(e, A[1], 1.35, .25), k = go(w, A[2], .5, .06); [S, e, w, k].forEach((x, j) => U.uArm.value[j].set(...x));
    for (let f = 0; f < 5; f++) { const th = f === 4, o = th ? -58 : (f - 1.5) * 17 * q.spread, c = -q.curl * 42, g = go(w, A[2] + (th ? -58 : (f - 1.5) * 27), th ? .36 : .62, .16 + (f % 2) * .07), m = go(g, A[2] + o, th ? .40 : .66, .08), t = go(m, A[2] + o + (th ? -c : c), th ? .5 : .78, -.02);
      [g, m, t].forEach((x, j) => U.uFing.value[f * 3 + j].set(...x)); } }
  { const [x, y] = q.L; [[-1.75, 5.4, .2], [-2.62 + x * .5, 3.95 + y * .5, .45], [-2.0 + x, 2.78 + y, 1.35]].forEach((a, j) => U.uArmL.value[j].set(...a)); }
  { let p = [-1.4, .95, -.9], a = -100; for (let k = 0; k < 7; k++) { U.uTail.value[k].set(...p); a -= [4, 14, 30, 34, 26, -18][k] + q.tail * [1, 2, 3, 4, 5, 6][k]; p = [p[0] + Math.sin(a * D) * [1.0, .95, .85, .74, .62, .5][k], p[1] - Math.cos(a * D) * [1.0, .95, .85, .74, .62, .5][k], p[2]]; if (k < 6) p[1] = Math.max(p[1], .55); } }
  q.legs.forEach(([x, y, t], k) => U.uBoot.value[k].set(x, y + .32, t, k ? 1.2 : 1.1));
  for (let k = 0; k < 8; k++) { const t = q.blood * .8, a = -.4 + ((k * 5) % 8) * .33 + .13 * Math.sin(k * 7); U.uDrop.value[k].set(.7 + Math.cos(a) * t * (.75 + .25 * (k % 4)), Math.max(.7, 5.2 + q.bob + Math.sin(a) * t * (.6 + .25 * (k % 4)) - .14 * t * t), 2.6, .24 - .035 * (k % 4) - .012 * t); }
  const lx = .35 + q.lean * .7 + q.shift, ly = 6.8 + q.bob, c = Math.cos(q.fall), n = Math.sin(q.fall); U.uLightA.value.set(q.piv[0] + lx * c + ly * n, q.piv[1] - lx * n + ly * c, 2.0); U.uLightB.value.set(0, -50, 0);
  const T = TAPES.find((t) => t.name === name); (T.info ??= [])[i] = { glow: [q.eyes, 1] }; return q;
}
{ const V = class { set() {} }, f = uniforms({ Vector2: V, Vector3: V, Vector4: V }); f.uLightA = f.uLightB = { value: new V() }; for (const t of TAPES) for (let i = 0; i < t.frames; i++) pose(f, t.name, i / t.frames, i); }
