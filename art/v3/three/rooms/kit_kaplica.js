// Klocki kaplicy-krypty (uzupełnienie kit.js): ostrołuki, zamurowane nisze, służki, ołtarz, zgaszone świece, płyty nagrobne, mozaika.
// Układ i jednostki jak w kit.js. Ryty na płytach mają numer bryły płyty, więc mat.py nie daje im konturu – zostaje sama ciemna kreska.
import * as K from './kit.js';
const { T, V, rect, rnd } = K;

// ---- ostrołuk
/** Połówki ostrołuku: promień q·w, środki na linii pięt y1. */
const half = (x, w, q) => { const r = w * q, off = r - w / 2; return { r, c: (sg) => x - sg * off, top: Math.acos(off / r), h: Math.sqrt(r * r - off * off) }; };
/** Obramienie z klińców i węgarów; zwraca test „w otworze” dla `holes`. `q` – smukłość (1 = równoboczny). */
export function ogive(x, y0, y1, w, { t = 22, z = 12, d = 60, n = 5, q = 0.9, grow = 4, jamb = true } = {}) {
  const A = half(x, w, q), R = A.r + t;
  for (const sg of [-1, 1]) {
    const c = A.c(sg), P = (a, r) => [c + sg * Math.cos(a) * r, y1 + Math.sin(a) * r], off = A.r - w / 2;
    const end = (r) => Math.acos(Math.min(1, off / r)); // klińce obu stron schodzą się na osi
    for (let i = 0; i < n; i++) {
      const f = (r, k) => P(end(r) * (k / n), r), e = 0.03, pts = [f(A.r, i + e), f(R, i + e), f(R, i + 0.5), f(R, i + 1 - e), f(A.r, i + 1 - e), f(A.r, i + 0.5)];
      K.face(sg > 0 ? pts : pts.reverse(), z - d, z + rnd(-1, 2), 'ciosy', 4);
    }
    if (jamb) for (let y = y0; y < y1 - 4;) {
      const h = Math.min(rnd(30, 42), y1 - y), a = x + sg * w / 2, b = a + sg * (t + rnd(-3, 7));
      K.face(K.chip(rect(Math.min(a, b), y + 1.5, Math.max(a, b), y + h - 1.5), 4, 0.1), z - d, z + rnd(-1, 2), 'ciosy', 4); y += h;
    }
  }
  return inside(x, y1, w, q, grow);
}
export const inside = (x, y1, w, q = 0.9, g = 0) => (X, Y) => {
  if (Math.abs(X - x) >= w / 2 + g) return false;
  if (Y < y1) return true;
  const A = half(x, w, q); return Math.hypot(X - A.c(1), Y - y1) < A.r + g && Math.hypot(X - A.c(-1), Y - y1) < A.r + g;
};
/** Zamurowanie otworu cegłą; `gaps` [[x, y, rx, ry]] – wybite dziury z czernią w środku. */
export function brickIn(x, y0, y1, w, z, { q = 0.9, gaps = [] } = {}) {
  const A = half(x, w, q), box = inside(x, y1, w, q, 2);
  K.plane(w, y1 - y0 + A.h, 'czern', { p: V(x, (y0 + y1 + A.h) / 2, z - 34), soft: true, cast: false });
  for (let y = y0; y < y1 + A.h;) {
    const h = rnd(13, 17);
    for (let X = x - w / 2 - rnd(0, 26); X < x + w / 2;) {
      const ww = rnd(24, 38), a = Math.max(X, x - w / 2), cx = X + ww / 2, cy = y + h / 2; let l = a, r = Math.min(X + ww, x + w / 2);
      while (l < r && !box(l, cy)) l += 2; while (r > l && !box(r, cy)) r -= 2;
      X += ww;
      if (r - l < 7) continue;
      const hole = gaps.some(([gx, gy, rx, ry]) => ((cx - gx) / rx) ** 2 + ((cy - gy) / ry) ** 2 < 1);
      if (hole) continue;
      K.plane(r - l + 3, h + 1, 'fuga', { p: V((l + r) / 2, cy, z - 7), soft: true });
      K.face(K.chip(rect(l + 1, y + 1, r - 1, y + h - 1), 2, 0.12), z - 14, z + rnd(-3, 3), 'rura', 2.5);
    }
    y += h;
  }
}

