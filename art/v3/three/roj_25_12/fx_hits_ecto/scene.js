// Efekty pułapek duchowych: mist (mgła), drip (kałuża), separate (duszek). 1 jednostka = 1 komórka = 2 px gry.
// Początek układu: środek dołu klatki. Wyjście: R = ton 0..1, G = część ×20 (1 maź, 2 oko/usta, 3 krople); barwy nadaje pack.py.
import * as THREE from '/three/build/three.module.js';
const kind = new URLSearchParams(location.search).get('kind'), TAU = Math.PI * 2;
const [W, H] = kind === 'mist' ? [120, 60] : [80, 80], K = 4;
const cv = document.createElement('canvas');
const gl = new THREE.WebGLRenderer({ canvas: cv, antialias: false, alpha: true, preserveDrawingBuffer: true });
gl.setSize(W * K, H * K, false); gl.setClearColor(0, 0); gl.outputColorSpace = THREE.LinearSRGBColorSpace;
const scene = new THREE.Scene(), cam = new THREE.OrthographicCamera(-W / 2, W / 2, H, 0, -100, 100);
let pose;

if (kind === 'mist') {
  // Kłęby krążą po spłaszczonych elipsach na posadzce; w pętli każdy przechodzi o jedną grupę dalej, więc szwu nie ma.
  const FS = `varying vec2 q; uniform float a,seed,lit;
    float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
      return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y); }
    void main(){ vec2 p=q+vec2(seed*7.,seed*3.);
      float m=n(p*2.2)*.6+n(p*4.7)*.4, r=length(q)+(m-.5)*.95;
      float d=smoothstep(1.,.25,r); if(d<=0.) discard;
      float z=sqrt(max(0.,1.-r*r));
      float t=.26+.62*dot(normalize(vec3(q,z*.6+.15)),normalize(vec3(-.5,.8,.3)))+(m-.5)*.4+lit;
      gl_FragColor=vec4(clamp(t,0.,1.),20./255.,0.,d*a); }`;
  const puffs = [], ring = (cnt, grp, rx, ry, cy, r, a, z) => { for (let i = 0; i < cnt; i++) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(2.8, 2.8), new THREE.ShaderMaterial({ transparent: true, depthTest: false,
      blending: THREE.CustomBlending, blendSrc: THREE.SrcAlphaFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
      blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor,
      uniforms: { a: { value: 0 }, seed: { value: i % grp + 1 + z * 5 }, lit: { value: 0 } },
      vertexShader: 'varying vec2 q; void main(){ q=position.xy; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: FS }));
    m.frustumCulled = false; scene.add(m); puffs.push({ m, i, cnt, grp, rx, ry, cy, r, a });
  } };
  ring(12, 3, 41, 8, 18, 11.5, .5, 0); ring(8, 2, 25, 6, 24, 12.5, .46, 1); ring(4, 1, 11, 3, 32, 12, .4, 2);
  pose = (f) => puffs.forEach((p) => {
    const an = TAU * (p.i + p.grp * f / 8) / p.cnt, s = Math.sin(an), c = Math.cos(an);
    const r = p.r * (1 + .16 * Math.sin(an * 2 + 1) - .10 * s);          // z przodu elipsy (s<0) kłęby większe
    p.m.position.set(c * p.rx, p.cy + s * p.ry + 2.6 * Math.sin(an * 3), 0);
    p.m.scale.set(r * 1.2, r * .95, 1);
    p.m.material.uniforms.a.value = p.a * (.82 + .18 * Math.sin(an + 2.2));
    p.m.material.uniforms.lit.value = -.10 * s; p.m.renderOrder = -(p.cy + s * p.ry);
  });
} else {
  // Marsz promieni po miękko zlanych kulach (SDF) – maź i nitki.
  const MAX = 26, B = Array.from({ length: MAX }, () => new THREE.Vector4()), C = Array.from({ length: MAX }, () => new THREE.Vector4());
  const u = { kind: { value: kind === 'drip' ? 0 : 1 }, A: { value: B }, E: { value: C }, cnt: { value: 0 }, sm: { value: 3 },
    pud: { value: Array.from({ length: 6 }, () => new THREE.Vector3()) }, wave: { value: new THREE.Vector2() },
    eye: { value: Array.from({ length: 3 }, () => new THREE.Vector4()) }, rot: { value: 0 } };
  const mat = new THREE.ShaderMaterial({ uniforms: u,
    vertexShader: 'varying vec2 q; void main(){ q=position.xy; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `varying vec2 q; uniform int kind,cnt; uniform vec4 A[${MAX}],E[${MAX}]; uniform vec3 pud[6]; uniform vec4 eye[3];
    uniform float sm,rot; uniform vec2 wave;
    float sn(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
    // stożkowa kapsuła A(xyz,r) -> E(xyz,r)
    float cap(vec3 p,vec4 a,vec4 b){ vec3 d=b.xyz-a.xyz; float t=clamp(dot(p-a.xyz,d)/max(dot(d,d),1e-4),0.,1.); return length(p-a.xyz-d*t)-mix(a.w,b.w,t); }
    float map(vec3 p){ float d=1e3;
      if(kind==0 && pud[0].z>0.){ float s=1e3; for(int i=0;i<6;i++) if(pud[i].z>0.) s=sn(s,length(p.xz-pud[i].xy)-pud[i].z,7.);
        d=length(max(vec2(s+1.6,abs(p.y)-.4),0.))-1.6; }
      for(int i=0;i<${MAX};i++){ if(i>=cnt) break; d=sn(d,cap(p,A[i],E[i]),sm); }
      return d; }
    void main(){ float el=kind==0?.62:0.; vec3 dir=vec3(0.,-sin(el),-cos(el)), up=vec3(0.,cos(el),-sin(el));
      vec2 s=q-vec2(0.,kind==0?22.:0.); vec3 o=vec3(s.x,0.,0.)+up*s.y-dir*70.; float t=0.,d; bool hit=false;
      for(int i=0;i<140;i++){ d=map(o+dir*t); if(d<.04){hit=true;break;} t+=d*.8; if(t>150.) break; }
      if(!hit) discard;
      vec3 p=o+dir*t; vec2 e=vec2(.15,0.);
      vec3 n=normalize(vec3(map(p+e.xyy)-map(p-e.xyy),map(p+e.yxy)-map(p-e.yxy),map(p+e.yyx)-map(p-e.yyx)));
      if(kind==0 && n.y>.93){ float r=length(p.xz); n=normalize(n+vec3(p.x,0.,p.z)/max(r,1.)*.45*sin(r*.62-wave.x)*wave.y*smoothstep(26.,12.,r)); }
      vec3 L=normalize(vec3(-.55,.75,.45)), v=-dir; float df=max(0.,dot(n,L)), sp=pow(max(0.,dot(n,normalize(L+v))),26.);
      float fr=1.-max(0.,dot(n,v)), tone=.10+.62*df+.55*sp;
      if(kind==0) tone=.02+.58*df*df+.75*sp+.10*fr;
      float part=1.;
      for(int i=0;i<3;i++) if(eye[i].z>0.){ vec2 w=(q-eye[i].xy); float c=cos(rot),z=sin(rot); w=vec2(c*w.x+z*w.y,-z*w.x+c*w.y); if(length(w/eye[i].zw)<1.) part=2.; }
      gl_FragColor=vec4(clamp(tone,0.,1.),part*20./255.,0.,1.); }` });
  const pl = new THREE.Mesh(new THREE.PlaneGeometry(W, H).translate(0, H / 2, 0), mat); scene.add(pl);
  let n; const reset = () => { n = 0; u.pud.value.forEach((p) => p.set(0, 0, 0)); u.eye.value.forEach((p) => p.set(0, 0, 0, 0)); };
  const cap = (a, ra, b, rb) => { B[n].set(...a, ra); C[n].set(...b, rb); n++; };
  const ball = (x, y, z, r) => cap([x, y, z], r, [x, y, z], r);

  if (kind === 'drip') {
    // 0–5 pojawienie, 6–11 pętla
    const LOB = [[0, 0, 17], [-15, 3, 10], [14, -4, 11], [4, 10, 11], [-7, -9, 10], [20, 7, 6]];
    const GROW = [0, 0, .42, .72, .95, 1.06];
    const BUB = [[-10, 4, 6.8, 0], [10, -2, 7.8, .5], [1, 12, 4.6, .3], [-19, -2, 3.8, .75], [19, 7, 3.8, .1]];
    pose = (f) => { reset(); const loop = f >= 6, t = (f - 6) / 6, g = loop ? 1 : GROW[f];
      u.sm.value = 1.5;
      if (g) LOB.forEach(([x, z, r], i) => { const w = loop ? .7 * Math.sin(TAU * (t + i / 6)) : 0; u.pud.value[i].set(x * g, z * g, r * (.35 + .65 * g) + w); });
      u.wave.value.set(loop ? TAU * t : f * 2, loop ? .55 : f > 2 ? 1 : 0);
      if (f === 0) { cap([0, 43, 0], 4.6, [0, 53, 0], .7); ball(1, 60, 0, 1.3); }
      if (f === 1) { cap([0, 11, 0], 5, [0, 25, 0], .7); cap([1, 34, 0], 2.4, [1, 41, 0], .5); }
      if (f === 2) for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + .3, q = 11 + i % 3; cap([Math.cos(a) * 8, 1, Math.sin(a) * 8], 2, [Math.cos(a) * q, 7 + (i * 5) % 6, Math.sin(a) * q], 1.1); }
      if (f === 2) cap([1, 14, 0], 2.2, [1, 21, 0], .5);
      if (f === 3) { for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + .3, q = 20 + (i % 3) * 2; ball(Math.cos(a) * q, 9 + (i * 5) % 7, Math.sin(a) * q, 1.7 - (i % 2) * .4); } cap([0, 0, 0], 5, [0, 12, 0], 1.8); }
      if (f === 4) { for (let i = 0; i < 9; i += 2) { const a = i / 9 * TAU + .3; ball(Math.cos(a) * 29, 3, Math.sin(a) * 27, 1.3); } cap([0, 0, 0], 6, [0, 3, 0], 4); }
      if (f === 5) { ball(-10, 1.5, 4, 2.4); ball(10, 2, -2, 5); }
      if (loop) BUB.forEach(([x, z, R, ph]) => { const k = (t + ph + 1e-4) % 1;
        if (k < .7) ball(x, R * .3, z, R * (.35 + .65 * Math.sqrt(k / .7)));
        else if (k < .87) for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + ph * 5; ball(x + Math.cos(a) * R, R * 1.5 + i, z + Math.sin(a) * R, R * .19); } });
      u.cnt.value = n; };
  } else {
    // Duszek: głowa, skręcony ogon, ręce ciągnięte do ciała; nitki trzymają go przy piersi stwora do klatki 3, zerwanie w klatce 4.
    //       głowa x,y   r   obrót  długość ogona   nitki(grubość)  ręce
    const KEY = [[-3, 33, 6.4, .15, 7, 2.6, 0], [-11, 36, 7.4, .45, 12, 2.2, .5], [-18, 41, 7.8, .65, 17, 1.6, 1], [-22, 45, 7.8, .75, 22, .95, 1],
      [-24, 51, 7.6, .55, 20, 0, .6], [-22, 58, 6.6, .2, 18, 0, .3], [-17, 64.5, 5.3, -.15, 14, 0, .1], [-12, 69.5, 3.6, -.3, 9, 0, 0]];
    const PIN = [[3, 36], [5, 28], [0, 22]];                  // zaczepy na ciele
    pose = (f) => { reset(); const [x, y, r, an, len, str, arm] = KEY[f]; u.sm.value = 3.6;
      const c = Math.cos(an), s = Math.sin(an), P = (a, b, z = 0) => [x + a * c + b * -s * -1, y + a * -s * -1 * -1 + b * c, z];
      // oś ogona: w dół i ku ciału (obrót an), z falą
      const tail = (k) => { const w = Math.sin(k * 4.2 + f * 1.1) * 2.6 * k; return [x + s * len * k + c * w, y - c * len * k + s * w, 0]; };
      cap([x, y, 0], r, [x + s * 2, y - 2 * c, 0], r * .92);
      for (let i = 0; i < 6; i++) { const a = i / 6, b = (i + 1) / 6; cap(tail(a), r * .92 * (1 - a) ** .8 + .5, tail(b), r * .92 * (1 - b) ** .8 + .5); }
      for (const d of [-1, 1]) {                              // ręce wyciągnięte ku ciału / rozłożone w locie
        const a = [x + d * c * r * .8 + s * r * .5, y + d * s * r * .8 - c * r * .5, 2];
        const go = arm > .4 ? [s * 7 + d * c * 2.5 + 2, -c * 5 + d * 3, 3] : [d * 5, 3 - f * .2, 1];
        cap(a, r * .24, [a[0] + go[0], a[1] + go[1], a[2] + go[2]], r * .17);
      }
      const e = tail(.55);
      if (str) PIN.forEach(([a, b], i) => { const m = [(a + e[0]) / 2, (b + e[1]) / 2 - 2.2 * (1 - f / 4), 0];
        ball(a, b, 0, 1.4 + str * .5); cap([a, b, 0], str * 1.2, m, str * .55); cap(m, str * .55, e, str); });
      if (f === 4) { PIN.forEach(([a, b], i) => cap([a, b, 0], 1.7, [a - 7 + i, b + 5 - i * 2, 0], .5)); [[-9, 41], [-6, 34], [-12, 35], [-13, 44]].forEach(([a, b], i) => ball(a, b, 0, 1.3 - i * .12)); }
      if (f === 5) [[1, 29], [-6, 30], [-11, 37], [4, 22]].forEach(([a, b], i) => ball(a, b, 0, 1.25 - i * .12));
      if (f === 6) [[2, 20], [-7, 21], [-11, 31]].forEach(([a, b]) => ball(a, b, 0, 1));
      const k = r / 7.4, E = (i, a, b, w, h) => u.eye.value[i].set(x + c * a * k + s * -b * k, y + s * a * k + c * b * k, w * k, h * k);
      if (f < 7) { E(0, -1.4, 1, 1.35, 2); E(1, 3.4, 1, 1.35, 2); E(2, 1.4, -3.6, 1.35, f > 0 && f < 5 ? 2 : 1.2); }
      u.rot.value = an; u.cnt.value = n; };
  }
}
window.api = { render(f) { pose(f); scene.updateMatrixWorld(true); gl.render(scene, cam); return { [kind]: cv.toDataURL('image/png') }; } };
window.ready = true;
