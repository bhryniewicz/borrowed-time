// Efekty umiejętności bossa 5: mapy kolby na każdej klatce taśm (miejsce na szkle + zasłony), szkło puste i pełne na
// wprost, ssawka, odcinek węża, mosiężna oprawa kolby. Bryła postaci i pozy z ../; maluje fx.py.
import * as THREE from 'three';
import { FRAG } from '../scene.glsl.js';
import { pose, COUNT } from '../pose.js';
export const VIEW = { idle: [11.4, 10.2, 0.4, -0.75], walk: [12, 10.2, 0.6, -0.75], attack: [13, 11.6, 0, -0.75], hit: [11.4, 10.2, 0.4, -0.75], die: [12, 10.4, 0, -0.7] };
const V3 = (a) => a.map((x) => new THREE.Vector3(...x)), z3 = (n) => V3(Array(n).fill([0, 0, 0]));
const VERT = 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }';
const r = new THREE.WebGLRenderer({ alpha: true, premultipliedAlpha: false, preserveDrawingBuffer: true, antialias: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; document.body.append(r.domElement);
const quad = (mat) => { const s = new THREE.Scene(), m = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat); m.frustumCulled = false; s.add(m); return s; };

// --- mapa kolby: R, G = punkt na szkle w układzie lustra płynu, krycie = widoczne szkło (ręka i rąbek zasłaniają)
const cut = FRAG.lastIndexOf('vec3 a=qo/FR');
const MAP = FRAG.slice(0, cut) + `
  vec3 a=qo/FR,b=qd/FR; float A=dot(b,b),B=dot(a,b),C=dot(a,a)-1.,D=B*B-A*C;
  float tg=D>0.?(-B-sqrt(D))/A:1e3;
  if(tg<t+.05&&tg<17.||(!hit&&tg<17.)){ vec2 f=rot(-uGlass.y)*(a+b*tg).xy; gl_FragColor=vec4(f*.5+.5,1.,1.); }
  else gl_FragColor=vec4(0.);
}`;
const U = { uView: null, uCam: null, uPaint: new THREE.Texture(), uRoot: null, uBend: 0, uYaw: 0, uSquash: 1, uSpread: 0, uHem: null, uHood: null,
  uL: z3(4), uR: z3(4), uFoot: z3(2), uKnee: z3(2), uCurl: [0, 0], uSleeve: null, uGlass: null, uTime: 0 };
const mapMat = new THREE.ShaderMaterial({ uniforms: Object.fromEntries(Object.entries(U).map(([k, x]) => [k, { value: x }])), fragmentShader: MAP, vertexShader: VERT });
const mapScene = quad(mapMat), flat = new THREE.Camera();
function map(s, i, px) {
  const p = pose(s, i), [w, h, cx, cy] = VIEW[s], set = (k, x) => { mapMat.uniforms[k].value = x; };
  r.setPixelRatio(1); r.setSize(Math.round(w * px), Math.round(h * px), false);
  set('uView', new THREE.Vector2(w, h)); set('uCam', new THREE.Vector2(cx, cy));
  for (const k of ['Root', 'Hood', 'Sleeve']) set('u' + k, new THREE.Vector3(...p[k.toLowerCase()]));
  for (const k of ['Bend', 'Yaw', 'Squash', 'Spread', 'Curl']) set('u' + k, p[k.toLowerCase()]);
  set('uHem', new THREE.Vector2(...p.hem)); set('uL', V3(p.L)); set('uR', V3(p.R)); set('uFoot', V3(p.foot)); set('uKnee', V3(p.knee));
  set('uGlass', new THREE.Vector4(p.glass[0], p.glass[1], 1, 0)); set('uTime', p.t);
  r.setClearColor(0, 0); r.clear(); r.render(mapScene, flat);
  return r.domElement.toDataURL('image/png');
}

// --- szkło na wprost: puste i pełne; te same barwy co w postaci, bez lustra (lustro kładzie shader gry)
const GLASS = `precision highp float; varying vec2 vUv; uniform float uFull;
float h31(vec3 p){ p = fract(p*vec3(.1031,.11369,.13787)); p += dot(p,p.yzx+19.19); return fract((p.x+p.y)*p.z); }
float ns(vec3 p){ vec3 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
             mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
vec2 vor(vec2 p){ vec2 i=floor(p), b=i; float m=9.; for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 c=i+vec2(x,y);
  vec2 o=c+vec2(h31(vec3(c,5.)),h31(vec3(c,9.))); float d=dot(p-o,(p-o)*vec2(1.6,.55)); if(d<m){m=d;b=c;} } return b; }
void main(){ vec2 e=(vUv*2.-1.)*1.04; float rr=length(e); if(rr>1.03){ gl_FragColor=vec4(0.); return; }
  float ed=1.-sqrt(max(1.-min(rr*rr,1.),0.));
  float n1=ns(vec3(e*3.,1.)), n2=ns(vec3(e*7.,4.)), n3=h31(vec3(vor(e*6.+n1*1.2),2.));
  vec3 g=mix(vec3(.085,.10,.11),vec3(.15,.18,.17),n1);
  g=mix(g,vec3(.17,.12,.17),smoothstep(-.45,-.95,e.y+.1*(n2-.5))*.8);
  if(uFull>.5){
    float up=e.y*.5+.5;
    g=mix(vec3(.16,.27,.19),vec3(.50,.78,.48),(.35+.6*n1)*exp(-e.x*e.x*1.1)*mix(1.,.6,up));
    g+=vec3(.12,.20,.12)*n2;
    float sd=-.62+.14*exp(-pow(e.x*3.2,2.))-.12*abs(e.x)+.07*(n2-.5);
    if(e.y<sd) g=mix(vec3(.66,.78,.52),vec3(.22,.14,.18),pow(clamp((sd-e.y)*2.6,0.,1.),.55));
  }
  g*=uFull>.5?.94+.12*n3:.86+.28*n3; if(uFull>.5) g=mix(vec3(dot(g,vec3(.3,.5,.2))),g,.8); g=mix(g,vec3(.06,.055,.08),clamp(pow(ed,2.6)*1.1,0.,1.));
  g+=vec3(.3,.34,.33)*smoothstep(.6,.8,ed)*smoothstep(1.,.85,ed)*(.35+.65*max(dot(normalize(vec2(e)+1e-4),normalize(vec2(-.6,.8))),0.))*(.5+.5*n2);
  g+=vec3(.62,.6,.6)*smoothstep(.2,.02,length((e-vec2(-.34,.58))*vec2(.75,1.5))+(n1-.5)*.22)*.7;
  gl_FragColor=vec4(clamp(g,0.,1.),1.); }`;
function glass(full) {
  r.setPixelRatio(1); r.setSize(768, 768, false); r.setClearColor(0, 0); r.clear();
  r.render(quad(new THREE.ShaderMaterial({ uniforms: { uFull: { value: full } }, fragmentShader: GLASS, vertexShader: VERT })), flat);
  return r.domElement.toDataURL('image/png');
}

// --- bryły z mosiądzu i gumy
const brass = new THREE.MeshStandardMaterial({ color: 0x9a7a72, roughness: 0.55, metalness: 0.25 });
const dark = new THREE.MeshStandardMaterial({ color: 0x4b3a44, roughness: 0.8 });
const rubber = new THREE.MeshStandardMaterial({ color: 0x6d3f62, roughness: 0.6 });
const flesh = new THREE.MeshStandardMaterial({ color: 0x8c4a58, roughness: 0.45 });
const put = (g, geo, m, x = 0, y = 0, z = 0, rx = 0, rz = 0) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.rotation.set(rx, 0, rz); g.add(o); return o; };
const lathe = (pts) => new THREE.LatheGeometry(pts.map((p) => new THREE.Vector2(...p)), 72);
const PARTS = {
  // ssawka pijawki: otwór w górę, wieniec haczyków, u dołu wąż
  cup(g) {
    put(g, lathe([[0.62, -4.9], [0.62, -2.6], [0.9, -2.5], [0.9, -2.1], [0.7, -2.0], [0.8, -1.2], [1.5, 0.2], [2.7, 1.3], [3.3, 1.9], [3.35, 2.3], [2.9, 2.35], [2.3, 1.5], [0.5, 0]]), brass, 0, 0, 0, 0.42);
    put(g, new THREE.TorusGeometry(2.75, 0.34, 20, 80), flesh, 0, 2.05, 0.85, Math.PI / 2 + 0.42);
    put(g, new THREE.CircleGeometry(2.7, 60), dark, 0, 2.0, 0.85, -Math.PI / 2 + 0.42);
    for (let i = 0; i < 9; i++) { const a = i / 9 * Math.PI * 2 + 0.17, c = Math.cos(a), s = Math.sin(a);
      put(g, new THREE.ConeGeometry(0.24, 1.35, 10), brass, c * 2.95, 2.35 - s * 1.1 + 0.35, 0.9 + s * 2.4, 0, c * 0.35); }
    for (let i = 0; i < 3; i++) put(g, new THREE.TorusGeometry(0.68, 0.15, 14, 48), rubber, 0, -3.1 - i * 0.62, 0, Math.PI / 2 + 0.42);
  },
  // odcinek węża: 4 żebra na kadr, powtarza się w poziomie
  hose(g) {
    put(g, new THREE.CylinderGeometry(1.15, 1.15, 14, 48), rubber, 0, 0, 0, 0, Math.PI / 2);
    for (let i = -3; i <= 3; i++) put(g, new THREE.TorusGeometry(1.2, 0.3, 18, 48), i % 2 ? rubber : flesh, i * 2.56, 0, 0).rotation.set(0, Math.PI / 2, 0);
  },
  // oprawa kolby (kula w środku kadru, promień 3): szyjka z kołnierzem u góry, uchwyt i trzy łapy
  mount(g) {
    put(g, lathe([[0.95, 2.75], [1.25, 2.8], [1.25, 3.15], [0.85, 3.25], [0.8, 4.2], [1.05, 4.3], [1.05, 4.65], [0.7, 4.7]]), brass);
    put(g, new THREE.TorusGeometry(3.12, 0.2, 18, 96), dark, 0, 0, 0);
    for (const a of [-2.3, -1.57, -0.84]) { const c = Math.cos(a), s = Math.sin(a);
      put(g, new THREE.ConeGeometry(0.42, 1.7, 14), brass, c * 3.25, s * 3.25, 0.4, 0, a + Math.PI / 2);
      put(g, new THREE.SphereGeometry(0.4, 20, 14), brass, c * 3.75, s * 3.75, 0.3); }
    for (const x of [-1, 1]) put(g, new THREE.SphereGeometry(0.34, 20, 14), brass, x * 3.2, 0, 0.4);
  },
};
function part(id) {
  const g = new THREE.Group(), s = new THREE.Scene(), cam = new THREE.OrthographicCamera(-5.12, 5.12, 5.12, -5.12, 0.1, 60); cam.position.z = 25;
  s.add(g, new THREE.AmbientLight(0x9080a8, 0.9));
  for (const [c, p, x, y, z] of [[0xffe6ea, 2.6, -5, 8, 6], [0xa04058, 1.4, 8, -2, 3], [0x64a070, 1.0, -3, -7, 4]]) {
    const l = new THREE.DirectionalLight(c, p); l.position.set(x, y, z); s.add(l); }
  PARTS[id](g); r.setPixelRatio(1); r.setSize(768, 768, false); r.setClearColor(0, 0); r.clear(); r.outputColorSpace = THREE.SRGBColorSpace; r.render(s, cam);
  r.outputColorSpace = THREE.LinearSRGBColorSpace;
  return r.domElement.toDataURL('image/png');
}
window.api = { COUNT, VIEW, parts: Object.keys(PARTS), map, glass, part };
