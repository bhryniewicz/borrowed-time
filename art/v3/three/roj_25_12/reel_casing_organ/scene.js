// Obudowa automatu „organy parowe”. 1 jednostka = 1 px panelu 519×1080 (y w dół), komórka = 2 px, rzut z przodu.
// st: { p: ciśnienie 0–1, w: obrót koła (rad), b: miechy 0–1 (1 = pełne), h: rogi 0–1, f: proporce 0–1 (1 = rozwinięte) }
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 4, CW = 260, CH = 540;
const M = { wall: 1, iron: 2, pipe: 3, red: 4, brass: 5, leather: 6, dark: 7, ember: 8, face: 9, ink: 10, horn: 11, cloth: 12, cross: 13, hot: 14, plate: 15, zone: 16, lip: 17 };
let scene, meshes, part, seed;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, -y, z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part };
  m.castShadow = m.receiveShadow = !o.flat;
  scene.add(m); meshes.push(m);
  return m;
}
/** Prostopadłościan z fazą; x0,y0,x1,y1 w px, z – przód. */
function slab(x0, y0, x1, y1, z, mat, o = {}) {
  const c = o.c ?? 2, k = o.k ?? 0, w = x1 - x0, h = y1 - y0, s = new T.Shape();
  const P = k ? [[k, 0], [w - k, 0], [w, k], [w, h - k], [w - k, h], [k, h], [0, h - k], [0, k]] : [[0, 0], [w, 0], [w, h], [0, h]];
  const q = P.map(([x, y]) => [Math.min(w - c, Math.max(c, x)), -Math.min(h - c, Math.max(c, y))]);
  q.forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  if (o.hole) { const [a, b, d, e] = [o.hole[0] - x0 - c, o.hole[1] - y0 - c, o.hole[2] - x0 + c, o.hole[3] - y0 + c], g = new T.Path();
    [[a, -b], [d, -b], [d, -e], [a, -e]].forEach((p, i) => (i ? g.lineTo(...p) : g.moveTo(...p))); s.holes.push(g); }
  return add(new T.ExtrudeGeometry(s, { depth: o.d ?? 10, bevelEnabled: true, bevelSize: c, bevelThickness: c, bevelSegments: 1 }), mat, x0, y0, z - (o.d ?? 10) - c, o);
}
const cyl = (r, h, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, h, o.seg || 32), mat, x, y, z, o);
const disc = (r, d, mat, x, y, z, o = {}) => cyl(r, d, mat, x, y, z, { seg: 56, ...o, r: [Math.PI / 2, 0, 0] });
const tor = (R, r, mat, x, y, z, o = {}) => add(new T.TorusGeometry(R, r, 12, 56), mat, x, y, z, o);
const hpipe = (x0, x1, y, r, z, mat = 'pipe') => cyl(r, x1 - x0, mat, (x0 + x1) / 2, y, z, { r: [0, 0, Math.PI / 2] });
const bolt = (x, y, z, mat = 'iron', r = 2.6) => add(new T.SphereGeometry(r, 14, 10), mat, x, y, z, { s: [1, 1, .6] });
const mir = (f) => { f(1, (x) => x); f(-1, (x) => 519 - x); };

