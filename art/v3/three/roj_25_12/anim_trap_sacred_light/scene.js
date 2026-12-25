// Generator Światła Sakralnego: 1 jednostka = 1 komórka sprite'a (120×120), y w górę, ziemia y = 0.
// Wersja animowana: window.shoot(faza korony 0..1, kąt wskazówki, czy ukryć części ruchome).
// Trzy przebiegi: id (R = materiał, G = część), normalna i głębokość w układzie kamery. Tony nadaje pack.py.
import * as THREE from 'three';
const N = 120, S = 6, M = { iron: 1, stone: 2, brass: 3, copper: 4, mirror: 5, lens: 6, core: 7, cloth: 8, cross: 9, red: 10, dial: 11, tube: 12, dark: 13 };
const scene = new THREE.Scene(), mats = [];
let part = 0;
function mat(m) {
  part += 1;
  const q = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: new THREE.Vector2(m / 255, (part % 255) / 255) }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'uniform vec2 id; uniform int mode; varying vec3 n; varying float z; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; float d = clamp((z + 300.) / 200., 0., .9999) * 255.; gl_FragColor = mode == 0 ? vec4(id, 0., 1.) : mode == 1 ? vec4(k * .5 + .5, 1.) : vec4(floor(d) / 255., fract(d), 0., 1.); }' });
  mats.push(q); return q;
}
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
function add(g, m, x = 0, y = 0, z = 0, to = scene) { const o = new THREE.Mesh(g, typeof m === 'number' ? mat(m) : m); o.position.set(x, y, z); to.add(o); return o; }
const flat = (g) => { const k = g.index ? g.toNonIndexed() : g; k.computeVertexNormals(); return k; };
const lathe = (prof, m, x = 0, y = 0, z = 0, to = scene, seg = 48) => add(new THREE.LatheGeometry(prof.map(([r, h]) => new THREE.Vector2(r, h)), seg), m, x, y, z, to);
const oct = (r, y0, y1, m, x = 0, z = 0, seg = 8, bev = 1.4) => { const g = flat(new THREE.LatheGeometry([[0, y1], [r - bev, y1], [r, y1 - bev], [r, y0], [0, y0]].map(([a, b]) => new THREE.Vector2(a, b)), seg)); g.rotateY(Math.PI / seg); return add(g, m, x, 0, z); };
const box = (w, h, d, m, x, y, z, to = scene) => add(flat(new THREE.BoxGeometry(w, h, d)), m, x, y, z, to);
const torus = (r, t, m, x, y, z, to = scene, seg = 64) => { const o = add(new THREE.TorusGeometry(r, t, 14, seg), m, x, y, z, to); o.rotation.x = Math.PI / 2; return o; };
const tube = (p, r, m, to = scene) => add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(p.map((q) => V(...q)), false, 'centripetal'), 60, r, 12), m, 0, 0, 0, to);
const cyl = (r, h, m, x, y, z, to = scene) => add(new THREE.CylinderGeometry(r, r, h, 20), m, x, y, z, to);

