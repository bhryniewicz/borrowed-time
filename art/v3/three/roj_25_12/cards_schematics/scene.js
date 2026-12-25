// Bryły czterech pułapek pod rysunek konturowy. Każda ściana / powierzchnia dostaje własny numer,
// render w skali 1:1 bez AA zapisuje numer + głębokość + normalną; kreskę robi pack.py.
import * as THREE from 'three';

let next = 1, G = null;
const Y = new THREE.Vector3(0, 1, 0);
const TONE = { iron: 0, glow: 1, cloth: 2, stone: 3, plain: 4 };
/** Dodaje bryłę: numer z grup geometrii (box: 6 ścian, walec: płaszcz i dekle) albo z płaszczyzn (facet). */
function add(geo, o = {}) {
  if (geo.type === 'ConeGeometry') geo.clearGroups();
  const g = geo.index ? geo.toNonIndexed() : geo, n = g.attributes.position.count;
  if (o.facet) g.computeVertexNormals();
  const id = new Float32Array(n), seen = new Map();
  if (o.facet) {
    for (let i = 0; i < n; i += 3) {
      const k = ['getX', 'getY', 'getZ'].map((f) => Math.round(g.attributes.normal[f](i) * 20)).join();
      if (!seen.has(k)) seen.set(k, next++);
      id.fill(seen.get(k), i, i + 3);
    }
  } else if (geo.groups.length) for (const q of geo.groups) id.fill(next++, q.start, q.start + q.count);
  else id.fill(next++);
  g.setAttribute('sid', new THREE.BufferAttribute(id, 1));
  const m = new THREE.Mesh(g);
  m.userData.tone = TONE[o.tone || 'iron'];
  if (o.p) m.position.set(...o.p);
  if (o.r) m.rotation.set(...o.r);
  (o.to || G).add(m);
  return m;
}
const box = (x, y, z, w, h, d, o = {}) => add(new THREE.BoxGeometry(w, h, d), { p: [x, y + h / 2, z], ...o });
const cyl = (x, y, z, r, h, o = {}) => add(new THREE.CylinderGeometry(o.r2 ?? r, r, h, o.seg || 48), { p: [x, y + h / 2, z], ...o });
const cylX = (x, y, z, r, l, o = {}) => cyl(x, y - l / 2, z, r, l, { r: [0, 0, Math.PI / 2], ...o });
const cylZ = (x, y, z, r, l, o = {}) => cyl(x, y - l / 2, z, r, l, { r: [Math.PI / 2, 0, 0], ...o });
const torus = (x, y, z, R, r, o = {}) => add(new THREE.TorusGeometry(R, r, 16, 72, o.arc || Math.PI * 2), { p: [x, y, z], ...o });
const pipe = (pts, r, o = {}) => add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), false, 'catmullrom', 0.25), 80, r, 16), o);
function spike(pos, dir, r, h, o = {}) {
  const m = add(new THREE.ConeGeometry(r, h, 4), o);
  const d = new THREE.Vector3(...dir).normalize();
  m.quaternion.setFromUnitVectors(Y, d);
  m.position.set(...pos).addScaledVector(d, h / 2);
}
function chain(x, y, z, n, s = 1) {
  for (let i = 0; i < n; i++) torus(x, y - i * 5.4 * s, z, 2.4 * s, 0.8 * s, { r: [0, i % 2 ? 1.35 : 0.2, 0] });
}
function shape(pts, depth, o) {
  return add(new THREE.ExtrudeGeometry(new THREE.Shape(pts.map((p) => new THREE.Vector2(...p))), { depth, bevelEnabled: false }), { facet: true, ...o });
}
/** Wysięgnik z proporcem firmy (postrzępiony dół). */
function banner(x, y, z, len, side, h = 30) {
  cylX(x + side * len / 2, y, z, 1.6, len);
  cylX(x + side * len, y, z, 2.6, 3);
  const bx = x + side * (len - 9);
  shape([[-6, 0], [6, 0], [6, -h * 0.8], [3, -h * 0.68], [1, -h], [-2, -h * 0.75], [-4, -h * 0.9], [-6, -h * 0.7]], 1, { p: [bx, y - 1, z], tone: 'cloth' });
}
function stairs(x, z, w, n, h, d) {
  for (let i = 0; i < n; i++) box(x, 0, z + d * (i + 0.5), w, h * (n - i) / (n + 1), d);
}
const bolts = (list) => list.forEach(([x, y, z]) => box(x, y, z, 3.4, 2.6, 3.4));

