// Boss 5 „Główny destylator” jak małe demony (29.12.2026, ROBOCZE): jedna bryła SDF z osobnych, grubych części dla
// ../../bossy/kit/stage.js. Pozy i środek kolby bez zmian (pose.js); kolor nadaje maluj.py. Jednostka = 41 px taśmy.
import { pose as poseOf, COUNT } from './pose.js';
const PX = 41;
// kadr w px taśmy od stóp, wielokrotności komórki; mieści kadr z manifestu z zapasem
const BOX = { idle: [-224, -20, 224, 392], walk: [-228, -28, 260, 384], attack: [-272, -36, 272, 424], hit: [-224, -20, 224, 384], die: [-248, -36, 272, 384] };
export const TAPES = Object.entries(BOX).map(([name, b]) => ({ name, frames: COUNT[name], view: b.map((v) => v / PX), info: Array.from({ length: COUNT[name] }, (_, i) => ({ glow: [1, 1], ...poseOf(name, i) })) }));
export const VIEW = { px: PX, pitch: 0.14, reach: [1.5, 1], body: [-6, 0, 6, 10] };
const arr = (T, n) => Array.from({ length: n }, () => new T.Vector3());
export const uniforms = (T) => ({ uRoot: { value: new T.Vector3() }, uBend: { value: 0 }, uYaw: { value: 0 }, uSquash: { value: 1 }, uSpread: { value: 0 },
  uHem: { value: new T.Vector2() }, uHood: { value: new T.Vector3() }, uL: { value: arr(T, 4) }, uR: { value: arr(T, 4) }, uFoot: { value: arr(T, 2) },
  uKnee: { value: arr(T, 2) }, uCurl: { value: [0, 0] }, uSleeve: { value: new T.Vector3() }, uGlass: { value: new T.Vector4() } });
