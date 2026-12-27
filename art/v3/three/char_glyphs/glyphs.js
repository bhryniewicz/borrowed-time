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

/** Obrys litery: linia środkowa + połowa grubości w danym miejscu, zaokrąglone końce. */
function stroke(c, half, grow = 0) {
  const n = 120, L = [], R = [];
  for (let i = 0; i <= n; i++) {
    const t = i / n, o = c.getPointAt(t), d = c.getTangentAt(t), h = half(t) + grow;
    L.push(new THREE.Vector2(o.x - d.y * h, o.y + d.x * h));
    R.push(new THREE.Vector2(o.x + d.y * h, o.y - d.x * h));
  }
  return new THREE.Shape([...L, ...R.reverse()]);
}

const plate = (id, shape, z, depth, bevel) => {
  const m = mesh(new THREE.ExtrudeGeometry(shape, { depth, curveSegments: 40, bevelEnabled: bevel > 0, bevelThickness: bevel,
    bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 4 }), id);
  m.position.z = z;
  return m;
};

function question() {
  // okucie z grubej blachy jak koperta zegarka: korpus ze ściętą krawędzią, rowek, wypukła wkładka, nity, kuty węzeł
  // na szyjce, zwinięty początek z guzem; kropka to okrągła tarcza zamka z dziurką od klucza
  const g = new THREE.Group();
  const c = new THREE.CatmullRomCurve3([[-13.6, 11.6], [-13.4, 18.4], [-8.6, 25], [0, 27.4], [8.8, 24.8], [12.6, 17.4], [10.4, 9.8], [4.6, 4],
    [.8, -1.4], [0, -8.4]].map(([x, y]) => new THREE.Vector3(x, y, 0)), false, 'centripetal');
  const half = (t) => 4.2 + 2.8 * Math.exp(-(((t - .5) / .2) ** 2));
  g.add(plate(1, stroke(c, half), -5, 10, 1.3));
  g.add(plate(3, stroke(c, half, -1.35), 6.2, .4, 0));                     // rowek
  g.add(plate(2, stroke(c, half, -2.05), 7.4, .3, 1.5));                   // wkładka
  const disc = (id, x, y, r, z, d, b) => { const s = new THREE.Shape(); s.absarc(x, y, r, 0, Math.PI * 2); g.add(plate(id, s, z, d, b)); };
  const dome = (id, x, y, r, z, k = .6) => { const b = mesh(new THREE.SphereGeometry(r, 32, 24), id); b.position.set(x, y, z); b.scale.z = k; g.add(b); };
  // guz na zwiniętym początku
  disc(1, -12.6, 11, 6, -5, 11.6, 1.3); disc(3, -12.6, 11, 4.4, 7.7, .5, 0); dome(4, -12.6, 11, 3.5, 8.2);
  // nity na łuku
  for (const t of [.27, .44, .62]) { const o = c.getPointAt(t); disc(3, o.x, o.y, 2.5, 9, .5, 0); dome(4, o.x, o.y, 1.8, 9.5, .8); }
  // węzeł na szyjce i stopka
  const band = (y, w, h, d, id) => g.add(box(id, .4, y, 0, w, h, d, 1.1));
  band(-2.8, 12.6, 4, 20.5, 4); band(-8.4, 10.4, 4, 14, 1);
  // kropka – tarcza zamka
  const y = -22.4;
  disc(1, 0, y, 9, -5, 10, 1.5); disc(3, 0, y, 7.1, 6.4, .5, 0); dome(2, 0, y, 6.2, 6.9, .45);
  disc(3, 0, y + 1.5, 2.1, 9.8, .3, 0);
  const k = new THREE.Shape([[-.9, 1], [.9, 1], [1.8, -4], [-1.8, -4]].map(([a, b]) => new THREE.Vector2(a, y + b)));
  g.add(plate(3, k, 9.8, .3, 0));
  g.rotation.set(.16, -.3, -.05, 'XYZ');
  g.scale.setScalar(.95);
  g.position.set(.5, -2.4, 0);
  return g;
}

const KINDS = { computer, question };
export const kinds = Object.keys(KINDS);
export const render = (k) => shoot(k, KINDS[k]());
