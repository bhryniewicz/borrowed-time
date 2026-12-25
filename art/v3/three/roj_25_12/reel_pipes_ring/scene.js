// Rura obiegowa za kamiennym kręgiem (px panelu 519×1080, y w dół). Klatki 0–7 wejście (7 = battle), 8–12 reszta pętli.
// Bieg: przepust w murze (lewa góra) → półpierścień dołem kręgu → trójnik (odnoga do ołtarza z komorami) → wziernik
// → za zegarem → zawór → kolano w skrzynię wajchy → za kręgiem w górę → przepust w murze (prawa góra).
// Części: 1 szkło, 2 rura, 3 kołnierz, 4 śruba, 5 koło zaworu, 6 piasta, 7 płyta/korpus, 8 trójnik, 9 odnoga.
import * as THREE from 'three';
import { solids } from './solids.js';

const W = 520, H = 1080, CX = 258, CY = 402, R = 266, PR = 10.5, D = Math.PI / 180;
const { V, mesh, ring, tube, shoot } = solids(W, H, 2);
const SLIDE = [.93, .95, .975, 1, 1, 1, 1, 1], BRANCH = [0, 0, 0, .25, .65, 1, 1, 1];
const TURN = [0, 0, 0, -200, -150, -90, -30, 0, 4, 10, 14, 10, 4];
// kąt od prawej w dół; z boków rura chowa się głębiej za krąg (do krawędzi panelu zostaje 8 px)
const rad = (a) => R - (Math.cos(a * D) > 0 ? 30 : 14) * Math.abs(Math.cos(a * D)) ** 8;
const P = (a, r = rad(a)) => [CX + r * Math.cos(a * D), CY + r * Math.sin(a * D)];

function build(i) {
  const g = new THREE.Group();
  const put = (o, x, y, z) => { o.position.copy(V(x, y, z)); g.add(o); return o; };
  const bolt = (x, y, z = 14, r = 2.2) => put(mesh(new THREE.SphereGeometry(r, 16, 12), 4), x, y, z);
  const tan = (a) => { const [x0, y0] = P(a - .5), [x1, y1] = P(a + .5); return Math.atan2(-(y1 - y0), x1 - x0) - Math.PI / 2; };
  const arc = (a0, a1, r, id) => g.add(tube([...Array(41).keys()].map((k) => P(a0 + (a1 - a0) * k / 40)), r, id));
  // kołnierz: dwie tarcze skręcone śrubami
  const collar = (x, y, t, r = 14, h = 6) => {
    g.add(ring(x, y, t, [[-h, 8], [-h, r - 1], [-h + 1, r], [-1, r], [-1, r - 3], [1, r - 3], [1, r], [h - 1, r], [h, r - 1], [h, 8]], 3));
  };
  const on = (a, r, h) => collar(...P(a), tan(a), r, h);

  // przepust: płyta na murze, kolano wychodzi z muru i skręca w dół
  const inlet = (wx, wy, a0, a1) => {
    const plate = put(mesh(new THREE.CylinderGeometry(18, 18, 5, 8), 7), wx, wy, -9), s = wx < CX ? 1 : -1;
    plate.rotation.set(Math.PI / 2, Math.PI / 8, 0);
    for (const k of [1, 3, 5, 7]) bolt(wx + 14 * Math.cos(k * 45 * D), wy + 14 * Math.sin(k * 45 * D), -5, 2);
    const e = [[wx, wy, -12], [wx, wy, -5], [wx, wy + 3, 0], [wx - 3 * s, wy + 14, 0]].map((p) => V(...p));
    const arcp = [...Array(9).keys()].map((k) => V(...P(a0 + (a1 - a0) * k / 8), 0));
    g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([...e, ...arcp], false, 'centripetal'), 110, PR, 20), mesh(new THREE.BufferGeometry(), 2).material));
    collar(...P(a0 + (s > 0 ? 1.5 : -1.5), rad(a0) + 1), -.36 * s, 14, 5);
  };
  inlet(34, 252, 203, 182);
  inlet(482, 252, -23, -2);

  arc(184, 141, PR, 2);                       // lewy bok
  on(170, 14, 5); on(153, 14.5, 6); on(138.5, 14.5, 5);
  arc(141, 125, PR, 2);
  // trójnik i odnoga do ołtarza
  const ta = 130, [tx, ty] = P(ta);
  g.add(ring(tx, ty, tan(ta), [[-15, 8], [-15, 13], [-10, 13], [-9, 11], [9, 11], [10, 13], [15, 13], [15, 8]], 8));
  const len = BRANCH[Math.min(i, 7)] * 188;
  if (len) {
    g.add(ring(tx, ty + 14, 0, [[-8, 7], [8, 7], [8, 8], [4, 8]], 8));
    const c = mesh(new THREE.CylinderGeometry(4.6, 4.6, len, 24, 1, true), 9);
    put(c, tx, ty + 18 + len / 2, 0);
    collar(tx, ty + 18 + len - 2, 0, 7, 4);
    if (len > 100) collar(tx, ty + 18 + 76, 0, 6.6, 4);
  }
  // wziernik
  arc(124, 115.5, 9.5, 1);
  on(124, 14.5, 3); on(115, 14.5, 3);
  arc(115, 56, PR, 2);
  // zawór
  const va = 57, [bx, by] = P(va, 266), [vx, vy] = P(va, 277);
  g.add(ring(bx, by, tan(va), [[-19, 8], [-19, 14], [-15, 14], [-13, 11], [13, 11], [15, 14], [19, 14], [19, 8]], 7));
  const w = new THREE.Group(), s = new THREE.Group();
  w.position.copy(V(vx, vy, 26)); w.rotation.set(-.38, .3, 0); w.add(s); g.add(w);
  s.rotation.z = -TURN[i] * D;
  s.add(mesh(new THREE.TorusGeometry(19.5, 3.7, 16, 56), 5));
  for (let k = 0; k < 5; k++) {
    const b = mesh(new THREE.CylinderGeometry(2, 2.6, 17, 12), 5), a = k * 72 * D + .3;
    b.position.set(-Math.sin(a) * 9, Math.cos(a) * 9, 0); b.rotation.z = a; s.add(b);
  }
  const hub = mesh(new THREE.CylinderGeometry(5, 6, 8, 6), 6); hub.rotation.x = Math.PI / 2; s.add(hub);
  // prawe kolano w skrzynię wajchy
  g.add(tube([P(56), P(53), P(50), P(48), [437, 594], [438, 584], [438, 570]], PR, 2));
  collar(437.5, 598, .06, 14, 5);
  const k = SLIDE[Math.min(i, 7)], q = V(CX, CY);
  g.scale.set(k, k, 1); g.position.set(q.x * (1 - k), q.y * (1 - k), 0);
  return g;
}
window.api = { render: (i) => shoot('c', build(i)) };
window.ready = true;
