// Kondensator Strachu: 1 jednostka = 1 komórka siatki 120×120 (w grze ×2). Przebiegi: id (R = część, G = materiał),
// key (światło z lewej-góry z cieniami), hot (żar płyty), arc (światło iskry). Tony i kontur: pack.py.
import * as THREE from 'three';
const N = 120, S = 8;
export const M = { iron: 1, stone: 2, crystal: 3, copper: 4, cloth: 5, emblem: 6, ember: 7, dark: 8, chain: 9, bone: 10 };
const root = new THREE.Group(), items = [];
let part = 0;
function add(g, m, x, y, z, o = {}) {
  const e = new THREE.Mesh(g);
  e.position.set(x, y, z);
  if (o.rx) e.rotation.x = o.rx;
  if (o.ry) e.rotation.y = o.ry;
  if (o.rz) e.rotation.z = o.rz;
  if (!o.same) part++;
  e.castShadow = e.receiveShadow = true;
  e.userData = { part, m, flat: !!o.flat };
  root.add(e); items.push(e);
  return e;
}
const box = (m, x0, x1, y0, y1, z0, z1, o) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, o);
const cyl = (m, x, y0, y1, r, z = 0, o = {}) => add(new THREE.CylinderGeometry(o.r1 ?? r, r, y1 - y0, o.n ?? 8), m, x, (y0 + y1) / 2, z, { flat: (o.n ?? 8) < 12, ry: Math.PI / (o.n ?? 8), ...o });
const bar = (m, x0, x1, y, r, z = 0, o = {}) => add(new THREE.CylinderGeometry(r, r, x1 - x0, 10), m, (x0 + x1) / 2, y, z, { rz: Math.PI / 2, ...o });
function tube(m, pts, r, o) {
  const c = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), false, 'centripetal');
  return add(new THREE.TubeGeometry(c, 60, r, 8), m, 0, 0, 0, o);
}
function chain(x, y0, y1, z) {
  let i = 0;
  for (let y = y1; y > y0; y -= 3.3, i++) {
    const t = add(new THREE.TorusGeometry(1.55, .62, 6, 12), M.chain, x, y - 1.9, z, { same: i > 0 });
    t.scale.set(i % 2 ? .38 : 1, 1.35, 1);
  }
}

// --- podest: dwa stopnie, bloki po bokach, palenisko pośrodku
box(M.stone, -55, 55, 0, 7, -22, 24);
for (const x of [-37, -14, 12, 36]) box(M.dark, x, x + .9, 0, 6.2, 23.5, 24.3);
box(M.stone, -47, 47, 7, 14, -18, 19);
for (const s of [-1, 1]) {
  box(M.iron, s < 0 ? -45 : 23, s < 0 ? -23 : 45, 14, 20, -14, 15);
  for (const k of [0, 1]) add(new THREE.SphereGeometry(1.1, 8, 6), M.bone, s * (27 + k * 14), 17, 15.4);
}
box(M.stone, -21, 21, 14, 21, -8, 17);                                    // palenisko
box(M.iron, -23.5, 23.5, 20, 22.5, -10, 18.5);
box(M.ember, -19, 19, 22.4, 23.4, -8, 16);                                // żarząca się płyta
for (let i = 0; i < 6; i++) box(M.iron, -17.6 + i * 6.6, -15.6 + i * 6.6, 23, 25, -9, 17);   // ruszt
box(M.iron, -21, 21, 22, 27, -11, -8);
for (let i = 0; i < 3; i++) box(M.ember, -12.5 + i * 10, -7.5 + i * 10, 15.6, 18.2, 16.6, 17.3);  // szczeliny paleniska
// schodek z przodu
box(M.stone, -13, 13, 0, 3.4, 24, 30);

// --- rama
for (const s of [-1, 1]) {
  const x = s * 29;
  cyl(M.iron, x, 20, 28, 7.6); cyl(M.iron, x, 27, 30.5, 8.6);
  cyl(M.iron, x, 30, 80, 5.2);
  cyl(M.iron, x, 52, 54.6, 6.2);
  cyl(M.iron, x, 78, 82, 7.8);
  box(M.iron, x - 6.4, x + 6.4, 82, 97, -7, 7.5);
  add(new THREE.CylinderGeometry(2.3, 2.3, 2, 6), M.bone, x, 89.5, 8, { rx: Math.PI / 2, flat: true });
  cyl(M.iron, x, 97, 107, 5.4); cyl(M.iron, x, 106, 111.5, 7.8);
  cyl(M.iron, x, 111, 113.5, 5.8);
}
box(M.iron, -23, 23, 85.5, 94.5, -4.5, 5);
box(M.iron, -5, 5, 84, 96, -5.5, 6.2);
for (const x of [-18, -9.5, 9.5, 18]) add(new THREE.SphereGeometry(1, 8, 6), M.bone, x, 90, 5.2);
// belki boczne: proporzec i łańcuch
bar(M.iron, -57, -35, 91, 1.9); cyl(M.iron, -56, 88.3, 93.7, 2.4, 0); cyl(M.iron, -38, 88.3, 93.7, 2.6, 0);
bar(M.iron, 35, 57, 89, 1.9); cyl(M.iron, 55.5, 86.3, 91.7, 2.4, 0); cyl(M.iron, 48, 86.5, 91.5, 2.6, 0);
{
  const s = new THREE.Shape([[-56, 90], [-42.5, 90], [-42.5, 72], [-44.4, 67], [-45.6, 71], [-47, 70], [-48.6, 62.5], [-50.6, 69], [-52.2, 65.5], [-53.4, 72], [-56, 69]].map((p) => new THREE.Vector2(...p)));
  add(new THREE.ExtrudeGeometry(s, { depth: .8, bevelEnabled: false }), M.cloth, 0, 0, 2.2);
  box(M.emblem, -49.8, -48.2, 73, 85, 3, 3.6); box(M.emblem, -52, -46, 80, 81.6, 3, 3.6, { same: true });
}
chain(48, 66, 88, 1);

