// Ikony czterech rodzin pułapek na kamieniach (MachineFamilyStones): prawdziwe bryły, rzut równoległy, 1 jednostka =
// 1 px ikony 84×84, render ×8 (solids.js destylacji). Numery części → materiały w pack.py.
import * as THREE from 'three';
import { solids } from '/alembic_distill/solids.js';

const N = 84, S = 8, { V, mesh, lathe, ring, box, tube, shoot } = solids(N, N, S);

const pts = (a) => a.map(([x, y]) => new THREE.Vector2(x, y));
/** Płyta z profilu w px ikony (y w dół), grubość d, sfazowana. */
function plate(poly, d, id, z = 0, bevel = 1.4, holes = []) {
  const s = new THREE.Shape(pts(poly.map(([x, y]) => [x - N / 2, N / 2 - y])));
  for (const h of holes) s.holes.push(new THREE.Path(pts(h.map(([x, y]) => [x - N / 2, N / 2 - y]))));
  const m = mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelSize: bevel, bevelThickness: bevel, bevelOffset: -bevel, bevelSegments: 3, curveSegments: 32 }), id);
  m.position.z = z;
  return m;
}
const circle = (x, y, r, n = 48) => [...Array(n)].map((_, i) => [x + r * Math.cos(i / n * Math.PI * 2), y + r * Math.sin(i / n * Math.PI * 2)]);
const ball = (x, y, r, id, z = 0) => { const m = mesh(new THREE.SphereGeometry(r, 40, 28), id); m.position.copy(V(x, y, z)); return m; };

/** Koło zębate, przez nie młot z kolcem. 1 koło, 2 piasta, 3 trzonek, 4 głowa młota, 5 kolec, 6 okucie, 7 krew, 8 obuch */
function mech() {
  const g = new THREE.Group(), cx = 37, cy = 48, n = 9, p = [];
  for (let i = 0; i < n; i++) {
    const a = (i + .25) / n * Math.PI * 2, q = Math.PI * 2 / n;
    for (const [t, r] of [[-.27, 24], [-.19, 32], [.19, 32], [.27, 24], [.5, 24]]) p.push([cx + r * Math.cos(a + t * q), cy + r * Math.sin(a + t * q)]);
  }
  g.add(plate(p, 7, 1, -10, 1.8, [circle(cx, cy, 14)]));
  for (let i = 0; i < 3; i++) {  // szprychy
    const a = i / 3 * Math.PI * 2 + .5, m = mesh(new THREE.BoxGeometry(15, 5, 4), 1);
    m.position.copy(V(cx + 10 * Math.cos(a), cy + 10 * Math.sin(a), -7)); m.rotation.z = -a; g.add(m);
  }
  const hub = mesh(new THREE.CylinderGeometry(6, 7, 8, 40), 2); hub.rotation.x = Math.PI / 2; hub.position.copy(V(cx, cy, -4)); g.add(hub);
  const h = new THREE.Group(), add = (geo, id, x, y, z = 0) => { const m = mesh(geo, id); m.position.set(x, y, z); h.add(m); return m; };
  add(new THREE.CylinderGeometry(2.9, 3.4, 66, 28), 3, 0, -6);              // trzonek wzdłuż osi y
  add(new THREE.CylinderGeometry(4.4, 4.4, 5, 28), 6, 0, -38);
  add(new THREE.CylinderGeometry(4.6, 4.6, 5, 28), 6, 0, 15);
  add(new THREE.BoxGeometry(17, 12, 12), 4, -2, 24);
  add(new THREE.BoxGeometry(10, 21, 18), 8, -14.5, 24);                      // obuch
  const sp = add(new THREE.ConeGeometry(5.6, 19, 4), 5, 15.5, 24); sp.rotation.z = -Math.PI / 2;
  add(new THREE.BoxGeometry(2.4, 9, 1), 7, -16, 27.5, 9.4); add(new THREE.BoxGeometry(2.4, 5, 1), 7, -12.4, 30, 9.4);
  h.position.copy(V(45, 40, 16)); h.rotation.z = -.72;
  g.add(h);
  return g;
}

