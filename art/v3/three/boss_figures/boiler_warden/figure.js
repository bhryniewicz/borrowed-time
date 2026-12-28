// Dozorca kotłowni (boiler_warden) – figura w sali w stylu małych demonów (29.12.2026, ROBOCZE), z ilustracji 1 autora: bryła i pozy.
// Jednostki: 1 = 32 px taśmy, stopy y=0, x w prawo (przód), z do widza. Materiały: 1 szata, 2 mrok kaptura i piersi, 3 kość,
// 4 żelazo, 5 szkło latarni, 6 płomień w piersi, 7 mosiężne soczewki, 8 kaptur, peleryna i rękawy, 9 fartuch palacza, 10 pas.
// Pozy ręki latarni, `swing`, `lean` i `bob` są podstawą tablicy HAND w scripts/ui/boss_fx/boiler_warden.gd.
export const VIEW = { px: 64, pitch: .27, reach: [3.0, 2.0], body: [-5.2, 0, 4.6, 11.3] };   // px bufora na jednostkę
const wide = [-7.0, -1.8, 6.6, 12.4], big = [-8.2, -1.8, 10.0, 12.8];
export const TAPES = [
  { name: 'idle', frames: 8, fps: 6, loop: true, view: wide },
  { name: 'walk', frames: 12, fps: 8, loop: true, px_s: 45, view: wide },
  { name: 'attack', frames: 8, fps: 10, loop: true, view: big, durations: [2, 2, 1, 1, 1, 2, 1, 1], hit: 4 },
  { name: 'hit', frames: 3, fps: 12, loop: false, view: wide, hit: 0 },
  { name: 'die', frames: 10, fps: 10, loop: false, view: wide, durations: [1, 1, 1, 1, 1, 1, 2, 2, 2, 2], hit: 5 },
];
export const GLSL = `
uniform float uPh,uBob,uLean,uTrail,uSway,uSwing,uWheel,uYaw,uNod,uFade; float gMat; uniform vec3 uArmL[3],uArmR[3],uFing[20],uHose[13];
vec3 body(vec3 p){p.y-=uBob; float k=clamp(p.y/10.,0.,1.2); p.x-=uLean*k*k; return p;}
float gFold;
float robe(vec3 p){
 float t=clamp((7.4-p.y)/7.4,0.,1.15),cx=-uTrail*pow(t,1.7)+.32*sin(t*4.6-uPh)*t*uSway,cz=-.15*t;
 vec2 q=p.xz-vec2(cx,cz); float a=atan(q.x,q.y);
 float f=sin(a*5.+t*2.6+.5*sin(p.y*1.2+uPh)+.8)*.55+sin(a*8.-t*3.4+1.7+.4*sin(uPh+p.y))*.36+sin(a*13.+p.y*.8)*.14;
 float r=(mix(.80,2.35,pow(t,1.15))+.30*exp(-pow((t-.08)*7.,2.)))*(1.+(.03+.19*t)*f);
 float d=(length(q*vec2(1.,1.15))-r)*.55;
 float ax=q.x-.10-.05*sin(p.y*1.7+uPh),aw=.50+.34*t,ab=1.15+.30*sin(ax*9.);
 gMat=1.; if(q.y>0.&&p.y<4.7){float u=abs(ax)-aw; d-=.10*smoothstep(.04,-.04,u)*smoothstep(ab-.05,ab+.05,p.y); if(u<0.&&p.y>ab)gMat=9.;}
 float bl=abs(p.y-4.72-.10*q.x); d-=.13*smoothstep(.27,.21,bl); if(bl<.25)gMat=10.;
 float hem=-uBob+.10+.62*pow(abs(sin(a*2.5+.7+.12*sin(uPh))),2.)+.30*vn(vec2(a*4.,3.));
 return smax(max(d,(hem-p.y)*.5),p.y-7.9,.3);
}
float tails(vec3 p){
 float d=9.;
 for(int i=0;i<5;i++){float k=float(i); float w=sin(uPh+k*1.3)*.22*uSway,v=sin(uPh+k*1.3-1.1)*.38*uSway;
  vec3 a=vec3(-.6-.25*k-uTrail*.15,3.9-.62*k,.75-.3*k),b=a+vec3(-1.0-.75*uTrail,-.72+w,.15),c=b+vec3(-.7-.75*uTrail,-.30+.16*k+v,.05);
  vec3 q=p; q.z=(q.z-a.z)*.7+a.z;
  d=min(d,min(cap(q,a,b,.55,.36),cap(q,b,c,.36,.03)));}
 return d*.8;
}
float mantle(vec3 p){
 float t=(8.3-p.y)/3.0; vec2 q=p.xz-vec2(-.12*t,-.15); float a=atan(q.x,q.y),tt=clamp(t,0.,1.2);
 float f=sin(a*6.+1.+tt*1.5)*.55+sin(a*11.-tt*2.)*.3; float r=mix(.62,1.95,pow(tt,.62))*(1.+(.03+.10*tt)*f);
 float d=(length(q*vec2(1.,1.25))-r)*.6; float hem=5.15+.75*pow(abs(sin(a*3.5+.4)),2.)+.35*vn(vec2(a*5.,7.));
 return smax(max(d,(hem-p.y)*.6),p.y-8.5,.4);
}
float sleeve(vec3 p,vec3 s,vec3 e,vec3 w,float drape){
 float h=along(p,s,e),g=along(p,e,w); float d=smin(cap(p,s,e,.72,.66),cap(p,e,w,.62,.86),.4);
 vec3 lo=w+vec3(-.25,-drape,-.05); lo=mix(lo,e+vec3(0,-drape,0),.35);
 d=smin(d,cap(p,mix(e,w,.55),lo,.60,.12),.55); d=smin(d,cap(p,e+vec3(0.,-.1,0.),mix(e,s,.15)+vec3(-.1,-drape*.8,.1),.5,.08),.5);
 float w1=vn(p.xy*1.3+3.)*4.; float f=sin((g*2.2+h*1.4+p.y*1.1-p.x*.5)*2.6+w1)*.055+sin((p.x*.8+p.y*.7)*3.4+w1*.7)*.035;
 vec3 u=normalize(w-e); d=smax(d+f,-(length(p-(w+u*.42))-.62),.12);
 return d*.75;
}
vec2 hood(vec3 p){
 vec3 q=(p-vec3(.48,8.55,.30))/1.27; q.xy*=rot(uNod); q.xz*=rot(-uYaw);
 float o=ell(q,vec3(.92,1.18,1.08)); o=smin(o,cap(q,vec3(0,.65,-.35),vec3(0,1.28,-.95),.52,.10),.5); o=smin(o,cap(q,vec3(0,-.75,-.1),vec3(0,-1.5,-.35),.72,1.05),.5);
 o+=.05*sin(q.y*3.2+q.z*4.+vn(q.yz*1.6+5.)*4.)*smoothstep(.75,-.4,q.z)+.018*sin(q.z*6.+q.y*4.);
 float in_=ell(q-vec3(0,-.12,.95),vec3(.60,.92,1.45));
 float d=smax(o,-in_,.10); return vec2(d*1.0,(in_<.03&&q.z<.72)?2.:8.);
}
vec2 lantern(vec3 p0){
 vec3 p=p0-uArmR[2]; p.xy*=rot(-uSwing); p.y+=.02; float bd=length(p-vec3(0,-2.6,0))-2.9; if(bd>1.)return vec2(bd,4.);
 float d=torZ(p+vec3(0,.42,0),.42,.10);
 d=min(d,cyl(p+vec3(0,1.02,0),.24,.16)); d=min(d,cone(p*vec3(1,-1,1)-vec3(0,1.12,0),.42,.98,.62)); d=min(d,cyl(p+vec3(0,1.86,0),1.12,.09)); d=min(d,cyl(p+vec3(0,1.32,0),.66,.05));
 vec3 q=p; float a=atan(q.z,q.x)+.2,n=7.,s=6.28318/n; a=mod(a+s*.5,s)-s*.5; float r=length(q.xz); q=vec3(r*cos(a),q.y,r*sin(a));
 float bow=1.0+.07*cos((p.y+2.75)*1.5); d=min(d,max(length(q.xz-vec2(bow,0.))-.075,abs(p.y+2.75)-.88));
 d=min(d,torY(p+vec3(0,2.18,0),1.05,.07)); d=min(d,torY(p+vec3(0,3.36,0),1.07,.08));
 d=min(d,cyl(p+vec3(0,3.68,0),1.13,.10)); d=min(d,cone(p*vec3(1,-1,1)-vec3(0,3.76,0),1.0,.42,.55)); d=min(d,length(p+vec3(0,4.45,0))-.24);
 return U(vec2(d,4.),vec2(cyl(p+vec3(0,2.75,0),.80,.85),5.));
}
vec2 works(vec3 p){
 float bd=length(p-vec3(-1.2,9.0,-.9))-2.7; if(bd>1.)return vec2(bd,4.);
 vec3 q=p-vec3(-2.05,9.15,-.9); q.xy*=rot(uWheel); float d=torZ(q,1.12,.15); for(int i=0;i<3;i++){d=min(d,max(length(q.yz)-.085,abs(q.x)-1.1)); q.xy*=rot(1.0472);} d=min(d,length(q)-.26);
 vec3 g=p-vec3(-1.35,8.55,-.35); g.xy*=rot(-uWheel*2.); float a=atan(g.y,g.x); d=min(d,torZ(g,.50+.05*sign(sin(a*9.)),.13)*.8);
 vec3 e=p-vec3(-2.25,7.45,-.6); e.xy*=rot(uWheel*2.); a=atan(e.y,e.x); d=min(d,torZ(e,.44+.05*sign(sin(a*8.)),.12)*.8); d=min(d,length(e)-.15);
 d=min(d,cap(p,vec3(-.75,7.6,-1.),vec3(-.62,9.7,-1.),.42,.40)); d=min(d,cyl(p-vec3(-.62,9.72,-1.),.52,.10)); d=min(d,torZ(p-vec3(-.48,10.42,-.95),.50,.13));
 d=min(d,cap(p,vec3(-2.05,9.15,-1.),vec3(-.8,8.2,-1.),.13,.16)); d=min(d,cap(p,vec3(-2.25,7.45,-.7),vec3(-.8,7.5,-1.),.12,.14));
 float l=min(ell(p-vec3(-1.35,8.55,-.35),vec3(.38,.38,.12)),ell(p-vec3(-.48,10.42,-.95),vec3(.38,.38,.1)));
 return U(vec2(d,4.),vec2(l,7.));
}
float claw(vec3 p){
 float d=9.,bd=length(p-uArmL[2])-2.7; if(bd>.8)return bd; vec3 w=uArmL[2];
 for(int i=0;i<5;i++){vec3 a=uFing[i*4],b=uFing[i*4+1],c=uFing[i*4+2],e=uFing[i*4+3]; float f=min(cap(p,a,b,.23,.20),min(cap(p,b,c,.22,.17),cap(p,c,e,.18,.03))); d=smin(d,f,.05); d=smin(d,cap(p,w,a,.36,.24),.12);}
 return d;
}
vec3 gChest;
vec2 map(vec3 p0){
 vec3 p=body(p0); 
 vec3 b=(p-vec3(-.6,5.,0.))/vec3(1.05,1.,1.); vec2 r=vec2(9.,1.);
 float rob=robe(p),rm=gMat,tl=tails(p),cl=smin(rob,tl,.45); if(tl<rob)rm=1.;
 float m=mantle(p); m=smin(m,sleeve(p,uArmL[0],uArmL[1],uArmL[2],1.7),.28); m=smin(m,sleeve(p,uArmR[0],uArmR[1],mix(uArmR[1],uArmR[2],.50),1.5),.28);
 float cm=m<cl?8.:rm; cl=min(cl,m);
 vec3 c=p-vec3(.38,6.15,1.15); float hole=ell(c,vec3(.62,1.05,.95)); cl=smax(cl,-hole,.12);
 r=vec2(cl,hole<.10?2.:cm); r=U(r,vec2(ell(c-vec3(.0,-.08,-.35),vec3(.44,.74,.36)),6.));
 float rb=9.; for(int i=0;i<3;i++){float y=.60-.60*float(i); vec3 q=c-vec3(0,y,-.42); q.yz*=rot(.25); rb=min(rb,max(torY(q,.56,.07),-q.z));} r=U(r,vec2(rb,3.));
 vec2 h=hood(p); r.x=smin(r.x,h.x,.10)<min(r.x,h.x)-.001&&h.y>7.&&r.y>7.?smin(r.x,h.x,.10):min(r.x,h.x); if(h.x<=r.x+.001)r.y=h.y;
 r=U(r,vec2(claw(p),3.)); r=U(r,works(p)); r=U(r,lantern(p));
 float hs=9.; for(int i=0;i<12;i++)hs=min(hs,cap(p,uHose[i],uHose[i+1],.16,.16)); r=U(r,vec2(hs,4.));
 float hd=cap(p,mix(uArmR[1],uArmR[2],.4),uArmR[2]+vec3(-.12,.05,.05),.22,.20); for(int i=0;i<4;i++){vec3 k=uArmR[2]+vec3(-.27+.18*float(i),.12,.12); hd=smin(hd,min(cap(p,k,k+vec3(.03,-.12,.22),.115,.10),cap(p,k+vec3(.03,-.12,.22),k+vec3(.02,-.42,.12),.10,.05)),.05);} r=U(r,vec2(hd,3.));
 vec3 k=p-vec3(.05-.38*uTrail*.4,4.72,1.55); float bu=max(max(abs(k.x)-.36,abs(k.y)-.36),abs(k.z)-.16); bu=max(bu,-max(max(abs(k.x)-.17,abs(k.y)-.17),-k.z)); r=U(r,vec2(bu,7.));
 vec3 ke=p-vec3(1.02-.15*uTrail,3.95,1.25); ke.xy*=rot(.5*uSwing); float ky=torZ(ke,.40,.085);
 for(int i=0;i<3;i++){vec3 q=ke; q.xy*=rot(-.5+.5*float(i)); float l=1.25-.18*abs(float(i)-1.); ky=min(ky,min(cap(q,vec3(0,-.4,.05),vec3(0,-l,.05),.085,.085),cap(q,vec3(0,-l+.08,.05),vec3(.24,-l+.08,.05),.09,.09)));} r=U(r,vec2(ky,7.));
 r.x=max(r.x,.02-p0.y);
 if(uFade>0.){float n=.55*vn(p0.xy*2.3+3.)+.45*vn(p0.xy*4.7+p0.yy*.0+9.); r.x=max(r.x,(uFade*1.15-n)*.25);}
 r.x*=.95; return r;
}
vec2 emit(vec3 p0,float m){
 vec3 p=body(p0); if(m>4.5&&m<5.5){vec3 q=p-uArmR[2]; q.xy*=rot(-uSwing); q.y+=2.85; float s=q.x-.26*sin(q.y*4.2+uPh); return vec2(.30+.95*exp(-s*s*22.)*smoothstep(.95,.3,abs(q.y))+.35*exp(-q.x*q.x*3.),0.);}
 if(m>5.5&&m<6.5)return vec2(0.,1.); return vec2(0.);
}`;
export const uniforms = (T) => { const v = (n) => ({ value: Array.from({ length: n }, () => new T.Vector3()) }), o = { uArmL: v(3), uArmR: v(3), uFing: v(20), uHose: v(13) }; for (const k of ['uPh', 'uBob', 'uLean', 'uTrail', 'uSway', 'uSwing', 'uWheel', 'uYaw', 'uNod', 'uFade']) o[k] = { value: 0 }; return o; };
const lerp = (a, b, t) => a + (b - a) * t, mix = (a, b, t) => a.map((x, i) => lerp(x, b[i], t)), add = (a, b, k = 1) => a.map((x, i) => x + b[i] * k), P2 = Math.PI * 2;
const norm = (a) => { const l = Math.hypot(...a); return a.map((x) => x / l); }, cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
// poza spoczynkowa: L = ręka szponów (z tyłu, ekran: lewo), R = ręka latarni
const REST = { bob: .5, lean: .5, trail: 1.0, sway: 1, swing: 0, wheel: 0, yaw: -.62, nod: .06, curl: .45, spread: 1,
  L: [[-1.05, 7.35, .35], [-2.45, 6.75, .75], [-3.55, 6.15, 1.25]], R: [[1.05, 7.3, .4], [2.05, 6.85, .75], [3.15, 7.35, .85]], hand: [-.72, -.62, .3], glowA: 1, glowB: 1 };