// --- kryształy w żelaznych czapach
for (const s of [-1, 1]) {
  const x = s * 13;
  cyl(M.iron, x, 80, 86, 2.4, 0, { n: 10 });
  cyl(M.iron, x, 77, 81, 6.2, 0, { n: 6 });
  cyl(M.iron, x, 73, 77.4, 10.6, 0, { n: 6, r1: 9 });
  // bryła: pierścienie 6-kątne, ostrze ściągnięte ku środkowi
  const R = [[74, 7.6, 0], [68, 10, 0], [50, 9.2, 0], [31.5, .2, -s * 3.4]], pos = [];
  const v = ([y, r, dx], i) => { const a = Math.PI / 6 + s * .22 + i * Math.PI / 3; return [dx + Math.cos(a) * r, y, Math.sin(a) * r * .85]; };
  for (let k = 0; k < R.length - 1; k++) for (let i = 0; i < 6; i++) {
    const a = v(R[k], i), b = v(R[k], i + 1), c = v(R[k + 1], i + 1), d = v(R[k + 1], i);
    pos.push(...a, ...b, ...c, ...a, ...c, ...d);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.computeVertexNormals();
  const face = new Float32Array(pos.length);
  for (let i = 0; i < pos.length / 3; i++) face.set([1, 1, (Math.floor(i / 6) + 1) / 255], i * 3);
  g.setAttribute('color', new THREE.BufferAttribute(face, 3));
  add(g, M.crystal, x, 0, 0, { flat: true });
  // styki, między którymi skacze iskra
  add(new THREE.SphereGeometry(1.7, 10, 8), M.copper, x - s * 9.2, 59, 5);
}

// --- cewki miedziane na izolatorach
for (const s of [-1, 1]) {
  const x = s * 44, z = 8;
  cyl(M.iron, x, 14, 23, 6.6, z); cyl(M.iron, x, 22, 25, 7.6, z);
  cyl(M.dark, x, 25, 46, 3.2, z, { n: 12 });
  for (let i = 0; i < 6; i++) add(new THREE.TorusGeometry(4.6, 1.55, 8, 24), M.copper, x, 27.2 + i * 3.5, z, { rx: Math.PI / 2 });
  cyl(M.iron, x, 46, 48.6, 6.2, z); cyl(M.iron, x, 48, 51.5, 2.2, z, { n: 10 });
  add(new THREE.SphereGeometry(3.6, 16, 12), M.copper, x, 53.4, z);
  tube(M.copper, [[x - s * 2, 54, z], [s * 37, 60, 10], [s * 32, 71, 9], [s * 26, 77, 9], [s * 19, 78.5, 8], [s * 17, 79, 5]], 1.05);
}
// manometr strachu na belce, zawór na podeście
add(new THREE.CylinderGeometry(6.6, 6.6, 2.4, 24), M.iron, 0, 90.5, 6.8, { rx: Math.PI / 2 });
add(new THREE.CylinderGeometry(4.8, 4.8, 2.8, 24), M.bone, 0, 90.5, 7.2, { rx: Math.PI / 2 });
add(new THREE.TorusGeometry(3.2, .8, 6, 18), M.copper, 33.5, 10.5, 20.5);
box(M.copper, 30.5, 36.5, 10, 11, 20, 21, { same: true });

// --- przebiegi
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S, false); r.setClearColor(0, 0);
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-60, 60, 60, -60, 1, 600), P = .2;
cam.position.set(0, 56.5 + Math.sin(P) * 200, Math.cos(P) * 200); cam.lookAt(0, 56.5, 0);
const scene = new THREE.Scene(); scene.add(root);
const key = new THREE.DirectionalLight(0xffffff, 2.6);
key.position.set(-80, 150, 110); key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.002; key.shadow.normalBias = .3;
Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 });
key.target.position.set(0, 50, 0); scene.add(key, key.target);
const amb = new THREE.HemisphereLight(0xffffff, 0x222222, .42); scene.add(amb);
const hot = [-12, 0, 12].map((x) => { const l = new THREE.PointLight(0xffffff, 700, 90, 1.7); l.position.set(x, 30, 9); scene.add(l); return l; });
const arc = new THREE.PointLight(0xffffff, 1300, 80, 1.7); arc.position.set(0, 57, 13); scene.add(arc);
const idm = (e) => new THREE.MeshBasicMaterial({ vertexColors: !!e.geometry.attributes.color, color: new THREE.Color().setRGB(e.userData.part / 255, e.userData.m / 255, e.geometry.attributes.color ? 1 : 0, THREE.LinearSRGBColorSpace), side: 2 });
const lit = new Map();
for (const e of items) { e.userData.id = idm(e); e.userData.lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2, flatShading: e.userData.flat }); }
function pass(name) {
  key.visible = amb.visible = name === 'key'; hot.forEach((l) => { l.visible = name === 'hot'; }); arc.visible = name === 'arc';
  for (const e of items) e.material = name === 'id' ? e.userData.id : e.userData.lit;
  r.render(scene, cam); return r.domElement.toDataURL('image/png');
}
window.shoot = () => Object.fromEntries(['id', 'key', 'hot', 'arc'].map((n) => [n, pass(n)]));
window.ready = true;
