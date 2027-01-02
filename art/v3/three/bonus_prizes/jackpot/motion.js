// Ruch sejfu Szefa – czyste funkcje czasu (s) i jedna z góry policzona symulacja druków. Jednostka = 210 px gry.
// drop – sejf spada, spin – koło rusza, bolt1…3 – rygle, hit – drzwi, seal – lakowa pieczęć, out – wygaszanie.
import { clamp, seg, smooth, outC, spring, ring, h, P } from '/kit.js';
const few = P ? P.detail.motes : 1;  // jaka część iskier i pyłu zostaje
const f = (n) => n / 30;
export const FPS = 30, T = { drop: f(8), spin: f(12), bolt1: f(22), bolt2: f(25), bolt3: f(28), hit: f(33), seal: f(50), out: f(82), end: f(90) };
export const FLOOR = -1.55, N = 62;

export function pose(t) {
  const p = { t }, d = t - T.drop, a = t - T.hit, s = t - T.seal;
  const u = seg(t, 0, T.drop);
  p.y = d < 0 ? 4.6 * (1 - u ** 1.9) : 0.13 * Math.abs(Math.sin(clamp(d / 0.17) * Math.PI)) * (d < 0.17 ? 1 : 0);
  p.sq = 0.075 * ring(d, 3.6, 11) + 0.03 * ring(d - 0.17, 4.5, 14) + 0.050 * ring(a, 3.8, 8) + 0.028 * ring(s, 5, 13);
  if (d < 0) p.sq = -0.05 * u;
  p.rot = d < 0 ? -0.07 * (1 - u) : 0.028 * ring(d, 4, 8) + 0.022 * ring(a, 5, 7) - 0.016 * ring(s, 6, 10);
  // trzęsie się coraz mocniej, zanim puszczą drzwi
  const press = seg(t, T.bolt1, T.hit) * (a < 0 ? 1 : 0);
  p.x = 0.016 * press * Math.sin(t * 95); p.rot += 0.007 * press * Math.sin(t * 83 + 1);
  // koło: drgnięcie, rozpęd, zatrzask z odbiciem
  const w = seg(t, T.spin, T.bolt3);
  p.wheel = 0.16 * ring(t - T.spin + 0.10, 3, 9) - 6.2832 * 1.75 * (w < 1 ? smooth(w) : 1) - 0.12 * ring(t - T.bolt3, 5, 10);
  p.bolts = [T.bolt1, T.bolt2, T.bolt3].map((b) => spring(t - b, 4.2, 15));
  p.leak = 0.10 * p.bolts[0] + 0.25 * p.bolts[1] + 0.65 * p.bolts[2];
  if (a > 0) p.leak = Math.exp(-a * 5);
  // drzwi: pękają szczeliną, wylatują, odbijają się od zawiasu i kołyszą
  p.door = 0.03 * seg(t, T.bolt3, T.hit) + (a > 0 ? 1.95 * spring(a, 1.05, 4.6) + 0.03 * Math.sin(t * 3) * seg(a, 0.6, 1) : 0);
  p.flash = a > 0 ? Math.exp(-a * 6.5) : 0;
  p.gold = a > 0 ? outC(seg(a, 0, 0.10)) * (0.72 + 0.55 * Math.exp(-a * 2.4) + 0.07 * Math.sin(t * 9) + 0.05 * Math.sin(t * 15.7)) : 0;
  p.slam = s > 0 ? Math.exp(-s * 8) : 0;
  p.a = a; p.d = d; p.s = s;
  // pieczęć: z powietrza od kamery, spłaszcza się, wosk rozlewa się pod naciskiem
  const q = seg(t, T.seal - 0.20, T.seal);
  p.seal = q <= 0 ? null : { z: 5.2 * (1 - q ** 2.2), y: 1.3 * (1 - q ** 1.6), rot: -0.20 + 0.9 * (1 - q), k: 1 + 0.16 * Math.max(0, ring(s, 3.4, 9)), flat: 1 - 0.45 * Math.exp(-Math.max(0, s) * 16) * (s > 0 ? 1 : 0), spread: s > 0 ? outC(seg(s, 0, 0.16)) : 0 };
  p.dust = dust(d, s, p); p.motes = motes(t, a, d);
  return p;
}

