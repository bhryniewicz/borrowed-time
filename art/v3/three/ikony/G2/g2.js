// G2 – symbole automatu bojowego (27.12.2026). Te same ikony co dotąd, przerysowane z siatki 28×28 kratek na bryły:
// współrzędne w kratkach starego rysunku (0…28, y w dół), żeby kształt i układ zostały bez zmian.
import { mirror, smooth } from '/kit.js';

const U = 1 / 13;
const P = (x, y, z = 0) => [(x - 14) * U, (14 - y) * U, z];
const pts = (list) => list.map(([x, y]) => P(x, y).slice(0, 2));
const TAU = Math.PI * 2;
const polar = (cx, cy, r, a) => [cx + r * Math.cos(a), cy + r * Math.sin(a)];
const disc = (cx, cy, r, n = 48) => Array.from({ length: n }, (_, i) => polar(cx, cy, r, i / n * TAU));
const box = (x0, y0, x1, y1, c = 0.5) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1],
  [x0, y1 - c], [x0, y0 + c]];
const star = (cx, cy, R, r, n, a0 = -Math.PI / 2) => Array.from({ length: n * 2 },
  (_, i) => polar(cx, cy, i % 2 ? r : R, a0 + i / (n * 2) * TAU));

/** Bryła obrotowa stojąca (oś pionowa): profil [[promień, y],…] w kratkach. */
function stand(k, THREE, cx, prof, o) {
  const g = new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r * U, (14 - y) * U)), 96);
  return k.add(g, { ...o, pos: [(cx - 14) * U, 0, o.z ?? 0] });
}
const dot = (k, x, y, r, z, o) => k.ball(r * U, { ...o, pos: P(x, y, z) });
const spark = (k, x, y, r, z, part) => {
  k.plate(pts(star(x, y, r, r * 0.34, 4)), { ramp: 'red', part, h: 0.05, bevel: 0.015, tone: 1.3, pos: [0, 0, z] });
  k.plate(pts(star(x, y, r * 0.5, r * 0.24, 4)), { ramp: 'bone', part, h: 0.05, bevel: 0, tone: 1.4, pos: [0, 0, z + 0.08] });
};

