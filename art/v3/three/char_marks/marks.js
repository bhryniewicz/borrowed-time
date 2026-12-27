// Trzy znaki klasy na karcie postaci (CharClassMarks): podarta umowa (wygrana bez umów), krążek NIMB z aureolą
// i skrzydłami, krążek Siarki z rogami i płomieniem. Bryły to podmalówka – rampy, kreskę i ziarno nakłada pack.py.
// 1 jednostka = 1 px znaku 84×84, środek (0, 0), y w górę.
import * as THREE from 'three';
import { solids } from '/alembic_distill/solids.js';

const { mesh, shoot } = solids(84, 84, 8);
const P = (pts) => new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y)));
const plate = (id, shape, z, depth, bevel = 0) => {
  const m = mesh(new THREE.ExtrudeGeometry(shape, { depth, curveSegments: 40, bevelEnabled: bevel > 0, bevelThickness: bevel,
    bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 4 }), id);
  m.position.z = z;
  return m;
};
const disc = (id, x, y, r, z, depth, bevel) => { const s = new THREE.Shape(); s.absarc(x, y, r, 0, Math.PI * 2); return plate(id, s, z, depth, bevel); };
const bar = (id, x0, x1, y, h, z) => plate(id, P([[x0, y], [x1, y], [x1, y + h], [x0, y + h]]), z, .5);
/** Kształt przez gładką linię środkową o zmiennej grubości (róg, pióro). */
function horn(id, pts, half, z, depth, bevel) {
  const c = new THREE.CatmullRomCurve3(pts.map(([x, y]) => new THREE.Vector3(x, y, 0)), false, 'centripetal'), L = [], R = [];
  for (let i = 0; i <= 60; i++) {
    const t = i / 60, o = c.getPointAt(t), d = c.getTangentAt(t), h = half(t);
    L.push([o.x - d.y * h, o.y + d.x * h]); R.push([o.x + d.y * h, o.y - d.x * h]);
  }
  return plate(id, P([...L, ...R.reverse()]), z, depth, bevel);
}
const both = (g, make) => { g.add(make()); const m = new THREE.Group(); m.add(make()); m.scale.x = -1; g.add(m); };

function clean() {
  const g = new THREE.Group(), rip = [[-3, 32], [3, 25], [-4, 17], [4, 9], [-3, 1], [5, -7], [-4, -16], [3, -24], [-2, -32]];
  const half = (side) => {
    const h = new THREE.Group(), e = 25 * side;
    h.add(plate(1, P([[e, 32], ...rip, [e, -32]]), 0, 3, 1));
    const ln = (y, a, b) => h.add(bar(3, Math.min(a, b), Math.max(a, b), y, 2.4, 4.1));
    ln(22, side * 7, side * 19); ln(14, side * 8, side * 19); ln(6, side * 8, side * 19); ln(-2, side * 9, side * 19);
    if (side < 0) { ln(-10, -19, -10); ln(-18, -19, -8); }
    else { h.add(disc(4, 14.5, -17, 9, 3, 3, 1.6)); h.add(disc(5, 14.5, -17, 4.6, 6.6, 1, .8)); }
    h.position.set(side * 7, side * -2, 0); h.rotation.z = side * -.2;
    return h;
  };
  g.add(half(-1), half(1));
  g.rotation.set(-.12, .22, 0, 'XYZ');
  return g;
}

/** Krążek firmy: rant, rowek, lico (część 1 / 3 / 2). */
function medal(g, y, r) {
  g.add(disc(1, 0, y, r, -4, 9, 2.2), disc(3, 0, y, r - 4.6, 5.2, .5, 0), disc(2, 0, y, r - 6, 5.8, .8, .8));
}

function nimbus() {
  const g = new THREE.Group(), y = -10;
  // skrzydła: po trzy lotki
  both(g, () => {
    const w = new THREE.Group();
    [[[14, y - 8], [27, y - 9], [35, y - 2]], [[14, y - 1], [29, y + 1], [38, y + 10]], [[13, y + 6], [27, y + 12], [37, y + 24]]]
      .forEach((p, i) => w.add(horn(4, p, (t) => 5.6 * (1 - .62 * t ** 2.2), -9 + i * 2.4, 2, 1)));
    return w;
  });
  medal(g, y, 21);
  // gwiazda o czterech długich i czterech krótkich ramionach
  g.add(plate(5, P(Array.from({ length: 16 }, (_, i) => {
    const a = i * Math.PI / 8, q = i % 2 ? 3.6 : (i % 4 ? 7 : 12.5);
    return [Math.sin(a) * q, y + Math.cos(a) * q];
  })), 7, 1.4, .6));
  // aureola
  const h = mesh(new THREE.TorusGeometry(15, 3.1, 24, 80), 6); h.position.set(0, 25, 4); h.rotation.x = -1.17; g.add(h);
  g.rotation.set(-.06, .12, 0, 'XYZ');
  return g;
}

function sulphur() {
  const g = new THREE.Group(), y = -11;
  both(g, () => {
    const w = new THREE.Group(), p = [[10, y + 12], [25, y + 16], [33, y + 30], [26, y + 46]], half = (t) => 7.4 * (1 - t) ** .75 + .5;
    w.add(horn(4, p, half, -4, 6, 1.6));
    const c = new THREE.CatmullRomCurve3(p.map(([a, b]) => new THREE.Vector3(a, b, 0)), false, 'centripetal');
    for (const t of [.42, .56, .69]) {                                     // karby rogu
      const o = c.getPointAt(t), d = c.getTangentAt(t), k = half(t) * .8;
      w.add(plate(3, P([[o.x - d.y * k - d.x * .7, o.y + d.x * k - d.y * .7], [o.x + d.y * k - d.x * .7, o.y - d.x * k - d.y * .7],
        [o.x + d.y * k + d.x * .7, o.y - d.x * k + d.y * .7], [o.x - d.y * k + d.x * .7, o.y + d.x * k + d.y * .7]]), 3.4, .5));
    }
    return w;
  });
  medal(g, y, 23);
  const f = new THREE.Shape();                                              // płomień
  f.moveTo(0, y - 12).bezierCurveTo(-11, y - 11, -11, y - 1, -6, y + 4).bezierCurveTo(-5.5, y + 1, -4, y, -3, y - .5)
    .bezierCurveTo(-4, y + 6, -1, y + 10, 3, y + 14).bezierCurveTo(2.4, y + 9, 5, y + 7, 7, y + 3).bezierCurveTo(12, y - 5, 8, y - 11.5, 0, y - 12);
  g.add(plate(5, f, 7, 1.4, .8));
  g.rotation.set(-.06, .12, 0, 'XYZ');
  return g;
}

const KINDS = { clean, nimbus, sulphur };
export const kinds = Object.keys(KINDS);
export const render = (k) => shoot(k, KINDS[k]());
