// Panel bojowy, wariant b „generator”: szklany zbiornik ektoplazmy nad bębnami, miedziane rury, dwie cewki, manometry.
// Jednostka = px panelu 519x1080 (y w dół -> -y), kamera na wprost (orto). Klocki i przebiegi jak w
// ../roj_25_12/bonus_volt_c. Przebiegi (bez AA, x2): n – normalne, i – materiał/obiekt, z – głębokość,
// g/h – normalne i numer szkła (zasłonięte bryłami z przodu), a – łuki. Światło i farba: pack.py.
import * as T from 'three';
const W = 519, H = 1132, S = 2;  // pod 1080 leży kafel muru dla wyższych okien
const M = { STEEL: 1, DARK: 2, CABLE: 3, RED: 4, GLOW: 5, CORE: 6, CERAM: 7, RECESS: 8, COPPER: 10, BRASS: 11, IRON: 12, FACE: 13 };
const { STEEL, DARK, CABLE, RED, GLOW, CERAM, RECESS, COPPER, BRASS, IRON, FACE } = M;
const rnd = (s) => () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
const PI = Math.PI;

const r = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.OrthographicCamera(0, W, 0, -H, 0, 200); cam.position.z = 200;
const scene = new T.Scene(), arcs = new T.Scene();
const matN = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying vec3 n;void main(){n=normalMatrix*normal;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 n;void main(){vec3 m=normalize(n);if(!gl_FrontFacing)m=-m;gl_FragColor=vec4(m*.5+.5,1.);}' });
const matZ = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=-p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'varying float z;void main(){float d=clamp((200.-z)/200.,0.,1.);gl_FragColor=vec4(d,0.,0.,1.);}' });
const matHide = new T.MeshBasicMaterial({ colorWrite: false, side: T.DoubleSide });
const ids = new Map();
const matI = (m, o) => { const k = m * 256 + o; if (!ids.has(k)) ids.set(k, new T.ShaderMaterial({ side: T.DoubleSide,
  uniforms: { c: { value: new T.Vector2(m * 16 / 255, o / 255) } }, vertexShader: 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'uniform vec2 c;void main(){gl_FragColor=vec4(c,0.,1.);}' })); return ids.get(k); };
let oid = 0;
const mesh = (g, m, x, y, z, par = scene, o = 0) => { const q = new T.Mesh(g, matN); q.userData = { m, o: o || oid++ % 190 + 60 };
  q.position.set(x, -y, z); par.add(q); return q; };
const group = (x, y, z = 0, par = scene) => { const g = new T.Group(); g.position.set(x, -y, z); par.add(g); return g; };
const REG = [];  // szkło: {o, x, y, w, h, flow}
const glass = (g, o, x, y, z, reg, par = scene) => { const q = new T.Mesh(g, matN); q.userData = { m: 9, o, glass: 1 }; q.position.set(x, -y, z); par.add(q); REG.push({ o, ...reg }); return q; };

// --- klocki ---
function plate(pts, d, bev = 2) {
  const s = new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y)));
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 1 });
}
const cham = (w, h, c) => { w /= 2; h /= 2; return [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]; };
function holed(w, h, c, w2, h2, c2, d, bev = 2) {  // ramka z oknem
  const s = new T.Shape(cham(w, h, c).map(([x, y]) => new T.Vector2(x, -y)));
  s.holes.push(new T.Path(cham(w2, h2, c2).map(([x, y]) => new T.Vector2(x, -y))));
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 2 });
}
const lathe = (p, n = 48) => new T.LatheGeometry(p.map(([a, b]) => new T.Vector2(a, -b)), n);
const box = (x0, y0, x1, y1, d, m, z = 1, b = 2, c = 1.5, par = scene, o = 0) => mesh(plate(cham(x1 - x0, y1 - y0, c), d, b), m, (x0 + x1) / 2, (y0 + y1) / 2, z, par, o);
const rivet = (x, y, z, rr, par = scene, m = STEEL) => { const q = mesh(new T.SphereGeometry(rr, 14, 10), m, x, y, z, par); q.scale.z = .7; return q; };
const hex = (x, y, z, rr, par = scene, m = BRASS) => { const q = mesh(new T.CylinderGeometry(rr * .82, rr, 5, 6), m, x, y, z, par); q.rotation.set(PI / 2, rnd(Math.round(x * 7 + y * 3 + 9))() * 1.2, 0); return q; };
const ring = (R, t, m, x, y, z, par = scene, n = 64) => mesh(new T.TorusGeometry(R, t, 12, n), m, x, y, z, par);
const flat = (R, m, x, y, z, par = scene, o = 0) => mesh(new T.CircleGeometry(R, 56), m, x, y, z, par, o);

