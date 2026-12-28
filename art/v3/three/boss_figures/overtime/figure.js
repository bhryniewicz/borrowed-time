// Boss overtime „Pan Nadgodzina” w stylu małych demonów (29.12.2026, ROBOCZE): bryła SDF i pozy dla ../../bossy/kit
// (render.mjs → toy.py → pack_same.py). Wzór: ilustracja autora 3 (boss_splash_overtime) – kaptur bez twarzy, zegar w piersi,
// wahadło w szczelinie szaty, wieniec zębaty za głową, krążące zębatki, szpony. Jednostka = 32 px taśmy, stopy (0,0), przód w prawo.
// Mat: 1 szata, 2 mrok, 3 szpony i kreski godzin, 4 żelazo, 5 wskazówki (świecą), 6 wahadło (świeci), 7 tarcza, 8 peleryna.
export const VIEW = { px: 64, pitch: .22, reach: [2.0, 1.9], body: [-6.6, 0, 6.6, 10.5] };
const v0 = [-8.5, -.8125, 8.5, 10.625];   // dokładnie kadr taśm 544×366, kotwica (272, 340)
export const TAPES = [
  { name: 'idle', frames: 12, fps: 8, loop: true, view: v0 },
  { name: 'walk', frames: 16, fps: 9.6, loop: true, px_s: 35, view: v0 },
  { name: 'attack', frames: 10, fps: 10, loop: true, view: v0, durations: [1, 1, 1, 1, 2, 1, 1, 1, 1, 1], hit: 5 },
  { name: 'hit', frames: 4, fps: 12, loop: false, view: v0, hit: 0 },
  { name: 'die', frames: 12, fps: 10, loop: false, view: v0, durations: [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2], hit: 6 },
];
const NG = 6;
export const GLSL = `
uniform float uPh,uBob,uLean,uTrail,uSway,uSq,uWd,uFade,uRing,uNod,uYaw,uRoll,uHm,uHh,uHl,uPen; uniform vec3 uHead,uClk,uPiv,uHalo;
uniform vec3 uArmL[3],uArmR[3],uFinL[20],uFinR[20]; uniform vec4 uGear[${NG}]; uniform float uGA[${NG}];
vec3 body(vec3 p){p.y=(p.y-uBob)/uSq; float k=clamp(p.y/10.,0.,1.2); p.x=(p.x-uLean*k*k)/uWd; p.z/=mix(1.,uWd,.4); return p;}
float robe(vec3 p){
 float t=clamp((7.4-p.y)/7.4,0.,1.05),cx=-uTrail*pow(t,1.7)+.22*sin(t*4.2-uPh)*t*uSway; vec2 q=p.xz-vec2(cx,-.1*t); float a=atan(q.x,q.y);
 float f=sin(a*7.+t*1.5+.35*sin(p.y+uPh))*.6+sin(a*12.-t*2.+1.7)*.3;
 float r=(mix(1.15,2.75,pow(t,1.25))+.35*exp(-pow((t-1.)*6.,2.)))*(1.+(.02+.085*t)*f); float d=(length(q*vec2(1.,1.22))-r)*.6;
 float hem=1.05*pow(abs(sin(a*3.5+.5+.10*sin(uPh))),2.2)+.25*vn(vec2(a*4.,3.))-.1;
 return smax(max(d,(hem-p.y)*.5),p.y-7.7,.3);
}
float mantle(vec3 p){
 float t=(8.1-p.y)/2.6,tt=clamp(t,0.,1.25); vec2 q=p.xz-vec2(-.05,-.1); float a=atan(q.x,q.y);
 float f=sin(a*6.+1.+tt)*.6+sin(a*10.-tt*2.)*.3, r=mix(.75,2.15,pow(tt,.55))*(1.+(.02+.07*tt)*f);
 float d=(length(q*vec2(1.,1.42))-r)*.6, hem=5.55+.95*pow(abs(sin(a*3.5+.2)),2.)+.3*vn(vec2(a*5.,7.));
 d=smax(max(d,(hem-p.y)*.6),p.y-8.2,.35);
 d=smin(d,cap(p,vec3(-1.5,7.1,-.1),vec3(-2.75,7.95,-.2),.55,.05),.35);
 return smin(d,cap(p,vec3(1.35,7.1,-.1),vec3(2.45,7.65,-.2),.5,.05),.35);
}
float sleeve(vec3 p,vec3 s,vec3 e,vec3 w,float sg){
 float d=smin(cap(p,s,e,.72,.74),cap(p,e,w,.70,.92),.35); vec3 u=normalize(w-e); float k=sin(uPh+sg)*.16*uSway;
 d=smin(d,cap(p,mix(e,w,.85)-vec3(0,.3,0),w+vec3(-.35*sg+k,-2.35,-.1),.52,.05),.3);
 d=smin(d,cap(p,mix(e,w,.35)-vec3(0,.3,0),mix(e,w,.4)+vec3(-.3*sg+k,-2.0,-.05),.52,.05),.3);
 d=smin(d,cap(p,mix(s,e,.8)-vec3(0,.3,0),mix(s,e,.8)+vec3(-.15*sg+k,-1.75,-.05),.45,.05),.3);
 d+=.05*sin(along(p,s,e)*7.+along(p,e,w)*7.+p.y*1.2);
 return smax(d,-(length(p-(w+u*.5))-.72),.10)*.8;
}
// płat peleryny na barku i ramieniu: strzępiasty brzeg, leży na rękawie
float flap(vec3 p,vec3 s,vec3 e){
 vec3 a=s+vec3(0,.25,0),b=mix(s,e,.62)+vec3(0,.10,0); float g=along(p,a,b),d=cap(p,a,b,.95,1.02);
 float edge=.80+.20*abs(sin(p.y*2.6+p.z*1.5+uPh*0.)); d=max(d,(dot(p-a,normalize(b-a))-length(b-a)*edge)*.8);
 return max(d,(b.y-.55-.45*abs(sin(p.x*3.1))-p.y)*.7)*.85;
}
vec2 hood(vec3 p){
 vec3 q=(p-uHead)/1.24; q.xy*=rot(uNod); q.xz*=rot(-uYaw); float bd=length(q)-2.1; if(bd>1.)return vec2(bd,8.);
 float o=ell(q,vec3(.98,1.12,1.0)); o=smin(o,cap(q,vec3(-.02,.62,-.3),vec3(-.12,1.32,-.7),.52,.12),.45);
 o=smin(o,cap(q,vec3(0,-.6,-.1),vec3(0,-1.1,-.2),.85,1.05),.4);
 o+=.035*sin(q.y*4.+q.z*5.)*smoothstep(.6,-.3,q.z);
 vec3 c=q-vec3(0,-.14,.95); float in_=ell(c,vec3(.66,.90,1.3)); float d=smax(o,-in_,.08);
 float lip=max(abs(in_)-.10,abs(o)-.10); d=smin(d,lip,.06);
 return vec2(d*1.05,(in_<.02&&q.z<.80)?2.:8.);
}
float gear(vec3 p,float R,float n,float a){
 float bd=length(p)-R*1.5; if(bd>.6)return bd; p.xy*=rot(a); float r=length(p.xy),g=atan(p.y,p.x);
 float d=max(r-R*(1.+.17*clamp(cos(g*n)*3.,-1.,1.)),R*.60-r); vec2 q=abs(p.xy); d=min(d,max(min(q.x,q.y)-R*.13,r-R*.8)); d=min(d,r-R*.30);
 return max(d*.8,abs(p.z)-.14);
}
float halo(vec3 p){
 vec3 q=p-uHalo; float r=length(q.xy),g=atan(q.x,q.y); float bd=max(abs(r-2.1)-.5,abs(q.z)-.3); if(bd>.6)return bd;
 float d=max(r-(2.2+.17*clamp(cos((g-uRing)*24.)*3.,-1.,1.)),1.78-r);
 float gap=min(abs(g-1.02)-.17,abs(g+.62)-.12); d=max(d,-gap*r);
 return max(d*.8,abs(q.z)-.16);
}
float claw(vec3 p,vec3 w,vec3 f[20]){
 float bd=length(p-w)-2.7; if(bd>.8)return bd; float d=9.; vec3 m=(f[4]+f[8])*.5; 
 for(int i=0;i<5;i++){vec3 a=f[i*4],b=f[i*4+1],c=f[i*4+2],e=f[i*4+3]; d=min(d,min(cap(p,a,b,.21,.19),min(cap(p,b,c,.21,.16),cap(p,c,e,.18,.04))));}
 return min(smin(d,cap(p,w,m,.34,.42),.10),9.);
}
vec2 clock(vec3 p){
 vec3 q=p-uClk; float bd=length(q)-1.75; if(bd>.6)return vec2(bd,4.); q.yz*=rot(uPitch); q.xy*=rot(uRoll);
 float r=length(q.xy),a=atan(q.x,q.y); vec2 o=vec2(max(r-1.32,abs(q.z+.1)-.25),4.); o=U(o,vec2(torZ(q-vec3(0,0,.13),1.27,.17),4.));
 float s=6.28318/8.,b=mod(a+s*.5,s)-s*.5; o=U(o,vec2(length(vec3(r*sin(b),r*cos(b)-1.29,q.z-.27))-.13,3.));
 o=U(o,vec2(max(r-1.13,abs(q.z-.05)-.13),7.));
 s=6.28318/12.; float h=floor(a/s+.5); b=a-h*s; bool big=mod(h+12.,3.)<.5; vec2 k=vec2(r*sin(b),r*cos(b)-(big?.90:.95));
 o=U(o,vec2(max(max(abs(k.x)-(big?.085:.05),abs(k.y)-(big?.15:.08)),abs(q.z-.2)-.06),3.));
 vec2 m=q.xy*rot(uHm),n=q.xy*rot(uHh),l=q.xy*rot(uHl);
 float x=max(abs(m.x)-.075,abs(m.y-.36)-.42); x=min(x,(abs(m.x)*1.2+abs(m.y-.68)-.22)*.6);
 float y=max(abs(n.x)-.09,abs(n.y-.22)-.28); y=min(y,(abs(n.x)+abs(n.y-.50)-.21)*.6);
 y=min(y,max(abs(l.x)-.065,abs(l.y-.34)-.40)); y=min(y,(abs(l.x)*1.1+abs(l.y-.62)-.17)*.6);
 o=U(o,vec2(max(min(x,y),abs(q.z-.30)-.07),5.)); return U(o,vec2(length(q-vec3(0,0,.32))-.16,3.));
}
vec2 pend(vec3 p){
 vec3 q=p-uPiv; q.yz*=rot(uPitch); q.xy*=rot(uPen); vec3 b=q+vec3(0,2.3,0);
 vec2 o=vec2(max(max(abs(q.x)-.10,abs(q.y+.95)-.95),abs(q.z)-.08),4.); o=U(o,vec2(max(max(abs(q.x)-.22,abs(q.y+1.45)-.13),abs(q.z)-.14),4.));
 o=U(o,vec2(ell(b,vec3(.52,.52,.22)),7.)); return U(o,vec2(torZ(b,.62,.14),6.));
}
vec2 map(vec3 p0){
 vec3 p=body(p0); float k=min(min(uSq,uWd),1.); vec2 r=vec2(robe(p),1.);
 // szczelina na wahadło: wycięcie z mrokiem w środku i żelazna rama po powierzchni szaty
 vec2 w=p.xy-vec2(.38,3.25); float hw=mix(1.02,.70,clamp(w.y/3.2+.5,0.,1.)); vec2 bx=abs(w)-vec2(hw-.4,1.75-.4); float ar=(min(max(bx.x,bx.y),0.)+length(max(bx,0.))-.4)*.9;
 float cl=r.x; float hole=max(ar,.35-p.z); if(-hole>cl-.02&&hole<.05)r.y=2.; r.x=max(cl,-hole);
 if(p.z>0.)r=U(r,vec2(max(abs(ar)-.11,abs(cl)-.13),4.));
 if(p.z>0.){float sx=abs(w.x)-(hw-.36); r=U(r,vec2(max(max(abs(sx)-.075,abs(w.y-.1)-1.30),abs(p.z-1.0)-.08),5.));
  vec2 st=p.xy-vec2(-1.02,3.3); st*=rot(.12); float kx=st.y-clamp(floor(st.y/.42+.5),-2.,2.)*.42; r=U(r,vec2(max(max(abs(st.x)-.20,abs(kx)-.075),abs(cl)-.09),3.));}
 float mn=mantle(p); r=U(r,vec2(mn,8.));
 r=vec2(r.x*k,r.y);
 r=U(r,vec2(sleeve(p0,uArmL[0],uArmL[1],uArmL[2],-1.),1.)); r=U(r,vec2(sleeve(p0,uArmR[0],uArmR[1],uArmR[2],1.),1.));
 r=U(r,vec2(min(flap(p0,uArmL[0],uArmL[1]),flap(p0,uArmR[0],uArmR[1])),8.)); r=U(r,hood(p0)); r=U(r,vec2(claw(p0,uArmL[2],uFinL),3.)); r=U(r,vec2(claw(p0,uArmR[2],uFinR),3.));
 r=U(r,clock(p0)); r=U(r,pend(p0)); r=U(r,vec2(halo(p0),4.));
 for(int i=0;i<${NG};i++)r=U(r,vec2(gear(p0-uGear[i].xyz,uGear[i].w,8.,uGA[i]),4.));
 r.x=max(r.x,.02-p0.y);
 if(uFade>0.){float n=vn(p0.xy*vec2(1.3,2.0)+7.)*.62+vn(p0.xy*vec2(2.9,3.7)+p0.z*.6)*.38; r.x=max(r.x,(uFade-n)*.35);}
 return r;
}
vec2 emit(vec3 p,float m){
 if(m>4.5&&m<5.5)return vec2(length(p-uClk)>1.5?.46:.66+.3*smoothstep(.1,.7,length(p.xy-uClk.xy)),0.); if(m>5.5&&m<6.5){vec3 q=p-uPiv;q.xy*=rot(uPen);return vec2(0.,.52+.30*smoothstep(-.5,.6,(q.y+2.3)*.8-q.x*.5));} return vec2(0.);
}`;
const F = ['uPh', 'uBob', 'uLean', 'uTrail', 'uSway', 'uSq', 'uWd', 'uFade', 'uRing', 'uNod', 'uYaw', 'uRoll', 'uHm', 'uHh', 'uHl', 'uPen'];
export const uniforms = (T) => { const v = (n) => ({ value: Array.from({ length: n }, () => new T.Vector3()) }), o = { uArmL: v(3), uArmR: v(3), uFinL: v(20), uFinR: v(20), uGear: { value: Array.from({ length: NG }, () => new T.Vector4()) }, uGA: { value: new Float32Array(NG) } };
  for (const k of ['uHead', 'uClk', 'uPiv', 'uHalo']) o[k] = { value: new T.Vector3() }; for (const k of F) o[k] = { value: 0 }; return o; };
