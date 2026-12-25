// Projektor Sigili: 1 jednostka = 1 komórka grafiki (120 × 120), y w górę, posadzka y = 0, światło z lewej-góry.
// Trzy przebiegi: id (R = część, G = głębokość), nrm (normalna w kamerze), lit (jasność białej bryły z cieniami).
import * as THREE from 'three';

const N = 120, S = 8, EL = 14 * Math.PI / 180;
const v = (x, y, z = 0) => new THREE.Vector3(x - 60, y, z);
const scene = new THREE.Scene(), parts = [], mats = ['']; // mats[id] = nazwa materiału

function add(g, m, parent = scene, same = false) {
  if (!same) mats.push(m);
  const o = new THREE.Mesh(g, null);
  o.userData.id = mats.length - 1;
  parts.push(o); parent.add(o);
  return o;
}
function pivot(list, at) {                                       // części w grupie obracanej wokół punktu
  const g = new THREE.Group(); g.position.copy(at); scene.add(g); g.updateMatrixWorld(); list.forEach((o) => g.attach(o)); return g;
}
function box(x, y, z, w, h, d, m, ry = 0) {
  const o = add(new THREE.BoxGeometry(w, h, d), m); o.position.copy(v(x, y + h / 2, z)); o.rotation.y = ry; return o;
}
function lathe(x, z, prof, m, seg = 40, parent = scene) {      // profil [[r, y], …]
  const o = add(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r, y)), seg), m, parent);
  if (parent === scene) o.position.copy(v(x, 0, z)); return o;
}
const cyl = (x, z, r, y0, y1, m, r2 = r, seg = 40) => lathe(x, z, [[0, y0], [r, y0], [r2, y1], [0, y1]], m, seg);
function rod(a, b, r, m, seg = 12) {
  const d = b.clone().sub(a), o = add(new THREE.CylinderGeometry(r, r, d.length(), seg), m);
  o.position.copy(a).addScaledVector(d, .5); o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize()); return o;
}
function pipe(pts, r, m) {
  for (let i = 1; i < pts.length; i++) rod(v(...pts[i - 1]), v(...pts[i]), r, m);
  pts.slice(1, -1).forEach((p) => { const o = add(new THREE.SphereGeometry(r * 1.35, 14, 10), m); o.position.copy(v(...p)); });
}

