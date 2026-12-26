// Sala kontroli: ostrołukowe okno z kołem zegarowym i czerwonym żarem, regały z księgami, kadzie ektoplazmy, posadzka.
import { THREE, group, mat, mesh, glow, flush, box, cyl, rnd, pick, vary, canvasTex } from './kit.js';
import { tube } from './sdf.js';
group('room');
const stone = mat({ scale: [1.6, 1.6, 1.6], amp: .7, bump: .5 }), slab = mat({ scale: [1.3, 1.3, 1.3], amp: .7, bump: .3, rough: .55 }), iron = mat({ scale: [4, 4, 4], amp: .6, bump: .2, rough: .5, metal: .4 }), wood = mat({ scale: [6, .8, 6], amp: .7, bump: .35 }), pap = mat({ scale: [2, 9, 2], amp: .4, bump: .1 }), cloth = mat({ scale: [6, 1, 6], amp: .6, bump: .4, side: THREE.DoubleSide });
const S = '#77707f', IR = '#4b4552', BR = '#a07040', BD = ['#7a2433', '#5a3a58', '#4e5468', '#4a5a46', '#6b4a3c', '#8c7a6c'], PA = '#d8cbb8', ZB = -9, HW = 5.0, AY = 7.2;
const inArch = (x, y, m = 0) => { x = Math.abs(x - 1); if (x > HW + m) return false; if (y < AY) return true; const R = HW * 1.5, cx = HW - R; return Math.hypot(x - cx, y - AY) < R + m; };
// ściana tylna
for (let j = 0; j < 19; j++) for (let x = -11 + (j % 2) * .8; x < 11; ) { const w = rnd(1.3, 2.1), y = j * .85 + .4; if (![0, .5, 1].every((t) => inArch(x + w * t, y - .3, .3))) { if (!inArch(x + w / 2, y, .5)) box(stone, [x + w / 2, y, ZB - rnd(.4, .62)], [w - .07, .78, 1.2], vary(S)); } x += w; }
box(stone, [-6.5, 8, ZB - 1.1], [6, 17, .3], '#211d28'); box(stone, [8.5, 8, ZB - 1.1], [5, 17, .3], '#211d28');
// kliniec łuku
{ const R = HW * 1.5, cx = HW - R, am = Math.acos(-cx / R); for (const s of [-1, 1]) { for (let i = 0; i < 9; i++) { const a = (i + .5) / 9 * am, r = R + .45; box(stone, [1 + s * (cx + Math.cos(a) * r), AY + Math.sin(a) * r, ZB + .1], [1.05, R * am / 9 - .06, 1.3], vary('#8a8290'), [0, 0, s * a]); } for (let i = 0; i < 9; i++) box(stone, [1 + s * (HW + .45), .4 + i * .8, ZB + .1], [1.05 + (i % 2) * .25, .74, 1.3], vary('#8a8290')); } }
// żar za oknem + krata + koło zegarowe
mesh(new THREE.PlaneGeometry(14, 19), glow('#ffffff', 1), [1, 8, ZB - 2.6]);
for (let i = -3; i <= 3; i++) box(iron, [1 + i * 1.42, 7, ZB - .5], [.13, 15, .16], IR); for (const y of [2.2, 4.6]) box(iron, [1, y, ZB - .5], [10, .14, .16], IR);
{ const cy = 8.2, cx = 1; for (const [r, w] of [[4.1, .26], [3.3, .12], [1.0, .2]]) mesh(new THREE.TorusGeometry(r, w, 10, 72), iron, [cx, cy, ZB - .2], [0, 0, 0], BR);
  for (let i = 0; i < 24; i++) { const a = i / 24 * 6.283; box(iron, [cx + Math.cos(a) * 4.5, cy + Math.sin(a) * 4.5, ZB - .2], [.5, .56, .34], BR, [0, 0, a]); }
  for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283; box(iron, [cx + Math.cos(a) * 3.7, cy + Math.sin(a) * 3.7, ZB - .1], [.6, i % 3 ? .12 : .26, .2], IR, [0, 0, a]); }
  for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283 + .2; box(iron, [cx + Math.cos(a) * 2.1, cy + Math.sin(a) * 2.1, ZB - .2], [2.4, .2, .16], IR, [0, 0, a]); } }
