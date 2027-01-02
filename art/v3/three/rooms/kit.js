// Klocki sali (three.js). Układ: 1 jednostka = 1 px kadru (1548×1080) przy styku ściany z posadzką; x = px kadru w tym miejscu,
// y w górę, z od ściany (0) ku widzowi. Kamera wspólna dla wszystkich sal – patrz README (Kamera). Kolor nadaje mat.py:
// stąd wychodzą tylko bufory (normalna, numer bryły + materiał, głębia, światło główne z cieniem) i znaczniki w px.
import * as T from 'three';

export const W = 1548, H = 1080, F = 4200, PITCH = 35 * Math.PI / 180, FOOT = 170, MID = 702;
export const MATS = ['fuga', 'posadzka', 'mur', 'ciosy', 'zelazo', 'rura', 'mosiadz', 'zawor', 'czern', 'zar', 'lampa', 'zielen', 'drewno', 'wegiel', 'papier', 'stopnie'];
const sc = new T.Scene(), cam = new T.PerspectiveCamera(2 * Math.atan(H / 2 / F) * 180 / Math.PI, W / H, 1500, 7000);
const c = Math.cos(PITCH), s = Math.sin(PITCH), up = H / 2 - FOOT;
cam.position.set(MID, F * s - up * c, F * c + up * s);
cam.lookAt(MID, cam.position.y - s, cam.position.z - c);
cam.setViewOffset(W, H, W / 2 - MID, 0, W, H);
cam.updateMatrixWorld(); cam.updateProjectionMatrix();

let seed = 7;
export const setSeed = (n) => { seed = n; };
export const rnd = (a = 0, b = 1) => { seed = (seed * 1664525 + 1013904223) >>> 0; return a + (b - a) * ((seed >>> 8) / 16777216); };
export const V = (x, y, z) => new T.Vector3(x, y, z);

/** Punkt posadzki (albo płaszczyzny y = h) pod pikselem kadru. */
export function at(px, py, h = 0) {
  const p = V(px / W * 2 - 1, 1 - py / H * 2, 0.5).unproject(cam), d = p.sub(cam.position);
  return cam.position.clone().addScaledVector(d, (h - cam.position.y) / d.y);
}
export const px = (v) => { const p = v.clone().project(cam); return [(p.x + 1) / 2 * W, (1 - p.y) / 2 * H]; };

const marks = {}, lights = [];
export const mark = (n, pts) => { (marks[n] ||= []).push(pts.map(px)); };
/** Lampa dla mat.py: położenie, promień, siła, barwa (#hex). */
export const light = (p, r, k, hex) => lights.push({ p: p.toArray(), r, k, hex });

let nid = 1;
/** Bryła do sceny. `mat` z MATS; `o.id` – wspólny numer (bez konturu między częściami), `o.v` – odcień −1…1, `o.soft` – bez konturu. */
export function add(geo, mat, o = {}) {
  const m = new T.Mesh(geo);
  m.userData = { mat: MATS.indexOf(mat), id: o.id ?? nid++, v: o.v ?? rnd(-1, 1), soft: !!o.soft };
  if (m.userData.mat < 0) throw Error('materiał: ' + mat);
  m.castShadow = o.cast ?? true; m.receiveShadow = true;
  if (o.p) m.position.copy(o.p);
  if (o.r) m.rotation.set(...o.r);
  sc.add(m);
  return m;
}
export const group = () => nid++;

