// Klocki Naczelnika pieczęci: gładkie bryły bez drobnicy – elipsoida (ell), rura z zaślepkami (tube), obręcz (torus), bryła toczona (lathe), płat (strip), ogniwa (chain), piorun (bolt).
// Wierzchołek: a = (żar, ton, s, q), b = (materiał, część). Jednostka = 32 px taśmy, podłoga y = 0, z do widza.
import * as THREE from 'three';
export const M = { hide: 1, plate: 2, cloth: 3, horn: 4, cable: 5, chain: 6, ball: 7, spark: 8, eye: 9, face: 10, disc: 11, claw: 12, rag: 13 };
export const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
export const rnd = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
export function at(P, u) { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f), t = f - i, g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return P[i].map((_, j) => cr(g(i - 1)[j], g(i)[j], g(i + 1)[j], g(i + 2)[j], t)); }
export const FLOOR = .05;
export function make() {
  const L = []; let part = 0, cur = new THREE.Matrix4();
  const group = (m, fn) => { const k = cur; cur = cur.clone().multiply(m); fn(); cur = k; };
  const where = (c) => c.clone().applyMatrix4(cur);
  const push = (pos, idx, mat) => { part++; const n = pos.length / 3, a = new Float32Array(n * 4), b = new Float32Array(n * 2), v = V(0, 0);
    for (let i = 0; i < n; i++) { v.fromArray(pos, i * 3); a.set([0, 0, v.y, v.x], i * 4); b.set([mat, part], i * 2); v.applyMatrix4(cur); v.y = Math.max(FLOOR, v.y); v.toArray(pos, i * 3); } L.push({ pos: new Float32Array(pos), idx, a, b }); };
  const grid = (nu, nv, o = []) => { for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; o.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } return o; };
  /** elipsoida; ax = [u, v, w], lump – łagodne garby */
  function ell(mat, c, r, { ax = null, lump = 0, seed = 0, nu = 28, nv = 44 } = {}) { const [u, v, w] = ax || [V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)], pos = [];
    for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) { const t = i / nu * 3.14159, h = j / nv * 6.28319, x = Math.sin(t) * Math.cos(h), y = Math.cos(t), z = Math.sin(t) * Math.sin(h), k = 1 + lump * (Math.sin(x * 4.1 + seed) * Math.sin(y * 3.7 + seed * 2) + .6 * Math.sin(z * 5.3 + x * 3 + seed * 3));
      pos.push(...c.clone().addScaledVector(u, x * k * r[0]).addScaledVector(v, y * k * r[1]).addScaledVector(w, z * k * r[2]).toArray()); } push(pos, grid(nu, nv), mat); }
  /** rura po krzywej, P = [[x, y, z, r]]; końce zaokrąglone */
  function tube(mat, P, { nu = 0, nv = 16, cap = true, sharp = false } = {}) { nu ||= (P.length - 1) * 10; const pos = []; let up = V(0, 0, 1);
    const g = sharp ? (u) => { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f); return P[i].map((v, j) => v + (P[i + 1][j] - v) * (f - i)); } : (u) => at(P, u), rows = []; for (let i = 0; i <= nu; i++) rows.push([i / nu, 1, 0]); if (cap) { for (const q of [.9, .6, .02]) { rows.unshift([0, q, -Math.sqrt(1 - q * q)]); rows.push([1, q, Math.sqrt(1 - q * q)]); } }
    for (const [u, q, o] of rows) { const c = g(u), a = g(Math.max(0, u - .01)), b = g(Math.min(1, u + .01)), t = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize(), s = up.clone().cross(t).normalize(), v = t.clone().cross(s); up = v.clone(); const r = Math.max(.004, c[3]);
      for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319; pos.push(...V(c[0], c[1], c[2]).addScaledVector(t, o * r).addScaledVector(s, Math.cos(h) * r * q).addScaledVector(v, Math.sin(h) * r * q).toArray()); } }
    push(pos, grid(rows.length - 1, nv), mat); }
  const basis = (w, up = V(0, 0, 1)) => { w = w.clone().normalize(); let u = up.clone().cross(w); if (u.length() < .05) u = V(1, 0, 0).cross(w); u.normalize(); return [u, w.clone().cross(u), w]; };
  function torus(mat, c, axis, R, r, { nu = 48, nv = 12, k = 1, up } = {}) { const [u, v, w] = basis(axis, up), pos = []; for (let i = 0; i <= nu; i++) { const a = i / nu * 6.28319, d = u.clone().multiplyScalar(Math.cos(a)).addScaledVector(v, Math.sin(a) * k); for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319; pos.push(...c.clone().addScaledVector(d, R + Math.cos(h) * r).addScaledVector(w, Math.sin(h) * r).toArray()); } } push(pos, grid(nu, nv), mat); }
  /** bryła toczona: prof = [[promień, wysokość]] */
  function lathe(mat, c, axis, prof, { nv = 40 } = {}) { const [u, v, w] = basis(axis), pos = [], idx = []; let base = 0; for (let s = 1; s < prof.length; s++) { for (const [r, h] of [prof[s - 1], prof[s]]) for (let j = 0; j <= nv; j++) { const a = j / nv * 6.28319; pos.push(...c.clone().addScaledVector(u, Math.cos(a) * r).addScaledVector(v, Math.sin(a) * r).addScaledVector(w, h).toArray()); } idx.push(...grid(1, nv).map((k) => k + base)); base += 2 * (nv + 1); } push(pos, idx, mat); }
  /** płat materii od góry do szpica: P = [[x, y, z, pół szerokości]], folds – fałdy */
  function strip(mat, P, { folds = 1.5, fold = .12, bulge = .25, seed = 0, nu = 40, nv = 24 } = {}) { const pos = []; for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), a = at(P, Math.max(0, u - .01)), b = at(P, Math.min(1, u + .01)), l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, nx = -(b[1] - a[1]) / l, ny = (b[0] - a[0]) / l, w = Math.max(.01, c[3]);
      for (let j = 0; j <= nv; j++) { const v = j / nv * 2 - 1; pos.push(c[0] + nx * v * w, c[1] + ny * v * w, c[2] + bulge * Math.sqrt(Math.max(0, 1 - v * v)) + fold * Math.sin(v * folds * 3.14159 + seed * 2.1 + u) * Math.min(1, .3 + u)); } } push(pos, grid(nu, nv), mat); }
  /** łańcuch po krzywej P = [[x, y, z]]: na przemian ogniwo na wprost i z boku */
  function chain(mat, P, n, s = .30) { for (let i = 0; i < n; i++) { const u = (i + .5) / n, c = at(P, u), a = at(P, Math.max(0, u - .02)), b = at(P, Math.min(1, u + .02)), t = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize(), p = V(...c), e = t.clone().cross(V(0, 0, 1)).normalize();
      if (i % 2) tube(mat, [[...p.clone().addScaledVector(t, -s * .8).toArray(), s * .34], [...p.clone().addScaledVector(t, s * .8).toArray(), s * .34]], { nu: 6, nv: 12 });
      else { const Q = []; for (let k = 0; k <= 16; k++) { const h = k / 16 * 6.28319; Q.push([...p.clone().addScaledVector(t, Math.cos(h) * s * 1.05).addScaledVector(e, Math.sin(h) * s * .68).toArray(), s * .30]); } tube(mat, Q, { nu: 48, nv: 10, cap: false }); } } }
  return { L, group, where, ell, tube, torus, lathe, strip, chain, basis };
}
