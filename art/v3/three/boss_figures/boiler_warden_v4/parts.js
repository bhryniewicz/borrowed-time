// Klocki widma: płaty materii (ribbon), kości (bone), toczone bryły latarni i maszynerii (lathe, hoop), koła (ringp, gear), bryłki. Każdy wierzchołek niesie układ własny płata
// (u, v, s, q) – strzępienie i farba są do niego przyklejone, więc nie „pływają” w ruchu. Jednostka = 32 px taśmy, podłoga y = 0.
import * as THREE from 'three';
export const M = { cloth: 1, cape: 2, back: 3, void: 4, bone: 5, steel: 6, silver: 7, glow: 8, orb: 9, glass: 10, dark: 11, mist: 12, core: 13, dial: 14 };
export const lerp = (a, b, t) => a + (b - a) * t;
const cr = (a, b, c, d, t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
/** punkt gładkiej krzywej; P = [[...]], u 0..1 */
export function at(P, u) { const f = Math.min(u, .99999) * (P.length - 1), i = Math.floor(f), t = f - i, g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return P[i].map((_, j) => cr(g(i - 1)[j], g(i)[j], g(i + 1)[j], g(i + 2)[j], t)); }
export function make() {
  const L = []; let part = 0, kept = 0; const keep = (x) => { kept = x; };                      // keep(1): metal, który nie rozwiewa się ani nie rwie (latarnia, koło zaworu)
  // miękka granica kadru: końce strzępów i palców uginają się przed lewym brzegiem zamiast się uciąć
  const soft = (x) => x < -8.1 && x > -40 ? -8.1 - 1.15 * (1 - Math.exp((x + 8.1) / 1.15)) : x;
  const push = (pos, idx, a, mat, { seed = 0, tear = 0 } = {}) => { part++; if (kept && tear < 0) tear = 0; const n = pos.length / 3, b = new Float32Array(n * 4); for (let i = 0; i < n; i++) b.set([mat, part, seed, tear], i * 4); L.push({ pos: new Float32Array(pos), idx, a: new Float32Array(a), b }); };
  /** płat materii: P = [x, y, z, szer. lewa, szer. prawa]; bulge – wypukłość, folds/fold – fałdy, wave(u,v)->[dx,dy,dz] – ruch */
  function ribbon(mat, P, { bulge = .35, folds = 3, fold = .08, seed = 0, tear = 0, wave, nu = 90, nv = 40 } = {}) {
    const pos = [], a = [], idx = []; let s = 0, pr = null, wm = Math.max(...P.map((p) => p[3] + p[4])) / 2;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l;
      if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c;
      for (let j = 0; j <= nv; j++) { const v = j / nv * 2 - 1, w = v < 0 ? Math.max(.01, c[3]) : Math.max(.01, c[4]);
        // ty<0 (w dół): „lewa” strona = mniejsze x
        const nx = -ty, ny = tx, f = fold * Math.min(1, .25 + u * 1.4), sk = v * folds * 3.1416 + seed * 2.1 + Math.sin(u * 4 + seed) * .8;
        let x = c[0] + nx * v * w, y = c[1] + ny * v * w, z = c[2] + bulge * Math.sqrt(Math.max(0, 1 - v * v * .96)) + f * 1.0 * (Math.sin(sk * .55) + .2 * Math.sin(sk * 1.7 + 1 + u * 3));
        if (wave) { const d = wave(u, v); x += d[0]; y += d[1]; z += d[2] || 0; }
        pos.push(soft(x), y, z); a.push(u, v, s, v * wm); } }
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; idx.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); }
    push(pos, idx, a, mat, { seed, tear }); }
  /** kość / pręt / rurka: P = [x, y, z, r]; knuckle – zgrubienia przy punktach */
  function bone(mat, P, { knuckle = 0, seed = 0, tear = 0, nu = 0, nv = 14 } = {}) { nu ||= (P.length - 1) * 12; const pos = [], a = [], idx = []; let s = 0, pr = null;
    for (let i = 0; i <= nu; i++) { const u = i / nu, c = at(P, u), c2 = at(P, Math.min(1, u + .01)), c1 = at(P, Math.max(0, u - .01)); let tx = c2[0] - c1[0], ty = c2[1] - c1[1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l;
      if (pr) s += Math.hypot(c[0] - pr[0], c[1] - pr[1]); pr = c; const fk = u * (P.length - 1), dk = Math.abs(fk - Math.round(fk)), inner = Math.round(fk) > 0 && Math.round(fk) < P.length - 1;
      const r = Math.max(.012, c[3]) * (1 + (inner ? knuckle * Math.exp(-dk * dk * 40) : 0));
      for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319; pos.push(soft(c[0] - ty * Math.cos(h) * r), c[1] + tx * Math.cos(h) * r, c[2] + Math.sin(h) * r); a.push(u, Math.cos(h), s, Math.cos(h) * r); } }
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; idx.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); }
    push(pos, idx, a, mat, { seed, tear }); }
  /** kształt wycięty z blachy (three.Shape) ustawiony w c, obrót rz w płaszczyźnie, ry – z płaszczyzny */
  function plate(mat, shape, c, { rz = 0, ry = 0, rx = 0, th = .08, bev = .03, seed = 0, tear = 0, k = 1 } = {}) { const g = new THREE.ExtrudeGeometry(shape, { depth: th, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelSegments: 1, curveSegments: 28 });
    const o = [...g.attributes.position.array]; g.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3(...c), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'XYZ')), new THREE.Vector3(k, k, 1)));
    const pos = [...g.attributes.position.array], a = []; for (let i = 0; i < o.length; i += 3) a.push(0, 0, o[i], o[i + 1]); push(pos, null, a, mat, { seed, tear }); }
  const circ = (R, x = 0, y = 0) => { const h = new THREE.Path(); h.absarc(x, y, R, 0, 6.28319, true); return h; };
  /** pełne koło zębate z ramionami */
  function gear(mat, c, R, { teeth = 10, spokes = 4, hub = .20, rim = .76, th = .1, ...o } = {}) { const S = new THREE.Shape(), n = teeth; for (let i = 0; i < n; i++) for (const [f, r] of [[-.27, .84], [-.20, 1.04], [.20, 1.04], [.27, .84]]) { const h = (i + f) / n * 6.28319; S[i || f > -.27 ? 'lineTo' : 'moveTo'](Math.cos(h) * R * r, Math.sin(h) * R * r); } S.closePath();
    for (let i = 0; i < spokes; i++) { const p = new THREE.Path(), w = 6.28319 / spokes, a0 = i * w + .17, a1 = (i + 1) * w - .17; p.absarc(0, 0, R * rim * .92, a0, a1, false); p.absarc(0, 0, R * (hub + .12), a1 - .16, a0 + .16, true); p.closePath(); S.holes.push(p); }
    S.holes.push(circ(R * hub * .45)); plate(mat, S, c, { th, ...o }); }
  /** odłamany łuk koła zębatego: kąty a0..a1 (rad), końce się zwężają */
  function arc(mat, c, R, a0, a1, { w = .22, teeth = 0, th = .08, ...o } = {}) { const S = new THREE.Shape(), n = 90, out = [], inn = []; for (let i = 0; i <= n; i++) { const u = i / n, h = lerp(a0, a1, u), e = Math.min(1, Math.min(u * 5 + .1, (1 - u) * 3.2 + .04)), k = teeth && ((h * teeth / 6.28319 % 1) + 1) % 1 < .42 ? .15 : 0; out.push([Math.cos(h) * (R + w * .5 * e + k * e), Math.sin(h) * (R + w * .5 * e + k * e)]); inn.push([Math.cos(h) * (R - w * .5 * e), Math.sin(h) * (R - w * .5 * e)]); }
    [...out, ...inn.reverse()].forEach((p, i) => S[i ? 'lineTo' : 'moveTo'](...p)); S.closePath(); plate(mat, S, c, { th, bev: .02, ...o }); }
  function ringp(mat, c, R, r, o = {}) { const pts = (q, d) => Array.from({ length: 72 }, (_, i) => new THREE.Vector2(Math.cos(d * i / 72 * 6.28319) * q, Math.sin(d * i / 72 * 6.28319) * q)), S = new THREE.Shape(pts(R, 1)); if (r > 0) S.holes.push(new THREE.Path(pts(r, -1))); plate(mat, S, c, o); }
  function poly(mat, pts, c, o = {}) { const S = new THREE.Shape(); pts.forEach((p, i) => S[i ? 'lineTo' : 'moveTo'](...p)); S.closePath(); plate(mat, S, c, o); }
  function ball(mat, c, r, { seed = 0, tear = -1 } = {}) { const g = new THREE.SphereGeometry(1, 40, 28), o = g.attributes.position.array, pos = [], a = []; for (let i = 0; i < o.length; i += 3) { pos.push(c[0] + o[i] * r[0], c[1] + o[i + 1] * r[1], c[2] + o[i + 2] * r[2]); a.push(0, 0, o[i] * r[0], o[i + 1] * r[1]); } push(pos, [...g.index.array], a, mat, { seed, tear }); }
  /** bryła toczona: prof = [[y w dół osi, promień]], xf(x, y) -> [X, Y]; look – spojrzenie z góry (elipsy), z – głębia osi */
  function lathe(mat, prof, xf, z = 0, { look = .2, seed = 0, tear = -1, nv = 36 } = {}) { const pos = [], a = [], idx = [], n = prof.length;
    prof.forEach(([y, r]) => { for (let j = 0; j <= nv; j++) { const h = j / nv * 6.28319, x = Math.cos(h) * r, d = Math.sin(h) * r; pos.push(...xf(x, y + d * look), z + d); a.push(0, 0, x, y); } });
    for (let i = 0; i < n - 1; i++) for (let j = 0; j < nv; j++) { const k = i * (nv + 1) + j; idx.push(k, k + 1, k + nv + 1, k + 1, k + nv + 2, k + nv + 1); } push(pos, idx, a, mat, { seed, tear }); }
  /** obręcz wokół osi (torus w perspektywie): promień R, grubość r */
  function hoop(mat, y, R, r, xf, z = 0, { look = .2, seed = 0, tear = -1 } = {}) { const pos = [], a = [], idx = [], N = 56, K = 10;
    for (let i = 0; i <= N; i++) for (let j = 0; j <= K; j++) { const h = i / N * 6.28319, g = j / K * 6.28319, q = R + Math.cos(g) * r, d = Math.sin(h) * q; pos.push(...xf(Math.cos(h) * q, y + d * look + Math.sin(g) * r), z + d); a.push(0, 0, Math.cos(h) * q, y + Math.sin(g) * r); }
    for (let i = 0; i < N; i++) for (let j = 0; j < K; j++) { const k = i * (K + 1) + j; idx.push(k, k + 1, k + K + 1, k + 1, k + K + 2, k + K + 1); } push(pos, idx, a, mat, { seed, tear }); }
  return { L, keep, lathe, hoop, ribbon, bone, plate, gear, arc, ringp, poly, ball };
}
