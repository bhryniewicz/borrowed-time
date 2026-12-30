// Ruch pokazu Ektoplazmy – czyste funkcje czasu (s). Jednostka = 210 px gry.
// Zdarzenia: on – ssawka się włącza, hit – duszek wpada do dyszy, brim – Ektoplazma sięga brzegu i kipi, out – wyjście.
export const FPS = 30, T = { on: 13 / 30, hit: 41 / 30, brim: 52 / 30, still: 66 / 30, out: 80 / 30, end: 88 / 30 };
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u), outC = (u) => 1 - (1 - u) ** 3, lerp = (a, b, k) => a + (b - a) * k;
export const GX = -1.52, GY = 0.52;  // duszek przed dyszą
const ring = (t, f, d) => (t <= 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
export const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };

export function pose(t) {
  const a = t - T.hit, b = t - T.brim, o = t - T.on, p = { t, a, b, o };
  const run = seg(o, 0, 0.12) * (1 - smooth(seg(a, 0.0, 0.17)));   // praca turbiny
  const load = seg(t, T.on, T.hit);
  p.run = run; p.pull = run * (0.45 + 0.55 * load);
  // wjazd z prawej z wyhamowaniem, potem przejazd na środek z pełnym zbiornikiem
  const inn = seg(t, 0, 0.36), home = smooth(seg(a, 0.10, 0.62));
  p.x = lerp(4.1, 0.58, 1 - (1 - inn) ** 2.6) + 0.10 * ring(t - 0.30, 2.2, 6) - 0.56 * home;
  p.y = -0.36 + 0.03 * Math.sin(t * 2.7) + 0.13 * ring(a, 2.2, 5) + 0.05 * ring(b, 3, 6);
  p.rot = -0.10 - 0.16 * (1 - outC(inn)) + 0.10 * ring(t - 0.28, 2.4, 6) + 0.05 * ring(o, 3, 8) - 0.05 * run + 0.17 * ring(a, 2.0, 4.6) + 0.05 * home + 0.02 * Math.sin(t * 2.3);
  p.yaw = 0.50 - 0.16 * home + 0.05 * Math.sin(t * 1.9);
  p.x += run * (0.012 + 0.016 * load) * Math.sin(t * 71); p.y += run * (0.010 + 0.014 * load) * Math.sin(t * 83 + 1);  // drżenie pracy
  p.x += 0.24 * ring(a, 1.9, 6);                                     // odrzut
  p.sq = 0.05 * ring(o, 4, 9) + 0.13 * ring(a, 3.2, 7) + 0.07 * ring(b, 3.4, 6);
  // zbiornik
  p.level = lerp(-0.50, 0.63, 0.12 * smooth(seg(t, T.on + 0.2, T.hit)) + 0.88 * smooth(seg(a, 0.03, 0.36)));
  p.slosh = 0.05 * Math.sin(t * 6) * (0.4 + run) + 0.16 * ring(a - 0.05, 2.2, 3.6);
  p.wave = [a > 0 ? 0.09 * Math.exp(-a * 3.5) : 0.010 * run, a > 0 ? a : t];
  p.foam = a > 0 ? Math.exp(-a * 2.2) * seg(a, 0, 0.06) + 0.25 * seg(b, 0, 0.1) * Math.exp(-Math.max(0, b) * 1.5) : 0;
  p.churn = a > 0 ? 0.25 + 0.75 * Math.exp(-a * 1.2) : 0.15 + 0.35 * run;
  p.flash = (a > 0 ? 0.55 * Math.exp(-a * 9) : 0) + (b > 0 ? 0.85 * Math.exp(-b * 8) : 0);
  p.glow = 0.10 + 0.22 * run + (a > 0 ? 0.42 * outC(seg(a, 0, 0.3)) : 0) + (b > 0 ? 0.55 * Math.exp(-b * 2.6) + 0.09 * Math.sin(b * 7) : 0);
  // pokrywa: podskakuje na kipiącej Ektoplazmie
  p.lid = b > 0 ? 0.13 * outC(seg(b, 0, 0.07)) * (0.55 + 0.45 * Math.exp(-b * 2)) + 0.035 * Math.sin(b * 27) * Math.exp(-b * 1.4) + 0.10 * Math.max(0, ring(b, 2.6, 4)) : 0;
  p.lidRot = b > 0 ? 0.09 * Math.sin(b * 21) * Math.exp(-b * 1.7) : 0;
  p.drip = b > 0 ? b : 0;
  p.needle = -1.9 + 2.5 * load * seg(o, 0, 0.1) * (1 - 0.0 * a) + (a > 0 ? 1.55 * outC(seg(a, 0, 0.3)) : 0) + 0.06 * Math.sin(t * 60) * (run + (b > 0 ? 0.7 : 0));
  // duszek przed dyszą
  const come = outC(seg(t, 0.02, 0.32)), fear = seg(t, T.on - 0.05, T.on + 0.15);
  p.suck = seg(t, T.on + 0.10, T.hit);
  p.ghost = a < 0.02 ? { x: GX + 0.10 * Math.sin(t * 4.5) - 0.9 * (1 - come) + 0.05 * Math.sin(t * 43) * fear, y: GY + 0.10 * Math.sin(t * 5.4 + 1) + 0.5 * (1 - come), rot: 0.14 * Math.sin(t * 5) - 0.30 * smooth(p.suck), a: seg(t, 0.0, 0.15), k: 0.72, fear, arms: 0.3 + 0.9 * fear + 0.3 * Math.sin(t * 22) * fear, tail: t * 9 } : null;
  // duszek w zbiorniku
  p.inside = a > 0.07 ? { x: 0.16 * Math.sin(a * 5.2) * Math.exp(-a * 0.5), y: lerp(-0.30, -0.02, outC(seg(a, 0.07, 0.45))) + 0.05 * Math.sin(a * 4), rot: 5.5 * Math.exp(-a * 5) + 0.14 * Math.sin(a * 3.7), k: 0.60 + 0.06 * Math.sin(a * 4.1), fear: 0.75, arms: 0.7 + 0.5 * Math.sin(a * 13), tail: t * 7 } : null;
  const e = seg(t, T.out, T.end);
  p.exit = e; p.scale = e > 0 ? Math.max(0.001, 1 + 0.10 * Math.sin(e * 2.8) - e ** 2.4) : 1;
  p.bubbles = bubbles(t, p); p.drops = drops(b, t); p.puffs = puffs(b); p.motes = motes(t, a, b);
  return p;
}