export function pose(U, name, u, i) {
  const p = poseOf(name, i);
  for (const k of ['Root', 'Hood', 'Sleeve', 'Hem', 'Glass']) U['u' + k].value.set(...p[k.toLowerCase()]);
  for (const k of ['Bend', 'Yaw', 'Squash', 'Spread', 'Curl']) U['u' + k].value = p[k.toLowerCase()];
  for (const k of ['L', 'R', 'Foot', 'Knee']) p[k.toLowerCase() in p ? k.toLowerCase() : k].forEach((v, j) => U['u' + k].value[j].set(...v));
  U.uLightA.value.set(p.root[0] + 0.9, 4.0 * p.squash + p.root[1], 3.4); U.uLightB.value.set(0, -50, 0);
}
export const GLSL = /* glsl */`
uniform vec3 uRoot, uHood, uL[4], uR[4], uFoot[2], uKnee[2], uSleeve; uniform vec2 uHem; uniform vec4 uGlass;
uniform float uBend, uYaw, uSquash, uSpread, uCurl[2];
const vec3 FL=vec3(.3,4.05,.8), FR=vec3(1.5,1.72,1.28);   // kolba: te same liczby co w mapie szkła
// 1 płaszcz, 2 mrok, 3 skóra, 4 żelazo, 5 szkło kolby, 6 karmazyn, 7 rurka z krwią, 8 buty, 9 mosiądz, 10 peleryna i kaptur, 11 fiolki, 12 pazury
float tri(float x){return abs(fract(x)-.5)*2.;}
vec3 toBody(vec3 p){
  vec3 q=p-vec3(uRoot.xy,0.); q.xy=rot(-uRoot.z)*q.xy; q.y/=uSquash;
  float u=clamp(q.y/8.,0.,1.3); q.x-=uBend*u*u; float l=clamp(1.-q.y/4.2,0.,1.); q.x-=uHem.x*l*l;
  q.xz=rot(uYaw)*q.xz; return q; }
float robeR(float y){
  float r=mix(2.55,1.9,smoothstep(0.,2.4,y)); r=mix(r,1.75,smoothstep(2.4,4.8,y)); r=mix(r,1.45,smoothstep(4.6,5.8,y)); r=mix(r,.7,smoothstep(5.6,7.2,y));
  return r+uSpread*smoothstep(3.6,0.,y)*(.6+.4*sin(y*2.)); }
vec2 hand(vec3 p,vec3 w,vec3 tip,float curl,float side){      // gruba dłoń: 4 palce i kciuk, pazury z kości
  vec3 dir=normalize(tip-w),q=(p-w)/1.42; float far=length(q-dir*.55)-1.4; if(far>.6)return vec2(far*1.42,3.);
  vec3 x=normalize(cross(dir,vec3(0,0,1))),z=cross(x,dir); q=vec3(dot(q,x)*side,dot(q,dir),dot(q,z)); q.xz=rot(side>0.?-.45:-.35)*q.xz;
  float d=ell(q-vec3(0,.3,0),vec3(.36,.42,.22)),n=1e3;
  for(int i=0;i<4;i++){ float f=float(i)-1.5; vec3 a=vec3(f*.2,.5-.05*f*f,0.); float s=f*.36+.1,l=1.-.1*abs(f-.3);
    vec3 b=a+vec3(sin(s)*.45,cos(s)*.4*l,.14*curl),c=b+vec3(sin(s)*.18+.3*curl,.38*l*(1.-.75*curl),.3*curl),e=c+vec3(.26*curl,.24*(1.-1.9*curl),.12*curl);
    d=min(d,smin(cap(q,a,b,.115,.105),cap(q,b,c,.12,.085),.03)); n=min(n,cap(q,c,e,.09,.02)); }
  vec3 a=vec3(.26,.2,.05),b=vec3(.64,.46,.18),c=vec3(.62,.84-.25*curl,.3); vec3 c0=mix(b,c,.45); d=min(d,smin(cap(q,a,b,.14,.12),cap(q,b,c0,.12,.1),.03)); n=min(n,cap(q,c0,c,.1,.025));
  return n<d?vec2(n*1.42,12.):vec2(d*1.42,3.); }
vec2 body(vec3 q){
  float an=atan(q.x,q.z),low=smoothstep(4.6,.2,q.y),k=min(1.,uSquash*1.15);
  float hole=smax(-ell(q-FL-vec3(0.,.06,1.6),vec3(FR.x-.08,FR.y-.1,3.4))*.8,-ell(q-FL,FR+.02),.05);
  // płaszcz: osiem głębokich fałd, rąbek w zęby
  float fold=(abs(sin(an*4.5+sin(q.y*.6)*.4+.6))-.55)*.3+sin(an*4.+uHem.y)*.05*low, r=robeR(q.y)+fold*(.4+1.25*low);
  float rb=(length(vec2(q.x*.97,q.z/.8))-r)*.6; float hem=.2+.6*tri(an*1.75+.2)+.25*tri(an*4.3)+.1*sin(an*4.+uHem.y);
  rb=smax(rb,(hem-q.y)*.5,.04); rb=smax(rb,q.y-6.6,.2);
  rb=smax(rb,-(length(vec2(q.x,q.z/.8))-(r-.35)+max(0.,q.y-1.1)*3.)*.6,.08);
  float in0=ell(q-FL,FR+.02); rb=smax(rb,hole,.05); vec2 h=vec2(rb,in0<.07?2.:1.);
  // karmazynowy fartuch pod kolbą
  { float w=.62+.12*(2.6-q.y)*.5; float ap=max(abs((length(vec2(q.x*.97,q.z/.8))-r-.1)*.6)-.07,(abs(q.x-.35-uHem.x*.3)-w)*.8); ap=max(ap,q.y-2.75); ap=max(ap,(.75+.55*tri(q.x*1.5)-q.y)*.45);
    if(q.z>0.) h=U(h,vec2(ap,6.)); }
  // pas z klamrą i fiolkami
  { float rr=length(vec2(q.x*.97,q.z/.8))-robeR(2.3)-.17; float bl=(length(max(abs(vec2(rr,q.y-2.28))-vec2(.05,.13),0.))-.05)*.7; bl=smax(bl,hole,.02); h=U(h,vec2(bl,4.));
    for(int i=0;i<3;i++){ float a=i==0?-.72:i==1?1.02:1.34; float R=robeR(2.)+.38; vec3 v=q-vec3(sin(a)*R*1.03,1.72-(i==2?.1:0.),cos(a)*R*.8);
      h=U(h,vec2(smin(ell(v-vec3(0.,-.1,0.),vec3(.23,.27,.23)),cyl(v-vec3(0.,.2,0.),.1,.12),.08),11.)); h=U(h,vec2(cyl(v-vec3(0.,.36,0.),.15,.08)-.02,9.)); } }
  // peleryna: osobna warstwa z zębami
  { vec3 c=q-vec3(-.1,5.5,-.05); float cp=ell(c,vec3(2.3,1.55,1.5))+.09*abs(sin(an*4.5+.4)); cp=smax(cp,-(q.y-(4.55+.75*tri(an*1.6+.15)+.2*tri(an*4.1))),.05);
    cp=smax(cp,-ell(q-FL-vec3(0.,.1,1.6),vec3(FR.x+.12,FR.y+.12,3.4))*.8,.06); cp=smax(cp,-ell(q-FL,FR+.05),.05); h=U(h,vec2(cp*.75,10.)); }
  // kolba i mosiężna obręcz z łapami i nitami
  vec3 g=q-FL; if(uGlass.w<.99) h=U(h,vec2(ell(g,FR),5.));
  { float e=length(g.xy/(FR.xy+.1))-1.; float rg=length(vec2(e*1.5,g.z-.22))-.15; h=U(h,vec2(rg*.8,9.));
    float a=atan(g.y/FR.y,g.x/FR.x),s=.7853982,b=(floor((a)/s)+.5)*s; vec2 cs=vec2(cos(b),sin(b)); vec3 c=vec3(cs*(FR.xy+.1),.38);
    h=U(h,vec2(length(g-c)-.13,4.));
    vec2 dg=vec2(sign(g.x),sign(g.y))*.7071; h=U(h,vec2(cap(g,vec3(dg*(FR.xy+.14),.3),vec3(dg*FR.xy*.8,.92),.17,.07),9.)); }
  // kołnierz kolby
  { vec3 n=g-vec3(-.12,FR.y+.02,.45); float a=cyl(n,.6,.13)-.04; a=min(a,cyl(n-vec3(0.,.24,0.),.42,.12)-.03); h=U(h,vec2(a,9.)); h=U(h,vec2(torY(n-vec3(0.,.1,0.),.52,.07),4.)); }
  // kaptur: duży, szpiczasty, z karmazynową lamówką i mrokiem zamiast twarzy
  vec3 hq=q-vec3(-.1,6.2,0.)-vec3(uHood.xy,0.); hq.xy=rot(-uHood.z)*hq.xy; float bd=length(hq-vec3(0.,1.2,0.))-2.9;
  if(bd<.8){
    float hd=ell(hq-vec3(-.02,.95,-.12),vec3(1.14,1.42,1.12)); hd=smin(hd,cap(hq,vec3(-.08,1.6,-.2),vec3(-.34,2.62,-.55),.78,.2),.45); hd=smin(hd,ell(hq-vec3(-.05,.0,-.1),vec3(1.45,.7,1.2)),.5);
    hd+=.07*(abs(sin(atan(hq.x,hq.z+.3)*4.+hq.y*.5))-.5)*smoothstep(.4,-.4,hq.z);
    float op=ell(hq-vec3(.16,.92,1.02),vec3(.8,1.05,.9)); float rim=smax(abs(op)-.1,abs(hd)-.1,.05); hd=smax(hd,-op,.04);
    h=U(h,vec2(hd*.8,10.)); h=U(h,vec2(rim*.8,6.)); h=U(h,vec2(ell(hq-vec3(.12,.72,.12),vec3(.86,1.2,.72)),2.));
    // dziób-kran: rondo, nos i wylot
    vec3 m=hq-vec3(.34,1.5,1.1); m.xy=rot(-.06)*m.xy; float mk=ell(m,vec3(.86,.17,.6)); mk=smin(mk,ell(m-vec3(-.02,.18,-.1),vec3(.5,.26,.42)),.08); mk=smin(mk,cap(m,vec3(.55,.02,.1),vec3(.98,-.16,.2),.17,.12),.1);
    h=U(h,vec2(mk*.8,9.)); h=U(h,vec2(cyl(m-vec3(-.2,-.24,.1),.22,.16)-.03,4.)); h=U(h,vec2(length(m-vec3(.12,.22,.36))-.12,4.));
  } else h=U(h,vec2(bd,10.));
  // strużka krwi do kolby i wąż wokół kaptura
  vec3 hh=vec3(uHood.xy,0.),S0=FL+vec3(-.1,FR.y+.3,.55),M=vec3(.04,7.4,1.25)+hh; M.x-=uHood.z*1.2; h=U(h,vec2(cap(q,S0,M,.12,.12),7.));
  vec3 P0=vec3(.75,7.6,1.05)+hh,P1=vec3(2.1,7.75,.9)+hh*.8,P2=vec3(2.5,6.7,.95)+hh*.4,P3=vec3(1.9,5.8,1.2),P4=FL+vec3(.42,FR.y+.12,.4); P0.x-=uHood.z*1.2;
  float far=length(q-vec3(1.4,6.7,1.))-1.9; if(far<.7){ float t2=1e3; vec3 pr=P0; for(int i=1;i<=9;i++){ float t=float(i)/9.,o=1.-t;
      vec3 b=P0*o*o*o*o+4.*P1*o*o*o*t+6.*P2*o*o*t*t+4.*P3*o*t*t*t+P4*t*t*t*t; t2=min(t2,cap(q,pr,b,.13,.13)); pr=b; } h=U(h,vec2(t2,4.)); } else h=U(h,vec2(far,4.));
  h.x*=k; return h; }
vec2 map(vec3 p){
  vec3 q=toBody(p); vec2 h=body(q);
  for(int i=0;i<2;i++){ vec3 A=i==0?uL[0]:uR[0],B=i==0?uL[1]:uR[1],C=i==0?uL[2]:uR[2],T=i==0?uL[3]:uR[3];
    float far=length(p-B)-3.6; if(far>.5){h=U(h,vec2(far,1.));continue;}
    vec3 F=mix(B,C,.42),D=mix(B,C,.88); float u=along(p,A,B);
    float sl=cap(p,A,B,.8,.6)+.05*sin(u*9.); sl=smin(sl,cap(p,B,F,.6,.56),.12); vec3 ax=normalize(C-B); sl=max(sl,dot(p-F,ax)-.16); h=U(h,vec2(sl*.9,10.));  // rękaw kończy się przed nadgarstkiem
    float cu=max(length(p-F-ax*.14-ax*dot(p-F-ax*.14,ax))-.62,abs(dot(p-F-ax*.14,ax))-.07); h=U(h,vec2(cu-.05,6.));
    h=U(h,vec2(cap(p,B,C,.36,.24),3.)); vec3 v=p-D; float a=dot(v,ax); h=U(h,vec2(max(length(v-ax*a)-.33,abs(a)-.16)-.04,9.));
    h=U(h,hand(p,C,T,uCurl[i],i==0?1.:-1.)); }
  { vec3 A=mix(uL[1],uL[2],.3),B=mix(uL[0],uL[1],.55),top=mix(A,B,.5),ax=uSleeve-top; float l=length(ax),t=clamp(dot(p-top,ax)/(l*l),0.,1.); vec3 o=p-top-ax*t;  // zwisający rękaw
    float w=mix(length(A-B)*.62,.4,t),sl=length(o*vec3(1.,.8,1.9))-w-.09*abs(sin(o.x*6.+t*2.)); sl=smax(sl,(dot(p-top,ax)/l-l*(.6+.6*tri(o.x*1.5+.1)))*.55,.04); h=U(h,vec2(sl*.55,1.)); }
  for(int i=0;i<2;i++){ vec3 f=uFoot[i]; vec2 dr=vec2(cos(f.z),sin(f.z)); float z=i==0?.05:1.5; vec3 a=vec3(f.xy,z)+vec3(-.15,.42,0.);  // ciężkie buty z okutym czubem
    vec3 e=vec3(f.x+dr.x*.85,f.y+.24+dr.y*.85,z+.1); float b=cap(p,a,e,.42,.24); b=smin(b,cap(p,a,vec3(f.x*.75-.05,f.y+1.,z-.35),.38,.32),.15); h=U(h,vec2(b,8.)); h=U(h,vec2(length(p-e)-.29,4.)); }
  return h; }
// szkło kolby: punkt na szkle w układzie lustra płynu (z tego maluj.py robi mapę dla gry)
vec2 emit(vec3 p,float id){ if(id==5.){ vec3 e=(toBody(p)-FL)/FR; return rot(-uGlass.y)*e.xy*.5+.5; } return vec2(id==11.?.35+.5*vn(p.xy*3.):0.); }
`;
