// Ruch złapanego demona – czyste funkcje czasu (s). Wspólne dla taśm automatu (tasmy.py) i pokazu wielkiego bębna
// (../../../drum_prize/prizes.js). Jednostki = bryła symbolu (g1.js, capsule): wysokość kapsuły ok. 2,3.
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a)), TAU = Math.PI * 2;
const outC = (u) => 1 - (1 - u) ** 3, wob = (t, f, d) => (t < 0 ? 0 : Math.sin(t * f * TAU) * Math.exp(-t * d));
const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
const REST = [[0.42, 0.06, 0.05], [0.37, 0.24, 0.032], [-0.41, -0.47, 0.042], [0.40, -0.50, 0.032]];
const FULL = 0.60, LOWER = 0.36;

/** Spoczynek, u = 0…1 (pętla; u = 0 to symbol): bąbelki wędrują w górę, ciecz faluje, demon się kołysze i mruga. */
export function idle(u) {
  const on = Math.sin(u * Math.PI) ** 0.7;
  const bubbles = REST.map(([x, y, r], i) => {  // droga w górę, zniknięcie pod obręczą, powrót od dna
    const len = 0.98, d = (y + 0.56 + u * len * (i % 2 ? 1 : 2)) % len, e = Math.min(1, (len - d) / 0.08, u > 0 ? (d + 0.02) / 0.08 : 1);
    return [x + 0.03 * Math.sin(u * TAU * 2 + i) - 0.03 * Math.sin(i), -0.56 + d, r * e];
  });
  const blink = (a) => 1 - Math.sin(seg(u, a, a + 0.11) * Math.PI) ** 0.5;
  const eye = Math.min(blink(0.42), blink(0.56));
  return { ripple: [0.34 * on, u * TAU], bubbles,
    demon: { x: 0.022 * Math.sin(u * TAU), y: 0.035 * Math.sin(u * TAU * 2), rot: 0.05 * Math.sin(u * TAU), sy: 1 + 0.025 * Math.sin(u * TAU * 2 + 1) - 0.025 * Math.sin(1), eye: [1, eye] } };
}

/** Złapanie: kapsuła się otwiera, demon spada z góry w ciecz (plusk), pokrywa się zatrzaskuje, kapsuła skacze i świeci.
 * T = { open, fall, hit, shut, calm } (s); big – mocniej. Zwraca pozę kapsuły + `puffs` [[x, y, r]] i `drops` [[x, y, r, wydłużenie, kąt]]. */