/** Filar wiązkowy: cokół, trzy służki, głowica, początek żeber. */
export function cluster(x, { r = 15, top = 150 } = {}) {
  K.face(K.chip(rect(x - 44, 0, x + 44, 16), 4, 0.1), -10, 56, 'ciosy', 5);
  K.face(K.chip(rect(x - 36, 16, x + 36, 30), 4, 0.1), -10, 48, 'ciosy', 5);
  const S = [[-21, 14, r * 0.8], [21, 14, r * 0.8], [0, 27, r]];
  for (const [dx, z, q] of S) {
    K.rod(V(x + dx, 30, z), V(x + dx, 36, z), q * 1.35, 'ciosy', { v: 0.3 });
    for (let y = 36; y < top;) { const h = Math.min(rnd(44, 62), top - y); K.rod(V(x + dx, y + 0.8, z), V(x + dx, y + h - 0.8, z), q, 'ciosy', { v: rnd(-0.6, 0.6) }); y += h; }
    K.rod(V(x + dx, top - 2, z), V(x + dx, top + 3, z), q * 1.3, 'ciosy', { v: 0.4 });
    K.rod(V(x + dx, top + 3, z), V(x + dx, top + 20, z), q * 1.1, 'ciosy', { r2: q * 1.6, v: 0 });
  }
  K.face(K.chip(rect(x - 44, top + 20, x + 44, top + 31), 3, 0.1), -10, 56, 'ciosy', 4);
  for (const sg of [-1, 1]) tube([V(x + sg * 12, top + 30, 24), V(x + sg * 30, top + 70, 30), V(x + sg * 80, top + 110, 40)], 10, 10, 'ciosy');
}
/** Zwężająca się rurka po krzywej (rogi, żebra). */
export function tube(pts, r0, r1, mat, o = {}) {
  const c = new T.CatmullRomCurve3(pts), id = o.id ?? K.group(), N = 12, v = o.v ?? 0;
  for (let i = 0; i < N; i++) { const q = (t) => r0 + (r1 - r0) * t; K.rod(c.getPoint(i / N), c.getPoint((i + 1) / N), q(i / N), mat, { id, v, r2: q((i + 1) / N), seg: 14 }); K.ball(c.getPoint((i + 1) / N), q((i + 1) / N), mat, { id, v }); }
}

/** Czaszka z brył; `horns` = godło firmy. `s` – promień czaszki, twarz w stronę +z. */
export function skull(x, y, z, s, { horns = false, mat = 'zielen', turn = 0 } = {}) {
  const id = K.group(), P = (a, b, c) => V(x + (a * Math.cos(turn) + c * Math.sin(turn)) * s, y + b * s, z + (c * Math.cos(turn) - a * Math.sin(turn)) * s), o = { id, v: 0 };
  K.ball(P(0, 0.1, 0), s, mat, o).scale.set(0.95, 0.95, 1);
  K.ball(P(0, -0.5, 0.42), s * 0.58, mat, o).scale.set(1, 1, 0.9);
  for (const sg of [-1, 1]) { K.ball(P(sg * 0.38, -0.08, 0.72), s * 0.3, 'czern', { v: 0 }); K.ball(P(sg * 0.62, -0.4, 0.45), s * 0.24, mat, o); }
  K.ball(P(0, -0.44, 0.95), s * 0.13, 'czern', { v: 0 });
  for (let i = -2; i <= 2; i++) K.rod(P(i * 0.17, -0.8, 0.86 - Math.abs(i) * 0.05), P(i * 0.17, -1.06, 0.8 - Math.abs(i) * 0.05), s * 0.085, mat, { v: 0.4, seg: 10 });
  if (horns) for (const sg of [-1, 1]) tube([P(sg * 0.7, 0.5, 0.2), P(sg * 1.5, 0.55, 0.3), P(sg * 2.15, 1.0, 0.3), P(sg * 2.3, 1.75, 0.2)], s * 0.3, s * 0.05, mat);
}