/** Kurz spod sejfu [x, y, r, gęstość]. */
function dust(d) {
  const out = [];
  for (let i = 0; i < 34; i++) {
    const life = 0.55 + 0.5 * h(i, 1), side = i % 2 ? 1 : -1; if (d < 0 || d > life) continue;
    const e = 1 - d / life, go = outC(clamp(d * 2.2));
    out.push([side * (0.75 + (0.35 + 0.75 * h(i, 2)) * go), FLOOR + 0.05 + 0.32 * h(i, 3) * go, 0.13 + 0.12 * h(i, 4) + 0.34 * go, 0.36 * e * e]);
  }
  return out;
}
/** Iskry uderzenia i złoty pył w blasku [x, y, r, jasność]. */
function motes(t, a, d) {
  const out = [];
  for (let i = 0; i < 18; i++) {
    const life = 0.25 + 0.3 * h(i, 11), s = i % 2 ? 1 : -1; if (d < 0 || d > life || h(i, 71) > few) continue;
    out.push([s * (1.15 + (1 + 3 * h(i, 12)) * d), FLOOR + 0.03 + (0.8 + 2.2 * h(i, 13)) * d - 6 * d * d, 0.010 + 0.008 * h(i, 14), 1.3 * (1 - d / life)]);
  }
  for (let i = 0; i < 60; i++) {
    const age = a - 0.02 - 1.15 * h(i, 21) ** 1.5, life = 0.6 + 0.8 * h(i, 22); if (age < 0 || age > life || h(i, 72) > few) continue;
    const q = (h(i, 23) - 0.5) * 3.4, v = 1.1 + 1.5 * h(i, 24), k = (1 - Math.exp(-age * 2.2)) / 2.2;
    out.push([0.25 + Math.sin(q) * v * k * 1.3 + 0.04 * Math.sin(age * 5 + i), -0.05 + Math.cos(q) * v * k + 0.12 * age, 0.008 + 0.012 * h(i, 25), 1.2 * Math.sin(age / life * 3.1416) * (0.65 + 0.35 * Math.sin(t * 17 + i * 3))]);
  }
  return out;
}

/** Druki: wystrzelone z sejfu hamuje powietrze, potem kołyszą się i opadają; te, które zdążą, kładą się przed nim.
 * sheets[klatka][i] = [x, y, z, rx, ry, rz, skala] | null. Ostatnia klatka (`still`, „Ogranicz ruch”) jest bez druków w powietrzu. */
export const sheets = (() => {
  const DT = 1 / 120, DRAG = 2.7, FALL = 2.7, BURST = 26, frames = Math.round(T.end * FPS), all = [];
  const list = Array.from({ length: N }, (_, i) => {
    const burst = i < BURST, ang = (h(i, 33) - 0.5) * (burst ? 1.5 : 1.7), v = burst ? 6.6 + 4.6 * h(i, 34) : 3.6 + 3.8 * h(i, 34);
    return { born: T.hit + (burst ? 0.07 + 0.13 * h(i, 31) : 0.18 + 0.74 * h(i, 32)), x: 0.22 + (h(i, 35) - 0.5) * 0.8, y: -0.35 + 0.6 * h(i, 36), z: 0.55 + 0.25 * h(i, 37), vx: Math.sin(ang) * v * 0.80, vy: Math.cos(ang) * v, vz: 0.3 + 1.1 * h(i, 38),
      turn: (h(i, 39) > 0.5 ? 1 : -1) * 6.2832 * (h(i, 40) > 0.6 ? 2 : h(i, 40) > 0.25 ? 1 : 0), rate: 1.7 + 2.6 * h(i, 50), yaw: (h(i, 41) - 0.5) * (h(i, 40) > 0.25 ? 4 : 12), lean: (h(i, 42) - 0.5) * 1.5, spin: (h(i, 43) - 0.5) * 2.6, ph: h(i, 44) * 6.28, f: 6.5 + 3 * h(i, 45), k: 0.86 + 0.22 * h(i, 46), rest: 0 };
  });
  for (let fr = 0; fr < frames; fr++) {
    const now = fr / FPS;
    for (let st = 0; st < 4; st++) list.forEach((c, i) => {
      const t = now - (3 - st) * DT; if (t < c.born) return;
      if (c.rest) { c.rest = Math.min(1, c.rest + DT * 7); return; }
      const e = Math.exp(-DRAG * DT); c.vx *= e; c.vz *= e; c.vy = -FALL + (c.vy + FALL) * e;
      c.x += c.vx * DT; c.y += c.vy * DT; c.z = Math.min(1.5, c.z + c.vz * DT);
      if (c.vy < 0 && c.y < FLOOR + 0.16 + 0.16 * h(i, 47)) c.rest = 0.001;
    });
    all.push(list.map((c, i) => {
      if (now < c.born || (fr === frames - 1 && c.rest < 1)) return null;
      const a = now - c.born, go = 1 - Math.exp(-a * c.rate), sway = seg(a, 0.25, 0.7), s = Math.sin(a * c.f + c.ph), q = smooth(c.rest);
      const air = [c.turn * go + 0.45 * sway * Math.cos(a * c.f + c.ph) - 0.15, c.yaw * (1 - go) + 0.55 * sway * s, c.lean + c.spin * go + 0.22 * sway * s];
      const lie = [Math.round(air[0] / 6.2832) * 6.2832 - 1.02 - 0.22 * h(i, 48), 0.3 * (h(i, 49) - 0.5), air[2]];  // leży pochylony ku kamerze, żeby nagłówek był widoczny
      const r = air.map((v, k) => v + (lie[k] - v) * q);
      return [c.x + 0.16 * sway * s, c.y, c.z, ...r, c.k * outC(seg(a, -0.01, 0.14))];
    }));
  }
  return all;
})();
