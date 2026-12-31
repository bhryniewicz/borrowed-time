// Postać rzeźbiona funkcją odległości (SDF) → siatka (surface nets). Miękkie łączenia dają szatę zamiast „ludzika z walców”.
import * as THREE from 'three';

const V = (x, y, z) => [x, y, z], hyp = Math.hypot, cl = (v, a, b) => Math.min(b, Math.max(a, v)), mix = (a, b, t) => a + (b - a) * t;
export const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
export const smax = (a, b, k) => -smin(-a, -b, k);
/** kapsuła o zmiennym promieniu a→b */
export const limb = (p, a, b, r1, r2) => { const x = b[0] - a[0], y = b[1] - a[1], z = b[2] - a[2], t = cl(((p[0] - a[0]) * x + (p[1] - a[1]) * y + (p[2] - a[2]) * z) / (x * x + y * y + z * z), 0, 1); return hyp(p[0] - a[0] - x * t, p[1] - a[1] - y * t, p[2] - a[2] - z * t) - mix(r1, r2, t); };
export const ell = (p, c, r) => { const x = (p[0] - c[0]) / r[0], y = (p[1] - c[1]) / r[1], z = (p[2] - c[2]) / r[2], k = hyp(x, y, z); return (k - 1) * Math.min(r[0], r[1], r[2]) * (k > 1 ? 1 : 1); };
export const rot = (p, c, yaw, pitch, roll = 0) => { // p w układzie głowy (środek c)
  let x = p[0] - c[0], y = p[1] - c[1], z = p[2] - c[2], s, k, t;
  s = Math.sin(-roll); k = Math.cos(-roll); t = x * k - y * s; y = x * s + y * k; x = t;
  s = Math.sin(-yaw); k = Math.cos(-yaw); t = x * k + z * s; z = -x * s + z * k; x = t;
  s = Math.sin(-pitch); k = Math.cos(-pitch); t = y * k - z * s; z = y * s + z * k; y = t; return [x, y, z]; };

/** kaptur: zwraca [odległość, barwa]; ostry czubek, brzeg jaśniejszy, w środku czerń */
export function hood(p, c, yaw, pitch, roll, k = 1) {
  const q = rot(p, c, yaw, pitch, roll).map((v) => v / k);
  let d = ell(q, V(0, 0, 0), [0.78, 0.86, 0.86]);
  d = smin(d, limb(q, V(0, 0.45, -0.1), V(-0.1, 1.02, -0.5), 0.46, 0.13), 0.5);       // czubek
  d = smin(d, limb(q, V(0, -0.4, -0.15), V(0, -1.05, -0.3), 0.74, 1.0), 0.5);    // opada na barki
  d = smin(d, limb(q, V(0, 0.55, 0.45), V(0, 0.3, 0.72), 0.26, 0.2), 0.3);        // daszek nad twarzą
  // otwór: migdał (przecięcie dwóch kół) wycięty wzdłuż osi twarzy
  const ox = Math.abs(q[0]) + 0.3, oy = q[1] + 0.16, open = Math.max(hyp(ox, oy * (oy > 0 ? 0.92 : 1.0)) - 0.78, 0.12 - q[2]);
  const cut = smax(d, -open, 0.05), inside = open < 0.06 && q[2] > -0.1 && cut > d - 0.001 + 0.02;
  return [cut * k, open < 0.14 ? 1.55 : 1.0, inside];
}

/** surface nets: f(p) → [d, jasność] ; zwraca geometrię z atrybutem tint */
export function mesh(f, lo, hi, h) {
  const N = [0, 1, 2].map((i) => Math.ceil((hi[i] - lo[i]) / h) + 1), [X, Y, Z] = N, D = new Float32Array(X * Y * Z), id = (x, y, z) => x + X * (y + Y * z);
  for (let z = 0; z < Z; z++) for (let y = 0; y < Y; y++) for (let x = 0; x < X; x++) D[id(x, y, z)] = f([lo[0] + x * h, lo[1] + y * h, lo[2] + z * h])[0];
  const I = new Int32Array(X * Y * Z).fill(-1), pos = [], ix = [];
  for (let z = 0; z < Z - 1; z++) for (let y = 0; y < Y - 1; y++) for (let x = 0; x < X - 1; x++) {
    let n = 0, a = 0, b = 0, c = 0; const v = [];
    for (let k = 0; k < 8; k++) v.push(D[id(x + (k & 1), y + ((k >> 1) & 1), z + (k >> 2))]);
    for (let k = 0; k < 8; k++) for (const m of [1, 2, 4]) if (!(k & m) && v[k] < 0 !== v[k | m] < 0) { const t = v[k] / (v[k] - v[k | m]); a += (k & 1) + (m === 1 ? t : 0); b += ((k >> 1) & 1) + (m === 2 ? t : 0); c += (k >> 2) + (m === 4 ? t : 0); n++; }
    if (n) { I[id(x, y, z)] = pos.length / 3; pos.push(lo[0] + (x + a / n) * h, lo[1] + (y + b / n) * h, lo[2] + (z + c / n) * h); }
  }
  const quad = (a, b, c, d, s) => { if (a < 0 || b < 0 || c < 0 || d < 0) return; s ? ix.push(a, b, c, a, c, d) : ix.push(a, c, b, a, d, c); };
  for (let z = 1; z < Z - 1; z++) for (let y = 1; y < Y - 1; y++) for (let x = 1; x < X - 1; x++) {
    const d = D[id(x, y, z)] < 0;
    if (d !== D[id(x + 1, y, z)] < 0) quad(I[id(x, y - 1, z - 1)], I[id(x, y, z - 1)], I[id(x, y, z)], I[id(x, y - 1, z)], d);
    if (d !== D[id(x, y + 1, z)] < 0) quad(I[id(x - 1, y, z - 1)], I[id(x - 1, y, z)], I[id(x, y, z)], I[id(x, y, z - 1)], d);
    if (d !== D[id(x, y, z + 1)] < 0) quad(I[id(x - 1, y - 1, z)], I[id(x, y - 1, z)], I[id(x, y, z)], I[id(x - 1, y, z)], d);
  }
  const g = new THREE.BufferGeometry(), t = new Float32Array(pos.length);
  for (let i = 0; i < pos.length; i += 3) { const m = f([pos[i], pos[i + 1], pos[i + 2]])[1]; t[i] = t[i + 1] = t[i + 2] = m; }
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(pos), 3)); g.setAttribute('tint', new THREE.BufferAttribute(t, 3)); g.setIndex(ix); g.computeVertexNormals();
  return g;
}