function pipe(pts, rr, m = COPPER, clamps = [], par = scene) {  // gładka rura z łagodnymi kolanami
  const P = pts.map(([x, y, z]) => new T.Vector3(x, -y, z)), path = new T.CurvePath();
  let a = P[0];
  for (let i = 1; i < P.length - 1; i++) { const c = P[i], u = c.clone().sub(P[i - 1]), v = P[i + 1].clone().sub(c), q = Math.min(rr * 2.1, u.length() * .5, v.length() * .5);
    const p1 = c.clone().addScaledVector(u.normalize(), -q), p2 = c.clone().addScaledVector(v.normalize(), q);
    path.add(new T.LineCurve3(a, p1)); path.add(new T.QuadraticBezierCurve3(p1, c, p2)); a = p2; clamps.push(['e', p1], ['e', p2]); }
  path.add(new T.LineCurve3(a, P.at(-1)));
  const q = mesh(new T.TubeGeometry(path, Math.ceil(path.getLength() / 2), rr, 18), m, 0, 0, 0, par); q.position.set(0, 0, 0);
  for (const c of clamps) { const at = c[0] === 'e' ? c[1] : new T.Vector3(c[0], -c[1], c[2]); let best = 0, d = 1e9;
    for (let k = 0; k <= 200; k++) { const e = path.getPointAt(k / 200).distanceTo(at); if (e < d) { d = e; best = k / 200; } }
    const g = group(0, 0, 0, par); g.position.copy(path.getPointAt(best)); g.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), path.getTangentAt(best));
    const f = c[0] === 'e' ? 1.17 : 1.36, h = c[0] === 'e' ? 2.6 : 4.2; mesh(lathe([[0, -h], [rr * f - 1, -h], [rr * f, -h + 1], [rr * f, h - 1], [rr * f - 1, h], [0, h]], 28), BRASS, 0, 0, 0, g); }
  return q;
}
function valve(x, y, z, R, par = scene) {
  const g = group(x, y, z, par), o = 251;
  ring(R, R * .24, RED, 0, 0, 0, g).userData.o = o;
  for (let i = 0; i < 5; i++) { const b = mesh(new T.BoxGeometry(R * .26, R, R * .25), RED, Math.sin(i * 1.2566) * R * .5, -Math.cos(i * 1.2566) * R * .5, -1, g, o); b.rotation.z = -i * 1.2566; }
  hex(0, 0, 2, R * .34, g); return g;
}
function tube(o, x, y0, y1, rr, z, flow) {  // szklana rura z miedzianymi głowicami i prętami
  const h = y1 - y0, y = (y0 + y1) / 2;
  mesh(new T.PlaneGeometry(rr * 1.9, h), RECESS, x, y, z - rr);
  for (const [yy, s] of [[y0, 1], [y1, -1]]) { const c = mesh(lathe([[0, -11], [rr * .62, -11], [rr * .62, -7], [rr * .95, -6], [rr * 1.16, -4], [rr * 1.16, 1], [rr * 1.04, 3], [rr * 1.04, 5], [0, 5]]), COPPER, x, yy, z); c.scale.y = s;
    const b = mesh(lathe([[rr * 1.02, 4], [rr * 1.12, 4], [rr * 1.12, 7], [rr * 1.02, 7]]), BRASS, x, yy, z); b.scale.y = s; }
  for (const s of [-1, 1]) mesh(new T.CylinderGeometry(1.7, 1.7, h, 8), BRASS, x + s * (rr + 1.6), y, z + 3);
  glass(new T.CylinderGeometry(rr, rr, h - 8, 44), o, x, y, z, { x, y, w: rr * 2, h: h - 8, flow });
}

