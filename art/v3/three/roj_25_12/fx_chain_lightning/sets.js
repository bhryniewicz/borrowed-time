// Taśmy pioruna łańcuchowego. Dwa przebiegi na klatkę: core (sam kanał) i glow (sama poświata) – łączy je pack.py.
import { rng, tree, channel, stage, clamp, lerp } from './kit.js';

const OFF = [0, 0, 0, 0, 0, 0, 0];
const passes = (w, h) => ({
  core: stage(w, h, { edge: 0.01, glow: OFF, core: 1.6 }),
  glow: stage(w, h, { edge: 0.01, core: 0, glow: [0, 0.25, 0.5, 0.6, 0.45, 0.15, 0] }),
});

// ŁUK: 256x96 px gry, scena x2. Zaczep (0,48) -> (232,48). [zasięg, jasność, grubość, odnogi, paciorki, kształt, rozbłysk]
const ARC = [[0.56, 1.0, 1.0, 0.9, 0, 0, 0], [1, 1.6, 1.3, 1.2, 0, 0, 1], [1, 1.3, 1.1, 1.0, 0, 1, 0.8],
  [1, 1.0, 0.95, 0.8, 0, 2, 0.5], [1, 0.75, 0.75, 0.35, 0.65, 2, 0.28], [1, 0.5, 0.6, 0, 1, 2, 0]];
const SHAPE = [11, 47, 29];
function star(q, cx, cy, R, n, w, i) {
  const out = [];
  for (let k = 0; k < n; k++) {
    const an = (k + 0.2 + 0.6 * q()) / n * 6.283, len = R * lerp(0.45, 1, q());
    out.push(...tree(q, [cx, cy], [cx + Math.cos(an) * len, cy + Math.sin(an) * len],
      { w, rough: 0.1, min: 30, every: [30, 60], len: [6, 18], lvl: 1 }).map((s) => ({ ...s, w: s.w * (1 - 0.6 * s.t), i: s.i * i })));
  }
  return out;
}
/** Ostry zygzak zamiast wijącej się nitki: proste odcinki, nagłe załamania, 2-4 widlaste odnogi do przodu. */
function zigzag(q) {
  const way = [0, lerp(14, 32, q()), lerp(8, 34, q()), lerp(10, 26, q()), 0];  // szeroki bieg: 3 punkty, na zmianę góra/dół
  const flip = q() < 0.5 ? 1 : -1;
  const wide = (x) => { const u = clamp(x / 464) * 4, k = Math.min(3, Math.floor(u)), g = (j) => way[j] * flip * (j % 2 ? 1 : -1);
    return lerp(g(k), g(k + 1), u - k); };
  const pts = [[-4, 96]];
  let x = lerp(14, 26, q()), side = 1;
  while (x < 432) {  // drobne załamania na szerokim biegu, nierówny krok
    pts.push([x, 96 + wide(x) + side * lerp(3, 17, q() ** 1.3)]);
    if (q() < 0.85) side = -side;
    x += lerp(14, 52, q());
  }
  pts.push([464, 96]);
  const L = 468, out = [];
  let s = 0;
  pts.slice(1).forEach((b, k) => {
    const a = pts[k], d = Math.hypot(b[0] - a[0], b[1] - a[1]);
    out.push({ a, b, w: lerp(2.3, 3.7, q()), i: 1, t: (a[0] + 4) / L, lvl: 0, s });
    s += d;
    if (k > 0 && k < pts.length - 4 && q() < 0.3) {  // odnoga przedłuża kierunek odcinka
      const an = Math.atan2(b[1] - a[1], b[0] - a[0]) * lerp(0.8, 1.15, q()), up = Math.sin(an) > 0 ? 80 - (b[1] - 96) : 80 + (b[1] - 96);
      const len = Math.min(lerp(24, 62, q()), Math.max(12, up / Math.max(0.2, Math.abs(Math.sin(an)))));
      const p = channel(q, b, [b[0] + Math.cos(an) * len, b[1] + Math.sin(an) * len], 0.1, 24);
      p.slice(1).forEach((e, j) => out.push({ a: p[j], b: e, w: 1.9 * (1 - 0.6 * j / p.length), i: 0.8, t: (b[0] + 4) / L, lvl: 1, s }));
    }
  });
  return out;
}
function arc(mode) {
  const w = 512, h = 192, st = passes(w, h)[mode];
  return { frames: 6, render(f) {
    const [p, I, W, br, bead, sh, fl] = ARC[f];
    const segs = zigzag(rng(SHAPE[sh])).flatMap((s) => [0, 1, 2].map((k) => {
      const at = (u) => [lerp(s.a[0], s.b[0], u), lerp(s.a[1], s.b[1], u)];
      return { ...s, a: at(k / 3), b: at((k + 1) / 3), s: s.a[0] + k * (s.b[0] - s.a[0]) / 3 };
    })).filter((s) => s.t <= p && (!s.lvl || br > 0)).map((s) => {
      let i = s.i * I * (s.lvl ? br : 1);
      if (bead) i *= Math.sin(s.s * 0.071 + 1.7) + 0.6 * Math.sin(s.s * 0.029 + 1) > lerp(-0.75, 0.45, (bead - 0.65) / 0.35) ? 1 : 0;
      return { ...s, w: s.w * W * (s.lvl ? 0.9 : 1), i };
    }).filter((s) => s.i > 0.02);
    if (p < 1) { const q = segs.filter((s) => !s.lvl).at(-1).b; segs.push(...star(rng(5), q[0], q[1], 22, 5, 2.2, 1)); }
    if (fl) segs.push(...star(rng(60 + f), 464, 96, 46 * (0.55 + 0.45 * fl), 9, 3.2 * fl + 0.8, 1.3 * fl + 0.3),
      { a: [463, 96], b: [465, 96], w: 13 * fl, i: 2 * fl });
    return st.draw(segs, {});
  } };
}