/** Cewka: podstawa, zwoje, torus i błyskawica. 1 podstawa, 2 rdzeń, 3 i 7 zwoje, 4 torus, 5 błyskawica, 6 nity */
function tesla() {
  const g = new THREE.Group(), x = 36;
  g.add(box(12, 72, 60, 80, 22, 1), lathe(x, [[62, 0], [62, 13], [66, 17], [73, 17], [73, 0]], 1, 2));
  g.add(lathe(x, [[26, 7], [64, 9]], 2));
  for (let i = 0; i < 5; i++) { const m = mesh(new THREE.TorusGeometry(10 + i * .55, 2.9, 20, 60), i % 2 ? 7 : 3); m.rotation.x = Math.PI / 2 - .16; m.position.copy(V(x, 33 + i * 6.8, 1)); g.add(m); }
  const t = mesh(new THREE.TorusGeometry(16, 6.4, 28, 80), 4); t.rotation.x = Math.PI / 2 - .3; t.position.copy(V(x, 19, 2)); g.add(t);
  g.add(ball(x, 11, 6, 4, 0), box(x - 1.4, 1, x + 1.4, 8, 3, 4));
  for (const q of [17, 55]) g.add(ball(q, 76, 1.7, 6, 12));
  g.add(plate([[61, 14], [77, 9], [70, 25], [79, 25], [65, 47], [70, 47], [57, 68], [61, 49], [55, 49], [63, 31], [55, 31]], 3, 5, 24, .8));
  g.add(plate([[13, 25], [5, 33], [9.5, 35], [3, 48], [15, 36], [10.5, 33.5], [17, 27]], 2, 5, 24, .5));
  return g;
}

/** Latarnia z duchem. 1 daszek i spód, 2 słupki, 3 uchwyt, 4 wnętrze, 5 duch, 6 oczy i usta */
function ecto() {
  const g = new THREE.Group(), x = 42;
  const loop = mesh(new THREE.TorusGeometry(7.5, 2, 18, 50), 3); loop.position.copy(V(x, 9.5, 0)); g.add(loop);
  g.add(lathe(x, [[14, 0], [14, 4], [17, 5], [25, 21], [26, 25], [30, 25], [30, 0]], 1));
  g.add(lathe(x, [[70, 0], [70, 24], [73, 26], [77, 26], [81, 20], [81, 0]], 1));
  g.add(box(21, 29, 63, 71, 1, 4, -16));
  for (const q of [20, 64]) g.add(tube([[q, 28], [q, 72]], 2.7, 2, 6));
  for (const q of [30, 71]) g.add(box(18, q - 1.4, 66, q + 1.4, 2, 1, 22));
  const f = [];   // duch: głowa, ręce, falujący dół
  for (let i = 0; i <= 24; i++) { const a = Math.PI + i / 24 * Math.PI; f.push([x + 11 * Math.cos(a), 45 + 11 * Math.sin(a)]); }
  f.push([x + 11.6, 50], [x + 16.4, 49], [x + 15.6, 54], [x + 11.4, 56.5], [x + 11, 66], [x + 7.4, 62], [x + 3.8, 67], [x, 62.4], [x - 3.8, 67], [x - 7.4, 62], [x - 11, 66], [x - 11.4, 56.5], [x - 15.6, 54], [x - 16.4, 49], [x - 11.6, 50]);
  g.add(plate(f, 4, 5, 0, 4));
  for (const s of [-1, 1]) { const e = ball(x + s * 4.4, 44, 2.5, 6, 14); e.scale.y = 1.35; g.add(e); }
  const m = ball(x, 51.5, 2, 6, 14); m.scale.y = 1.2; g.add(m);
  return g;
}

/** Kamienna matryca pieczęci z rozżarzonym sigilem. 1 tarcza, 2 pole, 3 obręcz, 4 sigil, 5 zaczepy */
function seal() {
  const g = new THREE.Group(), c = 42;
  const disc = mesh(new THREE.CylinderGeometry(33, 35, 9, 12), 1); disc.rotation.x = Math.PI / 2; disc.rotation.y = Math.PI / 12; disc.position.copy(V(c, c, 0)); g.add(disc);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4, m = mesh(new THREE.BoxGeometry(9, 12, 13), 5); m.position.copy(V(c + 34 * Math.cos(a), c + 34 * Math.sin(a), 0)); m.rotation.z = -a; g.add(m); }
  const well = mesh(new THREE.CircleGeometry(27, 64), 2); well.position.copy(V(c, c, 6)); g.add(well);
  const rim = mesh(new THREE.TorusGeometry(27, 2.5, 16, 80), 3); rim.position.copy(V(c, c, 6)); g.add(rim);
  const L = (p, r = 1.7) => g.add(tube(p, r, 4, 9)), P = (a, r) => [c + r * Math.sin(a), c - r * Math.cos(a)];
  const o = mesh(new THREE.TorusGeometry(19.5, 1.5, 14, 80), 4); o.position.copy(V(c, c, 9)); g.add(o);
  const tri = [0, 1, 2].map((i) => P(Math.PI + i * Math.PI * 2 / 3, 19.5));   // trójkąt wierzchołkiem w dół
  for (let i = 0; i < 3; i++) L([tri[i], tri[(i + 1) % 3]], 1.5);
  L([[c, 24], [c, 58]], 1.8); L([[c - 6, 47.5], [c + 6, 47.5]], 1.6);
  const e = mesh(new THREE.TorusGeometry(4.6, 1.5, 12, 40), 4); e.position.copy(V(c, 37.5, 10)); g.add(e);
  return g;
}

export function render() {
  return Object.assign({}, ...Object.entries({ mech, tesla, ecto, seal }).map(([k, f]) => shoot(k, f())));
}