// --- tło: nitowane blachy ---
{ const R = rnd(41);
  const rows = [[0, 62], [62, 134], [134, 206], [206, 300], [300, 396], [396, 492], [492, 604], [604, 700], [700, 812], [812, 968], [968, 1030], [1030, 1082], [1084, 1132]];
  rows.forEach(([a, b], k) => { const xs = k % 2 ? [0, 104, 259, 415, 519] : [0, 60, 176, 343, 459, 519];
    for (let i = 1; i < xs.length; i++) { const x0 = xs[i - 1], x1 = xs[i]; box(x0 + .5, a + .5, x1 - .5, b - .5, 1 + R() * 1.6, IRON, 0, 1.6, 2);
      for (const [px, py] of [[x0 + 7, a + 7], [x1 - 7, a + 7], [x0 + 7, b - 7], [x1 - 7, b - 7]]) rivet(px, py, 4.4, 2.1, scene, IRON); } }); }

// --- zbiornik ---
const TX = 259, TR = 97;
{ const g = group(TX, 0, 34);
  const prof = [[0, 14]]; for (let k = 1; k <= 14; k++) { const a = k / 14 * PI / 2; prof.push([Math.sin(a) * TR, 84 - Math.cos(a) * 70]); } prof.push([TR, 194]);
  const back = new T.Shape([...prof.map(([x, y]) => new T.Vector2(x, -y)), ...prof.toReversed().map(([x, y]) => new T.Vector2(-x, -y))]);
  mesh(new T.ShapeGeometry(back), RECESS, 0, 0, -24, g);
  for (let k = 0; k < 5; k++) { const q = mesh(new T.TorusGeometry(76, 2.6, 10, 70), COPPER, 0, 62 + k * 27, -14, g); q.rotation.set(PI / 2 - .2, 0, 0); q.scale.set(1, .16, 1); }  // zwoje w środku
  for (const s of [-1, 1]) mesh(new T.CylinderGeometry(2.6, 2.6, 150, 10), BRASS, s * 60, 116, -18, g);
  const q = glass(lathe(prof, 72), 1, 0, 0, 0, { x: TX, y: 104, w: TR * 2, h: 180, flow: 0 }, g); q.scale.z = .34;
  // obręcz, żebra klosza, korona
  const flatRing = (R, y, a, h, m) => { const c = mesh(lathe([[R, y - h], [R + a, y - h + 1], [R + a, y + h - 1], [R, y + h]], 72), m, 0, 0, 0, g); c.scale.z = .36; };
  flatRing(TR, 84, 4.5, 4.5, BRASS); flatRing(TR, 188, 10, 9, COPPER); flatRing(TR + 4, 176, 3, 3, BRASS);
  for (const s of [-1, 1]) { const rib = new T.CatmullRomCurve3(Array.from({ length: 9 }, (_, k) => { const a = .16 + k / 8 * 1.41; return new T.Vector3(s * Math.sin(a) * TR * .74, -(84 - Math.cos(a) * 71), 22 * Math.sin(a) + 4); }));
    mesh(new T.TubeGeometry(rib, 40, 2.6, 8), BRASS, 0, 0, 0, g).position.set(0, 0, 0); hex(s * TR * .74, 84, 30, 4.6, g);
    mesh(new T.CylinderGeometry(2.6, 2.6, 96, 8), BRASS, s * TR * .74, 134, 27, g); }
  for (let k = 0; k < 10; k++) { const a = (k - 4.5) / 9 * 2.5; hex(Math.sin(a) * (TR + 5), 188, 38, 3.6, g); }
  mesh(lathe([[0, -14], [9, -14], [11, -11], [11, -6], [20, -5], [23, -2], [23, 4], [31, 7], [33, 12], [30, 17], [0, 17]]), COPPER, 0, 12, 8, g);
  mesh(lathe([[23, -1], [25, 0], [25, 4], [23, 5]]), BRASS, 0, 12, 8, g); for (const s of [-1, 0, 1]) rivet(s * 19, 22, 38, 2.4, g, BRASS);
}
// rury z korony zbiornika: za cewką na zewnątrz i w dół
for (const s of [0, 1]) { const X = (x) => s ? W - x : x;
  pipe([[X(236), 17, 26], [X(134), 17, 22], [X(134), 136, 18], [X(14), 136, 12], [X(14), 1000, 12], [X(14), 1096, 12]], 9, COPPER,
    [[X(180), 17, 24], [X(134), 74, 20], [X(14), 236, 12], [X(14), 330, 12], [X(14), 470, 12], [X(14), 600, 12], [X(14), 712, 12], [X(14), 985, 12]]);
  valve(X(134), 104, 33, 13);
}

