// Znaki kamieni wyboru postaci: komputer biurowy Pracownika i znak zapytania zablokowanej postaci. Bryły to tylko
// podmalówka (część + normalna) – rampy, kreskę, krew i ziarno nakłada pack.py. 1 jednostka = 1 px znaku 84×84.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { solids } from '/alembic_distill/solids.js';

const { mesh, shoot } = solids(84, 84, 8);
const box = (id, x, y, z, w, h, d, r = 0) => {
  const m = mesh(r ? new RoundedBoxGeometry(w, h, d, 5, r) : new THREE.BoxGeometry(w, h, d), id);
  m.position.set(x, y, z);
  return m;
};
const rod = (id, y0, y1, r0, r1, z = 0) => {
  const m = mesh(new THREE.CylinderGeometry(r1, r0, y1 - y0, 40), id);
  m.position.set(0, (y0 + y1) / 2, z);
  return m;
};

function computer() {
  const g = new THREE.Group(), mon = new THREE.Group();
  // monitor: rama, węższy tył kineskopu, wpuszczony ekran z wierszami tekstu
  mon.add(box(1, 0, 0, 0, 50, 41, 9, 2.2));
  mon.add(box(2, 0, -.5, -13, 44, 35, 19, 1.6));
  for (let i = 0; i < 4; i++) mon.add(box(3, 22.1, 9 - i * 5, -13, .4, 1.5, 11));   // szczeliny chłodzenia
  mon.add(box(3, 0, 2.6, 4.2, 42, 30, 1.4, .6));
  const s = new THREE.Shape(), a = 19, b = 13, r = 4;                    // obrys szkła
  s.moveTo(-a + r, -b).lineTo(a - r, -b).quadraticCurveTo(a, -b, a, -b + r).lineTo(a, b - r).quadraticCurveTo(a, b, a - r, b)
    .lineTo(-a + r, b).quadraticCurveTo(-a, b, -a, b - r).lineTo(-a, -b + r).quadraticCurveTo(-a, -b, -a + r, -b);
  const glass = mesh(new THREE.ShapeGeometry(s, 12), 4);
  glass.position.set(0, 2.6, 5.3);
  mon.add(glass);
  [[-14.5, 20, 9], [-14.5, 13, 5], [-14.5, 17, 1], [-14.5, 5, -3]].forEach(([x, w, y]) => mon.add(box(5, x + w / 2, y + 2.6, 5.5, w, 1.7, .2)));
  mon.add(box(5, -6, -.2, 5.5, 3, 3, .2));                              // kursor
  mon.add(box(6, 18, -16.6, 4.6, 3.4, 2.6, 1.4), box(3, 9, -16.6, 4.6, 8, 1.4, .6));  // lampka i szczelina
  mon.position.y = 15; mon.scale.setScalar(.94);
  g.add(mon);
  // stopka
  g.add(rod(2, -11, -5, 8, 7, -4), rod(1, -14, -11, 17, 14, -4));
  // klawiatura
  const kb = new THREE.Group();
  kb.add(box(1, 0, 0, 0, 58, 4.4, 18, 1.2));
  for (let j = 0; j < 3; j++) for (let i = 0; i < 9; i++) {
    if (j === 2 && i > 1 && i < 7) continue;
    kb.add(box(7, -23.6 + i * 5.9, 3, -5.2 + j * 5.2, 4.5, 2.2, 3.7, .5));
  }
  kb.add(box(7, 0, 3, 5.2, 28.2, 2.2, 3.7, .5));                         // spacja
  kb.position.set(0, -16.5, 27); kb.rotation.x = .16;
  g.add(kb);
  g.rotation.set(.4, -.62, 0, 'XYZ');
  g.scale.setScalar(.98);
  g.position.set(6.5, -2, 0);
  return g;
}

/** Rura o zmiennym promieniu wzdłuż krzywej. */
function taper(id, pts, rad) {
  const n = 160, k = 28, c = new THREE.CatmullRomCurve3(pts.map(([x, y]) => new THREE.Vector3(x, y, 0)), false, 'centripetal');
  const g = new THREE.TubeGeometry(c, n, 1, k), p = g.attributes.position;
  for (let i = 0; i <= n; i++) {
    const o = c.getPointAt(i / n), r = rad(i / n);
    for (let j = 0; j <= k; j++) {
      const q = i * (k + 1) + j;
      p.setXYZ(q, o.x + (p.getX(q) - o.x) * r, o.y + (p.getY(q) - o.y) * r, p.getZ(q) * r);
    }
  }
  g.computeVertexNormals();
  return { m: mesh(g, id), c };
}

function question() {
  const g = new THREE.Group();
  // kuty hak ze zwiniętym początkiem, grubszy w łuku, z pierścieniami jak na trzonie dawnego klucza
  const { m, c } = taper(1, [[-11.5, 15.5], [-13.5, 12.2], [-17.6, 13.4], [-18.4, 19], [-14, 27], [-5.5, 32], [4, 32], [12.5, 27], [15.6, 18.5],
    [12.5, 10], [5.5, 4], [1.2, -2], [0, -14]], (t) => 2.5 + 4.1 * Math.sin(Math.PI * Math.min(1, .06 + t * 1.02)) ** 1.1);
  g.add(m);
  const ball = (id, x, y, r) => { const b = mesh(new THREE.SphereGeometry(r, 40, 28), id); b.position.set(x, y, 0); return b; };
  g.add(ball(1, -11.2, 16, 3.1));
  const collar = (t, r, w) => {
    const o = c.getPointAt(t), d = c.getTangentAt(t), b = mesh(new THREE.TorusGeometry(r, w, 18, 40), 2);
    b.position.copy(o); b.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), d);
    b.rotateX(.16);
    return b;
  };
  g.add(collar(.785, 4.6, 1.5), collar(.83, 4.4, 1.5), collar(.99, 3.4, 1.8));
  g.add(ball(1, 0, -27.5, 6.6));                                          // kropka
  g.rotation.z = -.1;
  g.position.set(0, -.5, 0);
  return g;
}

const KINDS = { computer, question };
export const kinds = Object.keys(KINDS);
export const render = (k) => shoot(k, KINDS[k]());
