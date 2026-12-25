// Generator Światła Sakralnego: 1 jednostka = 1 komórka sprite'a (120×120), y w górę, ziemia y = 0.
// v2 pod 120 px: mniej, ale grubszych brył. window.shoot(faza korony 0..1, kąt wskazówki, wysuw dyszy, czy ukryć części ruchome).
// Trzy przebiegi: id (R = materiał, G = część), normalna i głębokość w układzie kamery. Tony nadaje pack.py.
import * as THREE from 'three';
const N = 120, S = 6, M = { iron: 1, stone: 2, brass: 3, copper: 4, mirror: 5, lens: 6, core: 7, cloth: 8, cross: 9, red: 10, dial: 11, tube: 12, dark: 13, enamel: 14, sign: 15 };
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

// --- cokół: dwa grube stopnie, bez nitów i okuć; z przodu emaliowana tabliczka z błyskawicą rodziny
const CX = -6, ids = { dyn: [] };
oct(38, 0, 9, M.stone, CX, 0); oct(29, 9, 16, M.iron, CX, 0);
box(28, 16, 4, M.brass, CX, 9.4, 35); box(23.6, 11.8, 2, M.enamel, CX, 9.4, 37);
{ const s = new THREE.Shape(); [[2.4, 5], [-4, -.9], [-.7, -.9], [-2.6, -5], [4, 1], [.8, 1]].forEach(([x, y], i) => i ? s.lineTo(x, y) : s.moveTo(x, y));
  const o = add(flat(new THREE.ExtrudeGeometry(s, { depth: 1.4, bevelEnabled: false })), M.sign, CX, 9.4, 38); o.scale.set(1.25, 1.04, 1); }
// --- cewka: cztery grube zwoje i pierścień Tesli
cyl(7.5, 24, M.dark, CX, 28, 0);
for (let i = 0; i < 4; i++) torus(8.8, 2.3, M.copper, CX, 20.4 + i * 5.3, 0);
torus(12, 3.4, M.brass, CX, 42.5, 0);
lathe([[7.5, 0], [6, 5], [6, 11], [4, 15]], M.iron, CX, 42, -3);
// --- głowica: czasza, szklany bęben i czerwona dysza; oś celuje w prawo-górę i trochę ku widzowi
const dir = V(.70, .36, .74).normalize(), head = new THREE.Group();
head.quaternion.setFromUnitVectors(V(0, 1, 0), dir); head.position.set(CX - 3, 73, 2); scene.add(head);
const dish = []; for (let i = 0; i <= 12; i++) { const r = 18.5 * i / 12; dish.push([r, -12 + 8 * (r / 18.5) ** 2]); }
lathe(dish, M.mirror, 0, 0, 0, head);
lathe(dish.map(([r, h]) => [r + .6, h - 2.5]), M.iron, 0, 0, 0, head);
torus(19, 2.7, M.brass, 0, -4, 0, head);
// korona luster: 8 miejsc, ósme (przy szyi) puste – lustro składa się przed nim i rozkłada za nim
const crown = [], SLOTS = 8, PH = -1.224; ids.crown0 = part + 1;
function mirror(slot) {
  const g = new THREE.Group(), a0 = (slot + 1) * Math.PI * 2 / SLOTS + PH; g.rotation.y = a0; head.add(g);
  const sh = (k, l) => { const s = new THREE.Shape(); s.moveTo(-4.6 + k, k); s.lineTo(4.6 - k, k); s.lineTo(6.7 - k, 8.6 - k * .3); s.lineTo(0, 15 - k * 1.5); s.lineTo(-6.7 + k, 8.6 - k * .3); return flat(new THREE.ExtrudeGeometry(s, { depth: l, bevelEnabled: false })); };
  const p = new THREE.Group(); p.position.set(0, -4, 20.6); p.rotation.x = Math.PI / 2 - .12; g.add(p);
  add(sh(0, 1.6), M.brass, 0, 0, 0, p); ids.dyn.push(part); add(sh(1.7, 2.4), M.mirror, 0, 0, -.4, p); ids.dyn.push(part);
  crown.push({ slot, a0, g, p });
}
for (let i = 0; i < SLOTS - 1; i++) mirror(i);
lathe([[10.5, -8], [11.2, 0], [11.2, 13], [0, 13]], M.lens, 0, 0, 0, head); ids.glass = part;
// dysza: jedzie po bębnie (ładowanie – w tył, strzał – w przód)
const noz = new THREE.Group(); head.add(noz); const n0 = part;
lathe([[11.4, 8], [14, 8], [14, 11], [11.4, 11]], M.brass, 0, 0, 0, noz);
lathe([[13.2, 11], [12.6, 16], [9.4, 22], [0, 22]], M.enamel, 0, 0, 0, noz);
lathe([[7, 21], [10.6, 21], [10.8, 24.4], [7.4, 24.4], [7, 23]], M.brass, 0, 0, 0, noz);
add(new THREE.SphereGeometry(7.5, 24, 12), M.core, 0, 23, 0, noz).scale.y = .3; ids.nozzle = part;
for (let i = n0 + 1; i <= part; i++) ids.dyn.push(i);
// --- prawy kondensator: gruba rura czerwonego żaru, na górze kula iskiernika
const RX = 21, RZ = 11;
lathe([[0, 5], [8, 5], [9, 3], [9, 0], [0, 0]], M.iron, RX, 14, RZ);
cyl(6, 16, M.tube, RX, 26, RZ); ids.tube = part;
lathe([[6, 0], [8.4, 0], [8.4, 3], [5, 6], [2.4, 7], [2.4, 10], [0, 10]], M.iron, RX, 33, RZ);
add(new THREE.SphereGeometry(3.6, 16, 12), M.brass, RX, 45, RZ);
// --- lewy manometr: wielka tarcza z czerwonym polem i grubą wskazówką
let needle;
box(4, 14, 4, M.iron, CX - 25, 20, 12);
{ const g = new THREE.Group(); g.position.set(CX - 25, 32, 15); g.rotation.x = -.05; scene.add(g);
  const a = cyl(9.6, 3, M.brass, 0, 0, 0, g); a.rotation.x = Math.PI / 2; const b = cyl(7.2, 3.6, M.dial, 0, 0, 0, g); b.rotation.x = Math.PI / 2;
  add(new THREE.RingGeometry(4, 7.3, 24, 1, -.75, 1.75), M.red, 0, 0, 1.9, g);
  needle = new THREE.Group(); needle.position.z = 2.4; g.add(needle); box(1.9, 7.4, .6, M.dark, 0, 2.3, 0, needle); ids.dyn.push(part); }