// --- cewki ---
for (const s of [0, 1]) { const g = group(s ? W - 62 : 62, 0, 30);
  mesh(plate(cham(86, 17, 4), 20), DARK, 0, 201, -16, g); mesh(plate(cham(78, 5, 2), 24, 1), BRASS, 0, 191, -16, g); for (const x of [-34, -12, 12, 34]) hex(x, 202, 8, 3.8, g);
  mesh(lathe([[0, 0], [25, 0], [29, 3], [29, 8], [0, 8]]), CERAM, 0, 180, 0, g);
  for (let k = 0; k < 4; k++) { const q = ring(33 - k * 1.2, 3.6, COPPER, 0, 176 - k * 8.6, 0, g, 60); q.rotation.x = PI / 2 - .16; }  // uzwojenie pierwotne
  for (const x of [-37, 37]) mesh(plate(cham(5, 42, 1), 5, 1), CERAM, x * .93, 164, 8, g);
  mesh(new T.CylinderGeometry(14, 14, 82, 30), DARK, 0, 130, 0, g);
  for (let k = 0; k < 24; k++) { const q = ring(14, 1.9, k % 8 === 7 ? BRASS : COPPER, 0, 94 + k * 3.3, 0, g, 40); q.rotation.x = PI / 2 - .1; q.userData.o = 200 + k % 2; }  // wtórne
  mesh(lathe([[0, 0], [17, 0], [19, 3], [17, 6], [0, 6]]), CERAM, 0, 87, 0, g);
  for (const [R, t, y] of [[22, 10, 76], [13, 5.5, 63]]) { const q = ring(R, t, STEEL, 0, y, 0, g, 60); q.rotation.x = PI / 2 - .12; }
  mesh(new T.CylinderGeometry(21, 21, 9, 40), STEEL, 0, 76, 0, g);
  mesh(new T.CylinderGeometry(2.2, 4, 12, 14), BRASS, 0, 52, 0, g); mesh(new T.SphereGeometry(5.6, 20, 14), BRASS, 0, 44, 0, g);
}

