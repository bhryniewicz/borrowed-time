// Dużo Zaworów: ruch wielkiego koła i zdarzenia (czyste funkcje czasu, s). Wspólne dla fizyki (plan.mjs) i obrazu (scene.js).
export const T = { drop1: 12 / 30, drop2: 20 / 30, drop3: 28 / 30, hit: 36 / 30, still: 64 / 30, out: 73 / 30, end: 80 / 30 };
export const G = 17, FLOOR = -1.55, R = 0.98, REST = FLOOR + R + 0.42, Z = 0.12;
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
export const ring = (t, f, d) => (t <= 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
const FALL = 0.30, HOP = 0.20, HOPS = 0.30;
export function big(t) {
  const c = t - T.hit, u = seg(t, T.hit - FALL, T.hit);
  if (t < T.hit - FALL) return { x: 0, y: 6, spin: 0, lean: 0, yaw: 0, roll: 0 };
  const v = clamp(c / HOPS), y = c < 0 ? REST + 3.4 * (1 - (0.45 * u + 0.55 * u * u)) : REST + HOP * 4 * v * (1 - v) + 0.05 * Math.abs(ring(c - HOPS, 4.5, 11)) - 0.03 * Math.exp(-c * 20);
  // zakręcenie: szarpnięcie przy uderzeniu, potem tarcie gwintu – nie staje do końca
  const spin = c < 0 ? -0.5 + 0.5 * u : -(14.5 * (1 - Math.exp(-c * 1.75)) / 1.75 + 0.55 * c);
  return { x: 0.03 * ring(c, 5, 6), y, spin, lean: -0.16 + 0.30 * (1 - u) * (c < 0 ? 1 : 0) + 0.14 * ring(c - 0.02, 2.6, 4.5), yaw: 0.10 + 0.5 * (1 - u) * (c < 0 ? 1 : 0) + 0.10 * ring(c, 1.9, 2.6), roll: 0.06 * ring(c, 3.1, 4) };
}
