// Klocki żelaznego palacza: bryły toczone (lathe), rury (tube), obręcze (torus), kute bryły o płaskich ściankach (rock), belki (box), nity.
// Każdy wierzchołek niesie: a = (żar 0..1, przesunięcie tonu, włókno s, włókno q), b = (materiał, część). Jednostka = 32 px taśmy, podłoga y = 0, z do widza.
import * as THREE from 'three';
export const M = { iron: 1, dark: 2, plate: 3, horn: 4, face: 5, trim: 6, wheel: 7, eye: 8, fire: 9, coal: 10, hole: 11, dial: 12, needle: 13, smoke: 14, pipe: 15, drum: 16 };
export const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const rnd = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
export function at(P, u) { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f), t = f - i, g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return P[i].map((_, j) => cr(g(i - 1)[j], g(i)[j], g(i + 1)[j], g(i + 2)[j], t)); }
/** baza: oś w, dwa kierunki poprzeczne */
export function basis(w, up = V(0, 1, 0)) { w = w.clone().normalize(); let u = up.clone().cross(w); if (u.length() < .05) u = V(1, 0, 0).cross(w); u.normalize(); return [u, w.clone().cross(u), w]; }
export function make() {
  const L = []; let part = 0, held = 0, cur = new THREE.Matrix4();
  const group = (m, fn) => { const k = cur; cur = cur.clone().multiply(m); fn(); cur = k; };
  /** część oderwana (śmierć): f = {x, y, r, rx, hop} w układzie świata wokół punktu c; opada najwyżej do podłogi, `hop` – odbicie nad nią */
  const free = (f, c, fn) => { if (!f) return fn(); const k = cur, p = c.clone().applyMatrix4(cur), n = L.length, T = (x, y, z) => new THREE.Matrix4().makeTranslation(x, y, z);
    cur = T(p.x + f.x, p.y + f.y, p.z + (f.z || 0)).multiply(new THREE.Matrix4().makeRotationZ(f.r || 0)).multiply(new THREE.Matrix4().makeRotationX(f.rx || 0)).multiply(T(-p.x, -p.y, -p.z)).multiply(cur); held += f.raw ? 0 : 1; fn(); held -= f.raw ? 0 : 1; cur = k;
    if (f.raw) return; let lo = 0; for (let i = n; i < L.length; i++) for (let j = 1; j < L[i].pos.length; j += 3) lo = Math.min(lo, L[i].pos[j]); if (lo < 0) for (let i = n; i < L.length; i++) for (let j = 1; j < L[i].pos.length; j += 3) L[i].pos[j] += -lo + (f.hop || 0); };
  const where = (c) => c.clone().applyMatrix4(cur);
  const push = (pos, idx, mat, heat = 0, bias = 0, sq = null) => { part++; const n = pos.length / 3, a = new Float32Array(n * 4), b = new Float32Array(n * 2), v = V(0, 0, 0);
    for (let i = 0; i < n; i++) { v.fromArray(pos, i * 3); a.set([typeof heat === 'function' ? heat(v) : heat, bias, sq ? sq[i * 2] : v.y, sq ? sq[i * 2 + 1] : v.x], i * 4); b.set([mat, part], i * 2); v.applyMatrix4(cur).toArray(pos, i * 3); }
    L.push({ pos: new Float32Array(pos), idx, a, b }); };
  const grid = (nu, nv) => { const o = []; for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; o.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } return o; };
  /** bryła toczona: prof = [[promień, wysokość]] wzdłuż osi; hard = ostre krawędzie; dent = wgniecenia */
  function lathe(mat, c, axis, prof, { nv = 64, dent = 0, seed = 0, heat = 0, bias = 0, sx = 1, sz = 1, up, hard = true } = {}) { const [u, v, w] = basis(axis, up), pos = [], idx = [], sq = []; let base = 0;
    const seg = hard ? prof.slice(1).map((p, i) => [prof[i], p]) : [prof];
    for (const S of seg) { for (const [r, h] of S) for (let j = 0; j <= nv; j++) { const a = j / nv * 6.28319, d = 1 + dent * (Math.sin(a * 3 + seed + h * 1.7) + .6 * Math.sin(a * 7 + seed * 2 - h * 3.1)); const x = Math.cos(a) * r * d * sx, y = Math.sin(a) * r * d * sz; pos.push(c.x + u.x * x + v.x * y + w.x * h, c.y + u.y * x + v.y * y + w.y * h, c.z + u.z * x + v.z * y + w.z * h); sq.push(h, a * r); }
      for (const k of grid(S.length - 1, nv)) idx.push(k + base); base += S.length * (nv + 1); }
    push(pos, idx, mat, heat, bias, sq); }
  /** rura po krzywej: P = [[x, y, z, r]] */
  function tube(mat, P, { nu = 0, nv = 14, heat = 0, bias = 0, bump = 0, flat = 1 } = {}) { nu ||= (P.length - 1) * 10; const pos = [], sq = []; let up = V(0, 0, 1), s = 0, pr = null;
    for (let i = 0; i <= nu; i++) { const c = at(P, i / nu), a = at(P, Math.max(0, i / nu - .01)), b = at(P, Math.min(1, i / nu + .01)), t = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize(), u = up.clone().cross(t).normalize(), v = t.clone().cross(u); up = v.clone(); if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1], c[2] - pr[2]); pr = c;
      const r = Math.max(.01, c[3]) * (1 + bump * (rnd(Math.floor(i / 2) + P[0][0] * 9) - .5)); for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319, x = Math.cos(h) * r, y = Math.sin(h) * r * flat; pos.push(c[0] + u.x * x + v.x * y, c[1] + u.y * x + v.y * y, c[2] + u.z * x + v.z * y); sq.push(s, h * r); } }
    push(pos, grid(nu, nv), mat, heat, bias, sq); }
  function torus(mat, c, axis, R, r, { nu = 64, nv = 12, a0 = 0, a1 = 6.28319, flat = 1, ...o } = {}) { const [u, v, w] = basis(axis, o.up), pos = [], sq = [];
    for (let i = 0; i <= nu; i++) { const a = a0 + (a1 - a0) * i / nu, d = u.clone().multiplyScalar(Math.cos(a)).addScaledVector(v, Math.sin(a)); for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319; pos.push(...c.clone().addScaledVector(d, R + Math.cos(h) * r).addScaledVector(w, Math.sin(h) * r * flat).toArray()); sq.push(a * R, h * r); } }
    push(pos, grid(nu, nv), mat, o.heat, o.bias, sq); }
  /** kuta bryła: ścianki płaskie, nierówne; ax = [kierunek x, y, z] (domyślnie osie świata) */
  function rock(mat, c, r, { detail = 2, jit = .12, seed = 0, ax = null, heat = 0, bias = 0 } = {}) { const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes.position.array, pos = [], [u, v, w] = ax || [V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)];
    for (let i = 0; i < p.length; i += 3) { const x = p[i], y = p[i + 1], z = p[i + 2], k = 1 + jit * 2 * (rnd(Math.round(x * 50) * 1.3 + Math.round(y * 50) * 7.7 + Math.round(z * 50) * 13.1 + seed * 5.3) - .5); pos.push(...c.clone().addScaledVector(u, x * k * r[0]).addScaledVector(v, y * k * r[1]).addScaledVector(w, z * k * r[2]).toArray()); }
    push(pos, null, mat, heat, bias); }
  /** płyta z nierównym brzegiem położona na powierzchni: n – kierunek na zewnątrz */
  function slab(mat, c, n, w, h, { th = .05, seed = 0, rot = 0, k = 7, heat = 0, bias = 0, jag = .34, lift = .25 } = {}) { const [u0, v0, z] = basis(n), C = Math.cos(rot), S = Math.sin(rot), u = u0.clone().multiplyScalar(C).addScaledVector(v0, S), v = v0.clone().multiplyScalar(C).addScaledVector(u0, -S), R = [], pos = [];
    for (let i = 0; i < k; i++) { const a = (i + .5 * rnd(seed * 3.1 + i)) / k * 6.28319, q = 1 - jag * .65 + jag * rnd(seed * 7.7 + i * 1.9); R.push([Math.cos(a) * w * q, Math.sin(a) * h * q]); }
    const pt = (x, y, d) => c.clone().addScaledVector(u, x).addScaledVector(v, y).addScaledVector(z, d).toArray(), tilt = (x, y) => th + lift * (x * (rnd(seed) - .5) * 1.2 - y * (.15 + .6 * rnd(seed + 5)));
    for (let i = 0; i < k; i++) { const a = R[i], b = R[(i + 1) % k], A = [a[0] * .86, a[1] * .86], B = [b[0] * .86, b[1] * .86]; pos.push(...pt(0, 0, th), ...pt(...A, tilt(...A)), ...pt(...B, tilt(...B)), ...pt(...A, tilt(...A)), ...pt(...a, -th), ...pt(...b, -th), ...pt(...A, tilt(...A)), ...pt(...b, -th), ...pt(...B, tilt(...B))); }
    push(pos, null, mat, heat, bias); }
  /** blacha o dowolnym obrysie w przestrzeni: pts = [Vector3], bump – wypiętrzenie środka, th – grubość w głąb */
  function plate(mat, pts, { th = .12, bump = .06, heat = 0, bias = 0 } = {}) { const c = pts.reduce((a, b) => a.clone().add(b)).multiplyScalar(1 / pts.length), pos = [], n = pts.length; c.z += bump; const lo = (p) => [p.x, p.y, p.z - th];
    for (let i = 0; i < n; i++) { const a = pts[i], b = pts[(i + 1) % n], A = a.clone().lerp(c, .16), B = b.clone().lerp(c, .16); A.z = a.z + bump * .8; B.z = b.z + bump * .8; pos.push(...c.toArray(), ...A.toArray(), ...B.toArray(), ...A.toArray(), ...a.toArray(), ...b.toArray(), ...A.toArray(), ...b.toArray(), ...B.toArray(), ...a.toArray(), ...lo(a), ...lo(b), ...a.toArray(), ...lo(b), ...b.toArray()); }
    push(pos, null, mat, heat, bias); }
  function box(mat, c, ax, s, o = {}) { const [u, v, w] = ax, g = new THREE.BoxGeometry(2, 2, 2).toNonIndexed().attributes.position.array, pos = []; for (let i = 0; i < g.length; i += 3) pos.push(...c.clone().addScaledVector(u, g[i] * s[0]).addScaledVector(v, g[i + 1] * s[1]).addScaledVector(w, g[i + 2] * s[2]).toArray()); push(pos, null, mat, o.heat, o.bias); }
  const rivet = (mat, c, r = .055, o = {}) => rock(mat, c, [r, r, r], { detail: 1, jit: 0, ...o });
  const rivets = (mat, c, axis, R, n, r = .055, o = {}) => { const [u, v] = basis(axis, o.up); for (let i = 0; i < n; i++) { const a = (i + (o.off ?? .5)) / n * 6.28319; rivet(mat, c.clone().addScaledVector(u, Math.cos(a) * R).addScaledVector(v, Math.sin(a) * R), r, o); } };
  return { L, group, free, where, isHeld: () => held > 0, lathe, tube, torus, rock, slab, plate, box, rivet, rivets, rnd };
}
