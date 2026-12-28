// Znaki wydrukowane w polach na pieczątkę (PaperSignField): „wszystko albo nic” – A moneta w locie z dwiema stronami,
// B szalki; „biorę” – dłoń z monetami; „płacę” – pióro i parafka. Bryły to podmalówka – tusz nakłada pack.py.
// 1 jednostka = 1 px znaku 200×140, środek (0, 0), y w górę.
import * as THREE from 'three';
import { solids } from '/alembic_distill/solids.js';

const W = 200, H = 140;
const { mesh, shoot } = solids(W, H, 8);
const V2 = ([x, y]) => new THREE.Vector2(x, y);
const P = (pts, holes = []) => { const s = new THREE.Shape(pts.map(V2)); holes.forEach((h) => s.holes.push(new THREE.Path(h.map(V2)))); return s; };
const arc = (x, y, rx, ry = rx, a0 = 0, a1 = 360, n = 48) => Array.from({ length: n + 1 }, (_, i) => {
  const a = (a0 + (a1 - a0) * i / n) * Math.PI / 180; return [x + Math.cos(a) * rx, y + Math.sin(a) * ry]; });
function plate(id, shape, z, depth, bevel = 0) {
  const m = mesh(new THREE.ExtrudeGeometry(shape, { depth, curveSegments: 40, bevelEnabled: bevel > 0, bevelThickness: bevel,
    bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 4 }), id);
  m.position.z = z;
  return m;
}
/** Wstęga przez gładką linię środkową o zmiennej połowie grubości. */
function band(id, pts, half, z, depth = 2, bevel = 0, n = 80) {
  const c = new THREE.CatmullRomCurve3(pts.map(([x, y]) => new THREE.Vector3(x, y, 0)), false, 'centripetal'), L = [], R = [];
  for (let i = 0; i <= n; i++) {
    const t = i / n, o = c.getPointAt(t), d = c.getTangentAt(t), h = half(t);
    L.push([o.x - d.y * h, o.y + d.x * h]); R.push([o.x + d.y * h, o.y - d.x * h]);
  }
  return plate(id, P([...L, ...R.reverse()]), z, depth, bevel);
}
const cap = (id, a, b, r, z) => { // palec: kapsuła między punktami
  const d = new THREE.Vector2(b[0] - a[0], b[1] - a[1]), m = mesh(new THREE.CapsuleGeometry(r, d.length(), 12, 24), id);
  m.position.set((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z); m.rotation.z = Math.atan2(d.y, d.x) - Math.PI / 2;
  return m;
};
/** Moneta leżąca (widok lekko z góry): boczek 2, lico 1. */
function coin(g, x, y, z, r = 17, h = 6) {
  const m = mesh(new THREE.CylinderGeometry(r, r, h, 48), 2), t = mesh(new THREE.CylinderGeometry(r - .2, r - .2, .8, 48), 1), c = new THREE.Group();
  t.position.y = h / 2 + .4; c.add(m, t); c.position.set(x, y, z); c.rotation.x = .42; g.add(c);
}

const CROWN = [[-17, -11], [-22, 13], [-10, 3], [0, 19], [10, 3], [22, 13], [17, -11]];
const DEMON = [[0, -25], [-6, -22], [-9, -12], [-16, -5], [-17, 5], [-23, 10], [-28, 20], [-27, 34], [-21, 24], [-13, 17], [-6, 13], [0, 15],
  [6, 13], [13, 17], [21, 24], [27, 34], [28, 20], [23, 10], [17, 5], [16, -5], [9, -12], [6, -22]];
const EYE = [[-14, 5], [-3, -1], [-5, -6], [-12, -3]];
const at = (pts, x, y, k = 1, a = 0) => pts.map(([u, v]) => [x + k * (u * Math.cos(a) - v * Math.sin(a)), y + k * (u * Math.sin(a) + v * Math.cos(a))]);

function toss() {
  const g = new THREE.Group(), c = new THREE.Group(), r = 56, lean = -.42;
  c.add(plate(2, P(arc(0, 0, r)), -9, 9, 0));
  const cut = 78; // kąt linii podziału
  c.add(plate(1, P(arc(0, 0, r - 3.5, r - 3.5, cut, cut + 180)), .4, 1));            // strona korony – papier
  c.add(plate(3, P(arc(0, 0, r - 3.5, r - 3.5, cut - 180, cut)), .4, 1));            // strona demona – tusz
  c.add(plate(4, P(at(CROWN, -26, 8, .92)), 2, 1), plate(4, P(at([[-17, -19], [-17, -14], [17, -14], [17, -19]], -26, 8, .92)), 2, 1));
  c.add(plate(5, P(at(DEMON, 25, -5, .8), [at(EYE, 25, -5, .8), at(EYE.map(([u, v]) => [-u, v]), 25, -5, .8)]), 2, 1));
  c.rotation.set(-.28, .42, lean * .35, 'XYZ');
  g.add(c);
  // ślad obrotu: po dwa łuki z obu stron
  for (const s of [0, 180]) {
    g.add(band(4, arc(0, 0, 74, 60, s + 18, s + 62, 10), (t) => 2.6 * Math.sin(Math.PI * Math.min(1, .12 + t)) + .5, 0));
    g.add(band(4, arc(0, 0, 88, 66, s + 24, s + 48, 10), (t) => 2.2 * Math.sin(Math.PI * Math.min(1, .12 + t)) + .5, 0));
  }
  return g;
}

function scales() {
  const g = new THREE.Group();
  const L = [-62, 31], R = [62, 51]; // końce belki: pełna szalka niżej
  g.add(band(2, [L, [-30, 42], [0, 46], [30, 50], R], (t) => 2.6 + 2.6 * Math.sin(Math.PI * t), 6, 5, 1));
  g.add(plate(4, P([[-4, 44], [-3.4, -48], [3.4, -48], [4, 44]]), 0, 4));
  g.add(plate(4, P([[-28, -62], [-26, -55], [-9, -51], [-5, -44], [5, -44], [9, -51], [26, -55], [28, -62]]), 1, 5));
  g.add(plate(4, P(at(DEMON, 0, 50, .56), [at(EYE, 0, 50, .56), at(EYE.map(([u, v]) => [-u, v]), 0, 50, .56)]), 14, 2));
  for (const [[x, y], full] of [[L, 1], [R, 0]]) {
    const by = y - 58, w = 31;
    for (const s of [-1, 1]) g.add(band(4, [[x, y - 2], [x + s * w * .5, (y + by) / 2 - 1], [x + s * w, by]], () => 1.25, 2));
    g.add(plate(4, P(arc(x, y, 4.2)), 12, 2));
    const bowl = arc(x, by, w, 17, 180, 360); g.add(plate(full ? 4 : 1, P(bowl), 12, 4, 0));
    g.add(plate(2, P(arc(x, by, w + 2, 3.2)), 17, 2));
    if (full) [[-14, 5], [13, 5], [0, 7], [-9, 14], [10, 15], [0, 23]].forEach(([u, v], i) => coin(g, x + u, by + v, -6 + i * 1.2, 13, 5));
  }
  g.scale.setScalar(.95); g.position.y = -3;
  return g;
}

function take() {
  const g = new THREE.Group();
  // rękaw i mankiet
  g.add(plate(4, P([[-98, -56], [-98, -20], [-64, -14], [-60, -52]]), -6, 8), plate(1, P([[-64, -55], [-66, -10], [-52, -10], [-50, -53]]), 0, 6, 1));
  // dłoń wierzchem do dołu, palce podwinięte do góry
  g.add(plate(2, P(new THREE.CatmullRomCurve3([[-54, -16], [-30, -17], [0, -22], [34, -21], [52, -26], [44, -41], [8, -51], [-28, -50], [-54, -46]]
    .map(([x, y]) => new THREE.Vector3(x, y, 0)), true, 'centripetal').getPoints(90).map((p) => [p.x, p.y])), 0, 12, 3));
  const finger = (z, a, b, c, r) => g.add(cap(2, a, b, r, z), cap(2, b, c, r * .92, z));
  finger(4, [34, -30], [60, -24], [75, -5], 7.2);
  finger(13, [28, -36], [54, -34], [70, -17], 7.4);
  finger(21, [20, -42], [44, -43], [60, -28], 7);
  g.add(cap(2, [-36, -20], [-22, -6], 7.6, 24), cap(2, [-22, -6], [-6, -2], 6.6, 24)); // kciuk przytrzymuje stos
  // monety: stos na dłoni i jedna w powietrzu
  [[4, -12], [6, -4.5], [3, 3], [5, 10.5]].forEach(([x, y], i) => coin(g, x + 12, y, 2 + i, 24, 7));
  [[52, 0], [50, 7.5]].forEach(([x, y], i) => coin(g, x, y, -4 + i, 17, 6));
  const c = new THREE.Group();
  c.add(plate(2, P(arc(0, 0, 21)), -5, 5), plate(1, P(arc(0, 0, 18.6)), .4, .8), plate(4, P(at(CROWN, 0, 1.5, .55)), 1.6, 1));
  c.rotation.set(-.35, .5, .2); c.position.set(14, 45, 10); g.add(c);
  for (const s of [-1, 1]) g.add(band(4, [[14 + s * 32, 34], [14 + s * 36, 45], [14 + s * 33, 56]], (t) => 2.1 * Math.sin(Math.PI * (.1 + .8 * t)), 0));
  g.scale.setScalar(.94); g.position.set(4, 0, 0);
  return g;
}

function pay() {
  const g = new THREE.Group(), pen = new THREE.Group();
  // pióro: stalówka na końcu parafki
  pen.add(plate(1, P([[0, 0], [-9, 24], [-7, 36], [7, 36], [9, 24]]), 0, 4, 1), plate(4, P(arc(0, 21, 2.9)), 5, 1), plate(4, P([[-.9, 3], [-.9, 20], [.9, 20], [.9, 3]]), 5, 1));
  const lathe = (id, y0, y1, r0, r1) => { const m = mesh(new THREE.CylinderGeometry(r1, r0, y1 - y0, 40), id); m.position.y = (y0 + y1) / 2; return m; };
  pen.add(lathe(2, 34, 41, 8.4, 9.4), lathe(4, 41, 88, 9, 10.5), lathe(2, 88, 93, 11.4, 11.4), lathe(4, 93, 117, 10.6, 7.2));
  pen.position.set(30, -33, 12); pen.rotation.z = -.72; g.add(pen);
  // parafka jednym pociągnięciem i linia podpisu
  g.add(band(4, [[-84, -20], [-72, -2], [-62, 20], [-60, 34], [-69, 32], [-70, 8], [-64, -24], [-52, -28], [-42, -8], [-38, -4], [-39, -22], [-32, -29],
    [-22, -12], [-17, -8], [-19, -24], [-11, -30], [0, -18], [8, -14], [10, -26], [20, -33], [30, -33]], (t) => 1.3 + 1.3 * Math.abs(Math.sin(t * 17)), 0, 2, 0, 420));
  g.add(plate(4, P([[-92, -50], [-92, -46.6], [88, -47.4], [88, -50]]), 0, 1));
  g.scale.setScalar(.84); g.position.set(-8, 0, 0);
  return g;
}

const make = { all_or_nothing_a: toss, all_or_nothing_b: scales, take, pay };
export const kinds = Object.keys(make);
export const render = (k) => shoot(k, make[k]());
