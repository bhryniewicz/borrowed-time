// studio_c – podmalówka: zakapturzona postać z latarnią przy kamiennej ścianie (SDF, rzut równoległy).
// Jednostka = 200 px kadru 1920×1080, y w górę.
precision highp float;
uniform vec2 uOff; uniform float uPose, uLight, uSway; uniform int uMode, uArm;
const vec3 HOOD_C = vec3(2.45, 3.62, 1.35);
float h1(vec3 p){ p=fract(p*.3183099+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float ns(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.-2.*f);
  return mix(mix(mix(h1(i),h1(i+vec3(1,0,0)),f.x),mix(h1(i+vec3(0,1,0)),h1(i+vec3(1,1,0)),f.x),f.y),
   mix(mix(h1(i+vec3(0,0,1)),h1(i+vec3(1,0,1)),f.x),mix(h1(i+vec3(0,1,1)),h1(i+vec3(1,1,1)),f.x),f.y),f.z); }
float smin(float a,float b,float k){ float h=clamp(.5+.5*(b-a)/k,0.,1.); return mix(b,a,h)-k*h*(1.-h); }
float smax(float a,float b,float k){ return -smin(-a,-b,k); }
mat2 rot(float a){ float c=cos(a),s=sin(a); return mat2(c,-s,s,c); }
float ell(vec3 p,vec3 r){ float k0=length(p/r),k1=length(p/(r*r)); return k0*(k0-1.)/k1; }
float box(vec3 p,vec3 b,float r){ vec3 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r; }
float cone(vec3 p,vec3 a,vec3 b,float r1,float r2){ vec3 ba=b-a; float h=clamp(dot(p-a,ba)/dot(ba,ba),0.,1.);
  return length(p-a-ba*h)-mix(r1,r2,h); }
vec3 hand(){ float t=uPose; float e=t*t*(3.-2.*t);
  return mix(vec3(3.62,2.37,2.1),vec3(4.02,4.28,1.75),e)+vec3(.30*sin(3.1416*e),0.,.25*sin(3.1416*e)); }
vec3 lanternTop(){ return hand()+vec3(0.,-.12,.10); }
vec3 flame(){ vec3 q=vec3(0.,-.82,0.); q.xy=rot(uSway)*q.xy; return lanternTop()+q; }
// materiał: 1 ściana 2 szata 3 wnętrze kaptura 4 dłoń 5 żelazo 6 szkło/płomień 7 czerwony pas 8 księga 9 proporzec 10 karty 11 rękaw 12 świeca
vec2 mn(vec2 a,vec2 b){ return a.x<b.x?a:b; }
float body(vec3 p,out float inner){
  // tułów
  vec3 q=p-vec3(2.4,0.,1.1);
  float ang=atan(q.x,q.z);
  float w=ns(vec3(q.x*1.2,q.y*.8,3.))*1.6;
  float low=smoothstep(3.0,.2,p.y);
  float r=mix(.50,1.02,low*low*.9+low*.15);
  float d=(length(q.xz*vec2(1.,1.22))-r)*.72;
  d+=(pow(abs(sin(ang*5.+w*2.2)),.6)*.12-.06+sin(ang*17.+w*5.)*.018)*low;
  d=smax(d,p.y-3.05,.35);
  // barki i peleryna
  float sh=ell(p-vec3(2.42,2.72,1.12),vec3(.86,.55,.60));
  d=smin(d,sh,.18);
  float cp=ell(p-vec3(2.44,2.95,1.16),vec3(.80,.42,.62));
  cp+=.07*pow(abs(sin(p.y*7.+q.x*2.6+w*2.5)),.6)-.04+.02*sin(p.y*22.+q.x*7.+w*5.);
  cp=smax(cp,-(p.y-2.72+.10*sin(ang*6.)+.06*sin(ang*13.+1.)),.03);
  d=min(d,cp);
  // lewe ramię (bliżej widza) zgięte do księgi
  vec3 el=vec3(1.62,1.92,1.55);
  float la=cone(p,vec3(1.80,2.72,1.2),el,.30,.30);
  float lf=cone(p,el,vec3(2.42,1.80,2.05),.27,.35);
  float lz=sin(p.x*15.+p.y*8.+w*4.)*.018+.06*pow(abs(sin(p.x*5.+p.y*7.+w*2.)),.6)-.03;
  d=smin(d,smin(la,lf,.12)+lz,.07);
  // kaptur: czubek odchylony do tyłu, otwór ku widzowi i w prawo
  vec3 k=p-HOOD_C; k.xz=rot(-.66)*k.xz;   // z = przód twarzy
  k.yz=rot(.10)*k.yz;
  float o=ell(k,vec3(.43,.56,.50));
  o=smin(o,cone(k,vec3(0.,.28,-.05),vec3(-.02,.70,-.30),.26,.05),.16);
  o=smin(o,ell(k-vec3(0.,-.48,-.05),vec3(.50,.30,.46)),.16);
  o+=.05*pow(abs(sin(k.y*5.+abs(k.x)*5.+k.z*3.+w)),.6)-.025+.012*sin(k.x*24.+k.y*5.);
  float cut=ell(k-vec3(0.,-.07,.36),vec3(.285,.44,.46));
  float vo=ell(k-vec3(0.,-.06,.02),vec3(.33,.44,.40));
  float hd=smax(o,-min(cut,vo),.03);
  inner=smoothstep(.05,-.02,min(cut,vo+.0))*step(length(k),.75);
  return min(d,hd);
}
float sleeve(vec3 p,out float hnd){
  vec3 S=vec3(2.98,2.74,1.22),H=hand(); float a=1.02,b=1.0;
  vec3 D=H-S; float L=min(length(D),a+b-.02); vec3 u=normalize(D);
  float x=(a*a-b*b+L*L)/(2.*L), y=sqrt(max(a*a-x*x,0.));
  vec3 down=normalize(vec3(.35,-1.,.25)); vec3 n=normalize(down-u*dot(down,u));
  vec3 E=S+u*x+n*y; vec3 W=mix(E,H,.66);
  float d=smin(cone(p,S,E,.30,.24),cone(p,E,W,.23,.21),.12);
  // zwisający, szeroki mankiet
  vec3 dr=W+vec3(-.06,-.62,-.02);
  float fall=cone(p,W,dr,.19,.07);
  float web=cone(p,mix(E,W,.55),mix(E,dr,.8),.17,.07);
  d=smin(d,smin(fall,web,.16),.14);
  float w=ns(p*1.7);
  d+=.075*pow(abs(sin(dot(p,vec3(5.,3.,2.))+w*3.)),.6)-.035+.014*sin(dot(p,vec3(-9.,23.,7.))+w*5.);
  // dłoń na kółku latarni
  hnd=cone(p,W,H,.095,.08);
  for(int i=0;i<4;i++){ float f=float(i); vec3 q=H+vec3(-.075+.055*f,.02-.008*f*f,.07);
    hnd=min(hnd,cone(p,q,q+vec3(.01,-.13,-.02),.036,.030)); }
  hnd=smin(hnd,cone(p,H+vec3(-.05,.0,0.),H+vec3(-.11,-.10,.10),.04,.03),.02);
  return d*.85;
}
vec2 lantern(vec3 p){
  vec3 q=p-lanternTop(); q.xy=rot(-uSway)*q.xy; q.xz=rot(.32)*q.xz; q/=1.28;
  float d=length(vec2(length(q.xy-vec2(0.,-.02))-.10,q.z))-.022;           // kółko
  d=min(d,cone(q,vec3(0.,-.12,0.),vec3(0.,-.24,0.),.022,.03));
  vec3 c=q-vec3(0.,-.33,0.); float s=clamp(-c.y/.18+.5,0.,1.);
  d=min(d,max(max(abs(c.x),abs(c.z))-mix(.05,.25,s),abs(c.y)-.09)*.7);      // daszek
  d=min(d,box(q-vec3(0.,-.435,0.),vec3(.25,.022,.25),.01));
  d=min(d,box(q-vec3(0.,-.91,0.),vec3(.23,.045,.23),.01));
  d=min(d,box(q-vec3(0.,-.965,0.),vec3(.17,.02,.17),.01));
  vec3 a=vec3(abs(q.x),q.y,abs(q.z));
  d=min(d,box(a-vec3(.195,-.66,.195),vec3(.022,.23,.022),.005));
  d=min(d,box(a-vec3(.0,-.66,.20),vec3(.010,.23,.010),.004));
  float g=box(q-vec3(0.,-.66,0.),vec3(.165,.21,.165),.03);
  return mn(vec2(d,5.),vec2(g,6.))*vec2(1.1,1.);
}
float wallH(vec2 p,out float id){
  p+=.13*(vec2(ns(vec3(p*2.3,1.)),ns(vec3(p*2.3,9.)))-.5)+.05*(vec2(ns(vec3(p*7.,1.)),ns(vec3(p*7.,9.)))-.5);
  p.y+=.05*sin(p.x*.9)+.03*sin(p.x*2.3+1.); float rh=.56; float r=floor(p.y/rh); float bw=.80+.45*h1(vec3(r,3.,1.));
  vec2 c=vec2(p.x/bw+.37*r+h1(vec3(r,1.,7.)),p.y/rh); vec2 f=fract(c)-.5; id=h1(vec3(floor(c),5.));
  vec2 e=(.5-abs(f))*vec2(bw,rh); float m=smoothstep(.0,.055,min(e.x,e.y));
  return m*(.03+.05*id)+.07*ns(vec3(p*2.6,2.))+.03*ns(vec3(p*9.,4.));
}
float wall(vec3 p){ float id; float d=p.z-wallH(p.xy,id);
  // filary na skrajach
  for(int i=0;i<2;i++){ float x=i==0?.05:9.45; float r=.42+.02*sin(p.y*14.);
    float c=length(vec2(p.x-x,p.z-.05))-r-.03*ns(p*3.); c=min(c,length(vec2(p.x-x,p.z-.05))-.17+ -.0);
    float ring=max(length(vec2(p.x-x,p.z-.05))-.52,abs(p.y-4.55)-.09); d=min(d,min(c,ring)); }
  return d*.7; }
vec2 map(vec3 p,int sh){
  vec2 r=vec2(wall(p),1.);
  if(p.x<4.6){ float inn; float b=body(p,inn); r=mn(r,vec2(b*.8,inn>.5?3.:2.));
    // czerwone pasy stuły
    vec3 q=p-vec3(2.62,1.3,1.1); float z=.94+.10*smoothstep(2.4,.4,p.y)*2.;
    float st=box(vec3(q.x-.04*sin(p.y*3.),p.y-.55,p.z-1.98-.22*smoothstep(1.6,.2,p.y)),vec3(.125,.95,.03),.01);
    r=mn(r,vec2(st*.8,7.));
    // księga druków pod ręką
    vec3 k=p-vec3(2.52,2.14,2.08); k.xy=rot(.20)*k.xy; k.xz=rot(-.15)*k.xz;
    r=mn(r,vec2(box(k,vec3(.34,.44,.10),.015),8.));
    r=mn(r,vec2(box(k-vec3(.03,.012,0.),vec3(.335,.45,.065),.005),10.));
    // palce lewej dłoni
    float fi=1.; for(int i=0;i<4;i++){ float f=float(i); vec3 s=vec3(2.44+.02*f,1.78+.075*f,2.22);
      fi=min(fi,cone(p,s,s+vec3(.20-.02*f,.035,.03),.045,.034)); }
    r=mn(r,vec2(fi,4.));
    if(uArm==1||sh==1){ float hn; float s=sleeve(p,hn); r=mn(r,vec2(s,11.)); r=mn(r,vec2(hn,4.5));
      if(sh==0) r=mn(r,lantern(p)*vec2(.85,1.)); }
  }
  // proporzec na prawym filarze
  if(p.x>8.4){ float y=p.y; float wv=.05*sin(y*2.3+1.)+.03*sin(p.x*16.+y*1.5);
    float b=box(vec3(p.x-9.12,y-3.55,p.z-.62-wv),vec3(.30,1.15,.02),.01);
    b=max(b,-(y-2.62+abs(p.x-9.12)*1.1-.06*sin(p.x*40.)));
    r=mn(r,vec2(b*.7,9.));
    r=mn(r,vec2(cone(p,vec3(8.74,4.68,.62),vec3(9.6,4.68,.62),.035,.035),5.)); }
  // świece na konsoli
  if(p.y<1.2&&p.x>8.){ float c=box(p-vec3(8.72,.50,.35),vec3(.38,.05,.30),.02); r=mn(r,vec2(c,1.));
    for(int i=0;i<3;i++){ float f=float(i); vec3 b=vec3(8.50+.2*f,.55,.42+.1*mod(f,2.));
      r=mn(r,vec2(cone(p,b,b+vec3(0.,.14+.10*mod(f+1.,2.),0.),.06,.05),12.)); } }
  return r;
}
vec3 nrm(vec3 p){ vec2 e=vec2(.004,0.); return normalize(vec3(map(p+e.xyy,0).x-map(p-e.xyy,0).x,
  map(p+e.yxy,0).x-map(p-e.yxy,0).x,map(p+e.yyx,0).x-map(p-e.yyx,0).x)); }
float shadow(vec3 p,vec3 l){ vec3 d=l-p; float L=length(d); d/=L; float t=.05,s=1.;
  for(int i=0;i<44;i++){ float h=map(p+d*t,1).x; s=min(s,7.*h/t); t+=clamp(h,.025,.25); if(s<.01||t>L-.12)break; }
  return clamp(s,0.,1.); }
float ao(vec3 p,vec3 n){ float a=0.,s=1.; for(int i=1;i<5;i++){ float h=.07*float(i); a+=(h-map(p+n*h,0).x)*s; s*=.7; }
  return clamp(1.-1.9*a,0.,1.); }
void main(){
  vec2 px=(gl_FragCoord.xy+uOff)/200.; vec3 ro=vec3(px,4.5),rd=vec3(0.,0.,-1.); float t=0.; vec2 h;
  for(int i=0;i<150;i++){ h=map(ro+rd*t,0); if(h.x<.0015)break; t+=h.x; if(t>4.6)break; }
  vec3 p=ro+rd*t; float m=h.y; vec3 n=nrm(p);
  if(uMode==1){ float arm=(m==11.||m==5.||m==6.||m==4.5)&&p.x<4.7?1.:0.; if(m==5.&&p.x>8.)arm=0.;
    gl_FragColor=vec4(arm,(m>1.5&&p.x<4.7)?1.:0.,(m==5.||m==6.||m==4.||m==4.5||m==10.||m==12.)?1.:0.,1.); return; }
  float id; float wh=wallH(p.xy,id);
  vec3 al=vec3(.20,.20,.25);
  if(m==1.) al=mix(vec3(.17,.17,.215),vec3(.27,.27,.31),id)*(.55+.45*smoothstep(.02,.08,wh))*(.75+.5*ns(vec3(p.xy*1.3,3.)));
  if(m==2.||m==11.) al=vec3(.072,.066,.092)*(.75+.5*ns(p*4.));
  if(m==2.) al=mix(al,vec3(.27,.05,.085),.6*smoothstep(.55,.75,ns(vec3(p.xy*vec2(7.,1.1),6.)))*smoothstep(1.5,.1,p.y));
  if(m==3.) al=vec3(.004);
  if(m==4.||m==4.5) al=vec3(.50,.40,.40);
  if(m==5.) al=vec3(.16,.155,.18); if(m==7.||m==9.) al=vec3(.30,.035,.065)*(.7+.5*ns(p*vec3(9.,2.,3.)));
  if(m==8.) al=vec3(.115,.028,.042); if(m==10.) al=vec3(.55,.46,.44)*(.6+.4*step(.5,fract(p.z*26.))); if(m==12.) al=vec3(.35,.08,.10);
  float A=ao(p,n);
  // chłodne światło zastane z góry-lewej + blada poświata z tyłu
  vec3 c=al*A*(.045+.13*max(dot(n,normalize(vec3(-.55,.75,.45))),0.))*vec3(.82,.88,1.02);
  float rim=pow(1.-max(n.z,0.),2.6); if(m>1.5&&m!=3.) c+=al*rim*.30*vec3(.75,.95,.88)*A; if((m==2.||m==11.)&&p.x<4.7) c+=vec3(.20,.31,.235)*uLight*pow(clamp(1.-n.z,0.,1.),1.7)*max(dot(n,normalize(vec3(.95,.25,.1))),0.)*exp(-.22*length(flame().xy-p.xy))*2.2*(m==11.?.55:1.);
  // latarnia
  vec3 l=flame(); vec3 lw=l; lw.z+=m==1.?.55:.22; if(m!=1.) lw.x+=.15; vec3 d=lw-p; float L=length(d); vec3 ld=d/L;
  float sh=shadow(p+n*.03,lw); if(m==11.||m==4.5||m==6.) sh=1.; if(m==2.||m==3.) sh=mix(sh,1.,.45); float fall=1./(1.+.16*L*L+.012*L*L*L*L);
  if(m==1.) fall=1.35/(1.+.10*L*L+.018*L*L*L*L);
  float df=max(dot(n,ld)*.85+.15,0.); if(m==5.) sh=1.;
  vec3 LC=vec3(.66,1.,.74)*uLight;
  if(m==5.&&p.x<5.) df*=.10; if(m==4.||m==4.5) df*=.45; c+=al*LC*df*fall*sh*3.1*mix(A,1.,.35);
  if(m==5.) c+=LC*.05*pow(max(dot(reflect(-ld,n),vec3(0,0,1)),0.),6.);
  // czerwony żar świec
  vec3 r=vec3(8.7,1.0,.75)-p; float R=length(r); c+=al*vec3(1.,.10,.14)*max(dot(n,r/R)*.7+.3,0.)*1.15/(1.+4.*R*R);
  if(m==6.){ vec3 q=p-flame(); float g=exp(-dot(q.xy*vec2(1.5,.95),q.xy*vec2(1.5,.95))*26.);
    float fl=length(vec2(q.x*(1.7+1.8*smoothstep(-.05,.18,q.y)),q.y-.01))-.115;
    c=vec3(.30,.52,.36)*(.22+.75*g)*uLight+vec3(.03,.045,.04); c=mix(c,vec3(.97,1.,.90)*(.35+.65*min(uLight,1.)),smoothstep(.02,-.03,fl));
    c+=vec3(.05,.07,.06)*step(.10,abs(fract((q.x+q.y)*3.)-.5)-.36); }
  c=pow(c/(1.+c*.35),vec3(1./2.0));
  gl_FragColor=vec4(c,1.);
}
