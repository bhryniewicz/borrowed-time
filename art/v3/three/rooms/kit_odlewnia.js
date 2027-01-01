// Klocki sali „odlewnia-piec” (żeliwo): płyty z nitami, kanały odpływowe, paleniska za kratą, kominy, słupy, kadź.
// Wspólne klocki, kamera i bufory: kit.js.
import * as K from './kit.js';
const { T, V, add, rod, face, flat, chip, rect, rnd, group } = K;

/** Łebki nitów w jednej bryle: punkty [x, y, z], promień; `up` = kierunek łebka ('y' posadzka, 'z' ściana). */
export function rivets(pts, r, mat, { up = 'y', h = 0.55, o = {} } = {}) {
  const s = new T.SphereGeometry(r, 12, 5, 0, Math.PI * 2, 0, Math.PI / 2).toNonIndexed(), P = [], N = [];
  s.scale(1, h, 1); if (up === 'z') s.rotateX(Math.PI / 2);
  const p = s.attributes.position.array, n = s.attributes.normal.array;
  for (const [x, y, z] of pts) for (let i = 0; i < p.length; i += 3) { P.push(p[i] + x, p[i + 1] + y, p[i + 2] + z); N.push(n[i], n[i + 1], n[i + 2]); }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(N, 3));
  return add(g, mat, o);
}
/** Punkty co ~`st` wzdłuż boków prostokąta a×b (środek 0), odsunięte o `m` od brzegu. */
function border(a, b, m, st) {
  const X = a / 2 - m, Y = b / 2 - m, nx = Math.max(1, Math.round(2 * X / st)), ny = Math.max(1, Math.round(2 * Y / st)), out = [];
  for (let i = 0; i <= nx; i++) for (const s of [-1, 1]) out.push([-X + 2 * X * i / nx, s * Y]);
  for (let i = 1; i < ny; i++) for (const s of [-1, 1]) out.push([s * X, -Y + 2 * Y * i / ny]);
  return out;
}

/** Jedna płyta żeliwna (środek x, z): rant, nity przy brzegach; `kind`: '' | 'lata' (nakładka) | 'zebra' (żebra antypoślizgowe). */
export function plateIron(x, z, w, d, { y = 0, kind = '', tilt = 0.006, v = rnd(-1, 1), nit = 5.6, rib = () => true } = {}) {
  const id = group(), rot = [rnd(-tilt, tilt), 0, rnd(-tilt, tilt)];
  const put = (m) => { m.position.x += x; m.position.z += z; m.rotation.set(...rot); return m; };
  const R = (a, b, c = 5) => chip(rect(-a / 2, -b / 2, a / 2, b / 2), c, 0.06);
  put(flat(R(w, d, 7), -14, y, 'posadzka', 4, { id, v }));
  put(rivets(border(w, d, 18, 66).map(([a, b]) => [a, y - 0.4, b]), nit, 'posadzka', { o: { v: v + 0.35 } }));
  if (kind === 'lata') {
    const a = w * rnd(0.36, 0.5), b = d * rnd(0.4, 0.52), ox = rnd(-0.12, 0.12) * w, oz = rnd(-0.08, 0.08) * d, i2 = group(), v2 = v + rnd(-0.5, 0.5);
    for (const m of [flat(R(a, b, 9), y - 2, y + 4, 'posadzka', 2.5, { id: i2, v: v2 }), rivets(border(a, b, 12, 52).map(([p, q]) => [p, y + 3.6, q]), 4.4, 'posadzka', { o: { v: v2 + 0.3 } })]) { put(m); m.position.x += ox; m.position.z += oz; }
  }
  if (kind === 'zebra') for (let i = 0, n = Math.floor((w - 70) / 30); i <= n; i++) for (let j = 0, k = Math.floor((d - 70) / 30); j <= k; j++) {
    const X = (i - n / 2) * 30, Z = (j - k / 2) * 30; if (!rib(x + X, z + Z)) continue;
    const g = new T.CapsuleGeometry(2.8, 13, 4, 10); g.rotateX(Math.PI / 2); g.rotateY((i + j) % 2 ? 0.8 : -0.8);
    put(add(g, 'posadzka', { v: v + 0.3, p: V(X, y + 0.6, Z) }));
  }
}

