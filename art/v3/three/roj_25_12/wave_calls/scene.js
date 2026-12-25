// Zapowiedzi fal: tabliczki, pismo ze stemplem i zawieszka. 1 jednostka = 1 komórka (2 px), y w górę, z do widza.
// Przebiegi: id (materiał + numer części), dep (głębokość), key (światło z lewej-góry + zaciemnienie).
// Kolory, kontur, iskry i zużycie tuszu nadaje pack.py. Ostatnia klatka taśmy = obraz spoczynku.
import * as THREE from 'three';

const S = 4;
// materiały (muszą się zgadzać z pack.py)
const M = { iron: 1, stone: 2, brass: 3, field: 4, wax: 5, cloth: 6, paper: 7, ink: 8, ember: 9, wood: 10, horn: 11, sand: 12, glass: 13, dark: 14, steel: 15 };
// wymiary: w, h – obraz spoczynku; px, py – margines klatki taśmy (muszą się zgadzać z pack.py)
const K = {
  start: { w: 260, h: 70, px: 30, py: 15, n: 6 }, cleared: { w: 190, h: 76, px: 20, py: 18, n: 6 },
  miniboss: { w: 300, h: 90, px: 26, py: 13, n: 8 }, boss: { w: 360, h: 112, px: 30, py: 14, n: 8 },
  prep: { w: 210, h: 48, px: 0, py: 0, n: 1 },
};
window.kinds = Object.fromEntries(Object.entries(K).map(([k, v]) => [k, v.n]));
// ruch: s – skala (lot ku ścianie), sy – spłaszczenie, rx/rz – przechył, dx/dy – wstrząs w komórkach; od uderzenia bez obrotu
const FLY = [{ s: 1.2, rx: -.35, rz: .06, dy: 5 }, { s: 1.09, rx: -.16, rz: .025, dy: 2 }, { s: 1, sy: .95, dy: -2 }];
const MOVE = {
  start: [...FLY, { dx: 1, dy: 1 }, { dx: -1 }, {}],
  miniboss: [...FLY.map((f) => ({ ...f, s: 1 + (f.s - 1) * .8, seal: 0, eye: 0 })), { dx: 1, dy: 1, seal: 0, eye: 0 }, { dx: -1, seal: 1.7 }, { dy: -1, seal: .94 }, { seal: 1, eye: 1 }, {}],
  boss: [...FLY.map((f) => ({ ...f, s: 1 + (f.s - 1) * .72, seal: 0, eye: 0 })), { dx: 2, dy: 1, seal: 0, eye: 0 }, { dx: -1, seal: 1.7, eye: 0 }, { dy: -1, seal: .94, eye: 0 }, { seal: 1, eye: 1 }, {}],
  cleared: [{ st: 1 }, { st: .45 }, { st: 0, dy: -1 }, { st: .5, ink: 1 }, { st: 1.15, ink: 1 }, { ink: 1 }],
  prep: [{}],
};

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;

