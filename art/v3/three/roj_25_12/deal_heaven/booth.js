// Stoisko NIMB: biały, sterylny kantorek wstawiony w loch. Pan Klemens stoi za ladą (x = 3,1; blat y = 2,1).
import { THREE, mat, glow, mesh, group, box, cyl, rnd, pick, vary, G, flush } from './kit.js';
import { V, tube, slab, emblem } from './shapes.js';
group('b'); const root = G.b, CX = 3.1, DX = 2.62 /* tarcza w głębi: poprawka na perspektywę */, TOP = 2.1;
const white = mat({ scale: [1.6, 1.6, 1.6], amp: .28, bump: .04, rough: .55, color: '#d3d1dc', tint: '#e4e8f6' });
const panel = mat({ scale: [2, 2, 2], amp: .25, bump: .03, rough: .6, color: '#a9adc4' });
const back = mat({ scale: [1.5, 1.5, 1.5], amp: .3, bump: .04, rough: .8, color: '#6d7ea6' });
const blue = mat({ scale: [3, 3, 3], amp: .3, bump: .05, rough: .5, color: '#2f5c9e' });
const brass = mat({ scale: [5, 5, 5], amp: .45, bump: .1, rough: .4, metal: .35, color: '#b08a48' });
const stone = mat({ scale: [2.2, 2.2, 2.2], amp: .6, bump: .30, rough: .95, color: '#ffffff' });
const paper = mat({ scale: [4, 4, 4], amp: .25, bump: .03, rough: .9, color: '#ffffff' });
const iron = mat({ scale: [4, 4, 4], amp: .5, bump: .15, rough: .6, color: '#3b3848' });
const leaf = mat({ scale: [6, 3, 6], amp: .4, bump: .08, rough: .7, color: '#4f6f80', side: THREE.DoubleSide });
const petal = mat({ scale: [6, 6, 6], amp: .15, bump: .04, rough: .7, color: '#efeaf4', side: THREE.DoubleSide });
const rope = mat({ scale: [9, 9, 9], amp: .4, bump: .15, rough: .9, color: '#355f9c' });

// --- loch: mur z bloków, ciemny łuk po prawej, posadzka ---
const arc2 = (x, y) => { const dx = Math.abs(x - 10.9); return y < 4.6 ? dx < 1.75 : Math.hypot(dx + 1.6, y - 4.6) < 3.35; };
for (let r = 0; r < 19; r++) { const y = .32 + r * .66; for (let x = -4 + (r % 2) * .6; x < 19;) { const w = rnd(1.0, 1.7), c = x + w / 2; if (!arc2(c, y)) box(stone, [c, y, -4 + rnd(-.07, .07)], [w - .06, .60, .8], vary(pick(['#4a4558', '#413c4f', '#544d62']), .14), [0, 0, rnd(-.008, .008)]); x += w; } }
for (let i = 0; i < 15; i++) { const t = (i + .5) / 15, s = i < 8 ? -1 : 1, a = (i < 8 ? i / 8 : (14 - i) / 7) * 1.06; box(stone, [10.9 + s * (-1.6 + 3.6 * Math.cos(a)), 4.6 + 3.6 * Math.sin(a), -3.7], [.62, .46, .9], vary('#625a70', .1), [0, 0, s * a]); }
box(stone, [10.9, 7.62, -3.65], [.62, .95, .95], '#6a6278'); // zwornik
for (const s of [-1, 1]) for (let k = 0; k < 7; k++) box(stone, [10.9 + s * 2.0, .35 + k * .66, -3.7], [.62, .6, .9], vary('#5c5469', .1));
mesh(new THREE.PlaneGeometry(10, 12), mat({ color: '#15131d', amp: .2 }), [10.9, 5, -6]);
for (let i = 0; i < 6; i++) cyl(iron, [9.4 + i * .6, 0, -4.6], [9.4 + i * .6, 8, -4.6], .05, '#ffffff'); for (const y of [2.6, 4.8]) cyl(iron, [9, y, -4.6], [13, y, -4.6], .045, '#ffffff');
for (let z = -4; z < 6; z += 1.5) for (let x = -3 + ((z * 2) % 2) * .4; x < 18; x += 1.9) box(stone, [x, -.15, z], [1.84, .3, 1.44], vary('#4d475a', .12));

