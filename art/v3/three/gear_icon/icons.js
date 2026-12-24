// Propozycje ikony „Wykazu wyposażenia” (róg Piwnicy): aktówka, segregator, skrzynka z narzędziami, tornister kata.
// Bryły w rzucie równoległym, 1 jednostka = 1 px ikony 96×96, środek układu w środku obiektu; numery części → materiały
// w pack.py (te same tony i kontur co ikony zakładek panelu).
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { solids } from '/alembic_distill/solids.js';

const W = 96, H = 96, S = 8;
const { mesh, shoot } = solids(W, H, S);
const v = (p) => new THREE.Vector3(...p);

/** Skrzynka o środku (x, y w górę, z) i rozmiarze; `r` – zaokrąglenie. */
const box = (id, x, y, z, w, h, d, r = 0) => {
  const m = mesh(r ? new RoundedBoxGeometry(w, h, d, 5, r) : new THREE.BoxGeometry(w, h, d), id);
  m.position.set(x, y, z);
  return m;
};
const tube = (id, pts, r, closed = false) => mesh(new THREE.TubeGeometry(
  new THREE.CatmullRomCurve3(pts.map(v), closed, 'centripetal'), 90, r, 18, closed), id);
/** Walec między punktami. */
const rod = (id, a, b, r, r2 = r) => {
  const d = v(b).sub(v(a)), m = mesh(new THREE.CylinderGeometry(r2, r, d.length(), 36), id);
  m.position.copy(v(a)).addScaledVector(d, .5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  return m;
};
/** Płaska blacha wycięta po obrysie [x, y], grubość `d`. */
const plate = (id, pts, d, z, holes = []) => {
  const s = new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y)));
  for (const [x, y, r] of holes) s.holes.push(new THREE.Path().absarc(x, y, r, 0, Math.PI * 2));
  const m = mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 40 }), id);
  m.position.z = z;
  return m;
};
/** Pieczęć firmy: krążek z krzyżem. */
const seal = (x, y, z, r) => [rod(3, [x, y, z], [x, y, z + 1.6], r), box(4, x, y, z + 2, 2, r * 1.3, .6), box(4, x, y + r * .15, z + 2, r * .95, 2, .6)];
/** Tabliczka na liczbę. */
const tag = (x, y, z, w = 25, h = 15) => box(27, x, y, z, w, h, 1.4);

function briefcase() {
  const g = new THREE.Group();
  g.add(box(20, 0, -9, 0, 72, 46, 20, 4));                                   // korpus
  g.add(box(21, 0, 4, 1.5, 74, 23, 21, 4), box(28, 0, -7.2, 11.6, 66, 1.1, 1)); // klapa i szew
  for (const x of [-23, 23]) {
    g.add(box(22, x, -5, 1, 7, 40, 24, 1.5), box(23, x, -7, 13.6, 11, 10, 2.4, 1), box(24, x, -7, 15.2, 4.4, 4, .8));
  }
  g.add(tube(22, [[-13, 14, 0], [-13, 24, 0], [-9, 29, 0], [9, 29, 0], [13, 24, 0], [13, 14, 0]], 3.1));
  g.add(box(23, -13, 16, 0, 9, 4, 9, 1), box(23, 13, 16, 0, 9, 4, 9, 1));
  g.add(...seal(0, 4.5, 12, 6.4), tag(0, -20.5, 10.6));
  g.rotation.set(.3, -.36, 0);
  return g;
}

function binder() {
  const g = new THREE.Group();
  const w = 28, h = 66, d = 56;                                              // grzbiet × wysokość × okładka
  g.add(box(20, 0, 0, d / 2 - 1.5, w, h, 3, .8), box(21, w / 2 - 1.2, 0, 0, 2.4, h, d, .8), box(21, -w / 2 + 1.2, 0, 0, 2.4, h, d, .8));
  g.add(box(29, 0, -1, -2, w - 5, h - 6, d - 6));                              // kartki
  for (let i = 0; i < 3; i++) g.add(box([25, 27, 23][i], -7 + i * 7, h / 2 + 1 - i * .5, 15 - i * 14, 4, 6, 11)); // przekładki
  g.add(rod(23, [0, -20, d / 2 - .5], [0, -20, d / 2 + 1.4], 7), rod(24, [0, -20, d / 2], [0, -20, d / 2 + 1.9], 4.2)); // otwór na palec
  g.add(tag(0, 17, d / 2 + .6, 21, 25), box(28, 0, -6.5, d / 2 + .3, 22, 1.3, .8));
  for (const y of [-29.5, 29.5]) for (const z of [-24, 24]) g.add(box(23, w / 2 + .4, y, z, 1.2, 7, 8));  // okucia rogów
  const s = new THREE.Group();
  s.add(...seal(0, 0, 0, 9)); s.rotation.y = Math.PI / 2; s.position.set(w / 2, 2, 0);
  g.add(s);
  g.rotation.set(.34, -.74, 0);
  g.position.set(0, -2, 0);
  return g;
}

