// Warsztat intra: gładkie matowe bryły z konturem w ciemnej, filmowej scenie. Barwy w shaderze są barwami ekranu (sRGB).
// `sdf(...)` – miękko zlane bryły (postacie) zamienione na siatkę; `solid(...)` – siatka w 4 tonach + kontur (odwrócona kopia).
import * as THREE from 'three';
export { THREE };
export const R = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: true });
R.outputColorSpace = THREE.LinearSRGBColorSpace; R.setClearColor(0, 0); THREE.ColorManagement.enabled = false;
export const C = (h) => new THREE.Color(h);
const MAXL = 5;
/** Wspólne dla sceny: światła [{at, c, k, r}], mgła, mnożnik konturu. */
export const U = { lp: { value: Array.from({ length: MAXL }, () => new THREE.Vector4()) }, lc: { value: Array.from({ length: MAXL }, () => new THREE.Vector3()) }, amb: { value: C('#1a1722') },
  fog: { value: C('#0d0c0f') }, fogK: { value: new THREE.Vector2(0, 0) }, mist: { value: new THREE.Vector2(-9, 1) }, res: { value: new THREE.Vector2(1, 1) }, ink: { value: 3 } };
export function light(o) {
  U.lp.value.forEach((v, i) => { const l = o.lights[i]; v.set(...(l ? l.at : [0, 0, 0]), l ? l.r : 1); const c = l ? C(l.c) : C('#000'); U.lc.value[i].set(c.r, c.g, c.b).multiplyScalar(l ? l.k : 0); });
  U.amb.value.set(o.amb ?? '#1a1722'); U.fog.value.set(o.fog ?? '#0d0c0f'); U.fogK.value.set(o.fogFrom ?? 0, o.fogK ?? 0); U.mist.value.set(...(o.mist ?? [-9, 1])); U.ink.value = o.ink ?? 3;
}
const VERT = 'varying vec3 N, W; varying float d; void main(){ vec4 w = modelMatrix * vec4(position, 1.); W = w.xyz; N = normalize(mat3(modelMatrix) * normal); vec4 v = viewMatrix * w; d = -v.z; gl_Position = projectionMatrix * v; }';
const NOISE = `float hh(vec3 p){ p = fract(p * vec3(.1031, .1030, .0973) + .13); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p){ vec3 i = floor(p), g = fract(p); g = g*g*(3.-2.*g); vec2 o = vec2(0, 1);
  return mix(mix(mix(hh(i), hh(i+o.yxx), g.x), mix(hh(i+o.xyx), hh(i+o.yyx), g.x), g.y), mix(mix(hh(i+o.xxy), hh(i+o.yxy), g.x), mix(hh(i+o.xyy), hh(i+o.yyy), g.x), g.y), g.z); }`;
const cache = {};
/** Matowa farba w 4 tonach. o: emit (świeci, 0…1), rim (światło krawędzi), grain (nierówność granic), two (obie strony). */
export function mat(color, o = {}) {
  const key = color + JSON.stringify(o); if (cache[key]) return cache[key];
  return cache[key] = new THREE.ShaderMaterial({ side: o.back ? THREE.BackSide : o.two ? THREE.DoubleSide : THREE.FrontSide, uniforms: { ...U, col: { value: C(color) }, emit: { value: o.emit ?? 0 }, rim: { value: o.rim ?? 0.5 }, grain: { value: o.grain ?? 0.22 }, gs: { value: o.gs ?? 7 } }, vertexShader: VERT,
    fragmentShader: `${NOISE} uniform vec4 lp[${MAXL}]; uniform vec3 lc[${MAXL}]; uniform vec3 col, amb, fog; uniform vec2 fogK, mist; uniform float emit, rim, grain, gs; varying vec3 N, W; varying float d;
    void main(){ vec3 n = normalize(N), v = normalize(cameraPosition - W); if (!gl_FrontFacing) n = -n; vec3 L = vec3(0.); float edge = pow(1. - clamp(dot(n, v), 0., 1.), 1.9);
      for (int i = 0; i < ${MAXL}; i++) { vec3 q = lp[i].xyz - W; float r = length(q); q /= r; float a = 1. / (1. + pow(r / lp[i].w, 2.) * 3.); float nl = dot(n, q);
        float back = clamp(-dot(v, q) * 1.3 + .1, 0., 1.);
        L += lc[i] * a * (max(0., nl) + rim * 2.4 * edge * back * smoothstep(-.35, .5, nl)); }
      float g = (vn(W * gs) * .6 + vn(W * gs * 2.9 + 5.) * .4 - .5) * grain, m = max(L.r, max(L.g, L.b)), q = m * (1. + g) + g * .25 * m;
      float t = .10 * smoothstep(.02, .10, q) + .20 * smoothstep(.20, .27, q) + .30 * smoothstep(.48, .56, q) + .40 * smoothstep(.86, .96, q);
      vec3 hue = L / max(m, 1e-4), c = col * (amb * 2.2 * (.8 + .35 * n.y) + hue * t * 1.25);
      c = mix(c, col, emit);
      float f = 1. - exp(-max(0., d - fogK.x) * fogK.y); f = max(f, clamp((mist.x - W.y) / mist.y, 0., 1.) * .85); gl_FragColor = vec4(mix(c, fog, f * (1. - emit * .7)), 1.); }` });
}
export const INK = new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: U, vertexShader: `uniform vec2 res; uniform float ink; varying float d; void main(){ vec4 v = modelViewMatrix * vec4(position, 1.); d = -v.z; v.z -= .012; vec4 p = projectionMatrix * v; vec2 n = normalize(normalMatrix * normal).xy; float l = length(n);
  p.xy += (l > 1e-4 ? n / l : n) * min(1., l * 2.) * ink / res * 2. * p.w; gl_Position = p; }`,
  fragmentShader: 'uniform vec3 fog; uniform vec2 fogK; varying float d; void main(){ float f = 1. - exp(-max(0., d - fogK.x) * fogK.y); gl_FragColor = vec4(mix(vec3(.035, .032, .042), fog * .8, f), 1.); }' });
