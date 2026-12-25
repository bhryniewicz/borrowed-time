// Zegar Pokuty v2 (uproszczony pod 120 px). Jednostka = komórka sprite'a (120x120). Przebiegi: id (materiał, część, głębokość), światło, żar.
import * as T from 'three';
T.ColorManagement.enabled = false;
const N = 120, S = 6;
export const M = { stone: 1, iron: 2, dark: 3, brass: 4, bone: 5, ink: 6, red: 7, glow: 8, cloth: 9, copper: 10, arc: 11, recess: 12, sigil: 13, edge: 14, ring: 15, enamel: 16, hot: 17 };
const P = JSON.parse(new URLSearchParams(location.search).get('p'));   // poza klatki z poses.json
const sway = (y) => P.amp * (y / 30) * (Math.sin(P.wave * Math.PI * 2 - y * .09) - Math.sin(-y * .09));   // 0 w klatce 0
const scene = new T.Scene(), root = new T.Group();
scene.add(root);
const meshes = [];
let part = 0;
const meta = { moving: [] };     // numery części: ruchome (mv) i nazwane (n) – dla pack.py
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, y, z);
  if (o.r) m.rotation.set(...o.r);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part: part % 250 + 1 };
  if (o.n) meta[o.n] = part % 250 + 1;
  if (o.mv) meta.moving.push(part % 250 + 1);
  m.castShadow = !o.mv && !['glow', 'arc'].includes(mat);   // ruchome nie rzucają cienia: tło pod nimi stoi
  m.receiveShadow = true;
  (o.to || root).add(m);
  meshes.push(m);
  return m;
}
const box = (w, h, d, mat, x, y, z, o) => add(new T.BoxGeometry(w, h, d), mat, x, y, z, o);
const cyl = (r, h, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, h, o.seg || 28), mat, x, y, z, o);
const disc = (r, d, mat, x, y, z, o = {}) => cyl(r, d, mat, x, y, z, { ...o, r: [Math.PI / 2, 0, 0] });
const tor = (R, r, mat, x, y, z, o) => add(new T.TorusGeometry(R, r, 10, 40), mat, x, y, z, o);
const tube = (pts, r, mat, o) => add(new T.TubeGeometry(new T.CatmullRomCurve3(pts.map((p) => new T.Vector3(...p)), false, 'catmullrom', .15), 48, r, 10), mat, 0, 0, 0, o);

// Koło: 8 zębów, 4 szprychy; pętla = 90 st., 11,25 st. na klatkę = ćwierć zęba – obraz nigdy się nie cofa.
function gear(R, d, mat, x, y, z) {
  const teeth = 8, spokes = 4, turn = P.gear * Math.PI / 2, th = R * .22, s = new T.Shape(), mv = true;
  for (let i = 0; i < teeth; i++) {
    const a = (i + .5) / teeth * Math.PI * 2 + turn, k = Math.PI / teeth;
    for (const [q, r] of [[-.8, R - th], [-.45, R], [.45, R], [.8, R - th]]) s[i || q > -.9 ? 'lineTo' : 'moveTo'](Math.cos(a + q * k) * r, Math.sin(a + q * k) * r);
  }
  const ri = R * .64, rh = R * .32;
  for (let i = 0; i < spokes; i++) {
    const a0 = (i + .15) / spokes * Math.PI * 2 + turn, a1 = (i + .85) / spokes * Math.PI * 2 + turn, h = new T.Path();
    h.moveTo(Math.cos(a0) * rh, Math.sin(a0) * rh); h.lineTo(Math.cos(a0) * ri, Math.sin(a0) * ri);
    h.absarc(0, 0, ri, a0, a1, false); h.lineTo(Math.cos(a1) * rh, Math.sin(a1) * rh); s.holes.push(h);
  }
  add(new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: .4, bevelThickness: .4, bevelSegments: 1, curveSegments: 20 }), mat, x, y, z, { mv });
  disc(R * .24, 3, 'iron', x, y, z + d);
}

