// Ikony tabliczek destylacji: `icon_go` (ten sam alembik co ilustracja ekranu – gen_alembic_still.py, pomniejszony)
// i `icon_take` (dłoń, która zaciska się przy najechaniu). Prawdziwe bryły, rzut równoległy, 1 jednostka = 1 px ikony
// 64×72, render ×S (solids.js); w piksele, tony i obrys zakładek zamienia go pack_icons.py. `icon_arch` – uproszczony
// alembik w łuku panelu (96×96, ta sama kratka i te same numery części; wkleja go pack_panel.py).
import * as THREE from 'three';
import { solids } from './solids.js';

const W = 64, H = 72, S = 8;
const { V, mesh, lathe, box, tube, shoot } = solids(W, H, S);

// --- alembik (części: 1 podstawa, 2 nogi, 3 szkło, 4 wnętrze, 5 płyn, 6 lustro, 7 kołnierze, 8 rura, 9 płyn w rurze,
// 10 bąbel, 11 kropla, 12 nit, 13 blik, 14 wsporniki) ---
const BX = 25, BY = 41, R = 18.5, VX = 53.5, VY = 48.5, VR = 7;
function still(i, n) {
  const g = new THREE.Group(), t = i / n;
  g.add(box(3, 62.5, 62, 67.5, 16, 1), box(7, 67, 15, 70, 14, 1), box(50, 67, 58, 70, 14, 1));
  g.add(tube([[12, 50], [6.5, 63]], 1.5, 2, -4), tube([[38, 50], [43.5, 63]], 1.5, 2, -4));
  g.add(box(20, 58.5, 30, 62.6, 8, 14, -6), box(50, 55, 57, 62.6, 8, 14, -4));
  const ball = mesh(new THREE.SphereGeometry(R, 48, 32), 3); ball.position.copy(V(BX, BY));
  g.add(ball);
  g.add(lathe(BX, [[6, 5.2], [26, 5.2]], 3), lathe(BX, [[2.5, 0], [2.5, 7.6], [7, 7.6], [7, 5]], 7), lathe(BX, [[20.4, 5], [20.4, 6.8], [23.4, 6.8], [23.4, 5]], 7));
  const flat = (shape, id, z) => { const m = mesh(new THREE.ShapeGeometry(shape, 40), id); m.position.z = z; return m; };
  const seg = (cx, cy, r, y) => {  // wycinek koła poniżej poziomu y (falujący)
    const s = new THREE.Shape(), p = [];
    for (let a = 0; a <= 64; a++) { const q = a / 64 * Math.PI * 2, x = cx + r * Math.cos(q), yy = cy + r * Math.sin(q);
      const lv = y === null ? -1e9 : y + .8 * Math.sin((x - cx) / r * 3 + t * Math.PI * 2); p.push(V(x, Math.max(yy, lv))); }
    s.setFromPoints(p.map((v) => new THREE.Vector2(v.x, v.y)));
    return s;
  };
  g.add(flat(seg(BX, BY, R - 2.3, null), 4, 30), flat(seg(BX, BY, R - 2.3, 42), 5, 31));
  g.add(box(BX - 3, 7, BX + 3, 20.4, .1, 4, 30));
  const surf = mesh(new THREE.CircleGeometry(1, 40), 6); surf.scale.set(R - 3, 1.7, 1); surf.position.copy(V(BX, 42.2, 32)); g.add(surf);
  g.add(tube([[11.6, 41], [12.6, 35.5], [16, 30.5]], .95, 13, 33));  // blik na szkle
  g.add(tube([[23.2, 9.5], [23.2, 17.5]], .55, 13, 33), tube([[49.7, 47.8], [50.8, 45.6]], .6, 13, 34));
  for (const x of [8.5, 33.5, 58.5]) g.add(box(x - 1, 64.4, x + 1, 66.4, 1, 12, 20));  // nity
  // rura z szyi do odbieralnika
  const way = [[31, 12.5], [39, 11], [46, 12.5], [51, 18], [53.2, 25], [53.5, 34]];
  g.add(tube(way, 3.4, 8), tube(way, 1.35, 9, 8), box(29, 9, 34, 16.5, 9, 7, 2));
  g.add(lathe(VX, [[33, 0], [33, 6], [37.4, 6], [37.4, 3.6]], 7, 9), lathe(VX, [[37, 3.6], [43, 3.6]], 3));
  const ball2 = mesh(new THREE.SphereGeometry(VR, 40, 24), 3); ball2.position.copy(V(VX, VY)); g.add(ball2);
  g.add(flat(seg(VX, VY, VR - 1.9, null), 4, 30), flat(seg(VX, VY, VR - 1.9, 49.4), 5, 31), box(VX - 1.7, 37.5, VX + 1.7, 44, .1, 4, 30));
  for (let k = 0; k < 4; k++) {  // bąble w bańce
    const u = (t + k * .27) % 1, x = BX + [-8, 5, -1, 9][k] + Math.sin(u * 6 + k), y = 56 - u * 14 - Math.abs(x - BX) * .25;
    if (u < .08 || u > .92) continue;
    const m = mesh(new THREE.CircleGeometry(k % 2 ? 1.5 : 1.1, 20), 10); m.position.copy(V(x, y, 34)); g.add(m);
  }
  const u = (t + .6) % 1;  // kropla spada do odbieralnika
  if (u < .55) { const m = mesh(new THREE.CircleGeometry(1.15, 16), 11); m.position.copy(V(VX, 38.5 + 11 * (u / .55) ** 2, 36)); g.add(m); }
  return g;
}

