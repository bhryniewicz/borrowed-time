// WYBUCH SPOD STEMPLA – wolumetryczny (raymarching w shaderze three.js): z obwodu prostokąta gumy wystrzela światło,
// kula ognia rozlewa się w płaski pierścień, dym rwie się i gaśnie. Promienie to prawdziwe snopy: światło ze środka
// rozmyte promieniście i zasłaniane przez dym. Na końcu filtr Kuwahary – plamy pędzla zamiast gładkiego renderu.
// Wynik bez barw (kolor nadaje shaders/bonus_blast.gdshader z palety): R żar, G oświetlenie dymu × krycie, B krycie.
// Klatki: 0…11 co 1/60 s, dalej co 1/30 s; płótno 16×12 jednostek (1 = 100 px ekranu), środek = środek odcisku.
import * as THREE from 'three';

export const W = 640, H = 480, FRAMES = 36;
export const time = (i) => (i < 12 ? i : 12 + (i - 12) * 2) / 60;
const SS = 1;
const vs = 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}';
const NOISE = `
float h3(vec3 p){p=fract(p*.3183099+vec3(.71,.113,.419));p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
  mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fbm(vec3 p,int o){float a=.5,s=0.;for(int i=0;i<5;i++){if(i>=o)break;s+=a*n3(p);p=p*2.07+vec3(3.1,1.7,5.3);a*=.5;}return s/.94;}
`;
const VOL = `precision highp float;varying vec2 v;uniform float t;uniform vec2 box;uniform float j;${NOISE}
float R,Ri,ero;
float dens(vec3 p,out float r,out float n){
 vec3 e=p/vec3(1.42,1.,.62);r=length(e);
 vec3 q=e/(.55+R*.30)*1.55;                                  // struktura rośnie razem z wybuchem
 float w=fbm(q*.8+vec3(0.,-t*.5,7.),3);
 n=fbm(q+vec3(w*2.2,w*1.7-t*.6,w*1.3),5);
 float spike=n3(vec3(normalize(e+1e-3)*3.4+11.));            // jęzory: wybuch nie jest okrągły
 float edge=R*(.46+.62*n+.34*spike);
 float d=smoothstep(0.,.30+.12*R,edge-r);
 d*=smoothstep(Ri*(.45+.8*n),Ri*(.75+.8*n)+.9*step(.01,Ri)+1e-3,r);  // środek się przeciera – odcisk musi być czytelny
 return d*smoothstep(ero,ero+.22,n);
}
void main(){
 vec2 P=(v-.5)*vec2(16.,12.);
 R=4.3*(1.-exp(-8.5*t))+1.7+.9*t;Ri=4.6*smoothstep(.10,.55,t);ero=mix(.20,.80,pow(clamp((t-.16)/.92,0.,1.),1.05));
 float T=1.,heat=0.,lit=0.;float dz=6./44.;
 for(int i=0;i<44;i++){
  vec3 p=vec3(P,3.-(float(i)+j)*dz);float r,n;float d=dens(p,r,n);
  if(d>.004){
   float a=1.-exp(-d*dz*2.6),r2,n2;
   float d2=dens(p*.86+vec3(-.10,.16,.2),r2,n2);             // cień własny: światło ze środka i trochę z góry-lewej
   float sh=exp(-d2*1.7);
   float core=exp(-2.6*t)*2.6*exp(-r*.24)+.12;
   float h=smoothstep(.47,.66,1.-n+.42*exp(-13.*t))*exp(-3.9*t)*3.4*max(0.,1.15-r/(R*1.25));   // żar w szczelinach dymu
   heat+=T*a*max(h,0.);lit+=T*a*(sh*core+.22*clamp(P.y*.12+.5-d2*.4,0.,1.));T*=1.-a;if(T<.01)break;}
 }
 gl_FragColor=vec4(heat,lit,1.-T,1.);
}`;
const RAYS = `precision highp float;varying vec2 v;uniform sampler2D m;uniform float t;uniform vec2 box;uniform float j;${NOISE}
float src(vec2 P){                                            // światło wycieka szczeliną wokół gumy stempla
 vec2 q=abs(P)-box;float d=length(max(q,0.))+min(max(q.x,q.y),0.);
 float a=atan(P.y,P.x);float g=.35+1.3*pow(n3(vec3(cos(a)*7.,sin(a)*7.,t*3.)),2.);
 return exp(-abs(d)*1.5)*g;}
void main(){
 vec2 P=(v-.5)*vec2(16.,12.);vec4 s=texture2D(m,v);float L=length(P);vec2 dir=P/max(L,.001);
 float acc=0.;
 for(int i=0;i<40;i++){float k=(float(i)+j)/40.;vec2 q=P*(1.-k*.93);
  vec3 o=texture2D(m,q/vec2(16.,12.)+.5).rgb;acc+=(src(q)*1.5+o.r*.10)*(1.-o.b*.35)*(1.-.45*k);}
 acc/=40.;
 float a=atan(P.y,P.x),life=exp(-3.9*t);
 float fan=n3(vec3(cos(a)*5.5,sin(a)*5.5,2.3))*.62+n3(vec3(cos(a)*17.,sin(a)*17.,9.))*.38;
 float beam=smoothstep(.44,.74,fan);                          // snopy: ostre kliny na wachlarzu
 float reach=(2.5+17.*(1.-exp(-14.*t)))*(.55+.75*fan);
 float ray=acc*(.5+2.6*beam)*smoothstep(reach,reach*.25,L)*life*2.4;
 float kl=smoothstep(.735,.80,n3(vec3(cos(a)*9.5,sin(a)*9.5,31.)))*smoothstep(reach*1.15,reach*.2,L)*exp(-6.5*t); // kolce
 float rw=1.2+15.*(1.-exp(-5.5*t)),re=length(P/vec2(1.25,.92))+.35*n3(vec3(P*.9,2.));
 float ring=exp(-pow((re-rw*.62)/(.22+3.2*t),2.))*exp(-9.*t)*1.5*smoothstep(.30,.75,n3(vec3(cos(a)*2.6,sin(a)*2.6,4.))); // fala
 float flash=exp(-t*42.)*exp(-L*.16)*1.4+exp(-t*7.)*exp(-L*.42)*1.2;
 vec2 bq=abs(P)-box;float out_=smoothstep(-.5,1.3,length(max(bq,0.))+min(max(bq.x,bq.y),0.)); // snopy dopiero spod brzegu gumy
 float hot=s.r+(ray*.8+kl*.9)*(1.-s.b*mix(.45,.85,smoothstep(.05,.4,t)))*out_+ring*.55+flash;
 gl_FragColor=vec4(hot*.42,s.g*.55,s.b,1.);
}`;
// Kuwahara 4 ćwiartki, promień rośnie z odległością od środka (odcisk ostrzejszy, brzeg bardziej malarski)
const KUWA = `precision highp float;varying vec2 v;uniform sampler2D m;uniform vec2 px;
void main(){vec3 best=vec3(0.);float bv=1e9;
 for(int s=0;s<4;s++){vec2 d=vec2(s==0||s==2?-1.:1.,s<2?-1.:1.);vec3 a=vec3(0.),b=vec3(0.);
  for(int y=0;y<=4;y++)for(int x=0;x<=4;x++){vec3 c=min(texture2D(m,v+d*vec2(x,y)*px).rgb,vec3(1.));a+=c;b+=c*c;}
  a/=25.;b=abs(b/25.-a*a);float q=b.r+b.g+b.b;if(q<bv){bv=q;best=a;}}
 vec3 o=min(texture2D(m,v).rgb,vec3(1.));gl_FragColor=vec4(mix(best,o,.18),1.);}`;

export function make(box) {
  const gl = new THREE.WebGLRenderer({ preserveDrawingBuffer: true }); gl.setSize(W, H); gl.autoClear = false;
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  const rt = () => new THREE.WebGLRenderTarget(W * SS, H * SS, { type: THREE.HalfFloatType });
  const a = rt(), b = rt(), cam = new THREE.Camera(), quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)), sc = new THREE.Scene();
  quad.frustumCulled = false; sc.add(quad);
  const U = { t: { value: 0 }, box: { value: new THREE.Vector2(...box) }, j: { value: 0.5 }, m: { value: null }, px: { value: new THREE.Vector2(1 / W, 1 / H) } };
  const mat = (f) => new THREE.ShaderMaterial({ vertexShader: vs, fragmentShader: f, uniforms: U, depthTest: false });
  const M = [VOL, RAYS, KUWA].map(mat);
  const pass = (k, tex, to) => { quad.material = M[k]; U.m.value = tex; gl.setRenderTarget(to); gl.render(sc, cam); };
  return { frames: FRAMES, render(i) { U.t.value = time(i) + 0.012;
    pass(0, null, a); pass(1, a.texture, b); pass(2, b.texture, null); return gl.domElement.toDataURL('image/png'); } };
}
