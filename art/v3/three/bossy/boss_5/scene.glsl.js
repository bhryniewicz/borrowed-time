// Bryła alchemika (boss 5): jedno pole odległości – płaszcz, kaptur, ramiona i dłonie zlewają się bez szwów.
// Każda część liczy też punkt „spoczynkowy” (układ ilustracji: x w prawo, y w górę, 1 = 100 px), z którego bierze farbę,
// więc pociągnięcia pędzla idą z ciałem.
export const FRAG = /* glsl */`
precision highp float;
varying vec2 vUv;
uniform vec2 uView;     // szerokość, wysokość kadru w jednostkach
uniform vec2 uCam;      // środek dołu kadru
uniform sampler2D uPaint;
uniform vec3 uRoot;     // x, y, przechył
uniform float uBend, uYaw, uSquash, uSpread;
uniform vec2 uHem;      // opóźniony rąbek (x), falowanie (faza)
uniform vec3 uHood;     // x, y, obrót
uniform vec3 uL[4], uR[4], uFoot[2], uKnee[2];
uniform float uCurl[2];
uniform vec3 uSleeve;
uniform vec4 uGlass;    // poziom, przechył lustra, blask, pęknięcie 0–1
uniform float uTime;

const vec3 FL = vec3(0.3, 4.05, .8);  // środek kolby
const vec3 FR = vec3(1.5, 1.72, 1.28);
vec3 gRest; float gW, gDisp=1., gMetal, gKind;  // gKind: 0 płótno, 1 metal, 2 rurka, 3 ciemna twarz, 4 skóra

float h31(vec3 p){ p = fract(p*vec3(.1031,.11369,.13787)); p += dot(p,p.yzx+19.19); return fract((p.x+p.y)*p.z); }
float ns(vec3 p){ vec3 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
             mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
vec2 vor(vec2 p){ vec2 i=floor(p), b=i; float m=9.; for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 c=i+vec2(x,y);
  vec2 o=c+vec2(h31(vec3(c,5.)),h31(vec3(c,9.))); float d=dot(p-o,(p-o)*vec2(1.6,.55)); if(d<m){m=d;b=c;} } return b; }
mat2 rot(float a){ float c=cos(a), s=sin(a); return mat2(c,-s,s,c); }
float smin(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float smax(float a,float b,float k){ return -smin(-a,-b,k); }
float ell(vec3 p, vec3 r){ float k0=length(p/r), k1=length(p/(r*r)); return k0*(k0-1.)/max(k1,1e-4); }
vec2 cap(vec3 p, vec3 a, vec3 b, float ra, float rb){ vec3 q=p-a, d=b-a; float t=clamp(dot(q,d)/dot(d,d),0.,1.);
  return vec2(length(q-d*t)-mix(ra,rb,t), t); }

void metal(float d,float k){ if(d<gMetal){gMetal=d;gKind=k;} }
void add(inout float d, float nd, float k, vec3 rest){  // zlanie + waga farby
  float w = exp(-max(nd,-.3)*7.0);
  gRest += rest*w; gW += w;
  d = smin(d, nd, k);
}
// farba dla kości a→b ustawionej w spoczynku ra→rb
vec3 boneRest(vec3 p, vec3 a, vec3 b, vec2 ra, vec2 rb){
  vec2 e=b.xy-a.xy; float l=max(length(e),.05); e/=l; vec2 q=p.xy-a.xy;
  float t=dot(q,e)/l, u=dot(q,vec2(-e.y,e.x));
  vec2 re=rb-ra; float rl=length(re); re/=rl;
  return vec3(ra+re*t*rl+vec2(-re.y,re.x)*u, 0.);
}

float hand(vec3 p, vec3 w, vec3 tip, float curl, float side){
  vec3 dir=normalize(tip-w); vec3 q=p-w; q/=1.3;
  float far=length(q-dir*.55)-1.5; if(far>.6) return far;
  vec3 x=normalize(cross(dir,vec3(0,0,1))); vec3 z=cross(x,dir);
  q=vec3(dot(q,x)*side,dot(q,dir),dot(q,z)); q.xz=rot(side>0.?-.45:-.35)*q.xz;
  float d=ell(q-vec3(0,.3,0),vec3(.27,.42,.17));
  for(int i=0;i<4;i++){ float f=float(i)-1.5;
    vec3 a=vec3(f*.17,.52-.05*f*f,0.);
    float s=f*.34+.12, l=1.-.1*abs(f-.3);
    vec3 b=a+vec3(sin(s)*.5,cos(s)*.46*l,.14*curl);
    vec3 c=b+vec3(sin(s)*.2+.34*curl,.44*l*(1.-.75*curl),.34*curl);
    vec3 e=c+vec3(.3*curl,.26*(1.-1.9*curl),.14*curl);
    d=smin(d,cap(q,a,b,.085,.082).x,.08); d=smin(d,cap(q,b,c,.086,.06).x,.04); d=smin(d,cap(q,c,e,.056,.008).x,.03); }
  vec3 a=vec3(.26,.22,.05), b=vec3(.66,.5,.18), c=vec3(.62,.92-.25*curl,.3);
  d=smin(d,cap(q,a,b,.11,.085).x,.12); d=smin(d,cap(q,b,c,.085,.02).x,.05);
  return d;
}

vec3 toBody(vec3 p){
  vec3 q=p-vec3(uRoot.xy,0.);
  q.xy=rot(-uRoot.z)*q.xy;
  q.y/=uSquash;
  float u=clamp(q.y/8.,0.,1.3);
  q.x-=uBend*u*u;
  float l=clamp(1.-q.y/4.2,0.,1.); q.x-=uHem.x*l*l;
  q.xz=rot(uYaw)*q.xz;
  return q;
}

float robeR(float y){
  float r=mix(2.6,1.95,smoothstep(0.,2.4,y));
  r=mix(r,1.75,smoothstep(2.4,4.8,y));
  r=mix(r,1.45,smoothstep(4.6,5.8,y));
  r=mix(r,.7,smoothstep(5.6,7.2,y));
  return r+uSpread*smoothstep(3.6,0.,y)*(.6+.4*sin(y*2.));
}

float map(vec3 p){
  gRest=vec3(0); gW=1e-5; gMetal=1e3; gKind=0.; float d=1e3; float skin=1e3;
  vec3 q=toBody(p);
  // --- płaszcz
  float an=atan(q.x,q.z);
  float low=smoothstep(4.6,.2,q.y);
  float fold=(abs(sin(an*4.5+sin(q.y*.6)*.5+.6))-.6)*.2+sin(an*13.+1.7+q.y*.35)*.05+sin(an*4.+uHem.y)*.05*low;
  float r=robeR(q.y)+fold*(.35+1.5*low);
  float rb=(length(vec2(q.x*.97,q.z/.8))-r)*.62;
  float hem=.42+.5*ns(vec3(an*3.2,1.,0.))+.75*pow(ns(vec3(an*10.,4.,0.)),1.6)+.1*sin(an*4.+uHem.y);
  rb=smax(rb,(hem-q.y)*.45,.06);
  rb=smax(rb,q.y-7.6,.3);
  // wnętrze pod rąbkiem i wnęka na kolbę
  rb=smax(rb,-(length(vec2(q.x,q.z/.8))-(r-.35)+max(0.,(q.y-1.1))*3.)*.6,.1);
  float op=.05*sin(an*0.+atan(q.y-FL.y,q.x-FL.x)*7.)+.04*sin(atan(q.y-FL.y,q.x-FL.x)*12.+1.); vec3 cut=vec3(FR.x-.1+op,FR.y-.14+op,3.4);
  rb=smax(rb,-ell(q-FL-vec3(0.,.06,1.6),cut)*.8,.2); rb=smax(rb,-ell(q-FL,FR-.03),.05);
  add(d,rb,.35,vec3(q.xy,0.));
  // kolana wypychają płaszcz
  for(int i=0;i<2;i++){ float k=length((p-uKnee[i])*vec3(1.,.55,1.))-.42; if(k<1.2) add(d,max(k,.5-q.y)*.8,1.2,vec3(q.xy,0.)); }
  // peleryna na barkach
  vec3 c=q-vec3(-.1,5.55,-.05);
  float cp=ell(c,vec3(2.15,1.5,1.35))+.07*abs(sin(an*4.5))+.04*sin(an*17.);
  cp=smax(cp,-(q.y-(4.95+.35*abs(sin(an*2.5))+.2*ns(vec3(an*7.,0.,3.)))),.15);
  cp=smax(cp,-ell(q-FL-vec3(0.,.1,1.6),cut+vec3(.02,.1,0.))*.8,.2); cp=smax(cp,-ell(q-FL,FR-.03),.05);
  add(d,cp*.8,.3,vec3(q.xy,0.));
  // --- kaptur: wysoki, szpiczasty, spływa w barki
  vec3 hq=q-vec3(-.1,6.2,0.)-vec3(uHood.xy,0.); hq.xy=rot(-uHood.z)*hq.xy;
  vec3 hr=hq+vec3(-.1,6.2,0.);
  float bd=length(hq-vec3(0,1.1,0))-2.9;
  if(bd<.8){
    float hd=ell(hq-vec3(-.02,1.0,-.12),vec3(.8,1.45,.9));
    hd=smin(hd,cap(hq,vec3(-.08,1.5,-.15),vec3(-.22,2.5,-.38),.6,.24).x,.5);
    hd=smin(hd,ell(hq-vec3(-.05,.1,-.05),vec3(1.4,.95,1.1)),.8);
    hd+=.05*(abs(sin(atan(hq.x,hq.z+.3)*5.+hq.y*.8))-.5);
    hd=smax(hd,-ell(hq-vec3(.16,.98,.86),vec3(.5,1.0,.75)),.12);
    add(d,hd*.8,.45,hr);
    metal(ell(hq-vec3(.14,.95,.18),vec3(.52,.95,.45)),3.);
    // maska: płaskie rondo-dziób wysunięte w stronę marszu
    vec3 mq=hq-vec3(.3,1.5,.85); mq.xy=rot(-.06)*mq.xy;
    float mk=ell(mq,vec3(.74,.1,.52)); mk=smin(mk,ell(mq-vec3(.02,.12,-.05),vec3(.42,.16,.34)),.08);
    mk=smin(mk,cap(mq,vec3(.55,.02,.1),vec3(.82,-.06,.2),.12,.09).x,.08);
    mk=smin(mk,cap(mq,vec3(-.16,-.05,.05),vec3(-.16,-.42,.08),.23,.16).x,.06);
    metal(mk*.8,1.);
  }
  // --- ramiona
  for(int s=0;s<2;s++){
    vec3 A=s==0?uL[0]:uR[0],B=s==0?uL[1]:uR[1],C=s==0?uL[2]:uR[2],T=s==0?uL[3]:uR[3];
    if(length(p-B)>3.6) { d=min(d,length(p-B)-3.2); continue; }
    vec2 ra=s==0?vec2(-1.9,5.55):vec2(1.7,5.2), rbb=s==0?vec2(-2.95,5.1):vec2(2.55,3.8),
         rc=s==0?vec2(-3.75,6.3):vec2(3.55,3.05), rt=s==0?vec2(-3.9,7.2):vec2(4.05,2.4);
    vec2 u=cap(p,A,B,.74,.5); add(d,u.x+.03*sin(u.y*9.+p.z*3.),.6,boneRest(p,A,B,ra,rbb));
    u=cap(p,B,C,.48,.17); u.x+=.02*sin(u.y*12.+p.z*4.);
    add(d,u.x,.3,boneRest(p,B,C,rbb,rc));
    float hn=hand(p,C,T,uCurl[s],s==0?1.:-1.);
    add(d,hn,.12,boneRest(p,C,T,rc,rt)); skin=min(skin,hn);
  }
  // rękaw zwisający z uniesionego ramienia
  { vec3 A=mix(uL[1],uL[2],.45),B=mix(uL[0],uL[1],.55),S=uSleeve;
    vec3 e=p; vec3 top=mix(A,B,.5); vec3 ax=S-top; float l=length(ax);
    float t=clamp(dot(e-top,ax)/(l*l),0.,1.); vec3 o=e-top-ax*t;
    float w=mix(length(A-B)*.62,.42,t);
    float an2=o.x*6.;
    float sl=length(o*vec3(1.,.8,1.9))-w-.07*abs(sin(an2+t*2.));
    sl=smax(sl,(dot(e-top,ax)/l-l*(.45+.85*ns(vec3(o.x*4.6+7.,0.,2.))))*.6,.06);
    add(d,sl*.55,.35,vec3(mix(vec2(-2.75,5.0),vec2(-3.15,2.7),t)+o.xy*.7,0.)); }
  // --- buty
  for(int i=0;i<2;i++){ vec3 f=uFoot[i]; float a=f.z; vec2 dr=vec2(cos(a),sin(a)); float z=i==0?.05:1.5;
    vec3 an3=vec3(f.xy,z)+vec3(-.15,.42,0.);
    float b=cap(p,an3,vec3(f.x+dr.x*.95,f.y+.16+dr.y*.95,z+.1),.34,.12).x;
    b=smin(b,cap(p,an3,vec3(f.x*.75-.05,f.y+1.,z-.35),.3,.26).x,.2);
    metal(b,5.); }
  // --- mosiężna szyjka kolby i rurki (farba = metal, z = 1)
  { vec3 n=q-FL-vec3(-.12,FR.y+.02,.3); float a=smax(length(n.xz)-.62,abs(n.y)-.13,.08); a=smin(a,smax(length(n.xz)-.45,abs(n.y-.18)-.12,.06),.05);
    metal(a,1.);
    vec3 S0=FL+vec3(-.1,FR.y+.2,.55); vec3 hh=vec3(uHood.xy,0.);
    vec3 M=vec3(.04,7.35,1.12)+hh; M.x+=-uHood.z*1.2;
    float tb=cap(q,S0,M,.085,.1).x; metal(tb,2.);
    vec3 P0=vec3(.55,7.45,.95)+hh, P1=vec3(1.5,7.5,.8)+hh*.8,P2=vec3(1.95,6.75,.8)+hh*.4,P3=vec3(1.6,6.0,.95),P4=FL+vec3(.45,FR.y+.12,.05);
    P0.x-=uHood.z*1.2;
    if(length(q-vec3(1.3,6.7,.8))<2.6){
    float t2=1e3; vec3 pr=P0; for(int i=1;i<=9;i++){ float t=float(i)/9.; float o=1.-t;
      vec3 b=P0*o*o*o*o+4.*P1*o*o*o*t+6.*P2*o*o*t*t*1.+4.*P3*o*t*t*t+P4*t*t*t*t; t2=min(t2,cap(q,pr,b,.1,.1).x); pr=b; }
    metal(t2,1.); } }
  gRest/=gW;
  d-=(ns(gRest*vec3(3.2,3.2,0.)+vec3(0.,0.,p.z*2.))-.5)*.12*gDisp+(ns(vec3(gRest.xy*8.,p.z*5.))-.5)*.06*gDisp;  // poszarpana plama
  if(gMetal<d) d=gMetal; else gKind=skin<d+.03?4.:0.;
  return d;
}

vec3 nrm(vec3 p){ vec2 e=vec2(.02,-.02); return normalize(e.xyy*map(p+e.xyy)+e.yyx*map(p+e.yyx)+e.yxy*map(p+e.yxy)+e.xxx*map(p+e.xxx)); }

void main(){
  vec2 s=(vUv-vec2(.5,0.))*uView+uCam;
  float pt=.14; vec3 rd=vec3(0.,-sin(pt),-cos(pt)); vec3 ro=vec3(s.x,s.y*cos(pt),0.)-rd*9.+vec3(0.,s.y*sin(pt)*0.,0.);
  ro.y=s.y/cos(pt)*1.0-rd.y*9.;
  float t=0.,d; bool hit=false;
  for(int i=0;i<110;i++){ d=map(ro+rd*t); if(d<.012){hit=true;break;} t+=d*.8; if(t>18.)break; }
  // kolba: promień w układzie ciała (styczna numerycznie, bo pole jest zgięte)
  vec3 qo=toBody(ro)-FL, q1=toBody(ro+rd*9.)-FL, qd=(q1-qo)/9.;
  vec3 a=qo/FR,b=qd/FR; float A=dot(b,b),B=dot(a,b),C=dot(a,a)-1.,D=B*B-A*C;
  float tg=D>0.?(-B-sqrt(D))/A:1e3;
  if(uGlass.w>.99) tg=1e3;
  if(!hit && tg>17.){ gl_FragColor=vec4(0.); return; }
  vec3 col=vec3(0.);
  vec3 L=normalize(vec3(-.55,.85,.55));
  if(hit){
    vec3 p=ro+rd*t; map(p); vec3 re=gRest; float fz=gKind; gDisp=.3; vec3 n=nrm(p);
    // płaty farby: normalna i światło skaczą komórkami jak pociągnięcia
    vec3 cell=vec3(vor(re.xy*4.6+(ns(vec3(re.xy*3.,1.))-.5)*1.1+(ns(vec3(re.xy*11.,1.))-.5)*.5+(fz>.5&&fz<3.5?p.xy*3.:vec2(0.))),0.);
    vec3 jt=vec3(h31(cell+3.),h31(cell+7.),h31(cell+11.))-.5; vec3 m=normalize(n+jt*.34);
    float ao=1.; { float o=0.,w=1.; for(int i=1;i<=4;i++){ float h=.16*float(i); o+=(h-map(p+n*h))*w; w*=.7; } ao=clamp(1.-o*.75,0.,1.); }
    float df=max(dot(m,L),0.); float top=.5+.5*m.y;
    float rim=pow(1.-max(dot(m,-rd),0.),2.2);
    vec3 paint=texture2D(uPaint,vec2((re.x*100.+880.)/1672.,(941.-(900.-re.y*100.))/941.)).rgb;
    paint=pow(paint,vec3(1.55))*1.55; paint*=min(1.,.4/max(paint.r,.01)); paint=mix(vec3(dot(paint,vec3(.35,.45,.2))),paint,.42)*vec3(1.02,.92,.96); paint*=.87+.28*h31(cell+1.);
    float spec=0.;
    if(fz>4.5) paint=vec3(.2,.155,.17)*(.7+.6*h31(cell+6.));
    else if(fz>3.5) paint=mix(paint,vec3(.2,.15,.19),.6);
    else if(fz>2.5) paint=vec3(.025,.018,.03);
    else if(fz>1.5) { paint=vec3(.42,.31,.3)*(.7+.5*h31(cell+4.)); spec=.25; }  // szklana rurka z krwią
    else if(fz>.5) { paint=vec3(.24,.2,.215)*(.65+.7*h31(cell+2.)); spec=.22; }
    vec3 key=vec3(1.25,1.08,1.16), amb=vec3(.34,.30,.40), hot=vec3(.85,.34,.42);
    col=paint*(amb*(.45+.75*top)*mix(.35,1.,ao)+key*df*1.05*mix(.4,1.,ao));
    col+=paint*hot*rim*(.25+.9*max(m.x,0.))*ao;
    col+=vec3(.75,.7,.72)*spec*pow(max(dot(reflect(rd,m),L),0.),10.);
    vec3 q=toBody(p); vec3 gl=FL+vec3(0.,-.7,1.5)-q; float gd=length(gl);
    col+=paint*vec3(.55,1.05,.62)*uGlass.z*(1.-uGlass.w)*2.1/(1.+gd*gd*1.1)*(.35+.65*max(dot(n,normalize(p-toBody(p)+gl)),0.));
    if(fz<.5){ float an=atan(q.x,q.z); float cr=smoothstep(0.,.75,abs(sin(an*4.5+sin(q.y*.6)*.5+.6)+.25*(ns(vec3(re.xy*2.,3.))-.5)));
      col*=mix(1.,mix(.42,1.12,cr),smoothstep(6.6,4.2,re.y)*step(-2.3,re.x)*step(re.x,2.3)); }
    col*=mix(.5,1.,smoothstep(-.1,3.2,p.y));
  }
  if(tg<t+.05||(!hit&&tg<17.)){
    vec3 e=a+b*tg; vec3 g=normalize(e/FR); float z=e.z; 
    vec2 f=e.xy; f=rot(-uGlass.y)*f;            // układ lustra płynu
    float ed=1.-abs(dot(normalize(e),normalize(b)));
    float n1=ns(vec3(f*3.,uTime)), n2=ns(vec3(f*7.,uTime*1.3+4.)), n3=h31(vec3(vor(f*6.+n1*1.2),2.));
    vec3 gc=mix(vec3(.10,.13,.12),vec3(.19,.25,.20),n1);
    float lv=uGlass.x; float ln=lv+.05*sin(f.x*5.+uTime*6.28)*abs(uGlass.y)*2.;
    float elp=length(vec2(f.x/ sqrt(max(1.-lv*lv,.05)),(f.y-ln)/.12));
    if(f.y<ln){ float dp=(ln-f.y);
      gc=mix(vec3(.12,.19,.15),vec3(.42,.62,.42)*1.0,uGlass.z*smoothstep(.0,1.15,dp)*(.55+.6*n1)*exp(-f.x*f.x*1.3)); 
      gc+=vec3(.10,.16,.11)*n2*uGlass.z; }
    // osad
    float sd=-.52+.16*exp(-pow(f.x*3.2,2.))-.12*abs(f.x)+.07*(n2-.5);
    if(f.y<sd){ float u=clamp((sd-f.y)*2.6,0.,1.); gc=mix(vec3(.62,.72,.5)*uGlass.z,vec3(.2,.13,.17),pow(u,.55));  }
    // strużka
    float sw=.035+.02*n2; float st=smoothstep(sw+.03,sw,abs(f.x+.02*sin(f.y*8.+uTime*6.28)))*step(sd,f.y)*step(f.y,.97);
    gc=mix(gc,vec3(.74,.86,.7),st*(f.y<ln?.7:.22));
    if(elp<1.) gc=mix(gc,vec3(.13,.17,.15),.7);
    gc+=vec3(.5,.62,.52)*smoothstep(.3,.0,abs(elp-1.))*(f.y<ln?.6:.12)*(.5+.7*n2);
    gc*=.86+.28*n3;
    float re=pow(ed,2.6); gc=mix(gc,vec3(.07,.06,.085),clamp(re*1.1,0.,1.));
    gc+=vec3(.3,.34,.33)*smoothstep(.6,.8,ed)*smoothstep(1.,.85,ed)*(.35+.65*max(dot(normalize(vec3(e.xy,.2)),normalize(vec3(-.6,.8,.2))),0.))*(.5+.5*n2);
    gc+=vec3(.62,.6,.6)*smoothstep(.2,.02,length((e.xy-vec2(-.34,.58))*vec2(.75,1.5))+(n1-.5)*.22)*.7;
    gc+=vec3(.5,.55,.52)*smoothstep(.1,.02,abs(length(e.xy-vec2(.12,-.1))-.98))*step(.2,e.x)*step(-.3,e.y)*.35;
    gc=mix(vec3(dot(gc,vec3(.3,.5,.2))),gc,.72)*.86;
    gc*=mix(.45,1.,smoothstep(1.02,.7,length((e.xy-vec2(.03,-.04))*vec2(1.,1.))));
    // pęknięcia
    if(uGlass.w>0.){ vec2 k=e.xy-vec2(.1,.05); float an=atan(k.y,k.x); float rr=length(k);
      float cr=abs(fract(an*1.12+.9*ns(vec3(k*2.6,1.))+.25*ns(vec3(k*9.,2.)))-.5)*rr; gc+=vec3(.44,.52,.44)*(.4+.9*n2)*smoothstep(.04,.008,cr)*step(rr,uGlass.w*1.6); }
    col=gc;
  }
  gl_FragColor=vec4(clamp(col,0.,1.),1.);
}`;
