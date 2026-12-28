// Scena three.js dla postaci bossa: bryła = pole odległości (GLSL `map` z figure.js), jeden prostokąt na cały kadr, 3 bufory
// (normalna+krycie | AO, światło główne, materiał, głębia | światło A, światło B, żar A, żar B). Kolor nadaje dopiero paint.py.
import * as THREE from 'three';
import { GLSL, uniforms, pose, TAPES, VIEW } from '/boss/figure.js';
const LIB = `
precision highp float; precision highp int;
in vec2 uv0; layout(location=0) out vec4 o0; layout(location=1) out vec4 o1; layout(location=2) out vec4 o2;
uniform vec4 uView; uniform float uPitch; uniform vec3 uLightA, uLightB; uniform vec2 uReach;
float h21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float smax(float a,float b,float k){return -smin(-a,-b,k);}
float ell(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/max(k1,1e-4);}
float cap(vec3 p,vec3 a,vec3 b,float ra,float rb){vec3 q=p-a,d=b-a;float h=clamp(dot(q,d)/dot(d,d),0.,1.);return length(q-d*h)-mix(ra,rb,h);}
float along(vec3 p,vec3 a,vec3 b){vec3 d=b-a;return clamp(dot(p-a,d)/dot(d,d),0.,1.);}
float cyl(vec3 p,float r,float h){vec2 d=abs(vec2(length(p.xz),p.y))-vec2(r,h);return min(max(d.x,d.y),0.)+length(max(d,0.));}
float cone(vec3 p,float r0,float r1,float h){float t=clamp(p.y/h,0.,1.);vec2 d=vec2(length(p.xz)-mix(r0,r1,t),abs(p.y-h*.5)-h*.5);return (min(max(d.x,d.y),0.)+length(max(d,0.)))*.8;}
float torY(vec3 p,float R,float r){return length(vec2(length(p.xz)-R,p.y))-r;}
float torZ(vec3 p,float R,float r){return length(vec2(length(p.xy)-R,p.z))-r;}
vec2 U(vec2 a,vec2 b){return a.x<b.x?a:b;}
`;
const MAIN = `
vec3 nrm(vec3 p){vec2 e=vec2(.012,-.012);return normalize(e.xyy*map(p+e.xyy).x+e.yyx*map(p+e.yyx).x+e.yxy*map(p+e.yxy).x+e.xxx*map(p+e.xxx).x);}
void main(){
 float cp=cos(uPitch),sp=sin(uPitch); vec2 s=mix(uView.xy,uView.zw,uv0);
 vec3 fw=vec3(0.,-sp,-cp),up=vec3(0.,cp,-sp); vec3 ro=vec3(s.x,0.,0.)+up*s.y-fw*12.; float t=0.; vec2 h; bool hit=false;
 for(int i=0;i<110;i++){h=map(ro+fw*t); if(h.x<.006){hit=true;break;} t+=h.x*.8; if(t>24.)break;}
 o0=vec4(0);o1=vec4(0.,0.,0.,30.);o2=vec4(0); if(!hit)return;
 vec3 p=ro+fw*t,n=nrm(p);
 float ao=0.; for(int i=1;i<=5;i++){float d=.12*float(i*i)*.35; ao+=clamp(map(p+n*d).x/d,0.,1.)/5.;}
 vec3 L=normalize(vec3(-.55,.85,.55)); float sh=1.,q=.12; for(int i=0;i<14;i++){float d=map(p+n*.03+L*q).x; sh=min(sh,clamp(6.*d/q+.15,0.,1.)); q+=clamp(d,.08,.6); if(q>7.)break;}
 vec3 a=uLightA-p,b=uLightB-p; float la=(.35+.65*dot(n,normalize(a)))/(1.+dot(a,a)/(uReach.x*uReach.x)),lb=(.35+.65*dot(n,normalize(b)))/(1.+dot(b,b)/(uReach.y*uReach.y));
 o0=vec4(n,1.); o1=vec4(ao,max(dot(n,L),0.)*sh,h.y,t); vec2 e=emit(p,h.y); o2=vec4(max(la,0.)*(.3+.7*ao),max(lb,0.)*(.3+.7*ao),e);
}`;
const S = VIEW.px; const R = new THREE.WebGLRenderer(); R.setPixelRatio(1);
const U = { uView: { value: new THREE.Vector4() }, uPitch: { value: VIEW.pitch }, uLightA: { value: new THREE.Vector3() }, uLightB: { value: new THREE.Vector3() }, uReach: { value: new THREE.Vector2(...VIEW.reach) }, ...uniforms(THREE) };
const mat = new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, uniforms: U, vertexShader: 'in vec3 position; out vec2 uv0; void main(){uv0=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: LIB + GLSL + MAIN });
const scene = new THREE.Scene(), cam = new THREE.Camera(), quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat); quad.frustumCulled = false; scene.add(quad);
window.go = async (name, i) => {
  const t0 = performance.now(), tp = TAPES.find((x) => x.name === name), w = Math.round((tp.view[2] - tp.view[0]) * S), h = Math.round((tp.view[3] - tp.view[1]) * S);
  const T = new THREE.WebGLRenderTarget(w, h, { count: 3, type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false });
  U.uView.value.set(...tp.view); pose(U, name, i / tp.frames, i); R.setRenderTarget(T); R.clear(); R.render(scene, cam);
  for (let k = 0; k < 3; k++) { const b = new Float32Array(w * h * 4); R.readRenderTargetPixels(T, 0, 0, w, h, b, undefined, k); await fetch(`/save/${name}_${i}_${k}`, { method: 'POST', body: b.buffer }); }
  T.dispose(); return Math.round(performance.now() - t0);
};
window.meta = { px: S, pitch: VIEW.pitch, body: VIEW.body, tapes: TAPES }; window.ready = true;
