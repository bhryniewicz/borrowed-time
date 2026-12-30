// Aparat: bryły three.js → siatka 440×320 komórek z numerami barw (bez gradientów i połysku).
// Jednostka świata = 2 komórki przy z = 0 (kadr 220×160 jednostek; 29.12.2026 siatka dwa razy drobniejsza, jak ikony bębna). Shader zapisuje numer barwy z rampy, numer części i głębię; po renderze ×4
// każda komórka dostaje barwę większościową, a na granicy części (bliższa zasłania dalszą) – obrys `void`.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

export { THREE };
export const W = 440, H = 320, SS = 3, FPS = 30;
export const TOK = ['void', 'void-deep', 'wall-seam', 'panel', 'ash-light', 'flesh-dark', 'flesh', 'bone-shade', 'bone',
  'alarm', 'blood', 'scab', 'scab-dark', 'grace', 'grace-dark', 'iron-shadow',
  'scab-deep', 'gold-dark', 'gold-dark+gold', 'gold', 'gold+bone', 'grace-dark+grace', 'panel+grace-dark', 'grace+bone', 'void-2', 'steel-dark', 'steel'];  // te same nazwy w pack.py
const KEY = { V: 0, X: 1, W: 2, A: 3, a: 4, f: 5, F: 6, b: 7, B: 8, R: 9, r: 10, D: 11, S: 12, G: 13, g: 14, I: 15 };
// rampy jak w art/v3/gen_drum_symbols.py (ciemny → jasny)
export const BONE = 'fFbBB', CLOTH = 'fFFbbB', STEEL = 'WAaafFb', STEELB = 'WAaafFbB', DARK = 'XWAAa', RED = 'SDrrR',
  LEATHER = 'SSDDfF', PAPER = 'FbBBB', SOUL = 'gGGbB', BLACK = 'XXV';
