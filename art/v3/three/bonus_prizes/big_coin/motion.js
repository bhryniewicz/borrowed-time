// Duże monety: ruch wielkiej monety i zdarzenia (czyste funkcje czasu, s). Wspólne dla fizyki (plan.mjs) i obrazu (scene.js).
export const T = { drop: 11 / 30, hit: 23 / 30, land: 42 / 30, still: 66 / 30, out: 78 / 30, end: 86 / 30 };
export const G = 20, FLOOR = -1.50, R = 0.80, HH = 0.075, TOP = 3.3;
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
export const ring = (t, f, d) => (t <= 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
const REST = FLOOR + R - 0.06, END = FLOOR + R + 0.34, FLY = T.land - T.hit, UP = (END - REST + G * FLY * FLY / 2) / FLY;  // rzut fontanną: zwykła parabola
/** Obrót wokół pionu: rozpęd po wbiciu, potem tarcie; w chwili FACE czaszka stoi przodem, dalej tylko się kołysze. */
const SPIN = 7 * Math.PI, LEN = 1.45, UPT = 0.24, FACE = T.drop + LEN, AREA = UPT / 2 + (1 - UPT) / 2.6;
const turned = (u) => (u < UPT ? u * u / UPT / 2 : UPT / 2 + (1 - UPT) / 2.6 * (1 - (1 - (u - UPT) / (1 - UPT)) ** 2.6)) / AREA;
export function big(t) {
  const y = t < T.drop ? TOP - (TOP - REST) * (t / T.drop) ** 1.75
    : t < T.hit ? REST - 0.05 * ring(t - T.drop, 5, 9) - 0.05 * seg(t, T.hit - 0.13, T.hit) ** 2
      : t < T.land ? REST + UP * (t - T.hit) - G * (t - T.hit) ** 2 / 2 : END + 0.13 * Math.abs(ring(t - T.land, 2.6, 6.5));
  const shake = 0.05 * seg(t, T.drop + 0.12, T.hit) * Math.sin(t * 95) * (t < T.hit ? 1 : 0);
  return { x: shake * 0.3, y, yaw: (turned(clamp((t - T.drop) / LEN)) - 1) * SPIN - (t < T.drop ? 7 * (T.drop - t) : 0) + 0.15 * Math.sin((t - FACE) * 2.8) * seg(t, FACE, FACE + 0.1),
    roll: (t < T.drop ? 0.5 * (1 - t / T.drop) : 0) + 0.16 * ring(t - T.drop, 4.5, 6) + 0.10 * ring(t - T.land, 2.3, 4) + shake * 0.5, lean: -0.23 * seg(t, T.land - 0.1, T.land + 0.35) };
}
