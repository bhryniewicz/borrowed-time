// Klocki Anioła Siarki: z iron_stoker_v4 (lathe, tube, torus, rock, slab, plate, box, nity) + płat materii (ribbon, z bell_bailiff_v4), zębatka, ogniwo.
// Każdy wierzchołek niesie: a = (żar 0..1, przesunięcie tonu, włókno s, włókno q, u, v), b = (materiał, część, ziarno, strzępienie). Jednostka = 32 px taśmy, podłoga y = 0, z do widza.
import * as THREE from 'three';
export const M = { cloth: 1, cape: 2, back: 3, red: 4, armor: 5, trim: 6, wing: 7, eye: 8, fire: 9, coal: 10, hole: 11, inner: 12, gear: 13, steam: 14, pipe: 15, hand: 16, face: 17, chain: 18, strap: 19, ember: 20 };
export const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const rnd = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
export function at(P, u) { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f), t = f - i, g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return P[i].map((_, j) => cr(g(i - 1)[j], g(i)[j], g(i + 1)[j], g(i + 2)[j], t)); }
/** baza: oś w, dwa kierunki poprzeczne */
export function basis(w, up = V(0, 1, 0)) { w = w.clone().normalize(); let u = up.clone().cross(w); if (u.length() < .05) u = V(1, 0, 0).cross(w); u.normalize(); return [u, w.clone().cross(u), w]; }
export function make() {
  const L = []; let part = 0, held = 0, cur = new THREE.Matrix4();
  const abs = (m, fn) => { const k = cur; cur = m; fn(); cur = k; };   // układ świata od nowa (część już oderwana)
  const group = (m, fn) => { const k = cur; cur = cur.clone().multiply(m); fn(); cur = k; };
  /** część oderwana (śmierć): f = {x, y, r, rx, hop} w układzie świata wokół punktu c; opada najwyżej do podłogi, `hop` – odbicie nad nią */
  const free = (f, c, fn) => { if (!f) return fn(); const k = cur, p = c.clone().applyMatrix4(cur), n = L.length, T = (x, y, z) => new THREE.Matrix4().makeTranslation(x, y, z);
    cur = T(p.x + f.x, p.y + f.y, p.z + (f.z || 0)).multiply(new THREE.Matrix4().makeRotationZ(f.r || 0)).multiply(new THREE.Matrix4().makeRotationX(f.rx || 0)).multiply(T(-p.x, -p.y, -p.z)).multiply(cur); held += f.raw ? 0 : 1; fn(); held -= f.raw ? 0 : 1; cur = k;
    if (f.raw) return; let lo = 0; for (let i = n; i < L.length; i++) for (let j = 1; j < L[i].pos.length; j += 3) lo = Math.min(lo, L[i].pos[j]); if (lo < 0) for (let i = n; i < L.length; i++) for (let j = 1; j < L[i].pos.length; j += 3) L[i].pos[j] += -lo + (f.hop || 0); };
  const where = (c) => c.clone().applyMatrix4(cur);
  const push = (pos, idx, mat, heat = 0, bias = 0, sq = null, uv = null, { seed = 0, tear = 0 } = {}) => { part++; const n = pos.length / 3, a = new Float32Array(n * 6), b = new Float32Array(n * 4), v = V(0, 0, 0);
    for (let i = 0; i < n; i++) { v.fromArray(pos, i * 3); a.set([typeof heat === 'function' ? heat(v) : heat, bias, sq ? sq[i * 2] : v.y, sq ? sq[i * 2 + 1] : v.x, uv ? uv[i * 2] : 0, uv ? uv[i * 2 + 1] : 0], i * 6); b.set([mat, part, seed, tear], i * 4); v.applyMatrix4(cur).toArray(pos, i * 3); }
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
  /** płat materii: P = [x, y, z, szer. lewa, szer. prawa]; bulge – wypukłość, folds/fold – fałdy, wave(u, v) -> [dx, dy, dz] – ruch, tear – strzępienie końca */
  function ribbon(mat, P, { bulge = .35, folds = 3, fold = .08, seed = 0, tear = 0, wave, nu = 80, nv = 36, heat = 0, bias = 0 } = {}) { const pos = [], sq = [], uv = [], wm = Math.max(...P.map((p) => p[3] + p[4])) / 2; let s = 0, pr = null;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l; if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c;
      for (let j = 0; j <= nv; j++) { const v = j / nv * 2 - 1, w = Math.max(.01, v < 0 ? c[3] : c[4]), f = fold * Math.min(1, .25 + u * 1.4), sk = v * folds * 3.1416 + seed * 2.1 + Math.sin(u * 4 + seed) * .8;
        let x = c[0] - ty * v * w, y = c[1] + tx * v * w, z = c[2] + bulge * Math.sqrt(Math.max(0, 1 - v * v * .96)) + f * (Math.sin(sk * .55) + .2 * Math.sin(sk * 1.7 + 1 + u * 3)); if (wave) { const d = wave(u, v); x += d[0]; y += d[1]; z += d[2] || 0; }
        pos.push(x, y, z); sq.push(s, v * wm); uv.push(u, v); } }
    push(pos, grid(nu, nv), mat, heat, bias, sq, uv, { seed, tear }); }
  /** zębatka: obręcz z klockami zębów; sp – ramiona, spin – obrót */
  function gear(mat, c, axis, R, r, n, { spin = 0, tooth = 1.5, tw = .30, sp = 0, hub = .3, flat = .8, up, heat = 0, bias = 0 } = {}) { const [u, v, w] = basis(axis, up), dir = (h) => u.clone().multiplyScalar(Math.cos(h)).addScaledVector(v, Math.sin(h));
    torus(mat, c, axis, R, r, { up, flat, nv: 8, nu: 60, heat, bias }); for (let i = 0; i < n; i++) { const e = dir(spin + i / n * 6.28319); box(mat, c.clone().addScaledVector(e, R + r * (.6 + tooth * .5)), [e, w.clone().cross(e), w], [r * tooth * .75, R * 3.1416 / n * tw * 2, r * flat * .95], { heat, bias: bias + .03 }); }
    for (let i = 0; i < sp; i++) { const e = dir(spin + (i + .5) / sp * 6.28319); box(mat, c.clone().addScaledVector(e, R * .6), [e, w.clone().cross(e), w], [R * .38, r * .55, r * .5], { heat, bias: bias - .06 }); } if (hub) lathe(mat, c, axis, [[R * hub, -r * .6], [R * hub, r * .7], [R * hub * .6, r * 1.1], [0, r * 1.1]], { up, nv: 24, heat, bias }); }
  /** łańcuch po punktach (Vector3): ogniwa na przemian płasko i bokiem */
  function chain(mat, T, r = .05, w = .10) { for (let j = 0; j < T.length - 1; j++) { const a = T[j], b = T[j + 1], d = b.clone().sub(a), l = d.length(), c = a.clone().add(b).multiplyScalar(.5), e = d.clone().normalize(), n = V(0, 0, 1).cross(e).normalize(), pt = []; for (let i = 0; i <= 12; i++) { const h = i / 12 * 6.28319, x = Math.cos(h) * (j % 2 ? .02 : w), y = Math.sin(h) * l * .62; pt.push([...c.clone().addScaledVector(n, x).addScaledVector(e, y).add(V(0, 0, (j % 2 ? .05 + Math.cos(h) * w : 0))).toArray(), r]); } tube(mat, pt, { nu: 26, nv: 7 }); } }
  const rivet = (mat, c, r = .055, o = {}) => rock(mat, c, [r, r, r], { detail: 1, jit: 0, ...o });
  const rivets = (mat, c, axis, R, n, r = .055, o = {}) => { const [u, v] = basis(axis, o.up); for (let i = 0; i < n; i++) { const a = (i + (o.off ?? .5)) / n * 6.28319; rivet(mat, c.clone().addScaledVector(u, Math.cos(a) * R).addScaledVector(v, Math.sin(a) * R), r, o); } };
  return { L, ribbon, gear, chain, group, abs, free, where, isHeld: () => held > 0, lathe, tube, torus, rock, slab, plate, box, rivet, rivets, rnd };
}
