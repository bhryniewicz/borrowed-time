// Zaklęcia automatu bojowego do odblokowania (28.12.2026): Wyścig szczurów, Wspólna wina, Burza mózgów, Bomba zegarowa.
// Współrzędne w kratkach 28×28 jak w g2.js (y w dół), żeby symbole miały tę samą wagę co obecne.
const U = 1 / 13;
const P = (x, y, z = 0) => [(x - 14) * U, (14 - y) * U, z];
const pts = (list) => list.map(([x, y]) => P(x, y).slice(0, 2));
const TAU = Math.PI * 2;
const polar = (cx, cy, r, a) => [cx + r * Math.cos(a), cy + r * Math.sin(a)];
const disc = (cx, cy, r, n = 40) => Array.from({ length: n }, (_, i) => polar(cx, cy, r, i / n * TAU));
const oval = (cx, cy, rx, ry, n = 40) => disc(0, 0, 1, n).map(([x, y]) => [cx + x * rx, cy + y * ry]);
const spin = (list, cx, cy, a) => list.map(([x, y]) => [cx + (x - cx) * Math.cos(a) - (y - cy) * Math.sin(a),
  cy + (x - cx) * Math.sin(a) + (y - cy) * Math.cos(a)]);
const flat = (k, list, z, o) => k.plate(pts(list), { h: 0.02, bevel: 0, pos: [0, 0, z], ...o });

/** Czaszka przodem: puszka, szczęka, oczodoły, nos, zęby; s = połowa szerokości w kratkach. */
function skull(k, cx, cy, s, z, part, bald = false) {
  const at = (x, y) => [cx + x * s, cy + y * s];
  if (!bald) k.ball(s * U, { ramp: 'bone', part, tone: 1.15, pos: P(cx, cy - 0.12 * s, z), scale: [1, 0.92, 0.6] });
  k.plate(pts([[-0.62, 0.3], [0.62, 0.3], [0.5, 1.12], [-0.5, 1.12]].map(([x, y]) => at(x, y))),
    { ramp: 'bone', part, h: 0.1, bevel: 0.04, pos: [0, 0, z + s * U * 0.3] });
  const f = z + s * U * 0.72;
  for (const e of [-1, 1]) flat(k, oval(...at(e * 0.4, 0.08), 0.27 * s, 0.3 * s), f, { ramp: 'ink', part });
  flat(k, [at(0, 0.36), at(0.14, 0.62), at(-0.14, 0.62)], f, { ramp: 'ink', part });
  for (const x of [-0.24, 0, 0.24]) flat(k, [at(x - 0.045, 0.82), at(x + 0.045, 0.82), at(x + 0.045, 1.12), at(x - 0.045, 1.12)], f, { ramp: 'ink', part });
}

const box = (x0, y0, x1, y1, c = 0.4) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]];
const star = (cx, cy, R, r, n, a0 = 0) => Array.from({ length: n * 2 }, (_, i) => polar(cx, cy, i % 2 ? r : R, a0 + i / (n * 2) * TAU));
const FUSE = [[14, 5.6], [14.1, 3.4], [15.4, 1.5], [18, 0.6], [20.8, 1.4], [23, 3.2], [25.6, 3.6]];

/** Bomba zegarowa: ładunek z ikony Wybuchu (trzy żeliwne laski w mosiądzu) z tarczą złotego zegarka z pokazu bonusu.
 *  Wspólna dla ikony i taśm sali (../spellfx_unlock/scenes.js): u = ile lontu spłonęło, red = kąt czerwonej wskazówki
 *  (0 = dwunasta), flick = klatka iskry, hot = laski rozżarzone. */
