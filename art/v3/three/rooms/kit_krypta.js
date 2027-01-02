// Klocki krypty założycieli (uzupełnienie kit.js i kit_kaplica.js): kości, stosy czaszek, sarkofagi z leżącą figurą, zimne ogarki.
import * as K from './kit.js';
import * as C from './kit_kaplica.js';
const { T, V, rect, rnd } = K;

/** Kość długa między punktami: trzon i po dwie główki. */
export function bone(a, b, r = 3.2) {
  const id = K.group(), o = { id, v: 0 }, d = b.clone().sub(a).normalize(), s = V(-d.z, d.y * 0.2, d.x).normalize().multiplyScalar(r * 0.85);
  K.rod(a, b, r * 0.72, 'zielen', { ...o, seg: 12 });
  for (const p of [a, b]) for (const k of [-1, 1]) K.ball(p.clone().addScaledVector(s, k), r * 1.12, 'zielen', o);
}
/** Kości rozrzucone na posadzce wokół punktu. */
export function litter(p, n, w = 30, { skull = 0 } = {}) {
  for (let i = 0; i < n; i++) { const a = rnd(0, 3.1), l = rnd(11, 20), c = V(p.x + rnd(-w, w), 4 + (i % 3) * 2, p.z + rnd(-w, w) * 0.6), u = V(Math.cos(a) * l, rnd(-1, 2), Math.sin(a) * l); bone(c.clone().sub(u), c.clone().add(u), rnd(2.6, 3.6)); }
  if (skull) C.skull(p.x + rnd(-8, 8), skull * 0.85, p.z + 6, skull, { turn: rnd(-0.7, 0.7) });
}
/** Półka kostna: dwa rzędy czaszek na kościach ułożonych czołem ku widzowi. */
export function ossuary(x, y, w, z, r = 10.5) {
  const n = Math.max(2, Math.floor(w / (r * 2.05))), st = w / n;
  for (let i = 0; i < n * 2; i++) { const q = x - w / 2 + st * (i + 0.5) / 2; K.rod(V(q, y + 5, z - 30), V(q, y + 5, z + rnd(-3, 2)), 4.6, 'zielen', { v: 0, seg: 14 }); }
  for (let i = 0; i < n; i++) if (rnd() > 0.08) C.skull(x - w / 2 + st * (i + 0.5), y + 10 + r, z - r + rnd(-3, 2), r, { turn: rnd(-0.3, 0.3) });
}
/** Nisza grobowa: węgary, nadproże i próg z ciosów, ciemne wnętrze. Zwraca test „w otworze”. */
export function loculus(x, y0, y1, w, { t = 13 } = {}) {
  const a = w / 2; K.plane(w + 20, y1 - y0 + 20, 'czern', { p: V(x, (y0 + y1) / 2, -46), soft: true, cast: false });
  for (const s of [-1, 1]) K.face(K.chip(rect(Math.min(x + s * a, x + s * (a + t)), y0, Math.max(x + s * a, x + s * (a + t)), y1), 3, 0.1), -44, 8, 'ciosy', 3);
  K.face(K.chip(rect(x - a - t - 3, y1, x + a + t + 3, y1 + t), 3, 0.1), -44, 11, 'ciosy', 3.5); K.face(K.chip(rect(x - a - t - 3, y0 - t, x + a + t + 3, y0), 3, 0.1), -44, 14, 'ciosy', 3.5);
  return (X, Y) => Math.abs(X - x) < a + 4 && Y > y0 - 4 && Y < y1 + 4;
}
/** Sarkofag bokiem do widza: cokół, skrzynia z arkadkami, wieko, leżąca rogata figura założyciela. `ajar` – wieko odsunięte o tyle. */
export function coffin(x, z, { w = 150, h = 44, d = 62, y = 0, figure = true, ajar = 0, arches = 4 } = {}) {
  const a = w / 2, b = d / 2, Y = y + 8;
  K.flat(K.chip(rect(x - a - 9, z - b - 9, x + a + 9, z + b + 9), 4, 0.15), y, Y, 'ciosy', 3, { v: -0.2 });
  K.box(x - a, Y, z - b, x + a, Y + h, z + b, 'mur', 4, { v: 0.5 });
  const st = (w - 16) / arches;
  for (let i = 0; i < arches; i++) { // ślepe arkadki na licu
    const c = x - a + 8 + st * (i + 0.5), r = st * 0.36, pts = [[c - r, Y + 6], [c + r, Y + 6]]; for (let k = 0; k <= 8; k++) { const q = Math.PI * k / 8; pts.push([c + Math.cos(q) * r, Y + h - 10 - r + Math.sin(q) * r]); }
    K.face(pts, z + b - 2, z + b + 0.8, 'czern', 0, { v: 0 });
  }
  const top = Y + h;
  if (ajar) { K.flat(rect(x - a + 9, z - b + 9, x + a - 9, z + b - 9), top - 3, top + 0.6, 'czern', 0, { v: 0 }); }
  const L = () => {
    K.flat(K.chip(rect(x - a - 6, z - b - 6, x + a + 6, z + b + 6), 4, 0.15), top, top + 9, 'ciosy', 3.5, { v: 0.4 });
    K.flat(K.chip(rect(x - a + 3, z - b + 5, x + a - 3, z + b - 5), 3, 0), top + 8, top + 15, 'ciosy', 3, { v: 0.1 });
    if (figure) effigy(x, top + 15, z, w * 0.84);
  };
  if (ajar) K.spin(() => L, V(x - a * 1.3, 0, z + b), ajar); else L();
}
/** Leżąca figura: poduszka, rogata głowa, płaszcz, złożone dłonie, stopy. Długość l wzdłuż x, głowa z lewej. */
function effigy(x, y, z, l) {
  const id = K.group(), o = { id, v: 0.2 }, e = (px, py, pz, sx, sy, sz) => K.ball(V(px, py, pz), 1, 'ciosy', o).scale.set(sx, sy, sz), x0 = x - l / 2;
  K.flat(K.chip(rect(x0 - 2, z - 15, x0 + 24, z + 15), 4, 0), y - 1, y + 6, 'mur', 3, { v: 0.6 });
  e(x0 + 13, y + 10, z, 9, 8.5, 8.5);
  for (const s of [-1, 1]) C.tube([V(x0 + 9, y + 13, z + s * 6), V(x0 + 2, y + 15, z + s * 13), V(x0 - 7, y + 19, z + s * 14)], 3, 0.8, 'ciosy', { id });
  e(x0 + 40, y + 5, z, 22, 9, 15); e(x0 + 74, y + 3, z, 40, 8, 13); e(x0 + l - 8, y + 6, z - 5, 6, 9, 5); e(x0 + l - 8, y + 6, z + 5, 6, 9, 5);
  e(x0 + 46, y + 14, z + 1, 8, 4, 6);
  K.rod(V(x0 + 52, y + 13, z), V(x0 + l - 20, y + 9, z), 2, 'mosiadz', { v: 0 }); // berło założyciela
}
/** Ogarek z chłodnym płomykiem. */
export function wisp(x, y, z, h = 14, r = 5) {
  C.candle(x, y, z, h, r); const g = K.ball(V(x, y + h + 7, z), 3.3, 'zar', { v: 0, cast: false }); g.scale.y = 1.9;
}