const build = {
  // Kruszarka Rogów: bęben z kolcami między zębatymi kołami, uchylony zsyp, podest.
  crusher() {
    box(0, 0, 0, 124, 12, 62); box(0, 12, 0, 112, 5, 52);
    const cy = 48, R = 31;
    for (const x of [-40, 40]) {
      cylX(x, cy, 0, R, 9, { tone: 'plain' });
      cylX(x + 5.2, cy, 0, R - 7, 1.6, { tone: 'plain' }); cylX(x + 6.5, cy, 0, 7, 5); cylX(x + 9, cy, 0, 3, 4);
      for (let i = 0; i < 3; i++) add(new THREE.BoxGeometry(1.8, (R - 7) * 2, 5), { p: [x + 6, cy, 0], r: [i * Math.PI / 3, 0, 0] }).geometry.attributes.sid.array.fill(9000);
      for (let i = 0; i < 14; i++) { const a = i * Math.PI / 7 + 0.1; spike([x, cy + Math.sin(a) * (R - 1), Math.cos(a) * (R - 1)], [0, Math.sin(a), Math.cos(a)], 4.2, 9); }
      box(x, 17, 0, 14, 20, 20);
    }
    for (const [x, r] of [[-22, 23], [0, 25], [22, 23]]) {
      cylX(x, cy, 0, r, 18);
      for (let i = 0; i < 7; i++) { const a = i * Math.PI * 2 / 7 + 0.04; spike([x, cy + Math.sin(a) * (r - 1), Math.cos(a) * (r - 1)], [0, Math.sin(a), Math.cos(a)], 5.5, 16); }
    }
    const hop = new THREE.Group(); hop.position.set(0, 76, -10); hop.rotation.x = -0.5; G.add(hop);
    box(0, 0, 0, 44, 5, 26, { to: hop }); box(0, 5, -11, 48, 26, 4, { to: hop });
    for (const x of [-16, 0, 16]) box(x, 5, -8.5, 3, 26, 2, { to: hop });
    box(-50, 17, 24, 13, 14, 10); box(-50, 20, 29.4, 7, 7, 1, { tone: 'glow' });
    box(-60, 12, -20, 4, 62, 4); banner(-60, 70, -20, 26, -1, 34);
    stairs(38, 31, 26, 4, 12, 5);
    bolts([[-58, 12, 28], [58, 12, 28], [20, 12, 28], [-24, 12, 28]]);
  },
  // Kondensator Strachu: brama z belką, dwa kryształy, cewki na słupach, misa zbiorcza.
  condenser() {
    box(0, 0, 0, 124, 9, 58); box(0, 9, 0, 106, 7, 46);
    for (const x of [-36, 36]) {
      box(x, 16, 0, 19, 8, 19); cyl(x, 24, 0, 5.5, 62);
      for (let i = 0; i < 8; i++) torus(x, 30 + i * 5, 0, 7.4, 2, { r: [Math.PI / 2, 0, 0] });
      box(x, 68, 0, 15, 5, 15); box(x, 82, 0, 17, 15, 17); box(x, 97, 0, 12, 7, 12); box(x, 104, 0, 16, 4, 16);
    }
    box(0, 85, 0, 56, 9, 9); box(0, 83, 0, 6, 13, 12);
    for (const x of [-13.5, 13.5]) {
      cyl(x, 78, 0, 4, 7); cyl(x, 73, 0, 9, 5, { seg: 6 });
      add(new THREE.CylinderGeometry(8, 12, 10, 6, 1, true), { p: [x, 68, 0], facet: true, tone: 'glow' });
      add(new THREE.CylinderGeometry(12, 11, 20, 6, 1, true), { p: [x, 53, 0], facet: true, tone: 'glow' });
      add(new THREE.CylinderGeometry(11, 0.4, 13, 6, 1, true), { p: [x, 36.5, 0], facet: true, tone: 'glow' });
    }
    cyl(0, 16, 0, 22, 7); cyl(0, 23, 0, 19, 1.2, { tone: 'glow' }); torus(0, 23, 0, 20.5, 2, { r: [Math.PI / 2, 0, 0] });
    banner(-44, 90, 0, 26, -1, 38); cylX(56, 90, 0, 1.6, 24); chain(64, 85, 0, 7, 1.1);
    pipe([[36, 20, 9], [52, 20, 12], [54, 12, 14]], 2.4); cyl(54, 9, 14, 5, 5);
    box(-52, 9, 16, 12, 14, 12); cylZ(-52, 17, 22.5, 4, 2);
    bolts([[-58, 9, 25], [58, 9, 25], [0, 9, 26]]);
  },
  // Klatka Rezonansu: latarnia w dwóch pierścieniach na schodkowym cokole.
  cage() {
    box(0, 0, 0, 122, 9, 56); box(0, 9, 0, 78, 9, 40); box(0, 18, 0, 44, 6, 26);
    const cy = 66, R = 42;
    torus(0, cy, 0, R, 4.6);
    for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; add(new THREE.BoxGeometry(12, 6, 12), { p: [Math.cos(a) * R, cy + Math.sin(a) * R, 0], r: [0, 0, a] }); }
    torus(0, cy, 0, 25, 2.6);
    for (const a of [0.8, 2.34, -0.8, 3.94]) cyl(0, 0, 0, 1.3, 14, { p: [Math.cos(a) * 32, cy + Math.sin(a) * 32, 0], r: [0, 0, a - Math.PI / 2] });
    cyl(0, 24, 0, 13, 8); cyl(0, 32, 0, 9, 14); cyl(0, 46, 0, 12, 4);
    cyl(0, 50, 0, 8.5, 26, { tone: 'glow' });
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + 0.25; cyl(Math.cos(a) * 9.6, 50, Math.sin(a) * 9.6, 1.1, 26, { seg: 8 }); }
    cyl(0, 76, 0, 12, 4); cyl(0, 80, 0, 10, 7, { r2: 4 }); cyl(0, 87, 0, 2, 6);
    cyl(0, 111, 0, 7, 5); cyl(0, 116, 0, 4, 5); spike([0, 121, 0], [0, 1, 0], 3.6, 9);
    stairs(0, 20, 24, 4, 20, 6);
    for (const x of [-52, 52]) {
      box(x, 9, 14, 13, 4, 13); cyl(x, 13, 14, 4.4, 16); cyl(x, 29, 14, 5, 4, { r2: 8 });
      spike([x, 33, 14], [0, 1, 0], 4.6, 11, { tone: 'glow' });
    }
    pipe([[38, 34, -2], [46, 32, -4], [47, 20, -6], [47, 9, -6]], 2.2);
    pipe([[-38, 34, -2], [-46, 32, -4], [-47, 20, -6], [-47, 9, -6]], 2.2);
  },
  // Generator Pieczęci: prasa kolumnowa z kamienną matrycą, żar pieczęci, zbiornik i manometr.
  press() {
    box(0, 0, 0, 104, 10, 66); box(-6, 10, 0, 76, 8, 54);
    for (const [x, z] of [[-34, -18], [22, -18], [-34, 18], [22, 18]]) { cyl(x, 18, z, 4.6, 46); cyl(x, 18, z, 6.6, 4); cyl(x, 58, z, 6.6, 4); }
    box(-6, 62, 0, 74, 17, 52); box(-6, 79, 0, 52, 6, 38);
    cyl(-6, 85, 0, 17, 4); cyl(-6, 89, 0, 12.5, 22, { tone: 'glow' });
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + 0.2; cyl(-6 + Math.cos(a) * 14, 89, Math.sin(a) * 14, 1.3, 22, { seg: 8 }); }
    cyl(-6, 111, 0, 17, 5); cyl(-6, 116, 0, 10, 4); cyl(-6, 120, 0, 6, 5); cyl(-6, 125, 0, 8.5, 3);
    cyl(-6, 50, 0, 7, 13); cyl(-6, 39, 0, 20, 12, { seg: 8, tone: 'stone', facet: true });
    cyl(-6, 18, 0, 22, 6); cyl(-6, 24, 0, 18, 1.6, { tone: 'glow' }); torus(-6, 25.6, 0, 11, 0.9, { r: [Math.PI / 2, 0, 0] });
    for (const x of [-26, 14]) box(x, 67, 26.4, 5, 7, 1.4);
    add(new THREE.BoxGeometry(9, 9, 1.4), { p: [-6, 70.5, 26.6], r: [0, 0, Math.PI / 4], tone: 'glow' });
    cyl(42, 10, 6, 10, 4); cyl(42, 14, 6, 8, 36); cyl(42, 26, 6, 9, 3); cyl(42, 50, 6, 10, 4); cyl(42, 54, 6, 6, 6, { r2: 3 });
    pipe([[42, 60, 6], [42, 92, 4], [36, 101, 2], [10, 101, 0]], 2.8); cyl(42, 72, 5.4, 4.4, 4);
    cylZ(42, 82, 8, 8, 5); cylZ(42, 82, 11, 6, 1.4, { tone: 'glow' });
    box(-46, 10, -14, 4, 78, 4); banner(-46, 86, -14, 24, -1, 36);
    bolts([[-46, 10, 28], [46, 10, 28], [0, 10, 29.5]]);
  },
};

