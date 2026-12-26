// Pierwszy plan: ościeże bramy, uchylona krata, łańcuch, latarnia z ektoplazmą, próg.
import { THREE, group, mat, mesh, glow, flush, box, cyl, rnd, vary } from './kit.js';
group('front');
const Z = 11, stone = mat({ scale: [3, 3, 3], amp: .7, bump: .6 }), iron = mat({ scale: [7, 7, 7], amp: .7, bump: .3, rough: .45, metal: .35 }), S = '#6d6674', IR = '#4d4753';
// przy z=11 jest 260 px/jm; kadr: x ±3.69, y od 1.25 do 5.4
const L = -3.12, R = 3.2, AY = 3.7;
for (const [x, s] of [[L, -1], [R, 1]]) for (let i = 0; i < 9; i++) { const w = i % 2 ? .85 : 1.05; box(stone, [x + s * w / 2, 1.0 + i * .42, Z], [w, .4, .7], vary(S, .16), [0, 0, rnd(-.012, .012)]); }
{ const C = (L + R) / 2, HW = (R - L) / 2, rr = 2.35; for (const s of [-1, 1]) for (let i = 0; i < 7; i++) { const a = (i + .5) / 7 * 1.45, rad = .42; const px = C + s * (HW - rr + Math.cos(a) * (rr + rad)), py = AY + Math.sin(a) * (1.9 + rad); box(stone, [px, py, Z], [.9, .53, .7], vary(S, .16), [0, 0, s * a * .92]); } }
for (let i = 0; i < 5; i++) box(stone, [-3.4 + i * 1.7, .93, Z + .35], [1.66, .42, .8], vary(S, .15), [0, rnd(-.02, .02), 0]);
// krata uchylona do środka (prawa strona), w skrócie
{ const h = [R - .02, Z - .3], a = 1.12, P = (t) => [h[0] - Math.cos(a) * t * 1.9, h[1] - Math.sin(a) * t * 1.9]; for (let i = 0; i <= 6; i++) { const [x, z] = P(i / 6); cyl(iron, [x, .9, z], [x, 4.7 - .25 * (i / 6) ** 2 * 2, z], .038, IR); mesh(new THREE.ConeGeometry(.07, .28, 6), iron, [x, 4.85 - .5 * (i / 6) ** 2, z], [0, 0, 0], IR); } for (const y of [1.45, 2.7, 4.2]) { const [x, z] = P(0), [x1, z1] = P(1); cyl(iron, [x, y, z], [x1, y, z1], .05, IR); } const [x, z] = P(.93); box(iron, [x, 2.55, z], [.1, .4, .3], '#8a6038', [0, a, 0]); }
// łańcuch i latarnia (lewa strona)
const cx = -2.72; for (let i = 0; i < 16; i++) mesh(new THREE.TorusGeometry(.055, .015, 6, 12), iron, [cx, 4.42 + i * .092, Z + .1], [0, i % 2 ? 1.57 : .2, 0], IR).scale.set(.75, 1.2, 1);
{ const y = 3.95; mesh(new THREE.ConeGeometry(.2, .2, 6), iron, [cx, y + .36, Z + .1], [0, .3, 0], IR); cyl(iron, [cx, y - .27, Z + .1], [cx, y - .2, Z + .1], .19, IR); mesh(new THREE.CylinderGeometry(.125, .125, .44, 16), glow('#62ff70', .75), [cx, y + .03, Z + .1]); for (let i = 0; i < 6; i++) { const a = i * 1.047 + .3; cyl(iron, [cx + Math.cos(a) * .17, y - .22, Z + .1 + Math.sin(a) * .17], [cx + Math.cos(a) * .17, y + .28, Z + .1 + Math.sin(a) * .17], .015, IR); } }
flush();
export const LANT = [cx, 3.95, Z + .3];