export function solid(to, geo, m, at = [0, 0, 0], ink = true) { const s = new THREE.Mesh(geo, m); s.position.set(...at); to.add(s); if (ink) s.add(new THREE.Mesh(geo, INK)); return s; }
export const group = (to, at = [0, 0, 0], ry = 0) => { const g = new THREE.Group(); g.position.set(...at); g.rotation.y = ry; if (to) to.add(g); return g; };
// --- zwykłe bryły ---
/** Prostopadłościan z miękką krawędzią. */
export function box(w, h, d, r = 0.03) {
  const s = new THREE.Shape(), x = w / 2 - r, y = h / 2 - r; s.moveTo(-x, -y); s.lineTo(x, -y); s.lineTo(x, y); s.lineTo(-x, y); s.closePath();
  const g = new THREE.ExtrudeGeometry(s, { depth: Math.max(0.001, d - 2 * r), bevelEnabled: true, bevelSize: r, bevelThickness: r, bevelSegments: 2, curveSegments: 1 }); g.translate(0, 0, -(d / 2 - r)); return g;
}
export const lathe = (prof, seg = 64, curve = true) => {
  if (prof[0][1] > prof[prof.length - 1][1]) prof = [...prof].reverse();
  const c = curve ? new THREE.CatmullRomCurve3(prof.map((p) => new THREE.Vector3(p[0], p[1], 0)), false, 'catmullrom', 0.35).getPoints(60) : prof.map((p) => ({ x: p[0], y: p[1] }));
  return new THREE.LatheGeometry(c.map((p) => new THREE.Vector2(Math.max(p.x, 1e-4), p.y)), seg);
};
export const cyl = (r, h, r2 = r, seg = 40) => new THREE.CylinderGeometry(r2, r, h, seg);
export const hoop = (r, w, seg = 64) => { const g = new THREE.TorusGeometry(r, w, 16, seg); g.rotateX(Math.PI / 2); return g; };
export const tube = (pts, r, n = 60) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p))), n, r, 16, false);
// --- bryły zlane (pole odległości → siatka) ---
export const len = Math.hypot, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), mix = (a, b, k) => a + (b - a) * k, ss = (a, b, x) => { const u = clamp((x - a) / (b - a)); return u * u * (3 - 2 * u); };
export const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; }, smax = (a, b, k) => -smin(-a, -b, k);
export const ell = (x, y, z, c, r) => { const a = (x - c[0]) / r[0], b = (y - c[1]) / r[1], d = (z - c[2]) / r[2], k0 = len(a, b, d), k1 = len(a / r[0], b / r[1], d / r[2]); return k1 < 1e-9 ? -Math.min(...r) : k0 * (k0 - 1) / k1; };
export const cap = (x, y, z, a, b, ra, rb) => { const px = x - a[0], py = y - a[1], pz = z - a[2], bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], u = clamp((px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz)); return len(px - bx * u, py - by * u, pz - bz * u) - mix(ra, rb, u); };
export const chain = (x, y, z, P, r, k = 0.03) => { let d = 1e9; for (let i = 0; i < P.length - 1; i++) d = smin(d, cap(x, y, z, P[i], P[i + 1], r[i], r[i + 1]), k); return d; };
/** Pole f(x,y,z) w pudle lo…hi, oczko s → siatka (surface nets) z gładkimi normalnymi. */
export function mesh(f, lo, hi, s) {
  const n = [0, 1, 2].map((i) => Math.ceil((hi[i] - lo[i]) / s) + 1), [a, b] = n, F = new Float32Array(n[0] * n[1] * n[2]), id = (i, j, k) => i + a * (j + b * k), idx = new Int32Array(F.length).fill(-1), P = [], T = [];
  const B = 5, far = B * s * 1.35;  // daleko od powierzchni całe kostki bez liczenia
  for (let K = 0; K < n[2]; K += B) for (let J = 0; J < b; J += B) for (let I = 0; I < a; I += B) { const c = f(lo[0] + (I + 2) * s, lo[1] + (J + 2) * s, lo[2] + (K + 2) * s), skip = Math.abs(c) > far;
    for (let k = K; k < Math.min(K + B, n[2]); k++) for (let j = J; j < Math.min(J + B, b); j++) for (let i = I; i < Math.min(I + B, a); i++) F[id(i, j, k)] = skip ? c : f(lo[0] + i * s, lo[1] + j * s, lo[2] + k * s); }
  const E = []; for (let u = 0; u < 8; u++) for (let q = 0; q < 3; q++) if (!(u >> q & 1)) E.push([u, u | 1 << q]);
  for (let k = 0; k < n[2] - 1; k++) for (let j = 0; j < n[1] - 1; j++) for (let i = 0; i < a - 1; i++) {
    let m = 0; const v = []; for (let u = 0; u < 8; u++) { v[u] = F[id(i + (u & 1), j + (u >> 1 & 1), k + (u >> 2))]; if (v[u] < 0) m |= 1 << u; }
    if (m === 0 || m === 255) continue; let x = 0, y = 0, z = 0, c = 0;
    for (const [u, w] of E) if ((m >> u & 1) !== (m >> w & 1)) { const t = v[u] / (v[u] - v[w]); x += mix(u & 1, w & 1, t); y += mix(u >> 1 & 1, w >> 1 & 1, t); z += mix(u >> 2, w >> 2, t); c++; }
    idx[id(i, j, k)] = P.length / 3; P.push(lo[0] + (i + x / c) * s, lo[1] + (j + y / c) * s, lo[2] + (k + z / c) * s);
  }
  const quad = (p, q, r, t, fl) => { if (p < 0 || q < 0 || r < 0 || t < 0) return; fl ? T.push(p, r, q, q, r, t) : T.push(p, q, r, q, t, r); };
  for (let k = 1; k < n[2] - 1; k++) for (let j = 1; j < n[1] - 1; j++) for (let i = 1; i < a - 1; i++) { const o = F[id(i, j, k)] < 0;
    if (o !== F[id(i + 1, j, k)] < 0) quad(idx[id(i, j - 1, k - 1)], idx[id(i, j, k - 1)], idx[id(i, j - 1, k)], idx[id(i, j, k)], !o);
    if (o !== F[id(i, j + 1, k)] < 0) quad(idx[id(i - 1, j, k - 1)], idx[id(i - 1, j, k)], idx[id(i, j, k - 1)], idx[id(i, j, k)], !o);
    if (o !== F[id(i, j, k + 1)] < 0) quad(idx[id(i - 1, j - 1, k)], idx[id(i, j - 1, k)], idx[id(i - 1, j, k)], idx[id(i, j, k)], !o); }
  const N = new Float32Array(P.length), e = s * 0.6;
  for (let q = 0; q < P.length; q += 3) { const [x, y, z] = [P[q], P[q + 1], P[q + 2]], g = [f(x + e, y, z) - f(x - e, y, z), f(x, y + e, z) - f(x, y - e, z), f(x, y, z + e) - f(x, y, z - e)], l = len(...g) || 1; N.set(g.map((v) => v / l), q); }
  const G = new THREE.BufferGeometry(); G.setAttribute('position', new THREE.BufferAttribute(new Float32Array(P), 3)); G.setAttribute('normal', new THREE.BufferAttribute(N, 3)); G.setIndex(T); return G;
}
// --- zapis ---
export const camera = (w, h, fov, at, to) => { const c = new THREE.PerspectiveCamera(fov, w / h, 0.1, 80); c.position.set(...at); c.lookAt(...to); c.updateMatrixWorld(); return c; };
let rt = null; const ps = new THREE.Scene(), pu = { m: { value: null } }, pc = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
ps.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ uniforms: pu, depthTest: false, blending: THREE.NoBlending, vertexShader: 'varying vec2 u; void main(){ u = uv; gl_Position = vec4(position.xy, 0., 1.); }', fragmentShader: 'uniform sampler2D m; varying vec2 u; void main(){ gl_FragColor = texture2D(m, u); }' })));
/** Scena → PNG (barwa przemnożona przez alfę). */
export function shot(scene, cam, w, h) {
  U.res.value.set(w, h); if (!rt || rt.width !== w || rt.height !== h) { rt?.dispose(); rt = new THREE.WebGLRenderTarget(w, h); }
  R.setRenderTarget(rt); R.clear(); R.render(scene, cam); R.setRenderTarget(null); R.setSize(w, h, false); pu.m.value = rt.texture; R.render(ps, pc); return R.domElement.toDataURL('image/png');
}
/** Punkt świata → px kadru w×h. */
export const px = (cam, p, w, h) => { const v = new THREE.Vector3(...p).project(cam); return [Math.round((v.x + 1) / 2 * w), Math.round((1 - v.y) / 2 * h)]; };