// --- rama bębnów ---
{ mesh(new T.PlaneGeometry(330, 352), RECESS, 259, 405, 5);
  box(84, 200, 434, 242, 10, DARK, 6, 2.5, 5); box(108, 206, 410, 237, 4, COPPER, 17, 1.5, 4);
  mesh(plate(cham(298, 27, 3), 1, .5), RECESS, 259, 221.5, 23.5);
  for (const x of [116, 402]) mesh(plate(cham(5, 24, 1), 3, 1), BRASS, x, 221.5, 24);
  for (const s of [-1, 1]) { const X = (x) => 259 + s * x;
    const a = s < 0 ? [86, 104] : [414, 432]; box(a[0], 236, a[1], 582, 14, COPPER, 6, 3, 3); box(X(153) - 2.5, 240, X(153) + 2.5, 574, 8, DARK, 6, 1, 1); box(X(149) - 1.2, 243, X(149) + 1.2, 570, 2, GLOW, 18, .4, .5, scene, 11);
    for (let k = 0; k < 9; k++) rivet(X(165), 254 + k * 38, 24, 2.7, scene, BRASS);
    for (const [y, sy] of [[222, 1], [590, -1]]) { mesh(plate([[-s * 30, -sy * 20], [s * 16, -sy * 20], [s * 16, sy * 30], [s * 3, sy * 30], [-s * 8, sy * 14], [-s * 30, sy * 10]].map(([x, y2]) => [x, y2]), 6, 2), BRASS, X(162), y, 22); hex(X(166), y - sy * 9, 32, 6, scene, STEEL); rivet(X(143), y - sy * 9, 31, 2.8); rivet(X(168), y + sy * 18, 31, 2.8); }
    // rożki iskrowe
    const h = group(X(155), 0, 38); mesh(lathe([[0, 0], [10, 0], [11, 3], [9, 6], [0, 6]]), CERAM, 0, 203, 0, h); mesh(lathe([[0, 0], [7, 0], [8, 3], [7, 6], [0, 6]]), CERAM, 0, 197, 0, h); mesh(new T.CylinderGeometry(2, 3, 12, 12), BRASS, 0, 191, 0, h); mesh(new T.SphereGeometry(6, 20, 14), STEEL, 0, 183, 0, h);
  }
  box(84, 578, 434, 604, 10, COPPER, 6, 3, 5); box(112, 574, 406, 579, 6, DARK, 6, 1, 1); box(110, 571, 408, 573.4, 2, GLOW, 18, .4, .5, scene, 11); box(110, 240, 408, 242.4, 2, GLOW, 18, .4, .5, scene, 11);
  for (let k = 0; k < 9; k++) rivet(137 + k * 30.5, 591, 21, 2.7, scene, BRASS);
}
for (const x of [208, 308]) box(x - 1.7, 244, x + 1.7, 568, 5, COPPER, 6, 1, 1);
for (const y of [352, 459.5]) box(112, y - 1.7, 406, y + 1.7, 5, COPPER, 5, 1, 1);
// --- boki: wzierniki, zawór, koło; z prawej wajcha ---
tube(2, 56, 236, 418, 18, 34, 1); tube(3, 463, 236, 368, 18, 34, 1);
pipe([[56, 208, 30], [56, 230, 30]], 10); pipe([[463, 208, 30], [463, 230, 30]], 10);
pipe([[56, 426, 30], [56, 482, 26]], 10, COPPER, [[56, 440, 30]]); valve(56, 458, 46, 15);
pipe([[463, 376, 30], [463, 480, 20]], 10, COPPER, [[463, 390, 30], [463, 440, 26]]);
{ const g = group(54, 528, 12); mesh(plate(cham(74, 80, 16), 10, 3), DARK, 0, 0, 0, g); ring(33, 4.4, BRASS, 0, 0, 14, g); flat(31, RECESS, 0, 0, 13, g);
  for (const [a, b] of [[-31, -33], [31, -33], [-31, 33], [31, 33]]) hex(a, b, 15, 4.2, g); }
const wheel = group(54, 528, 34); wheel.visible = false;  // koło zamachowe (osobna taśma)
{ ring(25, 3.6, COPPER, 0, 0, 0, wheel).userData.o = 20; ring(20.5, 1.4, BRASS, 0, 0, 0, wheel);
  for (let k = 0; k < 4; k++) { const b = mesh(plate([[-3.4, -23], [3.4, -23], [2, 0], [-2, 0]], 3, 1), COPPER, 0, 0, 0, wheel, 21 + k); b.rotation.z = k * PI / 2; const c = rivet(Math.sin(k * PI / 2 + PI / 4) * 25, Math.cos(k * PI / 2 + PI / 4) * 25, 4, 2.4, wheel, BRASS); c.userData.o = 30 + k; }
  mesh(new T.CylinderGeometry(7, 8, 8, 24), BRASS, 0, 0, 4, wheel).rotation.x = PI / 2; hex(0, 0, 10, 4.4, wheel, STEEL); }

// --- manometry i okno zegara ---
for (const [x, o] of [[66, 41], [453, 42]]) { const g = group(x, 652, 20);
  mesh(new T.CylinderGeometry(42, 45, 16, 56), COPPER, 0, 0, -6, g).rotation.x = PI / 2; ring(38.5, 5, BRASS, 0, 0, 5, g, 72); flat(35, FACE, 0, 0, 4.4, g, o);
  for (let k = 0; k < 8; k++) { const a = (k + .5) / 8 * PI * 2; rivet(Math.sin(a) * 42.5, Math.cos(a) * 42.5, 4, 2.2, g, STEEL); }
  pipe([[x, 604, 20], [x, 614, 20]], 9, COPPER, [[x, 606, 20]]); pipe([[x + (x < 200 ? 40 : -40), 642, 18], [x < 200 ? 160 : 359, 642, 18]], 8, COPPER, [[x < 200 ? 128 : 391, 642, 18]]);
  pipe([[x, 690, 18], [x, 720, 18]], 8, COPPER, [[x, 704, 18]]); }