/** Wielokąt z lekko złamanymi narożnikami i wyszczerbieniami (kamień). */
export function chip(pts, cut = 7, nick = 0.25) {
  const out = [], n = pts.length;
  for (let i = 0; i < n; i++) {
    const a = pts[(i + n - 1) % n], b = pts[i], d = pts[(i + 1) % n], k = cut * rnd(0.6, 1.5) * (rnd() < nick ? 3 : 1);
    const q = (t) => { const l = Math.hypot(t[0] - b[0], t[1] - b[1]), u = Math.min(k / l, 0.4); return [b[0] + (t[0] - b[0]) * u, b[1] + (t[1] - b[1]) * u]; };
    const s0 = q(a), s1 = q(d), w = k > cut * 1.9 ? 0.25 : 0.6;
    out.push(s0, [(s0[0] + s1[0]) / 2 * (1 - w) + b[0] * w, (s0[1] + s1[1]) / 2 * (1 - w) + b[1] * w], s1);
  }
  return out;
}
function extrude(pts, depth, bev, seg = 3) {
  const sh = new T.Shape(pts.map((p) => new T.Vector2(...p)));
  return new T.ExtrudeGeometry(sh, { depth: Math.max(depth - bev, 0.1), bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: seg, steps: 1 });
}
/** Kamień w licu ściany: obrys [x, y], lico w z = z1. */
export const face = (pts, z0, z1, mat, bev = 4, o = {}) => add(extrude(pts, z1 - z0, bev), mat, { ...o, p: V(0, 0, z0) });
/** Płyta leżąca: obrys [x, z], wierzch w y = y1. */
export function flat(pts, y0, y1, mat, bev = 4, o = {}) {
  const g = extrude(pts.map(([x, z]) => [x, -z]), y1 - y0, bev); g.rotateX(-Math.PI / 2);
  return add(g, mat, { ...o, p: V(0, y0, 0) });
}
export const rect = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
/** Skrzynka [x0, y0, z0]–[x1, y1, z1] z fazą. */
export const box = (x0, y0, z0, x1, y1, z1, mat, bev = 3, o = {}) => face(rect(x0, y0, x1, y1), z0, z1, mat, bev, o);
export const plane = (w, h, mat, o) => add(new T.PlaneGeometry(w, h), mat, { v: 0, ...o });
export const ball = (p, r, mat, o = {}) => add(new T.SphereGeometry(r, 20, 14), mat, { ...o, p });
export function rod(a, b, r, mat, o = {}) {
  const d = b.clone().sub(a), g = new T.CylinderGeometry(r, o.r2 ?? r, d.length(), o.seg ?? 24);
  const m = add(g, mat, { ...o, p: a.clone().add(b).multiplyScalar(0.5) });
  m.quaternion.setFromUnitVectors(V(0, 1, 0), d.normalize());
  return m;
}

/** Mur z ciosów w pasie y0–y1. `holes`: [(x, y) => bool] – gdzie kamieni nie ma. */
export function ashlar(x0, x1, y0, y1, { h = 46, w = [70, 130], gap = 4, z = 0, holes = [], mat = 'mur' } = {}) {
  const back = group(); // zaprawa za kamieniami – tylko tam, gdzie mur jest (w otworach widać wnętrze niszy)
  for (let y = y0, r = 0; y < y1; r++) {
    const hh = h * rnd(0.86, 1.14);
    for (let x = x0 - rnd(0, w[1]); x < x1;) {
      const ww = rnd(...w), a = [x + gap / 2, y + gap / 2], b = [x + ww - gap / 2, y + hh - gap / 2];
      x += ww;
      const my = (a[1] + b[1]) / 2;
      // kamień zachodzący na otwór zostaje przycięty do jego brzegu
      const open = (X) => holes.some((f) => f(X, my) || f(X, a[1] + 6) || f(X, b[1] - 6)), run = [];
      for (let X = a[0]; X <= b[0]; X += 3) { const l = run.at(-1); if (open(X)) continue; if (l && X - l[1] < 4) l[1] = X; else run.push([X, X]); }
      const zz = z + rnd(-3, 5), v = rnd(-1, 1);
      for (const [l, r] of run) if (r - l > 3) plane(r - l + gap + 4, hh + 2, 'fuga', { p: V((l + r) / 2, (a[1] + b[1]) / 2, z - 13), id: back, soft: true });
      for (const [l, r] of run) if (r - l > 12) face(chip(rect(l, a[1], r, b[1]), 5, 0.12), z - 24, zz, mat, 5, { v });
    }
    y += hh;
  }
}

