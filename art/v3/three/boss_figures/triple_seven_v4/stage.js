// Scena three.js automatu: siatki z figure.js, rzut na wprost, 3 bufory: (normalna, materiał) | (spoczynkowe x, y, z bieżące, część) | (s, q, u, światło).
// Strzępienie = wycinanie w układzie płata (u, v, s, q). Kolor nadaje paint.py.
import * as THREE from 'three'; import { build, TAPES, rest as restOf } from '/boss/figure.js'; import { pose } from '/boss/ruch.js';
const S = +(new URLSearchParams(location.search).get('px') || 128), VIEW = [-9, -10 / 32, 9, 390 / 32], W = 18 * S, H = Math.round((VIEW[3] - VIEW[1]) * S);
const vs = `precision highp float; in vec3 position, normal, rest, nrest; in vec4 a, b; out vec3 n, r, p; out vec4 A; flat out vec4 B; uniform vec4 V;
void main(){n=b.x<4.5?normalize(normal)*.5+normalize(nrest)*.5:normal;r=rest;p=position;A=a;B=b;gl_Position=vec4((position.x-V.x)/(V.z-V.x)*2.-1.,(position.y-V.y)/(V.w-V.y)*2.-1.,-position.z/12.,1.);}`;
const fs = `precision highp float; in vec3 n, r, p; in vec4 A; flat in vec4 B; layout(location=0) out vec4 o0; layout(location=1) out vec4 o1; layout(location=2) out vec4 o2; uniform float uTear, uThin, uPh, uRip, uDis, uDim, uFade;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void main(){ float T=B.w*uTear; if(uFade>0.&&.6*vn(r.xy*vec2(2.1,1.5)+9.+B.y)+.4*vn(r.xy*6.5+3.)<uFade*1.75-.75*(1.-r.y/10.7)) discard;                 // śmierć: koniec w popiół, od góry
 if(T>0.){ T*=1.+uThin*sin(A.x*6.5-uPh+B.z*1.7)*smoothstep(.1,.6,A.x); float u=A.x,v=A.y,s=A.z,q=A.w,sd=B.z*17.3; float g=smoothstep(.12,1.,u);
  float e=.55*vn(vec2(s*1.5+sd,sign(v)*7.+3.))+.45*vn(vec2(s*4.6+sd,sign(v)*9.+5.)); if(abs(v)>1.-e*(.10+.42*g)*T) discard;          // nierówny brzeg
  float qq=q+.22*(vn(vec2(s*1.1+sd,3.))-.5)*g; float k=.6*vn(vec2(qq*2.6+sd,1.5))+.4*vn(vec2(qq*7.5+sd,8.5)); if(u>1.02-k*.62*T) discard;    // języki na końcu
  float c=.68*vn(vec2(qq*1.9+sd,s*.45+sd))+.32*vn(vec2(qq*5.+sd,s*1.2)); if(c<.02+.44*smoothstep(.3,1.,u)*T-.08*(1.-T)) discard; }                       // szczeliny wzdłuż włókien
 if(B.w!=0.){ float k=uDis-r.y/11.; bool cl=B.x<4.5; vec2 fb=cl?vec2(A.w*2.6+B.z*7.,A.z*.55+3.):r.xy*vec2(1.7,1.1)+3., f2=cl?vec2(A.w*7.+B.z,A.z*1.3):r.xy*vec2(5.,2.4)+7.;
  if(k>0.&&.62*vn(fb)+.38*vn(f2)<k*1.3) discard;            // śmierć: od dołu ku górze
  if(uRip>0.&&.68*vn(fb+11.)+.32*vn(f2+5.)<uRip*(B.x>4.5?.30:.47)*(r.y>7.6?.55:1.)) discard; }                             // trafienie: rwie się wzdłuż włókien na strzępy
 vec3 N=normalize(n); if(N.z<0.)N=-N; o0=vec4(N,B.x); o1=vec4(r.xy,p.z,B.y); o2=vec4(A.z,A.w,A.x,B.z); }`;
const R = new THREE.WebGLRenderer(); R.setPixelRatio(1); const U = { V: { value: new THREE.Vector4(...VIEW) }, uTear: { value: 1 }, uThin: { value: 0 }, uPh: { value: 0 }, uRip: { value: 0 }, uDis: { value: 0 }, uDim: { value: 1 }, uFade: { value: 0 } };
const mat = new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, uniforms: U, vertexShader: vs, fragmentShader: fs, side: THREE.DoubleSide, blending: THREE.NoBlending }), cam = new THREE.Camera();
window.go = async (name, i) => { const t0 = performance.now(), sc = new THREE.Scene(), cur = build(name, i), rest = build(...restOf(name)); if (cur.L.length !== rest.L.length) throw new Error('części poza i spoczynek różne');
  U.uTear.value = cur.tear ?? 1; for (const [k, f] of [['uDis', 'dis'], ['uFade', 'fade']]) U[k].value = cur.q[f]; U.uTear.value = cur.q.tear;
  cur.L.forEach((m, k) => { if (m.pos.length !== rest.L[k].pos.length) throw new Error('siatka ' + k); const g = new THREE.BufferGeometry(), F = (x, n) => new THREE.BufferAttribute(x, n); g.setAttribute('position', F(m.pos, 3)); g.setAttribute('rest', F(rest.L[k].pos, 3)); g.setAttribute('a', F(m.live ? m.a : rest.L[k].a, 4)); g.setAttribute('b', F(m.b, 4)); if (m.idx) g.setIndex(m.idx); { const r = new THREE.BufferGeometry(); r.setAttribute('position', F(rest.L[k].pos, 3)); if (m.idx) r.setIndex(m.idx); r.computeVertexNormals(); g.setAttribute('nrest', r.getAttribute('normal')); } g.computeVertexNormals(); const q = new THREE.Mesh(g, mat); q.frustumCulled = false; sc.add(q); });
  // pasami od dołu (mało pamięci): każdy pas dopisuje się do tego samego pliku
  const N = 5, h = H / N, T = new THREE.WebGLRenderTarget(W, h, { count: 3, type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }), b = new Float32Array(W * h * 4); if (h % 1) throw new Error('pasy');
  for (let p = 0; p < N; p++) { const y = VIEW[1] + (VIEW[3] - VIEW[1]) * p / N; U.V.value.set(VIEW[0], y, VIEW[2], y + (VIEW[3] - VIEW[1]) / N); R.setRenderTarget(T); R.setClearColor(0, 0); R.clear(); R.render(sc, cam);
    for (let k = 0; k < 3; k++) { R.readRenderTargetPixels(T, 0, 0, W, h, b, undefined, k); await fetch(`/save/${name}_${i}_${k}?p=${p}`, { method: 'POST', body: b.buffer }); } } T.dispose(); sc.traverse((m) => m.geometry && m.geometry.dispose()); R.renderLists.dispose(); return Math.round(performance.now() - t0); };
console.warn=()=>{}; window.meta = { px: S, tapes: TAPES }; window.light = (n, i) => { const q = pose(n, i); return [q.glow, q.ember]; }; window.ready = true;