/** Posadzka z płyt w równych rzędach. `skip(x0, x1, z0, z1)` → true = bez płyty; `kinds(x, z)` → rodzaj płyty. */
export function ironFloor({ x0 = -60, x1 = 1640, z0 = 0, z1 = 1420, d = [150, 176], cols = [226, 262, 214, 240, 232, 250, 220, 244], gap = 6.5, rib, skip = () => false, kinds = () => '' } = {}) {
  const g = new T.PlaneGeometry(x1 - x0 + 600, z1 - z0 + 400); g.rotateX(-Math.PI / 2);
  add(g, 'fuga', { p: V((x0 + x1) / 2, -12, (z0 + z1) / 2), v: 0, soft: true });
  for (let z = z0; z < z1;) {
    const dd = rnd(...d);
    for (let x = x0, i = 0; x < x1; i++) { // równa siatka – odróżnia żeliwo od mijanych płyt kamienia
      const two = rnd() < 0.2, ww = cols[i % cols.length] + (two ? cols[++i % cols.length] : 0), X = x, half = rnd() < 0.12; x += ww;
      if (skip(X, x, z, z + dd)) continue;
      const k = kinds(X + ww / 2, z + dd / 2), y = rnd(-2, 2);
      if (half) for (const s of [0, 1]) plateIron(X + ww / 2, z + dd * (0.25 + 0.5 * s), ww - gap, dd / 2 - gap, { y: y + s });
      else plateIron(X + ww / 2, z + dd / 2, ww - gap, dd - gap, { y, kind: k, rib });
    }
    z += dd;
  }
}

/** Kanał odpływowy od a do b (V na posadzce), szerokość w: koryto, żeliwne listwy, przykrycia z prętów co drugi odcinek. */
export function channel(a, b, w = 44, { seg = 150, lids = 0.5, mat = 'czern', glow = null } = {}) {
  const D = b.clone().sub(a), L = D.length(), rot = -Math.atan2(D.z, D.x), m0 = a.clone().add(b).multiplyScalar(0.5);
  const put = (m, u, q = 0) => { m.rotation.y = rot; const c = Math.cos(rot), s = Math.sin(rot), t = u - L / 2; m.position.x += m0.x + t * c + q * s; m.position.z += m0.z - t * s + q * c; return m; };
  const bed = new T.PlaneGeometry(L, w); bed.rotateX(-Math.PI / 2); put(add(bed, mat, { p: V(0, 3, 0), v: 0, cast: false, soft: true }), L / 2);
  for (const s of [-1, 1]) for (let u = 0; u < L - 4;) {
    const l = Math.min(seg * rnd(0.9, 1.2), L - u), id = group(), q = s * (w / 2 + 7), v = rnd(-0.6, 0.4);
    put(flat(rect(-l / 2 + 1.5, -8, l / 2 - 1.5, 8), -6, 9, 'zelazo', 2.5, { id, v }), u + l / 2, q);
    put(rivets([[-l / 2 + 12, 8.6, 0], [l / 2 - 12, 8.6, 0]], 3.8, 'zelazo', { o: { id, v } }), u + l / 2, q); u += l;
  }
  for (let u = 10; u < L - 60; u += seg * 0.62) if (rnd() < lids) {
    const id = group(), l = seg * 0.5;
    for (const q of [-w / 2 + 4, w / 2 - 4]) put(flat(rect(-l / 2, -3.5, l / 2, 3.5), 3, 9, 'zelazo', 1.5, { id, v: 0.1 }), u + l / 2, q);
    for (let t = 5; t < l; t += 12.5) put(flat(rect(-3, -w / 2 + 2, 3, w / 2 - 2), 3, 8, 'zelazo', 1.2, { id, v: 0.1 }), u + t, 0);
  }
  if (glow) for (const [u0, u1] of glow) { const g = new T.PlaneGeometry(u1 - u0, w * 0.34); g.rotateX(-Math.PI / 2); put(add(g, 'zar', { p: V(0, 3.6, 0), v: 0, cast: false }), (u0 + u1) / 2); }
}

/** Żeliwny słup z półkami i nitami (dwuteownik licem do widza), stopa i głowica. */
export function column(x, w = 44, { top = 300, d = 40 } = {}) {
  const id = group(), v = rnd(-0.3, 0.2), b = (a, y0, c, y1, z0, z1, i = id) => K.box(a, y0, z0, c, y1, z1, 'zelazo', 2.5, { id: i, v });
  const foot = group(); b(x - w / 2 - 16, 0, x + w / 2 + 16, 16, -10, d + 18, foot); rivets([-1, 1].map((s) => [x + s * (w / 2 + 7), 16, d + 8]), 5, 'zelazo', { o: { id: foot, v } });
  b(x - w * 0.2, 16, x + w * 0.2, top, -10, d - 14); // środnik
  for (const s of [-1, 1]) { const X = x + s * w * 0.38, i = group(); b(X - w * 0.15, 16, X + w * 0.15, top, -10, d, i); rivets(Array.from({ length: 9 }, (_, k) => [X, 34 + k * 24, d - 0.5]), 3.6, 'zelazo', { up: 'z', o: { id: i, v } }); }
  for (const y of [70, 166]) { const i = group(); b(x - w / 2 - 3, y, x + w / 2 + 3, y + 15, d - 16, d + 6, i); rivets([-1, 0, 1].map((s) => [x + s * w * 0.36, y + 7.5, d + 5.5]), 3.6, 'zelazo', { up: 'z', o: { id: i, v } }); }
}