// --- dłoń, wnętrzem do gracza (1 mankiet, 2 brzeg mankietu, 3 dłoń, 4–7 palce, 8 kciuk, 9 kłąb, 10 zgięcia) ---
const cap = (a, b, ra, rb, id) => {  // paliczek: stożek z kulami na końcach
  const g = new THREE.Group(), d = b.clone().sub(a), l = d.length();
  const c = mesh(new THREE.CylinderGeometry(rb, ra, l, 28, 1, true), id);
  c.position.copy(a).addScaledVector(d, .5);
  c.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  const s1 = mesh(new THREE.SphereGeometry(ra, 28, 18), id), s2 = mesh(new THREE.SphereGeometry(rb, 28, 18), id);
  s1.position.copy(a); s2.position.copy(b);
  g.add(c, s1, s2);
  return g;
};
function hand(i, n) {
  const g = new THREE.Group(), k = n > 1 ? i / (n - 1) : 0;
  const palm = new THREE.Shape();
  const P = [[16.5, 52], [14, 42], [14.5, 33], [19, 30.5], [40, 30.5], [44, 34], [43.5, 44], [39, 53]];
  palm.setFromPoints(new THREE.SplineCurve([...P, P[0]].map(([x, y]) => { const v = V(x, y); return new THREE.Vector2(v.x, v.y); })).getPoints(60));
  const pg = new THREE.ExtrudeGeometry(palm, { depth: 5, bevelSize: 2, bevelThickness: 3.5, bevelSegments: 8, curveSegments: 40 });
  const pm = mesh(pg, 3); pm.position.z = -4; g.add(pm);
  g.add(cap(V(28, 50, 0), V(28, 60, 0), 8.6, 8.2, 3));
  g.add(lathe(28, [[56.5, 0], [56.5, 12.4], [61.5, 12.4], [61.5, 0]], 2, 0), lathe(28, [[61, 11], [68, 12.2], [68, 0]], 1, 0));
  const pad = mesh(new THREE.SphereGeometry(1, 40, 28), 9);  // kłąb kciuka i zgięcia dłoni
  pad.scale.set(8.2, 9.6, 4.6); pad.rotation.z = -.5; pad.position.copy(V(35.6, 44.5, 3)); g.add(pad);
  if (k < .5) g.add(tube([[17.5, 38.6], [23, 40], [30, 38.2]], .55, 10, 8), tube([[24.5, 35.4], [32, 35.2], [39, 32.8]], .55, 10, 8));
  // palce: nasada, długości, rozchylenie
  const F = [[17.6, 31, [8, 6, 4.8], 3.9, -.17], [25, 29, [9.8, 7.2, 5.6], 4.15, -.05], [32.6, 29.2, [9.4, 6.9, 5.3], 4.05, .06], [39.8, 31.5, [7.4, 5.3, 4.4], 3.6, .19]];
  F.forEach(([x, y, len, r, sp], f) => {
    const e = Math.min(1, Math.max(0, k * 1.35 - f * .07));  // palec wskazujący rusza pierwszy
    let a = V(x, y, 1), bend = .10 + 1.28 * e;
    const spread = sp * (1 - .75 * e);
    len.forEach((l, j) => {
      const d = new THREE.Vector3(Math.sin(spread) * Math.cos(bend), Math.cos(spread) * Math.cos(bend), Math.sin(bend));
      const b = a.clone().addScaledVector(d, l);
      g.add(cap(a, b, r * (1 - .06 * j), r * (1 - .06 * (j + 1)), 14 + f + 10 * j));
      a = b; bend += [.12 + 1.45 * e, .10 + 1.05 * e][j] || 0;
    });
  });
  const T = [[[38.5, 48.5, 1], [49, 41.5, 3], [53, 34.5, 4], [55.5, 28.5, 5]], [[39, 48, 2], [46.5, 43, 12], [38, 38.5, 19], [29.5, 38, 20]]];
  const pt = T[0].map((p, j) => { const e = Math.min(1, Math.max(0, k * 1.3 - .3)); return V(...p.map((v, c) => v + (T[1][j][c] - v) * e)); });
  g.add(cap(pt[0], pt[1], 5.6, 4.4, 18), cap(pt[1], pt[2], 4.4, 4.1, 28), cap(pt[2], pt[3], 4.1, 3.5, 38));
  g.position.set(-2.5, -1, 0);
  return g;
}

