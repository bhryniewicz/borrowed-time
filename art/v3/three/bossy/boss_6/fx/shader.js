export const FRAG = `
precision highp float; precision highp int;
out vec4 outColor;
uniform vec4 capA[N]; uniform vec4 capB[N]; uniform float capM[N]; uniform sampler2D paint;
uniform vec2 feet, view; uniform vec3 def; uniform float ppu, open, glow, melt, hurt, crawl, tail, air;
float h3(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
float vn(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
             mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
float smin(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float smax(float a,float b,float k){ return -smin(-a,-b,k); }
float seg(vec3 p,vec4 a,vec4 b){ vec3 pa=p-a.xyz,ba=b.xyz-a.xyz; float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.); return length(pa-ba*h)-mix(a.w,b.w,h); }
vec3 rest(vec3 p){ float k=p.y/2.4; return vec3((p.x-def.x*k*k)/(1.+def.z),p.y/def.y,p.z/(1.+def.z*.7)); }
const vec3 HC=vec3(.12,1.5,.1);
float gMat,gThroat,gLid;
// Kaptur sam skręca o view.x – trzy czwarte w prawo; tułów i ręce zostają w osi marszu.
vec3 face(vec3 q){ q-=HC; float c=cos(view.x),s=sin(view.x); return vec3(c*q.x+s*q.z,q.y,-s*q.x+c*q.z)/vec3(.80,.86,.80); }
float map(vec3 p){
  vec3 q=rest(p); gMat=0.; vec3 l=face(q);
  float hood=(length(l)-1.)*.8;
  hood=smin(hood,(length((l-vec3(0.,.52,.5))*vec3(.9,1.35,1.))-.74)*.62,.16);             // okap nad oczami
  hood=smin(hood,(length((l-vec3(0.,-.95,.62))*vec3(1.05,1.5,1.2))-.55)*.55,.22);          // żuchwa
  gLid=smoothstep(1.4,.7,length((l-vec3(0.,.5,.6))*vec3(.8,1.2,.6)));
  float d=hood;
  if(air<.5){ // spódnica z rozlanego szlamu i ogon w lewo
    float a=atan(q.z,q.x), r=.98+.30*exp(-q.y*2.2)-.22*q.y, fold=vn(vec3(a*3.,q.y*.9,2.))-.5;
    float foot=.07*sin((q.x+crawl*2.)*9.42)*exp(-q.y*3.);
    float body=max((length(q.xz/vec2(1.,.82))-r-fold*.30-foot)*.6,q.y-1.4);
    d=smin(d,body,.55);
    d=smin(d,seg(q,vec4(-.4,.18,0.,.42),vec4(-1.35,.02,.1,.12)),.45);
  } else { // kula z ociekającym dołem
    for(int j=0;j<4;j++){ float fj=float(j); d=smin(d,seg(q,vec4(-.45+.3*fj,.95,.1,.24),vec4(-.55+.36*fj,.35-.18*mod(fj,2.),0.,.03)),.22); }
  }
  float arm=1e3,claw=1e3;
  for(int i=0;i<N;i++){ if(capA[i].y<-20.) continue; float c=seg(p,capA[i],capB[i]); if(capM[i]<.5) arm=smin(arm,c,.08); else claw=min(claw,c); }
  d=smin(d,arm,.2);
  float n=vn(q*vec3(4.,2.2,4.)+4.)*.6+vn(q*vec3(9.,5.,9.))*.3-.45, ly=fract(q.y*1.9+vn(q*vec3(2.6,.8,2.6))*2.2);
  d-=n*.13+((1.-ly)*smoothstep(0.,.34,ly)-.3)*.085;
  // gardziel i dwa oczodoły
  vec3 m=l-vec3(.04*sin(l.y*5.),-.36-.12*open,.95); float cav=(length(m*vec3(1.75-.35*l.y,1.28/(.45+.5*open),.8))-.70)*.42;
  float eye=(min(length((l-vec3(-.36,.40,.98))*vec3(1.05,1.45+.7*l.x,.8)),length((l-vec3(.36,.40,.98))*vec3(1.05,1.45-.7*l.x,.8)))-.23)*.55;
  gThroat=smoothstep(.95,.25,l.z); d=smax(d,-cav,.05); d=smax(d,-eye,.05);
  float drool=1e3;
  for(int j=0;j<7;j++){ float fj=float(j),x=-.33+fj*.11,r=h3(vec3(fj,2.,5.)),jw=-.62-.30*open; // ślina: długie strugi z żuchwy, krótkie sople z podniebienia
    bool up=mod(fj,2.)>.5; vec3 a=up?vec3(x,-.02+.12*open-1.6*x*x,1.0):vec3(x*1.15,jw+1.2*x*x,1.06), b=a+vec3(.03*sin(fj*3.),up?-.22-.42*r*open:-.40-.45*r,.02);
    vec3 pa=l-a,ba=b-a; float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.); drool=min(drool,(length(pa-ba*h)-mix(.055,.012,h)-.018*smoothstep(.75,1.,h))*.7); }
  float o=d;
  if(drool<o){o=drool;gMat=4.;} if(claw<o){o=claw;gMat=1.;}
  if(gMat==0.&&cav<.05) gMat=5.; if(gMat==0.&&eye<.04) gMat=6.;
  return (air<.5?max(o,-p.y):o)*.62;
}
vec3 nor(vec3 p){ vec2 e=vec2(.008,-.008); return normalize(e.xyy*map(p+e.xyy)+e.yyx*map(p+e.yyx)+e.yxy*map(p+e.yxy)+e.xxx*map(p+e.xxx)); }
vec3 ramp(float s){ vec3 c=mix(vec3(.060,.042,.078),vec3(.160,.105,.180),smoothstep(0.,.22,s));
  c=mix(c,vec3(.290,.180,.295),smoothstep(.2,.45,s)); c=mix(c,vec3(.500,.300,.385),smoothstep(.45,.75,s)); return mix(c,vec3(.830,.600,.600),smoothstep(.75,1.08,s)); }
void main(){
  vec2 uv=(gl_FragCoord.xy-feet)/ppu; float cp=cos(view.y),sp=sin(view.y);
  vec3 ro=vec3(uv.x,cp*uv.y+sp*6.,cp*6.-sp*uv.y),rd=vec3(0,-sp,-cp);
  float t=0.,near=1e3; bool ok=false; vec3 p;
  for(int i=0;i<140;i++){ p=ro+rd*t; float d=map(p); near=min(near,d); if(d<.003){ok=true;break;} t+=d; if(t>12.) break; }
  if(!ok){ outColor=vec4(.05,.035,.07,smoothstep(.02,.0,near)*.6); return; }
  map(p); float m=gMat,lid=gLid,th=gThroat; vec3 n=nor(p),q=rest(p);
  float ao=1.; for(int i=1;i<=4;i++){ float s=.05*float(i)*float(i)*.5; ao-=(s-map(p+n*s)/.62)*1.3/float(i); } ao=clamp(ao,0.,1.);
  float key=max(0.,dot(n,normalize(vec3(-.45,.85,.5)))),front=max(0.,dot(n,normalize(vec3(.1,.15,1.)))),back=pow(1.-max(0.,dot(n,-rd)),2.6)*smoothstep(-.35,.6,n.y);
  float pt=texture(paint,q.xy*.23+.3).r-.5,pt2=texture(paint,q.xy*.4+vec2(q.z*.1,.6)).r-.5;
  float s=(.06+.92*key*key+.17*front)*mix(.55,1.1,smoothstep(.25,.75,vn(q*vec3(1.6,.9,1.6)+3.))); s=s*mix(.08,1.,ao*ao)+(pt*.34+pt2*.18)*(.3+key)+lid*(.10+.25*key)*ao;
  s*=mix(.6,1.,smoothstep(0.,1.,p.y+air));
  vec3 c=ramp(s); if(m==1.) c=ramp(s*.9+.3); if(m==4.) c=ramp(s*.7+.42+pt*.2);
  if(m==5.||m==6.) c=vec3(.022,.014,.032);
  if(m==5.) c+=vec3(.27,.42,.95)*glow*th*th*.62;          // resztka światła okna w gardzieli
  if(m==6.) c+=vec3(.27,.42,.95)*glow*.10;
  vec3 mp=vec3(.12+def.x*.3,1.05*def.y,1.35),lv=mp-p; c+=vec3(.30,.46,.98)*glow*.20*max(0.,dot(n,normalize(lv))+.2)/(1.+dot(lv,lv)*3.)*(m>=5.?0.:1.);
  c+=vec3(.62,.20,.30)*back*.6*ao;
  c=mix(c,c*vec3(1.3,.75,.8),hurt*.4);
  outColor=vec4(pow(clamp(c,0.,1.),vec3(.85)),1.);
}`;
