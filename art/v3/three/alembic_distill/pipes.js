// `pipes` – rury wokół maszyny destylacji (panel 519×1080, y w dół): proste, grube, szare kształtki i szklane odcinki,
// w których gra puszcza neonowy płyn (shaders/alembic_pipes.gdshader). Osie rur te same co PATHS w pack_panel.py.
// Części: 1 szkło, 2 kształtki, 3 kołnierze, 4 śruby.
import * as THREE from 'three';
import { solids } from './solids.js';

const W = 519, H = 1080, L = 74, R = 445, GR = 12;
const { V, mesh, ring, box, tube, shoot } = solids(W, H, 4);
const DOWN = 0, SIDE = Math.PI / 2;

export async function make() {
  const g = new THREE.Group();
  const bolt = (x, y, z = 20) => { const m = mesh(new THREE.SphereGeometry(2, 16, 12), 4); m.position.copy(V(x, y, z)); g.add(m); };
  const glass = (a, b) => {  // prosta rura
    const m = mesh(new THREE.CylinderGeometry(GR, GR, Math.hypot(b[0] - a[0], b[1] - a[1]), 40, 1, true), 1);
    m.position.copy(V((a[0] + b[0]) / 2, (a[1] + b[1]) / 2));
    if (a[1] === b[1]) m.rotation.z = SIDE;
    g.add(m);
  };
  // kołnierz: dwa grube pierścienie z rowkiem; `half` – pół długości
  const collar = (x, y, a, half = 9, r = 17) => {
    const p = [[-half, GR - 2], [-half, r - 2], [-half + 2, r], [-2, r], [-1.2, r - 3], [1.2, r - 3], [2, r], [half - 2, r], [half, r - 2], [half, GR - 2]];
    g.add(ring(x, y, a, p, 3));
  };
  // zasilanie: herb → bęben
  glass([259, 188], [259, 240]);
  collar(259, 196, DOWN, 7); collar(259, 228, DOWN, 8);
  for (const [x, s] of [[L, 1], [R, -1]]) {
    glass([x, 214], [x, 880]);
    // gniazdo w głowicy filaru
    g.add(ring(x, 226, DOWN, [[-12, 10], [-12, 19], [-10, 21], [8, 21], [10, 19], [10, 12]], 2));
    collar(x, 314, DOWN); collar(x, 566, DOWN); collar(x, 680, DOWN);
    // trójniki: do bębna i do tabliczek
    for (const [y, to] of [[440, 106], [771, 108]]) {
      const x1 = x === L ? to : 519 - to, xm = (x + x1) / 2;
      g.add(ring(x, y, DOWN, [[-25, 12], [-25, 16], [-23, 18], [-14, 18], [-12, 15], [12, 15], [14, 18], [23, 18], [25, 16], [25, 12]], 2));
      g.add(ring(xm, y, SIDE, [[-Math.abs(x1 - x) / 2, 12], [Math.abs(x1 - x) / 2, 12]], 2));
      g.add(ring(x1 - s * 5, y, SIDE, [[-5, 10], [-5, 15], [-3, 17], [3, 17], [5, 15], [5, 10]], 3));
      bolt(x, y);
    }
    // kolano i dół
    const e = [];
    for (let i = 0; i <= 12; i++) { const a = i / 12 * Math.PI / 2; e.push([x + s * 45 * (1 - Math.cos(a)), 880 + 45 * Math.sin(a)]); }
    g.add(tube([[x, 876], ...e, [x + s * 49, 925]], GR, 1));
    collar(x, 872, DOWN); collar(x + s * 53, 925, SIDE);
    glass([x + s * 45, 925], [259, 925]);
  }
  // spotkanie obu nitek
  g.add(ring(259, 925, SIDE, [[-30, 12], [-30, 16], [-28, 18], [-20, 18], [-18, 15], [18, 15], [20, 18], [28, 18], [30, 16], [30, 12]], 2));
  bolt(259, 925);
  return { frames: 1, render: () => shoot('pipes', g) };
}
