// Klocki automatu: powierzchnia z siatki (surf), belka o profilu (beam), płaty szaty (ribbon), pręty i zawijasy (bone), blacha (poly), kula, moneta.
// Każdy wierzchołek niesie układ własny części (u, v, s, q), więc farba i strzępy są do niej przyklejone. G.xf = przekształcenie bieżącej grupy
// (skrzynia, kapelusz, szata…). Jednostka = 32 px taśmy, podłoga y = 0.
import * as THREE from 'three';
export const M = { cloth: 1, cape: 2, back: 3, void: 4, hat: 5, iron: 6, frame: 7, reel: 8, eye: 9, ball: 10, coin: 11, ember: 12, dark: 13, lamp: 14, claw: 15, steel: 16, trim: 17 };
export const lerp = (a, b, t) => a + (b - a) * t;
const cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
/** punkt gładkiej krzywej; P = [[...]], u 0..1 */
export function at(P, u) { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f), t = f - i, g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return P[i].map((_, j) => cr(g(i - 1)[j], g(i)[j], g(i + 1)[j], g(i + 2)[j], t)); }
export function make() {
  const L = [], G = { L, xf: (p) => p }; let part = 0;
  const push = (pos, idx, a, mat, { seed = 0, tear = 0, live = 0 } = {}) => { part++; const n = pos.length / 3, b = new Float32Array(n * 4), o = new Float32Array(pos.length);
    for (let i = 0; i < n; i++) { b.set([mat, part, seed, tear], i * 4); o.set(G.xf([pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]]), i * 3); } L.push({ pos: o, idx, a: new Float32Array(a), b, live }); };
  /** siatka: f(u, v) -> [x, y, z, s, q]; u, v 0..1 */
  function surf(mat, f, nu, nv, o = {}) { const pos = [], a = [], idx = []; for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) { const p = f(i / nu, j / nv); pos.push(p[0], p[1], p[2]); a.push(p[5] ?? i / nu, j / nv * 2 - 1, p[3] ?? 0, p[4] ?? 0); }
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; idx.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } push(pos, idx, a, mat, o); }
  /** ściana skrzyni: prostopadłościan z gęstą siatką (gnie się razem z grupą); każda ściana to osobna siatka, ale ta sama część */
  function box(mat, x0, x1, y0, y1, z0, z1, o = {}) { const pos = [], a = [], idx = [], N = 16, face = (f) => { const b0 = pos.length / 3; for (let i = 0; i <= N; i++) for (let j = 0; j <= N; j++) { const p = f(i / N, j / N); pos.push(...p); a.push(0, 0, p[1], p[0] + p[2]); } for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) { const k = b0 + i * (N + 1) + j; idx.push(k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1); } };
    const X = (t) => lerp(x0, x1, t), Y = (t) => lerp(y0, y1, t), Z = (t) => lerp(z0, z1, t);
    face((u, v) => [X(u), Y(v), z1]); face((u, v) => [x0, Y(v), Z(u)]); face((u, v) => [x1, Y(v), Z(u)]); face((u, v) => [X(u), y1, Z(v)]); face((u, v) => [X(u), y0, Z(v)]); push(pos, idx, a, mat, o); }
  /** belka z profilem: c(t) -> [x, y, z, wysokość, wypukłość]; K – rowki profilu */
  function beam(mat, c, prof, o = {}) { const n = prof.length - 1; surf(mat, (u, v) => { const p = c(u), f = Math.min(v * n, n - 1e-6), i = Math.floor(f), t = f - i, h = lerp(prof[i][0], prof[i + 1][0], t), d = lerp(prof[i][1], prof[i + 1][1], t); return [p[0], p[1] + h * p[3], p[2] + d * p[4], p[0], h * p[3]]; }, 70, n * 3, o); }
  /** płat szaty: P = [x, y, z, szer. lewa, szer. prawa] */
  function ribbon(mat, P, { bulge = .35, folds = 3, fold = .08, seed = 0, tear = 0, wave, nu = 80, nv = 36 } = {}) { const pos = [], a = [], idx = []; let s = 0, pr = null; const wm = Math.max(...P.map((p) => p[3] + p[4])) / 2;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l; if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c;
      for (let j = 0; j <= nv; j++) { const v = j / nv * 2 - 1, w = Math.max(.01, v < 0 ? c[3] : c[4]), f = fold * Math.min(1, .25 + u * 1.4), sk = v * folds * 3.1416 + seed * 2.1 + Math.sin(u * 4 + seed) * .8; let x = c[0] - ty * v * w, y = c[1] + tx * v * w, z = c[2] + bulge * Math.sqrt(Math.max(0, 1 - v * v * .96)) + f * (Math.sin(sk * .55) + .2 * Math.sin(sk * 1.7 + 1 + u * 3));
        if (wave) { const d = wave(u, v); x += d[0]; y += d[1]; } pos.push(x, y, z); a.push(u, v, s, v * wm); } }
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; idx.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } push(pos, idx, a, mat, { seed, tear }); }
  /** pręt / zawijas / szpon: P = [x, y, z, r] */
  function bone(mat, P, { knuckle = 0, seed = 0, nu = 0, nv = 12 } = {}) { nu ||= (P.length - 1) * 10; const pos = [], a = [], idx = []; let s = 0, pr = null;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l; if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c; const fk = u * (P.length - 1), dk = Math.abs(fk - Math.round(fk)), inn = Math.round(fk) > 0 && Math.round(fk) < P.length - 1, r = Math.max(.012, c[3]) * (1 + (inn ? knuckle * Math.exp(-dk * dk * 40) : 0));
      for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319; pos.push(c[0] - ty * Math.cos(h) * r, c[1] + tx * Math.cos(h) * r, c[2] + Math.sin(h) * r); a.push(u, Math.cos(h), s, Math.cos(h) * r); } }
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; idx.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } push(pos, idx, a, mat, { seed }); }
  /** blacha wycięta z wielokąta, środek c, obrót rz, grubość th */
  function poly(mat, pts, c, { rz = 0, th = .1, bev = .03, k = 1, ...o } = {}) { const S = new THREE.Shape(); pts.forEach((p, i) => S[i ? 'lineTo' : 'moveTo'](...p)); S.closePath(); const g = new THREE.ExtrudeGeometry(S, { depth: th, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelSegments: 1 }), q = g.attributes.position.array, C = Math.cos(rz), D = Math.sin(rz), pos = [], a = []; for (let i = 0; i < q.length; i += 3) { pos.push(c[0] + (q[i] * C - q[i + 1] * D) * k, c[1] + (q[i] * D + q[i + 1] * C) * k, c[2] + q[i + 2]); a.push(0, 0, q[i], q[i + 1]); } push(pos, null, a, mat, o); }
  function ball(mat, c, r, o = {}) { surf(mat, (u, v) => { const h = u * 6.28319, t = v * 3.14159, x = Math.sin(t) * Math.cos(h) * r[0], y = Math.cos(t) * r[1], z = Math.sin(t) * Math.sin(h) * r[2]; return [c[0] + x, c[1] + y, c[2] + z, x, y]; }, 32, 20, o); }
  /** walec o osi z obrócony kątami: moneta; (s, q) = układ krążka */
  function coin(c, r, th, rz, tilt, o = {}) { const n = [[0, th], [.62, th], [.66, th * .7], [.80, th * .7], [.84, th * 1.25], [1, th * 1.1], [1, -th]], C = Math.cos(tilt), D = Math.sin(tilt), A = Math.cos(rz), B = Math.sin(rz); surf(M.coin, (u, v) => { const f = Math.min(v * 6, 5.99999), i = Math.floor(f), t = f - i, R = lerp(n[i][0], n[i + 1][0], t) * r, Z = lerp(n[i][1], n[i + 1][1], t), h = u * 6.28319, x = Math.cos(h) * R, y = Math.sin(h) * R, X = x * C + Z * D; return [c[0] + X * A - y * B, c[1] + X * B + y * A, c[2] - x * D + Z * C, x, y, 0]; }, 40, 18, o); }
  return Object.assign(G, { push, surf, box, beam, ribbon, bone, poly, ball, coin });
}