// --- alembik w łuku: tylko bańka, szyjka, rura i odbieralnik; bez podstawy, nitów, bąbli i kropli ---
function arch() {
  const k = solids(96, 96, S), g = new THREE.Group();
  const X = 36, Y = 61, B = 25, X2 = 80, Y2 = 65, B2 = 10.5;
  const ball = (x, y, r) => { const m = k.mesh(new THREE.SphereGeometry(r, 48, 32), 3); m.position.copy(k.V(x, y)); return m; };
  const pane = (x, y, r, top, id, z) => {  // przekrój bańki od poziomu `top` w dół
    const p = [];
    for (let a = 0; a <= 72; a++) { const q = a / 72 * Math.PI * 2, v = k.V(x + r * Math.cos(q), Math.max(top, y + r * Math.sin(q))); p.push(new THREE.Vector2(v.x, v.y)); }
    const m = k.mesh(new THREE.ShapeGeometry(new THREE.Shape(p)), id); m.position.z = z; return m;
  };
  g.add(ball(X, Y, B), pane(X, Y, B - 4, -99, 4, 40), pane(X, Y, B - 4, 61, 5, 41));
  g.add(ball(X2, Y2, B2), pane(X2, Y2, B2 - 3.5, -99, 4, 40), pane(X2, Y2, B2 - 3.5, 66, 5, 41));
  g.add(k.lathe(X, [[14, 7], [40, 7]], 3), k.lathe(X, [[8, 0], [8, 11], [15, 11], [15, 7]], 7, 12), k.lathe(X, [[33, 7], [33, 10], [38, 10], [38, 7]], 7, 12));
  g.add(k.tube([[41, 22], [54, 20], [68, 23], [77, 33], [80, 48]], 4.6, 8, 2));
  g.add(k.lathe(X2, [[47, 0], [47, 8], [53, 8], [53, 4]], 7, 14));
  g.add(k.tube([[X - 16, Y - 2], [X - 14, Y - 9], [X - 8, Y - 15]], 1.5, 13, 42));
  return k.shoot('icon_arch', g);
}

export async function make(kind) {
  if (kind === 'icon_arch') return { frames: 1, render: arch };
  const n = kind === 'icon_go' ? 8 : 6, build = kind === 'icon_go' ? still : hand;
  return { frames: n, render: (i) => shoot(kind, build(i, n)) };
}