function valve(x, y, z, R, a = 0, mat = 'red') {
  disc(5, 10, 'iron', x, y, z - 4);
  tor(R, R > 14 ? 3.6 : 2.8, mat, x, y, z);
  for (let i = 0; i < 2; i++) add(new T.BoxGeometry(R * 2, 4, 3), mat, x, y, z - .5, { r: [0, 0, a + i * Math.PI / 2], same: true });
  disc(4, 4, 'brass', x, y, z + 1);
}
/** Piszczałka: otwarty kielich u góry, wargi przy stopie. */
function pipe(x, top, bot, r, z, p, my) {
  cyl(r, bot - top, 'pipe', x, (top + bot) / 2, z);
  const tl = [Math.PI / 2 + .5, 0, 0];
  cyl(r + 3, 7, 'iron', x, top + 5, z);
  tor(r, 2.6, 'pipe', x, top, z + 1, { r: tl });
  add(new T.CircleGeometry(r - .5, 32), p > .75 ? 'hot' : 'dark', x, top, z + 2.5, { r: [-Math.PI / 2 + .5, 0, 0], flat: true });
  if (my) {   // wargi: ciemna szczelina i ostrołuk nad nią
    const s = new T.Shape(), w = r * .62, h = r * 1.9;
    s.moveTo(-w, 0); s.lineTo(w, 0); s.lineTo(w, h * .55); s.lineTo(0, h); s.lineTo(-w, h * .55);
    add(new T.ExtrudeGeometry(s, { depth: 1.5, bevelEnabled: false }), 'lip', x, my, z + r - 1);
    add(new T.BoxGeometry(w * 2 + 3, 7, 3), p > .4 ? 'hot' : 'dark', x, my + 4, z + r, { flat: true });
    add(new T.BoxGeometry(w * 2 + 5, 3, 5), 'iron', x, my + 9, z + r);
  }
}
/** Proporzec z rozdwojonym górnym brzegiem i strzępami, jak na dzisiejszym panelu. */
function banner(x, y, w, h, z, f) {
  hpipe(x - w / 2 - 5, x + w / 2 + 5, y, 3, z + 3, 'iron');
  bolt(x - w / 2 - 5, y, z + 3, 'brass', 3.4); bolt(x + w / 2 + 5, y, z + 3, 'brass', 3.4);
  if (f < .08) { hpipe(x - w / 2, x + w / 2, y + 3, 6, z + 2, 'cloth'); return; }
  const H = h * f, s = new T.Shape(), n = 6;
  s.moveTo(-w / 2, 0);
  s.lineTo(-w / 2, -H * .8);
  for (let i = 1; i < n; i++) s.lineTo(-w / 2 + w * i / n, -H * (i === 3 ? 1 : (.8 + .2 * (1 - Math.abs(i - 3) / 3)) - (i % 2 ? 0 : .045)));
  s.lineTo(w / 2, -H * .8); s.lineTo(w / 2, 0);
  const g = new T.ShapeGeometry(s, 1).toNonIndexed(), big = new T.PlaneGeometry(w, h, 24, 2);
  add(g, 'cloth', x, y, z, {});
  for (const [u, k] of [[-.3, .5], [.08, .35], [.36, .5]]) cyl(3, H * .78 * (k + .4), 'cloth', x + u * w, y + H * .39 * (k + .4), z - 1.6, { same: true });
  big.dispose();
  if (f > .6) { const cy = y + h * .38; slab(x - 2, cy - 18, x + 2, cy + 18, z + 3, 'cross', { d: 1, c: .5 }); slab(x - 12, cy - 9, x + 12, cy - 5, z + 3, 'cross', { d: 1, c: .5, same: true }); }
}
function horn(x, d, h) {
  // od barku łuku w bok i w górę; wysuwa się z gniazda (h)
  const c = new T.CatmullRomCurve3([[0, 0], [-26, -4], [-44, -30], [-44, -66], [-30, -104], [-22, -116]].map(([a, b], i) => new T.Vector3(a * d, -b, 24 + i * 2)));
  const n = 26, pts = c.getPoints(n);
  for (let i = 0; i < Math.floor(n * h); i++) {
    const a = pts[i], b = pts[i + 1], r0 = 15 * (1 - (i / n) * .93) + 1, m = a.clone().add(b).multiplyScalar(.5);
    const q = cyl(r0, a.distanceTo(b) + 2.5, 'horn', x + m.x, 150 - m.y, m.z, { top: Math.max(.6, r0 - 1.7), seg: 24, same: i % 4 !== 0 });
    q.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), b.clone().sub(a).normalize());
  }
  const cu = cyl(20, 10, 'iron', x + 2 * d, 151, 24); cu.rotation.z = Math.PI / 2;
  const cb = cyl(21, 4, 'brass', x - 4 * d, 151, 24); cb.rotation.z = Math.PI / 2;
}
function bellows(x, w, y0, y1, b) {
  const top = y0 + (1 - b) * 46, n = 7, h = (y1 - top) / n, r = w / 2 * Math.SQRT2;
  slab(x - w / 2 - 6, top - 14, x + w / 2 + 6, top, 40, 'iron', { d: 30 });
  for (let i = -1; i < 2; i++) bolt(x + i * w * .42, top - 7, 41, 'brass');
  for (let i = 0; i < n; i++) {
    const Y = top + i * h, q = Math.PI / 4;
    cyl(r, h / 2, 'leather', x, Y + h * .25, 0, { seg: 4, top: r * .84, r: [0, q, 0], s: [1, 1, .55] });
    cyl(r * .84, h / 2, 'leather', x, Y + h * .75, 0, { seg: 4, top: r, r: [0, q, 0], s: [1, 1, .55], same: true });
  }
  slab(x - w / 2 - 6, y1, x + w / 2 + 6, y1 + 14, 40, 'iron', { d: 30 });
}