export function timeBomb(k, THREE, { u = 0, red = 0.3, flick = 0, hot = false, spark = 1 } = {}) {
  const post = (x, z, prof, o) => k.add(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r * U, (14 - y) * U)), 64), { ...o, pos: [(x - 14) * U, 0, z] });
  for (const [x, top, z, part] of [[6.9, 8.4, -0.08, 1], [21.1, 8.4, -0.08, 2], [14, 6, 0.08, 3]]) {
    post(x, z, [[3, top], [3, 26]], { ramp: hot ? 'red' : 'grey', part, tone: hot ? 1.1 : 1 });
    post(x, z, [[0, top - 0.9], [2.7, top - 0.9], [3.4, top - 0.2], [3.4, top + 2], [2.9, top + 2.1]], { ramp: 'gold', part: part + 10, tone: 1.35 });
    post(x, z, [[2.9, 24.6], [3.4, 24.7], [3.4, 26.8], [2.8, 27.5], [0, 27.5]], { ramp: 'gold', part: part + 14, tone: 1.35 });
  }
  k.plate(pts(box(2.9, 14.8, 25.1, 19)), { ramp: 'gold', part: 20, tone: 0.8, h: 0.05, bevel: 0.03, pos: [0, 0, 0.3] });
  const cx = 14, cy = 16.9, R = 7.2;
  k.turn([[R * 0.8 * U, 0.02], [R * 0.86 * U, 0.12], [R * 0.98 * U, 0.12], [R * 1.1 * U, 0.02], [R * 1.12 * U, -0.2]], { ramp: 'gold', part: 22, tone: 1.7, pos: P(cx, cy, 0.52) });
  for (let i = 0; i < 28; i++) {  // karbowany rant zegarka
    const a = i / 28 * TAU, [x0, y0] = polar(cx, cy, R * 1.0, a), [x1, y1] = polar(cx, cy, R * 1.09, a), dx = 0.16 * Math.sin(a), dy = -0.16 * Math.cos(a);
    flat(k, [[x0 - dx, y0 - dy], [x1 - dx, y1 - dy], [x1 + dx, y1 + dy], [x0 + dx, y0 + dy]], 0.62, { ramp: 'gold', part: 22, tone: 0.25 });
  }
  flat(k, disc(cx, cy, R * 0.84), 0.54, { ramp: 'bone', part: 23, tone: 1.7 });
  const bar = (a, r0, r1, w, z, o) => {
    const s = Math.sin(a), c = -Math.cos(a), q = (r, t) => [cx + s * r - c * t, cy + c * r + s * t];
    flat(k, [q(r0, -w), q(r1, -w * (o.tip ?? 1)), q(r1, w * (o.tip ?? 1)), q(r0, w)], z, { part: 23, ...o });
  };
  for (let i = 0; i < 12; i++) {
    const a = i / 12 * TAU;
    if (i % 3) bar(a, R * 0.68, R * 0.8, 0.16, 0.57, { ramp: 'ink' });
    else for (const d of [-0.1, 0.1]) bar(a + d, R * 0.6, R * 0.8, 0.24, 0.57, { ramp: 'ink' });
  }
  bar(-0.04, -0.8, R * 0.46, 0.75, 0.59, { ramp: 'ink', tip: 0.6 });  // za pięć dwunasta, z lontem dochodzi do dwunastej
  bar(-0.56 + u * 0.56, -0.8, R * 0.64, 0.6, 0.6, { ramp: 'ink', tip: 0.6 });
  bar(red * TAU, -1.6, R * 0.76, 0.42, 0.62, { ramp: 'red', tone: 1.3, tip: 0.5 });
  k.ball(0.85 * U, { ramp: 'red', part: 23, tone: 1.2, pos: P(cx, cy, 0.62) });
  // lont i iskra
  const n = 40, curve = new THREE.CatmullRomCurve3(FUSE.map(([x, y]) => new THREE.Vector3(...P(x, y, 0.1))));
  const left = curve.getPoints(n).slice(0, Math.max(2, Math.round(n * (1 - u)) + 1)), end = left[left.length - 1];
  if (u < 0.97) k.tube(left.map((v) => [v.x, v.y, v.z]), 0.62 * U, { ramp: 'wood', part: 24, tone: 1.3 });
  if (spark) {
    const [sx, sy] = [end.x / U + 14, 14 - end.y / U], big = spark * (1 + 0.16 * (flick % 2));
    k.plate(pts(star(sx, sy, 4 * big, 1.5, 8, flick * 0.4)), { ramp: 'red', part: 25, tone: 1.2, h: 0.04, bevel: 0.02, pos: [0, 0, 0.7] });
    k.plate(pts(star(sx, sy, 2.1 * big, 1, 4, flick * 0.7)), { ramp: 'bone', part: 25, tone: 1.4, h: 0.04, bevel: 0, pos: [0, 0, 0.8] });
  }
}

