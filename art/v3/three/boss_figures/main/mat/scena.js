// Przejściówka SDF → bufory dla farby ../../_mat/mat_look.py: a = normalna, materiał; b = położenie spoczynkowe x, y [j.], głębia (bliżej = więcej), część.
import * as THREE from 'three';
import { uniforms, pose, TAPES, VIEW } from '/boss/figure.js';
import { GLSL } from '/boss/mat/bryla.js';
const LIB = (await (await fetch('/kit/stage.js')).text()).match(/const LIB = `([\s\S]*?)`;/)[1].replace(/layout\(location=2\).*$/m, '');
const MAIN = `
uniform float uCone; uniform sampler2D uStart;   // przebieg wstępny 1/8: skąd zacząć marsz (tło od razu puste)
vec3 nrm(vec3 p){vec2 e=vec2(.02,-.02);return normalize(e.xyy*map(p+e.xyy).x+e.yyx*map(p+e.yyx).x+e.yxy*map(p+e.yxy).x+e.xxx*map(p+e.xxx).x);}
void main(){
 float cp=cos(uPitch),sp=sin(uPitch); vec2 s=mix(uView.xy,uView.zw,uv0);
 vec3 fw=vec3(0.,-sp,-cp),up=vec3(0.,cp,-sp); vec3 ro=vec3(s.x,0.,0.)+up*s.y-fw*12.; float t=0.; vec2 h; bool hit=false;
 if(uCone<=0.)t=texture(uStart,uv0).x;
 for(int i=0;i<130;i++){h=map(ro+fw*t); if(h.x<(uCone>0.?uCone:.005)){hit=true;break;} t+=h.x*.8-uCone*.3; if(t>20.){if(uCone<=0.)t=99.;break;}}
 o0=vec4(0);o1=vec4(0.,0.,-12.,0.); if(uCone>0.){o0=vec4(hit?max(t-.3,0.):99.,0.,0.,1.);return;}
 if(uPool>0.){float tp=(ro.z-2.6)/cp; vec3 c=ro+fw*tp; vec2 b=vec2(c.x-uPiv.x*.1-.7,(s.y-.48)*9.5)/uPool; b.x*=1.+.10*sin(s.y*9.); float e=length(vec2(max(abs(b.x)-.72,0.)/.28,b.y+.16*sin(b.x*5.+1.)));
  if(e<1.&&s.y>.135&&tp<t){o0=vec4(normalize(vec3(-.2,.2+.7*b.y,.8)),12.); o1=vec4(c.xy,12.-tp,4812.); return;}}   // kałuża: płaska, wprost na obrazie
 if(!hit)return;
 vec3 p=ro+fw*t,b=body(whole(p)); o0=vec4(nrm(p),mod(h.y,20.)); o1=vec4(b.xy,12.-t,h.y);
}`;
const R = new THREE.WebGLRenderer(); R.setPixelRatio(1);
const U = { uCone: { value: 0 }, uStart: { value: null }, uView: { value: new THREE.Vector4() }, uPitch: { value: VIEW.pitch }, uLightA: { value: new THREE.Vector3() }, uLightB: { value: new THREE.Vector3() }, uReach: { value: new THREE.Vector2(1, 1) }, ...uniforms(THREE) };
const mat = new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, uniforms: U, vertexShader: 'in vec3 position; out vec2 uv0; void main(){uv0=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: LIB + GLSL + MAIN });
const scene = new THREE.Scene(), cam = new THREE.Camera(), quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat); quad.frustumCulled = false; scene.add(quad);
const PASY = 8;                                                             // kadr liczony pasami od dołu: mało pamięci naraz
window.go = async (name, i, [W, H, AX, AY], K) => {
  const t0 = performance.now(), tp = TAPES.find((x) => x.name === name), w = W * K, h = H * K / PASY, S = 32;
  const rt = (x, y) => new THREE.WebGLRenderTarget(x, y, { count: 2, type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false });
  const T = rt(w, h), P = rt(w / 8, Math.ceil(h / 8)), b = new Float32Array(w * h * 4); pose(U, name, i / tp.frames, i);
  const draw = (to) => { R.setRenderTarget(to); R.clear(); R.render(scene, cam); };
  for (let s = 0; s < PASY; s++) {
    const y = (AY - H) / S + (s * H) / PASY / S; U.uView.value.set(-AX / S, y, (W - AX) / S, y + H / PASY / S);
    U.uCone.value = 9 / K / S; U.uStart.value = null; draw(P); U.uCone.value = 0; U.uStart.value = P.textures[0]; draw(T);
    for (let k = 0; k < 2; k++) { R.readRenderTargetPixels(T, 0, 0, w, h, b, undefined, k); await fetch(`/save/${name}_${i}_${k}?${s}`, { method: 'POST', body: b }); }
  }
  T.dispose(); P.dispose(); return Math.round(performance.now() - t0);
};
window.ready = true;
