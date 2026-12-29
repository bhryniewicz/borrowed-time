// Taśmy na całą salę dla zaklęć do odblokowania: Wyścig szczurów (rat_*), Wspólna wina (blame_*), Burza mózgów (storm_*),
// Bomba zegarowa (bomb_*; sama bomba = timeBomb z ../icons_painted/spells_unlock.js).
// Podmalówka: jednostka = piksel logiczny (w grze ×2), (0,0) = kotwica, y w górę, światło z lewej-góry. Bryły z ../icons_painted/kit.js;
// pack.py maluje je tokenami (rampa + kreska tuszu między częściami). Bez losowania: stałe ziarna.
import * as THREE from 'three';
import { Icon, RAMP } from '/kit.js';
import { timeBomb } from '/icons/spells_unlock.js';

const TAU = Math.PI * 2, SS = 4;
const lerp = (a, b, k) => a + (b - a) * k, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const ease = (x) => 1 - (1 - clamp(x)) ** 3;
const rng = (seed) => { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) >>> 0; let t = Math.imul(a ^ (a >>> 15), 1 | a);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const pol = (r, a, sy = 1) => [Math.cos(a) * r, Math.sin(a) * r * sy];
const plate = (k, list, z, o) => k.plate(list, { h: 1, bevel: 0, ...o, pos: [o.pos?.[0] ?? 0, o.pos?.[1] ?? 0, z] });
const ball = (k, x, y, z, r, o) => r > 0.2 && k.ball(r, { ...o, pos: [x, y, z] });

/** Zwężająca się smuga po punktach: [x, y] i połowa szerokości na długości 0…1. */
function blade(k, list, width, z, o) {
  const L = [], M = [], n = list.length;
  list.forEach(([x, y], i) => {
    const [ax, ay] = list[Math.max(0, i - 1)], [bx, by] = list[Math.min(n - 1, i + 1)], d = Math.hypot(bx - ax, by - ay) || 1;
    const w = Math.max(0.15, width(i / (n - 1)));
    L.push([x - (by - ay) / d * w, y + (bx - ax) / d * w]); M.unshift([x + (by - ay) / d * w, y - (bx - ax) / d * w]);
  });
  plate(k, [...L, ...M], z, o);
}
/** Krople krwi wyrzucone ze środka: lot po paraboli, ogon za kroplą. */
function spray(k, seed, n, t, o = {}) {
  const r = rng(seed), ramp = o.ramp ?? 'red';
  for (let i = 0; i < n; i++) {
    const a = (o.a0 ?? 0) + (o.a1 ?? TAU) * r(), v = lerp(o.v0 ?? 30, o.v1 ?? 90, r()), s = lerp(1.2, o.s ?? 3.6, r() ** 2), g = o.g ?? 90;
    const at = (u) => [(o.x ?? 0) + Math.cos(a) * v * u, (o.y ?? 0) + Math.sin(a) * v * (o.sy ?? 1) * u - g * u * u];
    const p = at(t), q = at(Math.max(0, t - 0.06)), live = s * clamp(1.3 - t / (o.life ?? 0.6));
    ball(k, ...p, 12, live, { ramp, part: 30, tone: 1.1 });
    ball(k, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 11.5, live * 0.7, { ramp, part: 30 });
    ball(k, ...q, 11, live * 0.42, { ramp, part: 30, tone: 0.8 });
  }
}
function fist(k, x, y, z, a, s, part) {  // pięść demona w mankiecie, z pazurami
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.z = a; g.scale.setScalar(s); k.root.add(g);
  k.add(new THREE.BoxGeometry(7, 9, 7), { to: g, ramp: 'grey', part, tone: 1.4, pos: [-13, 0, 0] });
  k.add(new THREE.BoxGeometry(4, 11, 8), { to: g, ramp: 'bone', part: part + 1, tone: 1.2, pos: [-8, 0, 1] });
  k.ball(6, { to: g, ramp: 'cloth', part: part + 2, scale: [1, 1, 0.8] });
  for (let i = 0; i < 3; i++) {
    k.ball(2.6, { to: g, ramp: 'cloth', part: part + 2, tone: 1.2, pos: [4.6, (i - 1) * 3.8, 3], scale: [1.3, 0.8, 1] });
    k.plate([[6, (i - 1) * 3.8 + 1.4], [13, (i - 1) * 3.8 - 1.2], [6, (i - 1) * 3.8 - 1.4]], { to: g, ramp: 'bone', part: part + 3, tone: 1.3, h: 1, bevel: 0.3, pos: [0, 0, 5] });
  }
}