function build(st) {
  seed = 4242;
  const { p, w, b, h, f } = st, hot = p > .6;
  add(new T.PlaneGeometry(540, 1100), 'dark', 260, 540, -40, { flat: true });
  for (let r = 0, y = -8; y < 1080; r++, y += 44) for (let x = -40 - (r % 2) * 36; x < 520; x += 74) slab(x + 2, y + 2, x + 72, y + 42, -20 + rnd() * 3, 'wall', { d: 6, c: 2.5 });

  mir((d, X) => {
    // piszczałki rosną ku środkowi; trzy długie stoją na wiatrownicy, dwie krótkie na belce nad bębnami
    pipe(X(14), 158, 384, 8.6, 6, p, 336); pipe(X(35), 112, 384, 9.6, 8, p, 322); pipe(X(57), 68, 384, 10, 10, p, 336);
    pipe(X(82), 34, 196, 10.5, 8, p, 158); pipe(X(107), 62, 196, 9.5, 5, p, 166);
    // spinka piszczałek
    slab(Math.min(X(2), X(70)), 236, Math.max(X(2), X(70)), 247, 26, 'iron', { d: 3 });
    for (const x of [24.5, 46]) bolt(X(x), 241, 27, 'brass', 2.4);
    // wiatrownica – czerwona emalia
    slab(Math.min(X(1), X(68)), 380, Math.max(X(1), X(68)), 418, 32, d > 0 ? 'red' : 'plate', { d: 24, c: 3 });
    slab(Math.min(X(-2), X(69)), 374, Math.max(X(-2), X(69)), 384, 36, 'iron', { d: 28 });
    slab(Math.min(X(-2), X(69)), 414, Math.max(X(-2), X(69)), 424, 36, 'iron', { d: 28 });
  });
  slab(33, 389, 37, 411, 35, 'cross', { d: 1, c: .6 }); slab(27, 395, 43, 399, 35, 'cross', { d: 1, c: .6, same: true });

  // łuk nad kapturem: żelazny ostrołuk, w kluczu zawór
  const arch = (hw, yt, s) => { s.moveTo(-hw, 0); s.quadraticCurveTo(-hw * .92, yt * .62, 0, yt); s.quadraticCurveTo(hw * .92, yt * .62, hw, 0); };
  const o = new T.Shape(), i1 = new T.Path(); arch(143, 186, o); arch(116, 152, i1); o.holes.push(i1);
  const niche = new T.Shape(); arch(120, 156, niche);
  add(new T.ShapeGeometry(niche, 24), p > .5 ? 'zone' : 'dark', 259.5, 196, -4, { flat: true });
  add(new T.ExtrudeGeometry(o, { depth: 14, bevelEnabled: true, bevelSize: 2, bevelThickness: 3, bevelSegments: 1, curveSegments: 24 }), 'plate', 259.5, 196, 6);
  const o2 = new T.Shape(), i2 = new T.Path(); arch(114, 150, o2); arch(106, 140, i2); o2.holes.push(i2);
  add(new T.ExtrudeGeometry(o2, { depth: 12, bevelEnabled: true, bevelSize: 1, bevelThickness: 1, bevelSegments: 1, curveSegments: 24 }), 'brass', 259.5, 196, 2);
  mir((d, X) => { for (const [x, y] of [[132, 166], [143, 126], [168, 88], [201, 58]]) bolt(X(x), y, 26); });
  disc(27, 10, 'iron', 259.5, 27, 24, { seg: 8 }); valve(259.5, 27, 38, 17, w * .25 + .4);

  // płyta okna bębnów: gładki pas 40 px na pierścień komór
  slab(67, 192, 452, 612, 18, 'plate', { d: 16, c: 3, k: 12, hole: [107, 226, 411, 578] });
  slab(99, 219, 419, 585, 23, 'iron', { d: 8, c: 2, hole: [107, 226, 411, 578] });
  mir((d, X) => { for (const y of [210, 596]) bolt(X(82), y, 20); });
  mir((d, X) => { if (h < .99) banner(X(86), 204, 30, 172, 26, f); });

  // lewa strona: przewody i zawór
  for (const x of [18, 48]) { cyl(9, 230, 'pipe', x, 520, 4); cyl(12, 8, 'iron', x, 440, 4); cyl(12, 8, 'iron', x, 606, 4); }
  hpipe(18, 48, 566, 8, 10); cyl(12.5, 7, 'iron', 33, 566, 10, { r: [0, 0, Math.PI / 2] });
  slab(5, 474, 62, 536, 22, 'iron', { d: 12, k: 10, c: 3 }); valve(33.5, 505, 34, 21, .5 + w * .12);
  // prawa strona: płyta pod wajchę (gniazdo wajchy wkleja pack.py z dzisiejszej ramy)
  slab(454, 424, 517, 612, 14, 'plate', { d: 14, k: 8, c: 3 });
  for (const [x, y] of [[508, 434], [462, 602], [508, 602]]) bolt(x, y, 16);

  // przewód do zegara i jego skrzynka
  mir((d, X) => { hpipe(Math.min(X(100), X(162)), Math.max(X(100), X(162)), 641, 9, 6); hpipe(Math.min(X(2), X(100)), Math.max(X(2), X(100)), 628, 9, 0);
    cyl(13, 8, 'iron', X(108), 641, 8, { r: [0, 0, Math.PI / 2] }); cyl(13, 8, 'brass', X(152), 641, 8, { r: [0, 0, Math.PI / 2] }); valve(X(130), 641, 24, 11, .3); });
  slab(158, 606, 361, 678, 26, 'plate', { d: 18, k: 10, c: 3, hole: [168, 616, 351, 668] });
  // zasoby
  slab(98, 686, 421, 814, 20, 'plate', { d: 18, k: 12, c: 3, hole: [111, 698, 409, 802] });
  mir((d, X) => { for (const y of [708, 792]) bolt(X(104.5), y, 22, 'iron', 2.4); });

  // koło zamachowe (lewa) i manometr (prawa)
  slab(30, 640, 74, 800, 2, 'iron', { d: 10 });
  const cx = 50, cy = 706;
  tor(37, 6.6, 'red', cx, cy, 30); tor(31, 2, 'iron', cx, cy, 31);
  for (let k = 0; k < 5; k++) { const a = w + k * Math.PI * 2 / 5; add(new T.BoxGeometry(32, 6, 6), 'iron', cx + Math.cos(a) * 16, cy + Math.sin(a) * 16, 26, { r: [0, 0, -a], same: k > 0 }); }
  { const a = w + .3; disc(7, 5, 'iron', cx + Math.cos(a) * 37, cy + Math.sin(a) * 37, 36, { seg: 20 }); }   // przeciwwaga na wieńcu
  disc(10, 14, 'iron', cx, cy, 30); disc(5, 5, 'brass', cx, cy, 38);
  { const a = w + .3, kx = cx + Math.cos(a) * 20, ky = cy + Math.sin(a) * 20, by = 800 + (1 - b) * 46, dx = 52 - kx, dy = by - ky, L = Math.hypot(dx, dy);
    add(new T.BoxGeometry(6, L, 5), 'pipe', kx + dx / 2, ky + dy / 2, 42, { r: [0, 0, Math.atan2(dx, dy)] }); disc(5, 6, 'brass', kx, ky, 46, { seg: 20 }); }
  const gx = 469, gy = 706;
  cyl(8, 60, 'pipe', gx, 770, 4); cyl(12, 8, 'iron', gx, 756, 6);
  const pr = [[34, 0], [34, 8], [36, 11], [41, 11], [44, 6], [44, 0]], lg = new T.LatheGeometry(pr.map((q) => new T.Vector2(...q)).reverse(), 72); lg.rotateX(Math.PI / 2);
  add(lg, 'iron', gx, gy, 14); tor(35, 1.8, 'brass', gx, gy, 25);
  disc(33, 3, 'face', gx, gy, 18);
  const A = (u) => (-130 + 260 * u) * Math.PI / 180;
  add(new T.RingGeometry(22, 30, 40, 1, Math.PI / 2 - A(1), A(1) - A(.72)), 'zone', gx, gy, 21, { flat: true });
  for (let k = 0; k <= 10; k++) { const a = A(k / 10); add(new T.BoxGeometry(k % 5 ? 2 : 3.4, k % 5 ? 6 : 9, .5), 'ink', gx + Math.sin(a) * 27, gy - Math.cos(a) * 27, 22, { r: [0, 0, -a], flat: true, same: k > 0 }); }
  { const a = A(.08 + p * .84); add(new T.BoxGeometry(4, 28, 2), 'ink', gx + Math.sin(a) * 11, gy - Math.cos(a) * 11, 25, { r: [0, 0, -a] }); disc(5, 4, 'red', gx, gy, 27, { seg: 24 }); }

  // miechy
  bellows(52, 80, 806, 1030, b); bellows(467, 80, 806, 1030, 1 - (1 - b) * (h > .99 ? 0 : 1));

  // wnęka zakładek i palenisko
  slab(108, 814, 411, 978, 16, 'plate', { d: 14, c: 3, k: 6, hole: [128, 826, 394, 965] });
  mir((d, X) => { cyl(6, 150, 'pipe', X(118), 896, 16); for (const y of [828, 896, 964]) cyl(8.5, 7, 'iron', X(118), y, 16); });
  slab(104, 982, 415, 1070, 26, 'iron', { d: 24, c: 3 });
  for (let k = 0; k < 3; k++) {
    const x = 116 + k * 100;
    slab(x, 992, x + 88, 1058, 32, 'plate', { d: 6, c: 2, k: 8, hole: [x + 9, 1002, x + 79, 1048] });
    add(new T.PlaneGeometry(76, 50), p > .3 ? 'hot' : 'ember', x + 44, 1025, 27.5, { flat: true });
    for (let j = 0; j < 4; j++) slab(x + 20 + j * 15, 1000, x + 24 + j * 15, 1050, 33, 'iron', { d: 3, c: 1 });
  }
  slab(-4, 1046, 104, 1084, 34, 'plate', { d: 30, c: 3 }); slab(415, 1046, 524, 1084, 34, 'plate', { d: 30, c: 3 }); slab(100, 1070, 419, 1084, 34, 'iron', { d: 30, c: 3 });

  // pancerz bitewny: rogi z barków łuku, kolce na wiatrownicach i ramie
  if (h > .02) mir((d, X) => {
    horn(X(140), d, h);
    // naramiennik na spince piszczałek, zjeżdża z góry
    const a = Math.min(X(0), X(70)), y = 262 - 40 * (1 - h);
    if (h > .1) { slab(a, y - 34, a + 70, y, 40, 'red', { d: 6, k: 9, c: 3 }); slab(a + 5, y - 29, a + 65, y - 5, 43, 'plate', { d: 3, k: 6, c: 2 });
      for (const x of [14, 35, 56]) { cyl(5.5, 20, 'horn', X(x), y - 43, 36, { top: .5, seg: 18 }); disc(4, 4, 'brass', X(x), y - 17, 46, { seg: 16 }); } }
  });
  if (h > .3) mir((d, X) => { for (const x of [190, 225]) cyl(6, 20 * h, 'horn', X(x), x === 190 ? 58 : 36, 22, { top: .5, seg: 16, r: [0, 0, d * .5] }); });
}

