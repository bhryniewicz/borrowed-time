// Podmalówki symboli wielkiego bębna bonusu (G3, 27.12.2026). Układ jak w art/v3/gen_drum_symbols.py: komórki starego
// rysunku (1 komórka = 3 px), x w prawo, y w dół – kształt i położenie części te same, przybywa szczegółu.
// Materiały spoza rampy kitu (skóra teczki, żar oczu) podstawia g3.json przez `ramps` (rampy dopisuje buduj.py).
import * as THREE from 'three';
import { smooth } from '/kit.js';
import { ICONS as COIN } from '/coin.js';
import { ICONS as G1 } from '/g1.js';
import { sculpt, sm, ell, rbox, tube as taper } from '/prizekit.js';

const TAU = Math.PI * 2;

/** Scena w komórkach: środek rysunku (cx, cy), `half` – pół szerokości kadru w komórkach. */
export class Cells {
  constructor(k, cx, cy, half) {
    this.k = k; this.cx = cx; this.cy = cy;
    this.g = new THREE.Group();
    this.g.scale.setScalar(1.08 / half);
    k.root.add(this.g);
  }
  at(x, y, z = 0) { return [x - this.cx, this.cy - y, z]; }
  o(x, y, z, o) { return { to: this.g, ...o, pos: this.at(x, y, z) }; }
  poly(pts, z, o = {}) {
    const f = (l) => l.map(([x, y]) => [x - this.cx, this.cy - y]);
    return this.k.plate(f(pts), { bevel: 0.3, h: 0.8, ...o, to: this.g, holes: (o.holes ?? []).map(f), pos: [0, 0, z] });
  }
  box(x0, y0, x1, y1, z, o = {}) { return this.poly([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], z, o); }
  /** Kreska rysunku: cienki pasek o grubości w. */
  line(x0, y0, x1, y1, w, z, o = {}) {
    const l = Math.hypot(x1 - x0, y1 - y0), a = -(y1 - y0) / l * w / 2, b = (x1 - x0) / l * w / 2;
    return this.poly([[x0 + a, y0 + b], [x1 + a, y1 + b], [x1 - a, y1 - b], [x0 - a, y0 - b]], z, { bevel: 0, h: 0.1, ...o });
  }
  tube(pts, r, z, o = {}) { return this.k.tube(pts.map(([x, y, q]) => this.at(x, y, z + (q ?? 0))), r, { ...o, to: this.g }); }
  ball(x, y, z, r, o = {}) { return this.k.ball(r, this.o(x, y, z, o)); }
  ring(x, y, z, R, r, o = {}) { return this.k.ring(R, r, this.o(x, y, z, o)); }
  turn(x, y, z, prof, o = {}) { return this.k.turn(prof, this.o(x, y, z, o)); }
  geo(g, x, y, z, o = {}) { return this.k.add(g, this.o(x, y, z, o)); }
}
const ellipse = (x, y, a, b = a, n = 60) => Array.from({ length: n }, (_, i) => [x + a * Math.cos(i / n * TAU), y + b * Math.sin(i / n * TAU)]);
const round = (x0, y0, x1, y1, r) => [[x0 + r, y0], [x1 - r, y0], [x1 - r * 0.3, y0 + r * 0.3], [x1, y0 + r], [x1, y1 - r],
  [x1 - r * 0.3, y1 - r * 0.3], [x1 - r, y1], [x0 + r, y1], [x0 + r * 0.3, y1 - r * 0.3], [x0, y1 - r], [x0, y0 + r], [x0 + r * 0.3, y0 + r * 0.3]];

