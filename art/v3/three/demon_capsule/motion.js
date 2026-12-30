// Ruch dużego pokazu złapanego demona – czyste funkcje czasu (s od lądowania kapsuły na środku). Jednostka = 210 px gry.
// Zdarzenia: snap – pokrywa odskakuje, hit – demon wpada w ciecz, lid – pokrywa się zatrzaskuje, out – wyjście.
export const FPS = 30, T = { snap: 8 / 30, hit: 27 / 30, lid: 38 / 30, out: 84 / 30, end: 90 / 30 };
export const REST_Y = -0.36, FULL = 0.60, LOW = 0.36;
const FALL = 0.40, TOP = 3.35;  // demon wchodzi w kadr z góry
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u), outC = (u) => 1 - (1 - u) ** 3, lerp = (a, b, k) => a + (b - a) * k;
/** Sprężyna tłumiona 0 → 1 z przestrzałem. */
const spring = (t, f, d) => (t <= 0 ? 0 : 1 - Math.exp(-t * d) * (Math.cos(t * f * 6.2832) + d / (f * 6.2832) * Math.sin(t * f * 6.2832)));
const ring = (t, f, d) => (t <= 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
export const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };

const fallY = (t) => TOP + (0.34 - TOP) * (0.12 * seg(t, FALL, T.hit) + 0.88 * seg(t, FALL, T.hit) ** 2.1);
const fallX = (t) => 0.10 * Math.sin(seg(t, FALL, T.hit) * 6 + 0.6) * (1 - seg(t, FALL, T.hit));

