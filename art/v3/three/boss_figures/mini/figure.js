// Mini-boss (rogaty mięśniak z planszy bosscard_mini_boss) – bryła i pozy w stylu małych demonów. Jednostka = 32 px taśmy, stopy y=0,
// x w prawo (przód), z do widza. Mat: 1 skóra, 2 karmazyn (przepaska, ogon), 3 kość (rogi, kły, pazury), 4 mrok (paszcza, oczodoły),
// 5 oczy, 6 twarz, 7 błona skrzydła, 8 krew.
export const VIEW = { px: 64, pitch: .10, reach: [1, 1.7], body: [-4.6, 0, 4, 8.8] };
const wide = [-4.875, -.25, 4.875, 9.5], big = [-6.25, -.25, 6.25, 10], low = [-8.25, -.25, 8.25, 9.625];
export const TAPES = [
  { name: 'idle', frames: 8, fps: 6, loop: true, view: wide },
  { name: 'walk', frames: 12, fps: 6.5, loop: true, view: wide },
  { name: 'attack', frames: 6, fps: 10, loop: true, view: big, durations: [2, 2, 1, 1, 2, 1], hit: 3 },
  { name: 'hit', frames: 3, fps: 12, loop: false, view: wide, hit: 0 },
  { name: 'die', frames: 8, fps: 10, loop: false, view: low, durations: [1, 1, 1, 1, 1, 2, 2, 2], hit: 4 },
];
export const GLSL = `
uniform mat3 uMC,uMP,uMH,uMW; uniform vec3 uC,uP,uH,uW,uArm[6],uLeg[6],uFoot[2],uFing[40],uTail[9],uCloth[4]; uniform vec4 uDrop[16]; uniform float uFade,uPool,uFloor,uSkew,uRoll;
float skin(vec3 p){
 vec3 q=uMC*(p-uC),r=uMP*(p-uP); float bd=length((p-(uC+uP)*.5)*vec3(1.,.8,1.))-2.7; if(bd>.8)return bd;
 vec3 m=vec3(abs(q.x),q.yz);
 float d=ell(q,vec3(1.55,1.25,1.05)); d=smin(d,cap(p,uC,uP,1.12,.92),.45);
 d=smin(d,ell(r,vec3(1.12,.78,.86)),.3);
 d=smin(d,cap(m,vec3(.25,1.05,-.05),vec3(1.45,.72,0.),.55,.62),.3);
 d=smin(d,ell(m-vec3(1.25,-.55,-.05),vec3(.45,.95,.62)),.25);
 d=smin(d,ell(m-vec3(.74,.20,.80),vec3(.72,.56,.50)),.03);
 d=smax(d,-cap(m,vec3(0.,.65,1.30),vec3(0.,-1.9,1.22),.15,.09),.05);
 for(int i=0;i<3;i++)d=smin(d,ell(m-vec3(.34,-.66-.46*float(i),1.06-.06*float(i)),vec3(.31,.21,.26)),.02);
 for(int i=0;i<3;i++)d=smin(d,cap(m,vec3(.78,-.52-.30*float(i),.84),vec3(1.28,-.30-.30*float(i),.42),.12,.14),.02);
 return d;
}
float arm(vec3 p,int o){
 vec3 S=uArm[o],E=uArm[o+1],W=uArm[o+2]; float bd=min(length(p-(S+E)*.5)-1.7,length(p-(E+W)*.5)-1.6); if(bd>.7)return bd;
 vec3 u=normalize(E-S),v=normalize(W-E),f=vec3(0.,0.,1.);
 float d=ell(p-S-vec3(0.,.08,.05),vec3(.84,.84,.84)); d=smin(d,cap(p,S,E,.56,.44),.03);
 d=smin(d,cap(p,mix(S,E,.45)+f*.24,mix(S,E,.80)+f*.26,.40,.32),.02);
 d=smin(d,cap(p,E,mix(E,W,.40),.45,.62),.04); d=smin(d,cap(p,mix(E,W,.40),W,.60,.36),.12);
 d=smax(d,-cap(p,mix(E,W,.15)+f*.68,mix(E,W,.72)+f*.62,.09,.05),.06);
 return d;
}
vec2 hand(vec3 p,int o,int g){
 vec3 W=uArm[o+2]; float bd=length(p-(W+uFing[g+5])*.5)-1.35; if(bd>.7)return vec2(bd,1.);
 float d=smin(length(p-W)-.36,ell(p-mix(W,uFing[g+5],.55),vec3(.48,.48,.46)),.2),c=9.;
 for(int i=0;i<5;i++){vec3 a=uFing[g+i*4],b=uFing[g+i*4+1],e=uFing[g+i*4+2],k=uFing[g+i*4+3]; d=smin(d,min(cap(p,a,b,.225,.20),cap(p,b,e,.21,.17)),.05); c=min(c,cap(p,e,k,.135,.02));}
 return U(vec2(d,1.),vec2(c,3.));
}
vec2 leg(vec3 p,int o,int s){
 vec3 H=uLeg[o],K=uLeg[o+1],A=uLeg[o+2],F=uFoot[s]; float bd=min(length(p-(H+K)*.5)-1.6,length(p-(K+A)*.5)-1.75); if(bd>.7)return vec2(bd,1.);
 float d=cap(p,H,K,.86,.56); d=smin(d,cap(p,mix(H,K,.25)+vec3(.12,0.,.28),mix(H,K,.80)+vec3(.06,0.,.24),.54,.42),.03);
 d=smin(d,length(p-K-vec3(.05,.02,.20))-.44,.03); d=smin(d,cap(p,K,mix(K,A,.38),.46,.60),.05); d=smin(d,cap(p,mix(K,A,.38),A,.58,.34),.12);
 vec3 T=A+F,sd=normalize(cross(F,vec3(0.,1.,0.))); d=smin(d,cap(p,A+vec3(0.,-.10,0.),T,.42,.34),.12); float c=9.;
 for(int i=0;i<3;i++){vec3 a=T+sd*(float(i)-1.)*.34,b=a+normalize(F)*.30+sd*(float(i)-1.)*.08+vec3(0.,-.06,0.); d=smin(d,cap(p,a,b,.26,.22),.05); c=min(c,cap(p,b,b+normalize(F)*.38+vec3(0.,-.10,0.),.15,.04));}
 return U(vec2(d,1.),vec2(c,3.));
}
vec2 head(vec3 p0){
 vec3 p=(uMH*(p0-uH))/1.12; float bd=length(p-vec3(0.,.7,0.))-2.7; if(bd>.7)return vec2(bd,6.);
 vec3 m=vec3(abs(p.x),p.yz);
 float d=ell(p-vec3(0.,.12,-.12),vec3(.86,.80,.86)); d=smin(d,ell(m-vec3(.50,-.10,.42),vec3(.36,.30,.36)),.10);
 d=smin(d,ell(p-vec3(0.,-.50,.38),vec3(.78,.48,.62)),.10); d=smin(d,cap(p,vec3(0.,.10,.72),vec3(0.,-.16,.90),.13,.20),.08);
 float so=ell(m-vec3(.37,.12,.78),vec3(.31,.20,.34)); d=smax(d,-so,.03);
 d=smin(d,cap(m,vec3(.10,.25,.86),vec3(.74,.50,.50),.17,.17),.05);
 float mo=ell(p-vec3(0.,-.52,.90),vec3(.64,.30,.55)); d=smax(d,-mo,.02); vec2 r=vec2(d,(so<.035||mo<.035)?4.:6.);
 r=U(r,vec2(ell(m-vec3(.37,.10,.66),vec3(.25,.15,.17)),5.));
 float t=9.; for(int i=0;i<3;i++){float x=.11+.19*float(i),z=1.00-.10*float(i*i)*.55; t=min(t,cap(m,vec3(x,-.28,z-.05),vec3(x,-.47,z-.02),.075,.035)); t=min(t,cap(m,vec3(x+.05,-.80,z-.08),vec3(x+.05,-.64,z-.05),.07,.035));}
 t=min(t,cap(m,vec3(.52,-.74,.76),vec3(.58,-.34,.88),.12,.03)); r=U(r,vec2(t,3.));
 vec2 e=vec2(smin(cap(m,vec3(.72,.02,-.1),vec3(1.12,.10,-.35),.20,.03),d,.05),6.); if(e.x<r.x)r=e;
 // rogi: łuk w bok, w górę i z powrotem, z pierścieniami
 vec3 h[6]=vec3[6](vec3(.52,.55,-.05),vec3(1.08,.62,-.02),vec3(1.55,1.02,.02),vec3(1.50,1.50,.05),vec3(1.20,1.88,.0),vec3(1.32,2.27,-.06)); float w[6]=float[6](.40,.36,.30,.24,.17,.03),n=9.;
 for(int i=0;i<5;i++){float k=along(m,h[i],h[i+1]); n=min(n,cap(m,h[i],h[i+1],w[i],w[i+1])-(i<4?.045*sin((float(i)+k)*12.56):0.));} r=U(r,vec2(n*.8,3.));
 r.x*=1.12; return r;
}
float poly(vec2 p,vec2 v[11]){float d=dot(p-v[0],p-v[0]),s=1.; for(int i=0,j=10;i<11;j=i,i++){vec2 e=v[j]-v[i],w=p-v[i],b=w-e*clamp(dot(w,e)/dot(e,e),0.,1.); d=min(d,dot(b,b)); bvec3 c=bvec3(p.y>=v[i].y,p.y<v[j].y,e.x*w.y>e.y*w.x); if(all(c)||all(not(c)))s=-s;} return s*sqrt(d);}
vec2 wing(vec3 p){
 vec3 q=uMW*(p-uW); float bd=length(q-vec3(-1.6,-.6,0.))-3.9; if(bd>.6)return vec2(bd,7.); q.z+=.10*(q.x+1.6)*(q.x+1.6)-.2; q.x-=uSkew*q.y;
 vec2 v[11]=vec2[11](vec2(.2,-.1),vec2(-.80,2.05),vec2(-1.75,1.35),vec2(-2.60,.05),vec2(-3.10,-1.6),vec2(-3.15,-3.5),vec2(-2.45,-1.95),vec2(-1.95,-2.75),vec2(-1.45,-1.45),vec2(-.85,-1.9),vec2(.1,-1.1));
 float a=poly(q.xy,v),d=max(a,abs(q.z)-.07)*.8,b=9.; b=min(b,cap(q,vec3(.2,-.1,0.),vec3(-.80,2.05,0.),.24,.17)); b=min(b,cap(q,vec3(-.80,2.05,0.),vec3(-.98,2.32,0.),.15,.02));
 for(int i=1;i<5;i++)b=min(b,cap(q,vec3(v[i],0.),vec3(v[i+1],0.),.20-.035*float(i),.165-.035*float(i)));
 b=min(b,cap(q,vec3(-.80,2.05,0.),vec3(-1.62,-.2,.05),.13,.10)); b=min(b,cap(q,vec3(-1.62,-.2,.05),vec3(-1.95,-2.75,0.),.10,.05)); b=min(b,cap(q,vec3(-.78,1.95,0.),vec3(-.85,-1.9,0.),.11,.05));
 return U(vec2(d,7.),vec2(b*.9,2.));
}
float cloth(vec3 p,vec3 a,vec3 b,float w0,float w1,float ph){
 p.xy*=rot(uRoll);a.xy*=rot(uRoll);b.xy*=rot(uRoll); float bd=length(p-(a+b)*.5)-length(b-a)*.5-.9; if(bd>.6)return bd; float t=dot(p-a,b-a)/dot(b-a,b-a); vec3 c=mix(a,b,t)+vec3(.10*sin(t*4.+ph)*t,0.,0.); float x=p.x-c.x,w=mix(w0,w1,clamp(t,0.,1.))*(1.-smoothstep(.72,1.02,t+.10*sin(x*9.)));
 float z=p.z-c.z+.07*sin(x*9.+t*2.+ph); float L=length(b-a); return max(max(abs(x)-w,abs(z)-.10),max((t-1.)*L,-t*L))*.6;
}
vec2 red(vec3 p){
 vec3 r=uMP*(p-uP); float d=9.; float e=(length(vec2(r.x/1.20,(r.z-.02)/.98))-1.)*.95; d=max(abs(e)-.10,abs(r.y-.28-.10*r.x*r.x)-.21)*.8;
 d=min(d,cloth(p,uCloth[0],uCloth[1],.50,.34,0.)); d=min(d,cloth(p,uCloth[2],uCloth[3],.36,.22,1.7));
 for(int i=0;i<8;i++)d=min(d,cap(p,uTail[i],uTail[i+1],.33-.034*float(i),.33-.034*float(i+1)));
 vec3 k=r-vec3(.10,.24,1.06); float b=max(length(k.xy)-.27,abs(k.z)-.13); b=max(b,-(length(k.xy)-.11)); return U(vec2(d,2.),vec2(b,3.));
}
vec2 map(vec3 p){
 if(p.z>4.2)return vec2(p.z-3.9,1.); if(p.z<-3.6)return vec2(30.,1.);
 vec2 r=vec2(skin(p),1.); float a=min(arm(p,0),arm(p,3)); r.x=smin(r.x,a,.10);
 r=U(r,hand(p,0,0)); r=U(r,hand(p,3,20)); r=U(r,leg(p,0,0)); r=U(r,leg(p,3,1)); r=U(r,red(p)); r=U(r,wing(p)); r=U(r,head(p));
 if(uFade>0.){float n=vn(p.xy*1.9+7.)*.6+vn(p.xy*4.6+p.z)*.4; r.x=max(r.x,(uFade-n)*.45);}
 r.x=max(r.x,uFloor-(p.y*.995-p.z*.0998));
 if(uPool>0.)r=U(r,vec2(ell(p-vec3(.3,.30,-.3),vec3(3.1*uPool,.20,1.1*uPool))*.7,8.));
 float dr=9.; for(int i=0;i<16;i++)if(uDrop[i].w>0.)dr=min(dr,length(p-uDrop[i].xyz)-uDrop[i].w); return U(r,vec2(dr,8.));
}
vec2 emit(vec3 p,float m){ if(m<4.5||m>5.5)return vec2(0.); vec3 q=(uMH*(p-uH))/1.12; vec2 e=vec2(abs(q.x)-.35,q.y-.10); return vec2(0.,.42+.60*exp(-dot(e,e)*55.)); }`;
export const uniforms = (T) => { const v = (n) => ({ value: Array.from({ length: n }, () => new T.Vector3()) }), o = { uArm: v(6), uLeg: v(6), uFoot: v(2), uFing: v(40), uTail: v(9), uCloth: v(4), uDrop: { value: Array.from({ length: 16 }, () => new T.Vector4()) } };
  for (const k of ['uC', 'uP', 'uH', 'uW']) o[k] = { value: new T.Vector3() }; for (const k of ['uMC', 'uMP', 'uMH', 'uMW']) o[k] = { value: new T.Matrix3() }; for (const k of ['uFade', 'uPool', 'uFloor', 'uSkew', 'uRoll']) o[k] = { value: 0 }; return o; };