// --- mózg: elipsoida z bruzdami wzdłuż poziomic szumu ---
const hash3 = (x, y, z) => { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); };
function noise3(x, y, z) {
  const i = Math.floor(x), j = Math.floor(y), l = Math.floor(z), s = (u) => u * u * (3 - 2 * u), u = s(x - i), v = s(y - j), w = s(z - l);
  const c = (a, b, d) => hash3(i + a, j + b, l + d);
  return lerp(lerp(lerp(c(0, 0, 0), c(1, 0, 0), u), lerp(c(0, 1, 0), c(1, 1, 0), u), v), lerp(lerp(c(0, 0, 1), c(1, 0, 1), u), lerp(c(0, 1, 1), c(1, 1, 1), u), v), w);
}
const cache = new Map();
function brainGeo(seed, folds) {
  const key = `${seed}/${folds}`;
  if (cache.has(key)) return cache.get(key);
  const g = new THREE.SphereGeometry(1, 220, 160), p = g.attributes.position, col = new Float32Array(p.count * 3), v = new THREE.Vector3();
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i);
    const q = [v.x * 1.7 + seed * 7.3, v.y * 1.7 + seed * 3.1, v.z * 1.7 + 5];
    const n = noise3(...q) + 0.35 * noise3(q[0] * 2.1 + 9, q[1] * 2.1, q[2] * 2.1);
    const f = Math.abs(Math.sin(n * folds)), h = Math.min(1, f * 1.5);  // 0 = dno bruzdy
    const k = 0.90 + 0.12 * Math.sqrt(h), c = 0.07 + 0.93 * h ** 0.9;
    p.setXYZ(i, v.x * k, v.y * k, v.z * k);
    col.set([c, c, c], i * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.computeVertexNormals();
  cache.set(key, g);
  return g;
}
function lobe(k, x, y, z, rx, ry, seed, part, tone = 1) {
  const m = k.add(brainGeo(seed, 21), { ramp: 'cloth', part, tone: tone * 0.95, pos: [x, y, z], scale: [rx, ry, Math.min(rx, ry) * 0.8] });
  m.material.vertexColors = true;
}
/** Wyładowanie: łamana od–do z odnogami; w = połowa szerokości. */
function zap(k, x0, y0, x1, y1, w, seed, z = 20, forks = 2) {
  const r = rng(seed), d = Math.hypot(x1 - x0, y1 - y0), n = Math.max(3, Math.round(d / 9)), P = [];
  for (let i = 0; i <= n; i++) {
    const u = i / n, j = i && i < n ? (r() - 0.5) * 9 : 0;
    P.push([lerp(x0, x1, u) - (y1 - y0) / d * j, lerp(y0, y1, u) + (x1 - x0) / d * j]);
  }
  blade(k, P, (u) => w * (1 - 0.75 * u), z, { ramp: 'red', part: 29, flat: 0.72 });
  blade(k, P, (u) => w * 0.45 * (1 - 0.8 * u), z + 2, { ramp: 'red', part: 29, flat: 1 });
  for (let i = 0; i < forks; i++) {
    const p = P[1 + Math.floor(r() * (n - 1))], a = Math.atan2(y1 - y0, x1 - x0) + (r() < 0.5 ? -1 : 1) * lerp(0.5, 1.1, r()), l = d * lerp(0.18, 0.35, r());
    if (l > 5) zap(k, p[0], p[1], p[0] + Math.cos(a) * l, p[1] + Math.sin(a) * l, w * 0.6, seed * 3 + i, z, 0);
  }
}
function seal(k, r, sy, hot) {  // lak na posadzce w rzucie 3/4: nierówny rant, krąg, wykrzyknik i trzy czaszki
  const g = new THREE.Group(); g.scale.y = sy; k.root.add(g);
  const wax = Array.from({ length: 72 }, (_, i) => { const a = i / 72 * TAU; return pol(r * (1 + 0.05 * Math.sin(a * 5 + 1) + 0.035 * Math.sin(a * 9)), a); });
  k.plate(wax, { to: g, ramp: 'red', part: 1, tone: 0.55, h: 4, bevel: 3, pos: [0, 0, 0] });
  k.ring(r * 0.8, 2, { to: g, ramp: 'red', part: 1, tone: 1.1, pos: [0, 0, 7] });
  k.plate(Array.from({ length: 48 }, (_, i) => pol(r * 0.74, i / 48 * TAU)), { to: g, ramp: 'red', part: 2, tone: 0.42, h: 1, bevel: 0, pos: [0, 0, 7] });
  const w = r * 0.13, lit = hot > 0.5 ? { ramp: 'bone', flat: 1 } : { ramp: 'red', flat: lerp(0.6, 0.9, hot * 2) };
  k.plate([[-w * 1.2, r * 0.56], [w * 1.2, r * 0.56], [w * 0.6, -r * 0.12], [-w * 0.6, -r * 0.12]], { to: g, ...lit, part: 3, h: 1, bevel: 0, pos: [0, 0, 10] });
  k.plate(Array.from({ length: 24 }, (_, i) => { const [x, y] = pol(w * 1.05, i / 24 * TAU); return [x, y - r * 0.38]; }), { to: g, ...lit, part: 3, h: 1, bevel: 0, pos: [0, 0, 10] });
}
const link = (k, x, y, a, face, tone, ramp = 'steel') => k.ring(4.2, 1.45, { ramp, part: face ? 1 : 2, tone, pos: [x, y, face ? 2 : 0], rot: [face ? 0 : 1.25, 0, 0], scale: [1.5, 1, 1] }).rotateOnWorldAxis(new THREE.Vector3(0, 0, 1), a);

function claw(k, f, t, ang) {
  const L = t.w * 0.9, run = ease((f + 1) / 5), old = clamp((f - 4) / 7), ca = Math.cos(ang), sa = Math.sin(ang);
  for (let i = 0; i < 4; i++) {
    const off = (i - 1.5) * 12, lag = [0.12, 0, 0.05, 0.2][i], n = 26, P = [], end = clamp(run * 1.15 - lag);
    if (end < 0.05) continue;
    for (let j = 0; j <= n; j++) {
      const u = j / n * end, x = (u - 0.5) * L * [0.86, 1, 0.95, 0.74][i], y = off + Math.sin(u * 3) * 5 - 3 + (hash3(j, i, 3) - 0.5) * 1.6;
      P.push([x * ca - y * sa, x * sa * 0.62 + y * ca * 0.8]);
    }
    const w = (u) => [3.6, 4.8, 4.4, 3.2][i] * Math.sin(Math.PI * clamp(0.08 + u * 0.88)) ** 0.7;
    blade(k, P, (u) => w(u) + 1.5, 0, { ramp: 'red', part: 4, flat: lerp(0.62, 0.2, old) });
    blade(k, P, w, 2, { ramp: old < 0.35 ? 'red' : 'ink', part: 4, flat: lerp(0.9, 0.5, old * 2) });
    if (f < 4) blade(k, P, (u) => w(u) * 0.42, 5, { ramp: 'bone', part: 4, flat: 1 });
    if (f >= 2) blade(k, P.map(([x, y]) => [x, y - 1.6]), (u) => w(u) * 0.4, 4, { ramp: 'red', part: 4, flat: lerp(0.95, 0.35, old) });
    if (f < 5) { const [x, y] = P[n]; for (let j = 0; j < 4; j++) ball(k, x + ca * (4 + j * 5) * hash3(j, i, f), y + (hash3(f, j, i) - 0.4) * 14, 9, 2.4 * hash3(i, f, j), { ramp: 'red', part: 5, tone: 1.2 }); }
  }
}
function tumbling(k, f, t, draw) {
  const g = new THREE.Group(), u = f / t.frames * TAU;
  g.rotation.set(0.5 + 0.75 * Math.sin(u), 0.85 * Math.cos(u), 0.35 * Math.sin(u + 1)); k.root.add(g); draw(g);
}

function lying(k, a, draw) { const g = new THREE.Group(); g.rotation.set(-0.95, 0, 0); const q = new THREE.Group(); q.rotation.z = a; g.add(q); k.root.add(g); draw(q); }

