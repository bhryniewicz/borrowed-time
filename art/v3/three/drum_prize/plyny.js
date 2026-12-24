// Gęsta krew dla malowanych scen (krew.js, szef.js): jęzory grube u nasady, które na końcu rwą się na krople; wachlarze –
// kilka jęzorów spiętych płachtą, która dziurawi się i cofa; plamy na „obiektywie” z odpryskami i zaciekami.
// Wszystko rysuje się do kit.fluid({ gore: 1 }) i jest czystą funkcją czasu.
import { V, clamp, lerp, seg, smooth, outC } from './malarski.js';

/** Barwy krwi: `deep` w cieniu, `thin` w pełnym świetle – bez różu; blik mały i ciepły. */
export const BLOOD = { gore: 1, deep: 0x0c0002, thin: 0x6c0407, spec: 0xff7a58, specK: 1.5, glow: 0x5c0606, back: 0.4, bump: 1.35, cut: 0.34 };
export const LENS = { ...BLOOD, layer: 'front', deep: 0x0c0002, thin: 0x440306, specK: 0.4, back: 0.3, bump: 0.7, cut: 0.42, alpha: 0.95, warp: 9, rag: 0.5 };

const knots = (r, n = 8) => { const k = [...Array(n + 1)].map(() => r() * 2 - 1); return (u) => { const x = clamp(u) * (n - 0.001), i = Math.floor(x); return lerp(k[i], k[i + 1], smooth(x - i)); }; };

/** Jeden jęzor: s = 0 nasada (wylatuje ostatnia, wolniej), s = 1 czoło. Zwraca { at(s, t), rad(s, t) }.
 *  o: p (punkt albo funkcja chwili), v, t0, dur (jak długo tryska), r (promień nasady), g, drag, brk (kiedy zaczyna się rwać),
 *  life (s od wylotu), tip (grubość czoła 0…1), wob (skręt), beads (ile kropel z jednego jęzora) */
function tongue(o, r) {
  const side = V(-o.v.y, o.v.x, 0).normalize(), k1 = knots(r, 3), k2 = knots(r, 12), ph = r() * 6.28, beads = o.beads || 4.5;
  const age = (s, t) => t - o.t0 - o.dur * (1 - s) ** 1.2;
  const at = (s, t, out) => { const a = Math.max(0, age(s, t)), d = (1 - Math.exp(-o.drag * a)) / o.drag;
    return out.copy(typeof o.p === 'function' ? o.p(t - a) : o.p).addScaledVector(o.v, d * lerp(0.3, 1, s ** 0.8) * (1 + k2(s) * 0.05)).addScaledVector(side, k1(s) * (o.wob ?? 0.6) * d).add(V(0, -0.5 * o.g * a * a, 0)); };
  const rad = (s, t) => { const a = age(s, t); if (a <= 0) return s === 0 ? 0 : -1;
    const B = clamp((a - o.brk * (1.55 - s)) / 0.22), neck = 0.5 + 0.5 * Math.cos(s * beads * 6.28 + ph + k1(s) * 7);
    const thin = 1 / Math.sqrt(1 + a * 1.5), base = lerp(1, o.tip ?? 0.2, s ** 1.15) * (1 + k2(s) * 0.22);
    return o.r * base * thin * (1 + B * 0.1 - B * 1.6 * neck) / (1 + Math.max(0, a - 0.3) * 1.6) * smooth(clamp((o.life * (0.8 + 0.2 * k2(1 - s)) - a) / 0.25)); };
  return { at, rad, age };
}
/** Struga: rysuje jęzor w płynie. */
export function jet(o, r) {
  const T = tongue(o, r), n = o.n || 30, A = V(), B = V();
  return (f, t, floor = -99) => { if (t < o.t0) return;
    for (let i = 0; i < n; i++) { const s0 = i / n, s1 = (i + 1) / n, r1 = T.rad(s1, t); if (T.age(s1, t) <= 0) continue; const r0 = T.rad(s0, t);
      T.at(s0, t, A); T.at(s1, t, B); if (B.y < floor || A.y < floor) continue;
      if (r1 > 0.012 && (r0 > 0.012 || T.age(s0, t) <= 0)) f.put(A, B, r0 > 0 ? r0 : o.r * 0.9, r1, o.heat || 0); else if (r1 > 0.012) f.drop(B, r1, o.heat || 0); } };
}
/** Wachlarz: `m` jęzorów od kąta a0 do a1 (0 = w górę, + = w prawo) spiętych płachtą. sp – prędkość, z – od/do ku widzowi. */
export function fan(o, r) {
  const m = o.m || 8, n = o.n || 22, F = [...Array(m)].map((_, j) => { const u = (j + 0.5 + (r() - 0.5) * 0.7) / m, a = lerp(o.a0, o.a1, u), sp = o.sp * (0.62 + 0.5 * r()) * (1 - 0.25 * Math.abs(u - 0.5) * 2);
    return tongue({ g: 24, drag: 1.7, brk: 0.12, life: 0.85, tip: 0.24, wob: 0.5, dur: 0.16, ...o, p: o.p, v: V(Math.sin(a) * sp, Math.cos(a) * sp, lerp(o.z[0], o.z[1], r())), t0: o.t0 + r() * 0.03, r: o.r * (0.7 + 0.6 * r()) }, r); });
  const rim = F.map(() => r()), hole = F.map(() => knots(r, n)), P = F.map(() => [...Array(n + 1)].map(() => V()));
  return (f, t, floor = -99) => { const h = t - o.t0; if (h < 0) return;
    const R = F.map((q, j) => P[j].map((v, i) => { q.at(i / n, t, v); return q.rad(i / n, t); }));
    for (let j = 0; j < m; j++) for (let i = 1; i <= n; i++) { const a = P[j][i - 1], b = P[j][i]; if (R[j][i] < 0.012 || b.y < floor || a.y < floor) continue;
      if (R[j][i - 1] > 0.012) f.put(a, b, R[j][i - 1], R[j][i], o.heat || 0); else f.drop(b, R[j][i], o.heat || 0); }
    const open = smooth(seg(h, 0.05, o.tear || 0.42));
    for (let j = 0; j < m - 1; j++) for (let i = 1; i <= n; i++) { const s = i / n, lim = lerp(0.98, 0.15, open) + (rim[j] - 0.5) * 0.3; if (s > lim || hole[j](s) * 0.5 + 0.5 < open * 1.15 - 0.2) continue;
      if (F[j].age(s, t) <= 0 || F[j + 1].age(s, t) <= 0) continue; const a = P[j][i], b = P[j + 1][i]; if (a.y < floor || b.y < floor) continue;
      const q = Math.max(a.distanceTo(P[j][i - 1]), b.distanceTo(P[j + 1][i - 1])) * 0.9 + 0.05; if (q < 0.9) f.put(a, b, q, q, (o.heat || 0)); } };
}

