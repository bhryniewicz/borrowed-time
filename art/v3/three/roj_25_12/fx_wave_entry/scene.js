// Wyrwa hordy. 1 jednostka = 1 komórka (2 px gry), posadzka y = 0, środek krateru = (0,0,0) = kotwica klatki.
// Render to dane: id (część, głębokość), nrm (normalna kamery), pos (świat; dla szczeliny i krateru: u, t, szerokość).
import * as THREE from 'three';

export const S = 4, PITCH = 0.42;
export const STRIPS = {
  open: { n: 8, w: 100, h: 130, ax: 50, ay: 106 }, loop: { n: 6, w: 100, h: 130, ax: 50, ay: 106 },
  close: { n: 6, w: 100, h: 130, ax: 50, ay: 106 }, boss: { n: 8, w: 160, h: 180, ax: 80, ay: 148 },
  warn: { n: 6, w: 100, h: 60, ax: 50, ay: 30 },
};
const TAU = Math.PI * 2, BASE = { iron: 10, stone: 60, brass: 130, glyph: 140, rift: 150, hole: 151, crack: 152, ecto: 160, rune: 190, horn: 200 };
const rnd = (k) => { const v = Math.sin(k * 127.1 + 11.7) * 43758.5453; return v - Math.floor(v); };
const lerp = (a, b, t) => a + (b - a) * t;
let mats = [], cnt = {};
const nid = (m, span) => { cnt[m] = (cnt[m] ?? -1) + 1; return BASE[m] + (span ? cnt[m] % span : cnt[m]); };
function mat(id, uvw = false) {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id / 255 }, mode: { value: 0 } }, defines: uvw ? { UVW: 1 } : {},
    vertexShader: `${uvw ? 'attribute vec3 data;' : ''} varying vec3 n, w; varying float z; void main(){ n = normalMatrix * normal; vec4 q = modelMatrix * vec4(position, 1.);
      w = q.xyz / 256. + vec3(.5, .1, .5); ${uvw ? 'w = data;' : ''} vec4 p = viewMatrix * q; z = p.z + 300.; gl_Position = projectionMatrix * p; }`,
    fragmentShader: `uniform float id; uniform int mode; varying vec3 n, w; varying float z; void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k;
      gl_FragColor = mode == 0 ? vec4(id, z / 256. + .5, 0., 1.) : mode == 1 ? vec4(k * .5 + .5, 1.) : vec4(w, 1.); }` });
  mats.push(m); return m;
}
const mesh = (g, id, uvw) => new THREE.Mesh(g, mat(id, uvw));
const flat = (g) => { g = g.index ? g.toNonIndexed() : g; g.computeVertexNormals(); return g; };
const poly = (p) => new THREE.Shape(p.map(([x, y]) => new THREE.Vector2(x, y)));
/** Płyta z obrysu (x, z) o grubości d, wierzch na y = 0. */
const slabGeo = (p, d) => flat(new THREE.ExtrudeGeometry(poly(p), { depth: d, bevelEnabled: true, bevelSize: .5, bevelThickness: .5, bevelSegments: 1 }).rotateX(Math.PI / 2));

