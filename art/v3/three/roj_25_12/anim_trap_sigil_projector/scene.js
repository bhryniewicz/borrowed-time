// Projektor Sigili: 1 jednostka = 1 komórka grafiki (120 × 120), y w górę, posadzka y = 0, światło z lewej-góry.
// Trzy przebiegi: id (R = część, G = głębokość), nrm (normalna w kamerze), lit (jasność białej bryły z cieniami).
import * as THREE from 'three';

const N = 120, S = 8, EL = 14 * Math.PI / 180;
const v = (x, y, z = 0) => new THREE.Vector3(x - 60, y, z);
const scene = new THREE.Scene(), parts = [], mats = ['']; // mats[id] = nazwa materiału
const wobble = (() => { let a = 7; return () => { a = (a * 16807) % 2147483647; return a / 2147483647 - .5; }; })();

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
function chain(a, b, sag, n) {
  mats.push('iron');
  for (let i = 0; i <= n; i++) {
    const t = i / n, p = a.clone().lerp(b, t); p.y -= sag * 4 * t * (1 - t);
    const o = add(new THREE.TorusGeometry(1.15, .5, 6, 10), 'iron', scene, true); o.position.copy(p); o.rotation.y = i % 2 ? 1.35 : 0;
  }
}

// ── cokół: kamienne bloki
let x = 21;
for (const w of [15, 17, 16, 15]) { box(x + w / 2, 0, 10, w - .6, 5 + wobble(), 40, 'stone'); x += w; }
box(97, 0, 6, 34, 4, 18, 'stone');
// ── bęben podstawy
const BX = 54, BR = 26;
cyl(BX, 2, BR, 5, 23, 'stone');
for (let i = -3; i <= 3; i++) {                                // żelazne pilastry na obwodzie
  const a = i * .5 + .12;
  if (Math.abs(a - .23) < .45) continue;                       // tu łuk z kołem
  box(BX + Math.sin(a) * BR, 5, 2 + Math.cos(a) * BR, 4.2, 18, 2.6, 'iron', a);
}
lathe(BX, 2, [[0, 22], [BR + 1, 22], [BR + 3, 23.5], [BR + 3, 27.5], [BR + 1.5, 28.5], [0, 28.5]], 'iron');
for (let i = -5; i <= 5; i++) {
  const a = i * .27, o = add(new THREE.SphereGeometry(.85, 8, 6), 'brass'); o.position.copy(v(BX + Math.sin(a) * (BR + 3), 25.5, 2 + Math.cos(a) * (BR + 3)));
}
// ── łuk i koło obrotu
const WX = 60, WY = 13.5, WZ = 30;
const hole = add(new THREE.CircleGeometry(12, 40), 'hole'); hole.position.copy(v(WX, WY, WZ - 1.6));
box(WX, 1, WZ - 2.4, 24, 12, 1.6, 'hole');
const arch = add(new THREE.TorusGeometry(12.2, 2.3, 8, 28, Math.PI), 'stone_hi'); arch.position.copy(v(WX, WY, WZ));
box(WX - 12.2, 0, WZ, 5, 13.5, 5, 'stone_hi'); box(WX + 12.2, 0, WZ, 5, 13.5, 5, 'stone_hi');
box(WX, 23, WZ + 1, 6.5, 6.5, 5, 'iron');
const wheel = add(new THREE.TorusGeometry(8.1, 1.25, 8, 32), 'brass'); wheel.position.copy(v(WX, WY - 1, WZ + .6));
for (let i = 0; i < 3; i++) {
  const a = i * Math.PI / 3 + .26, c = Math.cos(a) * 8, s = Math.sin(a) * 8;
  rod(v(WX - c, WY - 1 - s, WZ + .4), v(WX + c, WY - 1 + s, WZ + .4), .85, 'brass');
}
const hub = add(new THREE.SphereGeometry(2.5, 16, 12), 'brass'); hub.position.copy(v(WX, WY - 1, WZ + 1.5));
const wheelG = pivot(parts.slice(parts.indexOf(wheel)), v(WX, WY - 1, WZ + .6));
// ── czerwone okienko
box(38.5, 8, 25.6, 7.6, 12, 2.4, 'iron', -.6); box(38.4, 9.6, 26.6, 4.6, 8.6, 1.8, 'ember', -.6);
// ── drugi stopień, wieżyczka obrotowa
lathe(BX + 3, 2, [[0, 28], [20, 28], [20, 32.5], [18.5, 33.5], [0, 33.5]], 'stone');
box(BX + 4, 33.5, 2, 22, 17, 19, 'stone', -.12);
for (const dx of [-10.5, 10.5]) box(BX + 4 + dx, 33.5, 11.5 + dx * .12, 4.4, 17, 3.4, 'iron', -.12);
box(BX + 4, 36.5, 11.4, 10.5, 9.5, 1.4, 'hole', -.12);
for (const dx of [-2.6, 0, 2.6]) rod(v(BX + 4 + dx, 36, 12.6), v(BX + 4 + dx, 46.5, 12.6), .6, 'iron');
box(BX + 4, 50.5, 2, 28, 4.2, 25, 'iron', -.12);
const PX = 59, PY = 77, PZ = 3;
cyl(PX, PZ, 12, 54.5, 56.6, 'iron'); cyl(PX, PZ, 10.6, 56.6, 58.8, 'brass'); cyl(PX, PZ, 8.6, 58.8, 60.5, 'iron');   // obrotnica
cyl(PX, PZ, 5, 57.5, 64, 'iron', 4.2);
// ── tuba reflektora: oś w prawo, lekko w górę i do widza
const axis = new THREE.Vector3(.72, .20, .66).normalize();
const horn = new THREE.Group(); horn.position.copy(v(PX, PY, PZ)); horn.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), axis); scene.add(horn);
const HL = 21, r = (t) => 7.4 + (t + 13) / (HL + 13) * 12.6;
lathe(0, 0, [[0, -19], [3.2, -19], [3.6, -16], [6, -15.5], [8.8, -15], [8.8, -11.5], [r(-11), -11.5], [r(HL), HL], [r(HL) - 1.6, HL], [6.5, 1]], 'horn', 48, horn);
for (const t of [-13.2, 3]) { const b = add(new THREE.CylinderGeometry(r(t) + 1.5, r(t) + 1.2, 2.4, 48, 1, true), t < 0 ? 'brass' : 'iron', horn); b.position.y = t; }
const lip = add(new THREE.TorusGeometry(r(HL) + .2, 1.75, 10, 56), 'rim', horn); lip.position.y = HL; lip.rotation.x = Math.PI / 2;
for (let i = 0; i < 14; i++) { const a = i / 14 * 6.283, R = r(HL) + 1.6; const o = add(new THREE.SphereGeometry(1.05, 8, 6), 'brass', horn); o.position.set(Math.cos(a) * R, HL - .4, Math.sin(a) * R); }
for (let i = 0; i < 9; i++) {                                  // szwy blach
  const a = i / 9 * 6.283 + .3, o = add(new THREE.CylinderGeometry(.55, .55, 32, 6), 'iron', horn);
  o.position.set(Math.cos(a) * r(5), 5, Math.sin(a) * r(5));
  o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(Math.cos(a) * 12.6, 34, Math.sin(a) * 12.6).normalize());
}
// soczewki: pierścień, szkło z sigilem, przednia matryca
const inner = add(new THREE.CylinderGeometry(17.4, 7.6, 17, 48, 1, true), 'throat', horn); inner.position.y = HL - 9.2;
const lr = add(new THREE.TorusGeometry(10.4, 1.5, 8, 40), 'brass', horn); lr.position.y = 14; lr.rotation.x = Math.PI / 2;
const lens = add(new THREE.SphereGeometry(16, 32, 12, 0, 6.2832, 0, .72), 'lens', horn); lens.position.y = 2.4;
for (const s of [0, 1, 2, 3]) { const a = s * Math.PI / 2 + Math.PI / 4; const o = add(new THREE.CylinderGeometry(.55, .55, 7, 8), 'brass', horn); o.position.set(Math.cos(a) * 13.4, 16.3, Math.sin(a) * 13.4); o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(Math.cos(a), .4, Math.sin(a)).normalize()); }
// widły i oś
const side = new THREE.Vector3(axis.z, 0, -axis.x).normalize();
for (const s of [-1, 1]) {
  const p = v(PX, 62, PZ).addScaledVector(side, 12.5 * s * -1), q = p.clone(); q.y = PY + 2;
  rod(p, q, 2.2, 'iron', 8); rod(v(PX, 62.5, PZ), p, 2.1, 'iron', 8);
  const k = add(new THREE.CylinderGeometry(3.6, 3.6, 3, 20), 'brass'); k.position.copy(q).addScaledVector(side, -s); k.position.y = PY; k.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), side);
}
// ── latarnia
const LX = 32.5, LZ = 6;
lathe(LX, LZ, [[0, 28], [8, 28], [8, 31], [5, 32.5], [4.6, 41], [8.6, 44], [9.4, 45], [9.4, 48], [0, 48]], 'iron');
cyl(LX, LZ, 6.3, 48, 65, 'glass');
for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + .3; rod(v(LX + Math.sin(a) * 7.4, 47, LZ + Math.cos(a) * 7.4), v(LX + Math.sin(a) * 7.4, 66, LZ + Math.cos(a) * 7.4), .75, 'iron'); }
lathe(LX, LZ, [[0, 65], [9.4, 65], [9.4, 67.5], [8, 68.5], [7.6, 71], [5.4, 74.5], [3, 76], [2.4, 79], [3.6, 80], [3.6, 81.5], [1.7, 82.5], [1.5, 88], [2.8, 89.2], [1.3, 90.5], [.9, 95], [0, 101]], 'iron', 24);
rod(v(LX - 3.4, 91.8, LZ), v(LX + 3.4, 91.8, LZ), .7, 'iron');
// ── cewka po lewej
box(11.5, 0, 9, 19, 4, 19, 'stone');
cyl(11.5, 9, 7.4, 4, 12, 'iron'); lathe(11.5, 9, [[0, 11.5], [8.6, 11.5], [8.6, 14], [0, 14]], 'iron');
cyl(11.5, 9, 3.4, 14, 32, 'hole');
for (let i = 0; i < 4; i++) { const o = add(new THREE.TorusGeometry(4.9, 1.7, 10, 28), 'copper'); o.position.copy(v(11.5, 16.4 + i * 4.1, 9)); o.rotation.x = Math.PI / 2; }
const tor = add(new THREE.TorusGeometry(5.2, 2.2, 10, 28), 'iron'); tor.position.copy(v(11.5, 33, 9)); tor.rotation.x = Math.PI / 2;
const ball = add(new THREE.SphereGeometry(3.1, 16, 12), 'spark'); ball.position.copy(v(11.5, 36.6, 9));
pipe([[18, 8, 10], [30, 8, 10]], 1.9, 'iron');
pipe([[18.6, 12.5, 6], [23.5, 12.5, 4], [23.5, 40, 4], [29, 40, 5]], 1.2, 'copper');
// ── proporzec i rury po prawej
rod(v(95, 3, 4), v(95, 60, 4), 1.7, 'iron'); cyl(95, 4, 4, 3, 8, 'iron', 3); cyl(95, 4, 2.9, 45, 48, 'iron');
rod(v(83, 56, 4), v(113.5, 58, 4), 1.35, 'iron');
for (const [px, py] of [[83, 56], [113.5, 58], [95, 60.5]]) { const o = add(new THREE.SphereGeometry(2.2, 12, 8), 'brass'); o.position.copy(v(px, py, 4)); }
chain(v(85, 55, 5), v(94, 46, 5), 2.2, 6);
const sh = new THREE.Shape(); [[99, 56], [110, 56.6], [110, 27], [108.4, 21], [106.6, 28], [105, 17.5], [103.2, 27], [101, 22], [99, 30]].forEach(([a, b], i) => (i ? sh.lineTo(a - 60, b) : sh.moveTo(a - 60, b)));
const fl = add(new THREE.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false }), 'cloth'); fl.position.z = 6; const cloth0 = fl.geometry.attributes.position.array.slice(), flagStart = parts.length - 1;
mats.push('emblem');
for (const [a, b, w, h] of [[104.6, 36, 1.9, 13], [104.6, 43.5, 6, 1.9]]) { const o = add(new THREE.BoxGeometry(w, h, .5), 'emblem', scene, true); o.position.copy(v(a, b + (h > 5 ? 5 : 0), 7.4)); }
pipe([[80, 9, 10], [88, 9, 10], [88, 6.5, 12], [108, 6.5, 12], [108, 13, 12]], 1.9, 'iron');
const vw = add(new THREE.TorusGeometry(3.3, .9, 8, 20), 'brass'); vw.position.copy(v(108, 15, 13)); rod(v(105, 15, 13), v(111, 15, 13), .7, 'brass');
const flag = parts.slice(flagStart, flagStart + 3), flagX = flag.map((o) => o.position.x);
// ── manometr na wieżyczce
pipe([[69, 40, 8], [76.5, 40, 8], [76.5, 30, 8]], 1.3, 'copper');
const gc = add(new THREE.CylinderGeometry(5, 5, 2.4, 28), 'brass'); gc.position.copy(v(76.5, 42.5, 10)); gc.rotation.x = Math.PI / 2;
const gf = add(new THREE.CircleGeometry(3.7, 24), 'dial'); gf.position.copy(v(76.5, 42.5, 11.4));
const needleG = pivot([rod(v(76.5, 42.5, 11.9), v(78.2, 44.6, 11.9), .5, 'needle')], v(76.5, 42.5, 11.9));