export const ICONS = {
  /** Dwie szponiaste łapy w mankietach rozdzierają zakrwawiony identyfikator (rampa cloth → hide). */
  rat_race(k) {
    // karta pęka od dołu do połowy: jedna płyta z klinem wydarcia, brzegi klina we krwi
    const V = (d) => [[12.4 - d, 24.8], [13.2 - d, 21.6], [12 - d, 19], [13.4 - d * 0.7, 16.6], [13.9, 13.2 - d], [14.8 + d * 0.7, 16.8], [16.2 + d, 18.6], [15.2 + d, 21.8], [16.6 + d, 24.8]];
    k.plate(pts([[5.6, 4], [22.4, 4], [22.4, 24.8], ...V(0).reverse(), [5.6, 24.8]]), { ramp: 'paper', part: 1, tone: 1.2, h: 0.08, bevel: 0.03, pos: [0, 0, -0.1] });
    k.plate(pts([...V(1.1).slice(0, 5), ...V(0).slice(0, 4).reverse()]), { ramp: 'red', part: 1, tone: 0.9, h: 0.02, bevel: 0, pos: [0, 0, 0.0] });
    k.plate(pts([...V(1.1).slice(4), ...V(0).slice(5).reverse()]), { ramp: 'red', part: 1, tone: 1.1, h: 0.02, bevel: 0, pos: [0, 0, 0.0] });
    k.plate(pts([[11.8, 0.6], [16.2, 0.6], [16.2, 4.9], [11.8, 4.9]]), { ramp: 'steel', part: 3, h: 0.1, bevel: 0.04, pos: [0, 0, 0] });
    flat(k, oval(14, 8.2, 2.1, 2.3), 0.02, { ramp: 'ink', part: 1 });
    flat(k, [[9.6, 14], [10.2, 11.9], [12, 11.1], [16, 11.1], [17.8, 11.9], [18.4, 14], [14.5, 14], [13.9, 12.6], [13.4, 14]], 0.02, { ramp: 'ink', part: 1 });
    for (const [s, dy] of [[-1, 0.8], [1, -0.4]]) {  // łapy: rękaw, mankiet, dłoń, trzy palce z pazurami
      const X = (x) => 14 + s * x, base = s < 0 ? 10 : 20;
      k.plate(pts([[X(16), 14.6 + dy], [X(13), 13.8 + dy], [X(13), 24.6 + dy], [X(16), 23.8 + dy]]), { ramp: 'grey', part: base, tone: 1.3, h: 0.2, bevel: 0.05, pos: [0, 0, 0.1] });
      k.plate(pts([[X(13.2), 13.4 + dy], [X(11.2), 14 + dy], [X(11.2), 24.4 + dy], [X(13.2), 25 + dy]]), { ramp: 'bone', part: base + 1, tone: 1.2, h: 0.25, bevel: 0.05, pos: [0, 0, 0.12] });
      k.ball(4.5 * U, { ramp: 'cloth', part: base + 2, pos: P(X(9.6), 19.2 + dy, 0.15), scale: [0.8, 1.05, 0.5] });
      for (let i = 0; i < 3; i++) {
        const y = 16 + dy + i * 3.3;
        k.tube([P(X(10), y, 0.42), P(X(8.2), y - 0.3, 0.52), P(X(6.6), y, 0.42)], 1.5 * U, { ramp: 'cloth', part: base + 3 + i, tone: 1.15 });
        k.plate(pts([[X(6.8), y - 1.2], [X(4.8), y - 0.6], [X(2.6), y + 1.3], [X(4.9), y + 1.3], [X(6.8), y + 1.1]]), { ramp: 'bone', part: base + 6 + i, tone: 1.3, h: 0.08, bevel: 0.03, pos: [0, 0, 0.5] });
      }
    }
    for (const [x, y, r] of [[14.4, 24.4, 1.1], [14, 27.4, 0.75]]) k.ball(r * U, { ramp: 'red', part: 30, tone: 1.1, pos: P(x, y, 0.1) });
  },

  /** Trzy czaszki nanizane na jeden łańcuch, spięte czerwoną pieczęcią. */
  shared_blame(k) {
    const cx = 14, cy = 14.6, R = 8.6, n = 15;
    for (let i = 0; i < n; i++) {
      const a = (i + 0.5) / n * TAU - Math.PI / 2, [x, y] = polar(cx, cy, R, a), flatLink = i % 2;
      k.ring(1.45 * U, 0.55 * U, { ramp: 'steel', part: 1 + i % 2, tone: flatLink ? 0.75 : 1.1, pos: P(x, y, flatLink ? -0.1 : 0),
        rot: [0, 0, -a - Math.PI / 2], scale: [1.35, flatLink ? 0.5 : 0.95, 1] });
    }
    for (let i = 0; i < 3; i++) {  // napięte ogniwa od pieczęci do czaszek
      const a = -Math.PI / 2 + i / 3 * TAU, [x, y] = polar(cx, cy, 4.6, a);
      k.ring(1.1 * U, 0.5 * U, { ramp: 'steel', part: 4, pos: P(x, y, 0.05), rot: [0, 0, -a], scale: [1.4, 0.8, 1] });
    }
    // pieczęć: nierówny lak, tłoczony wykrzyknik winy
    const wax = Array.from({ length: 48 }, (_, i) => polar(cx, cy, 4.5 + 0.35 * Math.sin(i / 48 * TAU * 7) + 0.2 * Math.sin(i / 48 * TAU * 3 + 1), i / 48 * TAU));
    k.plate(pts(wax), { ramp: 'red', part: 8, tone: 0.9, h: 0.12, bevel: 0.08, pos: [0, 0, 0.15] });
    k.ring(3 * U, 0.32 * U, { ramp: 'red', part: 8, tone: 1.5, pos: P(cx, cy, 0.35) });
    flat(k, [[cx - 0.75, cy - 2.2], [cx + 0.75, cy - 2.2], [cx + 0.4, cy + 0.5], [cx - 0.4, cy + 0.5]], 0.4, { ramp: 'bone', part: 9, tone: 1.4 });
    flat(k, disc(cx, cy + 1.6, 0.65), 0.4, { ramp: 'bone', part: 9, tone: 1.4 });
    skull(k, cx, cy - R - 0.2, 4.1, 0.35, 12);
    skull(k, cx - 8.3, cy + 5.2, 4.1, 0.35, 13);
    skull(k, cx + 8.3, cy + 5.2, 4.1, 0.35, 14);
  },

  /** Odsłonięty mózg w pękniętej czaszce, z którego strzelają niebieskie wyładowania (rampy red → volt, cloth → brain). */
  brainstorm(k) {
    const cx = 14, by = 9.6;
    skull(k, cx, 19.4, 5.6, 0.1, 1, true);
    k.plate(pts([[7.6, 15.4], [9, 16.8], [10.4, 15.2], [12, 17], [13.4, 15.4], [15, 17], [16.6, 15.2], [18, 16.8], [20.4, 15.4],
      [20.7, 19.4], [19.4, 22.6], [8.6, 22.6], [7.3, 19.4]]), { ramp: 'bone', part: 1, tone: 1.1, h: 0.16, bevel: 0.08, pos: [0, 0, 0.12] });
    for (const e of [-1, 1]) flat(k, oval(cx + e * 2.7, 19.8, 1.75, 1.8), 0.42, { ramp: 'ink', part: 1 });
    flat(k, [[cx, 21.3], [cx + 0.9, 22.9], [cx - 0.9, 22.9]], 0.46, { ramp: 'ink', part: 1 });
    // mózg: jedna kopuła, bruzdy kładzione tuszem – środkowa i kręte na półkulach
    for (const e of [-1, 1]) k.ball(6.6 * U, { ramp: 'cloth', part: 3, tone: 1.1, pos: P(cx + e * 3.4, by + 0.8, 0), scale: [0.98, 1.0, 0.5] });
    const groove = (list, r = 0.42) => k.tube(list.map(([x, y]) => P(cx + x, by + y, 0.62 - 0.0042 * (x * x + y * y))), r * U, { ramp: 'ink', part: 3 });
    groove([[0, -5.4], [0.3, -2], [-0.3, 2], [0, 6]], 0.5);
    for (const e of [-1, 1]) {
      const g = (list) => groove(list.map(([x, y]) => [x * e, y]));
      g([[2.2, -5.4], [2.8, -3.2], [5, -3.2], [5.4, -1.2], [3.4, -0.4], [2.4, -1.4]]);
      g([[7.4, -4], [7.4, -1.6], [8.6, 0]]);
      g([[2, 2.2], [4, 1.6], [5.6, 2.8], [7.6, 1.8], [9, 2.8]]);
      g([[2.6, 5.4], [4, 4.2], [5.4, 5.2]]);
    }
    const bolt = (list, w) => { const L = [], M = [];  // wyładowania w boki i w górę
      list.forEach(([x, y], i) => { const t = w * (1 - i / (list.length - 1)) + 0.15; L.push([x - t * 0.5, y - t * 0.6]); M.unshift([x + t * 0.5, y + t * 0.6]); });
      k.plate(pts([...L, ...M]), { ramp: 'red', part: 28, tone: 1.4, h: 0.05, bevel: 0.01, pos: [0, 0, 0.5] }); };
    for (const s of [-1, 1]) {
      const m = (list) => list.map(([x, y]) => [14 + s * x, y]);
      bolt(m([[8.6, 10.6], [11.4, 9], [11, 12], [15.2, 10.4]]), 2.6);
      bolt(m([[6, 4.6], [8.8, 3.6], [8, 1.2], [11.4, -0.8]]), 2.6);
    }
    bolt([[13.4, 4.8], [15.6, 2.4], [13, 1.2], [14.6, -2.4]], 2.6);
  },

  /** Trzy żeliwne laski, złoty zegarek za pięć dwunasta i iskra na loncie. */
  time_bomb(k, THREE) { timeBomb(k, THREE); },
};
