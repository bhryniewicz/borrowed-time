// Prawy panel w farbie mat_b2 – PRÓBA (nie w grze). lvl 1 = ta sama gotycka sylwetka z gładkich brył, lvl 2 = mniej części, grubsze, wnęki i żeliwo.
import { SH, rnd, gid, add, slab, rect, box, frame, circle, arc, ring, disc, plane, ball, torus, lathe, cylx, tube, sheet, makeApi } from './kit.js';
const q = new URLSearchParams(location.search), S = q.get('scene'), L = Number(q.get('lvl')), A = L === 1;
const SIZE = { walka: [519, 1080], przygotowania: [519, 1080], tabliczka: [144, 146], zakladki: [264, 516] }[S];
const X3 = [115, 214, 314], Y3 = [[246, 347], [357, 455], [464, 564]];
const mir = (f) => { f((x) => x, 1); f((x) => 518 - x, -1); };
const B = (m, x0, y0, x1, y1, ...r) => box(Math.min(m(x0), m(x1)), y0, Math.max(m(x0), m(x1)), y1, ...r);

function wall() {
  plane(rect(-20, -20, 540, 1100), -50, 'fuga', {});
  const h = A ? 60 : 92, w = A ? [74, 112] : [118, 170];
  for (let y = -12, r = 0; y < 1080; y += h, r++) for (let x = -rnd(0, w[1]); x < 519;) { const ww = rnd(...w); box(x + 1.5, y + 1.5, x + ww - 1.5, y + h - 1.5, -60, -37 + rnd(-2, 2), 'mur', 5, { c: 4, v: rnd(-1, 1) }); x += ww; }
  // ościeże od strony sali: panel jest bryłą, nie naklejką
  if (A) for (let y = -20; y < 1080; y += 184) box(-12, y + 1, 11, y + 183, -30, 22, 'kamien', 4, { v: rnd(-1, 1) * .5 });
  else box(-12, -20, 15, 1100, -30, 26, 'zelazo', 6);
}
function cells() {
  const c = 11;
  if (A) for (const x of X3) for (const [a, b] of Y3) box(x, a, x + 88, b, -16, 4, 'plyta', 6, { c, v: 0 });
  else {
    const pad = 1, holes = []; for (const x of X3) for (const [a, b] of Y3) { holes.push(rect(x - pad, a - pad, x + 88 + pad, b + pad, c)); plane(rect(x - 6, a - 6, x + 94, b + 6), -4, 'plyta'); }
    slab(rect(106, 236, 411, 575, 6), -14, 12, 'kamien', 2.4, { holes, v: -.5 });
  }
}
function pillar(y0, y1, z = 4) { // trzon po obu stronach
  mir((m) => { if (A) for (let y = y0; y < y1;) { const h = Math.min(rnd(88, 128), y1 - y); B(m, 57, y + 1, 105, y + h - 1, -50, z, 'kamien', 6, { v: rnd(-.7, .7) }); y += h; } else B(m, 52, y0, 108, y1, -50, z + 1, 'kamien', 8, { v: 0 }); });
}
function plate(x0, y0, x1, y1, t, c, d = 0) { // rama licznika
  plane(rect(x0 + 4, y0 + 4, x1 - 4, y1 - 4, c), 5 + d, 'ciemnia');
  frame(x0, y0, x1, y1, A ? t : t + 1, -12 + d, (A ? 14 : 20) + d, A ? 'kamien' : 'zelazo', A ? 4 : Math.min(5.5, t / 2), { c, v: A ? .4 : .3 });
  if (!A) for (const x of [x0 + 1, x1 - 1]) { const y = (y0 + y1) / 2; box(x - 7, y - 13, x + 7, y + 13, -12 + d, 25 + d, 'zelazo', 5, { c: 4, v: .5 }); }
}
function gothic() { // ostrołuk: lewe ramię = łuk o środku na linii pięt
  const X = A ? 117 : 110, Y = 200, top = A ? 34 : 26, R = ((259 - X) ** 2 + (Y - top) ** 2) / (2 * (259 - X)), cx = X + R;
  const P = (r, u) => { const e = Math.acos((cx - 259) / r), a = e * u; return [cx - r * Math.cos(a), Y - r * Math.sin(a)]; };
  const band = (r1, r0, n, z0, z1, mat, g, v) => mir((m) => { for (let i = 0; i < n; i++) { const a = [], b = [], k = 14; for (let j = 0; j <= k; j++) { const u = (i + g + (1 - 2 * g) * j / k) / n; a.push(P(r1, u)); b.push(P(r0, u)); } const o = [...a, ...b.reverse()].map(([x, y]) => [m(x), y]); slab(o, z0, z1, mat, 5, { v: v * rnd(-1, 1) }); } });
  plane([...Array.from({ length: 20 }, (_, i) => P(R - 8, i / 19)), ...Array.from({ length: 20 }, (_, i) => P(R - 8, 1 - i / 19)).map(([x, y]) => [518 - x, y])], -21, 'ciemnia');
  band(R, R - (A ? 25 : 36), A ? 3 : 2, -28, 12, 'kamien', A ? .008 : .004, .7);
  if (A && S !== 'walka') band(R - 31, R - 43, 1, -28, -2, 'kamien', 0, .3);
  const d = A ? 27 : 33; slab([[259, 30 - d], [259 + d * .86, 30], [259, 30 + d], [259 - d * .86, 30]], -20, 26, 'kamien', 7, { v: .6 });
}
function hood(x, y, s, wide) { // kaptur: spiczasta kopuła materiału, pusta twarz w ostrołuku, ramiona
  const tip = (a, k) => 1 + k * Math.pow(Math.max(0, Math.cos(a)), 5), low = (a) => 1 + .16 * Math.max(0, -Math.cos(a));
  sheet((u, t) => { const a = (u - .5) * Math.PI, w = 40 + wide * Math.sqrt(t), c = Math.cos(a); return [x + Math.sin(a) * w * s, y + (28 + 54 * t - 9 * c * (1 - t)) * s, -10 + 16 * c + 3 * Math.cos(u * 15) * t]; }, 'szata', { v: -.3, zf: 6 });
  sheet((u, t) => { const a = (u - .5) * 2 * Math.PI, r = .56 + .44 * t, k = Math.sqrt(Math.max(0, 1 - Math.pow((r - .56) / .44, 2))); return [x + Math.sin(a) * 51 * r * s * low(a), y - Math.cos(a) * 50 * r * s * tip(a, .34) + 4 * s, 8 + 28 * k * s + 3 * Math.cos(a * 4 + .8) * t]; }, 'szata', { zf: 30, v: .2 });
  slab(Array.from({ length: 64 }, (_, i) => { const a = i / 32 * Math.PI; return [x + Math.sin(a) * 31 * s * low(a), y + 4 * s - Math.cos(a) * 30 * s * tip(a, .42)]; }), 0, 27 * s + 3, 'czern', .5, { zf: 30 });
}
const NUM = { 1: 'I', 2: 'II', 3: 'III', 7: 'VII', 8: 'VIII', 9: 'IX', 10: 'X', 11: 'XI' };
function numeral(n, cx, cy, a, z) {
  const W = { I: 6.5, V: 13, X: 12 }, t = [...NUM[n]], w = t.reduce((s, c) => s + W[c], 0), id = gid(), h = 9.5, k = 1.9; let x = -w / 2;
  const put = (x0, y0, x1, y1) => { const dx = x1 - x0, dy = y1 - y0, l = Math.hypot(dx, dy), nx = -dy / l * k, ny = dx / l * k, R = ([p, r]) => [cx + p * Math.cos(a) - r * Math.sin(a), cy + p * Math.sin(a) + r * Math.cos(a)]; plane([[x0 + nx, y0 + ny], [x1 + nx, y1 + ny], [x1 - nx, y1 - ny], [x0 - nx, y0 - ny]].map(R), z, 'kosc', { id }); };
  for (const c of t) { const m = x + W[c] / 2; if (c === 'I') put(m, -h, m, h); if (c === 'V') { put(m - 4.5, -h, m, h); put(m + 4.5, -h, m, h); } if (c === 'X') { put(m - 4.5, -h, m + 4.5, h); put(m + 4.5, -h, m - 4.5, h); } x += W[c]; }
}
function gear(x, y, r) {
  const n = A ? 12 : 8, p = []; for (let i = 0; i < n; i++) for (const [d, k] of [[-.27, 0], [-.19, 1], [.19, 1], [.27, 0]]) { const a = (i + d) / n * Math.PI * 2; p.push([x + Math.sin(a) * (r - 9 + 9 * k), y - Math.cos(a) * (r - 9 + 9 * k)]); }
  const id = gid(); slab(p, -18, -8, 'mosiadz', 2.5, { id, holes: [circle(x, y, r - 19, 48)] });
  for (let i = 0; i < 3; i++) { const a = i * Math.PI / 3 + .5, c = Math.cos(a), s = Math.sin(a), k = A ? 3.5 : 5, R = r - 14; slab([[x + c * R - s * k, y + s * R + c * k], [x - c * R - s * k, y - s * R + c * k], [x - c * R + s * k, y - s * R - c * k], [x + c * R + s * k, y + s * R - c * k]], -18, -9, 'mosiadz', 2, { id }); }
  disc(x, y, 13, -18, -4, 'mosiadz', 3, { id });
}
function crank(x, y) { // korba bojowa
  box(416, 487, 509, 603, -10, 16, 'zelazo', A ? 5 : 7, { c: 15, v: .2 }); disc(x, y, 44, 0, 17, 'rowek', 1);
  const id = gid(); torus(x, y, 35, A ? 6.5 : 8, 25, 'bordo', { id, v: .5 });
  for (let i = 0; i < 3; i++) { const a = i * 2 * Math.PI / 3 - .5; tube([[x, y, 25], [x + Math.cos(a) * 18, y + Math.sin(a) * 18, 25], [x + Math.cos(a) * 34, y + Math.sin(a) * 34, 25]], A ? 4.5 : 6, 'bordo', { id, v: .5 }); }
  disc(x, y, 17, 20, 35, 'zelazo', 6, { v: .6 }); ball(x + 19, y - 29, 11, 32, 'kosc', { v: -.2 });
}
function battle() {
  wall(); pillar(-20, 1090, -22); gothic();
  mir((m) => { // wieżyczki z izolatorem; kula zostaje tam, gdzie gra zapala światło
    B(m, 52, 138, 115, 152, -20, 26, 'kamien', 5); B(m, A ? 57 : 50, 152, A ? 110 : 117, 200, -24, 14, 'kamien', 6, { v: .3 });
    const z = 16, x = m(83); ball(x, 58, A ? 9 : 11, z, 'zelazo', { v: .8 });
    lathe(x, [[0, 64], [6, 66], [6, 134], [0, 134]], z, 'zelazo');
    for (const [y, r, h] of A ? [[78, 15, 9], [96, 19, 10], [114, 23, 11]] : [[86, 20, 15], [114, 26, 17]]) lathe(x, [[0, y - h / 2], [r * .45, y - h / 2], [r * .92, y + h * .1], [r, y + h * .35], [r * .9, y + h / 2], [0, y + h / 2]], z, 'zelazo', { v: .4 });
    B(m, 58, 128, 108, 140, -10, 28, 'zelazo', 5, { v: .2 });
  });
  const cx = 259, cy = 405; // tarcza
  plane(circle(cx, cy, 236, 90), -20, 'ciemnia'); ring(cx, cy, 217, 254, -30, -3, 'zelazo', A ? 4 : 6, { v: -.2 });
  for (let h = 1; h <= 12; h++) { const a = h * 30; if (A) { if (![12, 6, 5].includes(h)) arc(cx, cy, 222, 249, a - 7.6, a + 7.6, -10, 19, 'kamien', 5, { v: .8 }); if (![3, 4, 5, 6].includes(h)) arc(cx, cy, 223, 247, a + 10, a + 20, -10, 10, 'kamien', 4, { v: -.3 }); } else if (![12, 6, 5].includes(h)) arc(cx, cy, 221, 250, a - 13.2, a + 13.2, -10, 20, 'kamien', 6, { v: .5 }); if (NUM[h]) { const g = a * Math.PI / 180; numeral(h, cx + Math.sin(g) * 235.5, cy - Math.cos(g) * 235.5, g, A ? 19.4 : 20.4); } }
  gear(97, 397, 50); gear(421, 397, 50);
  // okno bębnów
  plane(rect(98, 230, 421, 582), -5, 'ciemnia'); frame(92, 225, 427, 588, A ? 11 : 13, 4, A ? 24 : 27, 'zelazo', A ? 4 : 5.5, { c: 8, v: .2 });
  if (A) mir((m) => { for (const y of [233, 580]) ball(m(100), y, 5.5, 23, 'zelazo', { v: .7 }); });
  cells();
  // nisza kaptura i mostek z lampkami
  plane(circle(259, 113, 66), 0, 'ciemnia'); if (A) for (let i = 0; i < 9; i++) arc(259, 113, 61, 83, i * 40 - 19.3, i * 40 + 19.3, -10, 22, 'kamien', 5, { v: rnd(-.8, .8) }); else { ring(259, 113, 60, 88, -10, 24, 'kamien', 8, { v: .2 }); }
  hood(259, 116, .84, 34); box(172, 175, 346, 196, 4, 34, A ? 'kamien' : 'zelazo', 5, { c: 5, v: .2 });
  // bańki i podstawy
  mir((m) => {
    const x = m(47); tube([[x, 616, 6], [x, 590, 6], [m(66), 566, 2], [m(92), 552, -4]], A ? 9 : 11, 'zelazo', {}); 
    box(x - 30, 632, x + 30, 776, -20, -2, 'szklo', 8, { c: 8, v: 0 }); plane(rect(x - 22, 646, x - 17, 758), -1.5, 'szklo', { v: 1, id: 900 });
    lathe(x, [[0, 612], [14, 614], [A ? 20 : 24, 624], [33, 632], [33, 642], [0, 642]], 4, 'zelazo', { v: .4 }); lathe(x, [[0, 768], [33, 768], [33, 780], [0, 780]], 4, 'zelazo', { v: .2 });
    box(x - 37, 779, x + 37, 806, -20, 24, 'kamien', 6, { c: 4, v: .6 });
  });
  plate(95, 690, 424, 806, 11, 15, 8); plate(159, 605, 360, 682, 11, 13, 17); crank(462, 533);
}
function prep() {
  wall(); pillar(-20, 1000); gothic(); hood(259, 124, .95, 66);
  mir((m) => {
    const x = m(83), z = 18;
    if (A) { lathe(x, [[0, 42], [20, 112], [22, 118], [0, 118]], z, 'kamien', { seg: 4, phi: 0.35, v: .5 }); ball(x, 45, 4.5, z, 'kamien', { v: .5 }); lathe(x, [[0, 116], [25, 118], [29, 126], [25, 135], [0, 136]], z, 'kamien', { v: .2 }); }
    else lathe(x, [[0, 50], [27, 122], [29, 132], [0, 132]], z, 'kamien', { seg: 4, phi: .35, v: .5 });
    B(m, A ? 54 : 48, 132, A ? 113 : 118, 150, -20, 28, 'kamien', 6, { v: .1 }); B(m, 57, 150, 110, 198, -24, 14, 'kamien', 6, { v: -.2 });
    B(m, A ? 34 : 38, 198, 112, A ? 226 : 232, -24, 32, 'kamien', 7, { v: .4 });
    if (A) B(m, 50, 604, 115, 638, -24, 16, 'kamien', 5, { v: -.3 }); B(m, A ? 30 : 38, A ? 638 : 606, 115, 672, -24, 30, 'kamien', 7, { v: .3 });
    B(m, 48, 846, 110, 876, -24, 20, 'kamien', 6, { v: .3 }); if (A) B(m, 50, 962, 106, 1002, -24, 14, 'kamien', 6, { v: -.2 }); B(m, 37, 1001, 124, 1049, -24, 30, 'kamien', 8, { v: .2 });
    for (const [x0, x1, y0, y1] of [[49, 100, 203, 428], [46, 94, 644, 848]]) { // sztandary: jedna gładka płachta, krzyż
      const cx = (x0 + x1) / 2, len = (u) => y1 - y0 - 40 + 40 * (1 - Math.abs(2 * u - 1)), zz = (u, t) => 36 + 4.5 * Math.cos(u * 9.4 + .4) * (.35 + .65 * t); sheet((u, t) => [m(x0 + (x1 - x0) * u), y0 + len(u) * t, zz(u, t)], 'bordo', { zf: 36, v: -.1 });
      const y = y0 + (y1 - y0) * .42, id = gid(), k = A ? 2.6 : 3.6; for (const r of [rect(m(cx) - k, y - 21, m(cx) + k, y + 21), rect(m(cx) - 14, y - 8 - k, m(cx) + 14, y - 8 + k)]) plane(r, 44, 'bordo', { id, v: 1 });
    }
  });
  box(105, 198, 413, 224, -24, 24, 'kamien', 6, { v: .2 }); plane(rect(104, 224, 414, 582), -6, 'ciemnia'); cells(); box(104, 579, 415, 601, -24, 22, 'kamien', 6, { v: 0 });
  if (A) for (const x of [160, 259, 358]) cylx(x - 23, x + 23, 591, 8, 24, 'zelazo', { v: .2 });
  plate(158, 609, 360, 673, 9, 11); box(104, 676, 415, 693, -24, 18, 'kamien', 5); plate(107, 695, 414, 804, 9, 14);
  for (const x of [210, 311]) box(x - 2.5, 703, x + 2.5, 796, 0, 10, A ? 'kamien' : 'zelazo', 2, { v: -.4 });
  // wnęka zakładek
  plane(rect(108, 820, 410, 975), -16, 'ciemnia'); box(104, 803, 415, 826, -24, 26, 'kamien', 6, { v: .2 }); mir((m) => B(m, 106, 826, 128, 962, -24, 12, 'kamien', 5, { v: 0 })); box(104, 962, 415, 990, -24, 26, 'kamien', 6, { v: .3 });
  for (let i = 0; i < 3; i++) box(126 + i * 90, 992 + (A ? 14 : 8), 214 + i * 90, 1044, -24, 8, 'kamien', 6, { v: rnd(-.6, .2) });
  // wajcha
  const x = 436; cylx(421, 452, 542, 49, -10, 'zelazo', { v: .2 }); cylx(451, A ? 480 : 488, 542, 39, -10, 'zelazo', { v: -.2 }); if (A) cylx(480, 499, 541, 15, 4, 'zelazo', { v: .3 });
  tube([[463, 520, 34], [478, 465, 34], [490, 418, 34]], A ? 7 : 9, 'zelazo', { v: .6 }); ball(491.7, 408.7, A ? 20 : 22, 36, 'bordo', { v: .9 });
  // skrzynia rozdzielcza
  box(38, 490, 100, 568, -20, 18, 'zelazo', A ? 5 : 7, { c: 5, v: .1 }); slab([[69, 466], [104, 484], [104, 496], [34, 496], [34, 484]], -20, 24, 'zelazo', 5, { v: .4 }); box(30, 564, 106, 583, -20, 28, 'kamien', 6, { v: .3 });
  ring(57, 528, 9, 16, 10, 26, 'zelazo', 3, { v: .8 }); disc(57, 528, 11, 10, 17, 'zielen', 1);
  if (A) { const id = gid(); box(75, 525, 95, 531, 12, 26, 'zelazo', 2, { id, v: .8 }); box(82, 518, 88, 538, 12, 26, 'zelazo', 2, { id, v: .8 }); } box(48, 549, 90, A ? 557 : 559, 12, 19, 'rowek', 1.5);
}
if (S === 'walka') battle(); else if (S === 'przygotowania') prep();
else if (S === 'tabliczka') { if (A) box(13, 13, 131, 131, -16, 6, 'plyta', 7, { c: 13 }); else { plane(rect(18, 18, 126, 126, 12), -8, 'plyta'); frame(12, 12, 132, 132, 9, -14, 9, 'kamien', 4, { c: 14, v: .1 }); } }
else for (let r = 0; r < 4; r++) for (let c = 0; c < 3; c++) { const m = ['plyta', 'plyta_hi', 'plyta_dn', 'plyta_off'][r], x = c * 88 + 4, y = r * 129 + 4; if (A) box(x, y, x + 78, y + 120, -16, 6, m, 6, { c: 10 }); else { plane(rect(x + 5, y + 5, x + 73, y + 115, 9), -8, m); frame(x, y, x + 78, y + 120, 7, -14, 9, r === 1 ? 'plyta_hi' : r === 3 ? 'plyta_off' : 'kamien', 3.5, { c: 11, v: .1 }); } box(x + 16, y + 102, x + 62, y + 107, 0, 7, 'rowek', .5); }
export const api = makeApi(...SIZE);
