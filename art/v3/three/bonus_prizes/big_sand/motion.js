// Ruch pokazu Czasu – czyste funkcje czasu (s). Jednostka = 210 px gry.
// Zdarzenia: yank – łańcuszek się napina, open – koperta odskakuje, hit – wskazówki stają na dwunastej, out – zegarek wciągany w górę.
export const FPS = 30, T = { yank: 9 / 30, open: 14 / 30, hit: 43 / 30, still: 66 / 30, out: 79 / 30, end: 88 / 30 };
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u), outC = (u) => 1 - (1 - u) ** 3, lerp = (a, b, k) => a + (b - a) * k;
const ring = (t, f, d) => (t <= 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
export const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
export const PIVOT = 3.45, REST = 0.22;   // zaczep łańcuszka (nad polem) i środek tarczy w spoczynku
const SPIN = 3.25;                        // pełne obroty wskazówki minutowej wstecz

/** Kąt minutowej (obroty, 0 = dwunasta): czas biegnie wstecz – przybywa go – i staje w hit. */
export function minute(t) {
  const u = seg(t, T.open - 0.10, T.hit), a = t - T.hit;
  if (a < 0) return SPIN * (1 - (0.12 * u + 0.88 * u ** 1.9)) - 0.0;
  return -0.030 * ring(a, 7, 14);
}
export function pose(t) {
  const a = t - T.hit, y = t - T.yank, o = t - T.open, e = seg(t, T.out, T.end), p = { t, a, o };
  p.y = REST + (t < T.yank ? 2.75 * (1 - seg(t, 0, T.yank) ** 1.7) : 0) - 0.22 * ring(y, 2.5, 6.5) * 1.3 + 0.10 * ring(a, 3.4, 7) + 0.012 * Math.sin(t * 2.6);
  p.y += -0.10 * Math.sin(e * 3.1416) * (e < 0.4 ? 1 : 0.6) + 5.2 * seg(e, 0.22, 1) ** 2.1;
  p.swing = 0.17 * Math.sin((t - 0.12) * 4.6) * Math.exp(-t * 0.55) * (1 - 0.45 * seg(a, 0, 0.2)) + 0.03 * ring(a, 5, 6);
  p.twist = -0.55 * Math.sin(y * 5.4) * Math.exp(-Math.max(0, y) * 2.1) * (y > 0 ? 1 : 0) + (y < 0 ? -0.5 * (1 + y * 3) : 0) + 0.20 * Math.sin(t * 2.9 + 0.5) * seg(y, 0.2, 0.8);
  p.tilt = 0.05 * Math.sin(t * 3.7) + 0.10 * ring(a, 3, 6);
  p.sq = 0.05 * ring(y, 4, 9) + 0.055 * ring(a, 4.2, 9);
  p.cover = o < 0 ? 0.05 * seg(o, -0.07, 0) : 2.28 * (1 - Math.exp(-o * 7.5) * (Math.cos(o * 13) + 0.55 * Math.sin(o * 13))) + 0.07 * ring(a, 3, 5);
  if (e > 0) p.cover = lerp(p.cover, 0.0, smooth(seg(e, 0, 0.55)));
  p.hands = Array.from({ length: 12 }, (_, i) => { const m = minute(t - i / 12 * 0.008); return [m, a - i / 360 < 0 ? m / 12 : 0]; });
  p.speed = Math.abs(minute(t) - minute(t - 1 / 60)) * 60;
  p.lit = a > 0 ? outC(seg(a, 0.02, 0.50)) : -1;                          // indeksy zapalają się od dwunastej dookoła
  p.litK = a > 0 ? 0.35 + 0.65 * Math.exp(-Math.max(0, a - 0.3) * 2.0) : 0;
  p.flash = a > 0 ? Math.exp(-a * 7) : 0;
  p.glow = (0.10 + 0.20 * seg(o, 0, 0.5) * seg(t, T.open, T.hit) + (a > 0 ? 0.45 * outC(seg(a, 0, 0.08)) + 0.60 * Math.exp(-a * 3) + 0.06 * Math.sin(a * 6) : 0)) * (1 - e) * seg(t, 0.05, 0.3);
  p.sweep = a > 0 ? -1.5 + a * 3.6 : -1.1 + 2.4 * seg(o, 0.05, 0.75);     // odblask po szkiełku
  p.grains = grains(t, a); p.motes = motes(t, a, e); p.exit = e;
  return p;
}

/** Ziarna piasku [x, y, r, vx, vy, barwa, numer] od środka tarczy: wyrzut promienisty, potem opadanie. */
function grains(t, a) {
  const out = [];
  if (a > 0) for (let i = 0; i < 110; i++) {
    const q = h(i, 3) * 6.2832, sp = 1.0 + 1.6 * h(i, 4) ** 1.4, life = 0.34 + 0.40 * h(i, 5), D = 2.6, k = (1 - Math.exp(-a * D)) / D, wind = 0.9 * (1 - Math.exp(-a * 3));
    if (a > life) continue;
    const q2 = q - wind * 0.55, r0 = 0.88, vx = Math.cos(q2) * sp * Math.exp(-a * D), vy = Math.sin(q2) * sp * Math.exp(-a * D) - 2.4 * a;
    out.push([Math.cos(q2) * (r0 + sp * k), Math.sin(q2) * (r0 + sp * k) - 1.2 * a * a, (0.008 + 0.016 * h(i, 6) ** 2) * Math.min(1, (life - a) * 5), vx, vy, h(i, 7), i]);
  }
  for (let i = 0; i < 40; i++) {  // drobiny ściągane do wskazówek przed uderzeniem
    const born = T.open + 0.15 + 0.62 * h(i, 13), age = t - born, life = 0.30;
    if (age < 0 || age > life || a > 0) continue;
    const u = age / life, q = h(i, 14) * 6.2832 + 1.5 * u, r = lerp(1.45, 0.86, u * u);
    out.push([Math.cos(q) * r, Math.sin(q) * r, 0.011 * Math.sin(u * 3.1416), -Math.sin(q) * 1.5 - Math.cos(q), Math.cos(q) * 1.5 - Math.sin(q), h(i, 15), 110 + i]);
  }
  return out;
}
function motes(t, a, e) {
  const out = [];
  for (let i = 0; i < 70; i++) {
    const age = a - 0.35 * h(i, 21) ** 1.5, life = 0.7 + 0.7 * h(i, 22);
    if (age < 0 || age > life) continue;
    const q = h(i, 23) * 6.2832 - 0.5 * age, d = 0.9 + (0.4 + 1.5 * h(i, 24)) * outC(Math.min(1, age * 1.3));
    out.push([Math.cos(q) * d, Math.sin(q) * d - 0.35 * age * age, 0.012 + 0.014 * h(i, 25), Math.sin(Math.min(1, age / life * 1.15 + 0.08) * 3.1416) * 1.1 * (1 - e)]);
  }
  return out;
}