const VIEW = { crusher: [32, 26], condenser: [28, 24], cage: [28, 22], press: [24, 24] };
const mat = (mode) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { tone: { value: 0 } },
  vertexShader: 'attribute float sid; flat out float s; out vec3 n; void main(){ s = sid; n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
  fragmentShader: `flat in float s; in vec3 n; uniform float tone; void main(){ ${mode === 0
    ? 'float d = floor(gl_FragCoord.z*65535.); gl_FragColor = vec4(mod(s,256.), floor(s/256.), mod(d,256.), floor(d/256.))/255.;'
    : 'vec3 k = normalize(n); if (k.z<0.) k=-k; gl_FragColor = vec4(k*.5+.5, (tone+1.)/255.);'} }`,
});
window.shoot = (kind, W, H) => {
  next = 1; G = new THREE.Group(); build[kind]();
  const [az, el] = VIEW[kind].map((v) => v * Math.PI / 180);
  const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 600);
  cam.position.set(Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el)).multiplyScalar(300);
  cam.lookAt(0, 0, 0); cam.updateMatrixWorld(); G.updateMatrixWorld(true);
  const b = new THREE.Box3(), v = new THREE.Vector3();
  G.traverse((m) => { if (m.isMesh) for (let i = 0; i < m.geometry.attributes.position.count; i++) b.expandByPoint(v.fromBufferAttribute(m.geometry.attributes.position, i).applyMatrix4(m.matrixWorld).applyMatrix4(cam.matrixWorldInverse)); });
  const s = Math.max((b.max.x - b.min.x) / (W - 4), (b.max.y - b.min.y) / (H - 4));
  const cx = (b.max.x + b.min.x) / 2, by = b.min.y - 2 * s;
  Object.assign(cam, { left: cx - W * s / 2, right: cx + W * s / 2, bottom: by, top: by + H * s });
  cam.updateProjectionMatrix();
  const r = new THREE.WebGLRenderer({ antialias: false }), rt = new THREE.WebGLRenderTarget(W, H, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
  const scene = new THREE.Scene(); scene.add(G); r.setClearColor(0, 0); r.setRenderTarget(rt);
  return [0, 1].map((mode) => {
    const mats = [0, 1, 2, 3, 4].map((t) => { const q = mat(mode); q.uniforms.tone.value = t; return q; });
    G.traverse((m) => { if (m.isMesh) m.material = mats[m.userData.tone]; });
    r.clear(); r.render(scene, cam);
    const px = new Uint8Array(W * H * 4); r.readRenderTargetPixels(rt, 0, 0, W, H, px);
    return Array.from(px);
  });
};
window.ready = true;
