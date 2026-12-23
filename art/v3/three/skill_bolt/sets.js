// Zestawy klatek „Burzy” (gra: scripts/ui/reel_skill_storm.gd). Liczby klatek i kotwice – razem z pack.py i manifestem.
import { rng, gauss, channel, tree, stage, clamp, lerp } from './kit.js';

/** Szum 1D po długości kanału – kanał gaśnie w paciorki, a nie równo. */
const bead = (s, k) => 0.5 + 0.5 * Math.sin(s * 0.11 + k) * Math.sin(s * 0.037 + k * 2.3);

/** Odnogi gasną przy bokach płótna – bez ucięcia na krawędzi. */
const side = (x, w) => clamp(Math.min(x, w - x) / 60 - 0.25);

// piorun: [postęp lidera, jasność pnia, jasność odnóg, paciorki]
const LIFE = [[0.38, 0.5, 0.5, 0], [0.8, 0.55, 0.5, 0], [1, 1.7, 1.2, 0], [1, 1.45, 0.8, 0], [1, 0.7, 0.32, 0], [1, 0.4, 0.12, 0],
  [1, 1.25, 0.2, 0], [1, 0.75, 0.1, 0], [1, 0.42, 0.04, 0.3], [1, 0.24, 0, 0.7], [1, 0.13, 0, 1], [1, 0.06, 0, 1]];

function bolt(n) {
  const w = 512, h = 1024, st = stage(w, h, { openY: true }), r = rng(100 + n * 37);
  const base = tree(r, [256 + [-70, 45, 95, -20][n], -30], [256, 1000],
    { w: 2.7, rough: 0.2 + 0.05 * n / 3, len: [80, 360], every: [80, 200], spread: [0.3, 0.8], lvl: 2 });
  return { frames: LIFE.length, render(f) {
    const [p, m, b, d] = LIFE[f];
    const segs = [];
    for (const s of base) {
      if (s.t > p) continue;
      const tip = p < 1 ? 1 + 1.6 * clamp(1 - (p - s.t) / 0.10) : 1;
      let i = s.i * (s.lvl ? b * side(s.a[0], w) : m) * tip;
      if (d) i *= lerp(1, clamp(bead(s.s, n * 3) * 2.2 - 0.7) * 1.6, d);
      if (i > 0.012) segs.push({ ...s, w: s.w * (f === 2 || f === 3 ? 1.35 : f < 2 ? 0.6 : 0.8), i });
    }
    return st.draw(segs, { mist: 0.8, seed: n * 9 + f * 0.05 });
  } };
}

// uderzenie w posadzkę: wyładowania pełzną po ziemi (rzut 3/4), iskry odbijają się od kamienia
const HIT = 14, FY = 0.52;
function hit(n) {
  const w = 512, h = 320, cx = 256, cy = 208, st = stage(w, h, { edge: 30 }), r = rng(900 + n * 71);
  const legs = [...Array(6 + n)].map((_, i) => ({ an: (i + 0.8 * r()) / (6 + n) * 6.283, len: lerp(95, 225, r()), sd: r() * 1e6 }));
  const sparks = [...Array(54)].map(() => {
    const an = r() * 6.283, v = lerp(90, 420, r() ** 1.4);
    return { x: 0, z: 0, y: 2, vx: Math.cos(an) * v, vz: Math.sin(an) * v * 0.7, vy: lerp(140, 620, r()), life: lerp(0.22, 0.52, r()), k: r() };
  });
  const track = [];
  for (let f = 0; f < HIT; f++) {  // symulacja iskier co 1/240 s
    track.push(sparks.map((s) => ({ ...s })));
    for (let k = 0; k < 8; k++) for (const s of sparks) {
      const dt = 1 / 240;
      s.vy -= 1500 * dt; s.x += s.vx * dt; s.z += s.vz * dt; s.y += s.vy * dt;
      if (s.y < 0) { s.y = 0; s.vy *= -0.42; s.vx *= 0.62; s.vz *= 0.62; }
    }
  }
  const at = (x, y, z) => [cx + x, cy + z * FY - y];
  return { frames: HIT, render(f) {
    const segs = [], t = f / 30, grow = clamp((f + 1.4) / 3), fade = clamp(1.25 - f / 8);
    for (const l of legs) {
      if (fade <= 0) break;
      const q = rng(l.sd + (f >> 1) * 13);  // co 2 klatki inne załamania – wyładowanie pełza
      const e = [Math.cos(l.an) * l.len, Math.sin(l.an) * l.len];
      for (const s of tree(q, [0, 0], e, { w: 1.5, rough: 0.24, every: [18, 50], len: [18, 90], lvl: 2 })) {
        if (s.t > grow) continue;
        segs.push({ a: at(s.a[0], 0, s.a[1]), b: at(s.b[0], 0, s.b[1]), w: s.w * (1 - 0.55 * s.t), i: s.i * fade * fade * (1 - 0.6 * s.t) });
      }
    }
    for (const s of track[f]) {
      const i = clamp((s.life - t) / 0.16) * (0.6 + 0.8 * s.k);
      if (i <= 0) continue;
      const d = 1 / 38, a = at(s.x, s.y, s.z), b = at(s.x - s.vx * d, Math.max(0, s.y - s.vy * d), s.z - s.vz * d);
      segs.push({ a, b, w: 0.6 + 0.5 * s.k, i });
    }
    return st.draw(segs, { mist: 0.7, seed: n * 5 + f * 0.04, dome: [cx, cy - 4, 46 + f * 6, 2.0 * Math.exp(-f / 1.6)] });
  } };
}

