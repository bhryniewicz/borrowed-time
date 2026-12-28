export const FRAG = `
precision highp float; precision highp int;
out vec4 outColor;
uniform vec4 heads[7]; uniform float open[7];
uniform vec4 capA[N]; uniform vec4 capB[N]; uniform float capM[N];
uniform vec3 prof[NP]; uniform sampler2D paint;
uniform vec2 res, view, feet, crawl; uniform float ppu, wheel, glow, melt, hurt; uniform vec4 def; uniform vec3 hub;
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
  for(int i=0;i<NP-1;i++) if(y<=prof[i+1].x){ float w=prof[i+1].x-prof[i].x,k=(y-prof[i].x)/w; int a=max(i-1,0),b=min(i+2,NP-1); // krzywa gładka w węzłach
    vec2 m0=(prof[i+1].yz-prof[a].yz)/(prof[i+1].x-prof[a].x)*w,m1=(prof[b].yz-prof[i].yz)/(prof[b].x-prof[i].x)*w; float k2=k*k,k3=k2*k;
    cr=(2.*k3-3.*k2+1.)*prof[i].yz+(k3-2.*k2+k)*m0+(3.*k2-2.*k3)*prof[i+1].yz+(k3-k2)*m1; break; }
  vec2 v=vec2(q.x-cr.x,q.z/DEPTH); float a=atan(v.y,v.x);
  // spływające fałdy + pseudonóżki przy posadzce (stoją na posadzce, więc w kadrze jadą do tyłu)
  float fold=vn(vec3(a*3.4,q.y*.42,3.))+.5*vn(vec3(a*8.,q.y*.8,9.))-.75;
  float low=exp(-q.y*1.15);
  float foot=sin((q.x/2.7+crawl.x)*18.8496+q.z*1.2)*crawl.y*low;
  float d=(length(v)-cr.y-fold*(.42+.35*low)-foot)*.55;
  return smax(d,q.y-7.6,.5);
}

// id: 0 ciało, 1 pazur, 2 rura/metal, 3 szyba, 4 ślina, 5 gardziel
float gMat; float gLid;
float map(vec3 p){
  vec3 q=rest(p);
  float d=mass(q); gMat=0.; gLid=0.;
  // ręce, strzępy
  float claw=1e3,pipe=1e3,arm=1e3;
  for(int i=0;i<N;i++){ if(capA[i].y<-20.) continue; float c=seg(p,capA[i],capB[i]); if(capM[i]<.5) arm=smin(arm,c,.22); else if(capM[i]<1.5) claw=min(claw,c); else pipe=min(pipe,c); }
  d=smin(d,arm,.55);
  // kaptury
  float drool=1e3,cav=1e3;
  for(int i=0;i<7;i++){ vec3 l=(q-heads[i].xyz)/heads[i].w; if(dot(l,l)>16.) continue; float w=heads[i].w, o=open[i];
    float hood=(length(l*vec3(1.,.86,1.))-1.)*w*.86; hood=smin(hood,(length((l-vec3(-.05,.55,.62))*vec3(.92,1.35,1.))-.72)*w*.75,.18*w);
    d=smin(d,hood,i==0?.7:.45); gLid=max(gLid,smoothstep(1.5,.75,length((l-vec3(-.05,.55,.55))*vec3(.85,1.1,.6))));
    vec3 m=l-vec3(.10,-.14-.22*o,.95); cav=min(cav,(length(m*vec3(1.55,1.25/(.6+.85*o),.85))-.72)*w*.6);
    float wob=vn(vec3(l.x*5.,float(i)*7.,1.))*1.1;
    for(int j=0;j<4;j++){ float fj=float(j); float x=-.36+fj*.25, L=(1.6+2.8*h3(vec3(fj,float(i),2.)))*(i==0?1.25:1.); vec3 a=vec3(x,-.55-.62*o+.25*abs(x),1.02-.1*abs(x)); 
      vec3 pa=l-a; float h=clamp(-pa.y/L,0.,1.); drool=min(drool,(length(vec3(pa.x+.05*sin(l.y*4.+fj*2.),pa.y+L*h,(pa.z-.1*h)*.8))-mix(.10+.05*mod(fj,2.),.012,h)*(1.+.35*sin(l.y*5.+fj*2.)))*w*.8); }
  }
  float n=vn(q*vec3(2.6,1.2,2.6)+4.)*.62+vn(q*vec3(6.5,3.2,6.5))*.3-.46;
  // nacieki: warstwa zachodzi na warstwę jak stygnący wosk, brzeg poszarpany
  float ly=fract(p.y/def.z*.95+vn(q*vec3(1.7,.5,1.7))*2.2+vn(q*vec3(5.,1.,5.))*.55), ly2=fract(q.y*2.1+vn(q*vec3(3.,1.,3.)+7.)*2.6);
  float led=(1.-ly)*smoothstep(0.,.34,ly), led2=(1.-ly2)*smoothstep(0.,.4,ly2);
  float ed=smoothstep(.35,.75,vn(q*vec3(1.1,.9,1.1)+20.));
  d-=n*.34+(led-.3)*.20*ed+(led2-.3)*.07*(1.-ed);
  // okno w brzuchu
  vec3 h=q-hub; h.z+=h.x*.16; float R=length(h.xy*vec2(1.,.97))+(vn(vec3(h.xy*2.2,5.))-.5)*.12;
  float hole=max(R-1.27,abs(h.z)-.75); d=smax(d,-hole,.12);
  d=smax(d,-cav,.08);
  float brow=max(length(vec2(length(h.xy-vec2(-.05,-.1))-1.82,h.z-.02))-.17-.1*vn(q*4.),-(h.y-.2)*.7);
  d=smin(d,brow,.3);
  float frame=length(vec2(R-1.36,h.z+.02))-.10-.13*vn(q*vec3(4.,4.,4.));
  float ca=cos(wheel),sa=sin(wheel); vec2 r=mat2(ca,-sa,sa,ca)*h.xy; float s=1.0472, an=atan(r.y,r.x); an=mod(an+s*.5,s)-s*.5; vec2 k=length(r)*vec2(cos(an),sin(an));
  float spoke=length(vec2(max(k.x-1.3,0.),length(vec2(k.y,h.z+.16))))-.06-.075*vn(vec3(r*4.5,1.)); spoke=min(spoke,length(vec3(h.xy,(h.z+.1)*1.2))-.2-.08*vn(q*6.));
  float metal=smin(frame,spoke,.1);
  float glass=max(R-1.3,abs(h.z+.55)-.06);
  float o=d;
  if(drool<o){o=drool;gMat=4.;} if(claw<o){o=claw;gMat=1.;} if(pipe<o){o=pipe;gMat=2.;} if(metal<o){o=metal;gMat=2.;} if(glass<o){o=glass;gMat=3.;}
  if(gMat==0.&&cav<.13) gMat=5.;
  return max(o,-p.y)*.62;
}
vec3 nor(vec3 p){ vec2 e=vec2(.018,-.018); return normalize(e.xyy*map(p+e.xyy)+e.yyx*map(p+e.yyx)+e.yxy*map(p+e.yxy)+e.xxx*map(p+e.xxx)); }

vec3 ramp(float s){ // tony ilustracji: czerń śliwy → wrzos → brudny róż
  vec3 c=mix(vec3(.050,.036,.066),vec3(.135,.090,.155),smoothstep(0.,.22,s));
  c=mix(c,vec3(.245,.155,.255),smoothstep(.2,.45,s)); c=mix(c,vec3(.440,.262,.345),smoothstep(.45,.75,s)); return mix(c,vec3(.760,.540,.550),smoothstep(.75,1.08,s)); }

void main(){
  vec2 uv=(gl_FragCoord.xy-feet)/ppu; float cy=cos(view.x),sy=sin(view.x),cp=cos(view.y),sp=sin(view.y);
  // obrót kadru: x' = R_x(pitch) R_y(yaw) x → odwrotnie
  #define INV(v) (vec3(cy*(v).x-sy*(cp*(v).z-sp*(v).y), cp*(v).y+sp*(v).z, sy*(v).x+cy*(cp*(v).z-sp*(v).y)))
  vec3 ro=INV(vec3(uv,9.))+vec3(.45,0,0), rd=INV(vec3(0,0,-1.));
  float t=0.,near=1e3; bool ok=false; vec3 p;
  for(int i=0;i<150;i++){ p=ro+rd*t; float d=map(p); near=min(near,d); if(d<.006){ok=true;break;} t+=d; if(t>18.) break; }
  if(!ok){ outColor=vec4(.05,.035,.07,smoothstep(.03,.0,near)*.6); return; }
  map(p); float m=gMat,lid=gLid; vec3 n=nor(p),q=rest(p);
  float ao=1.; for(int i=1;i<=4;i++){ float s=.13*float(i)*float(i)*.5; ao-=(s-map(p+n*s)/.62)*.55/float(i); } ao=clamp(ao,0.,1.);
  float key=max(0.,dot(n,normalize(vec3(-.45,.85,.5)))), front=max(0.,dot(n,normalize(vec3(.1,.15,1.))));
  float back=pow(1.-max(0.,dot(n,-rd)),2.6)*smoothstep(-.35,.6,n.y);
  // pędzel ilustracji przyklejony do bryły
  vec2 iuv=vec2((q.x*100.+900.)/1672.,1.-(880.-q.y*100.)/941.);
  float pt=texture(paint,iuv).r-.5, pt2=texture(paint,iuv*vec2(1.7,1.7)+vec2(q.z*.07,.31)).r-.5;
  float big=smoothstep(.25,.75,vn(q*vec3(.75,.38,.75)+11.)); // duże plamy światła i cienia
  float s=(.02+.95*key*key*key+.12*front)*mix(.22,1.12,big); s=s*mix(.06,1.,ao*ao)+(pt*.36+pt2*.2)*(.3+key)+lid*(.10+.30*key)*ao;
  s*=mix(.5,1.,smoothstep(.0,3.2,p.y)); // dół ciężki, ciemny
  vec3 c=ramp(s);
  if(m==1.){ c=ramp(s*.9+.12)*vec3(1.,.95,1.05); }
  if(m==2.){ c=mix(vec3(.030,.024,.046),vec3(.255,.190,.255),clamp(key*.7+front*.12+pt*.7,0.,1.))*mix(.5,1.,ao); if(length(q.xy-hub.xy)<1.2&&q.z>1.2) c*=.45; c+=vec3(.30,.17,.19)*pow(max(0.,dot(reflect(rd,n),normalize(vec3(-.45,.85,.5)))),10.)*.6; }
  if(m==4.) c=ramp(s*.7+.36+pt*.2);
  vec3 blue=vec3(.30,.46,.98);
  if(m==5.){ c=mix(vec3(.022,.014,.032),c,.12); }
  // światło okna na ciele i blask z gardzieli dolnych kapturów
  vec3 hw=vec3(hub.x*(1.+def.w*.1)+def.y+def.x*.33,hub.y*def.z,hub.z+.75), lv=hw-p; float ld=dot(lv,lv);
  c+=blue*glow*(.55*max(0.,dot(n,normalize(lv))+.25)/(1.+ld*.75))*(m==5.?.3:1.)*mix(.4,1.,ao);
  c+=vec3(.62,.20,.30)*back*(.55+.45*smoothstep(1.,6.,p.y))*ao; // różowa łuna zza pleców
  c+=vec3(.16,.24,.55)*pow(max(0.,n.x),2.)*back*1.2;
  if(m==3.){ vec3 h=q-hub; float R=length(h.xy); float f=vn(vec3(h.xy*2.1+vec2(0,wheel*.7),2.))*.65+vn(vec3(h.xy*5.,wheel))*.35; float lo=smoothstep(1.,-1.1,h.y);
    f=smoothstep(.2,.8,f); float e=(.34+1.0*f*mix(.5,1.3,lo))*glow*smoothstep(1.6,.4,R); c=mix(vec3(.05,.07,.16),vec3(.27,.42,.86),clamp(e,0.,1.)); c=mix(c,vec3(.72,.86,1.),smoothstep(.72,1.5,e+pt*.25)); }
  c=mix(c,c*vec3(1.25,.8,.85),hurt*.35);
  outColor=vec4(pow(clamp(c,0.,1.),vec3(.88)),1.);
}`;
