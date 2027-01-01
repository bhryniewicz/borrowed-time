// Wspólne bryły klasy `seal` (lak, papier, żelazo). Układ jak w boss_figures/_mat: 32 px = 1 jednostka, widz na +z.
// Scena zbiera części w stałej kolejności; `dodaj(geo, materiał, macierz…)` nakłada macierze od pierwszej (najbliższej bryle).
import * as THREE from 'three';
export { THREE };
const M = THREE.Matrix4;
export const T = (x = 0, y = 0, z = 0) => new M().makeTranslation(x, y, z), RX = (a) => new M().makeRotationX(a), RY = (a) => new M().makeRotationY(a), RZ = (a) => new M().makeRotationZ(a);
export const K = (x, y = x, z = x) => new M().makeScale(...[x, y, z].map((v) => Math.abs(v) < 1e-5 ? 1e-5 : v));
export class Scena {
  constructor() { this.L = []; }
  dodaj(geo, mat, ...ms) {
    const g = geo.index ? geo.toNonIndexed() : geo.clone(); for (const m of ms) g.applyMatrix4(m);
    const pos = new Float32Array(g.attributes.position.array), nr = this.L.length + 1;
    this.L.push({ pos, nrm: new Float32Array(g.attributes.normal.array), idx: null, a: new Float32Array(pos.length / 3 * 4), b: [mat, nr, 0, 0] }); return this;
  }
}
export const toczony = (p, n = 48) => new THREE.LatheGeometry(p.map(([x, y]) => new THREE.Vector2(x, y)), n);
export const walec = (r, h, n = 40) => new THREE.CylinderGeometry(r, r, h, n);
export const klocek = (x, y, z) => new THREE.BoxGeometry(x, y, z);
/** Klocek o zaokrąglonych narożach w planie x–y i miękkiej krawędzi. */
export const plytka = (x, y, z, r = .1, f = .04) => { const s = new THREE.Shape(), a = x / 2 - f, b = y / 2 - f; s.moveTo(-a + r, -b); s.lineTo(a - r, -b); s.quadraticCurveTo(a, -b, a, -b + r); s.lineTo(a, b - r); s.quadraticCurveTo(a, b, a - r, b); s.lineTo(-a + r, b); s.quadraticCurveTo(-a, b, -a, b - r); s.lineTo(-a, -b + r); s.quadraticCurveTo(-a, -b, -a + r, -b);
  const g = new THREE.ExtrudeGeometry(s, { depth: Math.max(z - 2 * f, .001), bevelEnabled: true, bevelSize: f, bevelThickness: f, bevelSegments: 2, curveSegments: 6 }); g.translate(0, 0, -z / 2 + f); return g; };
/** Kropla laku leżąca w płaszczyźnie x–z: nierówny brzeg, gruby wałek, wgłębione pole. `r` promień, `h` grubość. */
export function lak(r, h, faza = 0) {
  const n = 64, prof = [[0, .55], [.62, .55], [.70, .98], [.80, 1.12], [.91, .95], [.985, .5], [1, 0]], R = (f) => 1 + .055 * Math.sin(3 * f + 1 + faza) + .045 * Math.sin(5 * f + 2.1 + faza) + .03 * Math.sin(8 * f + faza);
  const p = [], ix = []; prof.forEach(([q, y]) => { for (let i = 0; i < n; i++) { const f = i / n * 2 * Math.PI, k = r * q * (1 + (R(f) - 1) * q * q); p.push(Math.cos(f) * k, y * h, Math.sin(f) * k); } });
  for (let j = 0; j < prof.length - 1; j++) for (let i = 0; i < n; i++) { const a = j * n + i, b = j * n + (i + 1) % n; ix.push(a, b, a + n, b, b + n, a + n); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setIndex(ix); g.computeVertexNormals(); return g;
}
/** Znak klasy (koło z krzyżem) leżący w x–z na wysokości y; dokłada 3 części o materiale `mat`. */
export function znak(S, mat, r, y, gruby, ...ms) {
  S.dodaj(new THREE.TorusGeometry(r, gruby, 10, 48), mat, RX(Math.PI / 2), K(1, .7, 1), T(0, y, 0), ...ms);
  S.dodaj(klocek(r * 2, gruby * 1.3, gruby * 2), mat, T(0, y, 0), ...ms); S.dodaj(klocek(gruby * 2, gruby * 1.3, r * 2), mat, T(0, y, 0), ...ms);
}