// łuk przeskoku: końce stałe (24, 80) i (488, 80); 2 warianty × 8 klatek
function arc() {
  const w = 512, h = 160, st = stage(w, h, { edge: 14, glow: [0.9, 0.62, 0.42, 0.26, 0.12, 0, 0] });
  return { frames: 16, render(f) {
    const v = f >> 3, k = f & 7, r = rng(4000 + v * 53 + (k >> 1) * 7), I = [1.2, 0.9, 1.35, 1.0, 1.2, 0.7, 0.45, 0.2][k];
    const segs = tree(r, [24, 80], [488, 80], { w: 2.0, rough: 0.2, every: [40, 110], len: [25, 90], lvl: 2 });
    return st.draw(segs.map((s) => ({ ...s, i: s.i * I * (s.lvl ? 0.7 : 1) })), { mist: 0.4, seed: f * 0.3 });
  } };
}

// krótki przeskok (pole bębna → pole, iskrzenie na krawędziach): końce (20, 60) i (140, 60), 16 różnych kształtów
function jump() {
  const w = 160, h = 120, st = stage(w, h, { edge: 12, glow: [0.9, 0.6, 0.38, 0.2, 0.06, 0, 0] });
  return { frames: 16, render(f) {
    const segs = tree(rng(8000 + f * 17), [20, 60], [140, 60], { w: 1.9, rough: 0.26, every: [22, 60], len: [14, 44], lvl: 1 });
    return st.draw(segs, { mist: 0.3, seed: f });
  } };
}

// pełzacz: wyładowanie rozchodzi się od prawej krawędzi (automat) po całym sklepieniu
const CRAWL = [[0.2, 1], [0.42, 1], [0.64, 1.05], [0.85, 1.1], [1, 1.5], [1, 1.1], [1, 0.6], [1, 1.1], [1, 0.62], [1, 0.32], [1, 0.15],
  [1, 0.06]];
function crawl() {
  const w = 1400, h = 420, st = stage(w, h, { edge: 40 }), r = rng(77);
  const all = [[250, 60, 110, 3.4, 1], [235, 40, 240, 2.4, 0.75], [250, 420, 330, 2.0, 0.6], [245, 300, 45, 2.2, 0.7]].flatMap(
    ([y0, x1, y1, wd, i]) => tree(r, [w + 10, y0], [x1, y1], { w: wd, rough: 0.2, every: [90, 230], len: [70, 330],
      spread: [0.3, 0.8], lvl: 2 }).map((s) => ({ ...s, i: s.i * i })));
  return { frames: CRAWL.length, render(f) {
    const [p, i] = CRAWL[f];
    return st.draw(all.filter((s) => s.t <= p).map((s) => ({ ...s, w: s.w * (f === 4 ? 1.3 : 0.85),
      i: s.i * i * (p < 1 ? 0.75 + 1.5 * clamp(1 - (p - s.t) / 0.08) : 1) * (f > 7 ? clamp(bead(s.s, 1) * 2) : 1) })),
    { mist: 0.9, seed: 3 + f * 0.03 });
  } };
}

// osmalenie: figura Lichtenberga wypalona w kamieniu (R – sadza, G – pęknięcia)
function scorch() {
  const w = 384, h = 224, st = stage(w, h, { edge: 12 });
  return { frames: 4, render(f) {
    const r = rng(6000 + f * 91), segs = [], n = 7;
    for (let i = 0; i < n; i++) {
      const an = (i + 0.8 * r()) / n * 6.283, len = lerp(80, 165, r());
      for (const s of tree(r, [0, 0], [Math.cos(an) * len, Math.sin(an) * len], { w: 1.9, rough: 0.24, every: [12, 34], len: [14, 66], lvl: 3 }))
        segs.push({ a: [w / 2 + s.a[0], h / 2 + s.a[1] * FY], b: [w / 2 + s.b[0], h / 2 + s.b[1] * FY], w: s.w * (1 - 0.75 * s.t), i: s.i * (1 - 0.6 * s.t) });
    }
    return st.draw(segs, { scorch: true, seed: f * 7.7 });
  } };
}

export function make(kind) {
  const k = kind.replace(/\d+$/, ''), n = Number(kind.match(/\d+$/) || 0);
  return { bolt, hit, arc, jump, crawl, scorch }[k](n);
}