mesh(holed(208, 70, 11, 188, 54, 5, 16, 3), BRASS, 259.5, 641.5, 8); mesh(holed(216, 77, 14, 200, 62, 9, 9, 2), COPPER, 259.5, 641.5, 6); mesh(plate(cham(190, 56, 4), 1, .5), RECESS, 259.5, 641.5, 6);
for (const [a, b] of [[-101, -32], [101, -32], [-101, 32], [101, 32]]) hex(259.5 + a, 641.5 + b, 27, 5, scene, STEEL);
// kasa zasobów
mesh(holed(348, 136, 10, 322, 118, 5, 14, 3), COPPER, 259, 742, 5); mesh(plate(cham(326, 122, 4), 1, .5), RECESS, 259, 742, 5);
for (const x of [210.5, 311]) box(x - 1.6, 716, x + 1.6, 800, 4, DARK, 5, 1, 1);
for (const s of [-1, 1]) { for (const y of [681, 803]) hex(259 + s * 167, y, 22, 5, scene, STEEL); for (let k = 0; k < 3; k++) rivet(259 + s * 167.5, 712 + k * 30, 22, 2.6, scene, BRASS); }
for (let k = 0; k < 8; k++) rivet(140 + k * 34, 806.5, 21, 2.3, scene, BRASS);
tube(4, 56, 742, 790, 19, 26, 2); tube(5, 463, 742, 790, 19, 26, 2);

// --- dół: rozdzielacz i siedem słojów ---
pipe([[8, 829, 32], [511, 829, 32]], 11, COPPER, [[31, 829, 32], [96, 829, 32], [161, 829, 32], [226, 829, 32], [292, 829, 32], [357, 829, 32], [422, 829, 32], [488, 829, 32]]);
box(6, 842, 513, 968, 3, DARK, 2, 2, 5);
for (let k = 0; k < 7; k++) { const x = 64 + 65 * k, rr = 27.5;
  mesh(lathe([[0, -14], [8, -14], [8, -6], [12, -5], [14, -2], [22, 0], [rr + 1.5, 3], [rr + 1.5, 8], [rr - 1, 10], [0, 10]]), COPPER, x, 853, 28);
  mesh(new T.PlaneGeometry(rr * 1.95, 76), RECESS, x, 899, 12);
  glass(new T.CylinderGeometry(rr, rr, 72, 48), 6 + k, x, 898, 28, { x, y: 898, w: rr * 2, h: 72, flow: 3 });
  mesh(lathe([[0, -5], [rr - 1, -5], [rr + 1.5, -3], [rr + 1.5, 3], [rr - 1, 5], [0, 5]]), BRASS, x, 938, 28);
  mesh(holed(52, 18, 3, 43, 10.5, 1, 8, 1.5), COPPER, x, 950, 26); mesh(plate(cham(44, 11, 1), 1, .4), RECESS, x, 950, 24);
  for (const s of [-1, 1]) if (k < 6 && s > 0) { box(x + 30.5, 846, x + 34.5, 962, 10, COPPER, 5, 1.5, 1); rivet(x + 32.5, 868, 17, 2.2, scene, BRASS); rivet(x + 32.5, 930, 17, 2.2, scene, BRASS); } }
box(4, 961, 515, 973, 26, BRASS, 6, 2.5, 3); for (let k = 0; k < 15; k++) rivet(24 + k * 33.6, 967, 35, 2.3, scene, STEEL);
mesh(holed(320, 78, 12, 300, 60, 6, 12, 3), COPPER, 259, 1009, 5); mesh(plate(cham(302, 62, 6), 2, 1), DARK, 259, 1009, 4);
for (const s of [-1, 1]) for (const y of [979, 1039]) hex(259 + s * 152, y, 20, 4.6, scene, STEEL);
for (const s of [-1, 1]) { const x = 259 + s * 200; mesh(plate(cham(58, 62, 6), 6, 2), DARK, x, 1009, 4); for (let k = 0; k < 6; k++) { const b = box(x - 21, 986 + k * 9, x + 21, 990 + k * 9, 4, STEEL, 9, 1.2, 1); b.rotation.x = .5; } for (const a of [-24, 24]) rivet(x + a, 983, 12, 2.2); }
box(34, 1054, 485, 1070, 8, COPPER, 4, 3, 3); for (let k = 0; k < 13; k++) rivet(50 + k * 34.8, 1062, 16, 2.4, scene, BRASS);