/** Zgaszona świeca: ogarek z naciekami i zwęglonym knotem. */
export function candle(x, y, z, h, r = 5) {
  const id = K.group(), o = { id, v: 0 };
  K.rod(V(x, y, z), V(x, y + h, z), r * 1.06, 'papier', { ...o, r2: r }); K.rod(V(x, y - 0.5, z), V(x, y + 2, z), r * 1.5, 'papier', o);
  for (let i = 0; i < 3; i++) { const a = rnd(-0.6, 2.4), q = V(x + Math.cos(a) * r, 0, z + Math.sin(a) * r), l = rnd(0.25, 0.7) * h; K.rod(q.clone().setY(y + h - l), q.clone().setY(y + h), r * 0.26, 'papier', o); K.ball(q.clone().setY(y + h - l), r * 0.36, 'papier', o); }
  K.rod(V(x, y + h, z), V(x + 1, y + h + r * 1.1, z), 1, 'czern', { v: 0, seg: 8 });
}
/** Stojący świecznik: żelazna obręcz z kolcami i ogarkami na trójnogu, wyższa świeca w środku. */
export function candelabrum(x, z, h = 84, w = 25) {
  const id = K.group(), o = { id, v: 0.2 }, hoop = (y, R, r) => { const m = K.add(new T.TorusGeometry(R, r, 10, 40), 'zelazo', { ...o, p: V(x, y, z) }); m.rotation.x = Math.PI / 2; };
  for (const a of [-0.5, 1.6, 3.6]) K.rod(V(x, 11, z), V(x + Math.cos(a) * 16, 0, z + Math.sin(a) * 16), 2.8, 'zelazo', o);
  K.rod(V(x, 6, z), V(x, h + 8, z), 3, 'zelazo', o); K.ball(V(x, h * 0.45, z), 5, 'zelazo', o);
  hoop(h, w, 2.6); hoop(h * 0.45, 9, 2);
  for (let i = 0; i < 7; i++) {
    const a = i * Math.PI * 2 / 7 + 0.25, X = x + Math.cos(a) * w, Z = z + Math.sin(a) * w;
    if (i < 4) K.rod(V(x, h - 18, z), V(x + Math.cos(a * 2) * w, h, z + Math.sin(a * 2) * w), 1.8, 'zelazo', o);
    K.rod(V(X, h + 1, Z), V(X, h + 4, Z), 5.2, 'zelazo', o); if (i === 5) K.rod(V(X, h + 4, Z), V(X, h + 11, Z), 1.6, 'zelazo', { ...o, r2: 0.3 }); else candle(X, h + 4, Z, rnd(5, 15), 3.5);
  }
  K.rod(V(x, h + 7, z), V(x, h + 10, z), 6.5, 'zelazo', o); candle(x, h + 10, z, 20, 4.2);
}

/** Ołtarz: stopień, skrzynia z godłem w ostrołuku, pęknięta mensa, ogarki. */
export function altar(x, { w = 150, h = 62, d = 62 } = {}) {
  for (const [l, r] of [[-w / 2 - 26, -14], [-14, w / 2 + 26]]) K.flat(K.chip(rect(x + l + 1, 6, x + r - 1, d + 22), 5, 0.15), 0, 9, 'ciosy', 3.5);
  K.box(x - w / 2, 9, 4, x + w / 2, h, d - 6, 'mur', 4, { v: 0.2 });
  for (const sg of [-1, 1]) { K.rod(V(x + sg * (w / 2 - 3), 9, d - 4), V(x + sg * (w / 2 - 3), h, d - 4), 7, 'ciosy', { v: 0 }); K.face(rect(x + sg * 47 - 12, 17, x + sg * 47 + 12, h - 8), d - 8, d - 3, 'ciosy', 2, { v: -0.4 }); cross(x + sg * 47, h / 2 + 3, d - 2.5, 7); }
  for (const [a, b] of [[-w / 2 - 9, 22], [22.6, w / 2 + 9]]) K.face(K.chip(rect(x + a, h, x + b, h + 11), 2.5, 0), -4, d + 5 + (a > 0 ? 2 : 0), 'ciosy', 3, { v: 0.5 });
  skull(x, h / 2 + 3, d - 7, 11, { horns: true });
}
/** Ryty krzyż odwrócony na licu. */
function cross(x, y, z, s) { for (const [a, b, c, d] of [[-1.4, -s * 1.5, 1.4, s * 1.2], [-s * 0.75, -s * 0.9, s * 0.75, -s * 0.5]]) K.plane(c - a, d - b, 'wegiel', { p: V(x + (a + c) / 2, y + (b + d) / 2, z), soft: true, cast: false }); }

/** Epitafium: kamienna tabliczka z rytymi wierszami. */
export function epitaph(x, y, w, h, z = 9) {
  const id = K.group(), r = w / 2, top = y + h / 2 - r * 0.55;
  K.face([[x - r, y - h / 2], [x + r, y - h / 2], [x + r, top], [x + r * 0.6, top + r * 0.45], [x, top + r * 0.66], [x - r * 0.6, top + r * 0.45], [x - r, top]], 0, z, 'ciosy', 3, { id, v: 0.6 });
  for (let i = 0; y + h * 0.1 - i * 7 > y - h / 2 + 5; i++) { const l = r * rnd(0.9, 1.45); K.plane(l, 1.8, 'wegiel', { p: V(x, y + h * 0.1 - i * 7, z + 0.3), id, cast: false }); }
  K.plane(2.4, 12, 'wegiel', { p: V(x, top, z + 0.3), id, cast: false }); K.plane(8, 2.4, 'wegiel', { p: V(x, top - 3, z + 0.3), id, cast: false });
}