export function pose(t) {
  const p = {}, a = t - T.hit, c = t - T.lid, o = t - T.snap;
  // pokrywa: szarpnięcie zatrzasku, odskok na sprężynie, przyspieszone zamknięcie
  const close = seg(t, T.lid - 0.19, T.lid);
  p.lid = c >= 0 ? 0.10 * Math.abs(ring(c, 6, 15)) : 1.92 * spring(o, 2.1, 7.5) * (1 - close ** 2.6) + (o < 0 ? 0.05 * seg(t, T.snap - 0.08, T.snap) : 0);
  // kapsuła: przysiad po wejściu, przyjęcie demona, skok po zatrzaśnięciu i mniejszy podskok
  const J = [[0.02, 0.44, 0.42], [0.46, 0.27, 0.13]];
  p.lift = 0;
  p.sq = 0.07 * ring(t, 3.2, 8) - 0.045 * ring(o, 4.5, 12) + 0.115 * ring(a, 3.2, 7.5) + 0.07 * ring(c, 8, 34);
  let land = 0;
  for (const [t0, len, high] of J) {
    const v = seg(c, t0, t0 + len);
    p.lift += high * 4 * v * (1 - v);
    p.sq -= 0.035 * Math.sin(v * 6.2832);
    land = t0 + len;
    p.sq += (high > 0.2 ? 0.085 : 0.04) * ring(c - land, 3.6, 9);
  }
  p.sink = -0.045 * Math.exp(-((a - 0.09) ** 2) / 0.006) * (a > 0 ? 1 : 0);
  p.rot = c > 0 ? 0.13 * Math.sin(c * 11.5) * Math.exp(-c * 2.9) * (0.35 + 0.65 * seg(p.lift, 0, 0.1)) : 0.012 * ring(o, 5, 9);
  // ciecz
  p.level = c >= -0.02 ? FULL + 0.02 : lerp(FULL, LOW, outC(seg(o, 0, 0.13))) + (a > 0 ? 0.10 * outC(seg(a, 0, 0.12)) : 0);
  p.slosh = 0.10 * ring(o, 2.4, 5) + 0.17 * ring(a - 0.05, 2.3, 4.5);
  p.wave = [a > 0 ? 0.12 * Math.exp(-a * 4.2) : 0.012 * seg(o, 0, 0.1), a > 0 ? a : t];  // fala od środka
  p.dip = a > 0 ? 0.30 * Math.exp(-(((a - 0.05) / 0.055) ** 2)) - 0.16 * Math.exp(-(((a - 0.20) / 0.07) ** 2)) : 0;  // lej i odbity słup
  p.foam = a > 0 ? Math.exp(-a * 2.1) * seg(a, 0, 0.04) : 0;
  p.churn = a > 0 ? Math.exp(-a * 1.1) : 0.12;
  // blask: plusk, błysk zatrzaśnięcia i łagodny oddech do końca
  p.flash = c >= 0 ? Math.exp(-c * 9) : 0;
  p.splashLight = a > 0 ? Math.exp(-a * 7) : 0;
  p.glow = (c > 0 ? 0.42 * outC(seg(c, 0, 0.12)) + 0.62 * Math.exp(-c * 3.2) + 0.10 * Math.sin(c * 5.2) * seg(c, 0.4, 0.8) : 0) + 0.55 * p.splashLight + (c < 0 ? 0.14 : 0);
  // demon
  if (t < FALL) p.demon = null;
  else if (a < 0) {
    const u = seg(t, FALL, T.hit);
    p.demon = { x: fallX(t), y: fallY(t), rot: 0.26 * Math.sin(u * 5.5 + 0.4) * (1 - 0.6 * u), sx: 0.98 - 0.12 * u, sy: 0.98 + 0.08 * u, up: 0.75 + 0.25 * u, arms: 1, eye: [1.2, 1.35] };
  } else {
    const bang = c < 0 ? 0 : Math.exp(-c * 2.3), calm = seg(a, 0.1, 0.9);
    const press = smooth(seg(c, 0.10, 0.32)) * (1 - 0.65 * smooth(seg(c, 1.0, 1.35)));  // łapy na szkle, potem opadają
    p.demon = { x: 0.13 * Math.sin(c * 19) * bang + 0.022 * Math.sin(t * 2.6) * calm,
      y: 0.10 + 0.24 * Math.exp(-a * 17) - 0.22 * Math.sin(Math.min(a * 5.2, 3.1416)) * Math.exp(-a * 1.2) + 0.05 * Math.sin(c * 23) * bang + 0.018 * Math.sin(t * 3.3) * calm,
      rot: 0.17 * Math.sin(c * 17 + 0.6) * bang + 0.16 * ring(a, 1.5, 4) + 0.035 * Math.sin(t * 2.1) * calm, sx: 0.86 + 0.13 * ring(a, 2.6, 7), sy: 0.86 - 0.17 * ring(a, 2.6, 7),
      up: Math.exp(-a * 5) , arms: Math.max(Math.exp(-a * 7), 0), press, eye: a < 0.10 ? [1.15, 0.30] : [1 + 0.25 * bang, 1 + 0.55 * bang], blink: 1 - 0.95 * Math.exp(-(((c - 1.18) / 0.045) ** 2)) };
  }
  p.t = t; p.a = a; p.c = c;
  // wyjście: przygięcie i zapadnięcie w punkt
  const e = seg(t, T.out, T.end);
  p.scale = e > 0 ? Math.max(0.001, 1 + 0.10 * Math.sin(e * 3.1416 * 0.9) - 1.0 * e ** 2.4) : 1;
  p.exit = e;
  p.flash = Math.max(p.flash, 0.8 * Math.sin(e * 3.1416));
  p.bubbles = bubbles(t, p);
  p.drops = drops(a);
  p.puffs = puffs(t, p);
  p.motes = motes(t, c, a);
  return p;
}

/** [x, y, r, przed demonem 0/1] w układzie kapsuły. */
function bubbles(t, p) {
  const out = [], a = p.a;
  for (let i = 0; i < 14; i++) {  // stałe, spokojne
    const v = (t * (0.24 + h(i, 1) * 0.36) + h(i, 2)) % 1, y = -0.62 + v * (p.level + 0.60);
    out.push([(h(i, 3) - 0.5) * 0.98 + 0.03 * Math.sin(t * 5 + i * 2), y, (0.009 + 0.021 * h(i, 4) ** 2) * Math.min(1, v * 8, (1 - v) * 12), i % 3 ? 1 : 0]);
  }
  for (let i = 0; i < 30; i++) {  // z plusku: porwane w dół, potem w górę
    const age = a - 0.01 - 0.30 * h(i, 21) ** 1.6, life = 0.45 + 0.95 * h(i, 22);
    if (age < 0 || age > life) { out.push([0, 0, 0, 0]); continue; }
    const y0 = 0.30 - 0.62 * h(i, 23), y = y0 - 0.32 * Math.exp(-age * 7) * (1 - Math.exp(-age * 12)) + age * (0.32 + 0.45 * h(i, 24));
    out.push([(h(i, 25) - 0.5) * (0.35 + 0.65 * Math.min(1, age * 5)) + 0.035 * Math.sin(age * 13 + i), y, (0.012 + 0.036 * h(i, 26) ** 1.7) * Math.min(1, age * 18, (life - age) * 9), i % 2]);
  }
  return out;
}