const blend = (a, b, t) => { const o = {}; for (const k in a) o[k] = b[k] === undefined ? a[k] : Array.isArray(a[k]) ? (Array.isArray(a[k][0]) ? a[k].map((x, i) => mix(x, b[k][i], t)) : mix(a[k], b[k], t)) : lerp(a[k], b[k], t); return o; };
const WIND = { lean: -1.0, trail: .3, swing: -.45, yaw: -.7, nod: -.12, curl: .15, spread: 1.4, L: [[-1.05, 7.4, .4], [-2.3, 7.9, .9], [-3.1, 9.0, 1.3]], R: [[1.0, 7.4, .3], [2.0, 7.7, .6], [3.0, 9.4, .7]], hand: [-.3, .9, .3], glowA: 1.35, glowB: 1.3 };
const SLAM = { bob: .15, lean: 2.6, trail: 2.7, swing: .95, yaw: -.55, nod: .28, curl: .7, spread: 1.2, L: [[-.9, 7.2, .8], [.2, 6.6, 1.7], [1.5, 5.9, 2.3]], R: [[1.1, 7.2, .4], [2.2, 6.9, .8], [3.4, 6.7, .9]], hand: [.8, -.55, .3], glowA: 1.9, glowB: 1.5 };
const FLINCH = { bob: .7, lean: -1.3, trail: .1, swing: .55, yaw: -.8, nod: -.3, curl: .05, spread: 1.7, L: [[-1.05, 7.4, .4], [-2.5, 7.4, .9], [-3.6, 7.9, 1.4]], hand: [-.8, .5, .3], glowA: .55, glowB: 1.8 };
const FALL = { bob: -3.1, lean: 1.9, trail: 1.9, swing: -.45, yaw: -.35, nod: .75, curl: 1.0, spread: .7, L: [[-1.0, 7.0, .5], [-2.0, 5.6, 1.1], [-2.3, 4.3, 1.5]], R: [[1.05, 7.1, .4], [1.9, 6.6, .9], [2.8, 7.4, 1.0]], hand: [-.2, -.95, .3], glowA: .4, glowB: .25 };
export function pose(U, name, u, i) {
  let q = { ...REST }, ph = u * P2; const s = Math.sin(ph), c = Math.cos(ph);
  if (name === 'idle') { q.bob += .16 * s; q.swing = .13 * Math.sin(ph - .7); q.L = q.L.map((v, k) => add(v, [0, .10 * k * Math.sin(ph - .5), 0])); q.R = q.R.map((v, k) => add(v, [0, .06 * k * Math.sin(ph - .4), 0])); q.curl += .16 * Math.sin(ph - 1.1); q.wheel = u * 1.0472; q.nod += .03 * s; }
  if (name === 'idle') { q.glowA = 1 + .16 * Math.sin(ph * 2); q.glowB = 1 + .3 * Math.sin(ph + 1); }
  if (name === 'walk') { q.glowA = 1 + .14 * Math.sin(ph * 3); q.glowB = 1 + .25 * Math.sin(ph * 2 + 1); q.lean = 1.25 + .14 * s; q.trail = 2.1 + .22 * Math.sin(ph - .8); q.sway = 1.7; q.bob += .22 * Math.sin(ph * 2); q.swing = -.10 + .24 * Math.sin(ph - .5); q.nod = .16; q.yaw = -.7 + .05 * s; q.wheel = u * 1.0472 * 2; q.curl = .5 + .22 * Math.sin(ph - 1);
    q.L = [REST.L[0], add(REST.L[1], [.15 * s, .12 * c, 0]), add(REST.L[2], [.4 * s, .3 * c, 0])]; q.R = [REST.R[0], REST.R[1], add(REST.R[2], [.12 * s, .10 * Math.sin(ph * 2 - .6), 0])]; }
  if (name === 'attack') { const K = [[0, REST, WIND, .45], [0, REST, WIND, .95], [0, WIND, WIND, 1], [0, WIND, SLAM, .55], [0, SLAM, SLAM, 1], [0, SLAM, REST, .12], [0, SLAM, REST, .5], [0, SLAM, REST, .85]][i]; q = blend({ ...REST, ...K[1] }, { ...REST, ...K[2] }, K[3]); if (i === 2) q.swing -= .18; if (i === 5) q.swing += .22; if (i === 6) q.swing -= .4; q.sway = 1.5; q.burst = [0, 0, 0, .5, 1, .55, .15, 0][i]; q.wheel = [.0, .1, .2, .5, .8, .95, 1.0, 1.02][i] * 1.0472; }
  if (name === 'hit') { q = blend(REST, { ...REST, ...FLINCH }, [1, .65, .25][i]); q.wheel = -.2 * [1, .5, .1][i]; ph = i * .8; }
  if (name === 'die') { const k = [0, .1, .3, .55, .85, 1, 1, 1, 1, 1][i]; q = i < 2 ? blend(REST, { ...REST, ...FLINCH }, [1, .8][i]) : blend({ ...REST, ...FLINCH }, { ...REST, ...FALL }, k); ph = i * .7; q.bob -= Math.max(0, i - 5) * .55; q.wheel = -i * .12; q.fade = [0, 0, 0, 0, .04, .1, .2, .32, .44, .6][i]; q.glowA = [.6, .9, .5, .75, .4, .9, .35, .15, .05, 0][i]; q.glowB = [2, 1.8, 1.4, 1, .7, .4, .15, 0, 0, 0][i]; }
  for (const [k, n] of [['bob', 'uBob'], ['lean', 'uLean'], ['trail', 'uTrail'], ['sway', 'uSway'], ['swing', 'uSwing'], ['wheel', 'uWheel'], ['yaw', 'uYaw'], ['nod', 'uNod']]) U[n].value = q[k];
  U.uFade.value = q.fade || 0; U.uPh.value = ph; q.L.forEach((v, k) => U.uArmL.value[k].set(...v)); q.R.forEach((v, k) => U.uArmR.value[k].set(...v));
  // palce: wachlarz wokół kierunku dłoni, trzy człony zginane ku dołowi dłoni
  const d = norm(q.hand), side = norm(cross(d, [0, .25, 1])), dn = norm(cross(d, side)).map((x) => -x), w = add(q.L[2], d, .55);
  for (let f = 0; f < 5; f++) { const o = f === 4 ? 1.15 : (f - 1.5) * .40, th = f === 4; let dir = norm(add(add(d, side, o * q.spread), dn, th ? .5 : 0)), at = add(add(w, side, th ? .2 : (f - 1.5) * .24), d, th ? -.25 : 0); U.uFing.value[f * 4].set(...at);
    [th ? .46 : .70, th ? .44 : .62, th ? .55 : .85].forEach((l, k) => { const a = q.curl * (k + .35) * .8 + .05 * f; dir = norm(add(dir.map((x) => x * Math.cos(a)), [side[0] * .0 + 0, -1, .1], Math.sin(a) * .8)); at = add(at, dir, l); U.uFing.value[f * 4 + k + 1].set(...at); }); }
  const h = q.R[2], a = [.7, 7.9, -.7], B = [a, a, [1.5, 8.5, -.5], mix(a, h, .72).map((x, k) => x + [0, 1.9, 0][k]), add(h, [.35, .85, 0]), add(h, [.03, .05, 0]), add(h, [.03, .05, 0])];
  for (let k = 0; k < 13; k++) { const t = k / 12 * 3.999, n = Math.floor(t), f = t - n, [A, C, D, E] = B.slice(n, n + 4); U.uHose.value[k].set(...C.map((c1, m) => .5 * (2 * c1 + (D[m] - A[m]) * f + (2 * A[m] - 5 * c1 + 4 * D[m] - E[m]) * f * f + (3 * c1 - A[m] - 3 * D[m] + E[m]) * f ** 3))); }
  const lean = (p) => { const k = Math.min(1.2, Math.max(0, p[1] / 10)); return [p[0] + q.lean * k * k, p[1] + q.bob, p[2]]; }, sw = q.swing;
  U.uLightA.value.set(...lean([h[0] + Math.sin(sw) * 2.8, h[1] - Math.cos(sw) * 2.8, h[2] + .2])); U.uLightB.value.set(...lean([.38, 6.05, 1.5]));
  const T = TAPES.find((t) => t.name === name), cp = Math.cos(VIEW.pitch), sp = Math.sin(VIEW.pitch), scr = (v) => [v[0], v[1] * cp - v[2] * sp];
  (T.info ??= [])[i] = { glow: [q.glowA, q.glowB], a: scr(lean([h[0] + Math.sin(sw) * 2.8, h[1] - Math.cos(sw) * 2.8, h[2]])), b: scr(lean([.38, 6.05, 1.5])), ph, trail: q.trail, fade: q.fade || 0, burst: q.burst || 0 }; return q;
}
// jasność żaru per klatka do meta.json (paint.py)
{ const fake = uniforms({ Vector3: class { set() {} } }); fake.uLightA = fake.uLightB = { value: { set() {} } }; for (const t of TAPES) for (let i = 0; i < t.frames; i++) pose(fake, t.name, i / t.frames, i); }