/** Plama na szkle: x, y, s w pikselach pola gry; dir – kąt, z którego przyleciała (rad, 0 = w prawo). Zwraca (gob, S, t). */
export function splat({ x, y, s, t: t0, dir = 0, run = 120, drips = 3 }, r) {
  const R = (a, b) => lerp(a, b, r()), C = Math.cos(dir), D = Math.sin(dir), rot = (u, v) => [u * C - v * D, u * D + v * C];
  const core = [...Array(9)].map((_, i) => [...rot(R(-0.7, 0.95) * (i ? 1 : 0), R(-0.55, 0.55) * (i ? 1 : 0)), i ? R(0.25, 0.62) : 0.8]);
  const spike = [...Array(15)].map(() => { const a = R(-3.14, 3.14), long = 0.6 + 0.9 * Math.max(0, Math.cos(a)), l = long * R(0.8, 1.9); return { a: rot(Math.cos(a) * 0.3, Math.sin(a) * 0.3), b: rot(Math.cos(a) * l, Math.sin(a) * l), w: R(0.07, 0.3), e: r() < 0.6 ? R(0.04, 0.13) : 0 }; });
  const sat = [...Array(22)].map(() => { const a = R(-3.14, 3.14), l = R(0.9, 2.1) * (1 + 0.7 * Math.max(0, Math.cos(a))); return [...rot(Math.cos(a) * l, Math.sin(a) * l), 0.02 + 0.11 * r() ** 3]; });
  const dr = [...Array(drips)].map(() => ({ x: R(-0.6, 0.6), y: R(0, 0.35), l: run * R(0.35, 1.25), w: R(0.07, 0.17), d: R(0, 0.35), k: knots(r, 5), v: R(0.5, 1.1) }));
  return (gob, S, t, z = 9) => { const a = t - t0; if (a < 0) return; const k = 0.45 + 0.55 * outC(clamp(a / 0.08)), W = s / 100 * z / 17.66, P = (u, v) => S.lens(x + u, y + v, z);
    for (const c of core) gob.drop(P(c[0] * s * k, c[1] * s * k), c[2] * W * 1.25 * k);
    for (const q of spike) { gob.put(P(q.a[0] * s * k, q.a[1] * s * k), P(q.b[0] * s * k, q.b[1] * s * k), q.w * W * 1.6, q.w * W * 0.35); if (q.e) gob.drop(P(q.b[0] * s * k * 1.05, q.b[1] * s * k * 1.05), q.e * W * 1.4); }
    for (const c of sat) gob.drop(P(c[0] * s * k, c[1] * s * k), c[2] * W * 1.4);
    for (const q of dr) { const l = q.l * outC(clamp((a - 0.12 - q.d) * q.v / 1.3)); if (l < 2) continue; const n = 7, pt = (i) => P(q.x * s + q.k(i / n) * s * 0.07, q.y * s + l * i / n);
      for (let i = 0; i < n; i++) gob.put(pt(i), pt(i + 1), q.w * W * lerp(1.7, 0.75, i / n), q.w * W * lerp(1.7, 0.75, (i + 1) / n)); gob.drop(pt(n), q.w * W * 1.75); } };
}