// --- proporzec na wysięgniku: szeroki, dwa zęby, gruby krzyż
const PX = -39, PZ = -6;
cyl(2, 52, M.iron, PX, 34, PZ); box(19, 3, 3, M.iron, PX - 5, 58, PZ);
{ const s = new THREE.Shape(); [[-6.6, 0], [6.6, 0], [6.6, -30], [0, -23.5], [-6.6, -30]].forEach(([x, y], i) => i ? s.lineTo(x, y) : s.moveTo(x, y));
  add(new THREE.ShapeGeometry(s), M.cloth, PX - 6.6, 57, PZ + 2.5); const c = mat(M.cross); add(new THREE.BoxGeometry(2, 12, .4), c, PX - 6.6, 46, PZ + 3); add(new THREE.BoxGeometry(7, 2, .4), c, PX - 6.6, 48, PZ + 3); }

mirror(-1); ids.extra = part - 1;                                              // lustro wychodzące z pustego miejsca

const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 400), P = .24;
const c0 = V(0, 52.55, 0); cam.position.set(0, c0.y + Math.sin(P) * 200, Math.cos(P) * 200); cam.lookAt(c0); cam.updateMatrixWorld();
const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setSize(N * S, N * S); r.setClearColor(0, 0);
const turn = Math.PI * 2 / SLOTS, smooth = (t) => t * t * (3 - 2 * t);
window.shoot = (ph, ang, slide, hide) => {
  noz.visible = !hide; noz.position.y = slide;
  for (const c of crown) {
    const k = c.slot === SLOTS - 2 ? 1 - smooth(ph) : c.slot === -1 ? smooth(ph) : 1;
    c.g.visible = !hide && k > .04; c.g.rotation.y = c.a0 + ph * turn; c.p.scale.setScalar(Math.max(k, .01));
  }
  needle.visible = !hide; needle.rotation.z = ang; 
  const out = {};
  ['id', 'nrm', 'pos'].forEach((k, m) => { mats.forEach((q) => { q.uniforms.mode.value = m; }); r.render(scene, cam); out[k] = r.domElement.toDataURL(); });
  return out;
};
head.updateMatrixWorld();
const pt = (t) => { const v = V(0, t, 0).applyMatrix4(head.matrixWorld).applyMatrix4(cam.matrixWorldInverse); return [v.x + N / 2, N / 2 - v.y, v.z]; };
const wp = (x, y, z) => { const v = V(x, y, z).applyMatrix4(cam.matrixWorldInverse); return [v.x + N / 2, N / 2 - v.y, v.z]; };
const pts = { core: pt(-6), nose: pt(25), far: pt(100), tube: wp(RX, 26, RZ), ring: wp(CX, 42.5, 0), ball: wp(RX, 45, RZ), ids };
window.pts = pts;