// --- fasada: biały front z ostrołukiem ---
const s = new THREE.Shape(); s.moveTo(-.9, 1.6); s.lineTo(7.0, 1.6); s.lineTo(7.0, 11.4); s.lineTo(-.9, 11.4); s.closePath();
const arch = (w, y0, y1) => { const p = new THREE.Path(), r = (w * w + (y1 - y0) ** 2) / (2 * w), a = Math.asin((y1 - y0) / r); p.moveTo(CX - w, 1.6); p.lineTo(CX - w, y0); p.absarc(CX - w + r, y0, r, Math.PI, Math.PI - a, true); p.absarc(CX + w - r, y0, r, a, 0, true); p.lineTo(CX + w, 1.6); p.closePath(); return p; };
s.holes.push(arch(2.72, 6.5, 9.75)); mesh(new THREE.ExtrudeGeometry(s, { depth: .5, bevelThickness: .05, bevelSize: .05, bevelSegments: 2, curveSegments: 40 }), white, [0, 0, -.9]);
for (const [w, y1, r, m, z] of [[2.86, 9.93, .11, white, -.32], [3.08, 10.2, .05, brass, -.34]]) tube(m, arch(w, 6.5, y1).getSpacedPoints(120).slice(0, -1).filter((p) => p.y > 1.7).map((p) => [p.x, p.y, z]), r, undefined, undefined, false, 160);
for (const x of [CX - 3.42, CX + 3.42]) { // pilastry z pionową świetlówką
  mesh(slab(.62, 8.2, .5, .06), white, [x, 5.6, -.25]); mesh(slab(.84, .30, .75, .05), white, [x, 9.75, -.2]); mesh(slab(.76, .16, .66, .05), blue, [x, 9.50, -.2]);
  mesh(slab(.30, 6.0, .08, .14), blue, [x, 6.0, .03]); cyl(glow('#9fd0ff', 1), [x, 3.3, .13], [x, 8.7, .13], .065, '#ffffff');
  for (const y of [3.2, 8.8]) cyl(brass, [x, y - .12, .13], [x, y + .12, .13], .10, '#ffffff');
}
// --- wnęka: przegródki na akta i podświetlona tarcza za głową ---
mesh(new THREE.PlaneGeometry(9, 12), back, [CX, 5.5, -3]);
for (const sd of [-1, 1]) for (let i = 0; i < 3; i++) for (let j = 0; j < 9; j++) {
  const x = CX + sd * (1.62 + i * .72), y = 2.7 + j * .72, z = -2.55; if (j > 2 && i === 0) continue;
  box(white, [x, y - .34, z], [.72, .045, .8], '#c8cada'); box(white, [x - .345, y, z], [.045, .7, .8], '#c8cada'); box(white, [x + .345, y, z], [.045, .7, .8], '#c8cada'); box(back, [x, y, z - .3], [.7, .7, .05], '#55648c');
  for (let q = -.28, n = 0; q < .24 && n < 7; n++) { const w = rnd(.05, .10); if (rnd() < .82) box(paper, [x + q + w / 2, y - .32 + .26, z + .05], [w * .85, rnd(.42, .56), .55], pick(['#d9d5e2', '#c5c9dc', '#8fa3cc', '#e6dfe6', '#3e67a6']), [0, 0, rnd(-.05, .05)]); q += w; }
}
mesh(new THREE.CircleGeometry(1.86, 72), glow('#8fb4e4', .62), [DX, 6.85, -2.86]); mesh(new THREE.TorusGeometry(1.92, .13, 14, 90), white, [DX, 6.85, -2.75]); mesh(new THREE.TorusGeometry(1.45, .035, 10, 80), brass, [DX, 6.85, -2.78]);
for (let i = 0; i < 24; i++) { const a = i / 24 * 6.283; box(i % 2 ? white : blue, [DX + Math.cos(a) * 1.66, 6.85 + Math.sin(a) * 1.66, -2.78], [i % 2 ? .24 : .34, .05, .06], '#ffffff', [0, 0, a]); }
// --- znak na szczycie, gzyms ---
mesh(slab(8.2, .34, 1.2, .06), white, [CX, 10.62, -.4]); mesh(new THREE.CylinderGeometry(.66, .66, .16, 48), blue, [CX, 10.02, -.06], [Math.PI / 2, 0, 0]); mesh(new THREE.TorusGeometry(.67, .07, 12, 60), brass, [CX, 10.02, .02]); emblem(white, [CX, 9.98, .10], .46, root);
// --- lada ---
mesh(slab(8.6, .24, 2.7, .1), white, [CX + .1, TOP - .12, 1.95]); mesh(slab(8.3, .10, 2.5, .05), blue, [CX + .1, TOP - .29, 1.95]);
mesh(slab(8.0, 3.2, .3, .05), white, [CX + .1, .15, 2.75]); mesh(slab(.3, 3.2, 2.2, .05), white, [CX + 4.0, .15, 1.8]);
for (let i = 0; i < 5; i++) { const x = CX + (i - 2) * 1.52; if (i === 2) continue; mesh(slab(1.26, 1.32, .06, .06), panel, [x, .92, 2.92]); mesh(slab(1.04, 1.10, .06, .05), white, [x, .92, 2.95]); }
mesh(slab(1.0, 1.0, .08, .5), blue, [CX, 1.34, 2.93]); mesh(new THREE.TorusGeometry(.49, .045, 12, 60), brass, [CX, 1.34, 2.98]); emblem(white, [CX, 1.32, 3.02], .35, root);
// rzeczy na ladzie: dzwonek, akta, lilia
{ const x = 5.62, z = 2.75; mesh(new THREE.SphereGeometry(.26, 28, 14, 0, 6.3, 0, 1.57), brass, [x, TOP + .06, z]); mesh(new THREE.CylinderGeometry(.33, .36, .07, 32), blue, [x, TOP + .035, z]); mesh(new THREE.SphereGeometry(.05, 12, 8), white, [x, TOP + .35, z]); }
{ let y = TOP; for (let i = 0; i < 9; i++) { const h = rnd(.05, .10); box(paper, [6.55 + rnd(-.06, .06), y + h / 2, 1.7 + rnd(-.05, .05)], [1.05, h - .012, .8], pick(['#dcd6e2', '#c2c7dc', '#7f97c6', '#e7e0e8']), [0, rnd(-.12, .12), 0]); y += h; } }
{ const x = 7.0, z = 2.5; mesh(new THREE.LatheGeometry([[0, 0], [.20, 0], [.27, .24], [.22, .46], [.25, .52], [.19, .5]].map((q) => new THREE.Vector2(...q)), 28), white, [x, TOP, z]);
  for (let i = 0; i < 5; i++) { const a = i * 1.3, dx = Math.cos(a) * .42, dz = Math.sin(a) * .3, h = 1.25 + rnd(-.25, .35); tube(leaf, [[x, TOP + .4, z], [x + dx * .4, TOP + h * .6, z + dz * .4], [x + dx, TOP + h, z + dz]], .022, undefined, undefined, false, 12);
    for (let k = 0; k < 6; k++) { const g = new THREE.SphereGeometry(1, 10, 8); g.scale(.055, .20, .02); g.translate(0, .16, 0); const o = mesh(g, petal, [x + dx, TOP + h, z + dz]); o.rotation.set(.85 * Math.cos(k * 1.047), 0, .85 * Math.sin(k * 1.047) + dx * -.6); } }
  for (let k = 0; k < 7; k++) { const g = new THREE.SphereGeometry(1, 10, 8); g.scale(.07, .42, .015); g.translate(0, .36, 0); mesh(g, leaf, [x, TOP + .42, z], [Math.cos(k * .9) * .7, k, Math.sin(k * .9) * .9]); } }
