// Kondensator Strachu v2 (pod 120 px: nic cieńszego niż 2 komórki). 1 jednostka = 1 komórka siatki 120×120 (w grze ×2). Przebiegi: id (R = część, G = materiał),
// key (światło z lewej-góry z cieniami), hot (żar płyty), arc (światło iskry). Tony i kontur: pack.py.
import * as THREE from 'three';
const N = 120, S = 8;
export const M = { iron: 1, stone: 2, crystal: 3, copper: 4, cloth: 5, emblem: 6, ember: 7, dark: 8, enamel: 9, bone: 10 };
const root = new THREE.Group(), items = [];
let part = 0, crystals = false;                  // crystals: warstwa ruchoma (osobny przebieg)
function add(g, m, x, y, z, o = {}) {
  const e = new THREE.Mesh(g);
  e.position.set(x, y, z);
  if (o.rx) e.rotation.x = o.rx;
  if (o.ry) e.rotation.y = o.ry;
  if (o.rz) e.rotation.z = o.rz;
  if (!o.same) part++;
  e.castShadow = e.receiveShadow = true;
  e.userData = { part, m, flat: !!o.flat, crystals };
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

// --- podest: jeden stopień kamienny, jeden żelazny, bez fug i nitów
box(M.stone, -48, 48, 0, 9, -20, 24);
box(M.iron, -46.5, 46.5, 9, 15, -16, 19);
// palenisko z żarem i czterema grubymi prętami
box(M.iron, -21, 21, 15, 21, -10, 17);
box(M.ember, -18, 18, 20.6, 21.6, -8, 15);
for (const x of [-12.5, 0, 12.5]) box(M.iron, x - 1.6, x + 1.6, 21, 23, -9, 16);
box(M.iron, -20, 20, 20, 25, -12, -9);
// czerwona emaliowana tabliczka firmowa (znak rodziny – błyskawica – rysuje pack.py)
box(M.copper, -13, 13, 1, 15.5, 24, 25.4);
box(M.enamel, -11.4, 11.4, 2.6, 13.9, 25, 26.4);

// --- rama: dwa słupy z głowicami w czerwonej emalii, belka
for (const s of [-1, 1]) {
  const x = s * 27;
  cyl(M.iron, x, 15, 23, 8);
  cyl(M.iron, x, 22, 80, 5.4);
  box(M.iron, x - 7.6, x + 7.6, 77.5, 81, -8, 8.4);
  box(M.enamel, x - 6.6, x + 6.6, 80.5, 93, -7, 7.6);
  box(M.iron, x - 7.8, x + 7.8, 92.5, 96, -8, 8.6);
  cyl(M.iron, x, 96, 101, 4.6);
}
box(M.iron, -21, 21, 82, 91, -5, 5);

// --- wielki manometr strachu jako zwieńczenie (tarcza i wskazówka: pack.py)
add(new THREE.CylinderGeometry(12.6, 12.6, 5, 28), M.iron, 0, 95.5, 6, { rx: Math.PI / 2 });
add(new THREE.CylinderGeometry(11.2, 11.2, 5.6, 28), M.copper, 0, 95.5, 6.4, { rx: Math.PI / 2 });
add(new THREE.CylinderGeometry(9.4, 9.4, 6.2, 28), M.bone, 0, 95.5, 6.8, { rx: Math.PI / 2 });

// --- cewki: cztery grube zwoje, duża kula, gruby przewód do głowicy
for (const s of [-1, 1]) {
  const x = s * 39.5, z = 9;
  cyl(M.iron, x, 14, 20, 7.4, z);
  cyl(M.dark, x, 20, 44, 4, z, { n: 12 });
  for (let i = 0; i < 4; i++) add(new THREE.TorusGeometry(4.9, 2.1, 8, 24), M.copper, x, 23 + i * 5.6, z, { rx: Math.PI / 2 });
  cyl(M.iron, x, 43, 47, 6.4, z);
  add(new THREE.SphereGeometry(5, 20, 14), M.copper, x, 51.5, z);
  tube(M.copper, [[x, 55, z], [x + s * .5, 66, 7], [x - s * 1.5, 78, 3], [s * 33, 85, 1]], 1.6);
}

// --- warstwa ruchoma: dwa kryształy w czapach, zsuwają się ku sobie po belce
crystals = true;
for (const s of [-1, 1]) {
  const x = s * 12;
  cyl(M.iron, x, 79, 84, 3.2, 3, { n: 10 });
  cyl(M.iron, x, 73, 80, 9.2, 0, { n: 6, r1: 6.6 });
  const R = [[74, 7.4, 0], [67, 8.8, 0], [48, 8.4, 0], [30, .3, -s * 2.4]], pos = [];
  const v = ([y, r, dx], i) => { const a = Math.PI / 6 + s * .3 + i * Math.PI / 3; return [dx + Math.cos(a) * r, y, Math.sin(a) * r * .85]; };
  for (let k = 0; k < R.length - 1; k++) for (let i = 0; i < 6; i++) {
    const a = v(R[k], i), b = v(R[k], i + 1), c = v(R[k + 1], i + 1), d = v(R[k + 1], i);
    pos.push(...a, ...b, ...c, ...a, ...c, ...d);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.computeVertexNormals();
  const face = new Float32Array(pos.length);
  for (let i = 0; i < pos.length / 3; i++) face.set([1, 1, (Math.floor(i / 6) % 6 + 1) / 255], i * 3);   // ta sama ścianka przez całą wysokość
  g.setAttribute('color', new THREE.BufferAttribute(face, 3));
  add(g, M.crystal, x, 0, 0, { flat: true });
}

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
function pass(name, layer) {
  key.visible = amb.visible = name === 'key'; hot.forEach((l) => { l.visible = name === 'hot'; }); arc.visible = name === 'arc';
  for (const e of items) e.visible = e.userData.crystals === layer;
  for (const e of items) e.material = name === 'id' ? e.userData.id : e.userData.lit;
  r.render(scene, cam); return r.domElement.toDataURL('image/png');
}
window.shoot = () => Object.fromEntries([['base', false], ['cryst', true]].flatMap(([p, l]) => ['id', 'key', 'hot', 'arc'].map((n) => [`${p}_${n}`, pass(n, l)])));
window.ready = true;