// --- Bomba zegarowa ---
const CELL = 2.3;  // piksele logiczne na kratkę ikony
/** Bomba stoi podstawą w (x, y); s = skala, tilt = przechył. */
function bombAt(k, x, y, o = {}, s = 1, tilt = 0, sq = 1) {
  const g = new THREE.Group(), c = CELL * 13 * s, q = Object.create(k), up = 13.5 * CELL * s;
  g.position.set(x - Math.sin(tilt) * up, y + Math.cos(tilt) * up * sq, 40); g.rotation.z = tilt; g.scale.set(c * (2 - sq), c * sq, c); k.root.add(g);
  q.add = (geo, p = {}) => k.add(geo, { ...p, to: p.to ?? g });
  timeBomb(q, THREE, o);
}
/** Kłąb ognia: nierówna kula, barwa = żar w wierzchołku (rampa fire: smoła → krew → alarm → złoto → kość). */
const puffGeo = new Map();
function puff(k, x, y, z, r, heat, seed, part = 1) {
  if (r < 0.6) return;
  const sd = seed % 7;
  if (!puffGeo.has(sd)) {
    const g = new THREE.SphereGeometry(1, 48, 36), p = g.attributes.position, v = new THREE.Vector3(), n = new Float32Array(p.count);
    for (let i = 0; i < p.count; i++) {
      v.fromBufferAttribute(p, i);
      n[i] = 0.62 * noise3(v.x * 1.9 + sd * 5.1, v.y * 1.9 + sd, v.z * 1.9) + 0.38 * noise3(v.x * 4.3, v.y * 4.3 + sd * 3, v.z * 4.3);
      p.setXYZ(i, ...v.multiplyScalar(0.74 + 0.5 * n[i]).toArray());
    }
    g.computeVertexNormals(); puffGeo.set(sd, [g, n]);
  }
  const [g0, n] = puffGeo.get(sd);
  if (heat < 0.16) { k.add(g0, { ramp: 'grey', part, tone: lerp(0.62, 1, clamp(y / 180)), pos: [x, y, z], scale: r, rough: 1 }); return; }
  const g = g0.clone(), p = g.attributes.position, q = g.attributes.normal, col = new Float32Array(p.count * 3);
  for (let i = 0; i < p.count; i++) {  // gorące wnętrze, ciemniejszy brzeg i cień od spodu
    const c = clamp(heat + (n[i] - 0.5) * 0.85 - 0.3 * (1 - Math.abs(q.getZ(i))) + 0.1 * q.getY(i), 0.02, 1) ** 2.2;
    col.set([c, c, c], i * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  const m = k.add(g, { ramp: 'cloth', part, pos: [x, y, z], scale: r });
  m.material = new THREE.MeshBasicMaterial({ vertexColors: true }); m.castShadow = false;
}
const cog = (R, r, n) => Array.from({ length: n * 4 }, (_, i) => pol(i % 4 < 2 ? R : r, (i + 0.5) / (n * 4) * TAU));
const hole = (r, n = 24) => Array.from({ length: n }, (_, i) => pol(r, -i / n * TAU));
const gear = (k, g, R, n, ramp) => {
  k.plate(cog(R, R * 0.76, n), { to: g, ramp, part: 1, tone: 1.3, h: R * 0.16, bevel: R * 0.05, holes: [hole(R * 0.24)] });
  k.ring(R * 0.5, R * 0.06, { to: g, ramp: 'ink', part: 1, pos: [0, 0, R * 0.24] });
};
const coil = (k, g, L, r) => k.tube(Array.from({ length: 90 }, (_, i) => { const a = i / 89 * TAU * 5; return [Math.cos(a) * r, (i / 89 - 0.5) * L, Math.sin(a) * r]; }), 1.5, { to: g, ramp: 'steel', part: 1, tone: 1.2 });

const SCENES = {
  // u = klatka / 24 lontu; ostatnia ćwiartka: laski migają żarem
  bomb_body: (k, f, t) => { const u = f / t.frames; bombAt(k, 0, 0, { u: u * 0.96, red: u * 3, flick: f, hot: u > 0.7 && f % 2 === 1, spark: 1.1 + 0.3 * u }); },
  bomb_fall(k, f) {
    bombAt(k, 0, 0, { flick: f, red: f / 6 }, 1, [0.24, 0.1, -0.1, -0.24, -0.1, 0.1][f]);
    for (const [x, y, w] of [[-26, 40, 2.4], [-13, 78, 1.6], [2, 90, 2.4], [15, 82, 1.5], [28, 46, 2.4]]) blade(k, Array.from({ length: 12 }, (_, i) => [x, y + i * (8 + f % 2)]), (u) => w * (1 - u), 0, { ramp: 'bone', part: 26, flat: 0.62 });
  },
  bomb_land(k, f) {  // pęknięcia od uderzenia i wał pyłu
    const u = f / 9, R = lerp(24, 60, ease(u * 1.3));
    for (let i = 0; i < 11; i++) {
      const a = i / 11 * TAU + 0.2, l = lerp(38, 62, hash3(i, 1, 7)), P = [0.2, 0.5, 0.75, 1].map((q, j) => pol(l * q, a + (hash3(i, j, 5) - 0.5) * 0.4, 0.5));
      blade(k, P, (q) => 2.4 * (1 - q), -9, { ramp: 'ink', part: 2, flat: 0 });
    }
    for (let i = 0; i < 26; i++) {
      const a = (i + hash3(i, 2, 2) * 0.6) / 26 * TAU, [x, y] = pol(R * lerp(0.85, 1.1, hash3(i, 3, 3)), a, 0.42);
      if (hash3(i, 6, 1) > u * 0.95) puff(k, x, y + 5 + 14 * u * hash3(i, 5, 5), y < 0 ? 6 : -3, lerp(9, 4, u) * lerp(0.7, 1.2, hash3(i, 4, 4)), 0, i);
    }
  },
  bomb_warn(k, f, t) {  // tarcza zegara wypalona na posadzce: brzeg = zasięg, wskazówka obiega krąg
    const w = f / t.frames, at = (r, a) => [Math.sin(a) * r, Math.cos(a) * r], n = 96;
    const arc = (r, a0, a1, wd, o) => { const m = Math.max(2, Math.ceil((a1 - a0) / TAU * n)); blade(k, Array.from({ length: m + 1 }, (_, i) => at(r, lerp(a0, a1, i / m))), () => wd, 0, { part: 1, ramp: 'red', ...o }); };
    for (let i = 0; i < 12; i++) {
      const a = i / 12 * TAU, lit = 1 - ((w - i / 12 + 1) % 1), q = clamp(lit ** 3), big = i % 3 === 0;
      arc(118.5, a + 0.07, a + TAU / 12 - 0.07, 1.8, { flat: lerp(0.6, 0.9, q) });
      const [x0, y0] = at(big ? 92 : 103, a), [x1, y1] = at(115, a);
      blade(k, [[x0, y0], [(x0 + x1) / 2, (y0 + y1) / 2], [x1, y1]], () => (big ? 3.4 : 2) + q, 1, { part: 1, ramp: q > 0.75 ? 'bone' : 'red', flat: lerp(0.6, 0.95, q) });
    }
    for (let i = 0; i < 9; i++) { const a = w * TAU - i * 0.05; blade(k, [at(46, a), at(66, a), at(90 - i * 3, a)], (u) => (3 - i * 0.3) * (1 - 0.6 * u), -i, { part: 1, ramp: 'red', flat: lerp(0.88, 0.3, i / 8) }); }
  },
  bomb_boom(k, f, t) {  // błysk → kula ognia → grzyb dymu
    const u = f / (t.frames - 1), grow = ease((f + 0.6) / 6);
    if (f < 3) {  // promienie i biały krąg
      const n = 22, R = [78, 150, 156][f], z = f < 2 ? 200 : -200;
      const pts = Array.from({ length: n * 2 }, (_, i) => { const [x, y] = pol(i % 2 ? R * 0.42 : R * lerp(0.62, 1, hash3(i, f, 3)), i / (n * 2) * TAU); return [x, y * 0.86 + 26]; });
      plate(k, pts, z, { ramp: 'cloth', part: 5, flat: f === 0 ? 1 : 0.9 }); plate(k, pts.map(([x, y]) => [x * 0.74, (y - 26) * 0.74 + 26]), z + 4, { ramp: 'cloth', part: 5, flat: 1 });
      if (f < 1) return;
    }
    for (let i = 0; i < 46; i++) {  // ogień: rozlewa się po posadzce i idzie w górę
      const a = i * 2.399, h = hash3(i, 1, 1), top = i % 3 === 0, rad = (top ? 48 : 92) * Math.sqrt((i + 0.5) / 46) * grow, [x, z] = pol(rad, a);
      const y = (top ? 30 + 95 * h : 8 + 44 * h) * grow + (top ? 70 : 26) * u * lerp(0.6, 1.2, h), heat = 1.18 - u * lerp(1.35, 2.2, hash3(i, 7, 7)) - rad / 480, thin = 1 - clamp((u - 0.42 - 0.34 * hash3(i, 8, 3)) / 0.26);
      puff(k, x * (1 + 0.25 * u), y - z * 0.25, z, lerp(16, 34, hash3(i, 2, 9)) * lerp(0.55, 1, grow) * thin ** 0.6 * (top ? 1.15 : 1), heat, i, 1);
    }
    if (f > 2) for (let i = 0; i < 15; i++) {  // słup i czapa grzyba
      const a = i * 2.1, cap = i > 4, lift = ease((f - 2) / 12), [x, z] = pol(cap ? 50 * lift + 8 : 10, a), y = cap ? lerp(70, 176, lift) + 16 * hash3(i, 3, 8) : 40 + i * 24 * lift;
      const thin = 1 - clamp((u - 0.6 - 0.25 * hash3(i, 8, 4)) / 0.24);
      puff(k, x, y - z * 0.2, z + 10, (cap ? 27 : 20) * lerp(0.7, 1.05, lift) * thin ** 0.6, 1.1 - u * lerp(1.3, 1.9, hash3(i, 6, 2)), i + 3, 1);
    }
    for (let i = 0; i < 26; i++) {  // rozżarzone odłamki ze smugą
      const a = lerp(-0.25, Math.PI + 0.25, (i + hash3(i, 1, 2)) / 26), v = lerp(150, 260, hash3(i, 4, 1)), at = (s) => [Math.cos(a) * v * s, 20 + Math.sin(a) * v * s - 150 * s * s];
      const s = 0.12 + f * 0.075; if (s > 0.95 || f < 1) continue;
      blade(k, [at(s), at(s - 0.05), at(Math.max(0, s - 0.12))], (q) => 3.2 * (1 - q) * (1.15 - s), 150, { ramp: 'cloth', part: 6, flat: lerp(0.95, 0.5, s) });
    }
  },
  bomb_dust(k, f) { const u = f / 9; for (let i = 0; i < 9; i++) puff(k, (hash3(i, 1, 4) - 0.5) * 40 * (0.8 + u), hash3(i, 2, 4) * 20 + 14 * u, i, lerp(12, 7, u) * lerp(0.7, 1.2, hash3(i, 3, 4)), 0.72 - u * 3 - 0.2 * hash3(i, 5, 4), i); },
  bomb_gear: (k, f, t) => tumbling(k, f, t, (g) => gear(k, g, 17, 9, 'gold')),
  bomb_cog: (k, f, t) => tumbling(k, f, t, (g) => gear(k, g, 11, 7, 'steel')),
  bomb_spring: (k, f, t) => tumbling(k, f, t, (g) => coil(k, g, 30 + 6 * Math.sin(f / t.frames * TAU * 2), 6)),
  bomb_lie_gear: (k) => lying(k, 0.3, (g) => gear(k, g, 17, 9, 'gold')),
  bomb_lie_cog: (k) => lying(k, 0.8, (g) => gear(k, g, 11, 7, 'steel')),
  bomb_lie_spring: (k) => lying(k, 1.1, (g) => coil(k, g, 30, 6)),
  bomb_scorch(k, f, t) {  // osmalona posadzka: sadza w promieniach, żar w pęknięciach stygnie
    const hot = 1 - clamp(f / 7), n = 120;
    for (const [R, tone, z] of [[1, 0.12, -20], [0.72, 0, -18]]) {
      plate(k, Array.from({ length: n }, (_, i) => { const a = i / n * TAU; return pol(116 * R * (0.72 + 0.34 * noise3(Math.cos(a) * 5, Math.sin(a) * 5, R * 9) + 0.12 * hash3(i, 3, 3)), a, 0.56); }), z, { ramp: tone ? 'grey' : 'ink', part: 1, flat: tone });
    }
    for (let i = 0; i < 15; i++) {
      const a = i / 15 * TAU + 0.2 * hash3(i, 1, 1), l = lerp(46, 92, hash3(i, 9, 2)), P = [0.08, 0.4, 0.7, 1].map((q, j) => pol(l * q, a + (hash3(i, j, 8) - 0.5) * 0.5, 0.56));
      if (hot > 0) blade(k, P, (q) => 2.6 * (1 - q) + 0.4, -10, { ramp: 'cloth', part: 1, flat: clamp(hot * 0.95 - 0.25 * hash3(i, f, 1) + 0.12) });
    }
    for (let i = 0; i < 22; i++) { const [x, y] = pol(100 * Math.sqrt(hash3(i, 5, 6)), i * 2.4, 0.56); if (hash3(i, f, 6) < hot) ball(k, x, y, 0, 1.9, { ramp: 'cloth', part: 1, flat: 0.85 }); }
  },
  bomb_jolt(k, f) {  // trafiony stwór: rozbłysk i iskry
    const u = f / 7, R = 27 * (1 - 0.5 * u);
    if (f < 4) { const s = (q) => Array.from({ length: 18 }, (_, i) => pol(R * q * (i % 2 ? 0.45 : lerp(0.8, 1.15, hash3(i, f, 2))), i / 18 * TAU + f * 0.2)); plate(k, s(1.25), 10, { ramp: 'cloth', part: 1, flat: 0.62 }); plate(k, s(0.85), 14, { ramp: 'cloth', part: 1, flat: 1 }); }
    for (let i = 0; i < 14; i++) { const a = i / 14 * TAU + hash3(i, 1, 1), v = lerp(24, 38, hash3(i, 2, 1)), r = v * ease(u * 1.5 + 0.2); ball(k, ...pol(r, a), 20, 2.8 * (1.05 - u), { ramp: 'cloth', part: 2, flat: lerp(0.95, 0.5, u) }); }
  },
  rat_claw_a: (k, f, t) => claw(k, f, t, 0.12),
  rat_claw_b: (k, f, t) => claw(k, f, t, 0.72),
  rat_brawl(k, f, t) {
    const u = f / (t.frames - 1), grow = f < 1 ? 0.7 : 1.08 - 0.25 * u, r = rng(11);
    for (let i = 0; i < 15; i++) {
      const a = i / 15 * TAU + f * 0.42, rad = (i % 3 ? 25 : 13) * grow, s = lerp(8, 13, r()) * grow * (1 - 0.55 * u ** 2);
      const [x, y] = pol(rad, a, 0.72); ball(k, x, y, i % 3 ? 0 : 4, s, { ramp: 'grey', part: 1, tone: 1.5, scale: [1, 0.9, 0.6] });
    }
    if (u < 0.8) for (let i = 0; i < 4; i++) {  // łapy i pazury wypadają z kłębu na zmianę
      const a = i * 1.7 + Math.floor(f / 2) * 1.25, out = (f + i) % 2 ? 31 : 25, [x, y] = pol(out * grow, a, 0.75);
      fist(k, x, y, 16 + i, a, 0.85, 6 + i * 4);
    }
    if (f < 2) { const R = f ? 30 : 22, s = Array.from({ length: 20 }, (_, i) => pol(i % 2 ? R * 0.42 : R * (0.8 + 0.3 * hash3(i, 1, 1)), i / 20 * TAU)); plate(k, s, 40, { ramp: 'bone', part: 28, flat: 1 }); plate(k, s.map(([x, y]) => [x * 1.25, y * 1.25]), 38, { ramp: 'red', part: 28, flat: 0.75 }); }
    spray(k, 5, 20, 0.05 + f * 0.055, { v0: 50, v1: 120, g: 110, s: 4.4, life: 0.6 });
  },
  rat_slash(k, f, t) {
    const run = ease((f + 1) / 3), old = clamp((f - 2) / 5);
    for (let i = 0; i < 3; i++) {
      const P = [], off = (i - 1) * 11;
      for (let j = 0; j <= 14; j++) { const u = lerp(old * 0.7, run, j / 14); P.push([lerp(-25, 25, u) + off * 0.55, lerp(27, -27, u) + off + Math.sin(u * 3.1) * 7]); }
      const w = (u) => 4.4 * (1 - old * 0.75) * Math.sin(Math.PI * clamp(0.06 + u * 0.9));
      blade(k, P, (u) => w(u) + 1.4, 4, { ramp: 'red', part: 1, flat: 0.55 });
      if (f < 5) blade(k, P, (u) => w(u) * 0.6, 6, { ramp: 'bone', part: 1, flat: 1 });
    }
    spray(k, 23, 16, 0.04 + f * 0.05, { a0: -1.4, a1: 2.6, v0: 40, v1: 95, s: 3.8 });
  },
  rat_folder: (k, f, t) => tumbling(k, f, t, (g) => {
    k.plate([[-15, -11], [15, -11], [15, 9], [2, 9], [-1, 12], [-13, 12], [-15, 10]], { to: g, ramp: 'wood', part: 1, tone: 1.2, h: 1.5, bevel: 0.5 });
    k.plate([[-12, -8], [13, -8], [15, 6], [8, 4], [3, 8], [-4, 5], [-11, 8]], { to: g, ramp: 'paper', part: 2, tone: 1.2, h: 0.6, bevel: 0, pos: [1, 3, 2.4] });
    k.plate([[-15, -11], [15, -11], [16, 5], [9, 3], [2, 6], [-7, 4], [-14, 6]], { to: g, ramp: 'wood', part: 3, tone: 1.35, h: 1, bevel: 0.4, pos: [0, -1, 4] });
    k.plate([[4, -8], [11, -8], [11, -3], [4, -3]], { to: g, ramp: 'red', part: 4, h: 0.5, bevel: 0, pos: [0, 0, 5.6] });
  }),
  rat_tie: (k, f, t) => tumbling(k, f, t, (g) => {
    const b = Math.sin(f / t.frames * TAU) * 5;
    k.plate([[-4, 20], [4, 20], [3, 14], [-3, 14]], { to: g, ramp: 'red', part: 1, tone: 1.1, h: 2, bevel: 0.5 });
    k.plate([[-3, 14], [3, 14], [5 + b * 0.5, 0], [6 + b, -13], [b, -20], [-6 + b, -13], [-5 + b * 0.5, 0]], { to: g, ramp: 'red', part: 2, h: 1.2, bevel: 0.4 });
    for (const y of [8, 0, -8]) k.plate([[-4 + b * 0.4, y - 2.5], [4 + b * 0.4, y + 1.5], [4 + b * 0.4, y + 3.5], [-4 + b * 0.4, y - 0.5]], { to: g, ramp: 'ink', part: 2, h: 0.5, bevel: 0, pos: [0, 0, 2] });
  }),
  rat_card: (k, f, t) => tumbling(k, f, t, (g) => {
    k.plate([[-9, -13], [-2, -12], [1, -9], [4, -13], [9, -12], [9, 13], [-9, 13]], { to: g, ramp: 'paper', part: 1, tone: 1.2, h: 1, bevel: 0.3 });
    k.plate([[-3, 11], [3, 11], [3, 16], [-3, 16]], { to: g, ramp: 'steel', part: 2, h: 1.5, bevel: 0.3 });
    k.ball(3.2, { to: g, ramp: 'ink', part: 1, pos: [0, 5, 1.5], scale: [1, 1, 0.3] });
    k.plate([[-6, -3], [-4, 1], [4, 1], [6, -3]], { to: g, ramp: 'ink', part: 1, h: 0.5, bevel: 0, pos: [0, 0, 1.6] });
    k.plate([[-6, -8], [2, -8], [2, -6], [-6, -6]], { to: g, ramp: 'red', part: 1, h: 0.5, bevel: 0, pos: [0, 0, 1.6] });
  }),
  rat_lie_folder: (k) => lying(k, 0.5, (g) => {
    k.plate([[-16, -11], [16, -11], [16, 9], [3, 9], [0, 12], [-13, 12], [-16, 10]], { to: g, ramp: 'wood', part: 1, tone: 1.4, h: 1.5, bevel: 0.5 });
    k.plate([[-6, -13], [21, -9], [19, 7], [8, 6], [2, 10], [-9, 6]], { to: g, ramp: 'paper', part: 2, tone: 1.3, h: 0.6, bevel: 0, pos: [0, 0, 2.4] });
    k.plate([[2, -5], [10, -4], [9, 1], [1, 0]], { to: g, ramp: 'red', part: 2, h: 0.5, bevel: 0, pos: [0, 0, 3.4] });
  }),
  rat_lie_tie: (k) => lying(k, -0.9, (g) => {
    k.plate([[-3, 18], [4, 17], [3, 11], [-2, 12]], { to: g, ramp: 'red', part: 1, tone: 1.3, h: 2, bevel: 0.5 });
    k.plate([[-2, 12], [3, 11], [9, 1], [5, -13], [-2, -19], [-8, -11], [-1, 0]], { to: g, ramp: 'red', part: 2, tone: 1.1, h: 1.2, bevel: 0.4 });
    for (const y of [6, -2, -9]) k.plate([[-6, y - 2], [7, y + 1], [7, y + 3], [-6, y]], { to: g, ramp: 'ink', part: 2, h: 0.5, bevel: 0, pos: [0, 0, 2] });
  }),
  rat_lie_card: (k) => lying(k, 0.35, (g) => {
    k.plate([[-9, -13], [-2, -12], [1, -9], [4, -13], [9, -12], [9, 13], [-9, 13]], { to: g, ramp: 'paper', part: 1, tone: 1.4, h: 1, bevel: 0.3 });
    k.ball(3.2, { to: g, ramp: 'ink', part: 1, pos: [0, 5, 1.5], scale: [1, 1, 0.3] });
    k.plate([[-6, -3], [-4, 1], [4, 1], [6, -3]], { to: g, ramp: 'ink', part: 1, h: 0.5, bevel: 0, pos: [0, 0, 1.6] });
    k.plate([[-9, -12], [-2, -12], [1, -9], [6, -5], [-9, -6]], { to: g, ramp: 'red', part: 1, h: 0.5, bevel: 0, pos: [0, 0, 1.6] });
  }),
  blame_stamp(k, f) {
    const HIT = 5, y = f < HIT ? 372 * (1 - (f / HIT) ** 2) : f < 12 ? [0, 3, 0, 1, 0, 0, 0][f - HIT] : 385 * ((f - 11) / 6) ** 1.7, sq = f === HIT ? 0.9 : 1;
    const g = new THREE.Group(); g.position.set(f === HIT + 1 ? 2 : 0, y, 30); g.rotation.x = 0.42; g.scale.set(2 - sq, sq, 1); k.root.add(g);
    const turn = (prof, o) => k.add(new THREE.LatheGeometry(prof.map(([r, h]) => new THREE.Vector2(r, h)), 96), { to: g, ...o });
    turn([[0, 0], [50, 0], [52, 3], [52, 25], [49, 29], [30, 31]], { ramp: 'steel', part: 1, tone: 0.9 });
    turn([[52.2, 3], [55, 4], [55, 9], [52.2, 10]], { ramp: 'red', part: 2, tone: 0.8 });
    turn([[52.2, 20], [54, 21], [54, 25], [52, 26]], { ramp: 'gold', part: 8, tone: 0.8 });
    turn([[30, 31], [24, 34], [17, 37], [15, 40]], { ramp: 'grey', part: 3, tone: 1.4 });
    turn([[17, 40], [20, 43], [20, 48], [16, 51]], { ramp: 'gold', part: 4, tone: 0.9 });
    turn([[13, 51], [11, 62], [14, 78], [21, 92], [23, 104], [18, 116], [8, 122], [0, 123]], { ramp: 'wood', part: 5, tone: 1.1 });
    for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; k.ball(3, { to: g, ramp: 'bone', part: 6, pos: [Math.cos(a) * 42, 30, Math.sin(a) * 42] }); }
    k.ball(13, { to: g, ramp: 'bone', part: 7, tone: 1.1, pos: [0, 68, 17], scale: [1, 1, 0.6] });  // czaszka na trzonku
    k.plate([[-7, -8], [7, -8], [6, -17], [-6, -17]], { to: g, ramp: 'bone', part: 7, h: 4, bevel: 1, pos: [0, 68, 18] });
    for (const e of [-1, 1]) k.ball(3.8, { to: g, ramp: 'ink', part: 7, pos: [e * 5, 67, 25], scale: [1, 1.1, 0.4] });
    if (f < HIT) for (const [x, w] of [[-46, 2.2], [-22, 1.4], [24, 1.4], [48, 2.2]]) blade(k, [[x, y + 40], [x, y + 90], [x, y + 170]], (u) => w * (1 - u), 2, { ramp: 'red', part: 20, flat: 0.6 });
    if (f >= HIT && f < HIT + 6) {  // korona laku i pył wokół stopy
      const u = (f - HIT) / 5, R = lerp(52, 88, ease(u + 0.15));
      const n = 40, s = 5.4 * (1.1 - u);
      for (let i = 0; i < n; i++) {
        const a = (i + 0.7 * hash3(i, 4, 4)) / n * TAU, h = hash3(i, 2, 5) ** 2, up = 58 * Math.sin(Math.PI * clamp(u * 0.9 + 0.2)) * h, [x, yy] = pol(R * lerp(0.95, 1.06, hash3(i, 9, 1)), a, 0.42);
        const z = Math.sin(a) < 0 ? 95 : -40, m = Math.max(2, Math.ceil(up / 3));
        ball(k, x, yy, z, s * lerp(0.8, 1.3, hash3(i, 6, 6)), { ramp: 'red', part: 22, tone: 0.9 });  // wał przy posadzce
        for (let j = 1; j <= m; j++) ball(k, x * (1 + 0.1 * h * (j / m) ** 2), yy + up * j / m, z, s * lerp(0.85, 0.3, j / m), { ramp: 'red', part: 22 });
      }
      spray(k, 71, 26, 0.04 + u * 0.4, { a0: 0.2, a1: 2.75, v0: 90, v1: 230, g: 260, s: 5.5, life: 0.5 });
    }
    if (f === HIT) for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, [x, yy] = pol(58, a, 0.42), [p, q] = pol(100 - 14 * (i % 2), a, 0.42); blade(k, [[x, yy], [(x + p) / 2, (yy + q) / 2], [p, q]], (u) => 3.4 * (1 - u), -60, { ramp: 'bone', part: 24, flat: 1 }); }
  },
  blame_seal(k, f, t) {
    const hot = 0.5 + 0.5 * Math.sin(f / t.frames * TAU);
    for (let i = 0; i < 9; i++) {  // pęknięcia posadzki
      const a = i / 9 * TAU + 0.3, l = lerp(56, 72, hash3(i, 1, 9)), P = [0.7, 0.82, 0.9, 1].map((u, j) => { const [x, y] = pol(l * u, a + (hash3(i, j, 2) - 0.5) * 0.22, 0.56); return [x, y]; });
      blade(k, P, (u) => 2.6 * (1 - u), -4, { ramp: 'red', part: 20, flat: lerp(0.25, 0.6, hot) });
    }
    seal(k, 46, 0.56, hot);
  },
  // rzędy: 0 ogniwo płasko, 1 bokiem (stal), 2–3 to samo rozżarzone; kolumna = kąt i·180°/16
  blame_link(k, f) { const row = Math.floor(f / 16); link(k, 0, 0, (f % 16) / 16 * Math.PI, row % 2 === 0, row > 1 ? 1.35 : 0.95, row > 1 ? 'red' : 'steel'); },
  blame_cuff(k, f) {
    const o = { ramp: f ? 'red' : 'steel', tone: f ? 1.3 : 1 };
    const g = new THREE.Group(); g.rotation.x = 1.15; k.root.add(g);
    k.add(new THREE.TorusGeometry(20, 3, 16, 72), { to: g, ...o, part: 1 });
    for (const a of [-2.2, -0.95]) k.ball(3.6, { to: g, ramp: 'bone', part: 2, pos: [Math.cos(a) * 20, Math.sin(a) * 20, 2] });
  },
  blame_jolt(k, f) {
    const u = f / 8, R = lerp(10, 33, ease(u + 0.1));
    for (let i = 0; i < 22; i++) { const a = i / 22 * TAU, [x, y] = pol(R, a, 0.8); if (hash3(i, 7, 3) > u * 0.8) ball(k, x, y, 0, 3.8 * (1.1 - u), { ramp: 'red', part: 1, tone: 1.2 }); }
    if (f < 3) { const s = Array.from({ length: 16 }, (_, i) => pol((i % 2 ? 5 : 16) * (1 - f * 0.2), i / 16 * TAU + 0.2)); plate(k, s, 20, { ramp: 'bone', part: 2, flat: 1 }); plate(k, s.map(([x, y]) => [x * 1.35, y * 1.35]), 18, { ramp: 'red', part: 2, flat: 0.75 }); }
    spray(k, 41, 18, 0.05 + f * 0.05, { v0: 40, v1: 105, s: 4 });
  },
  storm_brain_a: (k, f, t) => cloud(k, f, t, 1, [[-38, 4, 40, 31], [36, 6, 42, 32], [-2, 14, 38, 34], [-60, -8, 20, 17], [61, -8, 20, 17], [4, -12, 40, 24]]),
  storm_brain_b: (k, f, t) => cloud(k, f, t, 2, [[-32, 0, 34, 28], [28, 6, 38, 32], [54, -8, 15, 14], [-8, -10, 34, 22]]),
  storm_brain_c: (k, f, t) => cloud(k, f, t, 3, [[-22, 2, 28, 25], [20, 2, 30, 26], [0, -9, 28, 18]]),
  storm_charge(k, f) {
    const u = f / 13, on = f < 10;
    for (const [R, o] of [[lerp(18, 54, ease(u * 1.4)), 0.7], [lerp(10, 40, ease(u * 1.1)), 1]]) {  // obręcze na posadzce
      const n = 44, P = Array.from({ length: n + 1 }, (_, i) => { const a = i / n * TAU, j = R + (hash3(i % n, f, 4) - 0.5) * 5; return pol(j, a, 0.42); });
      if (f < 11) for (let i = 0; i < n; i += 11) if (hash3(i, f, R > 30 ? 1 : 2) > u * 0.7) blade(k, P.slice(i, i + 11), () => 1.9 * (1 - u * 0.6), 0, { ramp: 'red', part: 1, flat: o });
    }
    if (on) for (let i = 0; i < 6; i++) {  // dendryty pną się po pułapce
      const e = i % 2 ? 1 : -1, x = e * lerp(30, 46, hash3(i, 3, 3)), h = lerp(35, 82, ease((f + 1) / 4)) * lerp(0.7, 1, hash3(i, 5, 1));
      if (hash3(i, f, 8) > u * 0.75) zap(k, x, -4 + (i % 3) * 5, x + e * lerp(-10, 8, hash3(i, f, 1)), h, 2.6 * (1 - u * 0.5), 100 + i * 7 + Math.floor(f / 2) * 31, 10, 2);
    }
    for (let i = 0; i < 9; i++) { const r = hash3(i, 1, 1), a = i / 9 * TAU, y = -6 + 80 * u * lerp(0.6, 1.2, r); ball(k, Math.cos(a) * 44, y, 8, 2.6 * (1 - u), { ramp: 'cloth', part: 6, tone: 1.2 }); }
  },
  storm_drip(k, f) {
    const s = Math.sin(f / 6 * TAU);
    k.ball(6, { ramp: 'cloth', part: 1, tone: 0.9, scale: [1 - s * 0.12, 1.1 + s * 0.12, 0.8], pos: [0, -4, 0] });
    k.ball(3.6, { ramp: 'cloth', part: 1, tone: 1.2, pos: [s, 3, 1] }); k.ball(1.9, { ramp: 'hide', part: 2, pos: [-s, 9, 0] }); k.ball(1.2, { ramp: 'hide', part: 2, pos: [s, 13, 0] });
  },
  storm_splat(k, f) {
    const u = f / 8, R = lerp(8, 23, ease(u * 2));
    for (let i = 0; i < 12; i++) { const a = i / 12 * TAU, [x, y] = pol(R * lerp(0.5, 1, hash3(i, 1, 6)), a, 0.4); ball(k, x, y - 4, 0, lerp(3, 5.5, hash3(i, 2, 2)), { ramp: 'hide', part: 1, tone: 0.9, scale: [1.5, 0.6, 0.4] }); }
    for (let i = 0; i < 4; i++) ball(k, (i - 1.5) * 8, -3 + (i % 2) * 3, 4, 3.6 - i * 0.4, { ramp: 'cloth', part: 2, tone: 1.1, scale: [1.2, 0.7, 0.6] });
    if (f < 5) spray(k, 9, 10, 0.03 + f * 0.05, { y: -3, a0: 0.4, a1: 2.3, v0: 30, v1: 80, s: 2.8, ramp: 'hide' });
  },
};
/** Chmura z płatów mózgu: tętni, między płatami przeskakuje prąd, od spodu zwisają strzępy. */
function cloud(k, f, t, seed, list) {
  const u = f / t.frames * TAU;
  list.forEach(([x, y, rx, ry], i) => { const b = 1 + 0.035 * Math.sin(u + i * 1.9); lobe(k, x, y + Math.sin(u + i) * 1.2, i * 9, rx * b, ry * b, seed * 5 + i, 1 + i, i < 3 ? 1 : 0.9); });
  const low = list[list.length - 1];
  for (let i = 0; i < 4 + list.length; i++) {
    const x = low[0] + (i / (3 + list.length) - 0.5) * low[2] * 3.1, l = 7 + 9 * hash3(i, seed, 1) + 2 * Math.sin(u + i * 2), y = low[1] - low[3] * 0.62 + Math.abs(x - low[0]) * 0.16;
    k.tube([[x, y, 20], [x + 1.5, y - l * 0.5, 22], [x + Math.sin(u + i) * 1.5, y - l, 20]], 1.9 - 0.1 * i % 1, { ramp: 'cloth', part: 12, tone: 0.8 });
    ball(k, x + Math.sin(u + i) * 1.5, y - l, 21, 2.6, { ramp: 'cloth', part: 12, tone: 1 });
  }
  for (let i = 0; i < 3; i++) if ((f + i * 3) % 4 < 2) {
    const a = list[i % list.length], b = list[(i + 1) % list.length];
    zap(k, a[0], a[1] + a[3] * 0.4 * (i - 1), b[0], b[1] - b[3] * 0.3, 1.9, seed * 100 + i * 13 + f, 90, 3);
  }
}
export const kinds = Object.keys(SCENES);