/** Posadzka z dużych płyt: rzędy wzdłuż ściany, mijające się fugi; część płyt pęknięta na dwie–trzy. */
export function slabs({ x0 = -60, x1 = 1640, z0 = 0, z1 = 1420, d = [112, 150], w = [150, 250], gap = 7, crack = 0.16, half = 0.13, tilt = 0.012, skip = () => false } = {}) {
  const g = new T.PlaneGeometry(x1 - x0 + 400, z1 - z0 + 300); g.rotateX(-Math.PI / 2);
  add(g, 'fuga', { p: V((x0 + x1) / 2, -11, (z0 + z1) / 2), v: 0, soft: true });
  for (let z = z0; z < z1;) {
    const dd = rnd(...d);
    for (let x = x0 - rnd(0, w[1]); x < x1;) {
      const ww = rnd(...w), q = rect(x + gap / 2, z + gap / 2, x + ww - gap / 2, z + dd - gap / 2).map((p) => [p[0] + rnd(-2, 2), p[1] + rnd(-2, 2)]);
      x += ww;
      if (skip(x - ww / 2, z + dd / 2)) continue;
      const v = rnd(-1, 1), y = rnd(-3, 2.5), put = (pts) => {
        const cx = (pts[0][0] + pts[2][0]) / 2, cz = (pts[0][1] + pts[2][1]) / 2;
        const m = flat(chip(pts.map((p) => [p[0] - cx, p[1] - cz]), 6, 0.22), -14, y + rnd(-1, 1), 'posadzka', 4.5, { v: v + rnd(-0.15, 0.15) });
        m.position.x = cx; m.position.z = cz; m.rotation.set(rnd(-tilt, tilt), 0, rnd(-tilt, tilt)); // płyty osiadły nierówno
      };
      const k = rnd(), L = (i, j, t) => [q[i][0] + (q[j][0] - q[i][0]) * t, q[i][1] + (q[j][1] - q[i][1]) * t], e = gap / 2 / dd, f = gap / 2 / ww;
      if (k < half && ww < 200) { const t = rnd(0.4, 0.6); put([q[0], q[1], L(1, 2, t - e), L(0, 3, t - e)]); put([L(0, 3, t + e), L(1, 2, t + e), q[2], q[3]]); } // dwie niższe
      else if (k < half * 1.8) { const t = rnd(0.35, 0.65); put([q[0], L(0, 1, t - f), L(3, 2, t - f), q[3]]); put([L(0, 1, t + f), q[1], q[2], L(3, 2, t + f)]); } // dwie węższe
      else if (rnd() < crack) for (const part of split(q)) put(part);
      else put(q);
    }
    z += dd;
  }
}
function split(q) {
  const t = rnd(0.3, 0.7), u = rnd(0.3, 0.7), L = (a, b, k) => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];
  const a = L(q[0], q[1], t), b = L(q[3], q[2], u), m1 = L(a, b, 0.33), m2 = L(a, b, 0.68), e = 1.3;
  m1[0] += rnd(-16, 16); m2[0] += rnd(-16, 16);
  const sh = (p, k) => [p[0] + k, p[1]];
  return [[q[0], sh(a, -e), sh(m1, -e), sh(m2, -e), sh(b, -e), q[3]], [sh(a, e), q[1], q[2], sh(b, e), sh(m2, e), sh(m1, e)]];
}