// --- cokół: dwa ośmioboczne stopnie, okucia i nity
const CX = -5;
oct(41, 0, 8, M.stone, CX, 0); oct(33, 8, 14, M.iron, CX, 0); oct(19, 14, 19, M.iron, CX, 0);
for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4 + Math.PI / 8, o = box(4, 9.5, 4, M.iron, CX + Math.sin(a) * 40, 4.7, Math.cos(a) * 40); o.rotation.y = a; }
for (const x of [-9, 0, 9]) add(new THREE.SphereGeometry(1.1, 10, 8), M.iron, CX + x, 11, 31);
// okienko żaru i manometr z przodu
box(9, 7, 3, M.iron, CX - 17, 11.5, 27); box(4.6, 3.6, 4, M.red, CX - 17, 11.5, 27.6);
// --- cewka zasilająca: rdzeń, zwoje, pierścień Tesli
cyl(7.5, 22, M.dark, CX, 29, 0);
for (let i = 0; i < 7; i++) torus(8.6, 1.35, M.copper, CX, 21.5 + i * 2.75, 0);
lathe([[0, 3], [11, 3], [12, 2], [12, 0], [0, 0]], M.iron, CX, 18.5, 0);
lathe([[0, 3], [10, 3], [11, 1.5], [9, 0], [0, 0]], M.iron, CX, 40, 0);
torus(12, 2.7, M.brass, CX, 45, 0);
for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + .75; cyl(1.1, 24, M.iron, CX + Math.sin(a) * 13, 29, Math.cos(a) * 13); }
// --- szyja i widełki
lathe([[7, 0], [5, 4], [4.2, 9], [5.5, 14], [5.5, 17], [3, 19]], M.iron, CX, 44, -3);
// --- głowica: oś celuje w prawo-górę i trochę ku widzowi
const dir = V(.70, .36, .74).normalize(), head = new THREE.Group();
head.quaternion.setFromUnitVectors(V(0, 1, 0), dir); head.position.set(CX - 2, 74.6, 2); scene.add(head);
const PH = -2.62, dish = []; for (let i = 0; i <= 12; i++) { const r = 21 * i / 12; dish.push([r, -13 + 9 * (r / 21) ** 2]); }
lathe(dish, M.mirror, 0, 0, 0, head);
lathe(dish.map(([r, h]) => [r + .6, h - 2.5]), M.iron, 0, 0, 0, head);
torus(21.5, 2, M.brass, 0, -4, 0, head);
torus(12.5, .55, M.iron, 0, -9.3, 0, head);
// korona luster: 9 miejsc, dziewiąte (przy szyi) puste – lustro składa się przed nim i rozkłada za nim
const crown = [], ids = { dyn: [], crown0: part + 1 };
function mirror(slot) {
  const g = new THREE.Group(), a0 = (slot + 3) * Math.PI * 2 / 9 + PH; g.rotation.y = a0; head.add(g);
  const sh = (k, l) => { const s = new THREE.Shape(); s.moveTo(-3.1 + k, 0 + k); s.lineTo(3.1 - k, 0 + k); s.lineTo(4.3 - k, 8 - k * .3); s.lineTo(0, 13 - k * 1.7); s.lineTo(-4.3 + k, 8 - k * .3); return flat(new THREE.ExtrudeGeometry(s, { depth: l, bevelEnabled: false })); };
  const p = new THREE.Group(); p.position.set(0, -4, 23.4); p.rotation.x = Math.PI / 2 - .12; g.add(p);
  add(sh(0, 1.6), M.brass, 0, 0, 0, p); ids.dyn.push(part); add(sh(1.15, 2.4), M.mirror, 0, 0, -.4, p); ids.dyn.push(part);
  crown.push({ slot, a0, g, p });
}
for (let i = 0; i < 8; i++) mirror(i);
const ROD = .72;
function lens(t, r, w) {
  lathe([[r, -w], [r + 1.9, -w], [r + 2.4, 0], [r + 1.9, w], [r, w]], M.brass, 0, t, 0, head);
  const g = new THREE.SphereGeometry(r + .3, 40, 20); g.scale(1, .26, 1); add(g, M.lens, 0, t, 0, head); (ids.lens ||= []).push(part);
  for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + .3; add(new THREE.SphereGeometry(.95, 8, 6), M.iron, Math.sin(a) * (r + 2.2), t, Math.cos(a) * (r + 2.2), head); }
}
lens(9, 12, 1.5); lens(23, 7, 1.7);
lathe([[7.4, 0], [8, 1.5], [6.2, 6], [5, 6], [5, 5]], M.iron, 0, 24.5, 0, head);
add(new THREE.SphereGeometry(4.8, 20, 10), M.core, 0, 28.2, 0, head).scale.y = .3; ids.nozzle = part;
for (let i = 0; i < 3; i++) { const a = i * Math.PI * 2 / 3 + ROD, u = [Math.sin(a), Math.cos(a)];
  tube([[u[0] * 21.5, -4, u[1] * 21.5], [u[0] * 14.6, 9, u[1] * 14.6], [u[0] * 9.4, 23, u[1] * 9.4]], .95, M.iron, head); }