/** Czaszka firmy: środek (x, y), szerokość w komórkach; `brow` – ściągnięte brwi Szefa. */
export function skull(c, x, y, z, w, brow = false) {
  const s = w / 40, bone = { ramp: 'bone', part: 20, scale: s };
  const f = (X, Y, Z) => {
    X = Math.abs(X);
    let d = sm(ell(X, Y, Z, [0, 6, -2], [20, 15.5, 18]), ell(X, Y, Z, [13, -4, 6], [6.5, 4.6, 8]), 4);
    d = sm(d, rbox(X, Y, Z, [0, -10, 5], [10.5, 5.5, 8], 3), 4);
    d = Math.max(d, -ell(X, Y, Z, [8.8, -1.4, 18], [5.8, 5.4, 10]));
    return Math.max(d, -ell(X, Y, Z, [0, -8, 18], [2.3, 3.6, 7]));
  };
  c.geo(sculpt(f, [-23, -18, -23], [23, 24, 20], 0.7), x, y, z, bone);
  const p = (X, Y) => [x + X * s, y - Y * s];
  for (const q of [-1, 1]) {
    c.geo(new THREE.SphereGeometry(1, 32, 24), ...p(q * 8.8, -1.4), z + 9.4 * s, { ramp: 'ink', part: 21, scale: [6 * s, 5.7 * s, 5.6 * s] });
    c.ball(...p(q * 8.8, -1.4), z + 15.4 * s, 2.5 * s, { ramp: 'green', part: 21, tone: 1.6 });
  }
  c.poly([p(0, -4), p(2.9, -9.6), p(1.2, -10.4), p(0, -9), p(-1.2, -10.4), p(-2.9, -9.6)], z + 13 * s, { ramp: 'ink', part: 21, h: s, bevel: 0 });
  c.poly([p(-9.6, -13), p(9.6, -13), p(8.6, -18.6), p(-8.6, -18.6)], z + 12 * s, { ramp: 'ink', part: 21, h: 1.4 * s, bevel: 0 });
  for (let i = 0; i < 5; i++) {  // zęby: górne i dolne, przerwy tuszem
    const X = (i - 2) * 3.9;
    c.poly([p(X - 1.4, -12), p(X + 1.4, -12), p(X + 1.2, -17.4), p(X - 1.2, -17.4)], z + 13 * s, { ramp: 'bone', part: 20, h: 1.6 * s, bevel: 0.4 * s });
  }
  c.poly([p(-10.4, -15), p(-8.6, -17.6), p(8.6, -17.6), p(10.4, -15), p(9, -21.2), p(6, -23), p(-6, -23), p(-9, -21.2)], z + 11 * s,
    { ramp: 'bone', part: 22, h: 4 * s, bevel: 1 * s, tone: 0.86 });
  if (brow) for (const q of [-1, 1])
    c.poly([p(q * 17.5, 6.6), p(q * 17, 3), p(q * 2.8, -2.4), p(q * 4.2, 1.4)], z + 17 * s, { ramp: 'ink', part: 21, h: 2 * s, bevel: 0 });
}

const HEART = (x, y, z) => {
  let d = sm(ell(x, y, z, [-10.5, 7, 0], [12.5, 12, 11]), ell(x, y, z, [10.5, 7, 0], [12.5, 12, 11]), 3);
  d = sm(d, ell(x, y, z, [0, -5, 0], [18, 12, 11]), 6);
  d = sm(d, ell(x, y, z, [0, -16, 0], [12, 9, 7.5]), 7);
  return sm(d, ell(x, y, z, [0, -24, 0], [6, 4.5, 4]), 6);
};

/** Zegarek bonusu (29.12.2026): złoty, z otwartą kopertą na czerwonym aksamicie, cyframi rzymskimi i złotym łańcuchem –
 *  żeby nie mylił się ze stalowym zegarkiem z automatu podstawowego. `show` – pokaz wygranej: bez wskazówek i łańcucha. */
