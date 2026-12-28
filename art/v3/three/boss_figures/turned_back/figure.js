// Odwrócony – figura w sali „jak małe demony” (29.12.2026): postać tyłem, rondo, płaszcz w strzępach, cztery kolce w plecach,
// czerwona obręcz. Bryła (SDF) i pozy dla ../../bossy/kit/render.mjs. 1 j. = 32 px taśmy, stopy y=0, z do widza, zwrot w prawo.
// Mat: 1 płaszcz, 2 rondo, 3 skóra dłoni, 4 żelazo kolców, 5 żar (obręcz, popiół), 6 karmazynowa podszewka, 7 peleryna i pasy, 8 buty, 9 krew.
export const VIEW = { px: 64, pitch: .2, reach: [3.2, 1.0], body: [-5, 0, 5, 11.3] };
const v = (x, y0 = -.5) => [-x, y0, x, 11.5];
export const TAPES = [
  { name: 'idle', frames: 8, fps: 6, loop: true, view: v(5) },
  { name: 'walk', frames: 16, fps: 6.7, loop: true, view: v(5.5) },
  { name: 'attack', frames: 9, fps: 10, loop: true, view: v(8), hit: 5 },
  { name: 'hit', frames: 4, fps: 12, loop: false, view: v(6), hit: 0 },
  { name: 'die', frames: 10, fps: 10, loop: false, view: v(8.75, -.75), hit: 4 },
];
export const GLSL = `
uniform float uPh,uBob,uLean,uShift,uTrail,uSway,uNod,uFall,uAsh,uBlood,uRingS,uFlat; uniform vec2 uPiv; uniform vec3 uRing;
uniform vec3 uArm[8],uFing[30],uSpA[4],uSpB[4]; uniform vec4 uBoot[2],uDrop[8];
vec3 whole(vec3 p){p.y*=1.+uFlat;p.xy-=uPiv; p.xy*=rot(uFall); return p;}
vec3 body(vec3 p){p.y-=uBob; float k=clamp(p.y/10.,0.,1.15); p.x-=uLean*k*k+uShift*clamp(p.y/4.,0.,1.); return p;}
float tooth(float x){return abs(fract(x)-.5)*2.;}
float rib(vec2 p,vec2 a,vec2 b,float ra,float rb){vec2 q=p-a,d=b-a;float h=clamp(dot(q,d)/dot(d,d),0.,1.);return length(q-d*h)-mix(ra,rb,h);}
float wedge(vec2 p,vec2 a,float sl,float w){return (abs(p.x-a.x-sl*(a.y-p.y))-w*(a.y-p.y))*.9;}
vec2 cloak(vec3 p){
 float t=clamp((7.6-p.y)/7.2,0.,1.1),cx=-uTrail*pow(t,1.8)+.22*sin(t*4.2-uPh)*t*uSway;
 vec2 q=p.xz-vec2(cx,-.1); float a=atan(q.x,q.y);
 float f=sin(a*6.+t*1.6+.35*sin(uPh+p.y*.8))*.6+sin(a*11.-t*2.+1.)*.3;
 float r=mix(1.25,3.05,pow(t,1.05))*(1.+(.02+.10*t)*f), b=(length(q*vec2(1.,1.22))-r)*.62;
 if(b>1.)return vec2(b,1.);
 float hem=.62+.62*tooth(a*2.1+.2+.06*sin(uPh))+.22*tooth(a*5.3)+uFlat*2.6*tooth(a*1.35+.2);
 b=smax(b,(p.y-6.7)*.8,.5); float o=max(b,(hem-p.y)*.6); vec2 s=vec2(p.x-cx,p.y);
 if(q.y>0.){o=max(o,-wedge(s,vec2(.55,5.1),.10,.105)); o=max(o,-wedge(s,vec2(-.75,4.0),-.16,.10)); o=max(o,-wedge(s,vec2(1.75,3.2),.05,.12));}
 vec2 res=U(vec2(o,1.),vec2(max(b+.24,(1.0+.2*tooth(a*3.)-p.y)*.7),6.));
 if(q.y>0.){float rb=min(rib(s,vec2(-.05,5.6),vec2(-.18,1.75),.34,.10),min(rib(s,vec2(-1.2,5.4),vec2(-1.95,2.7),.36,.10),rib(s,vec2(1.2,5.6),vec2(1.35,3.1),.30,.08)));
  res=U(res,vec2(max(b-.13,rb*.9),7.));}
 return res;
}
float mantle(vec3 p){
 float t=clamp((8.1-p.y)/3.1,0.,1.15); vec2 q=p.xz-vec2(-.12-.18*t,-.05); float a=atan(q.x,q.y);
 float f=sin(a*5.+.8+t)*.6+sin(a*9.-t*2.)*.35, r=mix(.62,2.2,pow(t,.55))*(1.+(.02+.07*t)*f);
 float d=(length(q*vec2(1.,1.18))-r)*.6; if(d>1.)return d;
 float hem=4.75+.85*tooth(a*1.75+.35)+.25*tooth(a*4.6);
 return smax(max(d,(hem-p.y)*.6),p.y-8.3,.3);
}
vec2 head(vec3 p){
 vec3 q=p-vec3(.55,7.7,.05); float bd=length(q-vec3(.3,.9,0.))-1.9; if(bd>1.)return vec2(bd,2.);
 q.xy*=rot(uNod+.50); 
 float c=cap(q,vec3(0.,-.4,0.),vec3(0.,.62,0.),1.0,.78); c+=.035*sin(q.y*5.+q.x*2.); vec2 r=vec2(c,7.);
 vec3 h=q-vec3(0.,1.32,0.); h.yz*=rot(-.22); float R=length(h.xz);
 float br=max(R-1.52,abs(h.y+.05*R*R)-.13)*.85; br=min(br,cone(h-vec3(0.,.02,0.),.95,.66,.62)); r=U(r,vec2(max(R-1.0,abs(h.y-.17)-.13),6.));
 return U(r,vec2(br,2.));
}
float stake(vec3 p,vec3 a,vec3 b){
 vec3 d=b-a; float L=length(d); d/=L; vec3 q=p-a; float s=dot(q,d),R=length(q-d*s),e=L-1.0;
 float o=max(R-.21,max(-s-.6,s-e)); 
 o=min(o,max((R-.33*(L-s)/1.0)*.9,max(e-s,s-L)));
 o=min(o,length(max(vec2(R-.36,abs(s-e)-.10),0.))-.03); o=min(o,length(max(vec2(R-.36,abs(s-.62)-.10),0.))-.03);
 return o;
}
vec2 arm(vec3 p,int i){
 vec3 s=uArm[i*4],e=uArm[i*4+1],w=uArm[i*4+2],k=uArm[i*4+3]; float bd=min(cap(p,s,e,1.,1.),cap(p,e,k,1.,2.1)); if(bd>.9)return vec2(bd,7.);
 vec3 u=e-s; float L=length(u); u/=L; vec3 q0=p-s; float g0=dot(q0,u); vec3 pr=q0-u*g0; float an=atan(pr.z,dot(pr,vec3(-u.y,u.x,0.)));
 float sl=max((length(pr)-mix(.60,.86,clamp(g0/L,0.,1.2))-.045*sin(an*5.+g0*2.))*.8,-g0); sl=min(sl,length(q0)-.62); sl=max(sl,(g0-L-.5+1.0*tooth(an*.7958+.3))*.5);
 sl=max(sl,-max(length(pr)-.52,L*.75-g0));
 vec2 r=vec2(sl*.9,7.); float f=smin(cap(p,e,w,.31,.25),cap(p,w,k,.36,.46),.12);
 for(int j=0;j<5;j++){int n=i*15+j*3; f=smin(f,min(cap(p,uFing[n],uFing[n+1],.22,.20),cap(p,uFing[n+1],uFing[n+2],.20,.06)),.05);}
 r=U(r,vec2(f,3.)); vec3 d=normalize(w-e),q=p-mix(e,w,.80); float g=dot(q,d); return U(r,vec2(max(length(q-d*g)-.40,abs(g)-.15),4.));
}
vec2 boot(vec3 p,vec4 b){
 vec3 q=p-vec3(b.x,b.y,b.w); if(length(q)-2.>1.)return vec2(length(q)-2.,8.); q.xy*=rot(b.z);
 float d=smin(ell(q-vec3(.12,.30,0.),vec3(.80,.40,.42)),cap(q,vec3(-.28,.4,0.),vec3(-.3,1.7,0.),.38,.42),.2); d=max(d,.02-q.y);
 float c=max(length((q-vec3(-.29,.95,0.)).xz)-.50,abs(q.y-.95)-.13); return U(vec2(d,q.x>.42?4.:8.),vec2(c,4.));
}
float grain(vec3 p){vec2 c=floor(p.xy*5.)/5.; return .72*vn(c*1.7+7.)+.28*h21(c+3.);}
vec2 map(vec3 p0){
 vec3 g=whole(p0),p=body(g); vec2 r=cloak(p); r=U(r,vec2(mantle(p),7.)); r=U(r,head(p)); r=U(r,arm(p,0)); r=U(r,arm(p,1));
 float bd=length(p-vec3(-.4,8.2,-.5))-3.6; if(bd>1.)r=U(r,vec2(bd,4.)); else {
  float s=9.; for(int i=0;i<4;i++)s=min(s,stake(p,uSpA[i],uSpB[i])); r=U(r,vec2(s,4.));
  vec3 q=p-uRing; r=U(r,vec2(torZ(q,2.2*uRingS,.15),5.)); }
 r=U(r,boot(g,uBoot[0])); r=U(r,boot(g,uBoot[1]));
 r.x=max(r.x/(1.+uFlat),.01-p0.y);
 if(uAsh>0.){float n=grain(p0)-uAsh-.05*p0.y; r.x=max(r.x*.8,-n*.5); if(n<.075&&r.y!=5.)r.y=5.;}
 if(uBlood>0.)for(int i=0;i<8;i++)r=U(r,vec2(length(p0-uDrop[i].xyz)-uDrop[i].w,9.));
 return r;
}
vec2 emit(vec3 p0,float m){
 if(m<4.5||m>5.5)return vec2(0.); if(uAsh>0.)return vec2(.25+.7*h21(floor(p0.xy*5.)),0.);
 vec3 q=body(whole(p0))-uRing; float a=atan(q.y,q.x),l=length(q.xy)-2.2*uRingS; return vec2(.50+.30*sin(a*3.+.6)+.12*sin(a*8.+uPh)+l*1.6,0.);
}`;
const F = ['uPh', 'uBob', 'uLean', 'uShift', 'uTrail', 'uSway', 'uNod', 'uFall', 'uAsh', 'uBlood', 'uRingS', 'uFlat'];
export const uniforms = (T) => {
  const a = (n) => ({ value: Array.from({ length: n }, () => new T.Vector3()) }), b = (n) => ({ value: Array.from({ length: n }, () => new T.Vector4()) });
  const o = { uArm: a(8), uFing: a(30), uSpA: a(4), uSpB: a(4), uBoot: b(2), uDrop: b(8), uPiv: { value: new T.Vector2() }, uRing: { value: new T.Vector3() } };
  for (const k of F) o[k] = { value: 0 }; return o;
};
const TAU = Math.PI * 2, D = Math.PI / 180, mix = (a, b, t) => a + (b - a) * t, clamp = (x) => Math.min(1, Math.max(0, x));
const ss = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const key = (l, u) => { for (let i = 1; i < l.length; i++) if (u <= l[i][0]) return mix(l[i - 1][1], l[i][1], ss(l[i - 1][0], l[i][0], u)); return l[l.length - 1][1]; };
// chód: stopa w podporze cofa się równo z marszem (pętla 3,144 j. = loop_px 100,6)
const STANCE = .62, STRIDE = 3.144 * STANCE / 2, thud = (p) => { p = ((p % 1) + 1) % 1; return p < .16 ? ss(0, .16, p) : 1 - ss(.16, .62, p); };
const foot = (p) => { p = ((p % 1) + 1) % 1; if (p < STANCE) return [mix(STRIDE, -STRIDE, p / STANCE), 0, p > .5 ? (p - .5) / .12 * .3 : 0];
  const u = (p - STANCE) / (1 - STANCE); return [mix(-STRIDE, STRIDE, u * u * (3 - 2 * u)), Math.sin(u * Math.PI) ** .9 * .5, mix(.3, -.25, ss(0, .8, u))]; };
