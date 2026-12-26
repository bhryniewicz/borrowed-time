// SALA 7, PIĘTRO 3 – nawa archiwum audytu: tarcza zegara jako rozeta, regały akt, kolby ektoplazmy, podest. + brama na pierwszym planie.
import { THREE, mat, glow, box, cyl, mesh, group, flush, rnd, pick, vary } from './kit.js';
const stone = mat({ scale: [1.4, 1.7, 1.4], amp: .7, bump: .35, rough: .92 }), slab = mat({ scale: [1.3, 1.3, 1.3], amp: .65, bump: .22, rough: .62 });
const wood = mat({ scale: [8, 1.2, 8], amp: .6, bump: .15, rough: .8 }), iron = mat({ scale: [4, 4, 4], amp: .55, bump: .2, rough: .5, metal: .35, tint: '#d8a494' });
const brass = mat({ scale: [4, 4, 4], amp: .5, bump: .1, rough: .38, metal: .45, tint: '#8a7a80' }), paper = mat({ scale: [5, 5, 5], amp: .35, bump: .1, side: THREE.DoubleSide });
const clothM = mat({ scale: [3, 1.4, 3], amp: .55, bump: .12, rough: .95, side: THREE.DoubleSide });
const C = { stone: '#5f586c', dark: '#423d4e', iron: '#47454f', bone: '#b9a89c', blood: '#7a1f2a', brass: '#8a6a45', wood: '#4a3438' };
const BIND = ['#7a2433', '#4b3450', '#4b3450', '#454a60', '#43523f', '#5c4238', '#6d5f5c'];
export const LIGHTS = {
  bg: { key: [[-7, 15, 12, 60, 1]], red: [[0, 11, -15.5, 190, 2.2], [0, 6, -11, 26, 1.5], [13.5, 2.2, -4, 26, .4], [12.5, 2.2, -13, 22, .4]], green: [[-11.6, 3.6, -1.0, 34, .7], [-11.6, 3.8, -9.5, 46, .7], [-12.4, 4, -17, 30, .7]], warm: [[-4.9, 1.5, 3.4, 4.6, .15], [5.2, 1.4, 3.2, 4.6, .15], [-7.6, 1.6, -5, 5, .15], [7.4, 1.6, -5, 5, .15]] },
  boss: { key: [[-10, 13.5, 9.5, 170, .8]], red: [[-5.5, 12.5, -7, 95, .8], [6.5, 11.5, -6, 105, .8], [0, 6, -5, 40, .5], [12, 3, -1, 60, .6]], green: [[-11, 2.6, 2.2, 105, .7], [-8, .6, -3, 40, .5]], warm: [[-4.9, 1.2, 4.4, 9, .2], [5.2, 1.1, 4.2, 12, .2]] },
  front: { key: [[-1, 5, 20, 9, .8]], red: [[2, 6, 7, 60, 1.2], [4.6, 1, 8, 14, .5]], green: [[-4.2, 3.0, 12.2, 8, .25], [-5, 2, 6, 34, .6]], warm: [[4.0, .65, 13.4, 1.6, .06]] },
};
group('bg');
// ---------- posadzka ----------
box(slab, [0, -.35, -4], [60, .3, 50], '#17151c');
for (let z = 17, r = 0; z > -20; r++) { const d = rnd(1.5, 2.1); for (let x = -26 - rnd(0, 1.5); x < 26;) { const w = rnd(1.8, 3.2); box(slab, [x + w / 2, -.12 + rnd(-.025, .025), z - d / 2], [w - .07, .24, d - .07], vary('#575064', .25), [rnd(-.008, .008), 0, rnd(-.008, .008)]); x += w; } z -= d; }
// chodnik do podestu
for (let i = 0; i < 26; i++) box(clothM, [Math.sin(i) * .03, .03, 15.4 - i * .5], [3.3 + rnd(-.05, .05), .05, .49], vary('#5a1a26', .2)); for (const k of [-1, 1]) box(clothM, [k * 1.45, .06, 9], [.12, .02, 13], '#7d6450');
// ---------- podest ----------
for (let i = 0; i < 3; i++) { const r = 7.4 - i * .75, y = -.72 + .24 * i + .1; mesh(new THREE.CylinderGeometry(r, r + .06, .24, 40), slab, [0, y - .02, -.6], [0, 0, 0], ['#4c4658', '#544d61', '#5d566b'][i]); }
for (let i = 0; i < 44; i++) { const a = i / 44 * 6.283; for (const k of [0, 1]) box(slab, [Math.sin(a) * (7.5 + k * .8), .03 - k * .06, -.6 + Math.cos(a) * (7.5 + k * .8)], [1.0 + k * .08, .16, .74], vary('#625a70', .22), [0, a, 0]); }
// ---------- filary i żebra ----------
function pillar(x, z) {
  for (const [y, w, h] of [[.35, 2.5, .7], [.85, 2.2, .3], [1.1, 1.95, .22]]) box(stone, [x, y, z], [w, h, w], vary(C.stone));
  for (let y = 1.2; y < 19; y += .85) { mesh(new THREE.CylinderGeometry(.72, .72, .82, 14), stone, [x, y + .42, z], [0, rnd(0, 3), 0], vary(C.stone, .16)); }
  for (let a = 0; a < 4; a++) { const q = a * 1.571 + .785; cyl(stone, [x + Math.cos(q) * .74, 1.1, z + Math.sin(q) * .74], [x + Math.cos(q) * .74, 13, z + Math.sin(q) * .74], .21, vary(C.stone)); }
  for (const [y, w] of [[12.6, 1.9], [12.95, 2.3], [13.25, 2.7]]) box(stone, [x, y, z], [w, .3, w], vary(C.stone));
}
const rib = (p, q, h, m, r, col) => { const n = 26; let l; for (let i = 0; i <= n; i++) { const t = i / n, u = 2 * t - 1, c = [p[0] + (q[0] - p[0]) * t, p[1] + h * Math.pow(1 - Math.pow(Math.abs(u), 1.7), .75), p[2] + (q[2] - p[2]) * t]; if (l) cyl(m, l, c, r, vary(col, .14)); l = c; } };
const PZ = [3.5, -3.5, -10.5, -17]; for (const z of PZ) { pillar(-9.6, z); pillar(9.6, z); rib([-9.6, 13.2, z], [9.6, 13.2, z], 6.2, stone, .38, C.stone); }
for (let i = 0; i < 3; i++) for (const s of [-1, 1]) { rib([s * 9.6, 13.2, PZ[i]], [s * 9.6, 13.2, PZ[i + 1]], 3, stone, .34, C.stone); rib([s * 9.6, 13.2, PZ[i]], [-s * 9.6, 13.2, PZ[i + 1]], 6, stone, .2, C.dark); }
// ---------- regały akt między filarami (boki i tył) ----------
function shelf(x, z, w, h, ry, y0 = 0) {
  const c = Math.cos(ry), s = Math.sin(ry), at = (u, y, d) => [x + u * c + d * s, y0 + y, z - u * s + d * c], R = [0, ry, 0];
  box(wood, at(0, h / 2, -.42), [w, h, .1], '#1d181f', R); const n = Math.round(w / 1.6); for (let i = 0; i <= n; i++) box(wood, at(-w / 2 + w * i / n, h / 2, 0), [.13, h, .9], vary(C.wood), R);
  for (let y = 0; y < h - .3; y += .82) { box(wood, at(0, y + .05, 0), [w, .1, .95], vary(C.wood), R); for (let u = -w / 2 + .1; u < w / 2 - .15;) { const m = rnd(), b = rnd(.10, .2), t = rnd(.5, .66); if (m < .08) { u += rnd(.2, .5); continue; } if (m < .16) { box(paper, at(u + .3, y + .2, .1), [.55, .24, .6], vary('#8d7f78', .2), R); u += .62; continue; } box(clothM, at(u + b / 2, y + .1 + t / 2, .05), [b - .012, t, .7], vary(pick(BIND), .3), [0, ry, rnd(-.03, .03)]); if (rnd() < .6) box(paper, at(u + b / 2, y + .42, .405), [b * .6, .16, .01], vary('#a59488', .2), R); u += b; } }
}
for (const s of [-1, 1]) for (const z of [0, -7, -13.8]) shelf(s * 12.6, z, 5.6, 11, s * -Math.PI / 2);
// ---------- ściana tylna: rozeta-zegar ----------
const RZ = -20, RY = 10.6, RR = 6.1;
for (let y = 0; y < 22; y += .9) for (let x = -24 - rnd(0, 1); x < 24;) { const w = rnd(1.4, 2.2); if (Math.hypot(x + w / 2, y + .45 - RY) > RR + .5) box(stone, [x + w / 2, y + .45, RZ - .4 + rnd(-.05, .05)], [w - .06, .85, .8], vary(C.dark, .2)); x += w; }
mesh(new THREE.RingGeometry(RR - .1, 9.5, 64), stone, [0, RY, RZ - .25], [0, 0, 0], C.dark);
shelf(-6.2, RZ + .7, 7, 3.4, 0); shelf(6.2, RZ + .7, 7, 3.4, 0);
{
  const disc = (r, z, m, x = 0, y = 0, n = 48) => mesh(new THREE.CircleGeometry(r, n), m, [x, RY + y, z]);
  disc(RR, RZ - .35, glow('#c8201c', .30)); disc(RR * .80, RZ - .33, glow('#e8301e', .46)); disc(RR * .42, RZ - .31, glow('#ff6a34', .70));
  const ring = (r, t, col, z = 0) => mesh(new THREE.TorusGeometry(r, t, 8, 72), iron, [0, RY, RZ + z], [0, 0, 0], col);
  ring(RR + .1, .42, C.stone, -.1); ring(RR - .35, .14, C.brass, .1); ring(RR * .78, .12, C.iron, .05); ring(RR * .44, .13, C.brass, .1); ring(.75, .2, C.brass, .2);
  for (let i = 0; i < 28; i++) { const a = i / 28 * 6.283; box(stone, [Math.cos(a) * (RR + .65), RY + Math.sin(a) * (RR + .65), RZ - .05], [.62, .72, .5], vary(C.stone), [0, 0, a]); }   // zęby koła
  for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283, c = Math.cos(a), s = Math.sin(a); cyl(iron, [c * .7, RY + s * .7, RZ], [c * RR, RY + s * RR, RZ], .10, C.iron); const b = a + .2618, rr = RR * .61; mesh(new THREE.TorusGeometry(RR * .15, .07, 6, 24), iron, [Math.cos(b) * rr, RY + Math.sin(b) * rr, RZ + .02], [0, 0, 0], C.iron); box(brass, [Math.cos(a) * RR * .88, RY + Math.sin(a) * RR * .88, RZ + .16], [.95, .26, .1], C.brass, [0, 0, a]); }
}
// piszczałki / rury mosiężne po bokach rozety
for (const s of [-1, 1]) for (let i = 0; i < 7; i++) { const x = s * (7.6 + i * .78), h = 15.5 - i * 1.15 + (i % 2) * .5; cyl(brass, [x, 3.6, RZ + .7], [x, h, RZ + .7], .30, vary(C.brass, .15)); cyl(brass, [x, h - .4, RZ + .7], [x, h, RZ + .7], .37, C.brass); cyl(iron, [x, 3.6, RZ + .7], [x, 4.4, RZ + .7], .36, C.iron); }
// ---------- kolby ektoplazmy (lewa strona) i paleniska akt (prawa) ----------
for (const [x, z] of [[-11.5, .2], [-11.5, -7.2], [-12, -14.5]]) {
  mesh(new THREE.CylinderGeometry(.95, 1.15, 1.1, 16), iron, [x, .55, z], [0, 0, 0], C.iron); mesh(new THREE.CylinderGeometry(.95, .95, .5, 16), brass, [x, 5.6, z], [0, 0, 0], C.brass); cyl(brass, [x, 5.8, z], [x, 9.5, z], .28, C.brass);
  mesh(new THREE.CylinderGeometry(.78, .78, 4.3, 24), glow('#4fd06a', .40), [x, 3.25, z]); for (let i = 0; i < 4; i++) { const a = i * 1.571 + .5; cyl(iron, [x + Math.cos(a) * .88, 1, z + Math.sin(a) * .88], [x + Math.cos(a) * .88, 5.5, z + Math.sin(a) * .88], .07, C.iron); } for (const y of [2.4, 4]) mesh(new THREE.TorusGeometry(.87, .07, 6, 28), iron, [x, y, z], [Math.PI / 2, 0, 0], C.iron);
}
for (const z of [.2, -7.2]) { const x = 11.9; box(iron, [x, 2, z], [1.6, 4, 2.6], C.iron); cyl(iron, [x, 4, z], [x, 12, z], .5, C.iron); mesh(new THREE.CircleGeometry(.85, 24), glow('#ff4a20', .75), [x - .83, 1.9, z], [0, -Math.PI / 2, 0]); mesh(new THREE.TorusGeometry(.95, .13, 8, 28), brass, [x - .84, 1.9, z], [0, Math.PI / 2, 0], C.brass); for (let i = -2; i < 3; i++) cyl(iron, [x - .9, 1.05, z + i * .32], [x - .9, 2.75, z + i * .32], .06, '#1b1a1d'); }
// ---------- proporce, łańcuchy, stosy, świece ----------
const banner = (x, y, z, w, h, col) => { const g = new THREE.PlaneGeometry(w, h, 12, 20), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const u = p.getX(i) / w, v = .5 - p.getY(i) / h; p.setZ(i, .1 * Math.sin(u * 9 + v * 3) * v); if (v > .95) p.setY(i, p.getY(i) - (.5 - Math.abs(u)) * w * .7); } g.computeVertexNormals(); mesh(g, clothM, [x, y - h / 2, z], [0, 0, 0], col); cyl(iron, [x - w * .6, y, z], [x + w * .6, y, z], .07, C.iron);
  box(clothM, [x, y - h * .42, z + .13], [w * .09, h * .42, .02], '#8d7f78'); box(clothM, [x, y - h * .36, z + .13], [w * .42, h * .05, .02], '#8d7f78'); mesh(new THREE.TorusGeometry(w * .2, w * .035, 6, 20), clothM, [x, y - h * .36, z + .13], [0, 0, 0], '#8d7f78'); };