function toolbox() {
  const g = new THREE.Group();
  const w = 72, h = 27, d = 32, y = -20;
  g.add(box(20, 0, y, d / 2 - 1.5, w, h, 3, .6), box(20, 0, y, -d / 2 + 1.5, w, h, 3, .6), box(24, 0, y + 1, 0, w - 4, h - 4, d - 4));
  const gable = [[-d / 2, y - h / 2], [d / 2, y - h / 2], [d / 2, y + h / 2 + 1], [5, 21], [-5, 21], [-d / 2, y + h / 2 + 1]];
  for (const x of [-w / 2 - 1, w / 2 - 2]) { const m = plate(21, gable, 3.4, 0); m.rotation.y = Math.PI / 2; m.position.x = x; g.add(m); }
  g.add(rod(22, [-w / 2 - 3, 15.5, 0], [w / 2 + 3, 15.5, 0], 3.2));
  for (const x of [-30, 30]) g.add(box(23, x, y, d / 2 + .3, 6, h + 1, 1.8, .6), rod(24, [x, y + 8, d / 2 + 1], [x, y + 8, d / 2 + 1.7], 1.2), rod(24, [x, y - 8, d / 2 + 1], [x, y - 8, d / 2 + 1.7], 1.2));
  // młotek, tasak, klucz oczkowy – opierają się o krawędź
  const ham = new THREE.Group();
  ham.add(rod(22, [0, -16, 0], [0, 26, 0], 2.3), box(23, 0, 27, 0, 21, 9.5, 9, 1.2), box(24, 0, 32.2, 0, 4, 1, 4));
  ham.position.set(-17, 0, 5); ham.rotation.z = .2; g.add(ham);
  const cl = new THREE.Group();
  cl.add(plate(23, [[-8, 0], [8, 0], [9, 31], [-6, 31], [-8, 26]], 2, 0, [[4.6, 26.4, 2]]), plate(25, [[-8, 13], [-4.5, 16], [-6, 21], [-3.5, 26], [-5.8, 30.6], [-8, 26]], 2.4, -.2));
  cl.position.set(5, -4, 4); cl.rotation.z = -.1; g.add(cl);
  const wr = new THREE.Group();
  const ringm = mesh(new THREE.TorusGeometry(5.4, 2.5, 16, 40), 23); ringm.position.y = 25;
  wr.add(box(23, 0, 5, 0, 4.6, 31, 3), ringm); wr.position.set(23, 0, 2); wr.rotation.z = -.24; g.add(wr);
  g.add(tag(0, y - 1, d / 2 + .6));
  g.rotation.set(.34, -.42, 0);
  g.position.set(0, 2, 0);
  return g;
}

function satchel() {
  const g = new THREE.Group();
  g.add(box(20, 0, -10, 0, 58, 56, 22, 7));                                  // korpus
  g.add(box(21, 0, 5, 1.8, 61, 28, 23, 7));                                  // klapa
  g.add(box(20, 0, -26, 12, 36, 20, 8, 3));                                  // kieszeń
  for (const x of [-20, 20]) g.add(box(22, x, -4, 12.6, 6, 27, 3, 1), box(23, x, -12.5, 14.4, 9.6, 8.6, 2, 1), box(24, x, -12.5, 15.6, 3.6, 3.2, .7));
  g.add(rod(29, [-31, 27, 1], [31, 27, 1], 8.4));                              // zrolowany koc
  for (const s of [-1, 1]) g.add(rod(22, [s * 31, 27, 1], [s * 31.4, 27, 1], 5.4), rod(29, [s * 31.4, 27, 1], [s * 31.8, 27, 1], 2.8), rod(22, [s * 20 - 2.4, 27, 1], [s * 20 + 2.4, 27, 1], 9.2));
  // topór kata przytroczony do prawego boku
  const ax = new THREE.Group();
  ax.add(rod(22, [0, -34, 0], [0, 40, 0], 2.2), rod(23, [0, 38, 0], [0, 42, 0], 2.8));
  ax.add(plate(23, [[-3.4, 24], [4, 24], [9, 19], [15, 14], [17.5, 22], [18, 29], [17, 36], [13.5, 43], [8, 37], [4, 34], [-3.4, 34]], 2.4, -1.2));
  ax.add(plate(25, [[15, 14], [17.5, 22], [18, 29], [17, 36], [13.5, 43], [13, 36], [14, 29], [13.4, 22]], 2.9, -1.4));
  ax.position.set(28, -2, 13); ax.rotation.z = -.1; g.add(ax);
  g.add(box(23, 28, -14, 13, 8, 4, 7, 1));
  g.add(...seal(0, 5, 13.2, 6.6), tag(0, -26.5, 16.2));
  g.rotation.set(.26, -.34, 0);
  g.position.set(-5, 0, 0);
  return g;
}

const KINDS = { briefcase, binder, toolbox, satchel };
export const kinds = Object.keys(KINDS);
export const render = (k) => shoot(k, KINDS[k]());
