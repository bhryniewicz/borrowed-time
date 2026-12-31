// Tło „Dział umów”: urzędnik z pieczęcią przy wysokim biurku, za nim okno-łuk; prawa część kadru spokojna (stoi tam druk).
import { THREE, Stage, shooter, at, M, seed, rnd, box, cyl, pipe, column, lintel, archWindow, chain, folders, shelf, cloth } from './kit.js';
import { clerk } from './figure.js';

// lights: [x px, y px, promień px, siła, barwa?] – pierwsza lampa = poświata za postacią, ostatnia = lampka na biurku
export const LOOKS = {
  A: { glow: 0xb87f34, air: 0x29262c, ink: 0x1f1d28, fog: 0.062, lights: [[640, 560, 370, 1.05], [1330, 330, 260, 0.5], [1290, 900, 400, 0.24], [1000, 640, 80, 0.4, 0x4fae8c]], lamp: 0x67c9a4, cloth: 0x8a2c48 },
  B: { glow: 0x4f9c58, air: 0x232b2b, ink: 0x1d1e27, fog: 0.062, lights: [[640, 560, 370, 1.05], [1330, 330, 260, 0.5], [1290, 900, 400, 0.24], [1000, 640, 80, 0.4, 0xc98b3e]], lamp: 0xe0a552, cloth: 0x8c3246 },
};
const DESK = -1.62, FX = -3.3; // blat i oś postaci