for (const s of [-1, 1]) { banner(s * 9.6, 11.6, 4.4, 1.7, 5.4, '#641d2a'); banner(s * 9.6, 11.6, -2.6, 1.7, 5.4, '#641d2a'); banner(s * 9.6, 11.6, -9.6, 1.7, 5, '#641d2a'); }
const chain = (x, y0, y1, z, r = .13) => { for (let y = y0, i = 0; y < y1; y += r * 2.6, i++) mesh(new THREE.TorusGeometry(r, r * .28, 6, 12), iron, [x, y, z], [0, (i % 2) * 1.571, 0], C.iron).scale.y = 1.45; };
chain(-6.7, 8.2, 18, -4, .16); chain(6.9, 9.2, 18, -5, .16); chain(-3.1, 12.5, 18, -8, .14);
export function stack(x, z, n, w = .9, y0 = 0) { let y = y0; for (let i = 0; i < n; i++) { const h = rnd(.06, .2), q = rnd() < .55; box(q ? paper : clothM, [x + rnd(-.06, .06), y + h / 2, z + rnd(-.06, .06)], [w * rnd(.85, 1.05), h, w * .75], vary(q ? '#97877e' : pick(BIND), .2), [0, rnd(-.2, .2), 0]); y += h; } }
const CF = []; const candle = (x, y, z, h) => { cyl(paper, [x, y, z], [x, y + h, z], .085, vary('#a8322e', .15)); const f = mesh(new THREE.SphereGeometry(.07, 10, 8), glow('#ffb45a', 2.6), [x, y + h + .16, z]); f.scale.y = 2.2; CF.push(f); };
for (const [x, z, n] of [[-6.6, 4.2, 14], [-7.5, 5, 22], [-8.2, 3.4, 30], [6.9, 4.6, 18], [7.9, 4, 27], [7.2, 6.2, 9], [-5.8, 6.4, 8], [8.6, 6.4, 14], [-8.9, 7, 12], [-6.5, -6, 26], [6.4, -6.5, 30], [5, -9, 18], [-5, -9, 20]]) stack(x, z, n, rnd(.85, 1.15));
for (const [x, z] of [[-4.9, 3.4], [5.2, 3.2], [-7.6, -5], [7.4, -5]]) for (let i = 0; i < 6; i++) candle(x + rnd(-.65, .65), z > 0 ? .02 : 0, z + rnd(-.45, .45), rnd(.3, 1.1));
for (let i = 0; i < 70; i++) { const x = rnd(-11, 11), z = rnd(2, 15); if (Math.abs(x) < 1.8 && rnd() < .7) continue; box(paper, [x, .06 + rnd(0, .02), z], [.42, .012, .58], vary('#7d6f6a', .25), [rnd(-.08, .08), rnd(0, 6), rnd(-.08, .08)]); }