export const WATCH = [23.4, 18.2];
export function goldWatch(c, show = false) {
  const [X, Y] = WATCH, gold = (o) => ({ ramp: 'gold', ...o });
  if (!show) {
    const path = new THREE.CatmullRomCurve3([[26.4, 2.9], [31, 2.2], [35.4, 4.8], [37.6, 9.6], [37.4, 15], [39, 20.6], [37.6, 26.4]].map(([x, y]) => new THREE.Vector3(x, y, 0)));
    for (let i = 0, n = 13; i < n; i++) {
      const p = path.getPointAt(i / (n - 1)), t = path.getTangentAt(i / (n - 1));
      const m = c.geo(new THREE.TorusGeometry(1.35, 0.55, 20, 48), p.x, p.y, 0, gold({ part: 10 + (i % 4), scale: [1.4, 1, 1], tone: 0.85 }));
      m.rotation.set(0, 0, Math.atan2(-t.y, t.x));
      if (i % 2) m.rotateX(1.2);
    }
  }
  // otwarta koperta na zawiasie z lewej: aksamit w złotej obręczy
  const lid = new THREE.Group();
  lid.position.set(...c.at(12.2, Y, 1.5));
  lid.rotation.set(0, 1.02, 0.05);
  c.g.add(lid);
  const L = (prof, o) => c.k.turn(prof, { ...o, to: lid, pos: [-10.6, 0, 0] });
  L([[8.4, 0.5], [8.9, 1.5], [9.9, 1.7], [10.6, 0.9], [10.8, 0]], gold({ part: 5, tone: 1.5 }));
  L([[0, -0.6], [5, -0.4], [8.6, 0.5]], { ramp: 'red', part: 6, tone: 1.5 });
  L([[4.3, 0.1], [4.6, 0.35], [5.1, 0.35], [5.4, 0.1]], gold({ part: 6, tone: 1.6 }));
  c.box(11.4, Y - 2.6, 13, Y + 2.6, 1.6, gold({ part: 7, h: 1.4, bevel: 0.5, tone: 1.1 }));
  // ucho, koronka
  c.ring(X, 3.4, 0, 2.5, 0.8, gold({ part: 1 }));
  c.box(X - 2.3, 5.4, X + 2.3, 8.2, 0.4, gold({ part: 2, h: 1.4, bevel: 0.6 }));
  for (const x of [-1.2, 0, 1.2]) c.box(X + x - 0.16, 5.8, X + x + 0.16, 7.8, 2.2, { ramp: 'ink', part: 2, h: 0.1, bevel: 0 });
  // koperta z karbowanym rantem i tarcza
  c.turn(X, Y, 0, [[8, 1.6], [8.3, 2.7], [8.9, 3.3], [9.7, 3.3], [10.4, 2.6], [11, 1.4], [11.2, 0]], gold({ part: 3, tone: 1.45 }));
  for (let i = 0; i < 40; i++) {
    const a = i / 40 * TAU;
    c.line(X + Math.sin(a) * 10.1, Y - Math.cos(a) * 10.1, X + Math.sin(a) * 10.9, Y - Math.cos(a) * 10.9, 0.34, 3.1, gold({ part: 3, tone: 0.25 }));
  }
  c.turn(X, Y, 0, [[0, 1.9], [7.7, 1.4], [8.1, 1.6]], { ramp: 'paper', part: 4 });
  const q = { part: 4, h: 0.05, bevel: 0, ramp: 'ink' };
  for (let i = 0; i < 12; i++) {  // cyfry jak rzymskie: podwójne kreski na 12, 3, 6, 9
    const a = i / 12 * TAU, ux = Math.sin(a), uy = -Math.cos(a);
    for (const s of i % 3 ? [0] : [-0.62, 0.62])
      c.line(X + ux * (i % 3 ? 6.3 : 5.1) - uy * s, Y + uy * (i % 3 ? 6.3 : 5.1) + ux * s, X + ux * 7.4 - uy * s, Y + uy * 7.4 + ux * s, i % 3 ? 0.42 : 0.62, 2.1, q);
  }
  if (show) return;
  const hand = (deg, l, w, ramp) => {
    const a = deg * Math.PI / 180, u = [Math.sin(a), -Math.cos(a)], P = (d, s) => [X + u[0] * d - u[1] * s * w / 2, Y + u[1] * d + u[0] * s * w / 2];
    c.poly([P(-1.4, 0.7), P(l * 0.6, 0.8), P(l * 0.72, 1.7), P(l, 0.2), P(l, -0.2), P(l * 0.72, -1.7), P(l * 0.6, -0.8), P(-1.4, -0.7)], 2.6, { ramp, part: 4, h: 0.1, bevel: 0 });
  };
  hand(60, 6.6, 0.85, 'ink');
  hand(-55, 4.7, 1.1, 'ink');
  c.turn(X, Y, 2.8, [[0, 0], [1.0, 0]], { ramp: 'red', part: 4 });
}

