// Podmalówki G4: ikony przy licznikach i cenach (monety, dusza, koło zaworu, czaszka, zegarek).
// Kształty te same co dotąd – punkty zdjęte ze starych rysunków; przybywa objętości, światła i materiału.
import * as THREE from 'three';
import { mirror, smooth } from '/kit.js';
import { ICONS as COIN } from '/coin.js';
import { ICONS as G1 } from '/g1.js';  // duch i czaszka: te same bryły co na bębnach

const flip = (p) => p.map(([x, y]) => [-x, y]).reverse();
const oval = (cx, cy, rx, ry, n = 32) => Array.from({ length: n }, (_, i) => {
  const a = i / n * Math.PI * 2;
  return [cx + Math.cos(a) * rx, cy + Math.sin(a) * ry];
});
const polar = (r, a) => [Math.cos(a) * r, Math.sin(a) * r];

/** Nadmuchany kontur: wysokość = pierwiastek z rozwiązania Poissona, więc bryła jest obła bez szwów. */
function puff(k, pts, depth, o = {}) {
  const xs = pts.map((p) => p[0]), ys = pts.map((p) => p[1]);
  const x0 = Math.min(...xs) - 0.03, y0 = Math.min(...ys) - 0.03;
  const w = Math.max(...xs) + 0.03 - x0, h = Math.max(...ys) + 0.03 - y0, N = 200, s = Math.max(w, h) / N;
  const W = Math.ceil(w / s) + 1, H = Math.ceil(h / s) + 1;
  const c = new OffscreenCanvas(W, H), g = c.getContext('2d');
  g.beginPath();
  for (const l of [pts, ...(o.holes ?? [])]) l.forEach(([x, y], i) => g[i ? 'lineTo' : 'moveTo']((x - x0) / s, (y - y0) / s));
  g.fill('evenodd');
  const a = g.getImageData(0, 0, W, H).data, u = new Float32Array(W * H), on = (i) => a[i * 4 + 3] > 127;
  for (let t = 0; t < 1400; t++) {
    for (let y = 1; y < H - 1; y++) {
      for (let x = 1 + ((y + t) & 1); x < W - 1; x += 2) {
        const i = y * W + x;
        if (on(i)) u[i] += 1.85 * ((u[i - 1] + u[i + 1] + u[i - W] + u[i + W] + 1) / 4 - u[i]);
      }
    }
  }
  const top = u.reduce((m, v) => Math.max(m, v), 0), pos = [], idx = [];
  for (let i = 0; i < W * H; i++) pos.push(x0 + (i % W) * s, y0 + Math.floor(i / W) * s, depth * Math.sqrt(Math.max(0, u[i]) / top));
  for (let y = 0; y < H - 1; y++) {
    for (let x = 0; x < W - 1; x++) {
      const i = y * W + x;
      if (on(i) || on(i + 1) || on(i + W) || on(i + W + 1)) idx.push(i, i + 1, i + W, i + 1, i + W + 1, i + W);
    }
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  geo.setIndex(idx);
  geo.computeVertexNormals();
  return k.add(geo, o);
}

// --- moneta: znak o większych oczach, na monety 24–40 px ---------------------------------------------------------------
const HEAD = mirror([[0, 0.24], [0.24, 0.25], [0.34, 0.31], [0.40, 0.46], [0.42, 0.68], [0.55, 0.58], [0.61, 0.36], [0.56, 0.12],
  [0.46, 0.0], [0.45, -0.20], [0.36, -0.31], [0.30, -0.35], [0.29, -0.62],
  [0.17, -0.62], [0.17, -0.45], [0.07, -0.45], [0.07, -0.62], [0, -0.62]]);
const EYE = [[0.09, -0.10], [0.10, 0.10], [0.34, 0.14], [0.34, -0.06], [0.24, -0.15]];
function coin(k, r, x, y, z, face) {
  const s = (p) => p.map(([a, b]) => [a * r, b * r]);
  const dome = Array.from({ length: 9 }, (_, i) => [0.74 * i / 8, 0.02 + 0.24 * (1 - (i / 8) ** 2)]);
  const part = face ? 1 : 2;
  k.turn(s([...dome, [0.79, 0.02], [0.84, 0.14], [0.93, 0.14], [0.985, 0.06], [1, -0.05]]), { ramp: 'gold', part, rough: 0.4, pos: [x, y, z] });
  k.ring(0.775 * r, 0.022 * r, { ramp: 'gold', part, tone: 0.3, pos: [x, y, z + 0.03] });
  if (face) k.plate(s(HEAD), { ramp: 'dark', h: 0.16, bevel: 0.015, pos: [x, y, z + 0.1], holes: [s(EYE), s(flip(EYE))] });
}

// --- dusza ------------------------------------------------------------------------------------------------------------
const cell = ([c, r]) => [(c - 8) * 0.1, (10 - r) * 0.1];  // siatka 16×20 starego rysunku
const GHOST = smooth([[7, .7], [9.4, .8], [11.2, 2], [12, 4], [12, 6.9], [13, 8.1], [14.3, 7.7], [15.3, 8.9], [15.1, 10.9],
  [13.8, 11.7], [12.3, 11.6], [12.1, 13], [13, 14.6], [13.2, 16.8], [12.7, 19], [11.7, 19.4], [10.9, 17.9], [8.8, 17.2], [6.5, 16.2],
  [5.1, 14.3], [4.4, 12.2], [3.5, 11.5], [2.2, 12], [0.9, 11.4], [0.8, 9.7], [2.2, 8.9], [3.5, 8.2], [4, 6.7], [4, 4.2], [4.9, 1.9]].map(cell), 260);
const face3 = (k, c, r, rx, ry) => k.plate(oval(...cell([c, r]), rx, ry), { ramp: 'ink', part: 3, h: 0.02, bevel: 0, pos: [0, 0, 0.62] });
function ghost(k, small) {
  puff(k, GHOST, 0.4, { ramp: 'green', part: 3 });
  const eyes = small ? [[5.75, 4.4, 0.10, 0.17], [9.45, 4.4, 0.10, 0.17], [7.6, 8.0, 0.10, 0.10]]
    : [[6.0, 4.3, 0.10, 0.13], [9.2, 4.3, 0.10, 0.13], [7.2, 7.3, 0.095, 0.12]];
  for (const e of eyes) face3(k, ...e);
  const glint = (pts, w) => k.tube(pts.map((q) => [...cell(q), 0.75]), w, { ramp: 'paper', part: 3 });
  if (small) { glint([[4.9, 3.4], [5.3, 2.4], [6.6, 1.7]], 0.055); glint([[2.0, 9.9], [3.0, 9.3]], 0.05); }
  if (small) return;
  glint([[4.75, 4.2], [4.95, 3], [5.7, 2.05], [6.7, 1.7]], 0.032);
  glint([[1.9, 9.75], [2.9, 9.35]], 0.03);
  const fold = (pts, r) => k.tube(pts.map((p) => [...cell(p), 0.36 - (p[2] ?? 0)]), r, { ramp: 'green', part: 3, tone: 0.28 });
  fold([[6.2, 11.4], [6.8, 13.2], [8, 14.8, 0.08]], 0.02);
  fold([[9.6, 11], [9.9, 13], [11, 15, 0.1]], 0.02);
}

// --- koło zaworu od frontu: osiem garbów, cztery szprychy, stalowa nakrętka ---------------------------------------------
function valve(k, small) {
  const red = { ramp: 'red', part: 1 }, half = small ? 0.12 : 0.115, R = small ? 0.60 : 0.63, holes = [];
  const rim = Array.from({ length: 240 }, (_, i) => polar(0.955 + 0.045 * Math.cos(i / 240 * 16 * Math.PI), i / 240 * 2 * Math.PI));
  for (let q = 0; q < 4; q++) {  // prześwit między szprychami
    const a = Math.asin(half / R), arc = Array.from({ length: 17 }, (_, i) => polar(R, a + (Math.PI / 2 - 2 * a) * i / 16));
    holes.push([[half, half], ...arc].map(([x, y]) => [[x, y], [-y, x], [-x, -y], [y, -x]][q]));
  }
  puff(k, rim, 0.24, { ...red, holes });
  k.turn([[0, 0.24], [0.2, 0.24], [0.28, 0.18], [0.33, 0.05], [0.33, -0.1]], red);
  if (small) {
    k.ball(0.17, { ramp: 'bone', part: 1, pos: [0, 0, 0.3], scale: [1, 1, 0.5] });
    return;
  }
  const hex = Array.from({ length: 6 }, (_, i) => polar(0.19, i * Math.PI / 3));
  k.plate(hex, { ramp: 'steel', part: 2, h: 0.12, bevel: 0.035, pos: [0, 0, 0.24] });
  k.ball(0.095, { ramp: 'steel', part: 3, pos: [0, 0, 0.4], tone: 1.2, scale: [1, 1, 0.6] });
}

// --- czaszka -----------------------------------------------------------------------------------------------------------
const CRANIUM = smooth(mirror([[0, 1.0], [0.36, 0.94], [0.62, 0.74], [0.72, 0.42], [0.70, 0.08], [0.60, -0.14], [0.62, -0.30],
  [0.44, -0.42], [0.34, -0.52], [0, -0.54]]), 220);
const JAW = smooth(mirror([[0, -0.50], [0.36, -0.46], [0.56, -0.36], [0.53, -0.66], [0.40, -0.90], [0.20, -1.0], [0, -1.0]]), 160);
function skull(k, small) {
  const ink = (pts, part = 1, z = 0.9) => k.plate(pts, { ramp: 'ink', part, h: 0.02, bevel: 0, pos: [0, 0, z] });
  const e = [[0.12, 0.02], [0.17, 0.20], [0.33, 0.24], [0.49, 0.16], [0.48, -0.04], [0.33, -0.14], [0.19, -0.10]];
  const eye = smooth(small ? e.map(([x, y]) => [(x - 0.33) * 1.15 + 0.35, (y - 0.05) * 1.15 + 0.05]) : e, 60);
  puff(k, JAW, 0.22, { ramp: 'bone', part: small ? 1 : 2, tone: 0.8 });
  puff(k, CRANIUM, 0.36, { ramp: 'bone', part: 1 });
  ink(eye);
  ink(flip(eye));
  ink(small ? [[-0.09, -0.38], [0.09, -0.38], [0.09, -0.16], [-0.09, -0.16]]
    : [[0, -0.10], [0.10, -0.32], [0.03, -0.29], [0, -0.33], [-0.03, -0.29], [-0.10, -0.32]]);
  const n = small ? 2 : 5, gap = small ? 0.30 : 0.145;  // szpary między zębami
  for (let i = 0; i < n; i++) {
    const x = (i - (n - 1) / 2) * gap, w = small ? 0.055 : 0.024;
    ink([[x - w, -0.78], [x + w, -0.78], [x + w, -0.58], [x - w, -0.58]], small ? 1 : 2);
  }
  if (small) return;
  k.tube([[0.30, 0.76, 0.3], [0.36, 0.62, 0.34], [0.30, 0.52, 0.36], [0.38, 0.40, 0.36]], 0.024, { ramp: 'bone', part: 1, tone: 0.1 });
}

// --- zegarek kieszonkowy ------------------------------------------------------------------------------------------------
function watch(k, small) {
  const y = -0.2, R = 0.8, c = [0, y, 0], ink = { ramp: 'ink', part: 2 };
  k.ring(small ? 0.13 : 0.12, 0.045, { ramp: 'bone', pos: [0, y + R + 0.26, 0] });
  k.plate([[-0.15, 0], [0.15, 0], [0.12, 0.17], [-0.12, 0.17]], { ramp: 'bone', h: 0.12, bevel: 0.04, pos: [0, y + R - 0.03, 0] });
  k.turn([[R * 0.76, 0.03], [R * 0.80, 0.14], [R * 0.90, 0.2], [R, 0.06], [R, -0.1]], { ramp: 'steel', part: 1, pos: c });
  k.turn([[0, 0.05], [R * 0.6, 0.045], [R * 0.80, 0.03]], { ramp: 'paper', part: 2, pos: c });
  const hand = (deg, len, w) => {
    const a = Math.PI / 2 - deg * Math.PI / 180, [x, z] = polar(1, a);
    k.plate([[-z * w - x * w, x * w - z * w], [z * w - x * w, -x * w - z * w], [x * len + z * w * .5, z * len - x * w * .5],
      [x * len - z * w * .5, z * len + x * w * .5]], { ...ink, h: 0.02, bevel: 0, pos: [0, y, 0.12] });
  };
  hand(0, small ? 0.48 : 0.46, small ? 0.075 : 0.045);
  hand(120, small ? 0.40 : 0.33, small ? 0.085 : 0.055);
  if (small) return;
  k.ball(0.07, { ...ink, pos: [0, y, 0.12] });
  for (let i = 0; i < 12; i++) {
    const big = i % 3 === 0, a = i * Math.PI / 6, [x, z] = polar(1, a), w = big ? 0.026 : 0.014, r0 = big ? 0.45 : 0.50;
    k.plate([[x * r0 - z * w, z * r0 + x * w], [x * r0 + z * w, z * r0 - x * w], [x * 0.57 + z * w, z * 0.57 - x * w],
      [x * 0.57 - z * w, z * 0.57 + x * w]], { ...ink, h: 0.02, bevel: 0, pos: [0, y, 0.12] });
  }
}

export const ICONS = {
  coin: COIN.coin,
  coin_s: (k) => coin(k, 1, 0, 0, 0, true),
  coins(k) {
    coin(k, 0.79, 0.21, 0.17, -0.5, false);
    coin(k, 0.79, -0.21, -0.17, 0, true);
  },
  soul: G1.soul, soul_s: (k) => ghost(k, true),
  valve: (k) => valve(k, false), valve_s: (k) => valve(k, true),
  skull: G1.skull, skull_s: (k) => skull(k, true),
  watch: (k) => watch(k, false), watch_s: (k) => watch(k, true),
};