/** Szczelina: k – skala, wide – rozwarcie, tall – wysokość 0..1, ph – faza pętli 0..1. */
function riftEdge(t, side, c) {
  const i = Math.round(t * c.seg), jag = (rnd(i * 3.1 + side * 17 + c.seed) - .5) * (i % 2 ? 12 : 6) * c.k, fl = Math.sin(TAU * (c.ph + rnd(i + side * 40 + 5))) * .9 * c.k;
  const env = Math.pow(Math.sin(Math.PI * Math.pow(t * .93 + .07 * (1 - t), .72)), .8);
  const mid = (rnd(i * 1.7 + c.seed) - .5) * 9 * c.k * (1 - .35 * env) + 3 * c.k * t;
  const w = Math.max(.7, (c.W * env + (jag + fl) * Math.min(1, env * 1.6)) * c.wide);
  return [mid + side * (t > .985 ? .3 : w), w];
}
function rift(g, c) {
  const pos = [], dat = [], H = c.H * c.tall, Q = (t, u) => {
    const a = riftEdge(t, -1, c), b = riftEdge(t, 1, c), m = (a[0] + b[0]) / 2, h = (b[0] - a[0]) / 2;
    return [[m + u * h, t * H, 0], [u * .5 + .5, t, h / 64]];
  };
  for (let i = 0; i < c.seg; i++) for (const [u0, u1] of [[-1, 0], [0, 1]]) {
    const t0 = i / c.seg, t1 = (i + 1) / c.seg;
    for (const [t, u] of [[t0, u0], [t0, u1], [t1, u1], [t0, u0], [t1, u1], [t1, u0]]) { const [p, d] = Q(t, u); pos.push(...p); dat.push(...d); }
  }
  const o = new THREE.BufferGeometry();
  o.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); o.setAttribute('data', new THREE.Float32BufferAttribute(dat, 3)); o.computeVertexNormals();
  g.add(mesh(o, BASE.rift, true));
  // odłamki wypchnięte z krawędzi – skorupa rozdartego powietrza
  if (c.shard > 0) for (const s of [-1, 1]) for (let i = 1; i < c.seg - 1; i++) {
    const t = i / c.seg, [x] = riftEdge(t, s, { ...c, ph: rnd(i) }), r = rnd(i * 5 + s * 9 + 3);
    const len = (5 + 9 * r) * c.k * c.shard, wd = (2.6 + 2.6 * rnd(i * 7 + s)) * c.k;
    const e = flat(new THREE.CylinderGeometry(0, wd, len, 4, 1).translate(0, len / 2 - 1.2 * c.k, 0));
    const m = mesh(e, nid('stone', 60)); const up = lerp(-.25, 1.15, t) + (r - .5) * .7;
    m.position.set(x + s * (c.burst || 0) * (4 + 8 * r), t * H + Math.round(Math.sin(TAU * (c.ph + r))) * .6, 1.2); m.scale.z = .6;
    m.rotation.set(.2, r * 3, -s * (Math.PI / 2 - up)); m.rotation.order = 'ZXY'; g.add(m);
  }
}
function crater(g, c) { // otwór + podważone płyty
  const n = 44, pos = [], dat = [], R = (i) => c.R * c.hole * (.86 + .24 * rnd((i % n) + 60));
  if (c.hole > 0) {
    for (let i = 0; i < n; i++) for (const [r, j] of [[0, i], [R(i), i], [R(i + 1), i + 1]]) {
      const a = j / n * TAU; pos.push(Math.cos(a) * r, .2, Math.sin(a) * r); dat.push(r / (c.R * 1.1), (j / n) % 1, 0);
    }
    const o = new THREE.BufferGeometry(); o.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); o.setAttribute('data', new THREE.Float32BufferAttribute(dat, 3)); o.computeVertexNormals();
    g.add(mesh(o, BASE.hole, true));
  }
  if (c.lift > 0) {
    const m = c.slabs;
    for (let i = 0; i < m; i++) {
      if (c.lift < .5 && !c.closing && i % 3) continue; // płyty wyskakują po kolei
      const a = (i + .5 + (rnd(i + 9) - .5) * .35) / m * TAU, half = Math.PI / m * c.R * (.82 + .3 * rnd(i + 20)), L = c.R * (.3 + .16 * rnd(i + 31));
      const o = new THREE.Group(); o.rotation.y = -a;
      const h = mesh(slabGeo([[0, -half * 1.05], [-L * .8, -half * (.7 + .3 * rnd(i))], [-L, half * (.2 - .5 * rnd(i + 3))], [-L * .75, half * .8], [0, half]], 3.2 * c.k), nid('stone', 60));
      h.position.set(c.R * .92 + L * .62, 1 + c.lift, 0); h.rotation.z = -c.lift * (.35 + .4 * rnd(i + 77)); o.add(h); g.add(o);
    }
  }
}
function cracks(g, c) { // zygzaki żaru w posadzce
  for (let i = 0; i < c.cracks; i++) {
    let a = (i + rnd(i + 200) * .6) / c.cracks * TAU, x = Math.cos(a) * c.r0, z = Math.sin(a) * c.r0;
    const steps = 5, L = c.crackLen * (.6 + .5 * rnd(i + 210)) / steps;
    for (let k = 0; k < steps; k++) {
      const b = a + (rnd(i * 9 + k) - .5) * 1.7, nx = x + Math.cos(b) * L, nz = z + Math.sin(b) * L, w0 = (1.7 - k * .28) * (c.crackW ?? 1);
      const px = -Math.sin(b), pz = Math.cos(b), w1 = w0 - .28;
      g.add(mesh(slabGeo([[x + px * w0, z + pz * w0], [x - px * w0, z - pz * w0], [nx - px * w1, nz - pz * w1], [nx + px * w1, nz + pz * w1]], .1), BASE.crack));
      x = nx; z = nz;
    }
  }
}
/** Języki ektoplazmy: rura o falującym promieniu; zgrubienia suną o jedną długość fali na pętlę. data = (s, 0, 0). */
function ecto(g, paths, ph, grow, k) {
  paths.forEach(([pts, waves, r], j) => {
    const cv = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p))), N = 56, M = 12, L = [];
    for (let i = 0; i <= N; i++) {
      const s = i / N * Math.min(1, grow), p = cv.getPoint(s), q = s / grow;
      const w = r * Math.pow(1 - q, .75) * (.55 + .45 * Math.min(1, s * 5)) * (1 + .42 * Math.sin(TAU * (waves * s - ph + rnd(j)))), sway = 3.2 * k * s * Math.sin(TAU * (waves * .6 * s - ph + rnd(j + 7)));
      const ring = []; for (let m = 0; m < M; m++) { const a = m / M * TAU; ring.push([p.x + sway + Math.cos(a) * w, Math.max(.2, p.y + (j > 1 && j < 4 ? .5 : 0) * Math.sin(a) * w), p.z + Math.sin(a) * w]); }
      L.push([ring, s]);
    }
    const pos = [], dat = [];
    for (let i = 0; i < N; i++) for (let m = 0; m < M; m++) for (const [u, v] of [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]) { pos.push(...L[i + u][0][(m + v) % M]); dat.push(L[i + u][1], L[i + u][1] / grow, 0); }
    const o = new THREE.BufferGeometry(); o.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); o.setAttribute('data', new THREE.Float32BufferAttribute(dat, 3)); o.computeVertexNormals();
    g.add(mesh(o, nid('ecto', 30), true));
  });
}
const ectoPaths = (k, H, W) => [
  [[[-6, 1, 8], [-W - 4, H * .1, 6], [-W - 6, H * .3, 3], [-W - 1, H * .48, 3], [-W - 11, H * .66, 1], [-W - 7, H * .84, 0], [-W - 14, H * .98, 0]], 3, 6.4 * k],
  [[[6, 1, 8], [W + 5, H * .08, 7], [W + 9, H * .24, 4], [W + 4, H * .4, 3], [W + 15, H * .56, 2], [W + 12, H * .72, 0]], 3, 6.8 * k],
  [[[2, 3, 10], [15 * k, 8 * k, 20 * k], [27 * k, 9 * k, 25 * k], [37 * k, 5 * k, 24 * k], [47 * k, 2, 20 * k]], 2, 8.5 * k],
  [[[-2, 2, 9], [-13 * k, 3, 23 * k], [-26 * k, 2, 25 * k], [-39 * k, 1, 17 * k]], 2, 5.4 * k],
  [[[2, H * .9, -2], [5 * k, H, -2], [0, H * 1.1, -2], [7 * k, H * 1.24, -2]], 1.4, 4.4 * k],
  [[[W * .7, 4, 6], [W + 16 * k, H * .1, 6], [W + 14 * k, H * .22, 5], [W + 21 * k, H * .34, 4]], 1.5, 4 * k],
];
function horns(g, c) { // rogi z posadzki, tylko boss
  for (const [x, z, h, s] of [[-54, 6, 88, 1], [54, 6, 88, -1], [-40, 27, 40, 1], [40, 27, 40, -1], [-63, 18, 30, 1], [63, 18, 30, -1]]) {
    const up = h * c.horn; if (up < 2) continue;
    const pts = []; for (let i = 0; i <= 14; i++) { const t = i / 14; pts.push([x - s * Math.sin(t * 2.3) * h * .17 + s * t * t * h * .26, t * h - (h - up) - 2, z]); }
    const id = nid('horn', 20);
    for (let i = 0; i < 14; i++) {
      const A = new THREE.Vector3(...pts[i]), B = new THREE.Vector3(...pts[i + 1]), r0 = (1 - i / 14) * h * .1 + .5, r1 = (1 - (i + 1) / 14) * h * .1 + .2;
      if (B.y < 0) continue;
      const m = mesh(new THREE.CylinderGeometry(r1, r0 * (i % 2 ? 1 : 1.12), A.distanceTo(B) + .4, 12), id);
      m.position.copy(A).lerp(B, .5); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), B.clone().sub(A).normalize()); g.add(m);
    }
  }
}
function lid(y, tx, tz) { // pokrywa-pieczęć: żelazo, mosiężna obręcz, znak i osiem rygli
  const g = new THREE.Group(); g.position.y = y; g.rotation.set(tx, 0, tz);
  const cyl = (r0, r1, h, yy, id, n = 48) => { const m = mesh(new THREE.CylinderGeometry(r0, r1, h, n), id); m.position.y = yy; g.add(m); };
  cyl(37, 39, 5, 2.5, nid('iron')); cyl(33, 33, 1.4, 5.4, nid('brass')); cyl(29.5, 29.5, 1.6, 5.5, nid('iron'));
  const bar = (x, z, w, d) => { const m = mesh(new THREE.BoxGeometry(w, 1.6, d), BASE.glyph); m.position.set(x, 6.8, z); g.add(m); };
  bar(0, 0, 7, 46); bar(0, -7, 30, 8); for (const [x, z] of [[-18, 14], [18, 14]]) bar(x, z, 6, 6);
  for (let i = 0; i < 8; i++) {
    const a = (i + .5) / 8 * TAU, b = new THREE.Group(); b.rotation.y = -a; const id = nid('iron');
    const m = mesh(new THREE.BoxGeometry(9, 6, 8), id); m.position.set(36, 4, 0); b.add(m);
    const c = mesh(new THREE.SphereGeometry(2, 10, 8), nid('brass', 8)); c.position.set(37, 7.4, 0); b.add(c); g.add(b);
  }
  return g;
}
const GLY = [ // własne znaki: kreski [x0,y0,x1,y1]
  [[0, -6, 0, 6], [0, 6, 4, 3], [-4, -1, 4, -1]], [[-4, -6, 0, 6], [0, 6, 4, -6], [-4, 1, 4, 1]], [[-3, -6, -3, 6], [-3, 6, 4, 1], [4, 1, -3, -2]],
  [[-4, 6, 4, 6], [0, 6, 0, -6], [0, -6, 4, -3]], [[-4, -5, 4, 5], [-4, 5, 4, -5], [0, -6, 0, 6]], [[-3, 6, -3, -6], [3, 6, 3, -6], [-3, 0, 3, 3]],
  [[0, 6, 4, 0], [4, 0, 0, -6], [0, -6, -4, 0], [-4, 0, 0, 6]], [[-4, 6, 0, 0], [4, 6, 0, 0], [0, 0, 0, -6]],
];
function warn(g, f) {
  const c = { cracks: 7, r0: 1, crackLen: 24, crackW: .75 }; cracks(g, c);
  for (const [r0, r1] of [[43, 44.6], [24, 25.4]]) for (let i = 0; i < 8; i++) {
    const p = [], a0 = (i + .1) / 8 * TAU, a1 = (i + .9) / 8 * TAU; for (let k = 0; k <= 8; k++) { const a = lerp(a0, a1, k / 8); p.push([Math.cos(a) * r1, Math.sin(a) * r1]); }
    for (let k = 8; k >= 0; k--) { const a = lerp(a0, a1, k / 8); p.push([Math.cos(a) * r0, Math.sin(a) * r0]); }
    g.add(mesh(slabGeo(p, .1), BASE.crack));
  }
  GLY.slice(0, 6).forEach((s, i) => {
    const a = [30, 90, 150, 210, 270, 330][i] / 360 * TAU, o = new THREE.Group(), on = Math.max(0, Math.sin(TAU * (f / 6 + i * 5 / 12)));
    o.position.set(Math.cos(a) * 34 + (((f + i) % 2) ? .6 : -.6), .6 + on * 4.5, Math.sin(a) * 34); o.rotation.set(-Math.PI / 2 + .3, 0, (((f * 2 + i) % 3) - 1) * .06);
    for (const [x0, y0, x1, y1] of s) {
      const L = Math.hypot(x1 - x0, y1 - y0), m = mesh(new THREE.BoxGeometry(L + 1.5, 1.7, 1.4), BASE.rune + i); m.position.set((x0 + x1) / 2, (y0 + y1) / 2, 0); m.rotation.z = Math.atan2(y1 - y0, x1 - x0); o.add(m);
    }
    g.add(o);
  });
  for (let i = 0; i < 12; i++) { // podskakujące okruchy
    const a = rnd(i + 300) * TAU, r = 12 + 34 * rnd(i + 320), y = Math.abs(Math.sin(Math.PI * (f / 6 * (1 + i % 2) + rnd(i)))) * (3 + 5 * rnd(i + 5));
    const m = mesh(flat(new THREE.IcosahedronGeometry(1 + .9 * rnd(i + 8))), nid('stone', 60)); m.position.set(Math.cos(a) * r, 1 + y, Math.sin(a) * r); g.add(m);
  }
}
function debris(g, k, t, R) { // odłamki po wybuchu, t 0..1
  for (let i = 0; i < 16; i++) {
    const a = i / 16 * TAU + rnd(i), v = .5 + .5 * rnd(i + 50), r = R * (.5 + t * .65 * v), y = (t * 4 - t * t * 4) * 34 * k * v; if (y < 0) continue;
    const m = mesh(flat(new THREE.IcosahedronGeometry((1.4 + 1.8 * rnd(i + 90)) * k)), nid('stone', 60)); m.position.set(Math.cos(a) * r, y + 1, Math.sin(a) * r); m.rotation.set(i, t * 5, 0); g.add(m);
  }
}
const OPEN = { hole: [0, .4, .62, .85, 1, 1.06, 1, 1], lift: [0, .35, .7, .9, 1.15, 1.1, .95, 1], wide: [0, 0, .1, .34, .82, 1.16, .95, 1], tall: [0, 0, .74, 1.04, 1, 1, 1, 1],
  shard: [0, 0, 0, .55, 1.15, 1.1, 1, 1], burst: [0, 0, 0, 0, .35, .25, .08, 0], grow: [0, 0, .1, .28, .55, .82, 1, 1], len: [.55, 1, 1, 1, 1, 1, 1, 1], horn: [0, 0, .12, .4, .78, 1.06, 1, 1] };

