// Klocki archiwum (regały za kratą, kartoteki, poczta pneumatyczna, lampy biurowe, szyny, wózek, biurko) – dodatek do kit.js.
// Materiały z MATS mają tu inne barwy (archiwum.json): zielen = stal szafek, rura = rury poczty, wegiel/zawor/stopnie = segregatory,
// drewno = tektura i blat, zar = klosz lampki.
import * as K from './kit.js';
const { V, T, rect } = K;

/** Prostokątna wnęka w murze: zwraca test do `holes`, stawia ościeże z ciosów. */
export function bay(x0, x1, y1, { t = 16, z = 10, d = 56 } = {}) {
  for (let x = x0 - t; x < x1 + t - 4;) { const w = Math.min(K.rnd(60, 92), x1 + t - x); K.face(K.chip(rect(x + 1.5, y1, x + w - 1.5, y1 + 20), 4, 0.1), z - d, z + K.rnd(0, 3), 'ciosy', 4); x += w; }
  for (const [a, b] of [[x0 - t, x0], [x1, x1 + t]]) for (let y = 0; y < y1 - 2;) { const h = Math.min(K.rnd(36, 50), y1 - y); K.face(K.chip(rect(a, y + 1.5, b, y + h - 1.5), 3, 0.1), z - d, z + K.rnd(-1, 2), 'ciosy', 3.5); y += h; }
  return (X, Y) => X > x0 - 4 && X < x1 + 4 && Y < y1 + 4;
}
/** Rząd segregatorów od x0 do x1 na półce y; część przechylona, część z etykietą i otworem na palec. */
export function binders(x0, x1, y, h, z0, z1) {
  let run = 0, mat = 'wegiel';
  for (let x = x0; x < x1 - 9;) {
    if (run-- <= 0) { run = Math.floor(K.rnd(2, 6)); const q = K.rnd(); mat = q < 0.44 ? 'wegiel' : q < 0.8 ? 'stopnie' : q < 0.9 ? 'zawor' : 'drewno'; if (K.rnd() < 0.16) { x += K.rnd(10, 22); continue; } }
    const w = Math.min(K.rnd(11, 17), x1 - x), hh = h * K.rnd(0.84, 0.97), lean = run === 0 && K.rnd() < 0.3 ? K.rnd(0.05, 0.12) : 0;
    const m = K.box(x + 0.6, y, z0, x + w - 0.6, y + hh, z1 + K.rnd(-3, 2), mat, 1.6); if (lean) m.rotation.z = lean;
    if (!lean && w > 12) { K.box(x + 3, y + hh * 0.5, z1 - 2, x + w - 3, y + hh * 0.82, z1 + 2.8, 'papier', 0.4, { v: -0.4, cast: false }); K.rod(V(x + w / 2, y + hh * 0.2, z1 - 2), V(x + w / 2, y + hh * 0.2, z1 + 2.6), 2.5, 'czern', { v: 0, cast: false, seg: 12 }); }
    x += w;
  }
}
/** Regał we wnęce i krata przed nim: rama, pręty, skrzydło z kłódką. */
export function cage(x0, x1, y1, { rows = 3, z = 4, door = true } = {}) {
  const fr = K.group(), sh = (y1 - 10) / rows, M = (x0 + x1) / 2;
  K.plane(x1 - x0 + 30, y1 + 30, 'czern', { p: V(M, y1 / 2, -52), soft: true, cast: false });
  for (let r = 0; r <= rows; r++) K.box(x0, r * sh + 2, -50, x1, r * sh + 8, -12, 'zielen', 1.5, { v: 0 });
  for (const X of [x0 + 3, M, x1 - 3]) K.box(X - 3, 0, -50, X + 3, y1, -10, 'zielen', 1.5, { v: -0.3 });
  for (let r = 0; r < rows; r++) for (const [a, b] of [[x0 + 8, M - 5], [M + 5, x1 - 8]]) binders(a, b, r * sh + 8, sh - 10, -44, -16);
  const R = (a, b, r, v = 0) => K.rod(a, b, r, 'zelazo', { id: fr, v });
  const n = Math.round((x1 - x0) / 24);
  for (let i = 1; i < n; i++) { const X = x0 + (x1 - x0) * i / n; R(V(X, 0, z), V(X, y1, z), 1.9); }
  for (const y of [5, y1 * 0.52, y1 - 4]) K.box(x0 - 2, y - 4, z - 3, x1 + 2, y + 4, z + 5, 'zelazo', 1.5, { v: 0.3 });
  for (const X of [x0 + 2, x1 - 2, ...(door ? [M - 1] : [])]) K.box(X - 4, 0, z - 3, X + 4, y1, z + 6, 'zelazo', 1.5, { v: 0.3 });
  if (door) { K.box(M - 11, y1 * 0.52 - 12, z + 4, M + 9, y1 * 0.52 + 6, z + 13, 'mosiadz', 2.5, { v: 0 }); K.rod(V(M - 1, y1 * 0.52 - 5, z + 12), V(M - 1, y1 * 0.52 - 5, z + 14), 2.6, 'czern', { v: 0 }); }
}
/** Kartoteka: szafa z szufladami (uchwyt + karteczka), kilka wysuniętych z teczkami. */
export function drawers(x0, x1, y0, y1, z, { cols = 4, rows = 4, open = [] } = {}) {
  K.box(x0, y0, -10, x1, y1, z, 'zielen', 3, { v: -0.5 });
  K.box(x0 - 3, y1, -10, x1 + 3, y1 + 6, z + 4, 'zielen', 2, { v: 0.5 });
  K.box(x0 + 3, y0 - 10, -10, x1 - 3, y0, z - 5, 'zelazo', 1, { v: -0.6 });
  const w = (x1 - x0 - 6) / cols, h = (y1 - y0 - 6) / rows;
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) {
    const a = x0 + 3 + c * w + 2, b = a + w - 4, d = y0 + 3 + r * h + 2, e = d + h - 4, M = (a + b) / 2, out = open.find((o) => o[0] === c && o[1] === r)?.[2] || 0, Z = z + 5 + out;
    K.box(a, d, z - 4, b, out ? e - 7 : e, Z, 'zielen', 2, { v: K.rnd(-0.4, 0.8) });
    if (out) { K.box(a, d, Z - 5, b, e, Z, 'zielen', 2, { v: 0.6 }); for (let q = z + 5; q < Z - 7; q += 4.6) K.box(a + 4, d + 4, q, b - 4, e - 2 + K.rnd(-3, 3), q + 2.6, K.rnd() < 0.55 ? 'papier' : 'drewno', 0.3, { v: -0.5 }); }
    K.box(M - w * 0.2, d + h * 0.46, Z - 1, M + w * 0.2, d + h * 0.74, Z + 1.8, 'papier', 0.5, { v: -0.5, cast: false });
    K.box(M - w * 0.17, d + h * 0.16, Z - 1, M + w * 0.17, d + h * 0.27, Z + 6, 'zelazo', 1.5, { v: 0.5 });
  }
}
/** Lampa biurowa na pręcie: emaliowany klosz, żarówka pod spodem. */
export function pendant(x, y, z = 44, { r = 400, k = 1, hex = '#d0b67c', R = 30 } = {}) {
  K.rod(V(x, y + 22, z), V(x, y + 200, z), 2.6, 'zelazo', { v: 0 });
  const p = [[0, 24], [6, 24], [8, 16], [R * 0.62, 10], [R * 0.93, 0], [R, -5], [R * 0.94, -6], [0, 2]].map((q) => new T.Vector2(...q));
  K.add(new T.LatheGeometry(p, 36), 'zielen', { p: V(x, y, z), v: 0.6, cast: false });
  K.add(new T.CapsuleGeometry(10, 9, 8, 18), 'lampa', { p: V(x, y - 13, z), v: 0, cast: false });
  K.light(V(x, y - 14, z + 18), r, k, hex);
}
/** Stacja poczty pneumatycznej: rura z góry, głowica z klapą, półka z tubami. */
export function station(x, { top = 300, y = 62, z = 30 } = {}) {
  K.pipe([V(x, top, z), V(x, y + 40, z)], 10, 'rura', { fl: 62 });
  for (const q of [194, y + 48]) K.rod(V(x, q - 4, z), V(x, q + 4, z), 14.5, 'mosiadz', { v: 0 });
  K.box(x - 20, y, -4, x + 20, y + 44, z + 14, 'zelazo', 4, { v: 0.2 });
  K.box(x - 13, y + 8, z + 12, x + 13, y + 34, z + 17, 'mosiadz', 2.5, { v: 0 });
  K.rod(V(x - 9, y + 13, z + 19), V(x + 9, y + 13, z + 19), 2, 'zelazo', { v: 0.6 });
  K.box(x - 24, y - 26, -4, x + 24, y - 21, z + 12, 'zelazo', 1, { v: 0 });
  for (const q of [-13, 1, 14]) capsule(V(x + q, y - 20, z + 2), V(x + q, y - 3, z + 2), 5.5);
}
/** Tuba na pisma: mosiężne końce, tekturowy środek. */
export function capsule(a, b, r = 6) { const d = b.clone().sub(a), P = (t) => a.clone().addScaledVector(d, t); K.rod(a, b, r * 0.9, 'drewno', { v: 0 }); K.rod(P(0), P(0.24), r, 'mosiadz', { v: 0 }); K.rod(P(0.76), P(1), r, 'mosiadz', { v: 0 }); }