/** Łuk z klińców nad otworem szerokości w (środek x, próg y0, pięty y1). Zwraca test „w otworze” dla `holes`. */
export function arch(x, y0, y1, w, { t = 26, z = 12, d = 60, n = 9, jamb = true } = {}) {
  const r = w / 2, R = r + t;
  for (let i = 0; i < n; i++) {
    const a = Math.PI * i / n + 0.018, b = Math.PI * (i + 1) / n - 0.018, k = i === (n - 1) / 2 ? 9 : 0, m = (a + b) / 2;
    const P = (q, rr) => [x + Math.cos(q) * rr, y1 + Math.sin(q) * rr];
    face([P(a, r), P(a, R + k), P(m, R + k + 1), P(b, R + k), P(b, r), P(m, r)], z - d, z + (k ? 7 : rnd(-1, 2)), 'ciosy', 4);
  }
  if (jamb) for (const sg of [-1, 1]) for (let y = y0; y < y1 - 4;) {
    const h = Math.min(rnd(34, 46), y1 - y), e = t + rnd(-3, 8), a = x + sg * r, b = x + sg * (r + e);
    face(chip(rect(Math.min(a, b), y + 1.5, Math.max(a, b), y + h - 1.5), 4, 0.1), z - d, z + rnd(-1, 2), 'ciosy', 4);
    y += h;
  }
  return (X, Y) => Math.abs(X - x) < r + 4 && (Y < y1 || Math.hypot(X - x, Y - y1) < r + 4);
}
/** Ciemne wnętrze niszy za łukiem. */
export const niche = (x, y0, y1, w, z = -70, mat = 'czern') => plane(w + 60, y1 - y0 + w, mat, { p: V(x, (y0 + y1 + w / 2) / 2, z), soft: true, cast: false });

/** Filar z ciosów: cokół, trzon, głowica. */
export function pillar(x, w = 62, { top = 300, d = 46 } = {}) {
  const b = (x0, y0, x1, y1, z, v) => face(chip(rect(x0, y0, x1, y1), 4, 0.1), -10, z, 'ciosy', 5, { v });
  b(x - w / 2 - 14, 0, x + w / 2 + 14, 20, d + 16); b(x - w / 2 - 7, 20, x + w / 2 + 7, 36, d + 8);
  for (let y = 36; y < top;) { const h = rnd(44, 58); b(x - w / 2, y + 1.5, x + w / 2, y + h - 1.5, d + rnd(-1, 1)); y += h; }
}

/** Rura po łamanej punktów (V), kolanka kuliste, kołnierze co `fl` jednostek. */
export function pipe(pts, r, mat = 'rura', { fl = 150, o = {} } = {}) {
  const id = group(), v = o.v ?? rnd(-0.5, 0.5);
  for (let i = 0; i + 1 < pts.length; i++) {
    const a = pts[i], b = pts[i + 1], d = b.clone().sub(a), L = d.length(); d.normalize();
    rod(a, b, r, mat, { id, v });
    if (i) { ball(a, r * 1.02, mat, { id, v }); for (const q of [pts[i - 1], b]) { const u = q.clone().sub(a).normalize(); ring(a.clone().addScaledVector(u, r * 1.5), u, r, mat, v); } }
    for (let t = fl * 0.6; t < L - r * 3; t += fl) ring(a.clone().addScaledVector(d, t), d, r, mat, v);
  }
}
function ring(p, u, r, mat, v) { const q = u.clone().multiplyScalar(r * 0.36); rod(p.clone().sub(q), p.clone().add(q), r * 1.38, mat, { v: v + 0.5 }); }

/** Zawór: koło na trzpieniu wystającym ku widzowi. */
export function valve(x, y, z, R = 20, mat = 'zawor') {
  const id = group(), p = V(x, y, z + 14);
  rod(V(x, y, z - 10), p, 4.5, 'zelazo', {});
  add(new T.TorusGeometry(R, R * 0.19, 12, 36), mat, { p, id, v: 0 });
  for (let i = 0; i < 2; i++) { const a = i * Math.PI / 2 + 0.5, u = V(Math.cos(a) * R, Math.sin(a) * R, 0); rod(p.clone().sub(u), p.clone().add(u), R * 0.13, mat, { id, v: 0 }); }
  ball(p.clone().add(V(0, 0, 2)), R * 0.3, mat, { id, v: 0.4 });
}