function build(kind, f) {
  const c = K[kind], g = new THREE.Group(); let part = 0;
  const add = (geo, mat, x = 0, y = 0, z = 0, p = g) => { const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData = { mat: M[mat], part: ++part }; p.add(m); return m; };
  const box = (x0, x1, y0, y1, z0, z1, mat = 'iron', p = g) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), mat, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, p);
  const poly = (pts) => { const s = new THREE.Shape(); pts.forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y))); s.closePath(); return s; };
  const cut = (x0, x1, y0, y1, k) => [[x0 + k, y0], [x1 - k, y0], [x1, y0 + k], [x1, y1 - k], [x1 - k, y1], [x0 + k, y1], [x0, y1 - k], [x0, y0 + k]];
  // płyta z fazą; z0..z1, faza b wchodzi do środka obrysu
  const slab = (pts, z0, z1, mat = 'iron', b = 1.5, holes = [], p = g, x = 0, y = 0) => { const s = poly(pts); for (const h of holes) s.holes.push(Array.isArray(h) ? poly(h) : h);
    return add(new THREE.ExtrudeGeometry(s, { depth: z1 - z0 - b, bevelEnabled: b > 0, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 1, curveSegments: 28 }), mat, x, y, z0, p); };
  const disc = (x, y, z0, z1, rad, mat = 'iron', p = g, r1 = rad, seg = 40) => { const m = add(new THREE.CylinderGeometry(r1, rad, z1 - z0, seg), mat, x, y, (z0 + z1) / 2, p); m.rotation.x = Math.PI / 2; return m; };
  const ring = (x, y, z, rad, t, mat = 'iron', p = g) => add(new THREE.TorusGeometry(rad, t, 12, 48), mat, x, y, z, p);
  const nut = (x, y, z, q = 1.7, mat = 'steel', p = g) => { const m = add(new THREE.SphereGeometry(q, 14, 10), mat, x, y, z, p); m.scale.z = .7; return m; };
  const frame = (x0, x1, y0, y1, t, z0, z1, k, mat, b = 1.2) => slab(cut(x0, x1, y0, y1, k), z0, z1, mat, b, [cut(x0 + t, x1 - t, y0 + t, y1 - t, Math.max(k - t * .5, .01))]);
  const field = (x0, x1, y0, y1, z) => box(x0, x1, y0, y1, z - 1, z, 'field');
  // róg: rura zwężana ku końcowi, z karbami
  const horn = (pts, r0, mat = 'horn', p = g, flat = 1, notch = .09) => { const cv = new THREE.CatmullRomCurve3(pts.map((q) => new THREE.Vector3(...q))), n = 60, k = 14, geo = new THREE.TubeGeometry(cv, n, r0, k), a = geo.attributes.position, v = new THREE.Vector3();
    for (let i = 0; i <= n; i++) { const t = i / n, o = cv.getPointAt(t), q = Math.pow(1 - t, .75) * (1 + (i % 6 < 2 ? -notch : notch)) + .05; for (let j = 0; j <= k; j++) { const l = i * (k + 1) + j; v.fromBufferAttribute(a, l).sub(o).multiplyScalar(q); a.setXYZ(l, o.x + v.x, o.y + v.y, o.z + v.z * flat); } }
    geo.computeVertexNormals(); return add(geo, mat, 0, 0, 0, p); };
  // łańcuch po łamanej/krzywej: ogniwa na przemian płasko i na sztorc
  const chain = (pts, q = 2.3, p = g) => { const cv = new THREE.CatmullRomCurve3(pts.map((v) => new THREE.Vector3(...v)), false, 'centripetal'), n = Math.round(cv.getLength() / (q * 2.05));
    for (let i = 0; i <= n; i++) { const o = cv.getPointAt(i / n), d = cv.getTangentAt(i / n), m = add(new THREE.TorusGeometry(q, q * .36, 8, 18), 'steel', o.x, o.y, o.z, p); m.scale.y = 1.4; m.rotation.order = 'ZYX'; m.rotation.z = Math.atan2(d.y, d.x) - Math.PI / 2; m.rotation.y = i % 2 ? 1.25 : .12; } };
  // znak firmy: rogata tarcza z gwoździem w pierścieniu
  const mark = (x, y, z, q, mat, p = g, flat = .4, rim = true) => { const o = new THREE.Group(); o.position.set(x, y, z); o.scale.set(q, q, q * flat); p.add(o);
    if (rim) slab(circle(17), 0, 3, mat, .5, [circlePath(14.4)], o);
    slab([[-6.4, 1.5], [-2, 3.6], [2, 3.6], [6.4, 1.5], [5, -5], [0, -11.4], [-5, -5]], 0, 3, mat, .5, [[[-1.1, .6], [1.1, .6], [.8, -6], [0, -7.6], [-.8, -6]]], o);
    for (const s of [-1, 1]) slab([[2.4, 5], [6.4, 3.4], [10.2, 4.6], [11.4, 8.6], [8.2, 12], [8.6, 8.8], [7, 6.9], [4.6, 7]].map(([a, b]) => [a * s, b]), 0, 3, mat, .4, [], o);
    return o; };
  const circle = (q) => Array.from({ length: 48 }, (_, i) => [Math.cos(i / 24 * Math.PI) * q, Math.sin(i / 24 * Math.PI) * q]);
  const circlePath = (q) => circle(q);
  // pieczęć lakowa z dwiema wstążkami
  const seal = (x, y, z, q, k, len = 20) => { if (!k) return; const o = new THREE.Group(); o.position.set(x, y, z + (k > 1 ? 14 : 0)); o.scale.set(q * k, q * k, 1); g.add(o);
    if (k <= 1) for (const s of [-1, 1]) { const m = slab([[-3.4, 0], [3.4, 0], [3.2, -len], [0, -len + 3], [-3.2, -len]], -2, -.6, 'cloth', .3, [], o, s * 4, -4); m.rotation.z = s * .22; }
    const e = Array.from({ length: 40 }, (_, i) => { const a = i / 20 * Math.PI, w = 10.6 + Math.sin(a * 3 + 1) * .8 + Math.sin(a * 5 + 2) * .7; return [Math.cos(a) * w, Math.sin(a) * w]; });
    slab(e, 0, 4, 'wax', 1.8, [], o); ring(0, 0, 4, 7.2, .8, 'wax', o); mark(.2, .4, 3.6, .46, 'wax', o, 1.1, false); };
  // maska rogatego: brwi, oczy, krata ust
  const head = (x, y, z, q, eye, wide) => { const o = new THREE.Group(); o.position.set(x, y, z); o.scale.setScalar(q); g.add(o);
    for (const s of [-1, 1]) horn((wide ? [[7, 8, 2], [17, 13, 4], [30, 11, 6], [41, 13, 7], [46, 21, 6], [41, 27.5, 4]] : [[7, 8, 2], [15, 13, 4], [21, 19, 5], [21, 27, 4], [15, 31.5, 3]]).map(([a, b, d]) => [a * s, b, d]), wide ? 6 : 5, 'horn', o);
    slab([[-13, 11], [-6, 15], [0, 12], [6, 15], [13, 11], [15.5, 3], [11, -6], [7.5, -14], [0, -19], [-7.5, -14], [-11, -6], [-15.5, 3]], 0, 9, 'iron', 4, [], o);
    slab([[-2.2, 9], [0, 12.5], [2.2, 9], [1.6, 0], [3.4, -5], [0, -7], [-3.4, -5], [-1.6, 0]], 6, 12, 'steel', 1.4, [], o);
    for (const s of [-1, 1]) { slab([[2.6, 1.2], [11.6, 6], [10.6, 1], [5.5, -1.6]].map(([a, b]) => [a * s, b]), 9, 9.8, eye ? 'ember' : 'dark', 0, [], o);
      const b = slab([[1.8, 2.6], [12.6, 8.4], [13, 11], [2, 6]].map(([a, d]) => [a * s, d]), 7, 12, 'steel', 1, [], o); }
    for (const a of [-4.4, -1.5, 1.5, 4.4]) box(a - .7, a + .7, -14.5 + Math.abs(a) * .5, -9.4, 8.6, 9.6, 'dark', o); };
  // żarnik za kratą
  const lamp = (x, y, w, h, on = true) => { frame(x - w, x + w, y - h, y + h, 3, 6, 12, 2.5, 'steel'); box(x - w + 2, x + w - 2, y - h + 2, y + h - 2, 6, 8, on ? 'ember' : 'dark'); for (const a of [-1, 0, 1]) box(x + a * w * .42 - .6, x + a * w * .42 + .6, y - h + 2, y + h - 2, 9, 10.5); };
  const bolts = (list, z, q, m) => list.forEach(([x, y]) => nut(x, y, z, q, m));
  const eye = f.eye ?? 1, sk = f.seal ?? 1;

  if (kind === 'start') {
    slab(cut(3, 257, 4, 60, 7), 0, 5, 'iron', 2);
    frame(5, 255, 6, 58, 4, 4, 8, 6, 'steel', 1.3);
    for (const x of [67, 247]) box(x - 1, x + 1, 12, 52, 5, 6, 'dark');
    frame(70, 244, 13, 51, 3, 4, 7.6, 3, 'brass', 1); field(73, 241, 16, 48, 5.4);
    disc(36, 32, 2, 9, 27, 'iron', g, 25.5); ring(36, 32, 9, 21.5, 2.2, 'brass'); disc(36, 32, 8, 9.4, 20, 'field');
    for (let i = 0; i < 8; i++) { const a = (i + .5) / 4 * Math.PI; nut(36 + Math.cos(a) * 25, 32 + Math.sin(a) * 25, 9.4, 1.4); }
    bolts([[250, 11], [250, 53], [250, 32]], 8.4, 1.8, 'brass');
    // klips jak w podkładce do pism
    slab(cut(132, 182, 55, 64, 3), 7, 12, 'steel', 1.6); slab(cut(143, 171, 60, 68.6, 3), 5, 10, 'iron', 1.4, [cut(150, 164, 63, 66.5, 1)]);
    for (const x of [138, 176]) nut(x, 59.5, 12, 1.7, 'brass');
  }
  if (kind === 'miniboss') {
    slab(cut(8, 292, 7, 65, 9), 0, 6, 'stone', 2.4); slab([[60, 65], [96, 65], [90, 70], [66, 70]], 0, 5, 'stone', 1);
    frame(11, 289, 10, 62, 4.5, 5, 9.5, 8, 'steel', 1.5);
    frame(87, 275, 27, 57, 3, 5, 9, 3, 'brass', 1); field(90, 272, 30, 54, 6.4);
    frame(87, 189, 11.5, 25.5, 2, 5, 8.6, 2, 'steel', .8); field(89, 187, 13.5, 23.5, 6.4);
    disc(47, 38, 3, 9, 33, 'iron', g, 31, 8).rotation.y = Math.PI / 8; ring(47, 38, 9, 25, 2, 'brass'); disc(47, 38, 8, 9.2, 24, 'dark');
    head(47, 40, 10, 1.16, eye, false);
    chain([[84, 68, 11], [120, 60.5, 13], [180, 58.5, 13], [240, 61, 13], [280, 69, 11]], 2.4);
    for (const x of [84, 281]) { disc(x, 69, 6, 13, 4.6, 'iron'); nut(x, 69, 13.4, 2.2, 'brass'); }
    bolts([[283, 36], [283, 17], [198, 18.5], [214, 18.5], [230, 18.5]], 9.6, 1.9);
    seal(272, 19, 11, 1.02, sk, 11);
  }
  if (kind === 'boss') {
    // proporce za płytą, płyta w dwóch warstwach
    for (const s of [0, 1]) { const x = s ? 322 : 14; slab([[0, 0], [24, 0], [24, -66], [18, -60], [12, -70], [6, -61], [0, -66]].map(([a, b]) => [a, b + 74]), -4, -2.6, 'cloth', .4, [], g, x); }
    slab([[20, 18], [128, 18], [134, 12], [226, 12], [232, 18], [340, 18], [350, 28], [350, 66], [340, 76], [214, 76], [206, 83], [154, 83], [146, 76], [20, 76], [10, 66], [10, 28]], 0, 7, 'stone', 2.6);
    frame(14, 346, 21, 73, 5, 6, 11, 9, 'steel', 1.6);
    frame(61, 299, 25, 67, 3.4, 6, 11, 4, 'brass', 1.1); field(64.4, 295.6, 28.4, 63.6, 7.4);
    for (const x of [40, 320]) lamp(x, 50, 13, 14, !!eye);
    // tabliczka na liczbę
    slab(cut(132, 228, 3, 23, 4), 5, 13, 'iron', 1.6); frame(135, 225, 5, 21, 2, 12, 14.5, 3, 'brass', .8); field(137, 223, 7, 19, 13.4);
    head(180, 82, 12, 1.05, eye, true);
    for (const s of [-1, 1]) { const X = (a) => 180 + a * s;
      chain([[24, 74, 14], [60, 68, 16], [100, 69, 16], [136, 79, 13]].map(([a, b, d]) => [X(a), b, d]), 2.7);
      chain([[143, 79, 12], [156, 66, 14], [160, 48, 14], [156, 24, 13]].map(([a, b, d]) => [X(a), b, d]), 2.7);
      disc(X(140), 80, 5, 14, 6, 'iron'); nut(X(140), 80, 14.5, 2.8, 'brass');
      seal(X(138), 24, 15, 1.2, sk, 13); }
    bolts([[52, 26], [308, 26], [52, 68], [308, 68]], 11, 2);
  }
  if (kind === 'prep') {
    slab(cut(6, 204, 41, 46, 2), 0, 5, 'iron', 1.3); for (const x of [6, 204]) { disc(x, 43.5, 0, 6, 4, 'steel'); nut(x, 43.5, 6.4, 1.8, 'brass'); }
    for (const x of [28, 182]) { box(x - 3, x + 3, 40, 47, 0, 7, 'steel'); chain([[x, 40, 6], [x, 31, 6]], 1.9); }
    slab(cut(8, 202, 3, 33, 5), 0, 5, 'iron', 1.8); frame(10, 200, 5, 31, 2.6, 4, 7, 4, 'steel', 1);
    frame(49, 196, 7, 29, 2, 5, 7.6, 2, 'brass', .7); field(51, 194, 9, 27, 5.4);
    // klepsydra położona na boku: piasek nie spada
    disc(30, 18, 3, 7.4, 15.4, 'brass', g, 14.6); disc(30, 18, 6, 7.8, 13, 'field');
    const o = new THREE.Group(); o.position.set(30, 18, 14); o.rotation.z = Math.PI / 2; g.add(o);
    add(new THREE.LatheGeometry([[0, -8.6], [5.6, -8.6], [6.2, -6.4], [4.6, -3], [1, 0], [4.6, 3], [6.2, 6.4], [5.6, 8.6], [0, 8.6]].map(([a, b]) => new THREE.Vector2(a, b)), 28), 'glass', 0, 0, 0, o);
    for (const s of [-1, 1]) { add(new THREE.CylinderGeometry(7.8, 7.8, 2.4, 28), 'steel', 0, s * 9.8, 0, o);
      const m = slab([[-5, s * 8.4], [-5.2, s * 6.2], [-3.4, s * 3], [-.6, s * 1.6], [.4, s * 8.4]].map(([a, b]) => [a, b]), 6, 7.6, 'sand', 0, [], o); }
    }
  if (kind === 'cleared') {
    // pismo: arkusz z postrzępionym brzegiem i dwoma ćwiekami
    const e = [], rnd = (i) => (Math.sin(i * 12.9) * 43758.5) % 1; const L = [[5, 5], [185, 7], [184, 71], [6, 70]];
    L.forEach(([x, y], i) => { const [a, b] = L[(i + 1) % 4], n = i % 2 ? 9 : 26; for (let j = 0; j < n; j++) { const t = j / n, w = rnd(i * 40 + j) * 1.3; e.push([x + (a - x) * t + (i % 2 ? w : 0), y + (b - y) * t + (i % 2 ? 0 : w)]); } });
    slab(e, 0, 2, 'paper', .6);
    if (f.ink) { const fr = (x0, x1, y0, y1, t) => slab(cut(x0, x1, y0, y1, 3), 2, 2.4, 'ink', 0, [cut(x0 + t, x1 - t, y0 + t, y1 - t, 2)]);
      fr(11, 179, 11, 66, 2.6); fr(15.4, 174.6, 15.4, 61.6, 1.1); mark(39, 38.5, 2, 1.13, 'ink', g, .1);
      box(63, 168, 29, 30, 2, 2.4, 'ink'); }
    if (f.st !== undefined) { const o = new THREE.Group(), t = f.st; o.position.set(95 + t * 6, 38.5 + t * 8, 5 + t * 40); o.rotation.set(-.5 * t, 0, -.16 * t); o.scale.setScalar(1 + .1 * t); g.add(o);
      const l = f.ink ? .82 : 1; o.scale.multiplyScalar(l);
      slab(cut(-86, 86, -29, 29, 4), -3, 0, 'wax', 0, [], o); slab(cut(-87, 87, -30, 30, 5), 0, 8, 'wood', 2, [], o); 
      slab(cut(-80, 80, -23, 23, 4), 7, 11, 'iron', 1.6, [], o); for (const x of [-73, 73]) for (const y of [-16, 16]) nut(x, y, 11, 2.2, 'brass', o);
      mark(-46, 0, 10.4, 1.05, 'brass', o, .5); mark(46, 0, 10.4, 1.05, 'brass', o, .5);
      disc(0, 0, 10, 16, 17, 'brass', o, 15); const h = new THREE.Group(); h.position.set(0, 0, 15); h.rotation.x = -.95; o.add(h);
      const hd = add(new THREE.LatheGeometry([[0, 0], [8, 0], [6, 6], [5.5, 14], [9, 21], [11, 28], [9, 35], [4, 38], [0, 38.6]].map(([a, b]) => new THREE.Vector2(a, b)), 28), 'wood', 0, 0, 0, h); hd.rotation.x = Math.PI / 2;
      const cl = add(new THREE.CylinderGeometry(8.4, 8.4, 3, 28), 'brass', 0, 0, 2, h); cl.rotation.x = Math.PI / 2; }
  }
  // ruch całości wokół środka
  const o = new THREE.Group(); g.position.set(-c.w / 2, -c.h / 2, 0); o.add(g);
  const s = f.s ?? 1; o.scale.set(s, s * (f.sy ?? 1), s); o.rotation.set(f.rx ?? 0, 0, f.rz ?? 0); o.position.set(f.dx ?? 0, f.dy ?? 0, 0);
  return o;
}

