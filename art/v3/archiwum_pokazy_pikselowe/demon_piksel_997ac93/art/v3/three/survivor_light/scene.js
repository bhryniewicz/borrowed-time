// Blask cieczy do pokazu złapanego demona (reel_drum_prize_survivor): snopy, fala i iskry – samo natężenie, bez barw
// (maluje pack.py). Kadr i kamera = drum_prize/kit.js (220×160 jednostek, środek = środek taśmy kapsuły), czas = czas taśmy.
// Kanały: R – łuna i snopy za kapsułą, G – fala i iskry za nią, B – iskry przed nią.
import * as THREE from 'three';
export const T = { hit: 0.9, out: 2.28, end: 2.48 }, FPS = 30, FROM = 27, FRAMES = 48, W = 704, H = 512, SS = 2;
const TAU = Math.PI * 2, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
const smooth = (u) => u * u * (3 - 2 * u);
function rng(s) { return () => { s = (s + 0x6d2b79f5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const ADD = { transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor };

const LIGHT = `precision highp float; varying vec2 p; uniform float b, on, gone;
  float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
  float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
  float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
  float n2(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
  float fbm(vec2 q) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * n2(q); q = q * 2.03 + 17.0; a *= 0.5; } return s; }
  void main() {
    float w = 0.0; vec2 q = p - vec2(0.0, -12.0); float r = length(q), a = atan(q.x, q.y);
    // snopy: szerokie płachty światła i cienkie ostre włókna, każde powoli dryfuje; dym rzeźbi je od środka
    float wide = pow(n1(a * 5.2 + b * 0.22 + 40.0), 2.0) * 1.25 + 0.10, mid = pow(n1(a * 13.0 - b * 0.35 + 90.0), 3.0) * 1.2;
    float thin = pow(n1(a * 41.0 + b * 0.5 + 7.0), 7.0) * 1.6;
    float reach = 26.0 + 92.0 * min(on, 1.1) * (0.72 + 0.28 * n1(a * 7.0 + b * 0.6 + 3.0));
    float fall = pow(clamp(1.0 - r / reach, 0.0, 1.0), 1.15);
    float up = smoothstep(-0.12, 0.62, cos(a)) * 0.90 + 0.10;
    float smoke = 0.45 + 1.1 * fbm(q * 0.045 + vec2(0.0, -b * 0.55));
    float v = (wide + mid * 0.9 + thin * 0.8) * fall * up * smoke * 0.95;
    v += 0.62 * exp(-r * r / 900.0) + 0.20 * exp(-r / 38.0) * smoke;
    v *= on;
    // fala po plusku
    float e = clamp(b / 0.5, 0.0, 1.0), rr = 14.0 + 92.0 * (1.0 - pow(1.0 - e, 2.6));
    w += exp(-pow((r - rr) / (0.7 + 2.4 * e), 2.0)) * 1.1 * pow(1.0 - e, 1.5) * step(0.0, b);
    v += ( exp(-pow(max(rr - r, 0.0) / 14.0, 2.0)) * smoothstep(rr + 1.5, rr - 1.5, r) * 0.3) * pow(1.0 - e, 1.5) * step(0.0, b);
    v += 0.8 * exp(-b * 14.0) * exp(-r / 34.0) * step(0.0, b);
    vec2 m = abs(p) / vec2(110.0, 80.0);
    float k = (1.0 - smoothstep(0.70, 0.99, m.x)) * (1.0 - smoothstep(0.80, 0.995, m.y)) * (1.0 - gone) * (1.0 - smoothstep(0.62, 1.0, length(m) * 0.86));
    gl_FragColor = vec4(v * k, w * k, 0.0, 1.0);
  }`;

const scene = new THREE.Scene(), U = { b: { value: 0 }, on: { value: 0 }, gone: { value: 0 } };
const quad = new THREE.Mesh(new THREE.PlaneGeometry(222, 162), new THREE.ShaderMaterial({ uniforms: U, fragmentShader: LIGHT,
  vertexShader: 'varying vec2 p; void main() { p = position.xy; gl_Position = projectionMatrix * viewMatrix * vec4(position, 1.0); }', ...ADD }));
scene.add(quad);

// --- iskry: wybuch ze smugami, potem gęsto wznoszące się drobiny; kilka dużych, nieostrych przy widzu
const r = rng(31), P = [];
for (let i = 0; i < 90; i++) { const a = (0.5 + (r() - 0.5) * 1.5) * Math.PI, s = 60 + r() * 150; P.push({ x: Math.cos(a) * 9, y: 3 + Math.sin(a) * 6, vx: Math.cos(a) * s, vy: Math.sin(a) * s * 0.8, up: 5 + r() * 10, t0: r() * 0.05, life: 0.45 + r() * 0.75, sz: 0.45 + r() ** 3 * 1.0, front: r() < 0.3, sway: r() * TAU, k: 1.5, drag: 3.4 }); }
for (let i = 0; i < 230; i++) { const near = r() < 0.6; P.push({ x: (r() + r() - 1) * (near ? 52 : 104), y: -50 + r() * 88, vx: 0, vy: 0, up: 15 + r() * 30, t0: -0.02 + r() * 1.25, life: 0.55 + r() * 0.85, sz: 0.35 + r() ** 4 * 1.1, front: r() < 0.34, sway: r() * TAU, k: 0.75 + r() * 0.8, drag: 3 }); }
for (let i = 0; i < 16; i++) P.push({ x: (r() - 0.5) * 170, y: -50 + r() * 80, vx: 0, vy: 0, up: 8 + r() * 12, t0: 0.05 + r() * 0.7, life: 0.9 + r() * 0.5, sz: 3.2 + r() * 3.4, front: true, sway: r() * TAU, k: 0.42, drag: 3, blur: 1 });
const TR = 12, cnt = P.length * TR, geo = new THREE.InstancedBufferGeometry();
geo.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); geo.setIndex([0, 1, 2, 0, 2, 3]);
const A = new THREE.InstancedBufferAttribute(new Float32Array(cnt * 4), 4), B = new THREE.InstancedBufferAttribute(new Float32Array(cnt * 3), 3);
geo.setAttribute('A', A); geo.setAttribute('B', B); geo.instanceCount = cnt;
const pts = new THREE.Mesh(geo, new THREE.ShaderMaterial({ ...ADD,
  vertexShader: 'attribute vec4 A; attribute vec3 B; varying vec2 q; varying float v; varying vec3 f; void main() { q = position.xy; v = A.w; f = B; gl_Position = projectionMatrix * viewMatrix * vec4(A.xy + position.xy * A.z * (B.y > 0.5 ? 1.0 : 5.0), 0.0, 1.0); }',
  fragmentShader: `precision highp float; varying vec2 q; varying float v; varying vec3 f;
    void main() { float d = length(q), g;
      if (f.y > 0.5) g = pow(1.0 - min(d, 1.0), 1.4);
      else { float e = d * 5.0; g = exp(-e * e * 1.6) * 1.6 + 0.16 * exp(-e * 1.1);
        if (f.z > 0.5) g += (exp(-abs(q.x) * 48.0) * exp(-abs(q.y) * 4.2) + exp(-abs(q.y) * 48.0) * exp(-abs(q.x) * 4.2)) * 0.75;
        g *= 1.0 - smoothstep(0.8, 1.0, d); }
      gl_FragColor = f.x > 0.5 ? vec4(0.0, 0.0, g * v, 1.0) : vec4(0.0, g * v, 0.0, 1.0); }` }));
pts.frustumCulled = false; scene.add(pts);
const at = (d, a) => { const dr = (1 - Math.exp(-a * d.drag)) / d.drag; return [d.x + d.vx * dr + Math.sin(a * 3.1 + d.sway) * 2.6 * Math.min(1, a * 2), d.y + d.vy * dr + d.up * a]; };

const cam = new THREE.PerspectiveCamera(2 * Math.atan(80 / 420) * 57.29578, 220 / 160, 100, 800);
cam.position.z = 420;
let R, RT;
export function frame(i) {
  if (!R) {
    R = new THREE.WebGLRenderer({ antialias: false }); R.autoClear = false;
    RT = new THREE.WebGLRenderTarget(W * SS, H * SS, { type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
  }
  const t = (i + FROM) / FPS, b = t - T.hit + 0.5 / FPS, gone = smooth(seg(t, T.out - 0.18, T.end - 0.05));
  U.b.value = b; U.gone.value = gone;
  const u = seg(b, 0, 0.2);
  U.on.value = (u < 1 ? 1 + 2.7 * (u - 1) ** 3 + 1.7 * (u - 1) ** 2 : 1) * (1 - 0.14 * smooth(seg(b, 0.35, 0.9))) * (0.97 + 0.03 * Math.sin(b * 9)) * (b > 0.3 ? 1 + 0.4 * Math.exp(-(b - 0.3) * 5) : 0.85);  // drugi błysk: pokrywa
  P.forEach((d, n) => { for (let j = 0; j < TR; j++) {
    const o = n * TR + j, lag = j * 0.0052, a = b - d.t0 - lag, e = a / d.life, dead = a < 0 || e >= 1 || (j && d.k !== 1.5);
    const p = dead ? [0, 0] : at(d, a), tw = d.blur ? 1 : 0.7 + 0.3 * Math.sin(a * 17 + d.sway);
    const edge = clamp((108 - Math.abs(p[0])) / 10) * clamp((78 - Math.abs(p[1])) / 8);
    A.setXYZW(o, p[0], p[1], dead ? 0 : d.sz * (1 - 0.06 * j), dead ? 0 : d.k * tw * Math.min(1, e * 9, (1 - e) * 2.6) * (1 - j / TR) ** 1.4 * (d.k === 1.5 ? 0.42 : 1) * edge * (1 - gone));
    B.setXYZ(o, d.front ? 1 : 0, d.blur ? 1 : 0, d.sz > 0.85 && !j ? 1 : 0);
  } });
  A.needsUpdate = B.needsUpdate = true;
  R.setRenderTarget(RT); R.setClearColor(0, 1); R.clear(); R.render(scene, cam);
  const f = new Float32Array(W * H * SS * SS * 4); R.readRenderTargetPixels(RT, 0, 0, W * SS, H * SS, f);
  const out = new Uint8Array(W * H * 3);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let c = 0; c < 3; c++) {
    let s = 0;
    for (let j = 0; j < SS; j++) for (let k = 0; k < SS; k++) s += f[(((H - 1 - y) * SS + j) * W * SS + x * SS + k) * 4 + c];
    out[(y * W + x) * 3 + c] = Math.round(Math.sqrt(Math.min(s / SS / SS / 4, 1)) * 255);
  }
  let str = ''; for (let k = 0; k < out.length; k += 32768) str += String.fromCharCode(...out.subarray(k, k + 32768));
  return btoa(str);
}
