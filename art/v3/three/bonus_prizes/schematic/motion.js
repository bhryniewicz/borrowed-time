// Ruch druku ze schematem – czyste funkcje czasu (s od lądowania złożonego arkusza). Jednostka = 210 px gry.
// fold1 – w bok, fold2 – w dół, hit – góra z czerwonym nagłówkiem trzaska na miejsce, ink…ink_on – kreska, stamp – pieczątka.
import { clamp, seg, smooth, outC, ring, h, P } from '/kit.js';
const few = P ? P.detail.motes : 1;  // jaka część pyłu zostaje
const f = (n) => n / 30;
export const FPS = 30, T = { fold1: f(5), fold2: f(11), hit: f(22), ink: f(30), ink_on: f(48), stamp: f(54), out: f(74), end: f(81) };
export const W = 720 / 210, H = 540 / 210, STAMP = [(591 - 360) / 210, (270 - 452) / 210];

/** Otwieranie zagięcia: [kąt od π do 0, wygięcie płata] – brzeg zostaje z tyłu, potem przestrzela. */
function leaf(t, a, b, over) {
  const u = seg(t, a, b), e = u < 1 ? 0.35 * smooth(u) + 0.65 * u * u * (2.4 - 1.4 * u) : 1;
  return [Math.PI * (1 - e) + over * ring(t - b, 3.6, 11), 1.5 * Math.sin(Math.PI * Math.min(1, u * 1.05)) * (1 - u) - 0.55 * Math.sin(Math.PI * clamp(u * 1.6 - 0.6)) - 0.35 * ring(t - b, 4, 12)];
}
export function pose(t) {
  const p = { t }, a = t - T.hit, s = t - T.stamp;
  p.right = leaf(t, T.fold1 - 0.03, T.fold2 + 0.03, 0.14); p.low = leaf(t, T.fold2 - 0.03, T.fold2 + f(6), 0.14); p.top = leaf(t, T.fold2 + f(5), T.hit, 0.20);
  const open = smooth(seg(t, T.fold1, T.fold2));
  p.x = W / 4 * (1 - open); p.y = 0.10 * ring(t, 2.4, 6) + 0.05 * ring(t - T.fold2, 3, 8) - 0.05 * ring(a, 4, 11);
  p.rot = -0.10 * Math.exp(-t * 9) + 0.030 * ring(t - T.fold1, 2.6, 6) * (1 - seg(t, T.hit, T.hit + 0.2));
  p.scale = 1.10 - 0.10 * smooth(seg(t, T.fold1, T.hit)) + 0.030 * ring(a, 4, 13) + 0.05 * ring(t, 3, 9);
  p.jolt = 0.9 * ring(s, 6, 15); p.life = seg(a, 0.05, 0.5);
  p.marks = seg(t, T.ink - 0.15, T.ink_on); p.flash = a > 0 ? Math.exp(-a * 7) : 0; p.glow = 0.35 + 0.25 * open + (a > 0 ? 0.35 * outC(seg(a, 0, 0.1)) + 0.45 * Math.exp(-a * 3) + 0.06 * Math.sin(a * 5) : 0);
  p.slam = s > 0 ? Math.exp(-s * 8) : 0; p.stamped = s >= 0; p.a = a; p.s = s;
  // stempel: spada, dociska, odrywa się z odbiciem w górę
  const q = seg(t, T.stamp - 0.22, T.stamp), up = seg(s, 0.12, 0.42);
  p.tool = q <= 0 || up >= 1 ? null : { x: 0.35 * (1 - q) + 0.75 * up ** 2, y: 3.0 * (1 - q ** 2.0) + 3.9 * up ** 1.9, z: 1.3 * (1 - q) + 1.0 * up, tilt: 0.95 - 0.35 * (1 - q) - 0.25 * up, roll: -0.10 - 0.35 * (1 - q) - 0.35 * up, press: s > 0 ? Math.sin(Math.PI * clamp(s / 0.12)) : 0 };
  p.motes = motes(t, a, s); return p;
}
/** Pył z papieru [x, y, r, jasność]. */
function motes(t, a, s) {
  const out = [];
  for (let i = 0; i < 56; i++) {
    const top = i < 34, age = (top ? a : s) - 0.10 * h(i, 1), life = 0.7 + 1.0 * h(i, 2); if (age < 0 || age > life || h(i, 71) > few) continue;
    const q = h(i, 3) * 6.2832, k = (1 - Math.exp(-age * 3)) / 3, v = 0.8 + 2.2 * h(i, 4);
    const x0 = top ? (h(i, 5) - 0.5) * W : STAMP[0] + Math.cos(q) * 0.5, y0 = top ? H / 2 - 0.1 : STAMP[1] + Math.sin(q) * 0.3;
    out.push([x0 + Math.cos(q) * v * k, y0 + (Math.sin(q) + 0.3) * v * k - 0.25 * age * age, 0.007 + 0.010 * h(i, 6), 0.9 * Math.sin(Math.min(1, age / life * 1.3 + 0.1) * 3.1416) * (0.7 + 0.3 * Math.sin(t * 11 + i))]);
  }
  for (let i = 0; i < 26; i++) {  // spokojny kurz w świetle żarówki
    if (h(i, 72) > few) continue;
    const v = (t * (0.18 + 0.2 * h(i, 11)) + h(i, 12)) % 1;
    out.push([(h(i, 13) - 0.5) * 5 + 0.08 * Math.sin(t * 2 + i), -1.7 + 3.6 * v, 0.006 + 0.008 * h(i, 14), 0.45 * Math.sin(v * 3.1416)]);
  }
  return out;
}
