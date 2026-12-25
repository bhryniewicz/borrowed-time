// Wyrwa hordy. 1 jednostka = 1 komórka (2 px gry), posadzka y = 0, środek krateru = (0,0,0) = kotwica klatki.
// Render to dane: id (część, głębokość), nrm (normalna kamery), pos (świat; dla szczeliny i krateru: u, t, szerokość).
import * as THREE from 'three';

export const S = 4, PITCH = 0.42;
export const STRIPS = {
  boss: { n: 8, w: 160, h: 180, ax: 80, ay: 148 }, boss_loop: { n: 6, w: 160, h: 180, ax: 80, ay: 148 }, boss_close: { n: 8, w: 160, h: 180, ax: 80, ay: 148 },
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
// pokrywa bossa: y – wysokość spodu, tx/tz – przechył; ends – [promień, wysokość] kolców łańcuchów, sag – zwis (+) / podrzut (−)
const DIAG = [.62, Math.PI - .62, Math.PI + .62, TAU - .62];
const CLOSE = { y: [105, 88, 54, 21, 1.2, 5, 1.8, 1.2], tx: [.17, -.13, .1, -.05, 0, .035, 0, 0], tz: [-.15, .13, -.08, .05, 0, -.045, .015, 0],
  tall: [.9, .72, .42, .15, 0, 0, 0, 0], wide: [.98, 1.05, 1.2, 1.4, 0, 0, 0, 0], shard: [1, .9, .7, .4, 0, 0, 0, 0], grow: [.85, .65, .42, .25, 0, 0, 0, 0],
  lift: [1, .95, .8, .55, .22, .26, .18, .16], horn: [.9, .62, .3, .08, 0, 0, 0, 0], ends: [[60, 52], [70, 0], [70, 0], [70, 0], [70, 0], [70, 0], [70, 0], [70, 0]], sag: [9, 3, 1, 5, 6, -7, 2, 0] };
function bigLid(root, f) {
  const g = new THREE.Group(); g.position.y = CLOSE.y[f]; g.rotation.set(CLOSE.tx[f], 0, CLOSE.tz[f]); root.add(g);
  const cyl = (r0, r1, h, yy, id, n = 64) => { const m = mesh(new THREE.CylinderGeometry(r0, r1, h, n), id); m.position.y = yy; g.add(m); };
  cyl(53, 56, 8, 4, 10); cyl(48, 48, 2, 8.6, 130); cyl(44.5, 44.5, 2.4, 8.8, 11); cyl(31, 31, 1.6, 10.2, 131); cyl(28.5, 28.5, 2, 10.4, 12);
  const bar = (x, z, w, d) => { const m = mesh(new THREE.BoxGeometry(w, 2.4, d), BASE.glyph); m.position.set(x, 12.4, z); g.add(m); };
  bar(0, 0, 8, 50); bar(0, -8, 32, 9);
  for (let i = 0; i < 12; i++) { // rygle
    const b = new THREE.Group(); b.rotation.y = -(i + .5) / 12 * TAU;
    const m = mesh(new THREE.BoxGeometry(11, 9, 9), 14 + i); m.position.set(52, 5.6, 0); b.add(m);
    const c = mesh(new THREE.SphereGeometry(2.6, 10, 8), 132 + i % 8); c.position.set(53, 10.6, 0); b.add(c); g.add(b);
  }
  g.updateMatrixWorld(true);
  DIAG.forEach((a, j) => {
    const L = (r, y) => new THREE.Vector3(Math.cos(a) * r, y, Math.sin(a) * r), wld = (r, y) => L(r, y).applyMatrix4(g.matrixWorld);
    const [er, eh] = CLOSE.ends[f], end = L(er, eh + 3), rim = wld(58, 10), sag = CLOSE.sag[f], pts = [];
    for (let i = 0; i <= 20; i++) { const t = i / 20, p = end.clone().lerp(rim, t); p.y = Math.max(2, p.y - sag * Math.sin(Math.PI * t)); pts.push(p); }
    const hump = Math.max(0, -sag);
    for (let i = 1; i <= 12; i++) { const t = i / 12; pts.push(wld(lerp(58, 25, t), 11.5 + 1.4 * Math.min(1, t * 2) + hump * Math.sin(Math.PI * t))); }
    chain(root, pts, 40 + j * 4);
    // kolec z okuciem wbity w posadzkę
    const s = new THREE.Group(); s.position.copy(L(er, eh)); s.rotation.y = -a; const up = eh > 0;
    const k1 = mesh(new THREE.BoxGeometry(9, 5, 9), 30 + j); k1.position.y = 2; s.add(k1);
    const k2 = mesh(new THREE.CylinderGeometry(2.8, 2.8, 2.4, 12), 132 + j); k2.position.y = 5.4; s.add(k2);
    if (up) { const k3 = mesh(new THREE.CylinderGeometry(3.4, .2, 13, 8), 34 + j); k3.position.y = -6.5; s.add(k3); }
    root.add(s);
    if (f === 1) for (let i = 0; i < 6; i++) { const b = rnd(i + j * 9) * TAU, r = 6 + 5 * rnd(i + 60); const m = mesh(flat(new THREE.IcosahedronGeometry(1.1 + 1.3 * rnd(i + j))), nid('stone', 60)); m.position.set(Math.cos(a) * er + Math.cos(b) * r, 2 + 9 * rnd(i + 33 + j), Math.sin(a) * er + Math.sin(b) * r); root.add(m); }
  });
}
function chain(g, pts, id) { // ogniwa co stałą długość, na przemian płasko i na sztorc
  const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + pts[i].distanceTo(pts[i - 1]));
  const T = cum[cum.length - 1], n = Math.max(2, Math.round(T / 5.4)), at = (d) => { let i = 1; while (i < pts.length - 1 && cum[i] < d) i++; return pts[i - 1].clone().lerp(pts[i], (d - cum[i - 1]) / Math.max(.001, cum[i] - cum[i - 1])); };
  for (let i = 0; i < n; i++) {
    const p = at((i + .5) / n * T), t = at(Math.min(T, (i + 1) / n * T)).sub(at(i / n * T)).normalize();
    const side = new THREE.Vector3(0, 1, 0).cross(t).normalize(); if (side.lengthSq() < .1) side.set(1, 0, 0); const up = t.clone().cross(side);
    const m = mesh(new THREE.TorusGeometry(2.5, .95, 8, 16).scale(1.45, 1, 1), id + i % 2); m.applyMatrix4(new THREE.Matrix4().makeBasis(t, i % 2 ? side : up, i % 2 ? up : side.clone().negate()).setPosition(p)); g.add(m);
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
  const g = new THREE.Group(), cl = kind === 'boss_close', lp = kind === 'boss_loop', k = 1.4;
  // boss: jak w fx_wave_entry; pętla i zamknięcie zaczynają od fazy ostatniej klatki otwarcia (5/6)
  const at = (n) => kind === 'boss' ? OPEN[n][f] : cl && CLOSE[n] ? CLOSE[n][f] : cl && n === 'hole' ? (f < 4 ? 1 : 0) : n === 'burst' ? 0 : 1;
  const ph = kind === 'boss' ? (((f - 8) % 6) + 6) % 6 / 6 : ((5 + f) % 6) / 6, W = 27, H = 124, R = 47;
  const c = { k, W, H, R, seg: 19, seed: 4, ph, slabs: 15, wide: at('wide'), tall: at('tall'), shard: at('shard'), burst: at('burst') * k, hole: at('hole'), lift: at('lift'), closing: cl };
  const grow = at('grow');
  cracks(g, { cracks: 11, r0: R * .8 * (cl ? 1 : Math.max(c.hole, 0)) || 1, crackLen: R * (kind === 'boss' && f === 0 ? 1.35 : .75) * at('len'), crackW: cl && f > 4 ? [1.1, .85, .65][f - 5] : 1.4 });
  crater(g, c);
  if (c.tall > 0) { const r = new THREE.Group(); r.position.set(0, 0, -5); r.rotation.y = .22; rift(r, c); g.add(r); }
  if (grow > .05) ecto(g, ectoPaths(k, H * c.tall, W * c.wide).filter((_, i) => !cl || i !== 4), ph, grow, k);
  horns(g, { horn: at('horn') });
  if (kind === 'boss' && f > 0 && f < 6) debris(g, k, [0, .12, .3, .5, .72, .92][f], R * 1.35);
  if (cl) {
    bigLid(g, f);
    if (f >= 4) { // ektoplazma wyciśnięta spod pokrywy
      const j = f - 4, q = [1.25, 1.1, .7, .35][j];
      for (let i = 0; i < 22; i++) {
        if (j > 1 && i % (j + 1)) continue;
        const a = i / 22 * TAU + .1, out = [57, 62, 65, 66][j], m = mesh(new THREE.SphereGeometry((2.2 + 3.2 * rnd(i + 400)) * q, 12, 8), 160 + i);
        m.scale.set([2.6, 1.9, 1.3, 1][j], [.7, 1, 1.3, 1.2][j], [1.3, 1.1, 1, 1][j]); m.rotation.y = -a; // rozbryzg na boki, potem strzępy w górę
        m.position.set(Math.cos(a) * out, [4, 9, 15, 21][j] * (.4 + rnd(i + 420)), Math.sin(a) * out); g.add(m);
      }
    }
    if (f === 4 || f === 5) debris(g, 1.1, f === 4 ? .22 : .6, 58);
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