export const FX = 200;  // część ≥ FX: bez obrysu (światło, iskry)

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const lerp = (a, b, k) => a + (b - a) * k;
export const seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u);
export const outC = (u) => 1 - (1 - u) ** 3;
export const inC = (u) => u * u * u;
export const backOut = (u, s = 1.7) => 1 + (s + 1) * (u - 1) ** 3 + s * (u - 1) ** 2;
export const wob = (t, f, d) => (t < 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

let parts = 1;
export const newPart = () => parts++;

// rampa + część; opcje: map (tekstura numerów barw, 254 = weź rampę), dither 0…1, flat (bez światła), clip
export function mat(ramp, part = newPart(), o = {}) {
  const r = [...ramp].map((k) => KEY[k]);
  return new THREE.ShaderMaterial({
    side: o.clip || o.two ? THREE.DoubleSide : THREE.FrontSide,
    blending: THREE.NoBlending,
    uniforms: {
      ramp: { value: [...r, ...Array(8 - r.length).fill(0)] }, n: { value: r.length }, part: { value: part },
      map: { value: o.map || null }, hasMap: { value: !!o.map }, dither: { value: o.dither ?? 1 }, flat_: { value: !!o.flat },
      clip: { value: o.clip || new THREE.Vector4() }, hasClip: { value: !!o.clip }, inner: { value: KEY[o.inner || 'S'] },
      gain: { value: 0 }, over: { value: -1 }, gridk: { value: SS },
    },
    vertexShader: `varying vec3 vN, vP; varying vec2 vUv;
      void main() { vN = normalMatrix * normal; vP = position; vUv = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
    fragmentShader: `precision highp float; varying vec3 vN, vP; varying vec2 vUv;
      uniform float ramp[8]; uniform int n; uniform float part, dither, gain, inner, over, gridk;
      uniform sampler2D map; uniform bool hasMap, hasClip, flat_; uniform vec4 clip;
      void main() {
        if (hasClip && dot(vP, clip.xyz) > clip.w) discard;
        vec2 cell = floor(gl_FragCoord.xy / gridk);
        if (dither < 1.0) {
          float b = mod(cell.x + cell.y, 2.0) * 0.5 + mod(cell.y, 2.0) * 0.25 + 0.12;
          if (b > dither) discard;
        }
        vec3 N = normalize(vN); if (!gl_FrontFacing) N = -N;
        float lit = dot(N, normalize(vec3(-0.6, 0.8, 0.55)) * 1.14) + gain;
        int i = int(clamp(floor((lit + 0.35) / 1.35 * float(n - 1) + 0.5), 0.0, float(n - 1)));
        if (flat_) i = n - 1;
        float c = ramp[0];
        for (int k = 1; k < 8; k++) if (k == i) c = ramp[k];
        if (hasMap) { float m = floor(texture2D(map, vUv).r * 255.0 + 0.5); if (m == 255.0) discard; if (m < 254.0) c = m; }
        if (hasClip && !gl_FrontFacing) c = inner;
        if (over >= 0.0) c = over;
        float d = gl_FragCoord.z * 65535.0;
        gl_FragColor = vec4(c, part, floor(d / 256.0), mod(floor(d), 256.0)) / 255.0;
      }`,
  });
}
// Materiał ikon malowanych (art/v3/gen_icons_painted.py, RAMPS): progi jasności 0…1 → barwa. Dzięki niemu pokaz bierze
// TE SAME bryły co symbole bębna (ikony/G3/g3.js, ikony/G1/g1.js) i ma ich barwy.
const RAMPS = {
  ink: [[0, 'void']],
  gold: [[0, 'scab-dark'], [0.08, 'gold-dark'], [0.32, 'gold-dark+gold'], [0.52, 'gold'], [0.84, 'gold+bone'], [0.97, 'bone']],
  dark: [[0, 'void'], [0.62, 'scab-deep'], [0.92, 'gold-dark']],
  steel: [[0, 'wall-seam'], [0.14, 'panel'], [0.28, 'ash-light'], [0.42, 'flesh-dark'], [0.56, 'flesh'], [0.74, 'bone-shade'], [0.92, 'bone']],
  bone: [[0, 'scab-dark'], [0.10, 'flesh-dark'], [0.28, 'flesh'], [0.46, 'bone-shade'], [0.68, 'bone']],
  red: [[0, 'scab-deep'], [0.14, 'scab-dark'], [0.28, 'scab'], [0.48, 'blood'], [0.88, 'alarm']],
  leather: [[0, 'void'], [0.08, 'scab-deep'], [0.20, 'scab-dark'], [0.44, 'scab'], [0.95, 'blood']],
  ember: [[0, 'blood'], [0.45, 'alarm']],
  ghost: [[0, 'panel'], [0.07, 'grace-dark'], [0.24, 'grace-dark+grace'], [0.42, 'grace']],
  cloth: [[0, 'scab-dark'], [0.20, 'flesh-dark'], [0.46, 'flesh'], [0.76, 'bone-shade']],
  paper: [[0, 'flesh'], [0.10, 'bone-shade'], [0.40, 'bone']],
  grey: [[0, 'void'], [0.16, 'wall-seam'], [0.40, 'panel'], [0.74, 'ash-light']],
  // złapany demon (ikony/capsule_ramps.py)
  iron: [[0, 'void-2'], [0.14, 'panel'], [0.28, 'ash-light'], [0.44, 'steel-dark'], [0.66, 'steel'], [0.93, 'bone']],
  fluid: [[0, 'panel+grace-dark'], [0.27, 'grace-dark'], [0.65, 'grace-dark+grace']],
  fluid_hot: [[0, 'grace-dark'], [0.27, 'grace-dark+grace'], [0.52, 'grace'], [0.84, 'grace+bone']],
  hollow: [[0, 'void'], [0.45, 'void-2'], [0.76, 'panel']],
  smoke: [[0, 'void-2'], [0.25, 'panel'], [0.50, 'panel+grace-dark'], [0.88, 'grace-dark']],
  beast: [[0, 'void']],
  eye: [[0, 'gold+bone']],
  shine: [[0, 'bone']],
};
export function paint(name, part, tone = 1) {
  const m = mat('V', part), r = RAMPS[name];
  if (!r) throw new Error(`brak rampy ${name}`);
  m.uniforms.ramp.value = [...r.map(([, k]) => TOK.indexOf(k)), ...Array(8 - r.length).fill(0)];
  m.uniforms.n.value = r.length;
  m.uniforms.at = { value: [...r.map(([v]) => v), ...Array(8 - r.length).fill(9)] };
  m.uniforms.tone = { value: tone };
  m.side = THREE.DoubleSide;
  m.fragmentShader = m.fragmentShader.replace('uniform float ramp[8];', 'uniform float ramp[8], at[8], tone;')
    .replace('if (flat_) i = n - 1;', `float v = (0.10 + 0.95 * max(dot(N, normalize(vec3(-4.2, 4.2, 4.4))), 0.0)) * tone + gain;
        i = 0; for (int k = 1; k < 8; k++) if (k < n && v >= at[k]) i = k;`);
  return m;
}
/** Bryła ikony (klocki icons_painted/kit.js) z materiałami pokazu; `ramps` = podmiana ramp jak w g3.json. */
export function adopt(root, ramps = {}, names) {
  const ids = new Map();
  root.traverse((m) => {
    if (!m.isMesh) return;
    const { ramp, part } = m.userData, n = names[ramp];
    if (!ids.has(part)) ids.set(part, newPart());
    m.material = paint(ramps[n] ?? n, ids.get(part), Math.min(m.material.color.r / 0.62, 2.4));
  });
  return root;
}
export const setColor = (m, k) => { m.uniforms.over.value = k ? KEY[k] : -1; };

export const box = (w, h, d, r = 1.2) => new RoundedBoxGeometry(w, h, d, 2, r);
export const ball = (r, n = 20) => new THREE.SphereGeometry(r, n, n);
export const cyl = (r, h, n = 40, r2 = r) => new THREE.CylinderGeometry(r2, r, h, n);
export function add(parent, geo, m, x = 0, y = 0, z = 0) {
  const q = new THREE.Mesh(geo, m);
  q.position.set(x, y, z);
  parent.add(q);
  return q;
}
export const grp = (parent, x = 0, y = 0, z = 0) => {
  const g = new THREE.Group();
  g.position.set(x, y, z);
  if (parent) parent.add(g);
  return g;
};

// rura o zmiennej grubości wzdłuż krzywej (rogi, aorta, dymy); radius(u) dla u 0…1
export function tube(pts, radius, n = 40, k = 14) {
  const c = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)));
  const fr = c.computeFrenetFrames(n, false), pos = [], idx = [], nor = [], uv = [];
  for (let i = 0; i <= n; i++) {
    const p = c.getPointAt(i / n), r = radius(i / n);
    for (let j = 0; j <= k; j++) {
      const a = (j / k) * Math.PI * 2;
      const d = fr.normals[i].clone().multiplyScalar(Math.cos(a)).addScaledVector(fr.binormals[i], Math.sin(a));
      pos.push(p.x + d.x * r, p.y + d.y * r, p.z + d.z * r);
      nor.push(d.x, d.y, d.z);
      uv.push(i / n, j / k);
      if (i < n && j < k) {
        const q = i * (k + 1) + j;
        idx.push(q, q + 1, q + k + 1, q + 1, q + k + 2, q + k + 1);
      }
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  return g;
}

// --- rzeźba z funkcji odległości (surface nets) ---
export const sm = (a, b, k) => { const h = clamp(0.5 + 0.5 * (b - a) / k); return lerp(b, a, h) - k * h * (1 - h); };
export const ell = (x, y, z, c, r) => {
  const px = x - c[0], py = y - c[1], pz = z - c[2];
  const k0 = Math.hypot(px / r[0], py / r[1], pz / r[2]), k1 = Math.hypot(px / r[0] ** 2, py / r[1] ** 2, pz / r[2] ** 2);
  return k1 < 1e-6 ? -Math.min(...r) : k0 * (k0 - 1) / k1;
};
export const rbox = (x, y, z, c, b, r) => {
  const q = [Math.abs(x - c[0]) - b[0] + r, Math.abs(y - c[1]) - b[1] + r, Math.abs(z - c[2]) - b[2] + r];
  return Math.hypot(Math.max(q[0], 0), Math.max(q[1], 0), Math.max(q[2], 0)) + Math.min(Math.max(...q), 0) - r;
};
export function sculpt(f, lo, hi, step = 1) {
  const n = lo.map((a, i) => Math.ceil((hi[i] - a) / step) + 1);
  const at = (i, j, k) => (k * n[1] + j) * n[0] + i;
  const v = new Float32Array(n[0] * n[1] * n[2]);
  for (let k = 0; k < n[2]; k++) for (let j = 0; j < n[1]; j++) for (let i = 0; i < n[0]; i++)
    v[at(i, j, k)] = f(lo[0] + i * step, lo[1] + j * step, lo[2] + k * step);
  const id = new Int32Array(v.length).fill(-1), pos = [], nor = [], idx = [];
  for (let k = 0; k < n[2] - 1; k++) for (let j = 0; j < n[1] - 1; j++) for (let i = 0; i < n[0] - 1; i++) {
    let s = [0, 0, 0], c = 0;
    for (const [a, b] of EDGES) {
      const p = [i + (a & 1), j + ((a >> 1) & 1), k + (a >> 2)], q = [i + (b & 1), j + ((b >> 1) & 1), k + (b >> 2)];
      const x = v[at(...p)], y = v[at(...q)];
      if (x < 0 === y < 0) continue;
      const t = x / (x - y);
      s = s.map((e, m) => e + p[m] + (q[m] - p[m]) * t);
      c++;
    }
    if (!c) continue;
    const p = s.map((e, m) => lo[m] + (e / c) * step), h = 0.4;
    id[at(i, j, k)] = pos.length / 3;
    pos.push(...p);
    const g = [f(p[0] + h, p[1], p[2]) - f(p[0] - h, p[1], p[2]), f(p[0], p[1] + h, p[2]) - f(p[0], p[1] - h, p[2]),
      f(p[0], p[1], p[2] + h) - f(p[0], p[1], p[2] - h)], l = Math.hypot(...g) || 1;
    nor.push(g[0] / l, g[1] / l, g[2] / l);
  }
  const quad = (a, b, c, d, flip) => (flip ? idx.push(a, c, b, a, d, c) : idx.push(a, b, c, a, c, d));
  for (let k = 1; k < n[2] - 1; k++) for (let j = 1; j < n[1] - 1; j++) for (let i = 1; i < n[0] - 1; i++) {
    const s = v[at(i, j, k)] < 0;
    if (s !== v[at(i + 1, j, k)] < 0)
      quad(id[at(i, j - 1, k - 1)], id[at(i, j, k - 1)], id[at(i, j, k)], id[at(i, j - 1, k)], !s);
    if (s !== v[at(i, j + 1, k)] < 0)
      quad(id[at(i - 1, j, k - 1)], id[at(i - 1, j, k)], id[at(i, j, k)], id[at(i, j, k - 1)], !s);
    if (s !== v[at(i, j, k + 1)] < 0)
      quad(id[at(i - 1, j - 1, k)], id[at(i, j - 1, k)], id[at(i, j, k)], id[at(i - 1, j, k)], !s);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(pos.length / 3 * 2), 2));
  g.setIndex(idx);
  return g;
}
const EDGES = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
// z powierzchni bryły nad punktem (x, y) – rysy i żyły na sercu
export function front(f, x, y, z = 40) {
  for (let i = 0; i < 90 && z > -40; i++) { const d = f(x, y, z); if (d < 0.05) return z; z -= Math.max(d * 0.7, 0.05); }
  return z;
}

// tekstura numerów barw: draw(set(x, y, klucz)) na siatce w×h; '.' = rampa bryły, ' ' = dziura
export function decal(w, h, draw) {
  const d = new Uint8Array(w * h * 4).fill(254);
  draw((x, y, k) => {
    x = Math.round(x); y = Math.round(y);
    if (x >= 0 && y >= 0 && x < w && y < h) d[((h - 1 - y) * w + x) * 4] = k === ' ' ? 255 : k === '.' ? 254 : KEY[k];
  });
  const t = new THREE.DataTexture(d, w, h);
  t.needsUpdate = true;
  return t;
}
export function line(set, x0, y0, x1, y1, k) {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) set(lerp(x0, x1, i / n), lerp(y0, y1, i / n), k);
}

// krople/odłamki lecące po paraboli: list = [{p, v, t0, r, life}]; „suck” 0…1 ściąga je do punktu c
export class Drops {
  constructor(parent, m, list, o = {}) {
    this.g = o.g ?? 260; this.list = list; this.floor = o.floor; this.stretch = o.stretch ?? 0.0045;
    this.items = list.map((d) => { const q = add(parent, o.geo || ball(1, 10), d.m || m); q.visible = false; return q; });
    this.spin = o.spin;
  }
  at(t, suck = 0, c = [0, 0, 0]) {
    this.list.forEach((d, i) => {
      const q = this.items[i], a = t - d.t0;
      q.visible = a >= 0 && a < d.life;
      if (!q.visible) return;
      const vy = d.v[1] - this.g * a;
      const p = [d.p[0] + d.v[0] * a, d.p[1] + d.v[1] * a - this.g * a * a / 2, d.p[2] + d.v[2] * a];
      const k = d.r * Math.min(1, (d.life - a) / (d.life * 0.35)) * (1 - suck * 0.7)
        * clamp((106 - Math.abs(p[0])) / 16) * clamp((p[1] + 78) / 12);  // przy brzegu taśmy maleją zamiast się uciąć
      q.position.set(lerp(p[0], c[0], suck), lerp(p[1], c[1], suck), lerp(p[2], c[2], suck));
      if (this.spin) { q.scale.setScalar(k); q.rotation.set(a * 9 + i, a * 7 + i * 2, a * 5); return; }
      const sp = Math.hypot(d.v[0], vy) * this.stretch;
      q.scale.set(k / Math.sqrt(1 + sp), k * (1 + sp), k);
      q.rotation.set(0, 0, Math.atan2(vy, d.v[0]) - Math.PI / 2);
    });
  }
}

// --- render ---
let R, RT, cam;
export function shoot(scene) {
  if (!R) {
    R = new THREE.WebGLRenderer({ antialias: false, alpha: true });
    RT = new THREE.WebGLRenderTarget(W * SS, H * SS, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
    cam = new THREE.PerspectiveCamera(2 * Math.atan(80 / 420) * 57.29578, W / H, 200, 640);
    cam.position.z = 420;
  }
  R.setRenderTarget(RT);
  R.setClearColor(0xffffff, 1);
  R.clear();
  R.render(scene, cam);
  const b = new Uint8Array(W * H * SS * SS * 4);
  R.readRenderTargetPixels(RT, 0, 0, W * SS, H * SS, b);
  const col = new Uint8Array(W * H).fill(255), part = new Uint8Array(W * H), dep = new Float32Array(W * H).fill(1e9);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const n = new Map();
    let best = 0, bk = 0;
    for (let j = 0; j < SS; j++) for (let i = 0; i < SS; i++) {
      const q = (((H - 1 - y) * SS + j) * W * SS + x * SS + i) * 4, k = b[q] * 256 + b[q + 1];
      const c = (n.get(k) || 0) + 1;
      n.set(k, c);
      if (c > best) { best = c; bk = q; }
    }
    if (b[bk] === 255) continue;
    const o = y * W + x;
    col[o] = b[bk]; part[o] = b[bk + 1]; dep[o] = b[bk + 2] * 256 + b[bk + 3];
  }
  const out = col.slice(), EPS = 65535 / 440 * 0.9;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const o = y * W + x;
    if (part[o] >= FX) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const u = x + dx, v = y + dy, q = v * W + u;
      if (u < 0 || v < 0 || u >= W || v >= H || col[q] === 255 || part[q] >= FX || part[q] === part[o]) continue;
      if (col[o] === 255 || dep[q] < dep[o] - EPS) { out[o] = 0; break; }
    }
  }
  return out;
}