// ── cokół: trzy wielkie bloki
for (const [cx, w] of [[29, 24], [54, 25], [84, 34]]) box(cx, 0, cx > 70 ? 4 : 8, w - .8, 5.5, cx > 70 ? 24 : 40, 'stone');
// ── bęben podstawy
const BX = 54, BR = 24;
cyl(BX, 2, BR, 5, 23, 'stone');
for (const a of [-.95, 1.05]) box(BX + Math.sin(a) * BR, 5, 2 + Math.cos(a) * BR, 6, 18, 3, 'iron', a);
lathe(BX, 2, [[0, 22], [BR + 1, 22], [BR + 3, 23.5], [BR + 3, 28], [BR + 1.5, 29], [0, 29]], 'iron');
// ── łuk i wielkie koło: 4 grube szprychy (symetria 90°)
const WX = 54, WY = 13, WZ = 28;
const hole = add(new THREE.CircleGeometry(12.4, 40), 'hole'); hole.position.copy(v(WX, WY, WZ - 1.6));
box(WX, 1, WZ - 2.4, 24, 12, 1.6, 'hole');
const arch = add(new THREE.TorusGeometry(13.2, 2.6, 8, 28, Math.PI), 'stone_hi'); arch.position.copy(v(WX, WY, WZ));
box(WX - 13.2, 0, WZ, 5.4, 13.5, 5, 'stone_hi'); box(WX + 13.2, 0, WZ, 5.4, 13.5, 5, 'stone_hi');
const wheel = add(new THREE.TorusGeometry(8.6, 1.9, 8, 32), 'brass'); wheel.position.copy(v(WX, WY, WZ + .6));
for (let i = 0; i < 2; i++) {
  const a = i * Math.PI / 2 + Math.PI / 4, c = Math.cos(a) * 8.4, s = Math.sin(a) * 8.4;
  rod(v(WX - c, WY - s, WZ + .4), v(WX + c, WY + s, WZ + .4), 1.6, 'brass');
}
const hub = add(new THREE.SphereGeometry(3, 16, 12), 'brass'); hub.position.copy(v(WX, WY, WZ + 1.5));
const wheelG = pivot(parts.slice(parts.indexOf(wheel)), v(WX, WY, WZ + .6));
// ── wieżyczka z emaliowaną tabliczką firmy
const TX = 58, TA = 0;
box(TX, 29, 2, 27, 18, 19, 'stone', TA);
for (const dx of [-12.4, 12.4]) box(TX + dx, 29, 11, 4.6, 18, 4, 'iron', TA);
box(TX, 47, 2, 31, 4.6, 25, 'iron', TA);
box(TX, 30.4, 11.8, 18.4, 15.4, 1.6, 'brass'); box(TX, 32, 13, 15.2, 12.4, 1.4, 'enamel');
const bolt = new THREE.Shape(); [[2.6, 5.6], [-4.4, -.9], [-.9, -.9], [-2.8, -5.6], [4.4, 1.1], [.9, 1.1]].forEach(([a, b], i) => (i ? bolt.lineTo(a, b) : bolt.moveTo(a, b)));   // znak rodziny Tesla
{ const o = add(new THREE.ShapeGeometry(bolt), 'emblem'); o.position.copy(v(TX, 38.2, 14.2)); }
const PX = 58, PY = 71, PZ = 3;
cyl(PX, PZ, 11, 51, 54.5, 'brass'); cyl(PX, PZ, 5, 54, 60, 'iron', 4.2);
// ── tuba reflektora: oś w prawo, lekko w górę i mocno do widza
const axis = new THREE.Vector3(.60, .17, .78).normalize();
const horn = new THREE.Group(); horn.position.copy(v(PX, PY, PZ)); horn.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), axis); scene.add(horn);
const HL = 19, r = (t) => 8 + (t + 13) / (HL + 13) * 12;
lathe(0, 0, [[0, -19], [5, -19], [8.8, -16], [8.8, -11.5], [r(-11), -11.5], [r(HL), HL], [r(HL) - 1.6, HL], [6.5, 1]], 'horn', 48, horn);
{ const b = add(new THREE.CylinderGeometry(r(-13.2) + 1.6, r(-13.2) + 1.4, 3.6, 48, 1, true), 'brass', horn); b.position.y = -13.2; }
{ const b = add(new THREE.CylinderGeometry(r(9) + 1.3, r(1) + 1.3, 8, 48, 1, true), 'enamel', horn); b.position.y = 5; }   // lakowana obręcz
const lip = add(new THREE.TorusGeometry(r(HL) + .2, 2.3, 10, 56), 'rim', horn); lip.position.y = HL; lip.rotation.x = Math.PI / 2;
const inner = add(new THREE.CylinderGeometry(18, 15, 7, 48, 1, true), 'throat', horn); inner.position.y = HL - 3.6;
const lens = add(new THREE.SphereGeometry(26, 40, 12, 0, 6.2832, 0, .68), 'lens', horn); lens.position.y = 14.6 - 24.6 + 4;
// widły i oś
const side = new THREE.Vector3(axis.z, 0, -axis.x).normalize();
for (const s of [-1, 1]) {
  const p = v(PX, 57, PZ).addScaledVector(side, 13 * s * -1), q = p.clone(); q.y = PY + 2;
  rod(p, q, 2.6, 'iron', 8); rod(v(PX, 57.5, PZ), p, 2.6, 'iron', 8);
  const k = add(new THREE.CylinderGeometry(4.2, 4.2, 3, 20), 'brass'); k.position.copy(q).addScaledVector(side, -s); k.position.y = PY; k.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), side);
}
// ── latarnia: pękate szkło, trzy grube pręty
const LX = 33, LZ = 7;
lathe(LX, LZ, [[0, 29], [8.6, 29], [8.6, 33], [0, 33]], 'iron', 32);
cyl(LX, LZ, 7, 33, 53, 'glass');
for (const a of [-1.15, 1.15]) rod(v(LX + Math.sin(a) * 8, 32, LZ + Math.cos(a) * 8), v(LX + Math.sin(a) * 8, 54, LZ + Math.cos(a) * 8), 1.2, 'iron');
lathe(LX, LZ, [[0, 53], [9.6, 53], [9.6, 56], [7, 59], [3, 63], [2.2, 68], [3, 69.5], [0, 73]], 'iron', 24);
// ── cewka po lewej: trzy grube zwoje i kula
const CX = 16;
box(CX, 0, 9, 19, 5, 19, 'stone');
cyl(CX, 9, 7.6, 5, 11, 'iron'); cyl(CX, 9, 4.6, 11, 30, 'hole');
for (let i = 0; i < 3; i++) { const o = add(new THREE.TorusGeometry(5.6, 2.5, 10, 28), 'copper'); o.position.copy(v(CX, 13.6 + i * 6, 9)); o.rotation.x = Math.PI / 2; }
cyl(CX, 9, 3, 28, 33, 'iron');
const ball = add(new THREE.SphereGeometry(5.6, 20, 14), 'spark'); ball.position.copy(v(CX, 36, 9));
pipe([[22, 8, 10], [34, 8, 10]], 2.4, 'iron');
// ── maszt z szerokim proporcem
rod(v(90, 3, 4), v(90, 59, 4), 2.1, 'iron'); cyl(90, 4, 4.4, 3, 9, 'iron', 3);
rod(v(87, 57, 4), v(110, 57, 4), 1.8, 'iron');
{ const o = add(new THREE.SphereGeometry(2.8, 12, 8), 'brass'); o.position.copy(v(110, 57, 4)); const q = add(new THREE.SphereGeometry(2.8, 12, 8), 'brass'); q.position.copy(v(90, 60.5, 4)); }
const FY = 55, sh = new THREE.Shape(); [[93.6, FY], [108.4, FY], [108.4, 22], [101, 28], [93.6, 22]].forEach(([a, b], i) => (i ? sh.lineTo(a - 60, b) : sh.moveTo(a - 60, b)));
const flagStart = parts.length, fl = add(new THREE.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false }), 'cloth'); fl.position.z = 6; const cloth0 = fl.geometry.attributes.position.array.slice();
mats.push('emblem');
for (const [a, b, w, h] of [[101, 41, 2.3, 14], [101, 43.6, 7, 2.2]]) { const o = add(new THREE.BoxGeometry(w, h, .5), 'emblem', scene, true); o.position.copy(v(a, b, 7.4)); }
const flag = parts.slice(flagStart, flagStart + 3), flagX = flag.map((o) => o.position.x);
// ── duży manometr przy wieżyczce
const GX = 78, GY = 38, GZ = 13;
pipe([[78, 28, 6], [78, 34, 8]], 2.2, 'copper');
const gc = add(new THREE.CylinderGeometry(8.4, 8.4, 3, 32), 'brass'); gc.position.copy(v(GX, GY, GZ)); gc.rotation.x = Math.PI / 2;
const gf = add(new THREE.CircleGeometry(6.5, 32), 'dial'); gf.position.copy(v(GX, GY, GZ + 1.7));
const gz = add(new THREE.CircleGeometry(6.5, 16, -.75, 1.5), 'zone'); gz.position.copy(v(GX, GY, GZ + 1.9));
const NA = 140 * Math.PI / 180, needleG = pivot([rod(v(GX, GY, GZ + 2.6), v(GX + Math.cos(NA) * 5.6, GY + Math.sin(NA) * 5.6, GZ + 2.6), 1, 'needle')], v(GX, GY, GZ + 2.6));