// --- poczta pneumatyczna i lampy nad kolejką ---
for (const [y, z] of [[10.25, -2.6], [9.72, -2.4]]) { cyl(brass, [6.8, y, z], [19, y, z], .15, '#ffffff'); for (let x = 7.6; x < 16; x += 1.55) cyl(brass, [x - .1, y, z], [x + .1, y, z], .21, '#ffffff'); }
for (const [x, y] of [[8.6, 8.25], [12.9, 8.6]]) { cyl(iron, [x, y + .4, -1.4], [x, 12, -1.4], .025, '#ffffff'); mesh(new THREE.CylinderGeometry(.13, .24, .2, 24), brass, [x, y + .38, -1.4]); mesh(new THREE.SphereGeometry(.34, 28, 18), glow('#c4dcf6', .85), [x, y, -1.4]); mesh(new THREE.TorusGeometry(.35, .025, 8, 40), brass, [x, y, -1.4], [1.57, 0, 0]); }
// --- kolejka: słupki ze sznurem ---
{ const P = [[8.6, 1.9], [10.6, 1.5], [12.6, 1.9], [14.6, 1.5]]; P.forEach(([x, z], i) => { cyl(brass, [x, 0, z], [x, 1.75, z], .06, '#ffffff'); mesh(new THREE.CylinderGeometry(.34, .40, .1, 32), brass, [x, .05, z]); mesh(new THREE.SphereGeometry(.13, 18, 12), brass, [x, 1.86, z]);
  if (i) { const [a, c] = P[i - 1]; tube(rope, [[a, 1.62, c], [(a * 3 + x) / 4, 1.22, c * .7 + z * .3], [(a + x) / 2, 1.08, (c + z) / 2], [(a + x * 3) / 4, 1.22, c * .3 + z * .7], [x, 1.62, z]], .075); } }); }
export const SPAN = 12, ZC = 0;
export const LIGHTS = { b: { key: [[-3, 11.5, 9, 60, 1.2]], volt: [[-.32, 6, .8, 12, .6], [6.52, 6, .8, 14, .6]], disc: [[CX, 7.0, -1.7, 14, .7]], far: [[8.6, 7.7, -1.3, 14, .3], [12.9, 8.0, -1.3, 12, .3]] } };