/** Komin: walec z blach zachodzących na siebie, obręcze z nitami, drzwiczki wyczystki. */
export function stack(x, z, r, { top = 300, door = true, mat = 'rura' } = {}) {
  const v = rnd(-0.4, 0.1); rod(V(x, 0, z), V(x, 22, z), r * 1.28, 'ciosy', { v: -0.3, seg: 40 });
  for (let y = 22, i = 0; y < top; i++) {
    const h = 58; rod(V(x, y, z), V(x, y + h, z), r * (i % 2 ? 1 : 0.965), mat, { v: v + (i % 2) * 0.25, seg: 48 });
    const id = group(), R = r * 1.07; rod(V(x, y + h - 9, z), V(x, y + h + 3, z), R, 'zelazo', { id, v: 0, seg: 48 });
    for (let k = -3; k <= 3; k++) { const a = k * 0.42; K.ball(V(x + Math.sin(a) * R, y + h - 3, z + Math.cos(a) * R), 3, 'zelazo', { id, v: 0 }); }
    y += h;
  }
  if (door) { const q = z + r * 0.93; K.box(x - r * 0.52, 34, q - 8, x + r * 0.52, 70, q + 7, 'zelazo', 3, { v: 0.1 }); rod(V(x + r * 0.28, 52, q + 7), V(x + r * 0.28, 52, q + 13), 4, 'mosiadz', { v: 0 }); }
}

/** Palenisko w łuku: żar, hałda węgla, żeliwna rama i krata na zawiasach. `t` = grubość klińców. Zwraca test otworu dla `holes`. */
export function hearth(x, y1, w, { t = 26, bars = 7, r = 480, k = 0.7, hex = '#b2482a' } = {}) {
  const hole = K.arch(x, 20, y1, w, { t, d: 60, z: 16, n: w > 160 ? 13 : 9 }), a = w / 2, hx = a - 6, in_ = a - 14; // in_ = żar węższy niż rama, żeby nie prześwitywał obok niej
  K.niche(x, 0, y1, w, -62);
  const g = new T.ShapeGeometry(new T.Shape([[-hx, 24], [hx, 24], ...Array.from({ length: 21 }, (_, i) => [Math.cos(Math.PI * i / 20) * hx, y1 + Math.sin(Math.PI * i / 20) * hx])].map((p) => new T.Vector2(...p))));
  add(g, 'rura', { p: V(x, 0, -58), v: -0.8, cast: false, soft: true });
  // żar: nierówna hałda z jęzorem w środku; nad nim ciemne sklepienie
  const top = y1 - 6, n = 14, pts = [[-in_, 24], [in_, 24]];
  for (let i = 0; i <= n; i++) { const u = 1 - 2 * i / n; pts.push([u * in_, top + a * 0.72 * Math.sqrt(1 - Math.min(0.96, u * u)) * (i % 2 ? 0.72 : 1) * rnd(0.86, 1.06)]); }
  add(new T.ShapeGeometry(new T.Shape(pts.map((p) => new T.Vector2(...p)))), 'zar', { p: V(x, 0, -52), v: 0, cast: false });
  for (let i = 0; i < w / 8; i++) K.lump(x + rnd(-in_, in_) * 0.94, 30 + rnd(0, 16), -30 + rnd(-10, 10), rnd(7, 13));
  // próg i krata
  K.box(x - a - t - 8, 0, -50, x + a + t + 8, 22, 34, 'zelazo', 3, { v: -0.1 });
  rivets(Array.from({ length: Math.round(w / 24) + 1 }, (_, i, N = Math.round(w / 24)) => [x - a - t + 6 + (w + 2 * t - 12) * i / N, 11, 33.6]), 3.8, 'zelazo', { up: 'z', o: { v: -0.1 } });
  const id = group(), z = 4, H = (X) => y1 + Math.sqrt(Math.max(0, hx * hx - X * X));
  for (let i = 0; i < bars; i++) { const X = -hx + 2 * hx * (i + 0.5) / bars; rod(V(x + X, 20, z), V(x + X, H(X), z), 4.2, 'zelazo', { id, v: -0.1 }); }
  for (const y of [52, y1 + 4]) { const h = group(); K.box(x - hx, y - 5, z, x + hx, y + 5, z + 8, 'zelazo', 2, { id: h, v: 0.1 }); rivets(Array.from({ length: bars }, (_, i) => [x - hx + 2 * hx * (i + 0.5) / bars, y, z + 7.6]), 3.3, 'zelazo', { up: 'z', o: { id: h, v: 0.1 } }); }
  const rim = new T.TorusGeometry(hx, 7.5, 10, 40, Math.PI); add(rim, 'zelazo', { p: V(x, y1, z), id, v: -0.1 });
  for (const s of [-1, 1]) rod(V(x + s * hx, 20, z), V(x + s * hx, y1, z), 7.5, 'zelazo', { id, v: -0.1 });
  K.light(V(x, y1 * 0.7, 74), r, k, hex);
  return hole;
}

