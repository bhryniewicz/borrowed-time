// Zegar Pokuty. Jednostka = komórka sprite'a (120x120). Przebiegi: id (materiał, część, głębokość), światło, żar.
import * as T from 'three';
T.ColorManagement.enabled = false;
const N = 120, S = 6;
export const M = { stone: 1, iron: 2, dark: 3, brass: 4, bone: 5, ink: 6, red: 7, glow: 8, cloth: 9, copper: 10, arc: 11, recess: 12, sigil: 13, edge: 14, ring: 15, coil: 16, volt: 17, lens: 18, back: 19 };
const P = JSON.parse(new URLSearchParams(location.search).get('p'));   // poza klatki z poses.json
const sway = (y) => P.amp * (y / 30) * (Math.sin(P.wave * Math.PI * 2 - y * .09) - Math.sin(-y * .09));   // 0 w klatce 0
const scene = new T.Scene(), root = new T.Group();
scene.add(root);
const meshes = [];
let part = 0;
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, y, z);
  if (o.r) m.rotation.set(...o.r);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part: part % 250 + 1 };
  m.castShadow = !['glow', 'volt', 'arc'].includes(mat);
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

// Pętla: zęby idą o 3 podziałki, szprychy o jedną szprychę – różnica < 3 st./klatkę, a obraz wraca do klatki 0.
function gear(R, teeth, d, mat, x, y, z, rot, spokes = 5, dir = 1) {
  const pt = dir * P.gear * 3 / teeth * Math.PI * 2, ps = dir * P.gear / spokes * Math.PI * 2;
  const s = new T.Shape(), th = Math.max(2.2, R * .17);
  for (let i = 0; i < teeth; i++) {
    const a = i / teeth * Math.PI * 2 + pt, k = Math.PI / teeth;
    for (const [q, r] of [[-.95, R - th], [-.5, R], [.5, R], [.95, R - th]]) {
      const p = [Math.cos(a + q * k) * r, Math.sin(a + q * k) * r];
      if (i === 0 && q === -.95) s.moveTo(...p); else s.lineTo(...p);
    }
  }
  const ri = R * .6, rh = R * .26;
  for (let i = 0; i < spokes; i++) {
    const a0 = (i + .16) / spokes * Math.PI * 2 + ps, a1 = (i + .84) / spokes * Math.PI * 2 + ps, h = new T.Path();
    h.moveTo(Math.cos(a0) * rh, Math.sin(a0) * rh);
    h.lineTo(Math.cos(a0) * ri, Math.sin(a0) * ri);
    h.absarc(0, 0, ri, a0, a1, false);
    h.lineTo(Math.cos(a1) * rh, Math.sin(a1) * rh);
    s.holes.push(h);
  }
  const g = new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: .4, bevelThickness: .4, bevelSegments: 1, curveSegments: 20 });
  add(g, mat, x, y, z, { r: [0, 0, rot] });
  disc(R * .2, 3, 'iron', x, y, z + d);
}