/** Łańcuch zwisający z góry (x, od y1 do y0), na końcu hak albo obręcz. */
export function chain(x, y0, y1, z, { r = 7, end = 'hak' } = {}) {
  const st = r * 2.35; let y = y1, i = 0;
  for (; y > y0; y -= st, i++) add(new T.TorusGeometry(r, r * 0.3, 8, 18), 'zelazo', { p: V(x + Math.sin(y * 0.03) * 1.5, y, z), r: [0, i % 2 ? 1.25 : 0.25, 0], v: 0 }).scale.y = 1.35;
  if (end === 'hak') add(new T.TorusGeometry(r * 1.9, r * 0.42, 10, 24, Math.PI * 1.35), 'zelazo', { p: V(x, y - r, z), r: [0, 0.3, Math.PI * 0.95], v: 0.3 });
  else add(new T.TorusGeometry(r * 2.6, r * 0.5, 10, 30), 'zelazo', { p: V(x, y - r * 1.6, z), r: [0, 0.35, 0], v: 0.3 });
}

/** Krata leżąca (odpływ, właz) na posadzce: środek (x, z), rozmiar w × d. */
export function floorGrate(x, z, w, d, { bars = 9, bar = 4, rim = 9, y = 3, under = 'czern', stone = 0 } = {}) {
  const a = x - w / 2, b = x + w / 2, e = z - d / 2, f = z + d / 2, id = group(), v = 0;
  if (stone) for (const q of [rect(a - stone, e - stone, b + stone, e), rect(a - stone, f, b + stone, f + stone), rect(a - stone, e, a, f), rect(b, e, b + stone, f)]) flat(chip(q, 4, 0), -6, y + 2, 'ciosy', 3);
  const g = new T.PlaneGeometry(w, d); g.rotateX(-Math.PI / 2); add(g, under, { p: V(x, y - 0.5, z), v: 0, cast: false });
  for (const q of [rect(a, e, b, e + rim), rect(a, f - rim, b, f), rect(a, e, a + rim, f), rect(b - rim, e, b, f)]) flat(q, -4, y + 5, 'zelazo', 2, { id, v });
  for (let i = 1; i <= bars; i++) { const X = a + rim + (w - 2 * rim) * i / (bars + 1); flat(rect(X - bar, e + rim - 2, X + bar, f - rim + 2), y, y + 4, 'zelazo', 1.5, { id, v }); }
}

/** Krata w ścianie / brona: pręty pionowe z grotami i poprzeczki. */
export function portcullis(x, y0, y1, w, z, { n = 6, r = 4, spikes = true } = {}) {
  const id = group();
  for (let i = 0; i < n; i++) { const X = x - w / 2 + w * (i + 0.5) / n; rod(V(X, y0, z), V(X, y1, z), r, 'zelazo', { id, v: 0 }); if (spikes) add(new T.ConeGeometry(r * 1.5, r * 4, 12), 'zelazo', { id, v: 0.3, p: V(X, y0 - r * 1.8, z), r: [Math.PI, 0, 0] }); }
  for (let y = y0 + 16; y < y1; y += 34) rod(V(x - w / 2, y, z + r), V(x + w / 2, y, z + r), r * 0.85, 'zelazo', { id, v: 0.2 });
}

/** Lampa w koszu na wysięgniku; światło dopisane do meta (łuna na murze i posadzce). */
export function lamp(x, y, z = 34, { r = 300, k = 1, hex = '#e0925a' } = {}) {
  box(x - 13, y + 18, -2, x + 13, y + 46, 7, 'zelazo', 2, { v: 0 });
  rod(V(x, y + 34, 4), V(x, y + 34, z), 3.5, 'zelazo', { v: 0 });
  add(new T.ConeGeometry(21, 16, 24, 1), 'zelazo', { p: V(x, y + 25, z), v: 0.3 });
  add(new T.CapsuleGeometry(8.5, 12, 8, 18), 'lampa', { p: V(x, y + 4, z), v: 0, cast: false });
  for (let i = 0; i < 5; i++) { const a = i * Math.PI * 0.4 + 0.3, q = V(Math.cos(a) * 13, 0, Math.sin(a) * 13); rod(V(x, y + 19, z).add(q), V(x, y - 11, z).add(q), 1.5, 'zelazo', { v: 0, cast: false }); }
  rod(V(x, y - 13, z), V(x, y - 10, z), 14.5, 'zelazo', { v: 0 });
  light(V(x, y + 2, z + 16), r, k, hex);
}