/** Urzędnik: siedzi za biurkiem (y = 0 blat), lewa ręka na papierze, prawa trzyma wielką pieczęć */
export function clerk() {
  const L = [V(-0.8, 1.3, 0), V(-1.75, 0.42, 0.55), V(-0.62, 0.2, 1.55)], R = [V(0.8, 1.25, 0), V(1.62, 0.42, 0.35), V(2.42, 1.5, 0.95)];
  const head = V(0.24, 2.5, 0.55);
  return mesh((p) => {
    const [x, y, z] = p, fold = 0.035 * Math.sin(x * 9 + Math.sin(y * 2.3) * 1.6) * cl(1.5 - y, 0, 1);
    let d = smin(limb(p, V(0, -0.6, -0.1), V(0, 1.45, -0.1), 1.35, 0.85), ell(p, V(0, 1.55, -0.3), [1.2, 0.72, 0.85]), 0.35) + fold, m = 0.92;
    const sl = (A, w) => { const cuff = limb(p, A[1], A[2], 0.42, w), up = limb(p, A[0], A[1], 0.48, 0.44); return smin(up, cuff, 0.2) + 0.03 * Math.sin(y * 10 + x * 7 + z * 5); };
    // rękawy: rozszerzone przy dłoni, dolny brzeg zwisa
    let a = smin(sl(L, 0.4), limb(p, V(-1.5, 0.2, 0.7), V(-0.85, 0.12, 1.3), 0.3, 0.32), 0.2);
    a = Math.min(a, smin(sl(R, 0.27), limb([x, y, (z - 0.65) * 1.7 + 0.65], V(2.22, 1.15, 0.8), V(1.82, 0.22, 0.6), 0.22, 0.42) * 0.7, 0.2));
    if (a < d) m = 1.0; d = smin(d, a, 0.12);
    // pelerynka: płaszcz na barkach z ostrym przodem
    const an = Math.atan2(x, z + 0.4), edge = 0.78 - 0.62 * Math.max(0, 1 - Math.abs(x - 0.12) * 1.1) + 0.07 * Math.sin(an * 9) - 0.04 * Math.abs(x);
    const dy = cl(2.15 - y, 0, 2.2), rad = 0.72 + 1.3 * Math.pow(dy / 1.2, 0.56), flare = (0.035 + 0.05 * cl(dy - 0.5, 0, 1)) * Math.sin(an * 11 + Math.sin(y * 3)); // fałdy głębsze u dołu
    let c = smax((hyp(x, (z + 0.12) * 1.45) - rad - flare) * 0.62, y - 2.3, 0.3);
    c = smax(c, edge - y, 0.06); if (c < d) m = y < edge + 0.16 ? 1.5 : 1.2; d = Math.min(d, c);
    const [h, hm, dark] = hood(p, head, 0.5, 0.3, -0.13, 1.0); if (h < d) m = hm; d = smin(d, h, 0.08); if (dark) { m = 0.35; }
    // dłonie: pięść na uchwycie pieczęci i płaska dłoń na papierze
    const h2 = V(x - 0.24, y - 0.3, z);
    let g = limb(h2, V(2.25, 1.38, 1.05), V(2.5, 1.5, 1.2), 0.17, 0.2);
    for (let i = 0; i < 4; i++) g = smin(g, limb(h2, V(2.32, 1.72 - i * 0.135, 1.42), V(2.62, 1.7 - i * 0.135, 1.36), 0.078, 0.072), 0.03);
    g = smin(g, limb(h2, V(2.3, 1.62, 1.2), V(2.6, 1.76, 1.34), 0.09, 0.09), 0.05);
    let e = limb(p, V(-0.75, 0.2, 1.5), V(-0.35, 0.14, 1.75), 0.18, 0.15);
    for (let i = 0; i < 4; i++) e = smin(e, limb(p, V(-0.35, 0.13, 1.65 + i * 0.1), V(0.02 - i * 0.05, 0.06, 1.72 + i * 0.13), 0.07, 0.055), 0.04);
    g = Math.min(g, e); if (g < d) m = 1.4; d = Math.min(d, g);
    return [d, m];
  }, [-2.6, -0.5, -1.6], [3.0, 4.1, 2.3], 0.035);
}
