// Pieczęć NIMB z góry: f0 – roztopiony biały lak na wstążce, f1 – tłok wciśnięty (rączka w skosie), f2 – gotowy odcisk.
import { THREE, mat, mesh, group, scene } from './kit.js';
import { slab } from './shapes.js';
const wax = mat({ scale: [4, 4, 4], amp: .14, bump: .03, rough: .38, color: '#e6e0ec', tint: '#dfe6f8' });
const brass = mat({ scale: [6, 6, 6], amp: .4, bump: .06, rough: .32, metal: .4, color: '#c79f52' });
const blue = mat({ scale: [5, 5, 5], amp: .3, bump: .04, rough: .4, color: '#2f63b0' });
const rib = mat({ scale: [12, 3, 5], amp: .35, bump: .08, rough: .8, color: '#3f7ac8', side: THREE.DoubleSide });
const CY = .18, st = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const bx = (x, y, cx, cy, w, h) => Math.hypot(Math.max(Math.abs(x - cx) - w, 0), Math.max(Math.abs(y - cy) - h, 0)) + Math.min(0, Math.max(Math.abs(x - cx) - w, Math.abs(y - cy) - h));
function sign(x, y) { // odległość od znaku: chmurka-klucz, z dziurką
  x /= .46; y /= .46; let d = 9;
  for (const [a, b, r] of [[-.50, .38, .27], [-.24, .62, .32], [.16, .72, .36], [.50, .46, .29], [0, .40, .34]]) d = Math.min(d, Math.hypot(x - a, y - b) - r);
  d = Math.min(d, bx(x, y, 0, .25, .56, .12), bx(x, y, 0, -.38, .085, .58), bx(x, y, 0, .02, .19, .06), bx(x, y, .20, -.84, .19, .08), bx(x, y, .16, -.58, .15, .07));
  return Math.max(d, -(Math.hypot(x, y - .52) - .13), -bx(x, y, 0, .36, .05, .14)) * .46;
}
function blob(R, H, pressed) {
  const N = 230, g = new THREE.PlaneGeometry(2.4, 2.4, N, N), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), a = Math.atan2(y, x), r = Math.hypot(x, y);
    const e = R * (1 + .035 * Math.sin(a * 3 + .6) + .03 * Math.sin(a * 5 + 2) + .018 * Math.sin(a * 9 + 1) + .10 * Math.pow(Math.max(0, Math.cos(a + 2.2)), 14) + .07 * Math.pow(Math.max(0, Math.cos(a - .5)), 22));
    const t = Math.min(1, r / e); let z = r >= e ? -.6 : H * Math.pow(1 - Math.pow(t, 3.2), .5);
    if (pressed && r < e) { const w = .70 + .008 * Math.sin(a * 4); z = z * st(w - .02, w + .06, r) + .10 * (1 - st(w - .02, w + .06, r)) + .05 * Math.exp(-(((r - w - .08) / .05) ** 2));
      z += .07 * (1 - st(-.012, .016, Math.abs(r - .60) - .012)); z += .17 * (1 - st(-.03, .012, sign(x, y + .02))); }
    p.setZ(i, z);
  }
  { const ix = [...g.index.array], keep = []; for (let i = 0; i < ix.length; i += 3) if (Math.max(p.getZ(ix[i]), p.getZ(ix[i + 1]), p.getZ(ix[i + 2])) > -.5) keep.push(ix[i], ix[i + 1], ix[i + 2]); g.setIndex(keep); } // bez płaszczyzny wokół plamy
  for (let i = 0; i < p.count; i++) if (p.getZ(i) < -.5) p.setZ(i, -.02);
  g.computeVertexNormals(); mesh(g, wax, [0, CY, .02]);
}
function ribbon() {
  for (const [x, r, L] of [[-.24, -.20, 1.12], [.22, .24, 1.0]]) { const g = new THREE.PlaneGeometry(.34, L, 6, 24), p = g.attributes.position;
    for (let i = 0; i < p.count; i++) { const u = p.getX(i) / .17, v = .5 - p.getY(i) / L; if (v > .99) p.setY(i, p.getY(i) + (1 - Math.abs(u)) * .13); p.setZ(i, -.06 + .035 * Math.sin(v * 9 + x * 9) + .02 * u); }
    g.computeVertexNormals(); g.translate(0, -L / 2, 0); mesh(g, rib, [x * .6, CY - .1, 0], [0, 0, r]); }
}
group('f0'); ribbon(); blob(.70, .30, false);
group('f1'); ribbon(); blob(.92, .20, false);
{ const sh = new THREE.Matrix4().set(1, 0, .16, 0, 0, 1, .40, 0, 0, 0, 1, 0, 0, 0, 0, 1);
  const lathe = (pts, m) => { const g = new THREE.LatheGeometry(pts.map((q) => new THREE.Vector2(...q)), 56); g.rotateX(Math.PI / 2); g.applyMatrix4(sh); g.computeVertexNormals(); mesh(g, m, [0, CY, .12]); };
  lathe([[0, 0], [.72, 0], [.74, .04], [.74, .16], [.70, .20], [.46, .24], [.24, .34], [.17, .46]], brass);
  lathe([[.13, .44], [.17, .56], [.25, .80], [.28, 1.05], [.22, 1.28], [.13, 1.38]], blue); lathe([[.18, .44], [.21, .48], [.18, .54]], brass);
  lathe([[.13, 1.36], [.19, 1.40], [.20, 1.48], [.12, 1.56], [0, 1.58]], brass); }
group('f2'); ribbon(); blob(.90, .22, true);
const P = { key: [[-3.2, 3.6, 3.4, 26, .5]], fill: [[3, -2, 4, 16, .8]] };
export const LIGHTS = { f0: P, f1: P, f2: P }, SPAN = 3, ZC = 0;