const P2 = Math.PI * 2, lerp = (a, b, t) => a + (b - a) * t, add = (a, b, k = 1) => a.map((x, i) => x + b[i] * k), sub = (a, b) => add(a, b, -1), dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], len = (a) => Math.hypot(...a), norm = (a) => { const l = len(a) || 1; return a.map((x) => x / l); };
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], mix = (a, b, t) => a.map((x, i) => lerp(x, b[i], t));
const mul = (A, B) => A.map((r) => [0, 1, 2].map((j) => r[0] * B[0][j] + r[1] * B[1][j] + r[2] * B[2][j])), ap = (M, v) => M.map((r) => dot(r, v));
const rx = (a) => [[1, 0, 0], [0, Math.cos(a), -Math.sin(a)], [0, Math.sin(a), Math.cos(a)]], ry = (a) => [[Math.cos(a), 0, Math.sin(a)], [0, 1, 0], [-Math.sin(a), 0, Math.cos(a)]], rz = (a) => [[Math.cos(a), -Math.sin(a), 0], [Math.sin(a), Math.cos(a), 0], [0, 0, 1]];
const eul = ([x, y, z]) => mul(rz(z), mul(ry(y), rx(x)));     // kąty: [pochylenie do widza, zwrot (+ = w prawo), przechył (− = w prawo)]
const ik = (a, t, l1, l2, pole) => { let d = sub(t, a), L = len(d); const mx = (l1 + l2) * .995; if (L > mx) { t = add(a, d, mx / L); d = sub(t, a); L = mx; } const n = norm(d), k = (l1 * l1 - l2 * l2 + L * L) / (2 * L), h = Math.sqrt(Math.max(0, l1 * l1 - k * k)), q = norm(add(pole, n, -dot(pole, n))); return [add(add(a, n, k), q, h), t]; };
// poza: stopy, dłonie i biodra w układzie postaci; tułów, głowa, skrzydło – kąty. L = strona widza (ekran: lewo), R = ekran: prawo
const REST = { pel: [0, 3.05, 0], pr: [0, .18, 0], ch: [.22, .26, -.06], hd: [.10, .34, 0], wing: [0, .15, .02], skew: 0,
  hL: [-2.95, 2.75, .95], hR: [3.15, 2.80, .75], eL: [-1, .1, -.3], eR: [1, .1, -.4], dL: [.10, -1, .15], dR: [-.05, -1, .15], curl: .55,
  fL: [-1.35, .46, .35], fR: [1.45, .46, .0], tL: [-.25, 0, .75], tR: [.60, 0, .55], kL: [-.2, .1, 1], kR: [.5, .1, 1], liftL: 0, liftR: 0,
  tail: 0, cl: [.05, 0, 0], roll: 0, off: [0, 0, 0], eye: 1, fade: 0, pool: 0 };