export const ICONS = {
  survivor: G1.survivor,  // ten sam Ocalony co na zwykłym automacie, tylko większy
  big_coin(k) {
    const c = new Cells(k, 20.5, 15.5, 22);
    let part = 2;
    const lying = (x, y, z) => {  // moneta na płask: wierzch, rant z ząbkami
      const g = new THREE.Group(), id = part++, o = { to: g, ramp: 'gold', part: id };
      g.position.set(...c.at(x, y, z));
      g.rotation.x = -1.16;
      c.g.add(g);
      const teeth = Array.from({ length: 208 }, (_, i) => { const a = i / 208 * TAU, r = i % 8 < 4 ? 5.15 : 4.7; return [r * Math.cos(a), r * Math.sin(a)]; });
      k.plate(teeth, { ...o, h: 2, bevel: 0, pos: [0, 0, -2.3], tone: 0.5 });
      k.turn([[0, 0], [3.4, 0]], { ...o, tone: 1.05 });
      k.turn([[3.4, 0], [3.9, 0]], { ...o, tone: 0.5 });
      k.turn([[3.9, 0], [4.1, 0.3], [4.8, 0.3], [5.15, -0.25]], { ...o, tone: 1.4 });
    };
    [12, 29.2].forEach((x) => lying(x, 19.2, -3));
    [10, 20.6, 31.2].forEach((x) => lying(x, 23.2, 2));
    [5.6, 15.6, 25.6, 35.6].forEach((x) => lying(x, 27.2, 7));
    const g = new THREE.Group(), had = new Set(k.root.children);
    COIN.coin(k, THREE);
    for (const m of [...k.root.children]) if (!had.has(m)) { if (m.userData.part !== 1) m.userData.part = 30; g.add(m); }
    g.scale.setScalar(9.9);
    g.position.set(...c.at(20.5, 9.9, 9));
    c.g.add(g);
  },

  big_blood(k) {
    const c = new Cells(k, 24.5, 15, 22);
    const st = (o) => ({ ramp: 'steel', bevel: 0.7, h: 3, ...o });
    c.box(2.6, 25.4, 37.4, 29.4, -5, st({ part: 1, tone: 0.8, h: 4 }));  // szyna z rowkiem
    c.box(4, 27.3, 36, 27.8, -0.2, { ramp: 'ink', part: 1, bevel: 0 });
    c.geo(new THREE.CylinderGeometry(1.7, 1.7, 9, 40).rotateZ(Math.PI / 2), 39, 15, 0, { ramp: 'steel', part: 2 });
    for (let x = 36.8; x < 41.6; x += 1.2) c.geo(new THREE.CylinderGeometry(2.1, 2.1, 0.55, 40).rotateZ(Math.PI / 2 + 0.12), x, 15, 0, { ramp: 'steel', part: 2 });
    c.geo(new THREE.CapsuleGeometry(1.15, 14.5, 12, 32), 43.4, 15, 2, { ramp: 'steel', part: 3 });
    for (const y of [7.6, 22.4]) c.ball(43.4, y, 2, 1.6, { ramp: 'steel', part: 4 });
    c.geo(new THREE.SphereGeometry(1.7, 32, 24), 43.4, 15, 3, { ramp: 'steel', part: 5 });
    const hs = 8.6 / 22.5;
    c.geo(sculpt(HEART, [-25, -31, -15], [25, 23, 15], 0.7), 20.5, 13, 0, { ramp: 'red', part: 10, scale: [hs * 1.12, hs, hs] });
    c.tube([[18.2, 9, 0], [17.7, 4, 0.4], [18.6, 0.4, 0.4]], 1.9, -1, { ramp: 'red', part: 11 });
    c.tube([[22.4, 8, 0], [23.6, 4, 0], [26.6, 1.6, 0]], 1.6, -1.6, { ramp: 'red', part: 12 });
    c.geo(new THREE.CylinderGeometry(1.3, 1.3, 0.4, 32), 18.6, 0.3, -0.4, { ramp: 'ink', part: 11, rot: [0.7, 0, 0] });
    const vein = (pts, r, tone) => c.tube(pts, r, 3.6, { ramp: 'red', part: 10, tone });
    vein([[20.6, 8], [19.6, 12, 0.6], [21.2, 15.5, 0.4], [20.2, 20, -0.8]], 0.42, 0.35);
    vein([[20, 13, 0.4], [17.4, 14.6, 0.2], [16.4, 16.8, -0.6]], 0.32, 0.35);
    vein([[21, 15, 0.4], [23.6, 16.6, 0], [24.4, 18.6, -0.9]], 0.32, 0.3);
    vein([[21, 10.4, 0.4], [23.6, 9.4, 0.2], [25.6, 10.6, -0.3]], 0.28, 0.35);
    c.geo(new THREE.SphereGeometry(1, 24, 16), 15.3, 8.2, 3.6, { ramp: 'bone', part: 10, scale: [1.6, 0.75, 0.6], rot: [0, 0, 0.7], tone: 1.5 });
    for (const [x0, x1, q] of [[3.4, 10.6, 1], [29.6, 36.4, -1]]) {
      const id = q > 0 ? 6 : 7, tip = q > 0 ? x1 : x0;
      for (let y = 7; y < 23; y += 2) c.poly([[tip - q * 1.5, y - 0.95], [tip + q * 0.4, y - 0.95], [tip + q * 1.7, y], [tip + q * 0.4, y + 0.95], [tip - q * 1.5, y + 0.95]], 3, { ramp: 'steel', part: id, h: 1.6, bevel: 0.2, tone: 1.2 });
      c.box(x0, 5.6, x1, 26, 0, st({ part: id, h: 4, bevel: 0.9 }));
      c.box(x0 + 1.5, 7.6, x1 - 1.5, 12.4, 4.6, { ramp: 'steel', part: id, h: 0.2, bevel: 0.2, tone: 0.8 });
      c.turn((x0 + x1) / 2, 16.4, 5, [[0, 0.3], [0.9, 0.3], [1.5, 0]], { ramp: 'ink', part: id });
      c.ring((x0 + x1) / 2, 16.4, 5, 1.5, 0.28, { ramp: 'steel', part: id });
      for (const y of [22.8]) c.ball((x0 + x1) / 2, y, 5, 0.65, { ramp: 'steel', part: id + 20 });
    }
    for (const [x, y0, y1] of [[14.2, 20.6, 25.6], [25.4, 21, 25.2]]) c.tube([[x, y0], [x, (y0 + y1) / 2], [x, y1]], 0.7, 0, { ramp: 'red', part: 13, tone: 0.8 });
    c.poly(smooth([[14.4, 25.2], [20, 24.6], [25.6, 25.2], [24.4, 26.8], [21.6, 26.8], [20.8, 29], [19.8, 29], [19.4, 26.8], [15.8, 26.6]]), 0.2, { ramp: 'red', part: 14, h: 0.5, bevel: 0.25 });
  },

  // Dużo Ektoplazmy = ssawka firmy z pokazu wygranej (autor 31.12.2026): lejek, zbiornik z duszkiem, ciemny korpus, naklejka.
  // Uproszczona bryła z ../../bonus_prizes/big_souls/scene.js; napis naklejki to kreski (na polach bębna bez liter i cyfr).
  big_souls(k) {
    const c = new Cells(k, 21.5, 15.5, 22), st = (o) => ({ ramp: 'steel', ...o }), Y = 21.4;
    const X = (x, y, z, prof, o) => c.geo(new THREE.LatheGeometry(prof.map((p) => new THREE.Vector2(...p)), 96).rotateZ(Math.PI / 2), x, y, z, st(o));  // oś w lewo
    const V = (x, y, z, prof, o) => c.geo(new THREE.LatheGeometry(prof.map((p) => new THREE.Vector2(...p)), 96), x, y, z, st(o));  // oś w górę
    // wąż, uchwyt, spust
    const hose = new THREE.CatmullRomCurve3([[33, 21.6], [38, 21.8], [40.4, 18.6], [39.4, 14.8], [35, 14.6]].map(([x, y]) => new THREE.Vector3(...c.at(x, y, -3))));
    c.geo(new THREE.TubeGeometry(hose, 120, 1.25, 20), 0, 0, 0, { ramp: 'dark', part: 1 }).position.set(0, 0, 0);
    for (let i = 1; i < 11; i++) {
      const m = c.geo(new THREE.TorusGeometry(1.35, 0.42, 14, 40), 0, 0, 0, st({ part: 1, tone: 0.8 }));
      m.position.copy(hose.getPointAt(i / 11));
      m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), hose.getTangentAt(i / 11));
    }
    c.poly([[25.4, 24], [30, 24], [32.4, 29.4], [27.8, 30]], -2, st({ part: 2, h: 3, bevel: 0.7, tone: 1.3 }));
    c.poly([[27, 28.9], [32.8, 28.1], [33.5, 30], [27.4, 30.8]], -1.6, st({ part: 3, h: 4, bevel: 0.6 }));
    c.tube([[20.6, 24.6], [20.8, 27.4], [23.4, 28.2], [26, 27.4]], 0.6, -0.5, st({ part: 4 }));
    // korpus: szyjka, turbina, obręcze
    X(17, Y, 0, [[3.1, -5], [3.1, 5]], { part: 5 });
    X(27, Y, 0, [[3, -6.6], [4.6, -5.6], [5.1, -4.6], [5.1, 4.6], [4.6, 5.4], [3, 6]], { part: 6 });
    X(21.6, Y, 0, [[4.4, -0.8], [5.5, -0.5], [5.5, 0.5], [4.4, 0.8]], { part: 7, tone: 1.2 });
    X(32.4, Y, 0, [[4.4, -0.8], [5.5, -0.5], [5.5, 0.5], [4.4, 0.8]], { part: 8, tone: 1.2 });
    // naklejka „TEST 03” – kreski zamiast liter
    c.poly([[23.6, 18.2], [30.2, 17.8], [30.6, 25], [24, 25.4]], 5.3, { ramp: 'paper', part: 9, h: 0.2, bevel: 0.1, tone: 1.2 });
    for (let i = 0; i < 4; i++) c.line(24.75 + i * 1.5, 19.3 - i * 0.09, 24.82 + i * 1.5, 20.8 - i * 0.09, 0.8, 5.85, { ramp: 'ink', part: 9, h: 0.02 });
    for (const x of [25.7, 28.7]) c.line(x, 21.7 - (x - 25.7) * 0.06, x + 0.1, 24.4 - (x - 25.7) * 0.06, 1.7, 5.85, { ramp: 'ink', part: 9, h: 0.02 });
    // lejek otwarty w lewo i trochę do widza
    const horn = new THREE.Group();
    horn.position.set(...c.at(5.6, Y - 1.2, 3));
    horn.rotation.set(0, -1.08, 0);
    c.g.add(horn);
    const H = (prof, o) => k.turn(prof, st({ to: horn, ...o }));
    H([[2.8, -11], [3, -8], [4, -5], [6, -2.2], [8.4, 0]], { part: 10, tone: 2.2 });
    H([[0, -5], [4, -3.4], [7.8, -0.2]], { ramp: 'ink', part: 11 });
    H([[1.2, -4.4], [3.6, -3.2], [5.2, -2]], { ramp: 'wood', part: 11, tone: 0.8 });  // zielony poblask w gardzieli
    k.ring(8.5, 0.95, st({ to: horn, part: 12, tone: 1.35 }));
    // zbiornik: podstawa, szkło z cieczą, duszek, pręty, pokrywa
    const T = 27.4;
    V(T, 15.8, 0, [[4.4, -1.8], [7.4, -0.6], [8.1, 0.2], [8.1, 1], [7.2, 1.3]], { part: 13, tone: 1.1 });
    V(T, 9.6, 0, [[7, -5.2], [7, 5.2]], { ramp: 'wood', part: 14 });
    const gh = { ramp: 'green', part: 15 };
    c.poly(smooth([[26.6, 4.9], [29.4, 5.4], [31, 7.6], [31.1, 9.2], [32.9, 9.2], [33, 10.6], [31.2, 11.6], [31, 12.8], [32.2, 14.1], [30.4, 14.3], [27.6, 13.9], [25, 12.8], [23.4, 11.4], [21.8, 11.2],
      [21.7, 9.7], [23.2, 9.3], [23.6, 7], [24.8, 5.4]], 200), 7, { ...gh, h: 0.8, bevel: 0.9, lift: 1.2 });
    for (const [x, y] of [[25.6, 8], [28.7, 8.2]]) {
      c.poly(ellipse(x, y, 0.95, 1.25), 9.3, { ramp: 'ink', part: 15, h: 0.1, bevel: 0 });
      c.poly(ellipse(x - 0.3, y - 0.45, 0.42), 9.6, { ramp: 'glass', part: 15, h: 0.1, bevel: 0 });
    }
    c.poly(ellipse(27, 10.9, 0.85, 1.15), 9.3, { ramp: 'ink', part: 15, h: 0.1, bevel: 0 });
    c.line(21.6, 5.2, 21.6, 8.6, 0.75, 8, { ramp: 'glass', part: 14 });
    for (const x of [-7.3, 7.3]) c.geo(new THREE.CylinderGeometry(0.62, 0.62, 11, 24), T + x, 9.8, 1.5, st({ part: x < 0 ? 16 : 17, tone: 1.2 }));
    V(T, 4.2, 0, [[7.2, -0.7], [8.1, -0.4], [8.1, 0.5], [7.4, 0.9], [6.2, 2.1], [3.6, 2.9], [0, 3.1]], { part: 18, tone: 1.15 });
    V(T, 1, 0, [[1, -0.6], [0.9, 0.1], [1.7, 0.4], [1.6, 0.9], [0, 1.1]], { part: 19, tone: 1.2 });
    // manometr
    c.turn(17.2, 15.6, 5, [[0, 0.4], [1.9, 0.4]], { ramp: 'ink', part: 20 });
    c.ring(17.2, 15.6, 5.2, 2.2, 0.55, st({ part: 21, tone: 1.3 }));
    c.line(16.6, 16.3, 18.2, 14.7, 0.55, 5.8, { ramp: 'paper', part: 20 });
  },

  big_sand(k) {
    goldWatch(new Cells(k, 20.8, 15, 21));
  },

  schematic(k) {  // druk firmy jak w pokazie wygranej: czerwony nagłówek, rysunek Maszyny z wymiarami, pieczęć (autor 01.01.2027)
    const c = new Cells(k, 0, 0, 22);
    const turn = (a, x0 = 0, y0 = 0) => ([x, y]) => [x0 + (x - x0) * Math.cos(a) - (y - y0) * Math.sin(a), y0 + (x - x0) * Math.sin(a) + (y - y0) * Math.cos(a)];
    const tilt = turn(-0.1);  // cały arkusz lekko ukośnie
    const P = (pts, z, o = {}) => c.poly(pts.map(tilt), z, { h: 0.05, bevel: 0, part: 1, ...o, holes: (o.holes ?? []).map((l) => l.map(tilt)) });
    const L = (x0, y0, x1, y1, w, z, o) => {
      const l = Math.hypot(x1 - x0, y1 - y0), a = -(y1 - y0) / l * w / 2, b = (x1 - x0) / l * w / 2;
      P([[x0 + a, y0 + b], [x1 + a, y1 + b], [x1 - a, y1 - b], [x0 - a, y0 - b]], z, o);
    };
    const B = (x0, y0, x1, y1, z, o) => P([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], z, o);
    const pale = { ramp: 'cloth', tone: 0.8 }, pen = { ramp: 'grey' }, red = { ramp: 'red' };
    // arkusz: brzegi lekko poszarpane, cień przy dolnej krawędzi
    P([[-19.6, -12.6], [-8, -12.9], [-7.4, -12.5], [6, -12.8], [19.5, -12.5], [19.8, -3], [19.3, -2.4], [19.7, 12.6], [9, 12.9], [8.4, 12.5], [-5, 12.8],
      [-19.5, 12.5], [-19.8, 4], [-19.3, 3.4]], 0, { ramp: 'paper', h: 0.5, bevel: 0.3 });
    P([[-19.2, 11.5], [19.3, 11.5], [19.3, 12.3], [-19.2, 12.3]], 0.84, { ramp: 'paper', tone: 0.6 });
    P([[7, 12.3], [19.3, -1], [19.3, 12.3]], 0.84, { ramp: 'paper', tone: 0.6 });
    // nagłówek: pasek i „napis” z kresek
    B(-18.2, -11.4, 18.2, -6.6, 0.9, { ...red, part: 2 });
    for (const [x0, x1] of [[-16.6, -13.4], [-12.6, -10.6], [-9.8, -5.6], [12.4, 16.6]]) B(x0, -9.6, x1, -8.2, 1, { ramp: 'bone', part: 2, tone: 1.4 });
    // rysunek Maszyny: piła tarczowa na skrzyni, grube kreski ołówka
    const teeth = (r, R, n) => Array.from({ length: n }, (_, i) => [[R, i], [r, i + 0.3]]).flat().map(([q, i]) => [-6.4 + q * Math.cos(i / n * TAU), 2.9 + q * Math.sin(i / n * TAU)]);
    P(teeth(5.5, 7.2, 12), 0.9, { ...pen, holes: [ellipse(-6.4, 2.9, 4.1)] });
    P(ellipse(-6.4, 2.4, 1.6), 0.9, pen);
    B(-14.6, 5, 1.8, 11, 1, pen);
    B(-13.5, 6.1, 0.7, 9.9, 1.1, { ramp: 'paper' });
    L(-11.8, 8, -6.2, 8, 0.9, 1.2, pen);
    P(ellipse(-2.4, 8, 1.4), 1.2, pen);
    // wymiary: nad tarczą i z lewej
    const dim = { ...red, tone: 0.9 };
    L(-13.6, -5.2, 0.8, -5.2, 0.5, 1, dim); L(-13.6, -6, -13.6, -4.2, 0.6, 1, dim); L(0.8, -6, 0.8, -4.2, 0.6, 1, dim);
    L(-16.8, -4, -16.8, 11, 0.5, 1, dim); L(-17.8, -4, -15.8, -4, 0.6, 1, dim); L(-17.8, 11, -15.8, 11, 0.6, 1, dim);
    // opis z prawej: same kreski
    for (const [y, x] of [[-4.4, 16.6], [-2.2, 14], [0, 17.2]]) L(5, y, x, y, 0.75, 1, pale);
    // pieczęć: ramka i słupki zamiast liter, przybita krzywo
    const st = turn(-0.1, 11, 6.6), S = (pts, z, o = {}) => P(pts.map(st), z, { ...red, ...o, holes: (o.holes ?? []).map((l) => l.map(st)) });
    const q = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
    S(q(3.6, 2.2, 18.4, 11), 1.1, { holes: [q(4.7, 3.3, 17.3, 9.9)] });
    for (const [x0, x1] of [[5.7, 7.3], [8.1, 9.1], [9.9, 11.7], [12.5, 13.5], [14.3, 16.3]]) S(q(x0, 4.3, x1, 7.3), 1.1);
    S(q(5.7, 8.1, 12.6, 8.9), 1.1); S(q(13.6, 8.1, 16.3, 8.9), 1.1);
  },

  jackpot(k) {
    const c = new Cells(k, 22.5, 15, 22);
    const suit = (pts, z, p, o = {}) => c.poly(pts, z, { ramp: 'grey', part: p, h: 1, bevel: 0.6, ...o });
    suit([[13, 20], [32, 20], [35.4, 23], [37.4, 29.6], [7.6, 29.6], [9.6, 23]], -6, 1);
    for (const q of [-1, 1]) {
      const x = (v) => 22.5 + q * v;
      const horn = [[6, 11.4], [10.6, 10.9], [15, 9.6], [18.2, 6.6], [19.4, 0.6]].map(([a, y]) => new THREE.Vector3(...c.at(x(a), y, a > 14 ? (a - 14) * 0.3 : 0)).toArray());
      c.k.add(taper(horn, (u) => (1 - u) ** 0.72 * 3.5 * (1 + 0.055 * Math.sin(u * 62)) + 0.12, 160, 32), { to: c.g, ramp: 'steel', part: 2, tone: q < 0 ? 1.05 : 0.85 });
      for (let i = 0; i < 5; i++) {  // karby rogu
        const cv = new THREE.CatmullRomCurve3(horn.map((p) => new THREE.Vector3(...p))), u = 0.27 + i * 0.125, p = cv.getPoint(u), t = cv.getTangent(u);
        const m = c.k.add(new THREE.TorusGeometry((1 - u) ** 0.72 * 3.5 + 0.04, 0.3, 12, 48), { to: c.g, ramp: 'steel', part: 23 + i, tone: 0.8, pos: p.toArray() });
        m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), t);
      }
      suit([[x(5.4), 21], [x(9.4), 21.6], [x(12.6), 25.4], [x(10.4), 26], [x(10.8), 27.4], [x(6), 29.6], [x(3), 29.6]], -3.4, q < 0 ? 3 : 4, { tone: 1.35 });  // klapy
      c.poly([[x(0.6), 23.2], [x(6.6), 19.6], [x(9.6), 23], [x(4.8), 28.4]], -1.6, { ramp: 'bone', part: q < 0 ? 5 : 6, h: 0.8, bevel: 0.5, tone: q < 0 ? 1 : 0.72 });
    }
    c.box(9.6, 27.4, 12.8, 27.9, -3, { ramp: 'red', part: 1, bevel: 0.1 });  // poszetka
    c.poly([[20.9, 24.6], [24.1, 24.6], [25.6, 29], [24.8, 29.8], [20.2, 29.8], [19.4, 29]], 0, { ramp: 'red', part: 7, h: 0.6, bevel: 0.5 });
    c.line(21.2, 28, 25, 26.6, 0.4, 1.3, { ramp: 'red', part: 7, tone: 0.3 });
    c.poly([[20.2, 21.8], [24.8, 21.8], [24.2, 25], [20.8, 25]], 1, { ramp: 'red', part: 8, h: 0.8, bevel: 0.6 });
    skull(c, 22.5, 14, 8, 18.8, true);
  },
};
