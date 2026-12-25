// Zapowiedzi fal v2: tabliczki na środek pola, pasy pod sztandar i zawieszka ze stoperem (pismo składa pack.py). 1 jednostka = 1 komórka (2 px), y w górę, z do widza.
// Przebiegi: id (materiał + numer części), dep (głębokość), key (światło z lewej-góry + zaciemnienie).
// Kolory, kontur, iskry i zużycie tuszu nadaje pack.py. Ostatnia klatka taśmy = obraz spoczynku.
import * as THREE from 'three';

const S = 4;
// materiały (muszą się zgadzać z pack.py)
const M = { iron: 1, stone: 2, brass: 3, field: 4, wax: 5, cloth: 6, paper: 7, ink: 8, ember: 9, wood: 10, horn: 11, sand: 12, glass: 13, dark: 14, steel: 15, lamp: 16 };
// wymiary w komórkach: w, h – obraz spoczynku; px, pt, pb – margines klatki z boków, u góry i na dole (muszą się zgadzać z pack.py)
const K = {
  start: { w: 210, h: 32, px: 24, pt: 14, pb: 14, n: 6 }, miniboss: { w: 256, h: 32, px: 24, pt: 14, pb: 14, n: 8 }, boss: { w: 300, h: 32, px: 26, pt: 14, pb: 14, n: 8 },
  start_strip: { w: 450, h: 36, px: 6, pt: 26, pb: 10, n: 6 }, miniboss_strip: { w: 450, h: 36, px: 6, pt: 26, pb: 10, n: 8 }, boss_strip: { w: 450, h: 36, px: 6, pt: 26, pb: 10, n: 8 },
  prep: { w: 210, h: 32, px: 4, pt: 18, pb: 6, n: 6 },
};
window.kinds = Object.fromEntries(Object.entries(K).map(([k, v]) => [k, v.n]));
// ruch: s – skala (lot ku ścianie), sy – spłaszczenie, rx/rz – przechył, dx/dy – wstrząs w komórkach; od uderzenia bez obrotu
const FLY = [{ s: 1.14, rx: -.35, rz: .035, dy: 4 }, { s: 1.06, rx: -.16, rz: .015, dy: 2 }, { sy: .94, dy: -2 }];
const DROP = [{ dy: 22 }, { dy: 9 }, { dy: -3 }];             // pas i zawieszka: opuszczane na łańcuchach spod sztandaru
const TAIL = [{ dy: 1 }, { dy: -1 }, {}];
const cold = (l) => l.map((f) => ({ ...f, seal: 0, eye: 0 }));
const EVIL = [{ dy: 1, seal: 0, eye: 0 }, { dy: -1, seal: 1.7, eye: 0 }, { seal: .94, eye: 0 }, { seal: 1, eye: 1 }, {}];
const MOVE = {
  start: [...FLY, ...TAIL], miniboss: [...cold(FLY), ...EVIL], boss: [...cold(FLY), ...EVIL],
  start_strip: [...DROP, ...TAIL], miniboss_strip: [...cold(DROP), ...EVIL], boss_strip: [...cold(DROP), ...EVIL],
  prep: [{ dy: 16 }, { dy: 6 }, { dy: -2 }, ...TAIL],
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
  const lamp = (x, y, w, h, on = true) => { frame(x - w, x + w, y - h, y + h, 2.4, 6, 12, 2.5, 'steel'); box(x - w + 2, x + w - 2, y - h + 2, y + h - 2, 6, 8, on ? 'lamp' : 'dark'); for (const a of [-1, 0, 1]) box(x + a * w * .42 - .6, x + a * w * .42 + .6, y - h + 2, y + h - 2, 9, 10.5); };
  const bolts = (list, z, q, m) => list.forEach(([x, y]) => nut(x, y, z, q, m));
  const eye = f.eye ?? 1, sk = f.seal ?? 1;

  // pole na napis w mosiężnej ramce: x0..x1, y0..y1 = samo pole
  const plate = (x0, x1, y0, y1, z = 5, m = 'brass') => { frame(x0 - 2, x1 + 2, y0 - 2, y1 + 2, 2, z, z + 3, 2, m, .8); field(x0, x1, y0, y1, z + .6); };
  const body = (x0, x1, y0, y1, k, mat = 'stone') => { slab(cut(x0, x1, y0, y1, k), 0, 5, mat, 1.8); frame(x0 + 1, x1 - 1, y0 + 1, y1 - 1, 2.6, 4, 8, k - .5, 'steel', 1); };
  const vent = (x, y, n, h) => { for (let i = 0; i < n; i++) { const q = x + (i - (n - 1) / 2) * 5; box(q - 1.2, q + 1.2, y - h, y + h, 5, 5.4, 'dark'); } };
  const strip = kind.endsWith('_strip');
  if (strip) for (const x of [125, 325]) { chain([[x, 100, 3], [x, 34, 3]], 1.9); box(x - 4, x + 4, 29, 33.5, 1, 8.6, 'steel'); }

  if (kind === 'start') {
    body(1, 209, 2, 31, 5, 'iron'); plate(39, 201, 8, 25);
    disc(19, 16, 2, 9, 14.6, 'iron', g, 13.8); ring(19, 16, 9, 12.4, 1.5, 'brass'); disc(19, 16, 8, 9.2, 11.6, 'field');
  }
  if (kind === 'miniboss') {
    body(12, 255, 2, 30, 6); plate(43, 165, 8, 24); plate(172, 230, 8, 24, 5, 'steel');
    disc(20, 16, 3, 9, 16, 'iron', g, 15, 8).rotation.y = Math.PI / 8; ring(20, 16, 9, 12.6, 1.4, 'brass'); disc(20, 16, 8, 9.2, 12, 'dark');
    head(20, 12.4, 9, .58, eye, false); seal(243, 18, 9, .84, sk, 12);
  }
  if (kind === 'boss') {
    body(3, 297, 2, 30, 6); plate(86, 210, 8, 24); plate(217, 275, 8, 24, 5, 'steel');
    lamp(14, 16, 8, 10.5, !!eye); lamp(286, 16, 8, 10.5, !!eye); head(52, 13, 9, .62, eye, true);
  }
  if (kind === 'start_strip') {
    body(2, 448, 2, 31, 6, 'iron'); plate(126, 324, 8, 25);
    for (const x of [105, 345]) { disc(x, 16.5, 2, 9, 15, 'iron', g, 14); ring(x, 16.5, 9, 12.4, 1.5, 'brass'); disc(x, 16.5, 8, 9.2, 11.6, 'field'); }
    mark(345, 16.5, 9, .72, 'brass', g, .5, false);
    for (const x of [22, 428]) { vent(x, 16.5, 5, 6); } for (const s of [0, 1]) chain([[s ? 410 : 40, 25, 8], [s ? 387 : 63, 18, 9], [s ? 364 : 86, 25, 8]], 1.8);
    bolts([40, 86, 364, 410].map((x) => [x, 25]), 9, 2, 'brass');
  }
  if (kind === 'miniboss_strip') {
    body(2, 448, 2, 31, 6); plate(126, 324, 8, 25); plate(338, 400, 8, 25, 5, 'steel');
    disc(97, 16.5, 3, 9, 17, 'iron', g, 16, 8).rotation.y = Math.PI / 8; ring(97, 16.5, 9, 13, 1.4, 'brass'); disc(97, 16.5, 8, 9.2, 12.4, 'dark');
    head(97, 13, 9, .64, eye, false); seal(424, 18, 9, .9, sk, 13);
    chain([[14, 25, 8], [44, 15, 9], [76, 25, 8]], 2); bolts([[14, 25], [76, 25]], 9, 2, 'brass');
  }
  if (kind === 'boss_strip') {
    body(2, 448, 2, 31, 6); plate(58, 188, 8, 25); plate(262, 392, 8, 25);
    for (const x of [19, 431]) lamp(x, 16.5, 11, 11.5, !!eye);
    slab(cut(197, 253, 1, 32, 7), 5, 9, 'iron', 1.6); head(225, 13.6, 11, .7, eye, true);
    for (const x of [43, 407]) seal(x, 19, 9, .86, sk, 13);
  }
  if (kind === 'prep') {
    for (const x of [62, 182]) { chain([[x, 80, 3], [x, 29, 3]], 1.7); box(x - 3, x + 3, 25, 29, 1, 8.4, 'steel'); }
    body(14, 208, 1, 27, 5, 'iron'); plate(56, 202, 6, 22);
    disc(17, 13.5, 2, 8, 14, 'iron', g, 13);                       // stoper rysuje pack.py
    slab(cut(36, 50, 6, 22, 3), 4, 7.4, 'brass', 1); for (const x of [40.5, 45.5]) box(x - 1.5, x + 1.5, 9, 19, 7, 7.6, 'field');   // znak pauzy
  }
  // ruch całości wokół środka
  const o = new THREE.Group(); g.position.set(-c.w / 2, -c.h / 2, 0); o.add(g);
  const s = f.s ?? 1; o.scale.set(s, s * (f.sy ?? 1), s); o.rotation.set(f.rx ?? 0, 0, f.rz ?? 0); o.position.set(f.dx ?? 0, f.dy ?? 0, 0);
  return o;
}