// ── przebiegi: shoot(poza) → id, nrm, lit; poza = { wheel°, pitch°, recoil, needle°, sway }
const ren = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
ren.setSize(N * S, N * S, false); ren.setClearColor(0, 0); ren.outputColorSpace = THREE.LinearSRGBColorSpace;
ren.shadowMap.enabled = true; ren.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-60, 60, 60, -60, 1, 500);
cam.position.set(0, 48 + Math.sin(EL) * 200, Math.cos(EL) * 200); cam.lookAt(0, 48, 0); cam.updateMatrixWorld();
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
  const bend = (y) => p.sway * Math.max(0, (56 - y) / 38) ** 1.5, P = fl.geometry.attributes.position;
  for (let i = 0; i < P.count; i++) P.setX(i, cloth0[i * 3] + bend(cloth0[i * 3 + 1]));
  P.needsUpdate = true; fl.geometry.computeVertexNormals();
  flag.slice(1).forEach((o, i) => { o.position.x = flagX[i + 1] + bend(o.position.y); });
  const shot = {}, take = (k) => { ren.render(scene, cam); shot[k] = ren.domElement.toDataURL('image/png'); };
  parts.forEach((o, i) => { o.material = idMat[i]; }); take('id');
  for (const o of parts) o.material = nm; take('nrm');
  for (const o of parts) o.material = white; take('lit');
  return { ...shot, data: { mats, kind, lens: proj(ax.clone().multiplyScalar(18).add(horn.position)), ball: proj(ball.position), lamp: proj(v(LX, 55, LZ)) } };
};