// TRAFIENIE: 64x64 px gry, scena x4. Wyładowania pełzną po kuli (ciało stwora), iskry lecą w 3D i spadają.
const HIT = [[1.1, 0.3, 21], [1.7, 0.85, 22], [1.2, 1, 9], [0.9, 1, 0], [0.55, 1, 0], [0, 0, 0]];
function hit(mode) {
  const w = 256, h = 256, cx = 128, cy = 128, st = passes(w, h)[mode], r = rng(321);
  const sparks = [...Array(15)].map((_, k) => {
    const an = (k + r()) / 15 * 6.283, v = lerp(420, 860, r());
    return { x: Math.cos(an) * v, y: Math.sin(an) * v - 160, z: lerp(0.65, 1.2, r()), life: lerp(3.2, 6.6, r()) };
  });
  return { frames: 6, render(f) {
    const [I, grow, ball] = HIT[f], segs = [], q = rng(733 + (f >> 1) * 31);
    if (I) for (let k = 0; k < 9; k++) {  // 9 promieni na zmianę długi/krótki
      const an = (k + 0.15 + 0.4 * q()) / 9 * 6.283 + (f >> 1) * 0.35, len = (k % 2 ? lerp(56, 74, q()) : lerp(92, 116, q())) * (f === 1 ? 1.08 : 1), curl = f < 2 ? 0 : lerp(-0.45, 0.45, q());
      const e = [Math.cos(an) * len, Math.sin(an) * len], from = f < 3 ? 0 : 0.42 + 0.16 * (f - 3);
      for (const s of tree(q, [0, 0], e, { w: 4.6 - f * 0.45, rough: 0.17, min: 26, every: [44, 80], len: [18, 34], lvl: f < 2 ? 0 : 1 })) {
        if (s.t > grow || s.t < from) continue;
        const tw = ([x, y]) => { const a = curl * Math.hypot(x, y) / 100, c = Math.cos(a), z = Math.sin(a);
          return [cx + x * c - y * z, cy + x * z + y * c]; };
        segs.push({ a: tw(s.a), b: tw(s.b), w: s.w * (1 - 0.5 * s.t), i: s.i * I * (1 - 0.35 * s.t) });
      }
    }
    if (ball) segs.push({ a: [cx - 1, cy], b: [cx + 1, cy], w: ball, i: 2 });
    if (f) for (const s of sparks) {
      if (f > s.life) continue;
      const at = (t) => [cx + s.x * t * s.z, cy + (s.y * t + 1500 * t * t) * s.z], t = f / 30;
      segs.push({ a: at(t), b: at(t - 0.011), w: 2.4 * s.z, i: clamp((s.life - f) / 2 + 0.35) * 1.3 });
    }
    return st.draw(segs, {});
  } };
}

export function make(kind) {
  const [k, mode] = kind.split('_');
  return { arc, hit }[k](mode);
}