// ---- posadzka
/** Ryta kreska [x, z] na płycie (ten sam numer bryły = bez konturu). */
function carve(pts, y, w, id) {
  for (let i = 0; i + 1 < pts.length; i++) {
    const [a, b] = pts.slice(i, i + 2), d = Math.hypot(b[0] - a[0], b[1] - a[1]), g = new T.PlaneGeometry(d + w * 0.6, w); g.rotateX(-Math.PI / 2);
    const m = K.add(g, 'wegiel', { id, v: 0, cast: false, p: V((a[0] + b[0]) / 2, y, (a[1] + b[1]) / 2) }); m.rotation.y = -Math.atan2(b[1] - a[1], b[0] - a[0]);
  }
}
const ring = (x, z, rx, rz, a0 = 0, a1 = 6.2832, n = 20) => Array.from({ length: n + 1 }, (_, i) => { const a = a0 + (a1 - a0) * i / n; return [x + Math.cos(a) * rx, z + Math.sin(a) * rz]; });
const MOTIF = {
  krzyz: (x, z, c) => { c([[x, z - 42], [x, z + 46]]); c([[x - 21, z + 20], [x + 21, z + 20]]); for (const [a, b] of [[x - 21, z + 20], [x + 21, z + 20]]) c([[a, b - 6], [a, b + 6]]); c([[x - 6, z + 46], [x + 6, z + 46]]); },
  klepsydra: (x, z, c) => { c([[x - 19, z - 36], [x + 19, z - 36], [x, z], [x + 19, z + 36], [x - 19, z + 36], [x, z], [x - 19, z - 36]]); c([[x - 9, z + 26], [x, z + 14], [x + 9, z + 26]]); },
  czaszka: (x, z, c) => { c([...ring(x, z - 4, 17, 21, 2.3, 7.13), [x + 9, z + 28], [x - 9, z + 28], ring(x, z - 4, 17, 21, 2.3, 7.13)[0]]); for (const s of [-1, 1]) { c(ring(x + s * 7, z - 2, 3.6, 5, 0, 6.2832, 8)); c([[x + s * 13, z - 18], [x + s * 27, z - 20], [x + s * 32, z - 42]]); } },
  miecz: (x, z, c) => { c([[x, z - 46], [x, z + 50]]); c([[x - 17, z - 26], [x + 17, z - 26]]); c(ring(x, z - 50, 4, 5, 0, 6.2832, 8)); },
};
/** Płyta nagrobna: obwódka, godło, wytarte wiersze. Środek (cx, cz), rozmiar w × d. */
export function grave(cx, cz, w, d, kind = 'krzyz', { lines = true } = {}) {
  const id = K.group(), y = rnd(-1, 2), a = w / 2 - 12, b = d / 2 - 13;
  K.flat(K.chip(rect(cx - w / 2, cz - d / 2, cx + w / 2, cz + d / 2), 6, 0.2), -14, y, 'posadzka', 4.5, { id, v: rnd(-0.5, 0.8) });
  const c = (p, k = 2.3) => carve(p, y + 0.4, k, id);
  c([[cx - a, cz + b], [cx - a, cz - b + 26], [cx - a * 0.62, cz - b + 9], [cx, cz - b], [cx + a * 0.62, cz - b + 9], [cx + a, cz - b + 26], [cx + a, cz + b], [cx - a, cz + b]]);
  MOTIF[kind](cx, cz - d * 0.1, c);
  if (lines) for (let i = 0; i < 3; i++) { let x = cx - a * 0.72; const z = cz + d * 0.24 + i * 11; if (z > cz + b - 7) break; while (x < cx + a * 0.62) { const l = rnd(7, 19); if (rnd() > 0.2) c([[x, z], [Math.min(x + l, cx + a * 0.72), z]], 2); x += l + 5; } }
}
/** Zwykła płyta posadzki, lekko osiadła. */
export function slab(x0, z0, x1, z1, gap = 7) {
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, a = (x1 - x0 - gap) / 2, b = (z1 - z0 - gap) / 2;
  const m = K.flat(K.chip(rect(-a, -b, a, b).map((p) => [p[0] + rnd(-1.5, 1.5), p[1] + rnd(-1.5, 1.5)]), 6, 0.22), -14, rnd(-3, 2.5), 'posadzka', 4.5);
  m.position.x = cx; m.position.z = cz; m.rotation.set(rnd(-0.012, 0.012), 0, rnd(-0.012, 0.012));
}
/** Rząd zwykłych płyt w przedziale x. */
export function course(x0, x1, z0, z1, w = [130, 210]) {
  const n = Math.max(1, Math.round((x1 - x0) / ((w[0] + w[1]) / 2))), cut = [x0]; for (let i = 1; i < n; i++) cut.push(x0 + (x1 - x0) * i / n + rnd(-0.16, 0.16) * (x1 - x0) / n); cut.push(x1);
  for (let i = 0; i < n; i++) slab(cut[i], z0, cut[i + 1], z1);
}
/** Podkład fug pod całą posadzką. */
export function bed(x0 = -260, x1 = 1840, z0 = 0, z1 = 1720) { const g = new T.PlaneGeometry(x1 - x0, z1 - z0); g.rotateX(-Math.PI / 2); K.add(g, 'fuga', { p: V((x0 + x1) / 2, -11, (z0 + z1) / 2), v: 0, soft: true }); }