group('front');
// ---------- próg: ostrołuk, uchylona krata, latarnia ----------
{
  const z = 13, hw = 4.85, sp = 3.0, s = new THREE.Shape(); s.moveTo(-9, -3); s.lineTo(9, -3); s.lineTo(9, 9); s.lineTo(-9, 9);
  const h = new THREE.Path(); h.moveTo(-hw, -2); h.lineTo(-hw, sp); h.quadraticCurveTo(-hw, 5.2, 0, 6.6); h.quadraticCurveTo(hw, 5.2, hw, sp); h.lineTo(hw, -2); s.holes.push(h);
  mesh(new THREE.ExtrudeGeometry(s, { depth: .7, bevelEnabled: true, bevelSize: .06, bevelThickness: .06, curveSegments: 30 }), stone, [0, 0, z], [0, 0, 0], '#4a4456');
  for (const k of [-1, 1]) {
    for (let y = -.5, i = 0; y < sp; y += .52, i++) box(stone, [k * (hw + .22 + (i % 2) * .1), y + .26, z + .5], [.52 + (i % 2) * .2, .48, .8], vary(C.stone, .2));
    for (let i = 0; i < 8; i++) { const t = (i + .5) / 8, x = hw * (1 - t * t), y = (1 - t) ** 2 * sp + 2 * t * (1 - t) * 5.2 + t * t * 6.6, dx = -2 * hw * t, dy = -2 * (1 - t) * sp + 2 * (1 - 2 * t) * 5.2 + 2 * t * 6.6, a = Math.atan2(dy, dx), l = Math.hypot(dx, dy); const X = hw * ((1 - t) ** 2 + 2 * t * (1 - t)); box(stone, [k * (X + .2 * Math.sin(a)), y - .2 * Math.cos(a), z + .5], [l / 8 * .96 + .05, .5, .8], vary(C.stone, .2), [0, 0, k * a]); }
    // skrzydło kraty otwarte do środka
    const an = 1.60, ux = -k * Math.cos(an), uz = -Math.sin(an), P = (u, y) => [k * (hw - .02) + ux * u, y, z - .05 + uz * u];
    for (let i = 0; i <= 7; i++) { const u = .08 + i * .42, top = 2.75 + .95 * Math.pow(i / 7, .8); cyl(iron, P(u, -.1), P(u, top), .052, vary(C.iron)); mesh(new THREE.ConeGeometry(.10, .34, 6), iron, P(u, top + .15), [0, 0, 0], C.iron); }
    for (const y of [.25, 1.35, 2.5]) { cyl(iron, P(0, y), P(3.1, y), .065, C.iron); } for (let i = 0; i < 7; i++) mesh(new THREE.TorusGeometry(.17, .03, 6, 18), iron, P(.29 + i * .42, 1.62), [0, k * (Math.PI / 2 - an), 0], C.iron);
  }
  // latarnia z ektoplazmą
  const lx = -4.25, ly = 3.05, lz = z + .3; for (let y = ly + .5, i = 0; y < 6.2; y += .16, i++) mesh(new THREE.TorusGeometry(.055, .016, 6, 10), iron, [lx, y, lz], [0, (i % 2) * 1.571, 0], C.iron).scale.y = 1.5;
  mesh(new THREE.ConeGeometry(.34, .26, 8), iron, [lx, ly + .36, lz], [0, 0, 0], C.iron); mesh(new THREE.CylinderGeometry(.30, .25, .12, 8), iron, [lx, ly - .42, lz], [0, 0, 0], C.iron); mesh(new THREE.CylinderGeometry(.16, .19, .56, 12), glow('#63e07c', .8), [lx, ly - .06, lz]);
  for (let i = 0; i < 6; i++) { const a = i * 1.047; cyl(iron, [lx + Math.cos(a) * .26, ly - .4, lz + Math.sin(a) * .26], [lx + Math.cos(a) * .28, ly + .28, lz + Math.sin(a) * .28], .02, C.iron); }
}
flush();