// --- cokół: dwa stopnie bez fug, czerwona emaliowana tabliczka z błyskawicą (znak rodziny)
box(94, 9, 48, 'stone', 0, 4.5, 0);
box(76, 6, 38, 'iron', 0, 12, 0);
box(34, 13, 2, 'brass', 0, 7, 24.6);
box(28.5, 8.4, 2, 'enamel', 0, 7, 25.6, { n: 'plate' });
const zap = new T.Shape(); [[1, 4.4], [-4.6, -.6], [-.8, -.6], [-1.6, -4.4], [4.6, .9], [.6, .9], [3.4, 4.4]].forEach((p, i) => (i ? zap.lineTo(...p) : zap.moveTo(...p)));
add(new T.ExtrudeGeometry(zap, { depth: .6, bevelEnabled: false }), 'sigil', 0, 7, 26.7);
// --- szafa
const Y0 = 15, Y1 = 50;
box(52, Y1 - Y0, 2, 'recess', 0, (Y0 + Y1) / 2, -8);
for (const s of [-1, 1]) { box(9, Y1 - Y0, 26, 'iron', s * 28, (Y0 + Y1) / 2, 0); box(12, 5, 30, 'iron', s * 28, Y0 + 2.5, 0); }
box(46, 4, 4, 'glow', 0, 17, -4, { n: 'hearth' });
// --- bęben i tarcza: 4 grube znaki, czerwone pole „przed dwunastą"
const CY = 66;
disc(29, 26, 'iron', 0, CY, 0, { seg: 44 });
tor(26.5, 3.6, 'iron', 0, CY, 14);
disc(23.6, 3, 'bone', 0, CY, 13.2, { seg: 44, n: 'dial' });
const zone = new T.Shape(); zone.absarc(0, 0, 23, Math.PI / 2 - .1, Math.PI / 2 + 1.12, false); zone.absarc(0, 0, 13.5, Math.PI / 2 + 1.12, Math.PI / 2 - .1, true);
add(new T.ExtrudeGeometry(zone, { depth: .4, bevelEnabled: false, curveSegments: 20 }), 'enamel', 0, CY, 14.8);
for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2; box(3.4, 6.5, 1, 'ink', Math.sin(a) * 18.8, CY + Math.cos(a) * 18.8, 15.4, { r: [0, 0, -a] }); }
const hand = (len, w, ang, z, mv) => {
  const s = new T.Shape(); [[-w, -4], [w, -4], [w, len * .62], [w * 1.9, len * .62], [0, len], [-w * 1.9, len * .62], [-w, len * .62]].forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  add(new T.ExtrudeGeometry(s, { depth: .8, bevelEnabled: false }), 'ink', 0, CY, z, { r: [0, 0, -ang], mv });
};
hand(12, 1.7, 2.62, 16.2, false);
hand(21, 1.9, P.hand, 17.4, true);
disc(4.2, 3, 'enamel', 0, CY, 18.6);
// --- jedno duże koło z lewej
box(16, 6, 6, 'iron', -38, 33, -4);
gear(17, 5, 'brass', -43.5, 33, 3);
// --- wahadło: gruby pręt i duży dysk z żarem
const pg = new T.Group();
pg.position.set(0, 54, 5); pg.rotation.z = P.pend; root.add(pg);
box(3.2, 26, 2, 'brass', 0, -12, 0, { to: pg, mv: true });
disc(9.4, 3, 'brass', 0, -26.5, 0, { to: pg, mv: true });
disc(6.6, 5, 'enamel', 0, -26.5, .6, { to: pg, mv: true });
disc(3, 6, 'hot', 0, -26.5, .8, { to: pg, mv: true });
// --- hełm i cewka: trzy grube zwoje
box(34, 6, 24, 'iron', 0, 95, 0);
cyl(6, 14, 'dark', 0, 103, 0);
for (let i = 0; i < 3; i++) tor(7.6, 2.1, 'copper', 0, 99.8 + i * 4.1, 0, { r: [Math.PI / 2, 0, 0] });
cyl(9.5, 3, 'iron', 0, 111.2, 0);
add(new T.SphereGeometry(6.2, 24, 16), P.white ? 'arc' : 'glow', 0, 115.5, 0, { n: 'ball' });
for (const s of [-1, 1]) { cyl(3.6, 6, 'iron', s * 23, 93, 4); cyl(4.4, 5, 'bone', s * 23, 98, 4); add(new T.SphereGeometry(3.4, 14, 10), 'copper', s * 23, 103, 4); }
// --- prawa strona: gruba rura i szkło z żarem bez prętów
tube([[26, 66, -4], [40, 68, -4], [44, 64, -4], [44, 54, -4]], 3.6, 'iron');
cyl(8, 5, 'iron', 44, 52, -2);
cyl(6, 26, 'glow', 44, 37, -2, { n: 'glass' });
cyl(8, 9, 'iron', 44, 19.5, -2);
// --- lewa strona: ramię i duży proporzec z krzyżem
box(32, 4, 4, 'iron', -41, 90, 0, { r: [0, 0, -.06] });
const cloth = (pts, mat, y, z) => { const f = new T.Shape(); pts.forEach((p, i) => (i ? f.lineTo(p[0] + sway(y - p[1]), p[1]) : f.moveTo(p[0] + sway(y - p[1]), p[1])));
  add(new T.ExtrudeGeometry(f, { depth: .8, bevelEnabled: false }), mat, -48, 89, z, { mv: true }); };