function bubbles(t, p) {  // [x, y, r, przed duszkiem]
  const out = [];
  for (let i = 0; i < 44; i++) {
    const calm = i < 12, v = (t * (0.30 + h(i, 1) * 0.5 + (p.a > 0 ? 0.35 : 0)) + h(i, 2)) % 1, y = -0.62 + v * (p.level + 0.60), on = calm ? 1 : seg(p.a, 0.02 + 0.5 * h(i, 5), 0.15 + 0.5 * h(i, 5));
    out.push([(h(i, 3) - 0.5) * 1.0 + 0.03 * Math.sin(t * 6 + i * 2), y, on * (0.010 + 0.032 * h(i, 4) ** 1.8) * Math.min(1, v * 8, (1 - v) * 12) * (p.level > -0.4 ? 1 : 0.4), i % 2]);
  }
  return out;
}

/** Krople i bąble nad brzegiem [x, y, r, vx, vy, numer] w układzie zbiornika (y = 0,58 to brzeg). */
function drops(b, t) {
  const out = [], G = 7.5;
  if (b < 0) return out;
  for (let i = 0; i < 40; i++) {  // wyrzut spod pokrywy, potem słabnące prychnięcia
    const born = i < 26 ? 0.02 * h(i, 9) : 0.18 + 0.55 * h(i, 9), age = b - born, s = (h(i, 8) - 0.5) * 2, k = i < 26 ? 1 : 0.6, life = 0.42 + 0.40 * h(i, 12);
    if (age < 0 || age > life) continue;
    const vx = Math.sign(s) * (0.5 + 1.4 * Math.abs(s)) * k, vy = (1.2 + 2.5 * h(i, 11)) * k;
    out.push([Math.sign(s) * 0.60 + vx * age, 0.62 + vy * age - G * age * age / 2, (0.022 + 0.055 * h(i, 13) ** 1.6) * Math.min(1, (life - age) * 6, age * 14), vx, vy - G * age, i]);
  }
  for (let i = 0; i < 16; i++) {  // pęczniejące bąble na brzegu
    const per = 0.34 + 0.25 * h(i, 21), u = (b - 0.05 - 0.2 * h(i, 22)) / per, v = u % 1;
    if (u < 0) continue;
    const n = Math.floor(u), q = h(i, 30 + n) * 6.2832, r = (0.045 + 0.06 * h(i, 40 + n)) * smooth(Math.min(1, v * 1.6)) * (v > 0.9 ? (1 - v) * 10 : 1);
    out.push([Math.cos(q) * 0.60, 0.60 + 0.05 * Math.sin(q) + r * 0.4, r, 0, 0.001, 40 + i]);
  }
  return out;
}

function puffs(b) {
  const out = [];
  for (let i = 0; i < 22; i++) {
    const age = b - 0.02 - 0.75 * h(i, 31) ** 1.4, life = 0.55 + 0.35 * h(i, 35);
    if (age < 0 || age > life) continue;
    const s = (h(i, 32) - 0.5) * 2, e = age / life;
    out.push([s * 0.45 + s * 0.8 * age, 0.65 + age * (0.8 + 0.6 * h(i, 33)), 0.20 + 0.38 * age, 0.60 * Math.sin(Math.min(1, e * 1.3 + 0.1) * 3.1416) * (1 - e * 0.6), i]);
  }
  return out;
}

function motes(t, a, b) {  // [x, y, r, jasność] względem środka zbiornika
  const out = [];
  for (let i = 0; i < 60; i++) {
    const born = T.brim + 0.6 * h(i, 61) ** 1.5, age = t - born, life = 0.5 + 0.6 * h(i, 62);
    if (age < 0 || age > life) continue;
    const q = h(i, 63) * 6.2832, d = 0.7 + (1.7 * h(i, 64) + 0.3) * outC(Math.min(1, age * 1.6));
    out.push([Math.cos(q) * d, Math.sin(q) * d * 0.9 + 0.25 * age, 0.010 + 0.014 * h(i, 65), Math.sin(age / life * 3.1416) * 1.1]);
  }
  return out;
}