let ren;
export function shot(name, f, t) {
  const k = new Icon(), W = t.w * SS, H = t.h * SS;
  const add = k.add.bind(k);
  k.add = (geo, o = {}) => {  // hide = rampa cloth z osobnym numerem; flat = barwa bez światła
    const m = add(geo, { ...o, ramp: o.ramp === 'hide' ? 'wood' : o.ramp });
    if (o.flat !== undefined) { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color().setScalar(o.flat ** 2.2), side: THREE.DoubleSide }); m.castShadow = false; }
    return m;
  };
  SCENES[name](k, f, t);
  ren ??= new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
  ren.setSize(W, H, false); ren.setClearColor(0, 0); ren.outputColorSpace = THREE.SRGBColorSpace;
  ren.shadowMap.enabled = true; ren.shadowMap.type = THREE.PCFSoftShadowMap;
  const scene = new THREE.Scene(), cam = new THREE.OrthographicCamera(-t.at[0], t.w - t.at[0], t.at[1], t.at[1] - t.h, 1, 1200);
  cam.position.z = 600;
  const key = new THREE.DirectionalLight(0xffffff, 2.6), s = Math.max(t.w, t.h);
  key.position.set(-300, 340, 360); key.castShadow = true; key.shadow.mapSize.set(1024, 1024); key.shadow.normalBias = 0.6;
  Object.assign(key.shadow.camera, { left: -s, right: s, top: s, bottom: -s, near: 1, far: 1400 });
  const sky = new THREE.HemisphereLight(0xffffff, 0x222222, 0.7); sky.position.set(-1, 1, 0.4);
  scene.add(key, sky, k.root);
  ren.render(scene, cam);
  const lum = ren.domElement.toDataURL();
  ren.outputColorSpace = THREE.LinearSRGBColorSpace;
  k.root.traverse((m) => {
    if (!m.isMesh) return;
    const u = m.userData, v = new THREE.Vector3(u.ramp * 8 / 255, (u.part % 32) * 8 / 255, 1);
    m.material = new THREE.ShaderMaterial({ uniforms: { v: { value: v } }, side: THREE.DoubleSide,
      vertexShader: 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'uniform vec3 v;void main(){gl_FragColor=vec4(v,1.);}' });
  });
  ren.render(scene, cam);
  const id = ren.domElement.toDataURL();
  key.shadow.map?.dispose();
  return { lum, id };
}