/** Mozaika z kostek: `pick(u, w)` (od środka, w w dół) → materiał albo '' (brak kostki). */
export function mosaic(x0, z0, x1, z1, pick, { s = 6, gap = 1.1, lost = 0.02 } = {}) {
  const nx = Math.round((x1 - x0) / s), nz = Math.round((z1 - z0) / s), sx = (x1 - x0) / nx, sz = (z1 - z0) / nz, G = {}, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  K.flat(rect(x0 - 2, z0 - 2, x1 + 2, z1 + 2), -8, -1, 'fuga', 0, { soft: true, v: 0 });
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
    const X = x0 + (i + 0.5) * sx, Z = z0 + (j + 0.5) * sz, m = pick(X - cx, Z - cz); if (!m || rnd() < lost) continue;
    const a = (sx - gap) / 2, b = (sz - gap) / 2, y = rnd(0, 1.2), J = () => rnd(-0.45, 0.45), q = [[X - a + J(), Z - b + J()], [X - a + J(), Z + b + J()], [X + a + J(), Z + b + J()], [X + a + J(), Z - b + J()]];
    const P = (G[m] ||= []); for (const k of [0, 1, 2, 0, 2, 3]) P.push(q[k][0], y, q[k][1]);
  }
  for (const [m, P] of Object.entries(G)) { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.computeVertexNormals(); K.add(g, m, { soft: true, v: 0, cast: false }); }
}
/** Rogata czaszka firmy do mozaiki, pole ok. 360 × 132 (w > 0 ku widzowi; rysunek wyciągnięty na skrót głębi). */
export function emblem(hw, hh) {
  const horn = []; for (let t = 0; t <= 1.001; t += 0.04) { const k = 1 - t; horn.push([k * k * k * 34 + 3 * k * k * t * 70 + 3 * k * t * t * 112 + t * t * t * 112, k * k * k * -20 + 3 * k * k * t * -10 + 3 * k * t * t * -12 + t * t * t * -50, 15 * k + 2]); }
  const e = (u, w, x, y, a, b) => ((u - x) / a) ** 2 + ((w - y) / b) ** 2 < 1;
  return (u, w) => {
    const a = Math.abs(u), ex = hw - a, ey = hh - Math.abs(w), b = Math.min(ex, ey);
    if (b < 5) return 'mosiadz'; if (b < 10) return (Math.floor((ex < ey ? w : u) / 10) & 1) ? 'zawor' : 'wegiel';
    if (e(a, w, 19, -3, 12.5, 15) || (w > 11 && w < 27 && a < (w - 9) * 0.45)) return 'wegiel';
    if (w > 36 && w < 52 && a < 23) return Math.floor((a + 2.6) / 5.2) % 2 ? 'wegiel' : 'zielen';
    if (e(u, w, 0, -12, 43, 40) || (a < 28 && w > 0 && w < 37)) return 'zielen';
    if (horn.some(([x, y, r]) => Math.hypot(a - x, w - y) < r)) return 'zielen';
    const d = Math.abs(a - 145) * 1.1 + Math.abs(w) * 0.75; if (d < 7) return 'zielen'; if (d < 19) return 'zawor'; if (d < 26) return 'mosiadz';
    return 'drewno';
  };
}