function build(look) {
  const st = new Stage(); seed(11);
  // --- plan 5: daleka sala, regały i szczeliny światła
  st.add(new THREE.PlaneGeometry(90, 60), { em: 0.95, fog: 1 }, M(0, 0, -26));
  for (const [px, y0, y1, w] of [[1300, 20, 300, 46], [1395, 60, 250, 40], [1520, -20, 420, 60], [1690, 60, 330, 44]]) { const a = at(px - w / 2, y0, -24), b = at(px + w / 2, y1, -24); st.add(new THREE.PlaneGeometry(b.x - a.x, a.y - b.y), { em: 1.3, fog: 1 }, M((a.x + b.x) / 2, (a.y + b.y) / 2, -24)); } // wysokie szczeliny
  { const p = at(1250, 0, -3.6); cloth(st, p.x, at(0, -30, -3.6).y, -3.6, 1.05, 3.4, { a: 1.6, c: look.cloth }, 4); }
  for (const [px, z, w, h, r] of [[1190, -10, 2.3, 9.2, 6], [1420, -14, 3.0, 9.6, 5], [1570, -9.5, 1.9, 5.6, 4], [1775, -8.5, 2.3, 10.5, 7]]) { const p = at(px, 860, z); shelf(st, p.x, p.y, z, w, h, r, { a: 1.0 }); }
  for (const [px, py, w] of [[1290, 905, 2.6], [1430, 935, 3.4], [1560, 890, 2.2]]) { const p = at(px, py, -7.8); box(st, p.x, p.y - 3, -7.8, w, 6, 1.5, { a: 1 }); } // skrzynie z aktami na podłodze
  // --- plan 4: ściana z oknem
  const z4 = -6, c = at(610, 0, z4).x, k = 1.3;
  archWindow(st, { x: c, y0: -4.5, spring: 1.2 * k, hw: 3.45 * k, z: z4, rise: 0.95, bars: 3, rows: [-0.75 * k], em: 1.0, wall: [-20, at(1075, 0, z4).x, -9, 12], o: { a: 1, fog: 0.12 }, ob: { a: 1, fog: 0.3 } });
  // --- plan 3: kolumny
  column(st, at(150, 0, -2.5).x, -8, at(0, 120, -2.5).y, -2.5, 0.72); column(st, at(1085, 0, -2.5).x, -8, at(0, 150, -2.5).y, -2.5, 0.66);
  const ly0 = at(0, 175, -2.5).y; lintel(st, at(205, 0, -2.5).x, at(1025, 0, -2.5).x, ly0, 9, at(0, 45, -2.5).y, -2.5, 1.4);
  lintel(st, at(235, 0, -2.2).x, at(995, 0, -2.2).x, ly0 - 0.1, ly0 + 2.6, at(0, 62, -2.2).y, -2.9, 0.9, { a: 1.2 });
  const zr = -7.5; column(st, at(1640, 0, zr).x, -9, 9, zr, 0.8);
  // --- łańcuchy
  const C = (o, s, ...p) => chain(st, p.map(([x, y]) => at(x, y, o)), s);
  C(-1.8, 0.36, [330, 60], [330, 250], [335, 400]); C(-1.8, 0.33, [330, 90], [400, 290], [470, 90]); C(-1.8, 0.33, [905, 60], [905, 290]); C(-1.8, 0.3, [905, 70], [845, 190], [790, 70]);
  C(-5, 0.36, [1260, -20], [1262, 190]);
  // --- lampy sufitowe w sali
  for (const [x, y, z] of [[1455, 235, -8], [1690, 150, -5]]) { const p = at(x, y, z); cyl(st, p.x, p.y + 6, z, 0.04, 0.04, 12); cyl(st, p.x, p.y, z, 0.12, 0.75, 0.55); }
  // --- plan 2: postać
  st.add(clerk(), {}, M(FX, DESK, -0.4, 0, 0, 0, 1));
  const sx = FX + 2.74, sy = DESK; // pieczęć w dłoni
  cyl(st, sx, sy + 1.33, 0.95, 0.075, 0.09, 1.5, { a: 1.3 }); cyl(st, sx, sy + 0.72, 0.95, 0.12, 0.34, 0.24, { a: 1.2 }); box(st, sx, sy + 0.52, 0.95, 0.84, 0.2, 0.6, { a: 1.5 });
  // --- biurko
  const X0 = at(205, 0).x, X1 = at(1085, 0).x, XM = (X0 + X1) / 2, W = X1 - X0;
  box(st, XM, DESK - 0.13, 0.75, W + 0.3, 0.24, 3.1, { a: 1.12 }); box(st, XM, DESK - 0.36, 0.7, W, 0.24, 2.9, { a: 1.0 }); box(st, XM, DESK - 2.6, 0.6, W - 0.35, 4.4, 2.6, { a: 0.85 });
  for (let i = 0; i < 4; i++) { const x = X0 + 1.25 + i * (W - 2.5) / 3, z = 1.92; box(st, x, DESK - 1.75, z, 1.7, 0.12, 0.12, { a: 1.05 }); box(st, x, DESK - 0.75, z, 1.7, 0.12, 0.12, { a: 1.2 }); box(st, x - 0.8, DESK - 2.2, z, 0.12, 3, 0.12, { a: 1.05 }); box(st, x + 0.8, DESK - 2.2, z, 0.12, 3, 0.12, { a: 1.05 }); }
  cloth(st, FX - 1.25, DESK + 0.01, 2.36, 0.95, 1.9, { a: 1.5, c: look.cloth }, 4);   // sukno z pieczęcią
  // --- na biurku: teczki, papier, kałamarz, stojak na pieczęcie, lampka
  folders(st, X0 + 0.85, DESK, 0.7, 11, 1.25, {}, 0.02); folders(st, X0 + 2.0, DESK, 1.0, 4, 1.05); folders(st, X1 - 0.5, DESK, 0.1, 3, 1.0);
  box(st, FX - 0.1, DESK + 0.03, 1.4, 1.5, 0.05, 1.1, { a: 2.0 }, 0, 0.08, 0.01);
  const lx = at(1000, 0).x * 0.945, ly = DESK; // lampka: noga i klosz
  cyl(st, lx, ly + 0.05, 1.1, 0.24, 0.28, 0.1); cyl(st, lx, ly + 0.45, 1.1, 0.045, 0.06, 0.8); st.add(new THREE.CapsuleGeometry(0.13, 0.44, 6, 16), { em: 2.15, c: look.lamp }, M(lx, ly + 0.86, 1.1, 0, 0, Math.PI / 2));
  box(st, lx, ly + 0.99, 1.15, 0.8, 0.16, 0.4);
  // --- plan 1: ciemne stosy u dołu, prawa strona spokojna
  for (const [px, py, z, n, w] of [[60, 1000, 3, 9, 1.7], [1230, 1040, 0.5, 9, 1.4], [1370, 1060, 0.5, 5, 1.5], [1800, 1050, 2, 15, 1.7], [1650, 1080, 2, 6, 1.6]]) { const p = at(px, py, z); folders(st, p.x, p.y, z, n, w, { a: 0.8 }); }
  box(st, 0, at(0, 1060, 0.5).y - 1, 0, 40, 2, 5, { a: 0.7 });
  column(st, at(1905, 0, 1.5).x, -9, 9, 1.5, 0.75, { a: 0.8 }); box(st, at(-5, 0, 2).x, 0, 2, 0.9, 20, 1, { a: 0.75 });
  // --- warstwy dymu
  st.smoke(-15.5, 0.6, 3, 5); st.smoke(-7, 0.4, 3, 4, 0.05, 0.7); st.smoke(-4, 0.35, 4, 5, 0.05, 0.9); st.smoke(-1.2, 0.4, 3, 4, 0.1, 0.75); st.smoke(2.6, 0.4, 3, 6, 0.0, 0.34);
  st.build(); return st;
}
const cache = {};
export const shot = (id, w) => (cache[id] ??= shooter(build(LOOKS[id])))(LOOKS[id], w);