const ribbon = (L, w, off = 0) => { // pas szerokości w wzdłuż łamanej [x, z], przesunięty o off w bok
  const N = L.map((p, i) => { const a = L[Math.max(0, i - 1)], b = L[Math.min(L.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]); return [-(b[1] - a[1]) / l, (b[0] - a[0]) / l]; });
  const S = (k) => L.map((p, i) => [p[0] + N[i][0] * k, p[1] + N[i][1] * k]);
  return [...S(off - w / 2), ...S(off + w / 2).reverse()];
};
/** Szyny wózka wpuszczone w posadzkę: koryto, dwie szyny, płaskowniki co `step`. `L` – łamana [x, z]. */
export function rails(L, { gauge = 46, step = 74 } = {}) {
  K.flat(ribbon(L, gauge + 26), -6, 3.5, 'mur', 0.4, { v: 0.1 });
  const id = K.group(); let left = step * 0.6;
  for (let i = 0; i + 1 < L.length; i++) {
    const [a, b] = [L[i], L[i + 1]], l = Math.hypot(b[0] - a[0], b[1] - a[1]), u = [(b[0] - a[0]) / l, (b[1] - a[1]) / l];
    for (; left < l; left += step) { const c = [a[0] + u[0] * left, a[1] + u[1] * left]; K.flat(ribbon([[c[0] - u[0] * 6, c[1] - u[1] * 6], [c[0] + u[0] * 6, c[1] + u[1] * 6]], gauge + 18), 3, 5, 'zelazo', 0.5, { id, v: -0.6, cast: false }); }
    left -= l;
  }
  for (const s of [-1, 1]) { K.flat(ribbon(L, 8, s * gauge / 2), 3, 9, 'zelazo', 1.6, { id: K.group(), v: 0.4 }); K.flat(ribbon(L, 2.4, s * gauge / 2), 8.6, 9.6, 'stopnie', 0.3, { soft: true, v: 1, cast: false }); }
}
/** Łuk ćwiartki koła: środek, promień, kąty → punkty [x, z]. */
export const bend = (cx, cz, r, a, b, n = 14) => Array.from({ length: n + 1 }, (_, i) => { const t = a + (b - a) * i / n; return [cx + Math.cos(t) * r, cz + Math.sin(t) * r]; });
export function buffer(x, z, gauge = 46, s = 1) { // kozioł oporowy
  for (const q of [-1, 1]) K.box(x - 5, 0, z + q * gauge / 2 - 5, x + 5, 34, z + q * gauge / 2 + 5, 'zelazo', 1.5, { v: 0.2 });
  K.box(x - 7 - s * 4, 22, z - gauge / 2 - 12, x + 7 - s * 4, 38, z + gauge / 2 + 12, 'drewno', 2, { v: -0.3 });
}
/** Wózek aktowy na szynach z pudłami i segregatorami. */
export function cart(x, z, { w = 112, gauge = 46 } = {}) {
  const a = x - w / 2, b = x + w / 2, e = z - gauge / 2 - 7, f = z + gauge / 2 + 7;
  for (const X of [a + 20, b - 20]) for (const Z of [z - gauge / 2, z + gauge / 2]) { K.rod(V(X, 18, Z - 4), V(X, 18, Z + 4), 11, 'zelazo', { v: 0.2 }); K.rod(V(X, 18, Z + 4), V(X, 18, Z + 7), 4, 'mosiadz', { v: 0 }); }
  K.box(a, 24, e, b, 32, f, 'zelazo', 2, { v: 0 });
  carton(a + 6, 32, e + 5, 48, 34, 44); carton(a + 9, 66, e + 9, 42, 26, 36);
  binders(a + 58, b - 8, 32, 46, e + 8, f - 14);
  for (const X of [a + 3, b - 3]) for (const Z of [e + 3, f - 3]) K.rod(V(X, 30, Z), V(X, 84, Z), 2.6, 'zelazo', { v: 0 });
  for (const X of [a + 3, b - 3]) for (const y of [58, 84]) K.rod(V(X, y, e + 3), V(X, y, f - 3), 2.6, 'zelazo', { v: 0 });
  K.box(a, 32, f - 4, b, 42, f, 'zielen', 1.5, { v: 0.3 });
}
/** Pudło archiwalne z wiekiem i nalepką. */
export function carton(x, y, z, w, h, d) {
  K.box(x, y, z, x + w, y + h - 8, z + d, 'drewno', 1.5, { v: K.rnd(-0.6, 0.6) });
  K.box(x - 2, y + h - 10, z - 2, x + w + 2, y + h, z + d + 2, 'drewno', 1.5, { v: 0.5 });
  K.box(x + w * 0.28, y + h * 0.28, z + d - 1, x + w * 0.72, y + h * 0.58, z + d + 1, 'papier', 0.3, { v: -0.6, cast: false });
}
/** Biurko archiwisty: blat, szafki, lampka z kloszem, maszyna do pisania, stos akt. */
export function desk(x, z, { w = 148, d = 46, h = 56 } = {}) {
  const a = x - w / 2, b = x + w / 2;
  for (const [l, r] of [[a + 5, a + 46], [b - 46, b - 5]]) { K.box(l, 0, z, r, h, z + d - 5, 'zielen', 2, { v: -0.2 }); for (let i = 0; i < 2; i++) { K.box(l + 3, 5 + i * 25, z + d - 6, r - 3, 27 + i * 25, z + d - 2, 'zielen', 1.5, { v: 0.4 }); K.box(l + 14, 14 + i * 25, z + d - 3, r - 14, 18 + i * 25, z + d + 2, 'zelazo', 1, { v: 0.5 }); } }
  K.box(a + 46, 4, z, b - 46, h, z + 6, 'czern', 1, { v: 0 });
  K.box(a, h, z - 4, b, h + 6, z + d, 'drewno', 2, { v: 0.1 });
  const t = h + 6;
  for (let i = 0; i < 6; i++) { const m = K.box(-17, t + i * 4, -13, 17, t + 3.6 + i * 4, 13, i % 3 ? 'papier' : 'zawor', 0.5, { v: -0.5 }); m.position.x = b - 26; m.position.z += z + 22; m.rotation.y = K.rnd(-0.2, 0.2); }
  K.box(x - 24, t, z + 8, x + 24, t + 12, z + 38, 'zelazo', 3, { v: 0 }); K.box(x - 21, t + 11, z + 8, x + 21, t + 22, z + 22, 'zelazo', 3, { v: 0.4 }); // maszyna do pisania
  K.rod(V(x - 29, t + 24, z + 13), V(x + 29, t + 24, z + 13), 4.5, 'czern', { v: 0 }); K.box(x - 13, t + 22, z + 9, x + 13, t + 46, z + 10.5, 'papier', 0.3, { v: -0.3 });
  for (let r = 0; r < 3; r++) for (let c = 0; c < 7; c++) K.rod(V(x - 17 + c * 5.7, t + 11, z + 25 + r * 5), V(x - 17 + c * 5.7, t + 14, z + 25 + r * 5), 1.9, 'papier', { v: -0.6, seg: 10, cast: false });
  const L = a + 24; // lampka
  K.rod(V(L, t, z + 20), V(L, t + 4, z + 20), 11, 'mosiadz', { v: 0 }); K.rod(V(L, t, z + 20), V(L, t + 32, z + 20), 2.2, 'mosiadz', { v: 0 });
  const g = new T.CylinderGeometry(9, 9, 42, 24, 1, false, 0, Math.PI * 2); K.add(g, 'zar', { p: V(L, t + 34, z + 23), r: [0, 0, Math.PI / 2], v: 0, cast: false }); for (const s of [-1, 1]) K.rod(V(L + s * 21, t + 34, z + 23), V(L + s * 24, t + 34, z + 23), 9.4, 'mosiadz', { v: 0 });
  K.light(V(L, t + 20, z + 50), 170, 0.5, '#93ad84');
}
/** Kartki na posadzce (tylko brzegi). */
export function sheets(x, z, n, r = 30) {
  for (let i = 0; i < n; i++) { const X = x + K.rnd(-r, r), Z = z + K.rnd(-r * 0.6, r * 0.6), a = K.rnd(0, 6.28), g = new T.PlaneGeometry(25, 34); g.rotateX(-Math.PI / 2); g.rotateY(a);
    K.add(g, 'papier', { p: V(X, 5 + i * 0.5, Z), v: -0.6, cast: false }); const q = (u, v) => V(X + u * Math.cos(a) + v * Math.sin(a), 5 + i * 0.5, Z - u * Math.sin(a) + v * Math.cos(a)); K.mark('druk', [q(-12.5, -17), q(12.5, -17), q(12.5, 17), q(-12.5, 17)]); }
}
