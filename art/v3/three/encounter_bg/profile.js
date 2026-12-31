// Bryły z obrysu rysowanego w px kadru 1920×1080: obrys → wygładzenie → kleksowaty brzeg → wyciągnięcie w głąb.
import { THREE, at, rnd } from './kit.js';

/** perspektywa „od dołu” na rysunku px: piony zbiegają się ku górze, kadr lekko przekręcony; persp(0, 0) wyłącza */
let KS = 0, RL = 0;
export const persp = (k = 0, deg = 0) => { KS = k; RL = Math.tan((deg * Math.PI) / 180); };
export const lens = ([x, y, h]) => { const k = 1 + (KS * (y - 700)) / 1080; return [960 + (x - 960) * k, y + (x - 560) * RL, h]; };
/** punkty [x, y] miękkie, [x, y, 1] ostre (róg); zwraca gęstą, zamkniętą łamaną w px */
export function trace(pts, { rough = 0, step = 5, soft = 1 } = {}) {
  const n = pts.length, out = [], g = (i) => pts[(i + n) % n];
  for (let i = 0; i < n; i++) {
    const p0 = g(i - 1), p1 = g(i), p2 = g(i + 1), p3 = g(i + 2), L = Math.hypot(p2[0] - p1[0], p2[1] - p1[1]), k = Math.max(1, Math.round(L / step));
    const t1 = p1[2] || !soft ? [p2[0] - p1[0], p2[1] - p1[1]] : [(p2[0] - p0[0]) / 2, (p2[1] - p0[1]) / 2], t2 = p2[2] || !soft ? [p2[0] - p1[0], p2[1] - p1[1]] : [(p3[0] - p1[0]) / 2, (p3[1] - p1[1]) / 2];
    const c = (t) => { const m = Math.hypot(...t) || 1, q = Math.min(1, (L * 1.1) / m); return [t[0] * q, t[1] * q]; }, a = c(t1), b = c(t2);
    for (let j = 0; j < k; j++) { const t = j / k, t2_ = t * t, t3 = t2_ * t, h1 = 2 * t3 - 3 * t2_ + 1, h2 = t3 - 2 * t2_ + t, h3 = 1 - h1, h4 = t3 - t2_; out.push([0, 1].map((d) => p1[d] * h1 + a[d] * h2 + p2[d] * h3 + b[d] * h4)); }
  }
  if (!rough) return out;
  // brzeg z kleksów: ciąg wypukłych łuków o losowej długości i wysokości, prostopadle do obrysu
  let area = 0; out.forEach((p, i) => { const q = out[(i + 1) % out.length]; area += p[0] * q[1] - q[0] * p[1]; }); const sg = area > 0 ? 1 : -1;
  let u = 0, len = rnd(8, 26), amp = rnd(0.3, 1);
  return out.map((p, i) => {
    const a = out[(i - 1 + out.length) % out.length], b = out[(i + 1) % out.length], dx = b[0] - a[0], dy = b[1] - a[1], m = Math.hypot(dx, dy) || 1; u += Math.hypot(p[0] - a[0], p[1] - a[1]);
    if (u > len) { u = 0; len = rnd(8, 26); amp = rnd(0.2, 1); }
    const h = rough * (amp * Math.sqrt(Math.max(0, Math.sin((Math.PI * u) / len))) - 0.45) * sg; return [p[0] + (dy / m) * h, p[1] - (dx / m) * h];
  });
}
/** bryła z obrysu; z = przednia ściana, d = głębokość (w tył), holes = lista obrysów px */
export function slab(st, pts, z, d = 0.3, o = {}, { holes = [], bevel = 0.03, ...t } = {}) {
  const P = (C, q) => new C(trace(q.map(lens), t).map(([x, y]) => { const v = at(x, y, z); return new THREE.Vector2(v.x, v.y); }));
  const s = P(THREE.Shape, pts); s.holes = holes.map((h) => P(THREE.Path, h));
  st.add(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: bevel > 0, bevelSize: bevel, bevelOffset: -bevel, bevelThickness: bevel, bevelSegments: 2 }), o, new THREE.Matrix4().makeTranslation(0, 0, z - d - bevel));
}
/** układ lokalny px: przesunięcie, skala, obrót (stopnie, zgodnie z zegarem) wokół środka c */
export const place = (c, k = 1, deg = 0, off = [0, 0]) => { const s = Math.sin((deg * Math.PI) / 180), q = Math.cos((deg * Math.PI) / 180); return (pts) => pts.map(([x, y, h]) => { const X = (x - c[0]) * k, Y = (y - c[1]) * k; return [c[0] + X * q - Y * s + off[0], c[1] + X * s + Y * q + off[1], h]; }); };
/** wałek px o dwóch promieniach (palec, trzonek) */
export const rod = ([x0, y0], [x1, y1], r0, r1 = r0) => { const a = Math.atan2(y1 - y0, x1 - x0), o = []; for (let i = 0; i <= 5; i++) { const t = a + Math.PI / 2 + (Math.PI * i) / 5; o.push([x0 + Math.cos(t) * r0, y0 + Math.sin(t) * r0]); } for (let i = 0; i <= 5; i++) { const t = a - Math.PI / 2 + (Math.PI * i) / 5; o.push([x1 + Math.cos(t) * r1, y1 + Math.sin(t) * r1]); } return o; };
/** prostokąt px z narożnikami (dowolny czworokąt) */
export const quad = (a, b, c, d) => [a, b, c, d].map((p) => [p[0], p[1], 1]);