function build(kind, f) {
  mats = []; cnt = {};
  const g = new THREE.Group(); if (kind === 'warn') { warn(g, f); return g; }
  const boss = kind === 'boss', k = boss ? 1.4 : 1, at = (n) => (kind === 'open' || boss ? OPEN[n][f] : { hole: 1, lift: 1, wide: 1, tall: 1, shard: 1, burst: 0, grow: 1, len: 1, horn: 0 }[n]);
  const ph = kind === 'open' || boss ? (((f - 8) % 6) + 6) % 6 / 6 : f / 6, W = boss ? 27 : 17.5, H = boss ? 124 : 88, R = boss ? 47 : 32;
  const c = { k, W, H, R, seg: boss ? 19 : 15, seed: boss ? 4 : 1, ph, slabs: boss ? 15 : 12, wide: at('wide'), tall: at('tall'), shard: at('shard'), burst: at('burst') * k, hole: at('hole'), lift: at('lift') };
  let grow = at('grow'), y = null;
  if (kind === 'close') {
    y = [84, 52, 22, 2.5, 4.5, 2.5][f]; const press = [1, .62, .28][f];
    if (f < 3) { c.tall = press; c.wide = [.96, 1.12, 1.3][f]; c.shard = [1, .8, .5][f]; grow = [.8, .5, .25][f]; } else { c.tall = 0; grow = 0; }
    c.closing = true; c.lift = [1, .9, .6, .22, .2, .16][f]; c.hole = f < 3 ? 1 : 0;
  }
  cracks(g, { cracks: boss ? 11 : 8, r0: c.hole > .3 ? R * .8 * c.hole : 1, crackLen: (c.hole > .3 ? R * .75 : R * 1.35) * at('len'), crackW: kind === 'close' && f > 3 ? [.6, .4][f - 4] : boss ? 1.4 : 1 });
  crater(g, c);
  if (c.tall > 0) { const r = new THREE.Group(); r.position.set(0, 0, -5); r.rotation.y = .22; rift(r, c); g.add(r); }
  if (grow > .05) ecto(g, ectoPaths(k, H * c.tall, W * c.wide), ph, grow, k);
  if (boss) horns(g, { horn: at('horn') });
  if ((kind === 'open' || boss) && f > 0 && f < 6) debris(g, k, [0, .12, .3, .5, .72, .92][f], R * 1.35);
  if (y !== null) {
    g.add(lid(y, [.2, -.12, .08, 0, .03, 0][f], [-.22, .14, -.07, 0, .04, 0][f]));
    if (f >= 3) { // ektoplazma wyciśnięta spod pokrywy
      const q = [1, .85, .4][f - 3], id = nid('ecto', 30);
      for (let i = 0; i < 18; i++) {
        const a = i / 18 * TAU + .1, out = [38, 44, 46][f - 3], w = (2.2 + 3.4 * rnd(i + 400)) * q; if (f === 5 && i % 3) continue;
        const m = mesh(new THREE.SphereGeometry(w, 12, 8), id); m.position.set(Math.cos(a) * out, [3, 7, 12][f - 3] * (.4 + rnd(i + 420)), Math.sin(a) * out); g.add(m);
      }
    }
    if (f === 3) debris(g, 1, .35, 36);
  }
  return g;
}

const cv = document.createElement('canvas'), gl = new THREE.WebGLRenderer({ canvas: cv, alpha: true, antialias: false, preserveDrawingBuffer: true });
gl.outputColorSpace = THREE.LinearSRGBColorSpace; gl.setClearColor(0, 0);
export function shoot(kind, f) {
  const s = STRIPS[kind], scene = new THREE.Scene(), g = build(kind, f); scene.add(g);
  gl.setSize(s.w * S, s.h * S, false);
  const cam = new THREE.OrthographicCamera(-s.ax, s.w - s.ax, s.ay, s.ay - s.h, 1, 700);
  cam.position.set(0, Math.sin(PITCH) * 300, Math.cos(PITCH) * 300); cam.lookAt(0, 0, 0);
  const out = {};
  ['id', 'nrm', 'pos'].forEach((n, i) => { mats.forEach((m) => { m.uniforms.mode.value = i; }); gl.render(scene, cam); out[n] = cv.toDataURL('image/png'); });
  g.traverse((o) => { o.geometry?.dispose(); }); mats.forEach((m) => m.dispose());
  return out;
}