const side = (x, a, b) => Array.from({ length: 7 }, (_, i) => [x, a + (b - a) * i / 6]);
cloth([...side(-7.5, 0, -32), [0, -25], ...side(7.5, -32, 0)], 'cloth', 0, 2);
cloth([[-1.7, -5], [1.7, -5], [1.7, -9], [5, -9], [5, -12.2], [1.7, -12.2], [1.7, -21], [-1.7, -21], [-1.7, -12.2], [-5, -12.2], [-5, -9], [-1.7, -9]], 'sigil', 0, 3.4);

// łuki na końcu: numery części reszty bryły stałe w każdej klatce
const bolt = (p) => { for (let i = 1; i < p.length; i++) {
    const a = new T.Vector3(...p[i - 1], 6), b = new T.Vector3(...p[i], 6);
    const m = add(new T.CylinderGeometry(.95, .95, a.distanceTo(b) + .8, 6), 'arc', 0, 0, 0, { same: i > 1 });
    m.position.copy(a).add(b).multiplyScalar(.5);
    m.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), b.sub(a).normalize());
  } };
for (const p of P.bolts || []) bolt(p);

const cam = new T.OrthographicCamera(-60, 60, 60, -60, 1, 600);
const yaw = .3, pitch = .2, C = new T.Vector3(-4.5, 61.5, 0), K = 1.2;
cam.zoom = 1 / K; cam.updateProjectionMatrix();
cam.position.copy(C).add(new T.Vector3(Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)).multiplyScalar(300));
cam.lookAt(C);
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.setSize(N * S, N * S); rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const shot = () => { rd.render(scene, cam); return rd.domElement.toDataURL('image/png'); };
const out = {};
const v = new T.Vector3();
for (const m of meshes) m.material = new T.ShaderMaterial({
  uniforms: { a: { value: new T.Vector2(m.userData.mat / 255, m.userData.part / 255) } }, side: T.DoubleSide,
  vertexShader: 'varying float d; void main(){ vec4 p = modelViewMatrix*vec4(position,1.); d=(-p.z-220.)/160.; gl_Position=projectionMatrix*p; }',
  fragmentShader: 'uniform vec2 a; varying float d; void main(){ gl_FragColor=vec4(a,clamp(d,0.,1.),1.); }' });
out.id = shot();
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
for (const m of meshes) m.material = white;
const amb = new T.HemisphereLight(0xffffff, 0x222222, .75), key = new T.DirectionalLight(0xffffff, 2.5);
key.position.set(-95, 190, 150); key.target.position.set(0, 60, 0); key.castShadow = true;
key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .5;
Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 10, far: 500 });
scene.add(amb, key, key.target);
out.lit = shot();
scene.remove(amb, key);
const pt = (x, y, z, i, d) => { const l = new T.PointLight(0xffffff, i, d, 1.2); l.position.set(x, y, z); scene.add(l); };
pt(0, 18, 4, 55, 46); pt(43, 36, 12, 26, 30);
out.glow = shot();
scene.children.filter((l) => l.isPointLight).forEach((l) => scene.remove(l));
if (P.light) for (const x of [-20, 0, 20]) pt(x, 116, 14, 55 * P.light, 34);      // odblask wyładowania (volt)
out.volt = shot();
window.out = out; window.meta = meta; window.ready = true;