const blend = (a, b, t) => { const o = {}; for (const k in a) o[k] = b[k] === undefined ? a[k] : Array.isArray(a[k]) ? mix(a[k], b[k], t) : lerp(a[k], b[k], t); return o; };
const WIND = { ...REST, pel: [-.45, 2.75, 0], pr: [0, -.05, .05], ch: [.05, -.30, .16], hd: [-.05, .62, -.02], wing: [0, .0, -.20], hL: [-3.7, 7.4, .9], hR: [2.6, 4.7, 1.7], eL: [-1, -.4, -.3], eR: [1, -.6, 0], dL: [-.2, 1, .2], dR: [.4, .8, .4], curl: 1.15, fL: [-1.75, .46, .3], fR: [1.35, .46, .1], tail: .35, eye: 1.15 };
const SWING = { ...REST, pel: [.2, 2.85, 0], pr: [0, .30, -.04], ch: [.35, .55, -.18], hd: [.05, .15, .02], wing: [0, .1, .20], hL: [1.0, 7.0, 2.4], hR: [3.0, 3.4, .1], eL: [-.5, .6, .6], dL: [1, .4, .3], curl: 1.25, fL: [-1.75, .46, .3], fR: [1.9, .46, .1], tail: -.25, eye: 1.2 };
const SLAM = { ...REST, pel: [.55, 2.45, 0], pr: [0, .40, -.10], ch: [.55, .75, -.34], hd: [-.15, -.05, .16], wing: [0, .25, .38], hL: [4.2, 2.1, 2.0], hR: [2.4, 3.2, -.9], eL: [.1, .9, .6], eR: [.2, .6, -1], dL: [.75, -.7, .1], curl: 1.25, fL: [-1.75, .46, .3], fR: [2.2, .46, .1], tail: -.45, cl: [-.35, .1, 0], eye: 1.25 };
const FLINCH = { ...REST, pel: [-.02, 2.84, 0], pr: [0, .1, .05], ch: [-.15, .15, .28], hd: [-.35, .45, .20], wing: [0, .45, -.16], hL: [-2.75, 4.0, 1.4], hR: [3.0, 5.0, 1.1], eL: [-1, -.3, -.4], eR: [1, -.5, 0], dL: [-.6, -.5, .3], dR: [.8, .5, .3], curl: .05, tail: .5, cl: [.55, .2, 0], eye: 1.3 };
const KNEEL = { ...REST, pel: [-.15, 1.95, 0], pr: [.05, .25, 0], ch: [.40, .30, -.16], hd: [.35, .2, -.05], wing: [0, .3, .26], hL: [-2.6, 1.1, 1.1], hR: [2.7, 1.2, 1.0], curl: .5, fL: [-2.2, .42, -.3], fR: [1.35, .46, .5], tL: [-.35, -.1, .5], kL: [.5, -.4, .8], kR: [.7, .6, .8], cl: [.35, .8, .2], eye: .8 };
const LIE = { ...REST, pel: [0, 3.0, 0], ch: [.05, .55, 0], hd: [-.30, .5, .25], wing: [0, .1, -.45], hL: [-1.2, 8.0, 1.5], hR: [2.1, 7.2, .4], eL: [-1, 0, .3], eR: [1, 0, 0], dL: [.1, 1, .1], dR: [-.2, 1, .1], curl: .3, fL: [-.55, .5, .5], fR: [.75, .9, -.2], tL: [-.2, -.5, .5], tR: [.3, -.5, .4], kL: [.6, 0, .6], kR: [.8, 0, .3], cl: [.2, 0, .2], roll: -1.42, off: [-3.6, 1.85, 0], eye: .35 };
const rnd = (s) => { const x = Math.sin(s * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const eyes = (n, i) => n === 'die' ? [1.2, 1.0, .9, .7, .5, .25, 0, 0][i] : n === 'hit' ? [1.35, 1.15, 1][i] : n === 'attack' ? [1.05, 1.2, 1.25, 1.35, 1.2, 1.05][i] : 1 + .12 * Math.sin(i / (n === 'idle' ? 8 : 12) * P2);
export function pose(U, name, u, i) {
  let q = { ...REST }; const ph = u * P2, s = Math.sin(ph), c = Math.cos(ph); let ts = ph, drops = [], floor = 0;
  if (name === 'idle') { const b = (1 - c) / 2; q.pel = add(q.pel, [0, -.07 * b, 0]); q.ch = add(q.ch, [.05 * b, 0, -.02 * b]); q.hd = add(q.hd, [-.05 * b, .05 * s, 0]); q.hL = add(q.hL, [-.10 * b, .10 * Math.sin(ph - .5), 0]); q.hR = add(q.hR, [.10 * b, .10 * Math.sin(ph - .7), 0]); q.wing = add(q.wing, [0, .12 * Math.sin(ph - .4), .06 * s]); q.tail = .30 * s; q.curl += .12 * Math.sin(ph - 1); q.cl = [.05 + .06 * Math.sin(ph - .8), 0, 0]; }
  if (name === 'walk') {   // podpora: stopa cofa się 3,125 j. (loop_px 100) na pętlę
    const foot = (t) => { t = ((t % 1) + 1) % 1; return t < .5 ? [.78125 - t * 3.125, 0] : [-.78125 * Math.cos((t - .5) * P2), .62 * Math.sin((t - .5) * P2)]; }, a = foot(u), b = foot(u + .5), w = Math.cos(ph);
    q.pel = [.12, 3.0 + .13 * Math.cos(ph * 2 - Math.PI), 0]; q.pr = [0, .30 - .16 * w, .05 * s]; q.ch = [.26, .34 + .17 * w, -.16 - .04 * Math.sin(ph * 2)]; q.hd = [.05, .20 - .12 * w, .05];
    q.fL = [-.62 + a[0], .46 + a[1], .55]; q.fR = [.72 + b[0], .46 + b[1], -.35]; q.tL = [.62, -a[1] * .45, .5]; q.tR = [.70, -b[1] * .45, .38]; q.kL = [1, .1, .5]; q.kR = [1, .1, .3];
    q.hL = add([-2.45, 2.85, 1.0], [-1.0 * w, .30 * w * w, .2 * w]); q.hR = add([3.0, 2.95, .7], [.85 * w, .28 * w * w, 0]); q.dL = [.15 - .2 * w, -1, .15]; q.dR = [.1 + .2 * w, -1, .15];
    q.wing = [0, .12 + .14 * Math.sin(ph * 2 - .6), .05 + .08 * Math.sin(ph * 2)]; q.tail = .4 * Math.sin(ph - .5); q.cl = [-.18 + .28 * Math.sin(ph - .4), .06, .12]; q.curl = .7; }
  if (name === 'attack') { q = [blend(REST, WIND, .55), WIND, SWING, SLAM, { ...SLAM, pel: [.5, 2.55, 0], hL: [4.0, 2.4, 2.0], wing: [0, .3, .28], tail: -.2 }, blend(SLAM, REST, .62)][i]; if (i === 5) { q.fL = blend(SLAM, REST, .5).fL; q.hL = [1.2, 2.3, 2.4]; } ts = i * .5; }
  if (name === 'hit') { q = blend(REST, FLINCH, [1, .62, .22][i]); ts = i * .6; for (let k = 0; k < 9; k++) { const a = -.5 + rnd(k + 1) * 2.2, r = [.9, 1.7, 2.3][i] * (.5 + rnd(k + 20) * .7); drops.push([1.2 + Math.cos(a) * r, 5.4 + Math.sin(a) * r - i * i * .35, 1.6, Math.max(0, .17 - .03 * i - .07 * rnd(k + 40))]); } }
  if (name === 'die') { q = [FLINCH, blend(FLINCH, KNEEL, .55), KNEEL, blend(KNEEL, { ...KNEEL, pel: [.2, 1.9, 0], ch: [.55, .45, -.62], hd: [.4, .1, -.3], hL: [.9, .8, 1.8], hR: [3.6, .8, .6] }, 1), LIE, { ...LIE, hd: [-.15, .5, .15], off: [-3.6, 1.8, 0], wing: [0, .1, -.55] }, { ...LIE, off: [-3.6, 1.55, 0] }, { ...LIE, off: [-3.6, 1.0, 0], tail: -.4, wing: [0, .1, -.9] }][i]; ts = i * .5; q.fade = [0, 0, 0, 0, 0, .12, .45, .68][i]; q.pool = [0, 0, .25, .5, .85, 1, 1.05, 1.08][i]; floor = .04;
    if (i < 6) for (let k = 0; k < 12; k++) { const e = i === 4, a = e ? .3 + rnd(k + 3) * 2.5 : -.6 + rnd(k + 3) * 2.4, r = (e ? 2.2 + rnd(k + 9) * 1.2 : 1 + i * .5) * (.55 + .6 * rnd(k + 9)); drops.push([(e ? .8 : 1.2) + Math.cos(a) * r * 1.3, Math.max(.42, (e ? .3 : 5.2 - i * 1.1) + Math.sin(a) * r - (i === 5 ? 2.4 : 0)), 1.8, .16 - .07 * rnd(k + 50)]); } }
  const R0 = rz(q.roll), W = (p) => add(ap(R0, p), q.off), up = .24, w = (p) => add(W(p), [0, up, 0]);
  const MP = eul(q.pr), MC = mul(MP, eul(q.ch)), pel = q.pel, ch = add(add(pel, ap(MP, [0, .55, 0])), ap(MC, [0, 1.95, .10])), hd = add(ch, ap(MC, [.42, .98, .95])), MH = mul(eul([q.ch[0] * .3 + q.pr[0], q.pr[1] * .5 + q.ch[1] * .5, q.ch[2] * .6]), eul(q.hd)), wr = add(ch, ap(MC, [-.85, .55, -.95])), MW = mul(eul([0, q.ch[1] * .3, q.ch[2] * .7]), eul(q.wing));
  const setM = (n, M) => { const m = mul(R0, M); U[n].value.set(m[0][0], m[1][0], m[2][0], m[0][1], m[1][1], m[2][1], m[0][2], m[1][2], m[2][2]); }, setV = (n, p) => U[n].value.set(...w(p));
  setM('uMC', MC); setM('uMP', MP); setM('uMH', MH); setM('uMW', MW); setV('uC', ch); setV('uP', pel); setV('uH', hd); setV('uW', wr); U.uSkew.value = q.skew; U.uRoll.value = q.roll;
  for (const [k, side] of [[0, -1], [1, 1]]) {
    const S = add(ch, ap(MC, [1.72 * side, .55, .08])), [E, T] = ik(S, k ? q.hR : q.hL, 1.75, 1.65, k ? q.eR : q.eL); [S, E, T].forEach((p, j) => U.uArm.value[k * 3 + j].set(...w(p)));
    const d = norm(k ? q.dR : q.dL), sd = norm(cross(d, [0, .05, 1])), n = norm(cross(sd, d)), pn = n[2] < 0 ? n.map((x) => -x) : n; // palce: wachlarz w płaszczyźnie ekranu, zginane do widza
    for (let f = 0; f < 5; f++) { const th = f === 4, o = th ? -side * .46 : (f - 1.5) * .27; let dir = norm(add(d, sd, th ? -side * .7 : (f - 1.5) * .20)), at = add(add(add(T, d, th ? .25 : .62), sd, o), pn, th ? .22 : .08); U.uFing.value[k * 20 + f * 4].set(...w(at));
      [th ? .30 : .36, th ? .26 : .32, .34].forEach((l, j) => { const a = Math.min(q.curl * (j + .6) * .95, 2.6); const e = norm(add(dir.map((x) => x * Math.cos(a)), pn, Math.sin(a))); at = add(at, e, l); U.uFing.value[k * 20 + f * 4 + j + 1].set(...w(at)); }); }
    const H = add(pel, ap(MP, [.62 * side, -.20, 0])), [K, A] = ik(H, k ? q.fR : q.fL, 1.50, 1.50, k ? q.kR : q.kL); [H, K, A].forEach((p, j) => U.uLeg.value[k * 3 + j].set(...w(p))); U.uFoot.value[k].set(...ap(R0, add(k ? q.tR : q.tL, [0, -.16, 0])));
  }
  const tb = add(pel, ap(MP, [-.35, -.05, -.75])), tl = q.tail; [[0, 0, 0], [-.75, -.30, -.15], [-1.5, -.72, 0], [-2.15, -1.25, 0], [-2.62 - tl * .25, -1.82, 0], [-2.75 - tl * .5, -2.28 + tl * .12, 0], [-2.55 - tl * .75, -2.62 + tl * .22, 0], [-2.15 - tl * .85, -2.74 + tl * .3, 0], [-1.72 - tl * .8, -2.62 + tl * .5, 0]].forEach((o, k) => U.uTail.value[k].set(...w(add(tb, [o[0] + .05 * Math.sin(ts + k), Math.max(o[1], .2 - tb[1]), o[2]]))));
  const ca = add(pel, ap(MP, [.10, .22, 1.16])), cb = add(ca, [q.cl[0], -2.55 + q.cl[1], .10 + q.cl[2]]), da = add(pel, ap(MP, [-.72, .16, 1.02])), kz = Math.max(U.uLeg.value[1].z, U.uLeg.value[4].z), db = add(da, [-.10 + q.cl[0] * .8, -1.35 + q.cl[1] * .4, .22]); if (name !== 'die' || i < 3) { cb[2] = Math.max(cb[2], kz + 1.05); db[2] = Math.max(db[2], kz + .75); } [ca, cb, da, db].forEach((p, k) => U.uCloth.value[k].set(...w(p)));
  for (let k = 0; k < 16; k++) { const d = drops[k] || [0, 0, 0, 0]; U.uDrop.value[k].set(...d); }
  U.uFade.value = q.fade; U.uPool.value = q.pool; U.uFloor.value = floor; U.uLightB.value.set(...w(add(hd, ap(MH, [0, .1, 1.7])))); U.uLightA.value.set(0, 20, 0);
}
for (const t of TAPES) t.info = Array.from({ length: t.frames }, (_, i) => ({ glow: [0, eyes(t.name, i)] }));