/** Duży manometr na wsporniku; podziałkę i wskazówkę dokłada mat.py (znacznik `zegar`). */
export function gauge(x, y, r = 24, z = 20) {
  rod(V(x, y, -4), V(x, y, z), r, 'zelazo', { v: 0.1, seg: 40 }); rod(V(x, y, z), V(x, y, z + 1.5), r * 0.8, 'papier', { v: -0.6, seg: 40, cast: false });
  add(new T.TorusGeometry(r * 0.88, r * 0.13, 10, 40), 'mosiadz', { p: V(x, y, z + 1), v: -0.2 });
  rod(V(x, y - r, z * 0.5), V(x, y - r - 16, z * 0.5), r * 0.2, 'mosiadz', { v: 0 });
  K.mark('zegar', [V(x, y, z + 2), V(x + r * 0.78, y, z + 2)]);
}

/** Kadź odlewnicza na pałąku i łańcuchu: dno w y, promień r. */
export function ladle(x, y, z, r = 34, { top = 300 } = {}) {
  const h = r * 1.5, pr = [[0, 0], [r * 0.72, 0], [r * 0.8, 4], [r, h], [r * 1.08, h], [r * 1.08, h + 7], [r * 0.9, h + 7], [r * 0.86, h - 8], [0, h - 8]].map((p) => new T.Vector2(...p));
  add(new T.LatheGeometry(pr, 40), 'zelazo', { p: V(x, y, z), v: -0.1 });
  rod(V(x, y + h * 0.5, z), V(x, y + h * 0.5 + 9, z), r * 0.99, 'rura', { v: 0, seg: 40 });
  const arc = new T.TorusGeometry(r * 1.14, 3.6, 10, 30, Math.PI); add(arc, 'zelazo', { p: V(x, y + h * 0.66, z), v: 0.2 }).scale.y = 1.35;
  for (const s of [-1, 1]) K.ball(V(x + s * r * 1.1, y + h * 0.66, z), 6, 'mosiadz', { v: 0 });
  K.chain(x, y + h * 0.66 + r * 1.62, top, z, { r: 6 });
}

/** Stos sztab (gąsek) na posadzce. */
export function ingots(x, z, rows = 3, w = 52, { rot = 0 } = {}) {
  for (let j = 0; j < rows; j++) for (let i = 0; i < rows - j; i++) {
    const g = new T.CylinderGeometry(9, 13, w, 4, 1); g.rotateY(Math.PI / 4); g.rotateX(Math.PI / 2); g.scale(1, 0.8, 1);
    const q = new T.BoxGeometry(w, 13, 19), p = q.attributes.position; for (let k = 0; k < p.count; k++) if (p.getY(k) > 0) { p.setX(k, p.getX(k) * 0.86); p.setZ(k, p.getZ(k) * 0.66); }
    q.computeVertexNormals(); const c = Math.cos(rot), s = Math.sin(rot), o = (i - (rows - j - 1) / 2) * 23;
    add(q, 'zelazo', { p: V(x + s * o + rnd(-3, 3), 7 + j * 14, z + c * o), r: [0, rot + rnd(-0.05, 0.05), 0], v: rnd(0, 0.6) });
  }
}
/** Narzędzia hutnicze oparte o ścianę (pogrzebacz, hak, łopata). */
export function pokers(x, n = 3) {
  for (let i = 0; i < n; i++) { const a = V(x + i * 15, 2, 46 - i * 4), b = V(x + i * 13 + rnd(-8, 8), 138 + rnd(-10, 12), 6); rod(a, b, 2.6, 'zelazo', { v: 0.5 }); if (i % 2) K.box(a.x - 9, 0, a.z - 2, a.x + 9, 24, a.z + 3, 'zelazo', 1.5, { v: 0.2 }); else add(new T.TorusGeometry(7, 2, 8, 18), 'zelazo', { p: b.clone().add(V(0, 7, 0)), v: 0.5 }); }
}