export const ICONS = {
  bolt(k) {
    const B = [[12, 3], [19.2, 3], [15.6, 9], [20.2, 9], [7, 24.6], [11.6, 13.6], [6.8, 13.6]];
    const edge = B.map(([x, y]) => [x + 0.75, y + 0.45]);
    k.plate(pts(edge), { ramp: 'grey', part: 1, h: 0.05, bevel: 0.01, tone: 0.9, pos: [0, 0, -0.2] });
    k.plate(pts(B), { ramp: 'bone', part: 1, tone: 1.1, h: 0.08, bevel: 0.075, lift: 0.07 });
    // załamanie blachy: wąska ciemniejsza połać przy prawej krawędzi i cienka rysa światła (28.12.2026: mniejsze)
    k.plate(pts([[17.9, 3.9], [18.2, 3.9], [14.8, 9.6], [18.4, 9.9], [10.4, 19.6], [14.6, 11.2], [13.7, 10.6]]),
      { ramp: 'bone', part: 1, tone: 0.55, h: 0.02, bevel: 0, pos: [0, 0, 0.15] });
  },

  mark(k) {
    const cx = 13, cy = 9;
    k.plate(pts(disc(cx, cy, 6.4)), { ramp: 'ink', part: 2, h: 0.04, bevel: 0, pos: [0, 0, -0.1] });
    k.ring(7.2 * U, 1.2 * U, { ramp: 'red', part: 1, tone: 1.15, pos: P(cx, cy) });
    const d = 3.3; // znak na żelazie: mały krzyżyk z odstępem od obręczy (28.12.2026: mniejszy)
    for (const s of [1, -1]) {
      k.tube([P(cx - d, cy - d * s), P(cx, cy), P(cx + d, cy + d * s)], 0.85 * U, { ramp: 'red', part: 1, tone: 1.1 });
    }
    k.ball(1.2 * U, { ramp: 'bone', part: 1, tone: 1.4, pos: P(cx, cy, 0.02) });
  },

  frenzy(k) {
    const cx = 13, cy = 13, out = [];
    for (let i = 0; i < 8; i++) {
      const a = i / 8 * TAU;
      for (const [r, t] of [[9.0, -0.24], [11.8, -0.15], [11.8, 0.15], [9.0, 0.24]]) out.push(polar(cx, cy, r, a + t));
    }
    k.plate(pts(out), { ramp: 'bone', part: 1, h: 0.16, bevel: 0.065, holes: [pts(disc(cx, cy, 7.4))] });
    k.ring(7.7 * U, 0.42 * U, { ramp: 'bone', part: 1, pos: P(cx, cy, 0.18) });
    k.turn([[0, 0.02], [7.4 * U, 0.0]], { ramp: 'ink', part: 2, pos: P(cx, cy, 0) });  // równe czarne koło (31.12.2026)
    // strzałki: obrys obu razem dokładnie w środku koła
    const chev = (y, w, t) => [[cx, y], [cx + w, y + w], [cx + w, y + w + t], [cx, y + t], [cx - w, y + w + t], [cx - w, y + w]];
    k.plate(pts(chev(cy - 5.2, 3.9, 2.3)), { ramp: 'red', part: 3, tone: 2.2, h: 0.1, bevel: 0.035, pos: [0, 0, 0.1] });
    k.plate(pts(chev(cy - 1.0, 3.9, 2.3)), { ramp: 'red', part: 4, tone: 0.9, h: 0.1, bevel: 0.035, pos: [0, 0, 0.1] });
  },

  rain(k, THREE) {
    for (const [x, y, r] of [[5.2, 10.6, 2.8], [8.2, 8.6, 3.5], [12, 7.4, 4.3], [16.6, 8, 3.5], [19.6, 9.8, 3.0], [21.4, 11, 2.1],
      [9, 11, 2.9], [14, 10.8, 3.2], [17.8, 11.2, 2.6]]) dot(k, x, y, r, 0, { ramp: 'bone', part: 1, scale: [1, 1, 0.55] });
    // zamiast kropel spadają monety (28.12.2026) – złoto jak w icons_painted/coin.js, uproszczona czaszka z rogami
    const coin = (x, y, r, part, turn, tilt) => {
      const at = { pos: P(x, y, 0.3), rot: [0, turn, tilt] }, R = r * U;
      k.turn([[0, 0.05], [0.72 * R, 0.03], [0.80 * R, 0.07], [0.93 * R, 0.07], [R, 0]], { ramp: 'gold', part, rough: 0.4, ...at });
      const head = mirror([[0, 0.34], [0.26, 0.34], [0.52, 0.70], [0.56, 0.08], [0.32, -0.26], [0.26, -0.62], [0, -0.62]]).map(([u, v]) => [u * R, v * R]);
      const eye = [[0.08, -0.16], [0.08, 0.12], [0.36, 0.12], [0.36, -0.16]].map(([u, v]) => [u * R, v * R]);
      k.plate(head, { ramp: 'ink', part, h: 0.08, bevel: 0, holes: [eye, eye.map(([u, v]) => [-u, v]).reverse()], ...at });
    };
    coin(6.2, 18.0, 3.4, 3, 0, 0.25); coin(13.3, 21.8, 3.4, 4, 0, 0); coin(20.4, 17.8, 3.4, 5, 0, -0.25);
  },

  overtime(k) {
    const cx = 13, cy = 10.4;
    k.plate(pts(box(5, 2, 21, 20.6, 1.6)), { ramp: 'grey', part: 1, h: 0.3, bevel: 0.07, pos: [0, 0, -0.35] });
    k.ring(7.35 * U, 0.55 * U, { ramp: 'steel', part: 2, tone: 0.8, pos: P(cx, cy, 0.03) });
    k.turn([[0, 0.12], [5 * U, 0.115], [6.2 * U, 0.09], [7.1 * U, 0.02]], { ramp: 'bone', part: 3, tone: 1.3, pos: P(cx, cy, 0) });
    for (let i = 0; i < 12; i++) {
      const a = i / 12 * TAU, big = i % 3 === 0, w = big ? 0.42 : 0.2;
      const [x0, y0] = polar(cx, cy, big ? 4.7 : 5.5, a), [x1, y1] = polar(cx, cy, 6.3, a);
      const nx = -Math.sin(a) * w, ny = Math.cos(a) * w;
      k.plate(pts([[x0 + nx, y0 + ny], [x1 + nx, y1 + ny], [x1 - nx, y1 - ny], [x0 - nx, y0 - ny]]),
        { ramp: big ? 'ink' : 'cloth', tone: 0.5, part: 3, h: 0.02, bevel: 0, pos: [0, 0, 0.13] });
    }
    k.plate(pts([[cx - 0.8, cy + 1], [cx - 0.75, cy - 3.4], [cx, cy - 4.6], [cx + 0.75, cy - 3.4], [cx + 0.8, cy + 1]]),
      { ramp: 'ink', part: 3, h: 0.04, bevel: 0, pos: [0, 0, 0.16] });
    k.plate(pts([[cx - 1.2, cy - 0.75], [cx + 4.2, cy - 0.7], [cx + 5.4, cy], [cx + 4.2, cy + 0.7], [cx - 1.2, cy + 0.75]]),
      { ramp: 'red', tone: 1.3, part: 3, h: 0.05, bevel: 0.015, pos: [0, 0, 0.2] });
    k.ball(0.95 * U, { ramp: 'red', tone: 1.1, part: 3, pos: P(cx, cy, 0.24) });
    k.plate(pts(box(5.9, 18, 20.1, 19.8, 0.3)), { ramp: 'ink', part: 5, h: 0.05, bevel: 0, pos: [0, 0, 0.05] });
    k.plate(pts([[7, 18.9], [19, 18.9], [19, 25], [7, 25]]), { ramp: 'paper', part: 6, h: 0.03, bevel: 0.012, pos: [0, 0, 0.12] });
    k.plate(pts([[7, 24.2], [19, 24.2], [19, 25], [7, 25]]), { ramp: 'paper', part: 6, tone: 0.45, h: 0.02, bevel: 0, pos: [0, 0, 0.17] });
    for (const y of [20.4, 22.3]) for (let i = 0; i < 4; i++) {
      const red = y < 21 && i === 3, x = 8 + i * 2.7;
      k.plate(pts([[x, y - 0.42], [x + 1.9, y - 0.42], [x + 1.9, y + 0.42], [x, y + 0.42]]),
        { ramp: red ? 'red' : 'cloth', tone: red ? 1.4 : 0.6, part: 6, h: 0.02, bevel: 0, pos: [0, 0, 0.17] });
    }
  },

  repair(k) {
    // klucz w układzie własnym (oś pionowa, szczęka w górze), obrócony w prawo; środek w (14, 14)
    const a = 0.72, rot = (x, y) => [14 + x * Math.cos(a) - y * Math.sin(a), 14 + x * Math.sin(a) + y * Math.cos(a)];
    const half = [[2.7, -8.4], [2.7, -13.4], [5.0, -12.2], [6.2, -9.4], [5.4, -6.2], [3.0, -3.9], [2.0, -2.2], [1.8, 6.6], [2.9, 8.2], [3.7, 10.4],
      [3.0, 12.8], [1.2, 14.0]];
    const all = [...half, ...half.slice().reverse().map(([x, y]) => [-x, y])].map(([x, y]) => rot(x, y));
    k.plate(pts(all), { ramp: 'bone', part: 1, h: 0.1, bevel: 0.1, lift: 0.1 });
    const [hx, hy] = rot(0, 10.7);
    k.plate(pts(disc(hx, hy, 1.7, 32)), { ramp: 'ink', part: 1, h: 0.02, bevel: 0, pos: [0, 0, 0.21] });
    const groove = [[-0.55, -1.6], [0.55, -1.6], [0.55, 6], [-0.55, 6]].map(([x, y]) => rot(x, y));
    k.plate(pts(groove), { ramp: 'wood', part: 1, h: 0.02, bevel: 0, pos: [0, 0, 0.215] });
    const nut = Array.from({ length: 6 }, (_, i) => rot(...polar(0, -9.9, 2.75, i / 6 * TAU)));
    k.plate(pts(nut), { ramp: 'red', part: 2, tone: 1.1, h: 0.2, bevel: 0.05, pos: [0, 0, 0.0] });
    const [nx, ny] = rot(0, -9.9);
    k.plate(pts(disc(nx, ny, 1.05, 24)), { ramp: 'ink', part: 2, h: 0.02, bevel: 0, pos: [0, 0, 0.26] });
    spark(k, 10.4, 3.2, 1.9, 0.2, 3);
    spark(k, 23.6, 16.4, 1.9, 0.2, 4);
    dot(k, 7.6, 7.3, 0.62, 0, { ramp: 'red', part: 5, tone: 1.2 });
    dot(k, 19.6, 19.4, 0.62, 0, { ramp: 'red', part: 6, tone: 1.2 });
  },

  cleanup(k, THREE) {
    for (const [x, y, r] of [[5, 6.8, 3.2], [9, 5.2, 3.7], [11.8, 8, 3.4], [6.6, 10, 4.4], [10.8, 10.8, 3.5], [13.6, 10.4, 2], [4.6, 13.8, 2.8],
      [8.2, 13.6, 3]]) dot(k, x, y, r, 0, { ramp: 'green', part: 1, scale: [1, 1, 0.5] });
    for (const [x, y, r] of [[14.6, 2.6, 0.6], [14.8, 6.4, 0.55], [1.8, 19.2, 0.6], [4.8, 19.4, 0.5], [7.2, 18.4, 0.55]]) {
      dot(k, x, y, r, 0, { ramp: 'green', part: 2, tone: 0.8 });
    }
    const cx = 19.8;
    stand(k, THREE, cx, [[0, 11.8], [1.4, 11.8], [1.7, 12.4], [1.7, 13.8], [2.6, 14.8], [4.1, 16], [4.5, 17], [4.5, 24.6], [4.1, 25.4], [0, 25.4]],
      { ramp: 'bone', part: 3, z: 0.2 });
    stand(k, THREE, cx, [[4.55, 17.6], [4.75, 17.7], [4.75, 18.6], [4.55, 18.7]], { ramp: 'red', part: 3, tone: 2, z: 0.2 });
    k.tube([P(18.6, 12.6, 0.5), P(15.8, 12.6, 0.5)], 0.85 * U, { ramp: 'steel', part: 5 });
    k.turn([[0, 0.05], [1.2 * U, 0.05], [1.35 * U, -0.1]], { ramp: 'steel', part: 5, tone: 0.8, pos: P(15.4, 12.6, 0.55) });
    k.tube([P(18.4, 11.6, 0.4), P(19.2, 10.2, 0.4), P(22, 10, 0.4), P(24.4, 11.4, 0.4)], 0.62 * U, { ramp: 'red', part: 6, tone: 1.2 });
    k.plate(pts(box(17.4, 19.6, 22.2, 24, 0.4)), { ramp: 'grey', part: 7, h: 0.05, bevel: 0.015, pos: [0, 0, 0.56] });
    k.ball(1.25 * U, { ramp: 'green', part: 7, tone: 1.1, pos: P(19.8, 21.8, 0.58) });
  },

  blast(k, THREE) {
    // ładunek wybuchowy (29.12.2026, zamiast okrągłej bomby): trzy żeliwne laski w mosiężnych okuciach, szeroka obejma,
    // manometr-zapalnik i lont z iskrą
    for (const [x, top, z, part] of [[6.6, 8.6, -0.08, 1], [19.4, 8.6, -0.08, 2], [13, 6, 0.08, 3]]) {
      stand(k, THREE, x, [[2.9, top], [2.9, 25]], { ramp: 'grey', part, z });
      stand(k, THREE, x, [[0, top - 0.9], [2.6, top - 0.9], [3.3, top - 0.2], [3.3, top + 1.9], [2.8, top + 2]], { ramp: 'gold', part: part + 10, tone: 1.35, z });
      stand(k, THREE, x, [[2.8, 23.2], [3.3, 23.3], [3.3, 25.2], [2.7, 25.9], [0, 25.9]], { ramp: 'gold', part: part + 14, tone: 1.35, z });
    }
    k.plate(pts(box(3, 14.6, 23, 18.6, 0.4)), { ramp: 'gold', part: 20, tone: 0.8, h: 0.05, bevel: 0.03, pos: [0, 0, 0.3] });
    for (const x of [4.9, 21.1]) dot(k, x, 16.6, 0.7, 0.4, { ramp: 'gold', part: 20, tone: 1.4 });
    const cx = 13, cy = 16.6;
    k.ring(4.9 * U, 0.95 * U, { ramp: 'gold', part: 22, pos: P(cx, cy, 0.58) });
    k.plate(pts(disc(cx, cy, 4.7)), { ramp: 'bone', part: 23, tone: 1.3, h: 0.02, bevel: 0, pos: [0, 0, 0.52] });
    for (const a of [-1, -0.5, 0]) {
      const [x, y] = polar(cx, cy, 3.1, Math.PI * a);
      k.plate(pts(box(x - 0.45, y - 0.45, x + 0.45, y + 0.45, 0)), { ramp: 'ink', part: 23, h: 0.01, bevel: 0, pos: [0, 0, 0.54] });
    }
    k.plate(pts([[cx - 1.7, cy + 0.7], [cx - 0.6, cy + 1.8], [cx + 2.9, cy - 2.7]]), { ramp: 'red', part: 23, h: 0.01, bevel: 0, pos: [0, 0, 0.54] });
    k.tube([P(13, 5.2, 0.1), P(13.3, 3.2, 0.1), P(15.4, 2.2, 0.1), P(18, 3, 0.1), P(20.4, 3.6, 0.1)], 0.6 * U, { ramp: 'wood', part: 24, tone: 1.3 });
    k.plate(pts(star(21.2, 3.6, 3.6, 1.4, 8)), { ramp: 'red', part: 25, tone: 1.2, h: 0.04, bevel: 0.02, pos: [0, 0, 0.5] });
    k.plate(pts(star(21.2, 3.6, 1.9, 0.9, 4)), { ramp: 'bone', part: 25, tone: 1.4, h: 0.04, bevel: 0, pos: [0, 0, 0.6] });
  },

  // koło zaworu (sym_scrap.png) maluje G4 – ta sama bryła co w liczniku
};

const brand = ICONS.mark;
ICONS.mark = (k, THREE) => { // trzonek i rękojeść żelaza
  brand(k);
  stand(k, THREE, 13, [[0, 16.6], [1.35, 16.6], [1.35, 20.4], [0, 20.4]], { ramp: 'steel', part: 3, z: -0.05 });
  stand(k, THREE, 13, [[0, 19.8], [2.2, 19.8], [2.55, 20.3], [2.35, 21], [2.35, 24], [2.55, 24.5], [2.2, 25.2], [0, 25.2]],
    { ramp: 'cloth', part: 4 });
  stand(k, THREE, 13, [[2.4, 21.6], [2.5, 21.7], [2.5, 22.2], [2.4, 22.3]], { ramp: 'red', part: 4, tone: 0.6 });
  stand(k, THREE, 13, [[2.4, 22.9], [2.5, 23], [2.5, 23.4], [2.4, 23.5]], { ramp: 'red', part: 4, tone: 0.6 });
};