// --- cokół z ciosów
box(92, 7, 48, 'stone', 0, 3.5, 0);
for (const x of [-31, 0, 31]) box(29, 6.4, 3, 'stone', x, 3.4, 24);
box(76, 6, 40, 'stone', 0, 10, 0);
for (const x of [-25, 0, 25]) box(23.5, 5.2, 3, 'stone', x, 10, 19.5);
box(66, 4, 32, 'iron', 0, 15, 0);
// --- szafa: słupy, ściana tylna, wnęka
const Y0 = 17, Y1 = 60;
box(48, Y1 - Y0, 2, 'recess', 0, (Y0 + Y1) / 2, -10);
box(7, Y1 - Y0, 26, 'iron', -25, (Y0 + Y1) / 2, 0);
box(7, Y1 - Y0, 26, 'iron', 25, (Y0 + Y1) / 2, 0);
for (const s of [-1, 1]) {
  box(9.5, 5, 30, 'iron', s * 25, Y0 + 2.5, 0);
  box(9.5, 4, 30, 'iron', s * 25, 40, 0);
  for (const y of [25, 33]) disc(1.3, 2, 'edge', s * 25, y, 13.5);
}
box(58, 5, 20, 'iron', 0, 59, 0);
// przekładnie we wnęce
gear(11.5, 12, 2.5, 'back', -9.5, 38, -6, .05, 4, 1);
gear(9, 10, 2.5, 'back', 11, 39, -5, .32, 4, -1);
// żar za wahadłem
box(30, 3, 3, 'glow', 0, 19, -6);
// --- bęben zegara i tarcza
const CY = 75;
disc(26, 26, 'iron', 0, CY, 0, { seg: 40 });
tor(24, 3.2, 'iron', 0, CY, 14);
disc(21, 3, 'bone', 0, CY, 13.2, { seg: 40 });
for (let i = 0; i < 12; i++) {
  const a = i * Math.PI / 6, big = i % 3 === 0, L = big ? 5 : 3;
  box(big ? 2.4 : 1.5, L, 1, 'ink', Math.sin(a) * (18.6 - L / 2), CY + Math.cos(a) * (18.6 - L / 2), 15, { r: [0, 0, -a] });
  disc(1.5, 2, 'edge', Math.sin(a + .26) * 24, CY + Math.cos(a + .26) * 24, 17);
}
tor(9, .55, 'ring', 0, CY, 14.9);
const hand = (len, w, mat, ang, z) => {
  const g = new T.Group();
  g.position.set(0, CY, z); g.rotation.z = -ang; root.add(g);
  box(w, len, 1, mat, 0, len / 2 - 3, 0, { to: g });
  add(new T.CylinderGeometry(0, w * 1.15, 5, 4), mat, 0, len - 3, 0, { to: g, same: true });
};
hand(14, 2.8, 'ink', -1.05, 16.2);
hand(20.5, 2.6, 'red', P.red, 17.6);
disc(3, 3, 'brass', 0, CY, 18);
// boczne przekładnie wystające z bębna
gear(15, 14, 4, 'brass', -35, 63, 2, 0, 5, 1);
gear(10, 10, 4, 'copper', -43, 40, 4, .36, 4, -1);
box(5, 28, 5, 'iron', -43, 27, -1);
// --- wahadło
const pg = new T.Group();
pg.position.set(0, 57, 5); pg.rotation.z = P.pend; root.add(pg);
box(2, 28, 1.6, 'brass', 0, -13, 0, { to: pg });
disc(7.5, 3, 'brass', 0, -28, 0, { to: pg });
disc(4.7, 4, 'lens', 0, -28, .5, { to: pg });
disc(2, 5, 'volt', 0, -28, .6, { to: pg });
// --- hełm i cewka
box(30, 6, 24, 'iron', 0, 99, 0);
cyl(12, 5, 'iron', 0, 104, 0, { top: 9 });
cyl(4.6, 14, 'dark', 0, 112, 0);
for (let i = 0; i < 4; i++) tor(6.2, 1.35, 'coil', 0, 108.5 + i * 3.1, 0, { r: [Math.PI / 2, 0, 0] });
cyl(7, 2, 'iron', 0, 120.5, 0);
tor(7.5, 3, 'iron', 0, 123.5, 0, { r: [Math.PI / 2, 0, 0] });
add(new T.SphereGeometry(4.6, 20, 14), P.white ? 'arc' : 'volt', 0, 126, 0);
for (const s of [-1, 1]) {           // izolatory po bokach hełmu
  cyl(2.6, 7, 'iron', s * 19, 99, 4); cyl(3.4, 1.8, 'bone', s * 19, 103.5, 4);
  cyl(2.6, 1.8, 'bone', s * 19, 106.5, 4); add(new T.SphereGeometry(2, 12, 8), 'copper', s * 19, 109.5, 4);
}
// --- prawa strona: rura, szkło z żarem
tube([[24, 82, -4], [36, 84, -4], [40, 80, -4], [40, 60, -4]], 2.6, 'iron');
cyl(6.4, 4, 'iron', 40, 57, -2);
cyl(4.6, 26, 'volt', 40, 42, -2);
for (const [x, z] of [[-5, 3], [5, 3], [0, 5.2]]) cyl(.7, 26, 'iron', 40 + x, 42, -2 + z);
cyl(5.4, 2, 'iron', 40, 42, -2);
cyl(6.6, 5, 'iron', 40, 27, -2);
cyl(4.6, 12, 'iron', 40, 20, -2);
// --- lewa strona: ramię, proporzec, łańcuch
box(38, 2.8, 2.8, 'iron', -42, 94.5, 0, { r: [0, 0, -.1] });
box(4, 5, 5, 'iron', -60, 96.4, 0);
const fl = new T.Shape();
[[-4.5, 0], [4.5, 0], [4.5, -23], [2, -20], [0, -30], [-2.4, -21], [-4.5, -26]].forEach((p, i) => (i ? fl.lineTo(p[0] + sway(-p[1]), p[1]) : fl.moveTo(...p)));
add(new T.ExtrudeGeometry(fl, { depth: .8, bevelEnabled: false }), 'cloth', -53, 94, 1, { r: [0, 0, 0] });
box(1.3, 9, 1, 'sigil', -53 + sway(10), 83.5, 2.6); box(4.6, 1.3, 1, 'sigil', -53 + sway(9), 85, 2.6);

// łuki na końcu: numery części reszty bryły stałe w każdej klatce
const bolt = (p) => { for (let i = 1; i < p.length; i++) {
    const a = new T.Vector3(...p[i - 1]), b = new T.Vector3(...p[i]);
    const m = add(new T.CylinderGeometry(.75, .75, a.distanceTo(b) + .8, 6), 'arc', 0, 0, 0, { same: i > 1 });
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
const pt = (x, y, z, i, d) => { const l = new T.PointLight(0xffffff, i, d, 1.2); l.position.set(x, y, z); scene.add(l); return l; };
const fire = pt(0, 22, 0, 45, 48);
out.glow = shot();          // żar paleniska
scene.remove(fire);
pt(40, 42, 12, 26, 32); pt(0, 127, 12, 22 + 38 * (P.light || 0), 44); pt(33, 42, 2, 12, 24);
if (P.light) { pt(-17, 120, 12, 40 * P.light, 40); pt(17, 120, 12, 40 * P.light, 40); }
out.volt = shot();          // prąd: szkło, cewka, łuki
window.out = out; window.ready = true;