/** Palenisko w niszy: blacha, drzwi z żarem za prętami, zawiasy. */
export function furnace(x, y, r, z = -10) {
  const ring = (R, z0, z1, mat, v) => rod(V(x, y, z0), V(x, y, z1), R, mat, { v, seg: 48 });
  ring(r + 20, z - 16, z, 'zelazo', -0.3); ring(r + 9, z, z + 9, 'zelazo', 0.5); ring(r, z + 9, z + 9.6, 'zar', 0);
  const id = group();
  for (let i = -2; i <= 2; i++) { const X = i * r * 0.36, h = Math.sqrt(r * r - X * X); rod(V(x + X, y - h, z + 12), V(x + X, y + h, z + 12), 3.4, 'zelazo', { id, v: 0 }); }
  for (const sg of [-1, 1]) box(x + r + 4, y + sg * r * 0.55 - 6, z, x + r + 26, y + sg * r * 0.55 + 6, z + 16, 'zelazo', 3, { v: 0.5 });
  light(V(x, y, z + 50), r * 7, 0.5, '#a83a24');
}

/** Przedsionek: kamienna obudowa drzwi, które gra stawia na początku drogi (scripts/ui/roads/road_door.gd). `p` = środek progu
 *  (`at(x, y)`), otwór w × h – odrobinę mniejszy od drzwi, więc drzwi go zakrywają, a bez nich zostaje ciemne przejście. */
export function porch(p, w = 112, h = 138, { jamb = 30, lid = 26 } = {}) {
  const X = p.x, Z = p.z, a = w / 2, b = a + jamb;
  plane(w + 10, h + 10, 'czern', { p: V(X, h / 2, Z - 34), soft: true });
  for (const sg of [-1, 1]) {
    for (let y = 0; y < h - 2;) { const k = Math.min(rnd(34, 48), h - y), q = [X + sg * a, X + sg * (b + rnd(-2, 2))].sort((m, n) => m - n); face(chip(rect(q[0], y + 1.5, q[1], y + k - 1.5), 4, 0.15), Z - 40, Z + rnd(-1, 2), 'ciosy', 4.5); y += k; }
    for (let z = -10; z < Z - 42; z += 62) box(X + sg * (a + jamb / 2) - jamb / 2, 0, z, X + sg * (a + jamb / 2) + jamb / 2, h, Math.min(z + 60, Z - 42), 'mur', 4);
    face(chip(rect(X + sg * b - 20, 0, X + sg * b + 20, 18), 4, 0.1), Z - 46, Z + 8, 'ciosy', 4);
  }
  for (const [l, r] of [[-b - 9, -b * 0.34], [-b * 0.34, b * 0.34], [b * 0.34, b + 9]]) face(chip(rect(X + l + 1.5, h, X + r - 1.5, h + lid), 4, 0.1), Z - 44, Z + 7, 'ciosy', 5); // nadproże
  for (let z = -8; z < Z - 46;) { const d = Math.min(rnd(52, 78), Z - 46 - z); for (const [l, r] of rnd() < 0.5 ? [[-b - 6, 6], [6, b + 6]] : [[-b - 6, b + 6]]) flat(chip(rect(X + l + 1.5, z + 1.5, X + r - 1.5, z + d - 1.5), 5, 0.2), h + 4, h + lid - 5, 'mur', 4); z += d; }
  return h + lid - 5;
}

