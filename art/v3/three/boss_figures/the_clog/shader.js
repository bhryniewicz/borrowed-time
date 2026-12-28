// Zator – bryła (pole odległości) i trzy bufory w formacie kitu bossy/kit: normalna+krycie | AO, światło, materiał, głębia | blask okna, 0, żar, 0.
// Materiały: 1 masa, 2 gardziel, 3 pazur, 4 metal, 5 szyba okna, 6 ślina, 7 kaptury i ręce.
export const FRAG = `
precision highp float; precision highp int;
layout(location=0) out vec4 o0; layout(location=1) out vec4 o1; layout(location=2) out vec4 o2;
uniform vec4 heads[7]; uniform float open[7];
uniform vec4 capA[N]; uniform vec4 capB[N]; uniform float capM[N];
uniform vec3 prof[NP];
uniform vec2 view, feet, crawl; uniform float ppu, wheel, glow, melt; uniform vec4 def; uniform vec3 hub;
const float DEPTH = .62;
float h3(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
float vn(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
             mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
float smin(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float smax(float a,float b,float k){ return -smin(-a,-b,k); }
float seg(vec3 p,vec4 a,vec4 b){ vec3 pa=p-a.xyz,ba=b.xyz-a.xyz; float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.); return length(pa-ba*h)-mix(a.w,b.w,h); }
// świat → spoczynek masy (odwrotność warp() z boss.js)
vec3 rest(vec3 p){ float k=p.y/8.;
  return vec3((p.x-def.y*(.35+.65*min(1.,k*2.))-def.x*k*k*1.3)/(1.+def.w*.16*(1.-k*.6)), p.y/def.z, p.z/(1.+def.w*.1)); }
float mass(vec3 q){
  float y=clamp(q.y,0.,prof[NP-1].x); vec2 cr=prof[NP-1].yz;
  for(int i=0;i<NP-1;i++) if(y<=prof[i+1].x){ float w=prof[i+1].x-prof[i].x,k=(y-prof[i].x)/w; int a=max(i-1,0),b=min(i+2,NP-1);
    vec2 m0=(prof[i+1].yz-prof[a].yz)/(prof[i+1].x-prof[a].x)*w,m1=(prof[b].yz-prof[i].yz)/(prof[b].x-prof[i].x)*w; float k2=k*k,k3=k2*k;
    cr=(2.*k3-3.*k2+1.)*prof[i].yz+(k3-2.*k2+k)*m0+(3.*k2-2.*k3)*prof[i+1].yz+(k3-k2)*m1; break; }
  vec2 v=vec2(q.x-cr.x,q.z/DEPTH); float a=atan(v.y,v.x), low=exp(-q.y*1.3);
  float foot=sin((q.x/2.7+crawl.x)*18.8496+q.z*1.2)*crawl.y*low;               // nóżki szlamu jadą w kadrze do tyłu
  // warstwy stygnącego wosku: brzeg każdej w języki, dół grubszy niż góra następnej
  float wob=vn(vec3(q.x*.9,q.y*.35,q.z*.9)+4.), tongue=pow(abs(sin(q.x*1.55+q.z*.9+wob*2.2)),1.5);
  float ly=fract(q.y*.50+tongue*.62+wob*.55), step_=(1.-ly)*smoothstep(0.,.15,ly);
  float fold=.12*sin(a*9.+wob*5.);
  return smax((length(v)-cr.y-(step_-.35)*.52-fold-foot)*.6,q.y-7.6,.5);
}
float gMat;
float map(vec3 p){
  vec3 q=rest(p); float d=mass(q); gMat=1.;
  float claw=1e3,pipe=1e3,arm=1e3;
  for(int i=0;i<N;i++){ if(capA[i].y<-20.) continue; float c=seg(p,capA[i],capB[i]); if(capM[i]<.5) arm=smin(arm,c,.16); else if(capM[i]<1.5) claw=min(claw,c); else pipe=min(pipe,c); }
  float skin=arm+.05*sin(p.y*5.+p.x*2.), drool=1e3, cav=1e3, hoods=1e3;
  for(int i=0;i<7;i++){ vec3 l=(q-heads[i].xyz)/heads[i].w; if(dot(l,l)>20.) continue; float w=heads[i].w, o=open[i];
    // kaptur: worek z czubkiem opadającym do tyłu, nawis nad otworem, płaszcz spływający w masę
    float ha=atan(l.x,l.z), rib=.035*sin(ha*9.+l.y*2.)*smoothstep(.9,-.2,l.z);
    float hood=(length(l*vec3(1.,.80,1.))-1.-rib)*w*.8; hood=smin(hood,seg(l,vec4(-.10,.72,-.05,.62),vec4(-.52,1.32,-.45,.20))*w*.8,.42*w);
    float ny=.92/(.62+.62*o); vec3 m=l-vec3(.06,-.16-.20*o,.90); vec2 mm=vec2(m.x*(1.+.22*m.y),m.y*ny); float R=length(mm);
    float lip=length(vec2(R-.76,m.z*.85+.08-.22*max(0.,m.y)))-mix(.13,.25,smoothstep(-.5,.5,m.y)); hood=smin(hood,lip*w*.8,.12*w);
    hoods=min(hoods,hood); cav=min(cav,max((R-.62)*w*.75,(abs(m.z-.4)-.85)*w));
    d=smin(d,(seg(l,vec4(0.,-.7,-.45,.80),vec4(0.,-2.2,-.75,1.10))-.05*sin(ha*7.+float(i)))*w*.8,.35);
    float dr=1e3; for(int j=0;j<4;j++){ float fj=float(j), x=-.42+fj*.28, L=(.75+1.5*h3(vec3(fj,float(i),2.)))*(i==0?.8:1.); vec3 a=vec3(x,-.52-.62*o+.5*x*x,1.06);
      vec3 pa=l-a; float h=clamp(-pa.y/L,0.,1.); dr=smin(dr,(length(vec3(pa.x,pa.y+L*h,(pa.z-0.*L*h)*.85))-mix(.17,.10,h)-.10*smoothstep(.75,1.,h))*w*.85,.09*w); }
    drool=min(drool,dr);
  }
  // okno-zawór w brzuchu
  vec3 h=q-hub; h.z+=h.x*.16; float R=length(h.xy);
  float hole=max(R-1.42,abs(h.z-.5)-1.3); drool=max(drool,1.80-R); d=smax(d,-hole,.06); skin=max(skin,-hole); hoods=max(hoods,-hole);
  d=max(d,-cav); hoods=max(hoods,-cav);
  float ba0=atan(h.x+.1,h.y), brow=(length(vec2(length(h.xy-vec2(-.02,-.05))-1.95,h.z-.10))-.34*smoothstep(2.2,.6,abs(ba0))+.05*sin(ba0*11.))*.85; // powieka nad oknem
  float fr=length(vec2(R-1.55,h.z-.02))-.24;
  float ba=atan(h.y,h.x), bs=.7854, bm=mod(ba+bs*.5,bs)-bs*.5; vec2 bk=R*vec2(cos(bm),sin(bm)); fr=min(fr,length(vec3(bk.x-1.55,bk.y,h.z-.24))-.15); // nity
  float ca=cos(wheel),sa=sin(wheel); vec2 r=mat2(ca,-sa,sa,ca)*h.xy; float s=1.0472, an=atan(r.y,r.x); an=mod(an+s*.5,s)-s*.5; vec2 k=length(r)*vec2(cos(an),sin(an));
  float spoke=length(vec2(max(k.x-1.45,0.),length(vec2(k.y,(h.z+.10)*.8))))-.105; spoke=min(spoke,length(vec3(h.xy,(h.z+.02)*1.2))-.34);
  float metal=min(pipe,min(fr,spoke)), glass=max(R-1.45,abs(h.z+.50)-.06);
  float o=smin(d,min(skin,hoods),.12); if(min(skin,hoods)<d) gMat=7.;
  if(cav<.05) gMat=2.; float bo=smin(o,brow,.10); if(brow<o) gMat=7.; o=bo;
  if(drool<o){o=drool;gMat=6.;} if(claw<o){o=claw;gMat=3.;} if(metal<o){o=metal;gMat=4.;} if(glass<o){o=glass;gMat=5.;}
  return max(o,-p.y)*.68;
}
vec3 nor(vec3 p){ vec2 e=vec2(.016,-.016); return normalize(e.xyy*map(p+e.xyy)+e.yyx*map(p+e.yyx)+e.yxy*map(p+e.yxy)+e.xxx*map(p+e.xxx)); }
void main(){
  vec2 uv=(gl_FragCoord.xy-feet)/ppu; float cy=cos(view.x),sy=sin(view.x),cp=cos(view.y),sp=sin(view.y);
  #define INV(v) (vec3(cy*(v).x-sy*(cp*(v).z-sp*(v).y), cp*(v).y+sp*(v).z, sy*(v).x+cy*(cp*(v).z-sp*(v).y)))
  vec3 ro=INV(vec3(uv,9.))+vec3(.45,0,0), rd=INV(vec3(0,0,-1.)); float t=0.; bool ok=false; vec3 p;
  for(int i=0;i<130;i++){ p=ro+rd*t; float d=map(p); if(d<.007){ok=true;break;} t+=d; if(t>17.) break; }
  o0=vec4(0); o1=vec4(0.,0.,0.,30.); o2=vec4(0); if(!ok) return;
  map(p); float m=gMat; vec3 n=nor(p), q=rest(p);
  float ao=0.; for(int i=1;i<=4;i++){ float s=.055*float(i*i); ao+=clamp(map(p+n*s)/.68/s,0.,1.)*.25; }
  vec3 L=normalize(vec3(-.55,.85,.62)); float sh=1.,z=.14; for(int i=0;i<9;i++){ float d=map(p+n*.04+L*z)/.68; sh=min(sh,clamp(6.*d/z+.15,0.,1.)); z+=clamp(d,.12,.8); if(z>5.) break; }
  vec3 hw=vec3(hub.x*(1.+def.w*.1)+def.y+def.x*.33,hub.y*def.z,hub.z+.7), lv=hw-p; float ld=dot(lv,lv), la=max(0.,.3+.7*dot(n,normalize(lv)))/(1.+ld*.42);
  float e=0.; if(m==5.){ vec3 h=q-hub; float R=length(h.xy), w=wheel*.8; vec2 g=mat2(cos(w),-sin(w),sin(w),cos(w))*h.xy;
    e=(.24+.36*smoothstep(.25,.8,vn(vec3(g*1.7,2.)))+.30*smoothstep(1.3,.1,length(h.xy-vec2(-.1,-.5)))-.18*smoothstep(1.,1.4,R))*smoothstep(0.,.6,glow)+(glow-.8)*.20; }
  mat3 V=mat3(cy,sp*sy,-cp*sy, 0.,cp,sp, sy,-sp*cy,cp*cy);
  o0=vec4(V*n,1.); o1=vec4(ao,max(dot(n,L),0.)*sh,m,t*1.125); o2=vec4(la*glow*(m==2.?.2:1.)*(.3+.7*ao),0.,clamp(e,0.,1.),0.);
}`;