// --- łuki ---
const aMat = (v) => new T.MeshBasicMaterial({ color: new T.Color(v, v, v), blending: T.AdditiveBlending, transparent: true, depthTest: false });
function bolt(R, a, b, amp, w, v, forks = 1) {
  const n = Math.max(4, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 7)), P = [[...a]];
  const dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy); let o = 0;
  for (let i = 1; i < n; i++) { o = o * .55 + (R() - .5) * amp * 1.6; const e = Math.sin(i / n * PI) ** .5; P.push([a[0] + dx * i / n - dy / L * o * e, a[1] + dy * i / n + dx / L * o * e]); }
  P.push([...b]);
  for (let i = 1; i < P.length; i++) { const [x0, y0] = P[i - 1], [x1, y1] = P[i], l = Math.hypot(x1 - x0, y1 - y0) + w * .4; const q = new T.Mesh(new T.PlaneGeometry(l, w), aMat(v));
    q.position.set((x0 + x1) / 2, -(y0 + y1) / 2, 100); q.rotation.z = -Math.atan2(y1 - y0, x1 - x0); arcs.add(q);
    if (forks && R() < .16 * forks) { const an = Math.atan2(dy, dx) + (R() < .5 ? -1 : 1) * (.5 + R() * .7), f = 12 + R() * 26; bolt(R, [x1, y1], [x1 + Math.cos(an) * f, y1 + Math.sin(an) * f], amp * .6, w * .6, v * .7, 0); } }
}
function arcFrame(k) { arcs.clear(); const R = rnd(500 + k * 97);
  for (let j = 0; j < 2; j++) { const w = j ? 1.6 : 3.1, v = j ? .7 : 1, y0 = 212 + R() * 14, y1 = 212 + R() * 14;  // spod kaptura, tuż nad bębnami
    bolt(R, [106, 184], [172, y0], 12, w, v, 1.2); bolt(R, [172, y0], [346, y1], 17, w, v, 1.6); bolt(R, [346, y1], [412, 184], 12, w, v, 1.2); }
  for (const [a, b] of [[80, 104], [439, 414]]) bolt(R, [a, 80], [b, 180], 16, 2.6, 1, 1.4); }
function sparkFrame(k) { arcs.clear(); const R = rnd(1700 + k * 61);
  if (k < 3) bolt(R, [82, 78], [104, 180], 14, 2.1, 1, 1.2); else { const a = -.4 + (k - 3) * .7; bolt(R, [84, 76], [92 + Math.cos(a) * 20, 76 + Math.sin(a) * 26], 9, 1.5, .85, .8); } }

const shot = () => r.domElement.toDataURL('image/png');
function pass(kind) {
  if (kind === 'a') { r.render(arcs, cam); return shot(); }
  const g = kind === 'g' || kind === 'h';
  scene.traverse((q) => { if (!q.isMesh) return; const gl = !!q.userData.glass; q.layers.set(gl && !g ? 1 : 0); q.renderOrder = gl ? 1 : 0;
    q.material = g && !gl ? matHide : kind === 'z' ? matZ : kind === 'i' || kind === 'h' ? matI(q.userData.m, q.userData.o) : matN; });
  r.render(scene, cam); return shot();
}
const all = (l) => Object.fromEntries(l.map((k) => [k, pass(k)]));
window.api = {
  shots: () => (new URLSearchParams(location.search).get('only') || ['s0', ...Array.from({ length: 6 }, (_, k) => 'w' + k), ...Array.from({ length: 6 }, (_, k) => 'a' + k), ...Array.from({ length: 6 }, (_, k) => 'k' + k)].join()).split(','),
  render: (n) => { const f = +n.slice(1);
    if (n[0] === 's') return all(['n', 'i', 'z', 'g', 'h']);
    if (n[0] === 'a') { arcFrame(f); return all(['a']); }
    if (n[0] === 'k') { sparkFrame(f); return all(['a']); }
    scene.children.forEach((c) => { c.userData.v = c.visible; c.visible = c === wheel; }); wheel.rotation.z = -f / 6 * PI / 2; const o = all(['n', 'i', 'z']); scene.children.forEach((c) => { c.visible = c.userData.v; }); return o; },
  data: () => ({ M, reg: REG }),
};
window.ready = 1;