const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0); rd.setSize(CW * S, CH * S, false);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
window.shoot = (st, pass) => {
  scene = new T.Scene(); meshes = []; part = 0;
  build(st);
  const cam = new T.OrthographicCamera(0, CW * 2, 0, -CH * 2, 1, 600); cam.position.set(0, 0, 300);
  if (pass === 'id') for (const m of meshes) m.material = new T.ShaderMaterial({ side: T.DoubleSide,
    uniforms: { a: { value: new T.Vector2((m.userData.mat + 32 * (m.userData.part >> 8)) / 255, (m.userData.part & 255) / 255) } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(p.z+350.)/130.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform vec2 a;varying float d;void main(){gl_FragColor=vec4(a,clamp(d,0.,1.),1.);}' });
  else {
    for (const m of meshes) m.material = white;
    const key = new T.DirectionalLight(0xffffff, 2.3), t = new T.Object3D();
    t.position.set(260, -540, 0); key.position.set(260 - 260, -540 + 420, 420); key.target = t; key.castShadow = true;
    key.shadow.mapSize.set(4096, 4096); key.shadow.normalBias = .5;
    Object.assign(key.shadow.camera, { left: -620, right: 620, top: 620, bottom: -620, near: 10, far: 1500 });
    scene.add(t, key, new T.HemisphereLight(0xffffff, 0x222222, .7));
  }
  rd.render(scene, cam);
  const u = rd.domElement.toDataURL('image/png');
  meshes.forEach((m) => { m.geometry.dispose(); if (m.material !== white) m.material.dispose(); });
  return u;
};
window.ready = true;