window.shoot = (kind, i) => {
  const c = K[kind], W = c.w + 2 * c.px, H = c.h + c.pt + c.pb, w = W * S, h = H * S, out = {};
  r.setSize(w, h);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600), scene = new THREE.Scene(), g = build(kind, MOVE[kind][i]);
  const cy = (c.pt - c.pb) / 2; cam.position.set(0, cy, 300); cam.lookAt(0, cy, 0); scene.add(g);
  const each = (fn) => g.traverse((m) => { if (m.isMesh) fn(m); }), snap = (k) => { r.render(scene, cam); out[k] = r.domElement.toDataURL('image/png'); };
  each((m) => { const u = m.userData; m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(u.mat / 255, (u.part & 255) / 255, (u.part >> 8) / 255), side: 2 }); }); snap('id');
  const dep = new THREE.ShaderMaterial({ side: 2, vertexShader: 'varying float z; void main(){ vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'varying float z; void main(){ gl_FragColor = vec4(vec3((z + 340.) / 160.), 1.); }' });
  each((m) => { m.material = dep; }); snap('dep');
  const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
  each((m) => { m.material = lam; m.castShadow = m.receiveShadow = true; });
  const gl = r.getContext(), buf = new Uint8Array(w * h * 4), acc = new Float32Array(w * h);
  const sun = new THREE.DirectionalLight(0xffffff, 1); scene.add(sun, sun.target);
  sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .35;
  Object.assign(sun.shadow.camera, { left: -W * .56, right: W * .56, top: W * .42, bottom: -W * .42, near: 1, far: 700 });
  const shot = (d, q) => { sun.position.copy(d.normalize()).multiplyScalar(320); sun.intensity = Math.PI * .9; r.render(scene, cam); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, buf); for (let k = 0; k < w * h; k++) acc[k] += buf[k * 4] / 255 * q; };
  for (let k = 0; k < 4; k++) shot(new THREE.Vector3(-.6 + .05 * Math.cos(k * 1.57), .78 + .05 * Math.sin(k * 1.57), .5), .72 / 4);
  const n = 22; for (let k = 0; k < n; k++) { const z = .12 + .86 * (k + .5) / n, a = k * 2.39996, q = Math.sqrt(1 - z * z); shot(new THREE.Vector3(Math.cos(a) * q, Math.sin(a) * q + .25, z), .62 / n); }
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const cx = cv.getContext('2d'), im = cx.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = Math.min(255, acc[(h - 1 - y) * w + x] * 255), o = (y * w + x) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = v; im.data[o + 3] = 255; }
  cx.putImageData(im, 0, 0); out.key = cv.toDataURL('image/png');
  return out;
};
