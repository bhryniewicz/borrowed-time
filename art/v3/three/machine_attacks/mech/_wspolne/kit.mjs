// Klasa „mech” (średniowieczna): małe bryły ataków. kit() → { L, add(geometria, materiał, pos, rot, skala, widać) }; 32 px kadru = 1 jednostka, y w górę, kamera wzdłuż -z.
// Część ukryta (widać = false albo skala 0) zostaje na liście jako punkt – bufory.mjs chce tej samej liczby części w każdej klatce.
// Materiały (grupy w mat.json, pisze je mat.py): patrz M.
import * as THREE from 'three';
export const M = { iron: 1, steel: 2, bordo: 3, horn: 4, salt: 5, bronze: 6, stone: 7, dust: 8 };
export { THREE };
export const rnd = (n) => { const x = Math.sin(n * 127.1 + 11.7) * 43758.5453; return x - Math.floor(x); };
export const lerp = (a, b, u) => a + (b - a) * u, cl = (x) => Math.max(0, Math.min(1, x)), ease = (x) => 1 - (1 - cl(x)) ** 3;
const plain = (g) => { const o = g.index ? g.toNonIndexed() : g.clone(); return o; };
/** gruda: kula z `n` podziałami, wierzchołki ruszone losem od położenia (bez szpar) */
export const rock = (seed, jit = .22, n = 1, box = false) => { const g = plain(box ? new THREE.BoxGeometry(1.5, 1.5, 1.5, 2, 2, 2) : new THREE.IcosahedronGeometry(1, n)), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const k = Math.round(p.getX(i) * 50) * 3 + Math.round(p.getY(i) * 50) * 7 + Math.round(p.getZ(i) * 50) * 13 + seed * 31, s = 1 + (rnd(k) - .5) * 2 * jit; p.setXYZ(i, p.getX(i) * s, p.getY(i) * s, p.getZ(i) * (1 + (rnd(k + 5) - .5) * 2 * jit)); } g.deleteAttribute('normal'); return g; };
/** wygięty róg / kieł: kolejne pierścienie od grubego końca do szpica */
export const horn = (len, r, bend, sides = 7, seg = 7) => { const P = []; const ring = (i) => { const u = i / seg, a = bend * u, R = bend ? len / bend : 0, c = bend ? [R * (1 - Math.cos(a)), R * Math.sin(a)] : [0, len * u], q = r * (1 - u) ** .8; return Array.from({ length: sides }, (_, k) => { const t = k / sides * 2 * Math.PI, d = Math.cos(t) * q; return [c[0] + d * Math.cos(a), c[1] - d * Math.sin(a), Math.sin(t) * q]; }); };
  for (let i = 0; i < seg; i++) { const A = ring(i), B = ring(i + 1); for (let k = 0; k < sides; k++) { const n = (k + 1) % sides; P.push(...A[k], ...B[k], ...B[n], ...A[k], ...B[n], ...A[n]); } } const C = ring(0); for (let k = 1; k < sides - 1; k++) P.push(...C[0], ...C[k], ...C[k + 1]);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(P), 3)); return g; };
/** płaski kształt z punktów [x, y] o grubości d, środek w z = 0 */
export const plate = (pts, d = .14, bevel = .05) => { const g = new THREE.ExtrudeGeometry(new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y))), { depth: d, bevelEnabled: bevel > 0, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 1, curveSegments: 12 }); g.translate(0, 0, -d / 2); return g; };
export function kit() { const L = [], top = [new THREE.Matrix4()];
  const mat = (p, r = [0, 0, 0], s = 1) => new THREE.Matrix4().compose(new THREE.Vector3(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r, 'ZYX')), new THREE.Vector3(...(Array.isArray(s) ? s : [s, s, s])));
  const group = (p, r, s, fn) => { top.push(top.at(-1).clone().multiply(mat(p, r, s))); fn(); top.pop(); };
  const add = (geo, m, p = [0, 0, 0], r, s = 1, on = true) => { const g = plain(geo), n = g.attributes.position.count; if (on && s !== 0) g.applyMatrix4(top.at(-1).clone().multiply(mat(p, r, s))); else g.attributes.position.array.fill(0);
    L.push({ pos: new Float32Array(g.attributes.position.array), idx: null, a: new Float32Array(n * 4), b: [m, L.length + 1, 0, 0] }); };
  return { L, add, group }; }
