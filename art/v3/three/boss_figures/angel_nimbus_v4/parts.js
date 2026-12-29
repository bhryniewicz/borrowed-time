// Klocki anioła NIMB: płaty materii (ribbon), pręty (bone), blachy i koła zębate (plate, gear, cog), lotki (feather), kryształ (gem), ogniwa (link), iskry (zig).
// Każdy wierzchołek niesie układ własny części (u, v, s, q) – strzępienie i farba są do niego przyklejone. Jednostka = 32 px taśmy, posadzka y = 0, z do widza.
import * as THREE from 'three';
export const M = { cloth: 1, cape: 2, back: 3, void: 4, skin: 5, steel: 6, silver: 7, glow: 8, feather: 9, covert: 10, dark: 11, mist: 12, core: 13, bronze: 14, face: 15, deep: 16 };
export const lerp = (a, b, t) => a + (b - a) * t;
const TAU = 6.28319, cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
export function at(P, u) { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f), t = f - i, g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return P[i].map((_, j) => cr(g(i - 1)[j], g(i)[j], g(i + 1)[j], g(i + 2)[j], t)); }
const quads = (nu, nv, skip = -1) => { const o = []; for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) if (j !== skip) { const k = i * (nv + 1) + j; o.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } return o; };
export function make() {
  const L = [], env = { floor: null }; let part = 0, xf = null;
  /** within(m, fn): części z fn przesunięte macierzą m (np. odłamane skrzydło) */
  const within = (m, fn) => { const k = xf; xf = m; fn(); xf = k; };
  const push = (pos, idx, a, mat, { seed = 0, tear = 0 } = {}) => { part++; const n = pos.length / 3; if (xf) { const v = new THREE.Vector3(); for (let i = 0; i < n; i++) { v.fromArray(pos, i * 3).applyMatrix4(xf).toArray(pos, i * 3); } }
    if (env.floor !== null) for (let i = 1; i < pos.length; i += 3) if (pos[i] < env.floor && pos[i - 1] < 60) pos[i] = env.floor + Math.max(-.85, (pos[i] - env.floor) * .16);   // śmierć: co sięga posadzki, kładzie się na niej
    L.push({ pos: new Float32Array(pos), idx, a: new Float32Array(a), b: new Float32Array([mat, part, seed, tear]) }); };
  /** płat materii: P = [x, y, z, szer. lewa, szer. prawa] */
  function ribbon(mat, P, { bulge = .35, folds = 3, fold = .08, seed = 0, tear = 0, wave, nu = 90, nv = 40 } = {}) {
    const pos = [], a = []; let s = 0, pr = null; const wm = Math.max(...P.map((p) => p[3] + p[4])) / 2;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l;
      if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c;
      for (let j = 0; j <= nv; j++) { const v = j / nv * 2 - 1, w = v < 0 ? Math.max(.01, c[3]) : Math.max(.01, c[4]);
        const nx = -ty, ny = tx, f = fold * Math.min(1, .25 + u * 1.4), sk = v * folds * 3.1416 + seed * 2.1 + Math.sin(u * 4 + seed) * .8;
        let x = c[0] + nx * v * w, y = c[1] + ny * v * w, z = c[2] + bulge * Math.sqrt(Math.max(0, 1 - v * v * .96)) + f * (Math.sin(sk * .55) + .2 * Math.sin(sk * 1.7 + 1 + u * 3));
        if (wave) { const d = wave(u, v); x += d[0]; y += d[1]; z += d[2] || 0; }
        pos.push(x, y, z); a.push(u, v, s, v * wm); } }
    push(pos, quads(nu, nv), a, mat, { seed, tear }); }
  /** pręt / rura: P = [x, y, z, r] */
  function bone(mat, P, { knuckle = 0, seed = 0, tear = -1, nu = 0, nv = 14 } = {}) { nu ||= (P.length - 1) * 12; const pos = [], a = []; let s = 0, pr = null;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l;
      if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c; const fk = u * (P.length - 1), dk = Math.abs(fk - Math.round(fk)), inner = Math.round(fk) > 0 && Math.round(fk) < P.length - 1;
      const r = Math.max(.012, c[3]) * (1 + (inner ? knuckle * Math.exp(-dk * dk * 40) : 0));
      for (let j = 0; j <= nv; j++) { const h = j / nv * TAU; pos.push(c[0] - ty * Math.cos(h) * r, c[1] + tx * Math.cos(h) * r, c[2] + Math.sin(h) * r); a.push(u, Math.cos(h), s, Math.cos(h) * r); } }
    push(pos, quads(nu, nv), a, mat, { seed, tear }); }
  /** kształt z blachy (three.Shape) w c, obrót rz w płaszczyźnie, ry/rx z płaszczyzny */
  function plate(mat, shape, c, { rz = 0, ry = 0, rx = 0, th = .08, bev = .04, seed = 0, tear = -1 } = {}) { const g = new THREE.ExtrudeGeometry(shape, { depth: th, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelSegments: 1, curveSegments: 28 });
    const o = [...g.attributes.position.array]; g.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3(...c), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'XYZ')), new THREE.Vector3(1, 1, 1)));
    const pos = [...g.attributes.position.array], a = []; for (let i = 0; i < o.length; i += 3) a.push(0, 0, o[i], o[i + 1]); push(pos, null, a, mat, { seed, tear }); }
  /** koło zębate: teeth zębów o wysokości tooth (część R) i szerokości duty; rim – wewnętrzny promień wieńca, spokes ramion, hub piasta */
  function gear(mat, c, R, { teeth = 10, spokes = 4, hub = .22, rim = .7, tooth = .2, duty = .5, sw = .13, ...o } = {}) { const S = new THREE.Shape(), n = teeth, b = duty / 2, r0 = 1 - tooth; let first = true;
    if (!n) { S.absarc(0, 0, R, 0, TAU, false); } for (let i = 0; i < n; i++) for (const [f, r] of [[-b - .05, r0], [-b, 1], [b, 1], [b + .05, r0]]) { const h = (i + f) / n * TAU; S[first ? 'moveTo' : 'lineTo'](Math.cos(h) * R * r, Math.sin(h) * R * r); first = false; if (f > b) for (let k = 1; k < 4; k++) { const g = (i + f + (1 - duty - .1) * k / 4) / n * TAU; S.lineTo(Math.cos(g) * R * r0, Math.sin(g) * R * r0); } } if (n) S.closePath();
    const ri = R * rim, rh = R * hub; if (!spokes) { const p = new THREE.Path(); p.absarc(0, 0, ri, 0, TAU, true); S.holes.push(p); }
    for (let i = 0; i < spokes; i++) { const p = new THREE.Path(), w = TAU / spokes, a0 = i * w, a1 = a0 + w, d0 = Math.asin(Math.min(.9, sw * R / ri)), d1 = Math.asin(Math.min(.9, sw * R / rh * .8)); p.absarc(0, 0, ri, a0 + d0, a1 - d0, false); p.absarc(0, 0, rh, a1 - Math.min(d1, w * .45), a0 + Math.min(d1, w * .45), true); p.closePath(); S.holes.push(p); }
    plate(mat, S, c, o); }
  function poly(mat, pts, c, o = {}) { const S = new THREE.Shape(); pts.forEach((p, i) => S[i ? 'lineTo' : 'moveTo'](...p)); S.closePath(); plate(mat, S, c, o); }
  function ball(mat, c, r, { seed = 0, tear = -1 } = {}) { const g = new THREE.SphereGeometry(1, 40, 28), o = g.attributes.position.array, pos = [], a = []; for (let i = 0; i < o.length; i += 3) { pos.push(c[0] + o[i] * r[0], c[1] + o[i + 1] * r[1], c[2] + o[i + 2] * r[2]); a.push(0, 0, o[i] * r[0], o[i + 1] * r[1]); } push(pos, [...g.index.array], a, mat, { seed, tear }); }
  /** lotka: P = oś [x, y, z], w – półszerokość, open 0..1 – obrót wokół własnej osi (1 = płaska do widza), zęby na brzegu i schodkowy szpic; grzbiet dzieli ją na dwie płaskie ścianki */
  function feather(mat, P, w, { open = 1, side = 1, notch = .2, n = 5, seed = 0, tip = .13, tear = -1, ridge = .10 } = {}) { const pos = [], a = [], nu = 72, V = [-1, -.5, 0, 0, .5, 1]; let s = 0, pr = null;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l; if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c;
      const g = Math.min(1, .45 + u * 2.2), e = (u - (1 - tip)) / tip, prof = e > 0 ? (e < .35 ? .62 : .62 * (1 - (e - .35) / .65)) : 1;
      V.forEach((v, j) => { const f = ((u * n + seed * .37 + (v < 0 ? .5 : 0)) % 1 + 1) % 1, cutw = Math.abs(v) === 1 && u > .25 && e < 0 && f < .26 ? 1 - notch * (v * side > 0 ? 1 : .55) : 1, W = Math.max(.008, w * g * prof * cutw), k = v * W;
        pos.push(c[0] - ty * k * open, c[1] + tx * k * open, c[2] + ridge * (1 - Math.abs(v)) * Math.min(1, prof * 1.2) + k * (1 - open) * .5 * side); a.push(u, j === 2 ? -.001 : j === 3 ? .001 : v, s, k); }); }
    push(pos, quads(nu, 5, 2), a, mat, { seed, tear }); }
  /** kryształ: gwiazda o ramionach r = [góra, prawo, dół, lewo], ścianki płaskie */
  function gem(mat, c, r, { k = .30, d = .3, rz = 0, tear = 0 } = {}) { const pos = [], a = [], R = []; for (let i = 0; i < 8; i++) { const h = Math.PI / 2 - i * Math.PI / 4 + rz, q = i % 2 ? k * (r[(i - 1) / 2] + r[((i + 1) / 2) % 4]) / 1.6 : r[i / 2]; R.push([c[0] + Math.cos(h) * q, c[1] + Math.sin(h) * q, c[2]]); }
    for (let i = 0; i < 8; i++) for (const p of [[c[0], c[1], c[2] + d], R[(i + 1) % 8], R[i]]) { pos.push(...p); a.push(0, 0, p[0] - c[0], p[1] - c[1]); } push(pos, null, a, mat, { tear }); }
  /** zygzak iskry: pts = [x, y], w – półszerokość */
  function zig(mat, pts, z, w, o = {}) { const pos = [], a = [], n = pts.length; pts.forEach((p, i) => { const A = pts[Math.max(0, i - 1)], B = pts[Math.min(n - 1, i + 1)], l = Math.hypot(B[0] - A[0], B[1] - A[1]) || 1, nx = -(B[1] - A[1]) / l, ny = (B[0] - A[0]) / l, k = w * (1 - .75 * i / (n - 1)); pos.push(p[0] + nx * k, p[1] + ny * k, z, p[0] - nx * k, p[1] - ny * k, z); a.push(i / n, -1, 0, 0, i / n, 1, 0, 0); }); const idx = []; for (let i = 0; i < n - 1; i++) idx.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2); push(pos, idx, a, mat, { tear: 0 }); }
  return { L, env, within, ribbon, bone, plate, gear, poly, ball, feather, gem, zig };
}