/** Krople korony [x, y, r, vx, vy] względem środka tafli przy uderzeniu. */
function drops(a) {
  const out = [], G = 9.5;
  if (a < 0) return out;
  for (let i = 0; i < 44; i++) {
    const s = (i + 0.5) / 44 * 2 - 1, age = a - 0.012 * h(i, 9) - (i % 4 === 3 ? 0.07 : 0);
    const vx = s * (1.25 + 1.5 * h(i, 10)), vy = (2.0 + 2.5 * h(i, 11) ** 1.2) * (1 - 0.30 * Math.abs(s)), life = 0.40 + 0.34 * h(i, 12);
    if (age < 0 || age > life) continue;
    out.push([s * 0.46 + vx * age, 0.05 + vy * age - G * age * age / 2, (0.016 + 0.036 * h(i, 13) ** 1.8) * Math.min(1, (life - age) * 5, Math.max(0, age - 0.045) * 9), vx, vy - G * age, i]);
  }
  return out;
}

/** Dym [x, y, r, gęstość, ziarno]: ślad na drodze demona, kłąb wokół niego i para nad taflą. */
function puffs(t, p) {
  const out = [], N = 20;
  for (let i = 0; i < N; i++) {
    const born = FALL + (i + 0.5) / N * (T.hit - FALL), age = t - born, life = 0.40 + 0.36 * h(i, 5);
    if (age < 0 || age > life) continue;
    const e = 1 - age / life, side = (h(i, 6) - 0.5);
    out.push([fallX(born) + side * 0.22 + side * 0.65 * outC(Math.min(1, age * 1.7)), REST_Y + fallY(born) + 0.18 + 0.30 * age - 0.25 * Math.exp(-age * 9), 0.20 + 0.34 * outC(Math.min(1, age * 1.8)), 0.95 * e ** 1.2 * Math.min(1, age * 14), i]);
  }
  if (p.demon && p.a < 0.05) for (let i = 0; i < 4; i++) {
    const q = i * 1.7 + t * 7;
    out.push([p.demon.x + 0.17 * Math.cos(q), REST_Y + p.demon.y + 0.14 + 0.11 * i, 0.36 - 0.03 * i, 0.62 * (p.a > 0 ? 1 - p.a / 0.05 : 1) * seg(t, FALL, FALL + 0.05), 30 + i]);
  }
  for (let i = 0; i < 6; i++) {  // para z plusku
    const age = p.a - 0.05 - 0.05 * i, life = 0.75;
    if (age < 0 || age > life) continue;
    const s = h(i, 31) - 0.5;
    out.push([s * 0.9 + s * age, REST_Y + 0.65 + age * (0.8 + 0.5 * h(i, 32)), 0.20 + 0.35 * age, 0.50 * Math.sin(age / life * 3.1416) * (1 - age / life), 40 + i]);
  }
  return out;
}

/** Drobiny światła [x, y, r, jasność] – z błysku pokrywy i wolno unoszące się po nim. */
function motes(t, c, a) {
  const out = [];
  for (let i = 0; i < 26; i++) {  // iskry zatrzaśnięcia
    const life = 0.35 + 0.45 * h(i, 51), s = i % 2 ? 1 : -1;
    if (c < 0 || c > life) continue;
    const vx = s * (1.0 + 2.6 * h(i, 52)), vy = 0.4 + 2.3 * h(i, 53), k = (1 - Math.exp(-c * 3.2)) / 3.2;
    out.push([s * 0.66 + vx * k, REST_Y + 0.56 + vy * k - 2.4 * c * c, 0.013 + 0.012 * h(i, 54), 1.5 * (1 - c / life)]);
  }
  for (let i = 0; i < 38; i++) {  // pył w łunie
    const born = T.lid + 0.05 + 1.0 * h(i, 61), age = t - born, life = 0.9 + 0.9 * h(i, 62);
    if (age < 0 || age > life) continue;
    const q = h(i, 63) * 6.2832, d = 0.75 + 0.95 * h(i, 64);
    out.push([Math.cos(q) * d * (1 + 0.10 * age) + 0.05 * Math.sin(age * 3 + i), REST_Y + Math.sin(q) * d * 0.95 + 0.30 * age, 0.007 + 0.012 * h(i, 65), 0.95 * Math.sin(age / life * 3.1416) * (0.7 + 0.3 * Math.sin(t * 9 + i * 3))]);
  }
  return out;
}