export function trap(t, T, big = false) {
  const p = {}, a = t - T.hit, c = t - T.shut, m = big ? 1 : 0;
  const calm = 1 - seg(t, T.calm - 0.35, T.calm);  // 1 → 0: na końcu dokładnie symbol
  // pokrywa: odskakuje, wisi na zawiasie, spada i odbija się raz
  const opened = seg(t, T.open, T.open + 0.11), closing = seg(t, T.shut - 0.11, T.shut);
  p.lid = 1.78 * (1 + 1.9 * (opened - 1) ** 3 + 0.9 * (opened - 1) ** 2) * (1 - closing ** 2) + (c > 0 ? 0.16 * Math.abs(wob(c, 5, 16)) : 0);
  if (t < T.open) p.lid = 0;
  // skok kapsuły po zatrzaśnięciu (big: wyżej i drugi raz) i przysiady
  const J = big ? [[0.03, 0.40, 0.46], [0.46, 0.27, 0.20]] : [[0.03, 0.33, 0.27]];
  p.lift = 0; p.sq = -0.05 * wob(t - T.open, 5, 14) + (0.09 + 0.04 * m) * wob(a, 4.2, 9) + 0.10 * wob(c, 9, 40);
  let land = 0;
  for (const [t0, len, high] of J) {
    const v = seg(c, t0, t0 + len);
    p.lift += high * 4 * v * (1 - v);
    if (v > 0 && v < 1) p.sq -= 0.05 * Math.sin(v * TAU);
    land = t0 + len;
    p.sq += (0.10 + 0.03 * m) * wob(c - land, 4.5, 12);
  }
  p.rot = c > 0 ? (0.07 + 0.04 * m) * Math.sin(c * 15) * Math.exp(-c * 3.2) * (p.lift > 0.01 ? 1 : 0.35) * calm : 0;
  // ciecz: opada przy otwarciu, plusk, fala; pełna po zamknięciu
  const fill = t < T.open ? 0 : outC(opened);
  p.level = c >= 0 ? FULL : FULL + (LOWER - FULL) * fill + (a >= 0 ? 0.10 * Math.min(1, a * 9) : 0);
  p.slosh = c < 0 ? 0.20 * wob(a, 2.6, 4) + 0.05 * wob(t - T.open, 3, 4) : 0;
  p.wave = a >= 0 && c < 0 ? 0.055 * Math.exp(-a * 4) : 0.012 * fill;
  p.ripple = [(a >= 0 ? 0.75 * Math.exp(-a * 1.3) : 0.2 * fill) * calm, t * 13];
  // blask: błysk w plusku i pulsy po zatrzaśnięciu
  const glow = c < 0 ? 0 : Math.max(Math.exp(-c * 2.2), 0.55 * Math.sin(seg(c, 0.25, 0.7 + 0.25 * m) * Math.PI));
  p.hot = (a >= 0 && a < 0.07) || t < T.open + 0.03 || glow > (big ? 0.32 : 0.42) ? 1 : 0;
  // demon: pusta kapsuła → spada w kłębie dymu → zanurza się, szarpie, uspokaja
  const REST_Y = 0, top = T.top ?? 2.5;
  if (t < T.fall) p.demon = null;
  else if (a < 0) {
    const u = seg(t, T.fall, T.hit), y = top + (0.42 - top) * u ** 1.7;
    p.demon = { x: 0.10 * (1 - u) * Math.sin(u * 9 + 1), y, rot: 0.22 * Math.sin(u * 7) * (1 - u * 0.6), sx: 0.95 - 0.10 * u, sy: 1.05 + 0.26 * u, eye: [1.15, 1.45] };
  } else {
    const jerk = Math.max(0, c), bang = c < 0 ? 0 : Math.exp(-jerk * 2.4) * calm;
    p.demon = { x: 0.13 * Math.sin(jerk * 25) * bang + 0.02 * Math.sin(a * 5) * calm,
      y: REST_Y + 0.42 * Math.exp(-a * 24) - 0.17 * Math.sin(Math.min(a * 7, Math.PI)) * calm + 0.04 * Math.sin(jerk * 31) * bang,
      rot: 0.20 * Math.sin(jerk * 25 + 0.7) * bang, sx: 1 + 0.16 * wob(a + 0.02, 4, 9), sy: 1 - 0.18 * wob(a + 0.02, 4, 9),
      eye: a < 0.13 ? [1.1, 0.35] : [1 + 0.15 * bang, 1 + 0.45 * bang] };
  }
  // bąbelki: gęsto po plusku, na końcu te cztery z symbolu
  const busy = (t < T.open ? 0.4 : a < 0 ? 0.35 : Math.exp(-a * 0.7)) * calm;
  p.bubbles = REST.map(([x, y, r], i) => [x + 0.03 * Math.sin(t * 9 + i) * calm, c < 0 ? Math.min(y, p.level - 0.12) : y, r * (a >= 0 || t < T.open ? 1 : 0.7)]);
  for (let i = 0; i < 12; i++) {
    const v = (t * (0.9 + h(i, 1) * 0.9) + h(i, 2)) % 1, y = -0.56 + v * (p.level + 0.46);
    p.bubbles.push([(h(i, 3) - 0.5) * 0.98 + 0.03 * Math.sin(t * 14 + i), y, i / 12 < busy ? (0.022 + 0.035 * h(i, 4)) * Math.min(1, v * 6, (1 - v) * 8) : 0]);
  }
  // dym za spadającym demonem: kłęby zostają na jego drodze i rzedną
  p.puffs = [];
  for (let i = 0; i < 11; i++) {
    const u0 = i / 11, born = T.fall + u0 * (T.hit - T.fall), age = t - born;
    if (age < 0) continue;
    const life = 0.16 + 0.12 * h(i, 5), e = 1 - age / life, y = top + (0.42 - top) * u0 ** 1.7 + 0.12 + age * 0.5;
    if (e > 0 && y > 0.75) p.puffs.push([(h(i, 6) - 0.5) * 0.34 + (h(i, 7) - 0.5) * age, y, (0.13 + 0.12 * h(i, 8)) * e ** 0.6]);
  }
  if (p.demon && a < 0) for (let i = 0; i < 7; i++) {  // kłąb wokół spadającego
    const q = i / 7 * TAU + t * 6;
    p.puffs.push([p.demon.x + 0.27 * Math.cos(q), p.demon.y + 0.12 + 0.30 * Math.sin(q), 0.20 + 0.06 * h(i, 15)]);
  }
  // krople: korona plusku nad brzegiem
  p.drops = [];
  const n = big ? 34 : 20;
  for (let i = 0; i < n; i++) {
    const s = (i + 0.5) / n * 2 - 1, age = a - h(i, 9) * 0.03;
    if (age < 0) continue;
    const vx = s * (1.5 + 1.3 * h(i, 10)) * (1 + 0.25 * m), vy = (3.0 + 2.6 * h(i, 11)) * (1 - 0.35 * Math.abs(s)) * (1 + 0.22 * m), G = 13;
    const life = 0.38 + 0.26 * h(i, 12), e = 1 - age / life;
    if (e <= 0) continue;
    const v = vy - G * age, sp = Math.hypot(vx, v);
    p.drops.push([s * 0.5 + vx * age, 0.62 + vy * age - G * age * age / 2, (0.040 + 0.055 * h(i, 13)) * Math.min(1, e * 2.2), 1 + sp * 0.14, Math.atan2(v, vx) - Math.PI / 2]);
  }
  if (t >= T.calm) return { puffs: [], drops: [] };  // symbol
  return p;
}
