// Postacie i sprzęt intra – własne projekty. Pracownik firmy: długi ciemny płaszcz z kapturem, skórzany fartuch, rękawice; w kapturze sam mrok.
// Demon: unoszący się, rogaty, z postrzępionym dołem. Jednostka = metr; +z = przód; stopy na y = 0.
import { THREE, solid, group, mat, mesh, ell, cap, chain, smin, smax, ss, mix, clamp, len, lathe, cyl, hoop, tube, box } from '/kit.js';
const S = 0.016, neg = (d) => -d;
const COAT = '#8b84a8', GLOVE = '#6d5a5c', BOOT = '#4a4656', APRON = '#7d4a4c';
const IRON = '#8f92a6', IRON2 = '#686a80', DARK = '#4d4c60';
/** p: step −1…1 (krok), armL / armR [łokieć, dłoń], hunch – pochylenie głowy, pack – plecak ze zbiornikiem. */
export function worker(to, p) {
  const g = group(to), st = p.step ?? 0, hu = p.hunch ?? 0, arms = [[p.armR, -1], [p.armL, 1]];
  const body = (x, y, z) => {
    const lo = clamp((1.05 - y) / 0.95), zz = z - st * 0.10 * lo * Math.sign(x || 1) * ss(0, 0.12, Math.abs(x)), a = Math.atan2(x, zz), px = x / (1.08 + 0.1 * lo), pz = zz / (0.84 + 0.14 * lo);
    const r = y < 1.02 ? mix(0.37, 0.205, ss(0.05, 1.02, y)) : mix(0.205, 0.25, ss(1.02, 1.36, y));
    let d = (len(px, pz) - r - 0.026 * lo * Math.sin(a * 8 + 0.8 * Math.sin(y * 3)) - 0.012 * lo * Math.sin(a * 13 + 2)) * 0.8;
    d = smax(d, 0.10 + 0.02 * Math.sin(a * 5) - y, 0.03); d = smax(d, y - 1.42, 0.08);
    d = smin(d, ell(x, y, z, [0, 1.41, -0.01], [0.33, 0.15, 0.20]), 0.10);
    for (const [q, s] of arms) { const sh = [s * 0.29, 1.43, 0]; d = smin(d, cap(x, y, z, sh, q[0], 0.095, 0.085), 0.06); const k = 0.80, e = q[0].map((v, i) => mix(v, q[1][i], k)); d = smin(d, cap(x, y, z, q[0], e, 0.078, 0.105), 0.04); }
    return d;
  };
  const H = [0, 1.69 - hu * 0.05, 0.02 + hu * 0.10];
  const hood = (x, y, z) => {
    let d = ell(x, y, z, H, [0.172, 0.200, 0.195]); d = smin(d, cap(x, y, z, [0, H[1] + 0.13, H[2] + 0.02], [0, H[1] + 0.17, H[2] - 0.25], 0.085, 0.012), 0.11); d = smin(d, cap(x, y, z, [0, H[1] + 0.13, H[2] + 0.02], [0, H[1] + 0.145, H[2] + 0.20], 0.075, 0.020), 0.07);
    d += 0.006 * Math.sin(y * 42 + Math.abs(x) * 30) * ss(0.0, 0.15, H[2] + 0.06 - z);
    const c = (len(x / 1.15, (z - 0.01) / 0.95) - mix(0.27, 0.13, ss(1.36, 1.62, y)) - 0.01 * Math.sin(Math.atan2(x, z) * 7)) * 0.8; d = smin(d, smax(smax(c, 1.37 - y, 0.02), y - 1.62, 0.03), 0.06);
    const nar = 1 + 1.1 * ss(H[1] - 0.06, H[1] + 0.13, y); return smax(d, neg(ell(x * nar, y, z, [0, H[1] - 0.045, H[2] + 0.17], [0.118, 0.170, 0.17])), 0.03);
  };
  const lo = [-0.95, -0.02, -0.75], hi = [0.95, 2.1, 1.05], m = (f, a = lo, b = hi) => mesh(f, a, b, S);
  solid(g, m(body), mat(COAT, { rim: 0.9 })); solid(g, m(hood, [-0.45, 1.2, -0.5], [0.45, 2.1, 0.5]), mat(COAT, { rim: 0.9 }));
  solid(g, m((x, y, z) => ell(x, y, z, [0, H[1] - 0.02, H[2] + 0.03], [0.13, 0.160, 0.115]), [-0.3, 1.3, -0.3], [0.3, 2, 0.45]), mat('#08070a', { rim: 0 }), [0, 0, 0], false);
  // fartuch firmy: druga skóra na przodzie płaszcza, z paskiem
  solid(g, m((x, y, z) => smax(smax(smax(body(x, y, z) - 0.018, Math.abs(x) - mix(0.235, 0.15, ss(0.5, 1.35, y)), 0.03), 0.30 - y, 0.03), smax(y - 1.34, 0.03 - z, 0.02), 0.03), [-0.4, 0.2, -0.05], [0.4, 1.5, 0.6]), mat(APRON, { rim: 0.5 }));
  solid(g, m((x, y, z) => smax(body(x, y, z) - 0.030, Math.abs(y - 1.0) - 0.032, 0.02), [-0.42, 0.9, -0.4], [0.42, 1.1, 0.45]), mat(DARK));
  for (const s of [-1, 1]) solid(g, m((x, y, z) => smax(smin(cap(x, y, z, [s * 0.13, 0.07, s * st * 0.20 - 0.02], [s * 0.15, 0.06, s * st * 0.20 + 0.15], 0.075, 0.07), cap(x, y, z, [s * 0.13, 0.08, s * st * 0.20 - 0.02], [s * 0.13, 0.35, s * st * 0.1], 0.07, 0.08), 0.05), 0.0 - y, 0.01), [-0.35, -0.03, -0.45], [0.35, 0.45, 0.55]), mat(BOOT));
  for (const [q, s] of arms) { const [e, h] = q, v = new THREE.Vector3(...h).sub(new THREE.Vector3(...e)).normalize(), t = [h[0] + v.x * 0.06, h[1] + v.y * 0.06, h[2] + v.z * 0.06], w = e.map((c, i) => mix(c, h[i], 0.74));
    solid(g, m((x, y, z) => { let d = smin(cap(x, y, z, w, h, 0.055, 0.05), ell(x, y, z, t, [0.068, 0.068, 0.072]), 0.04); return smin(d, cap(x, y, z, [h[0] - s * 0.05, h[1] + 0.02, h[2] + 0.02], [t[0] - s * 0.075, t[1] + 0.06, t[2] + 0.03], 0.026, 0.022), 0.02); }, h.map((c) => c - 0.3), h.map((c) => c + 0.3)), mat(GLOVE)); }
  if (p.pack) pack(g, p.packLight ?? 1);
  return g;
}
function pack(g, lit) {
  const b = group(g, [0, 1.20, -0.34]);
  solid(b, lathe([[0.0, -0.33], [0.13, -0.32], [0.175, -0.25], [0.175, 0.25], [0.13, 0.33], [0.05, 0.36], [0, 0.36]]), mat(IRON2)); for (const y of [-0.2, 0.2]) solid(b, hoop(0.178, 0.024), mat(DARK), [0, y, 0]);
  solid(b, box(0.13, 0.24, 0.05, 0.02), mat('#71b071', { emit: lit }), [0, 0.0, -0.165]); solid(b, cyl(0.045, 0.12), mat(IRON), [0, 0.40, 0]);
  for (const s of [-1, 1]) solid(g, tube([[s * 0.17, 1.02, -0.22], [s * 0.215, 1.42, -0.18], [s * 0.215, 1.545, 0.0], [s * 0.20, 1.40, 0.19], [s * 0.17, 1.12, 0.21]], 0.025), mat(DARK));
}
/** Ssawka: lejek wzdłuż +z, wlot w (0, 0, 0.95), chwyty w (0, −0.17, 0) i (0, −0.05, 0.36); rura wychodzi z (0, 0, −0.42). */
export function vacuum(to) {
  const g = group(to), a = group(g); a.rotation.x = Math.PI / 2;
  solid(a, lathe([[0.11, 0.30], [0.12, 0.42], [0.15, 0.58], [0.21, 0.76], [0.31, 0.95]]), mat(IRON2, { two: true }));
  solid(a, lathe([[0.02, 0.50], [0.12, 0.60], [0.19, 0.76], [0.29, 0.95]]), mat('#14121a', { two: true, rim: 0 }), [0, 0, 0], false);
  solid(a, hoop(0.305, 0.034), mat(DARK), [0, 0.95, 0]); solid(a, hoop(0.215, 0.022), mat(DARK), [0, 0.74, 0]); solid(a, hoop(0.155, 0.020), mat(DARK), [0, 0.57, 0]);
  solid(a, lathe([[0, -0.34], [0.10, -0.34], [0.155, -0.26], [0.17, -0.05], [0.165, 0.14], [0.13, 0.30], [0, 0.31]]), mat(IRON)); solid(a, hoop(0.172, 0.026), mat(DARK), [0, -0.16, 0]); solid(a, hoop(0.172, 0.026), mat(DARK), [0, 0.12, 0]);
  solid(a, cyl(0.065, 0.14), mat(DARK), [0, -0.40, 0]);
  const gr = solid(g, box(0.07, 0.24, 0.09, 0.025), mat('#4b3a3c'), [0, -0.24, -0.04]); gr.rotation.x = -0.25;
  solid(g, box(0.07, 0.10, 0.17, 0.02), mat(DARK), [0.0, 0.18, -0.02]); solid(g, new THREE.SphereGeometry(0.035, 20, 14), mat('#ef3a2a', { emit: 1 }), [0, 0.24, -0.02]);
  return g;
}
/** Kapsuła na demona, środek szkła w (0, 0, 0), promień szkła r = 0.30, wysokość całości ok. 1.15. Osobno: tył, przód, pokrywa. lid – kąt otwarcia. */
export function capsule(to, o = {}) {
  const g = group(to), back = group(g), front = group(g), lid = group(g, [0.34, 0.36, 0]), M = mat(IRON), M2 = mat(IRON2), B = mat(o.trim ?? '#a08550');
  solid(front, lathe([[0, -0.60], [0.20, -0.60], [0.27, -0.56], [0.335, -0.46], [0.345, -0.36], [0.30, -0.345]]), M2); solid(front, hoop(0.335, 0.040), B, [0, -0.36, 0]); solid(front, lathe([[0, -0.68], [0.15, -0.68], [0.17, -0.64], [0.16, -0.58]]), B);
  solid(front, hoop(0.325, 0.024), B, [0, 0.33, 0]);
  for (const [a, w] of [[1.15, front], [-1.15, front], [2.5, back], [-2.5, back]]) solid(w, cyl(0.021, 0.70), M, [Math.sin(a) * 0.335, -0.01, Math.cos(a) * 0.335]);
  solid(back, lathe([[0.298, -0.36], [0.298, 0.33]], 64, false), mat(o.inside ?? '#2f5236', { back: true, rim: 0, emit: o.insideEmit ?? 0.8 }), [0, 0, 0], false);
  const L = group(lid, [-0.34, 0, 0]); solid(L, lathe([[0, 0.34], [0.12, 0.33], [0.24, 0.26], [0.315, 0.14], [0.335, 0.03], [0.30, 0.0], [0, 0.0]]), M); solid(L, hoop(0.335, 0.040), B, [0, 0.025, 0]);
  solid(L, lathe([[0, 0.43], [0.04, 0.42], [0.05, 0.38], [0.035, 0.34], [0.06, 0.32]]), B); solid(front, box(0.08, 0.14, 0.12, 0.02), M2, [0.37, 0.33, 0]);
  lid.rotation.z = -(o.lid ?? 0); return { g, back, front, lid };
}
/** Demon. arms: [[łokieć, dłoń, kierunek szponów], …] prawa (−x), lewa (+x). Zwraca grupy body, armR, armL, face (oczy i paszcza). */
export function demon(to, o = {}) {
  const g = group(to), body = group(g), face = group(g), skin = mat(o.skin ?? '#4f4560', { rim: 2.6, grain: 0.3, gs: 4 }), horn = mat('#8a6f72', { rim: 2.0 }), K = o.s ?? 0.024;
  const HY = 2.36, HZ = 0.42, tilt = o.tilt ?? 0;
  const bf = (x, y, z) => {
    const ax = Math.abs(x); let d = ell(ax, y, z, [0, 1.98, 0], [0.66, 0.44, 0.42]); d = smin(d, ell(ax, y, z, [0.66, 2.26, -0.05], [0.38, 0.32, 0.34]), 0.2); d = smin(d, ell(ax, y, z, [0.18, 2.44, -0.14], [0.44, 0.26, 0.30]), 0.2);
    const sw = 0.10 * Math.sin(y * 3.2), a = Math.atan2(x - sw, z), lo = clamp((1.75 - y) / 1.65), r = mix(0.33, 0.74, lo ** 1.2) + 0.05 * lo * Math.sin(a * 9 + y * 3), tooth = Math.abs(((a * 9 / 6.283 + 20 + 0.12 * Math.sin(y * 5)) % 1) - 0.5) * 2;
    let c = (len(x - sw, z * 1.35) - r) * 0.6; c = smax(c, (0.02 + 1.05 * (1 - tooth) ** 1.5 * (0.70 + 0.30 * Math.sin(a * 3 + 1)) + 0.22 * Math.max(0, Math.sin(a * 2 + 0.6)) - y) * 0.34, 0.06); c = smax(c, y - 1.9, 0.2); d = smin(d, c, 0.15);
    for (const [q, w] of [[[0.42, 2.58, -0.12], [0.50, 3.00, -0.30]], [[0.70, 2.46, -0.08], [0.88, 2.88, -0.24]], [[0.92, 2.34, -0.05], [1.20, 2.64, -0.16]]]) d = smin(d, cap(ax, y, z, q, w, 0.085, 0.020), 0.05);
    d = smin(d, ell(ax, y, z, [0, HY, HZ], [0.225, 0.27, 0.25]), 0.12); d = smin(d, cap(ax, y, z, [0, HY - 0.12, HZ + 0.10], [0, HY - 0.34, HZ + 0.17], 0.15, 0.05), 0.08);
    d = smin(d, cap(ax, y, z, [0.02, HY + 0.13, HZ + 0.20], [0.20, HY + 0.17, HZ + 0.13], 0.05, 0.05), 0.05); return smin(d, cap(ax, y, z, [0.18, HY + 0.02, HZ], [0.42, HY + 0.10, HZ - 0.06], 0.07, 0.022), 0.04);
  };
  solid(body, mesh(bf, [-1.3, -0.1, -0.95], [1.3, 3.1, 1.0], K), skin);
  solid(body, mesh((x, y, z) => chain(Math.abs(x), y, z, [[0.13, HY + 0.18, HZ], [0.40, HY + 0.26, HZ - 0.04], [0.64, HY + 0.44, HZ - 0.02], [0.70, HY + 0.74, HZ + 0.06], [0.52, HY + 1.06, HZ + 0.18]], [0.11, 0.115, 0.095, 0.060, 0.018], 0.05), [-0.95, 2.35, 0.1], [0.95, 3.6, 0.85], 0.018), horn);
  const arm = (q, s) => { const gr = group(g), [e, h, v] = q, sh = [s * 0.74, 2.22, 0];
    solid(gr, mesh((x, y, z) => { let d = smin(ell(x, y, z, sh, [0.31, 0.29, 0.29]), smin(cap(x, y, z, sh, e, 0.22, 0.125), smin(cap(x, y, z, e, h, 0.175, 0.085), cap(x, y, z, e, [e[0] + s * 0.16, e[1] - 0.22, e[2] - 0.12], 0.10, 0.022), 0.05), 0.07), 0.1); return smin(d, ell(x, y, z, h, [0.13, 0.13, 0.12]), 0.06); }, [0, 1, 2].map((i) => Math.min(sh[i], e[i], h[i]) - 0.42), [0, 1, 2].map((i) => Math.max(sh[i], e[i], h[i]) + 0.42), K), skin);
    const V = new THREE.Vector3(...v).normalize(), side = new THREE.Vector3().crossVectors(V, new THREE.Vector3(0, 0, 1)).normalize();
    for (let i = 0; i < 4; i++) { const k = i - 1.5, p = (u, w, b = 0) => [h[0] + V.x * u + side.x * w, h[1] + V.y * u + side.y * w, h[2] + V.z * u + b + 0.02], L = 0.56 - 0.06 * Math.abs(k);
      const P = [p(0.04, k * 0.05), p(0.24, k * 0.155, 0.08), p(L, k * 0.15, -0.02)], c = P.map((q2) => q2); solid(gr, mesh((x, y, z) => chain(x, y, z, c, [0.055, 0.042, 0.012], 0.03), [Math.min(...c.map((q3) => q3[0])) - 0.1, Math.min(...c.map((q3) => q3[1])) - 0.1, Math.min(...c.map((q3) => q3[2])) - 0.1], [Math.max(...c.map((q3) => q3[0])) + 0.1, Math.max(...c.map((q3) => q3[1])) + 0.1, Math.max(...c.map((q3) => q3[2])) + 0.1], 0.016), horn); }
    return gr; };
  const armR = arm(o.arms[0], -1), armL = arm(o.arms[1], 1);
  const eye = (k, col, z) => { for (const s of [-1, 1]) { const sh = new THREE.Shape(); sh.moveTo(-0.085 * k, -0.018 * k); sh.quadraticCurveTo(0.0, 0.020 * k, 0.095 * k, 0.062 * k); sh.quadraticCurveTo(0.075 * k, -0.045 * k, 0.0, -0.058 * k); sh.quadraticCurveTo(-0.055 * k, -0.055 * k, -0.085 * k, -0.018 * k); const q = new THREE.Mesh(new THREE.ShapeGeometry(sh, 16), mat(col, { emit: 1, two: true })); q.position.set(s * 0.108, HY + 0.03, HZ + 0.262 + z); q.rotation.y = s * 0.25; q.scale.x = s; face.add(q); } };
  eye(1.25, '#c22a17', 0); eye(1.0, '#ff9a4a', 0.006); eye(0.6, '#fff0cf', 0.012);
  if (o.maw) { const n = 9, sh = new THREE.Shape(), W = 0.165, hh = o.maw * 0.55; for (let i = 0; i <= n; i++) { const u = i / n * 2 - 1, y = -0.02 * (1 - u * u) + (i % 2 ? -0.045 : 0.012) + 0.05 * u * u; i ? sh.lineTo(u * W, y) : sh.moveTo(u * W, y); }
    for (let i = n; i >= 0; i--) { const u = i / n * 2 - 1, y = -hh * (1 - u * u) - 0.02 + (i % 2 ? 0.012 : 0.05) * (1 - u * u) + 0.05 * u * u; sh.lineTo(u * W * 0.98, y); } sh.closePath(); const q = new THREE.Mesh(new THREE.ShapeGeometry(sh), mat('#e0331c', { emit: 1, two: true })); q.position.set(0, HY - 0.12, HZ + 0.285); face.add(q); }
  return { g, body, armR, armL, face };
}
/** Krzesło, siedzisko na y = 0.46. */
export function chair(to, broken = false) {
  const g = group(to), W = mat('#7a5f5a'), W2 = mat('#634c4c');
  solid(g, box(0.46, 0.05, 0.44, 0.018), W, [0, 0.46, 0]); for (const [x, z] of [[-1, 1], [1, 1], [-1, -1], [1, -1]]) { if (broken && x > 0 && z > 0) continue; solid(g, cyl(0.022, z < 0 ? 1.02 : 0.45, 0.028), W2, [x * 0.19, z < 0 ? 0.51 : 0.225, z * 0.18]); }
  for (const y of [0.68, 0.82, 0.96]) solid(g, box(0.42, y > 0.9 ? 0.10 : 0.05, 0.03, 0.012), W, [0, y, -0.18]); solid(g, cyl(0.014, 0.36), W2, [-0.19, 0.2, 0]).rotation.x = Math.PI / 2; return g;
}
export function table(to, w = 1.5) { const g = group(to), W = mat('#7a5f5a'), W2 = mat('#634c4c'); solid(g, box(w, 0.07, 0.8, 0.02), W, [0, 0.75, 0]); solid(g, box(w - 0.15, 0.10, 0.66, 0.015), W2, [0, 0.66, 0]); for (const x of [-1, 1]) for (const z of [-1, 1]) solid(g, cyl(0.03, 0.72, 0.05), W2, [x * (w / 2 - 0.12), 0.36, z * 0.3]); return g; }