// ── przebiegi: shoot(poza) → id, nrm, lit; poza = { wheel°, pitch°, recoil, needle°, sway }
const ren = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
ren.setSize(N * S, N * S, false); ren.setClearColor(0, 0); ren.outputColorSpace = THREE.LinearSRGBColorSpace;
ren.shadowMap.enabled = true; ren.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-60, 60, 60, -60, 1, 500);
cam.position.set(0, 49 + Math.sin(EL) * 200, Math.cos(EL) * 200); cam.lookAt(0, 49, 0); cam.updateMatrixWorld();
const VS = 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position, 1.); z = p.z; gl_Position = projectionMatrix * p; }';
const idMat = parts.map((o) => new THREE.ShaderMaterial({ side: 2, vertexShader: VS, uniforms: { i: { value: o.userData.id / 255 } }, fragmentShader: 'uniform float i; varying float z; void main(){ gl_FragColor = vec4(i, (z + 270.) / 140., 0., 1.); }' }));
const nm = new THREE.ShaderMaterial({ side: 2, vertexShader: VS, fragmentShader: 'varying vec3 n; void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k; gl_FragColor = vec4(k * .5 + .5, 1.); }' });
const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
for (const o of parts) o.castShadow = o.receiveShadow = true;
scene.add(new THREE.HemisphereLight(0xffffff, 0x222222, .75));
const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(-90, 150, 110); sun.target.position.set(0, 45, 0); sun.castShadow = true;
Object.assign(sun.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 }); sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .6;
scene.add(sun, sun.target);
const proj = (p) => { const q = p.clone().project(cam); return [(q.x + 1) * 60, (1 - q.y) * 60]; };
const horn0 = horn.position.clone(), q0 = horn.quaternion.clone(), D2R = Math.PI / 180;
const group = (o) => { for (let g = o.parent; g; g = g.parent) if (g === horn) return 'horn'; else if (g === wheelG) return 'wheel'; else if (g === needleG) return 'needle'; return flag.includes(o) ? 'flag' : ''; };
const kind = mats.map(() => ''); for (const o of parts) kind[o.userData.id] = group(o);
window.shoot = (p) => {
  wheelG.rotation.z = p.wheel * D2R; needleG.rotation.z = p.needle * D2R;
  const tilt = new THREE.Quaternion().setFromAxisAngle(side, -p.pitch * D2R), ax = axis.clone().applyQuaternion(tilt);
  horn.quaternion.copy(q0).premultiply(tilt); horn.position.copy(horn0).addScaledVector(ax, -p.recoil);
  const bend = (y) => p.sway * Math.max(0, (FY - y) / 33) ** 1.5, P = fl.geometry.attributes.position;
  for (let i = 0; i < P.count; i++) P.setX(i, cloth0[i * 3] + bend(cloth0[i * 3 + 1]));
  P.needsUpdate = true; fl.geometry.computeVertexNormals();
  flag.slice(1).forEach((o, i) => { o.position.x = flagX[i + 1] + bend(o.position.y); });
  const shot = {}, take = (k) => { ren.render(scene, cam); shot[k] = ren.domElement.toDataURL('image/png'); };
  parts.forEach((o, i) => { o.material = idMat[i]; }); take('id');
  for (const o of parts) o.material = nm; take('nrm');
  for (const o of parts) o.material = white; take('lit');
  return { ...shot, data: { mats, kind, lens: proj(ax.clone().multiplyScalar(17).add(horn.position)), ball: proj(ball.position), lamp: proj(v(LX, 43, LZ)) } };
};
