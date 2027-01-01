// Wspólne bryły klasy ecto: rura o zmiennej grubości, kula, tarcza obrotowa. Materiał = b[0], część = b[1] (układ figur bossów).
import * as THREE from 'three';
const V = (a) => new THREE.Vector3(...a);
export const cz = (g, mat, nr) => { g = g.index ? g.toNonIndexed() : g; const pos = g.attributes.position.array; return { pos, idx: null, a: new Float32Array(pos.length / 3 * 4), b: [mat, nr, 0, 0] }; };
/** P(u), R(u), u 0…1; końce zaokrąglone na odcinku `tep`; ref – kierunek, którego oś nigdy nie jest równoległa */
export const rura = (P, R, { nu = 44, nv = 18, ref = [0, 0, 1], tep = .06 } = {}) => { const pts = [], id = [], rf = V(ref);
  for (let i = 0; i <= nu; i++) { const u = i / nu, c = V(P(u)), T = V(P(Math.min(1, u + .004))).sub(V(P(Math.max(0, u - .004)))).normalize(), N = new THREE.Vector3().crossVectors(T, rf).normalize(), B = new THREE.Vector3().crossVectors(T, N);
    const e = Math.min(1, Math.min(u, 1 - u) / tep), r = R(u) * Math.sqrt(Math.max(.0004, 1 - (1 - e) ** 2));
    for (let j = 0; j < nv; j++) { const f = j / nv * 2 * Math.PI; pts.push(c.x + (N.x * Math.cos(f) + B.x * Math.sin(f)) * r, c.y + (N.y * Math.cos(f) + B.y * Math.sin(f)) * r, c.z + (N.z * Math.cos(f) + B.z * Math.sin(f)) * r); } }
  for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const a = i * nv + j, b = i * nv + (j + 1) % nv; id.push(a, a + nv, b, b, a + nv, b + nv); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3)); g.setIndex(id); return g; };
export const kula = (r, at, sk = [1, 1, 1]) => new THREE.SphereGeometry(r, 26, 18).scale(...sk).translate(...at);
/** bryła obrotowa wokół osi x: [[x, r], …] */
export const toczona = (p) => new THREE.LatheGeometry(p.map(([x, r]) => new THREE.Vector2(r, x)), 40).rotateZ(-Math.PI / 2);
export const NIC = 999;