window.shoot = (kind, i) => {
  const c = K[kind], W = c.w + 2 * c.px, H = c.h + 2 * c.py, w = W * S, h = H * S, out = {};
  r.setSize(w, h);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600), scene = new THREE.Scene(), g = build(kind, MOVE[kind][i]);
  cam.position.set(0, 0, 300); cam.lookAt(0, 0, 0); scene.add(g);
  const each = (fn) => g.traverse((m) => { if (m.isMesh) fn(m); }), snap = (k) => { r.render(scene, cam); out[k] = r.domElement.toDataURL('image/png'); };
  each((m) => { const u = m.userData; m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(u.mat / 255, (u.part & 255) / 255, (u.part >> 8) / 255), side: 2 }); }); snap('id');
  const dep = new THREE.ShaderMaterial({ side: 2, vertexShader: 'varying float z; void main(){ vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'varying float z; void main(){ gl_FragColor = vec4(vec3((z + 340.) / 160.), 1.); }' });
  each((m) => { m.material = dep; }); snap('dep');
  const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
  each((m) => { m.material = lam; m.castShadow = m.receiveShadow = true; });
  const gl = r.getContext(), buf = new Uint8Array(w * h * 4), acc = new Float32Array(w * h);
  const sun = new THREE.DirectionalLight(0xffffff, 1); scene.add(sun, sun.target);
  sun.castShadow = true; sun.shadow.mapSize.set(2048, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .35;
  Object.assign(sun.shadow.camera, { left: -W * .56, right: W * .56, top: H * .8, bottom: -H * .8, near: 1, far: 700 });
  const shot = (d, q) => { sun.position.copy(d.normalize()).multiplyScalar(320); sun.intensity = Math.PI * .9; r.render(scene, cam); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, buf); for (let k = 0; k < w * h; k++) acc[k] += buf[k * 4] / 255 * q; };
  for (let k = 0; k < 4; k++) shot(new THREE.Vector3(-.6 + .05 * Math.cos(k * 1.57), .78 + .05 * Math.sin(k * 1.57), .5), .72 / 4);
  const n = 22; for (let k = 0; k < n; k++) { const z = .12 + .86 * (k + .5) / n, a = k * 2.39996, q = Math.sqrt(1 - z * z); shot(new THREE.Vector3(Math.cos(a) * q, Math.sin(a) * q + .25, z), .62 / n); }
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const cx = cv.getContext('2d'), im = cx.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = Math.min(255, acc[(h - 1 - y) * w + x] * 255), o = (y * w + x) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = v; im.data[o + 3] = 255; }
  cx.putImageData(im, 0, 0); out.key = cv.toDataURL('image/png');
  return out;
};