// posadzka
for (let z = -9; z < 12; ) { const d = rnd(1.1, 1.7); for (let x = -12 + rnd(0, 1); x < 12; ) { const w = rnd(1.3, 2.6); box(slab, [x + w / 2, -.25 + rnd(-.03, .03), z + d / 2], [w - .06, .5, d - .06], vary('#746c7c', .2), [rnd(-.01, .01), 0, rnd(-.01, .01)]); x += w; } z += d; }
box(stone, [0, -.4, 0], [30, .3, 30], '#0d0b10');
mesh(new THREE.RingGeometry(4.3, 4.5, 90), mat({ color: '#8e2434', amp: .9, scale: [5, 5, 5] }), [1.1, .035, .4], [-Math.PI / 2, 0, 0]); mesh(new THREE.RingGeometry(3.7, 3.78, 90), mat({ color: '#8e2434', amp: .9, scale: [5, 5, 5] }), [1.1, .035, .4], [-Math.PI / 2, 0, 0]);
// ściany boczne: filary, regały
for (const s of [-1, 1]) {
  for (const z of [-6.6, -1.6, 3.6]) {
    box(stone, [s * 8.7, .45, z], [2.0, .9, 2.0], vary(S)); for (let i = 0; i < 9; i++) cyl(stone, [s * 8.7, .9 + i * 1.02, z], [s * 8.7, 1.88 + i * 1.02, z], .72 + rnd(-.02, .02), vary(S));
    box(stone, [s * 8.7, 10.3, z], [1.9, .5, 1.9], vary(S)); box(stone, [s * 8.7, 10.7, z], [2.3, .35, 2.3], vary(S));
    mesh(tube([[s * 8.7, 10.8, z], [s * 7.6, 13.4, z], [s * 5, 15.4, z], [0, 16.6, z]], () => .42, 40, 8), stone, [0, 0, 0], [0, 0, 0], S);
  }
  box(stone, [s * 11.6, 8, -1], [.6, 18, 24], '#3a3542');
  for (const z of [-4.1, 1.0]) { const X = s * 9.9, L = 3.1; for (const e of [-1, 1]) box(wood, [X, 4.6, z + e * L / 2], [1.5, 9.2, .16], '#5a3f42');
    for (let j = 0; j < 8; j++) { const y = .25 + j * 1.18; box(wood, [X, y, z], [1.5, .12, L], '#5a3f42'); for (let q = z - L / 2 + .15; q < z + L / 2 - .2; ) { const w = rnd(.1, .3), h = rnd(.65, .98); if (rnd() > .12) box(pap, [X - s * .05, y + .06 + h / 2, q + w / 2], [1.15 + rnd(0, .2), h, w - .02], vary(pick(BD), .2), [rnd() > .85 ? .15 : 0, 0, 0]); q += w; } } }
}
// kadzie ektoplazmy (prawa) i mała z lewej w głębi
const ecto = canvasTex(256, 512, (g, w, h) => { const q = g.createLinearGradient(0, 0, 0, h); q.addColorStop(0, '#1c5a2c'); q.addColorStop(.12, '#8dffa0'); q.addColorStop(.2, '#3fae52'); q.addColorStop(.7, '#4fd060'); q.addColorStop(1, '#c8ffc8'); g.fillStyle = q; g.fillRect(0, 0, w, h); for (let i = 0; i < 90; i++) { const x = rnd(0, w), y = rnd(70, h), R = rnd(3, 16) * y / h; g.fillStyle = rnd() > .5 ? '#d2ffd255' : '#0d3a1a55'; g.beginPath(); g.arc(x, y, R, 0, 7); g.fill(); } for (let i = 0; i < 26; i++) { g.strokeStyle = i % 2 ? '#0c301644' : '#e0ffe044'; g.lineWidth = rnd(4, 14); const x = rnd(0, w); g.beginPath(); g.moveTo(x, h); g.bezierCurveTo(x + 60, h * .7, x - 60, h * .4, x + rnd(-30, 30), 80); g.stroke(); } });
const vat = (x, z, r, h) => { cyl(iron, [x, 0, z], [x, .7, z], r * 1.25, BR); cyl(iron, [x, .7, z], [x, .95, z], r * 1.1, IR); mesh(new THREE.CylinderGeometry(r, r, h, 28, 1), new THREE.MeshBasicMaterial({ map: ecto }), [x, .95 + h / 2, z]); for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283 + .3; cyl(iron, [x + Math.cos(a) * r * 1.07, .9, z + Math.sin(a) * r * 1.07], [x + Math.cos(a) * r * 1.07, 1 + h, z + Math.sin(a) * r * 1.07], .06, BR); } mesh(new THREE.TorusGeometry(r * 1.07, .09, 8, 30), iron, [x, .95 + h * .5, z], [Math.PI / 2, 0, 0], BR); cyl(iron, [x, .95 + h, z], [x, 1.35 + h, z], r * 1.15, BR); mesh(new THREE.SphereGeometry(r, 20, 10, 0, 6.3, 0, 1.57), iron, [x, 1.35 + h, z], [0, 0, 0], BR); cyl(iron, [x, 1.3 + h + r, z], [x, 13, z], .18, BR); };
vat(6.6, -3.6, .85, 4.2); vat(7.0, 1.6, .7, 3.0); vat(-6.9, -6.4, .75, 3.6);
mesh(tube([[7, 5.2, 1.6], [7, 7.3, 1.3], [6.8, 7.8, -.8], [6.6, 8.2, -3.6]], () => .14, 40, 10), iron, [0, 0, 0], [0, 0, 0], BR);
// proporce z pieczęcią
const ban = canvasTex(256, 512, (g, w, h) => { g.fillStyle = '#7d1b2b'; g.fillRect(0, 0, w, h); g.strokeStyle = '#c9a07a'; g.lineWidth = 10; g.strokeRect(20, -10, w - 40, h - 60); g.lineWidth = 12; g.beginPath(); g.moveTo(w / 2, 90); g.lineTo(w / 2, 360); g.moveTo(w / 2 - 45, 360); g.lineTo(w / 2 + 45, 360); g.moveTo(w / 2 - 72, 130); g.lineTo(w / 2 + 72, 130); for (const s of [-1, 1]) { g.moveTo(w / 2 + s * 72, 130); g.lineTo(w / 2 + s * 72 - 34, 235); g.lineTo(w / 2 + s * 72 + 34, 235); g.closePath(); } g.stroke(); });
for (const [x, z] of [[-6.8, -8.0], [8.05, -8.0]]) mesh(new THREE.PlaneGeometry(1.7, 5.2, 10, 20), mat({ map: ban, scale: [6, .8, 6], bump: .5, side: THREE.DoubleSide }), [x, 8.6, z]);
for (const s of [-1, 1]) mesh(new THREE.PlaneGeometry(1.5, 4.8), mat({ map: ban, scale: [6, .8, 6], bump: .5, side: THREE.DoubleSide }), [s * 7.6, 7.4, 3.0], [0, -s * .7, 0]);
// waga rewizora – zawieszona w głębi z lewej
{ const x = -4.6, z = -3.2, y = 10.2; cyl(iron, [x, 18, z], [x, y, z], .06, IR); cyl(iron, [x - 2.2, y + .45, z], [x + 2.2, y - .45, z], .11, BR); mesh(new THREE.SphereGeometry(.28, 14, 10), iron, [x, y, z], [0, 0, 0], BR); for (const s of [-1, 1]) { const px = x + s * 2.15, py = y - s * .43; for (const o of [-.7, 0, .7]) cyl(iron, [px, py, z], [px + o, py - 2.6, z + (o ? 0 : .6)], .03, IR); mesh(new THREE.SphereGeometry(.85, 20, 8, 0, 6.3, 1.9, 1.25), iron, [px, py - 2.35, z], [0, 0, 0], BR); if (s < 0) for (let i = 0; i < 7; i++) box(pap, [px + rnd(-.08, .08), py - 2.75 + i * .13, z], [.85, .11, .7], vary(PA), [0, rnd(-.3, .3), 0]); } }
// łańcuchy z sufitu
for (const [x, z, y] of [[3.9, -5.5, 9.5], [5.3, -1.8, 8.2], [-2.3, -6.5, 11]]) for (let i = 0; i < 26; i++) mesh(new THREE.TorusGeometry(.13, .035, 6, 12), iron, [x, y + i * .21, z], [0, i % 2 ? 1.57 : .2, 0], IR).scale.set(.75, 1.2, 1);
// biurko w skali człowieka, stosy akt, luźne kartki
const desk = (x, z, r) => { const g = (a, b) => [x + a * Math.cos(r) + b * Math.sin(r), z - a * Math.sin(r) + b * Math.cos(r)]; const B = (a, y, b, s, c, m = wood) => { const [X, Z] = g(a, b); box(m, [X, y, Z], s, c, [0, r, 0]); }; B(0, 1.35, 0, [2.7, .13, 1.3], '#6b474a'); B(-.95, .65, 0, [.7, 1.3, 1.1], '#5a3b40'); B(.95, .65, 0, [.7, 1.3, 1.1], '#5a3b40'); for (let i = 0; i < 8; i++) B(-.9 + rnd(-.05, .05), 1.47 + i * .11, 0, [.65, .1, .5], vary(i % 3 ? PA : pick(BD))); for (let i = 0; i < 4; i++) B(.2 + rnd(-.05, .05), 1.47 + i * .08, .2, [.6, .07, .45], vary(PA)); const [cx, cz] = g(.95, .1); cyl(iron, [cx, 1.4, cz], [cx, 2.0, cz], .05, BR); cyl(pap, [cx, 2.0, cz], [cx, 2.3, cz], .09, PA); mesh(new THREE.SphereGeometry(.09, 10, 8), glow('#ffb050', 2.2), [cx, 2.45, cz]).scale.set(.8, 1.9, .8); return [cx, 2.55, cz]; };
const lampP = desk(-4.4, 1.0, .35);
const pile = (x, z, n) => { let y = 0; for (let i = 0; i < n; i++) { const h = rnd(.09, .22); box(pap, [x + rnd(-.1, .1), y + h / 2, z + rnd(-.1, .1)], [rnd(.75, 1), h - .015, rnd(.55, .75)], vary(rnd() > .45 ? PA : pick(BD), .2), [0, rnd(-.5, .5), 0]); y += h; } };
for (const [x, z, n] of [[-6.4, 1.2, 17], [-7.1, 2.6, 24], [-6.2, 3.2, 9], [-6.9, -1.6, 20], [5.2, 2.6, 11], [6.1, 3.6, 19], [4.7, -4.5, 16], [-3.8, -6, 22], [-5.2, -5, 13]]) pile(x, z, n);
for (let i = 0; i < 70; i++) box(pap, [rnd(-8, 8), .03 + i * .0006, rnd(-6, 7)], [.42, .012, .58], vary(PA, .2), [rnd(-.05, .05), rnd(0, 3), 0]);
for (let i = 0; i < 16; i++) box(pap, [rnd(-6.5, 6.5), rnd(2.5, 11), rnd(-6, 0)], [.42, .01, .58], vary(PA, .2), [rnd(-1.2, 1.2), rnd(0, 3), rnd(-1, 1)]);
flush();
export const LAMP = lampP;