/** Tabliczka na ścianie; napis dokłada mat.py wg znacznika `napis`. */
export function plate(x, y, w, h, z = 8, mat = 'mosiadz') {
  face(chip(rect(x - w / 2, y - h / 2, x + w / 2, y + h / 2), 5, 0), 0, z, mat, 2.5, { v: 0 });
  for (const sx of [-1, 1]) ball(V(x + sx * (w / 2 - 8), y, z), 3, 'zelazo', { v: 0.5 });
  mark('napis', [V(x - w / 2, y + h / 2, z), V(x + w / 2, y + h / 2, z), V(x + w / 2, y - h / 2, z), V(x - w / 2, y - h / 2, z)]);
}
export function barrel(x, z, r = 30, h = 62) {
  const pts = [[0, 0], [r * 0.86, 0], [r, h * 0.3], [r, h * 0.7], [r * 0.86, h], [r * 0.74, h], [r * 0.74, h - 5], [0, h - 5]].map((p) => new T.Vector2(...p));
  add(new T.LatheGeometry(pts, 40), 'drewno', { p: V(x, 0, z), v: 0 });
  for (const t of [0.2, 0.78]) rod(V(x, h * t - 3, z), V(x, h * t + 3, z), r * 1.03, 'zelazo', { v: 0, seg: 40 });
}
export const lump = (x, y, z, r, mat = 'wegiel') => add(new T.IcosahedronGeometry(r, 0), mat, { p: V(x, y, z), r: [rnd(0, 3), rnd(0, 3), 0] });
/** Obrót gotowego klocka: wszystko, co doda `make`, kręci się o `a` rad wokół pionu w punkcie `p`. */
export function spin(make, p, a) {
  const n = sc.children.length; make();
  const m = new T.Matrix4().makeTranslation(p.x, 0, p.z).multiply(new T.Matrix4().makeRotationY(a)).multiply(new T.Matrix4().makeTranslation(-p.x, 0, -p.z));
  for (const o of sc.children.slice(n)) o.applyMatrix4(m);
}
export { T };

// ---- bufory
export function start(build) {
  build();
  const ren = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
  ren.outputColorSpace = T.LinearSRGBColorSpace; ren.setPixelRatio(1); ren.shadowMap.enabled = true; ren.shadowMap.type = T.PCFShadowMap;
  const sun = new T.DirectionalLight(0xffffff, Math.PI); // wspólny kierunek z figurami: z lewej-góry, od widza
  sun.position.set(MID - 1500, 1980, 480 + 1680); sun.target.position.set(MID, 0, 480); sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -1300, right: 1300, top: 1100, bottom: -1100, near: 200, far: 5500 });
  sun.shadow.mapSize.set(4096, 4096); sun.shadow.normalBias = 1.2; sun.shadow.bias = -0.0004; sun.shadow.radius = 3;
  sc.add(sun, sun.target);
  const v = 'varying vec3 n; varying float d; void main(){ vec4 p = modelViewMatrix*vec4(position,1.); d = -p.z; n = mat3(modelMatrix)*normal; gl_Position = projectionMatrix*p; }';
  const sh = (f) => new T.ShaderMaterial({ vertexShader: v, fragmentShader: 'varying vec3 n; varying float d; void main(){' + f + '}', side: T.DoubleSide });
  const P = {
    nrm: sh('gl_FragColor = vec4(normalize(n)*.5+.5, 1.);'),
    dep: sh('float q = clamp((d-2600.)/2600.,0.,1.)*65535.; float a = floor(q/256.); gl_FragColor = vec4(a/255., floor(q-a*256.)/255., 0., 1.);'),
    lit: new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide }),
  };
  const all = []; sc.traverse((m) => m.isMesh && all.push(m));
  return {
    init(k) { ren.setSize(W * k, H * k); cam.setViewOffset(W, H, W / 2 - MID, 0, W, H); ren.setClearColor(0x000000, 1); return ['idm', ...Object.keys(P)]; },
    pass(n) {
      for (const m of all) {
        const u = m.userData;
        m.material = n === 'idm' ? new T.MeshBasicMaterial({ color: new T.Color().setRGB((u.id & 255) / 255, ((u.id >> 8) + (u.soft ? 128 : 0)) / 255, (u.mat * 16 + Math.round((Math.max(-1, Math.min(1, u.v)) + 1) * 7.5)) / 255, T.LinearSRGBColorSpace), side: T.DoubleSide }) : P[n];
      }
      ren.render(sc, cam);
      return ren.domElement.toDataURL('image/png');
    },
    meta: () => ({ w: W, h: H, f: F, pitch: PITCH, foot: FOOT, mid: MID, cam: cam.position.toArray(), mats: MATS, marks, lights, bryl: all.length }),
  };
}