// kolce: nasada, czubek (układ ciała)
const SPIKES = [[[-1.75, 6.35, -.1], [-3.95, 7.55, -.2]], [[-1.2, 7.1, -.1], [-3.05, 9.2, -.3]], [[-.5, 7.6, -.2], [-1.05, 11.06, -.3]], [[1.75, 7.0, -.1], [3.75, 8.25, -.2]]];
const rest = () => ({ bob: 0, lean: 0, shift: 0, trail: 1.25, sway: .5, nod: 0, fall: 0, piv: [0, 0], ash: 0, blood: 0, ring: [0, 0], ringS: 1, flat: 0, flare: 0, spk: [0, 0, 0, 0], glow: 1,
  R: [32, 20, 4], L: [-36, -24, -4], curl: [.9, .9], spread: 1, legs: [[.75, 0, 0], [-.85, 0, 0]] });
export function pose(U, name, u, i) {
  const q = rest(), s = (k, o = 0) => Math.sin((u * k + o) * TAU), K = (...l) => key(l, i); let ph = u * TAU;
  if (name === 'idle') {
    q.bob = .07 * s(1); q.nod = .035 * s(1, -.16); q.sway = .7; q.R = [32 + 2 * s(1, -.1), 20 + 4 * s(1, -.2), 4 + 5 * s(1, -.25)]; q.L = [-36 - 2 * s(1, -.1), -24 - 4 * s(1, -.2), -4 - 5 * s(1, -.25)];
    q.curl = [.9 + .15 * s(1, -.3), .9 + .15 * s(1, -.35)]; q.ring = [0, .05 * s(1, -.2)]; q.spk = [1.4, 1.2, .8, -1.4].map((a, k) => a * s(1, -.1 * k)); q.glow = 1 + .12 * s(1, .1);
  } else if (name === 'walk') {
    const a = thud(u), b = thud(u + .5); q.legs = [foot(u), foot(u + .5)];
    q.bob = -.20 * a - .11 * b + .04; q.lean = .25 + .45 * a + .15 * b; q.nod = .10 * thud(u - .1) + .05 * thud(u + .4) - .04; q.trail = 1.5 + .1 * s(2, -.1); q.sway = 1.3;
    q.R = [30 - 13 * s(1, .02), 22 - 12 * s(1, -.08), 6 - 8 * s(1, -.12)]; q.L = [-34 - 10 * s(1), -22 - 10 * s(1, -.1), -4 - 8 * s(1, -.12)];
    q.spk = [4, 3.2, 2.6, -3.4].map((m, k) => -m * (thud(u - .07 - .02 * k) - .4 + .7 * thud(u + .43 - .02 * k))); q.ring = [.06 * s(1, .1), -.13 * thud(u - .14) - .08 * thud(u + .36) + .06];
  } else if (name === 'attack') { // 0 stan, 1–3 zamach, 4 cios, 5 trafienie, 6 trzyma, 7–8 powrót
    ph = i / 9 * TAU; q.shift = K([0, 0], [3, -.35], [5, .35], [6, .35], [9, 0]); q.bob = K([0, 0], [3, .02], [5, -.2], [6, -.18], [9, 0]); q.lean = K([0, 0], [3, -1.1], [4, .5], [5, 1.5], [6, 1.45], [9, 0]);
    q.nod = K([0, 0], [3, -.22], [5, .2], [9, 0]); q.trail = K([0, 1.25], [3, .8], [5, 2.1], [9, 1.25]); q.sway = 1;
    q.R = [K([0, 32], [2, 85], [3, 104], [4, 88], [5, 70], [6, 64], [9, 32]), K([0, 20], [2, 128], [3, 158], [4, 104], [5, 60], [6, 50], [9, 20]), K([0, 4], [2, 140], [3, 178], [4, 120], [5, 48], [6, 34], [9, 4])];
    q.L = [K([0, -36], [3, -30], [5, -62], [9, -36]), K([0, -24], [3, -10], [5, -58], [9, -24]), K([0, -4], [5, -50], [9, -4])]; q.curl = [K([0, .9], [3, .2], [5, .75], [6, 1.1], [9, .9]), .9]; q.spread = K([0, 1], [3, 1.5], [6, 1.2], [9, 1]);
    q.flare = K([0, 0], [3, -.1], [4, .25], [5, .2], [9, 0]); q.spk = [[-7, 12], [-6, 9], [-2, 8], [-6, -9]].map(([a, b]) => -K([0, 0], [3, -a], [5, -b], [6, -b * .6], [9, 0])); q.ring = [K([0, 0], [3, .1], [5, -.3], [9, 0]), K([0, 0], [5, -.05], [9, 0])];
    q.legs = [[K([0, .75], [3, .6], [4, 1.25], [5, 1.75], [6, 1.75], [9, .75]), K([0, 0], [3, .25], [4, .35], [5, 0], [7, 0], [8, .15], [9, 0]), 0], [-.85, 0, K([0, 0], [4, 0], [5, .3], [9, 0])]]; q.glow = K([0, 1], [4, 1.5], [6, 1.3], [9, 1]);
  } else if (name === 'hit') {
    const a = [1, .75, .35, .1][i]; ph = i; q.shift = -.45 * a; q.lean = -1.0 * a; q.nod = -.3 * a; q.bob = -.08 * a; q.trail = 1.25 - .4 * a; q.R = [32 + 14 * a, 20 + 24 * a, 4 + 34 * a]; q.L = [-36 - 2 * a, -24 - 6 * a, -4 - 8 * a]; q.curl = [.9 - .8 * a, .9 - .8 * a]; q.spread = 1 + .25 * a;
    q.spk = [[7, 5, 4, -8], [-5, -4, -3, 6], [3, 2, 2, -3], [0, 0, 0, 0]][i]; q.ring = [.2 * a, .1 * a]; q.blood = i + 1; q.glow = 1 + .5 * a;
  } else { // śmierć: odrzut, kolana, runięcie w prawo (4), odbicie, rozpad w popiół i żar
    ph = i * .7; q.lean = K([0, -1.0], [1, -.7], [3, 1.0], [4, .6], [9, .6]); q.nod = K([0, -.3], [2, .25], [4, .55], [9, .6]); q.bob = K([0, -.75], [1, -1.2], [2, -2.2], [3, -2.0], [4, -1.0], [9, -1.0]);
    q.fall = [0, .05, .22, .72, 1.42, 1.34, 1.42, 1.42, 1.42, 1.42][i]; q.piv = [K([0, 0], [2, -.6], [4, -4.6], [9, -4.6]), [0, 0, 0, .3, .75, .95, .7, .6, .5, .4][i]]; q.trail = K([0, .7], [2, 1.2], [4, .2], [9, .2]);
    q.R = [K([0, 66], [2, 50], [4, 215], [9, 215]), K([0, 65], [2, 40], [4, 184], [9, 184]), K([0, 44], [4, 178], [9, 178])]; q.L = [K([0, -56], [2, -50], [4, -34], [9, -34]), K([0, -58], [4, -12], [9, -12]), K([0, -34], [4, -8], [9, -8])]; q.flat = [0, 0, 0, .15, .5, .4, .55, .6, .65, .7][i]; q.curl = [K([0, .1], [4, .8], [9, 1]), K([0, .1], [4, .8], [9, 1])];
    q.spk = [K([0, 7], [2, 2], [4, -12], [5, -4], [9, -8]), K([0, 5], [4, -10], [5, -3], [9, -6]), K([0, 4], [4, -8], [5, -2], [9, -6]), K([0, -7], [4, 10], [9, 8])]; q.ring = [K([0, .2], [4, -.3], [9, -.3]), K([0, .1], [4, -.5], [9, -.6])];
    q.legs = [[.5, 0, 0], [-.7, 0, 0]].map(([x]) => [x, q.bob * .45, 0]); q.ash = [0, 0, 0, 0, 0, .16, .32, .46, .6, .7][i]; q.blood = i < 5 ? i + 1 : 0; q.glow = [1.4, 1.2, 1, .9, 1.2, 1, 1, 1, .9, .8][i];
  }
  for (const [k, n] of [['bob', 'uBob'], ['lean', 'uLean'], ['shift', 'uShift'], ['trail', 'uTrail'], ['sway', 'uSway'], ['nod', 'uNod'], ['fall', 'uFall'], ['ash', 'uAsh'], ['blood', 'uBlood'], ['ringS', 'uRingS'], ['flat', 'uFlat']]) U[n].value = q[k];
  U.uPh.value = ph; U.uPiv.value.set(...q.piv); U.uRing.value.set(-.25 + q.ring[0], 8.25 + q.ring[1], -1.1);
  const go = (p, a, l, z = 0) => [p[0] + Math.sin(a * D) * l, p[1] - Math.cos(a * D) * l, p[2] + z];
  [[[1.6, 6.75, .45], q.R, 2.0, 1.75, -1], [[-1.75, 6.4, .35], q.L, 1.85, 1.6, 1]].forEach(([S, A, a, b, hook], n) => {
    const e = go(S, A[0], a, .25), w = go(e, A[1], b, .2), k = go(w, A[2], .42, .05); [S, e, w, k].forEach((x, j) => U.uArm.value[n * 4 + j].set(...x));
    for (let f = 0; f < 5; f++) { const th = f === 4, o = th ? hook * 62 : (f - 1.5) * 17 * q.spread, c = hook * q.curl[n] * 46, g = go(w, A[2] + (th ? hook * 55 : (f - 1.5) * 26), th ? .3 : .52, .12 + (f % 2) * .06), m = go(g, A[2] + o, th ? .42 : .66, .08), t = go(m, A[2] + o + c, th ? .5 : .82, -.02);
      [g, m, t].forEach((x, j) => U.uFing.value[n * 15 + f * 3 + j].set(...x)); }
  });
  SPIKES.forEach(([a, b], k) => { const r = q.spk[k] * D, x = b[0] - a[0], y = b[1] - a[1], m = 1 + q.flare / Math.hypot(x, y); U.uSpA.value[k].set(...a); U.uSpB.value[k].set(a[0] + (x * Math.cos(r) - y * Math.sin(r)) * m, a[1] + (x * Math.sin(r) + y * Math.cos(r)) * m, b[2]); });
  q.legs.forEach(([x, y, t], k) => U.uBoot.value[k].set(x + .05, y + (t > 0 ? t * .25 : 0), t, k ? .15 : -.35));
  for (let k = 0; k < 8; k++) { const t = q.blood * .8, a = -.55 + ((k * 5) % 8) * .31 + .13 * Math.sin(k * 7); U.uDrop.value[k].set(.9 + Math.cos(a) * t * (.55 + .2 * (k % 4)), Math.max(.15, 6.9 + q.bob + Math.sin(a) * t * (.5 + .22 * (k % 4)) - .14 * t * t), 2.1, .21 - .035 * (k % 4) - .012 * t); }
  U.uLightA.value.set(-.25 + q.piv[0] + Math.sin(q.fall) * 8, q.piv[1] + Math.cos(q.fall) * 8.6, .9); U.uLightB.value.set(0, -50, 0);
  const T = TAPES.find((t) => t.name === name); (T.info ??= [])[i] = { glow: [q.glow, 0] }; return q;
}
{ const V = class { set() {} }, f = uniforms({ Vector2: V, Vector3: V, Vector4: V }); f.uLightA = f.uLightB = { value: new V() }; for (const t of TAPES) for (let i = 0; i < t.frames; i++) pose(f, t.name, i / t.frames, i); }