const lerp = (a, b, t) => a + (b - a) * t, mix = (a, b, t) => a.map((x, i) => lerp(x, b[i], t)), add = (a, b, k = 1) => a.map((x, i) => x + b[i] * k), P2 = Math.PI * 2;
const norm = (a) => { const l = Math.hypot(...a); return a.map((x) => x / l); }, cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const REST = { bob: 0, lean: .15, trail: .25, sway: 1, sq: 1, wd: 1, nod: .05, yaw: -.42, roll: 0, hm: 0, hh: 2.05, pen: 0, curl: .42, spread: 1, fade: 0, fly: 0, halo: 0,
  L: [[-1.5, 7.0, .1], [-3.2, 6.35, .5], [-4.6, 5.6, .9]], R: [[1.5, 6.9, .1], [2.95, 5.95, .5], [4.1, 5.0, .9]], hl: [-.72, -.55, .3], hr: [.72, -.6, .3], glowA: 1, glowB: 1 };
const blend = (a, b, t) => { const o = {}; for (const k in a) o[k] = b[k] === undefined ? a[k] : Array.isArray(a[k]) ? (Array.isArray(a[k][0]) ? a[k].map((x, i) => mix(x, b[k][i], t)) : mix(a[k], b[k], t)) : lerp(a[k], b[k], t); return o; };
const P = (o) => ({ ...REST, ...o });
const WIND = P({ lean: -1.0, trail: -.15, nod: -.12, roll: -.12, hm: -1.5, hh: 1.3, pen: -.27, curl: .12, spread: 1.35, L: [[-1.5, 7.0, .1], [-3.1, 5.9, .5], [-4.3, 4.8, .9]], hl: [-.65, -.7, .3], R: [[1.4, 7.1, .2], [2.6, 7.9, .7], [3.4, 8.9, 1.2]], hr: [.35, .9, .3], glowA: 1.2, glowB: 1.15 });
const SLAM = P({ lean: 1.7, trail: 1.1, nod: .2, roll: .1, hm: 1.3, hh: 2.6, pen: .29, curl: .6, spread: 1.15, L: [[-1.4, 7.1, .1], [-3.2, 7.3, .4], [-4.7, 7.4, .8]], hl: [-.85, .15, .3], R: [[1.7, 6.7, .4], [3.5, 5.4, 1.1], [5.0, 4.0, 1.7]], hr: [.8, -.6, .3], glowA: 1.25, glowB: 1.2 });
const FLINCH = P({ lean: -1.35, trail: -.35, nod: -.25, roll: -.2, hm: -2.6, hh: 3.6, pen: .31, curl: .05, spread: 1.5, L: [[-1.6, 7.0, .1], [-3.0, 5.7, .6], [-4.3, 4.5, 1.0]], hl: [-.6, -.7, .3], R: [[1.4, 7.0, .1], [2.8, 6.8, .6], [4.0, 6.9, 1.1]], hr: [.7, .5, .3], glowA: 1.25, glowB: 1.2, fly: .55 });
const HEAP = P({ bob: 0, lean: .7, trail: .2, sq: .40, wd: 1.38, nod: .55, yaw: -.3, roll: .35, pen: .1, curl: .9, spread: .9, L: [[-1.7, 2.6, .5], [-3.3, 1.9, .9], [-4.5, 1.25, 1.2]], hl: [-.85, -.25, .4], R: [[2.0, 2.4, .5], [3.4, 1.7, .9], [4.5, 1.15, 1.2]], hr: [.85, -.25, .4], glowA: .7, glowB: .6, fly: 1 });
// zębatki: spoczynek [x, y, z, R, kierunek], odrzut od środka i spadanie w śmierci
const G = [[-3.95, 8.55, -.6, .72, 1], [-5.35, 7.35, -.4, .42, -1], [3.55, 8.95, -.6, .50, -1], [4.75, 7.45, -.5, .74, 1], [-3.55, 2.6, 2.4, .50, 1], [6.0, 6.3, -.3, .40, -1]];
const TOOTH = P2 / 8;
export function pose(U, name, u, i) {
  let q = P({}), ph = u * P2, spin = 0, fall = 0, ring = 0, orb = ph; const s = Math.sin(ph), c = Math.cos(ph);
  if (name === 'idle') { q.bob = -.0; q.sq = 1 - .016 * (1 - c); q.pen = .24 * Math.sin(ph); q.L = q.L.map((v, k) => add(v, [0, -.09 * k * (1 - Math.cos(ph - .5)), 0])); q.R = q.R.map((v, k) => add(v, [0, -.08 * k * (1 - Math.cos(ph - .8)), 0])); q.curl += .14 * Math.sin(ph - 1.1); q.nod += .025 * s;
    // wskazówka tyka w przód i odskakuje: na końcu pętli wraca
    q.hm += [0, 0, .13, .13, .26, .26, .39, .39, .52, .52, -.14, 0][i]; q.hh += [0, 0, 0, .04, .04, .04, .08, .08, .08, .08, -.04, 0][i]; q.glowA = 1 + .12 * (i % 2 ? 0 : 1); q.glowB = 1 + .15 * Math.abs(s); spin = u * TOOTH; ring = u * P2 / 24; }
  if (name === 'walk') { const st = Math.sin(ph), d2 = Math.cos(ph * 2); q.lean = .95 + .16 * d2; q.trail = 1.0 + .3 * Math.sin(ph * 2 - .9); q.sway = 1.8; q.sq = 1 - .022 * (1 + Math.cos(ph * 2 + .6)); q.pen = .29 * st; q.nod = .14 + .04 * d2; q.roll = .05 * st; q.yaw = -.5 + .05 * st; q.curl = .45 + .2 * Math.sin(ph - 1);
    q.L = [REST.L[0], add(REST.L[1], [.25 * s, .15 * c, .2 * s]), add(REST.L[2], [.55 * s, .4 * c, .4 * s])]; q.R = [REST.R[0], add(REST.R[1], [-.2 * s, -.15 * c, -.2 * s]), add(REST.R[2], [-.45 * s, -.35 * c, -.4 * s])];
    q.hm += u * P2; q.hh += .1 * s; q.glowB = 1 + .18 * Math.abs(st); spin = u * TOOTH * 2; ring = u * P2 / 24 * 2; }
  if (name === 'attack') { const K = [[REST, WIND, .4], [REST, WIND, .85], [WIND, WIND, 1], [WIND, WIND, 1], [WIND, SLAM, .45], [SLAM, SLAM, 1], [SLAM, SLAM, 1], [SLAM, REST, .25], [SLAM, REST, .62], [SLAM, REST, .9]][i]; q = blend(K[0], K[1], K[2]); q.sway = 1.4;
    if (i === 3) { q.lean -= .15; q.curl = -.05; q.pen -= .06; } if (i === 6) { q.lean += .12; q.R = q.R.map((v, k) => add(v, [.05 * k, -.12 * k, 0])); q.pen = .2; } if (i === 7) q.pen = -.3; if (i === 8) q.pen = -.12;
    q.fly = [0, .1, .15, .15, .1, .35, .3, .2, .1, 0][i]; spin = [.05, .12, .2, .25, .5, .8, .9, .95, .98, 1][i] * TOOTH; ring = spin / 3; orb = 0; }
  if (name === 'hit') { q = blend(REST, FLINCH, [1, .8, .45, .15][i]); q.hm += [0, 2.2, 4.0, 6.0][i]; q.hh += [0, -1, -2, -.5][i]; q.pen = [.31, -.3, .2, -.1][i]; ph = i * .7; orb = 0; spin = [-.5, -.3, -.15, 0][i]; }
  if (name === 'die') { q = i < 3 ? blend(FLINCH, FLINCH, 0) : blend(FLINCH, HEAP, [0, 0, 0, .18, .45, .78, 1, 1, 1, 1, 1, 1][i]); if (i === 1) { q.lean -= .2; q.pen = -.29; } if (i === 2) { q.lean += .25; q.pen = .3; }
    if (i === 6) { q.sq = .34; q.wd = 1.46; } if (i > 6) { q.sq -= (i - 6) * .022; }
    q.hm = -2.6 - i * 1.15; q.hh = 3.6 - i * .5; if (i > 4) q.pen = [.2, .5, .35, .2, .1, .1, .1][i - 5]; ph = i * .7; orb = 0; spin = -i * .3; fall = [0, 0, 0, .05, .2, .5, .85, 1, 1, 1, 1, 1][i]; q.fly = [.5, .6, .65, .7, .8, .9, 1, 1, 1, 1, 1, 1][i];
    q.fade = [0, 0, 0, 0, 0, 0, 0, .22, .36, .48, .58, .68][i]; q.glowA = [1.2, 1.2, 1, 1.2, .9, 1, 1.2, .8, .6, .4, .3, .2][i]; q.glowB = [1.2, 1.1, 1.1, 1, .9, .8, 1.1, .7, .5, .35, .25, .2][i]; }
  const W = (v) => { const k = Math.min(1.2, Math.max(0, v[1] / 10)); return [v[0] * q.wd + q.lean * k * k, v[1] * q.sq + q.bob, v[2] * lerp(1, q.wd, .4)]; };
  for (const [k, n] of [['bob', 'uBob'], ['lean', 'uLean'], ['trail', 'uTrail'], ['sway', 'uSway'], ['sq', 'uSq'], ['wd', 'uWd'], ['fade', 'uFade'], ['nod', 'uNod'], ['yaw', 'uYaw'], ['roll', 'uRoll'], ['hm', 'uHm'], ['hh', 'uHh'], ['pen', 'uPen']]) U[n].value = q[k];
  U.uHl.value = (name === 'walk' ? .15 * s : q.hm * .5) - 1.75;   // w marszu druga wskazówka robi pełny obrót, ta nie (pętla)
  U.uPh.value = ph; U.uRing.value = ring;
  const heap = name === 'die' && i > 2 ? Math.min(1, [0, 0, 0, .18, .45, .78, 1, 1, 1, 1, 1, 1][i]) : 0;
  const up = (v, m) => { const w = W(v); return [w[0], Math.max(w[1], m), w[2] + heap * .7]; };   // sztywne części nie wchodzą w posadzkę
  const clk = up([.18, 6.64, 1.95], 1.75), head = up([.42, 8.42, .30], 2.0); if (heap) { head[0] += heap * 1.4; clk[0] -= heap * .35; }
  const piv = up([.33, 5.15, 1.9], 1.2); if (heap) { piv[1] = lerp(piv[1], 3.15, heap); piv[0] -= heap * 2.5; piv[2] += heap * .5; }
  U.uClk.value.set(...clk); U.uHead.value.set(...head); U.uPiv.value.set(...piv); const hal = W([.15, 8.0, -1.3]); if (heap) hal[1] = lerp(hal[1], 1.5, heap); U.uHalo.value.set(hal[0] - q.fly * .15, hal[1], hal[2]);
  const arm = name === 'die' && i > 2 ? (v) => v : (v) => { const k = Math.min(1.2, v[1] / 10); return [v[0] + q.lean * k * k, v[1] * (.5 + .5 * q.sq), v[2]]; };
  const A = q.L.map(arm), Z = q.R.map(arm); A.forEach((v, k) => U.uArmL.value[k].set(...v)); Z.forEach((v, k) => U.uArmR.value[k].set(...v));
  const hand = (out, wr, dir0, sg) => { const d = norm(dir0), side = norm(cross(d, [0, .25, 1])).map((x) => x * sg), dn = [0, -.35, .9], w = add(wr, d, .62);
    for (let f = 0; f < 5; f++) { const th = f === 4, o = th ? 1.1 : (f - 1.5) * .34; let dir = norm(add(add(d, side, o * q.spread), dn, th ? .4 : 0)), at = add(add(w, side, th ? .30 : (f - 1.5) * .27), d, th ? -.25 : .12 - Math.abs(f - 1.5) * .08); out[f * 4].set(...at);
      [th ? .45 : .62, th ? .40 : .55, th ? .42 : .66].forEach((l, k) => { const a = q.curl * (k + .3) * .85 + .04 * f; dir = norm(add(dir.map((x) => x * Math.cos(a)), [0, -1, .15], Math.sin(a) * .85)); at = add(at, dir, l); if (heap) at[1] = Math.max(at[1], .22); out[f * 4 + k + 1].set(...at); }); } };
  hand(U.uFinL.value, A[2], q.hl, 1); hand(U.uFinR.value, Z[2], q.hr, -1);
  G.forEach(([x, y, z, R, dr], k) => { const o = orb + k * 1.7, still = name === 'idle' || name === 'walk'; let gx = x + (still ? .12 * Math.sin(o) : .12 * Math.sin(k * 1.7)) + q.lean * .35, gy = y + (still ? .16 * Math.cos(o) : .16 * Math.cos(k * 1.7)); const dx = x - .3, dy = y - 6, l = Math.hypot(dx, dy);
    gx += dx / l * q.fly * .7; gy += dy / l * q.fly * .55; if (fall) { const t = Math.min(1, fall * (1 + .15 * (k % 3))); gy = lerp(gy, R * 1.0 + .1, t * t); gx += dr * .3 * t; }
    gx = Math.max(-8.2 + R * 1.2, Math.min(8.2 - R * 1.2, gx)); gy = Math.min(gy, 10.2 - R * 1.2); U.uGear.value[k].set(gx, gy, z, R); U.uGA.value[k] = dr * spin * (name === 'die' ? 2 : 1); });
  const bobAt = [piv[0] - Math.sin(q.pen) * -2.3, piv[1] - Math.cos(q.pen) * 2.3, piv[2] + .4];
  U.uLightA.value.set(clk[0], clk[1], clk[2] + .7); U.uLightB.value.set(...bobAt);
  const T = TAPES.find((t) => t.name === name); (T.info ??= [])[i] = { glow: [q.glowA, q.glowB], fade: q.fade }; return q;
}
{ const fake = uniforms({ Vector3: class { set() {} }, Vector4: class { set() {} } }); fake.uLightA = fake.uLightB = { value: { set() {} } }; for (const t of TAPES) for (let i = 0; i < t.frames; i++) pose(fake, t.name, i / t.frames, i); }