add(new THREE.SphereGeometry(3.4, 16, 12), M.core, 0, -6, 0, head);
// --- prawy kondensator: szklana rura w okuciu, przewód do cewki
const RX = 24, RZ = 12;
lathe([[0, 5], [6, 5], [7.2, 3], [7.2, 0], [0, 0]], M.iron, RX, 13, RZ);
cyl(4.3, 14, M.tube, RX, 25, RZ);
lathe([[4.5, 0], [6.6, 0], [6.6, 3], [4.6, 5], [2, 6.5], [1.6, 10], [0, 11]], M.iron, RX, 31, RZ);
for (const a of [.5, 2.1, 3.7, 5.3]) cyl(.75, 14, M.iron, RX + Math.sin(a) * 5.6, 25, RZ + Math.cos(a) * 5.6);
add(new THREE.SphereGeometry(2, 14, 10), M.brass, RX, 42.5, RZ);
tube([[RX - 1, 40, RZ - 2], [RX - 5, 50, 4], [CX + 17, 51, 0], [CX + 11, 46, 0]], 1.1, M.copper);
let needle;
// --- lewy manometr na rurze
tube([[CX - 24, 13, 14], [CX - 24, 24, 14], [CX - 20, 29, 12], [CX - 10, 29, 6]], 1.6, M.iron);
{ const g = new THREE.Group(); g.position.set(CX - 24, 31, 17); g.rotation.x = -.05; scene.add(g);
  const a = cyl(6, 3, M.brass, 0, 0, 0, g); a.rotation.x = Math.PI / 2; const b = cyl(4.4, 3.6, M.dial, 0, 0, 0, g); b.rotation.x = Math.PI / 2;
  const h = box(.9, 4, .6, M.dark, .8, 1.1, 2.1, g); h.rotation.z = -.6; needle = h; ids.dyn.push(part); }
// --- proporzec na wysięgniku
const PX = -42, PZ = -4;
cyl(1.6, 50, M.iron, PX, 32, PZ); lathe([[2.6, 0], [2.6, 2], [0, 6]], M.iron, PX, 56, PZ); box(5, 5, 5, M.iron, PX, 9.5, PZ); box(18, 2, 2, M.iron, PX - 6, 53, PZ);
{ const s = new THREE.Shape(); [[-5, 0], [5, 0], [5, -22], [2.6, -19], [.6, -28], [-1.8, -21], [-3.4, -25], [-5, -20]].forEach(([x, y], i) => i ? s.lineTo(x, y) : s.moveTo(x, y));
  add(new THREE.ShapeGeometry(s), M.cloth, PX - 9, 52, PZ + 1.5); const c = mat(M.cross); add(new THREE.BoxGeometry(1.2, 9, .4), c, PX - 9, 42, PZ + 2); add(new THREE.BoxGeometry(5, 1.2, .4), c, PX - 9, 43.5, PZ + 2); }

mirror(-1); ids.extra = part - 1;                                              // lustro wychodzące z pustego miejsca

const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 400), P = .24;
const c0 = V(0, 50.5, 0); cam.position.set(0, c0.y + Math.sin(P) * 200, Math.cos(P) * 200); cam.lookAt(c0); cam.updateMatrixWorld();
const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setSize(N * S, N * S); r.setClearColor(0, 0);
const turn = Math.PI * 2 / 9, smooth = (t) => t * t * (3 - 2 * t);
window.shoot = (ph, ang, hide) => {
  for (const c of crown) {
    const k = c.slot === 7 ? 1 - smooth(ph) : c.slot === -1 ? smooth(ph) : 1;
    c.g.visible = !hide && k > .04; c.g.rotation.y = c.a0 + ph * turn; c.p.scale.setScalar(Math.max(k, .01));
  }
  needle.visible = !hide; needle.rotation.z = ang; needle.position.set(-Math.sin(ang) * 1.4168, Math.cos(ang) * 1.3328, 2.1);
  const out = {};
  ['id', 'nrm', 'pos'].forEach((k, m) => { mats.forEach((q) => { q.uniforms.mode.value = m; }); r.render(scene, cam); out[k] = r.domElement.toDataURL(); });
  return out;
};
head.updateMatrixWorld();
const pt = (t) => { const v = V(0, t, 0).applyMatrix4(head.matrixWorld).applyMatrix4(cam.matrixWorldInverse); return [v.x + N / 2, N / 2 - v.y, v.z]; };
const wp = (x, y, z) => { const v = V(x, y, z).applyMatrix4(cam.matrixWorldInverse); return [v.x + N / 2, N / 2 - v.y, v.z]; };
const pts = { core: pt(-6), lens1: pt(9), lens2: pt(23), nose: pt(30), far: pt(100), tube: wp(RX, 25, RZ), red: wp(CX - 17, 11.5, 30), ring: wp(CX, 45, 0), ball: wp(RX, 42.5, RZ), ids };
window.pts = pts;
