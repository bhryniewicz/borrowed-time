// Dzwonnica Egzorcyzmów v2 (pod 120 px: najcieńszy znaczący element ma 3 komórki). 1 jednostka = 1 komórka sprite'a (120×120 komórek; w kratce 120 px 1 komórka = 1 px). y w górę, posadzka y = 0.
// Przebiegi: id (R = część, G = materiał, B = głębokość), lit (światło z lewej-góry z cieniami), ember (łuna żaru).
import * as THREE from 'three';

const N = 120, S = 8, F = 62;                             // F – pół kadru w jednostkach (zapas na kontur)
const M = { iron: 1, brass: 2, stone: 3, cloth: 4, ember: 5, sigil: 6, bell: 7, dark: 8, mark: 9, steel: 10, enamel: 11, rod: 12, face: 13, needle: 14 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-F, F, F, -F, 1, 600);
const YAW = 0.27, PITCH = 0.2, AIM = new THREE.Vector3(0, 56.6, 0);
cam.position.set(Math.sin(YAW) * Math.cos(PITCH), Math.sin(PITCH), Math.cos(YAW) * Math.cos(PITCH)).multiplyScalar(300).add(AIM);
cam.lookAt(AIM);

let part = 0;
let mov = null;            // opis ruchu bieżącej części: oś (świat), kąt, przesunięcie – pack.py wiezie po nim zacieki
const moving = (m, fn) => { mov = m; fn(); mov = null; };
const next = () => (part += 1);
function mesh(g, mat, parent, p = next()) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat, mov };
  m.castShadow = mat !== M.ember; m.receiveShadow = true;
  parent.add(m);
  return m;
}
function box(w, h, d, x, y, z, mat, g, p) {
  const m = mesh(new THREE.BoxGeometry(w, h, d), mat, g, p);
  m.position.set(x, y, z);
  return m;
}
function cyl(r0, r1, h, x, y, z, mat, g, p, seg = 20) {
  const m = mesh(new THREE.CylinderGeometry(r1, r0, h, seg), mat, g, p);
  m.position.set(x, y, z);
  return m;
}
function bar(a, b, rad, mat, g, p, seg = 10) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), d = B.clone().sub(A);
  const m = mesh(new THREE.CylinderGeometry(rad, rad, d.length(), seg), mat, g, p);
  m.position.copy(A).addScaledVector(d, .5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  return m;
}
// Duże koło z korbą: 10 zębów i 3 okna. Przy 45° na klatkę zęby widać o 1/4 podziałki do przodu (45/36 = 1 1/4),
// okna o 3/8 – nic nie wygląda na cofanie się.
function gear(rad, x, y, z, g, spin) {
  const s = new THREE.Shape(), tau = Math.PI * 2, teeth = 10, w = 5;
  for (let i = 0; i < teeth; i++) for (const [t, k] of [[-.29, -3.4], [-.2, 0], [.2, 0], [.29, -3.4]]) {
    const a = (i + t) / teeth * tau, q = rad + k;
    s[i || t !== -.29 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
  }
  for (let i = 0; i < 3; i++) {                          // korba (kąt 0) leży na szprysze, okna między szprychami
    const a0 = i / 3 * tau + .6, a1 = (i + 1) / 3 * tau - .6, h = new THREE.Path();
    h.absarc(0, 0, rad - 6.6, a0, a1, false); h.absarc(0, 0, 3.4, a1 - .1, a0 + .1, true);
    s.holes.push(h);
  }
  const o = new THREE.Group();
  mesh(new THREE.ExtrudeGeometry(s, { depth: w, bevelEnabled: false, curveSegments: 10 }), M.brass, o).position.z = -w / 2;
  cyl(3.2, 3.2, w + 3, 0, 0, 0, M.steel, o).rotation.x = Math.PI / 2;
  o.position.set(x, y, z); o.rotation.z = spin; g.add(o);
}

const R = [[-5, 0], [-5, 8], [-7, 11], [-11, 13.4], [-19, 14.6], [-27, 16.4], [-33, 19.4], [-37, 22.6], [-40, 23], [-40, 20]];
function radius(y) {
  for (let i = 1; i < R.length; i++) if (y >= R[i][0] && R[i][0] !== R[i - 1][0]) {
    const [y0, r0] = R[i - 1], [y1, r1] = R[i];
    return r0 + (r1 - r0) * (y - y0) / (y1 - y0);
  }
  return 23;
}
const AY = 78, GX = 39, GY = 37, GZ = 9.5, LEV = 26, PIN = 8;   // oś dzwonu, koło, ramię na osi, promień korby
const ROD = Math.hypot(GX + PIN - LEV, AY - GY);                // przy korbie w prawo (kąt 0) ramię jest poziome
// Prawdziwy mechanizm korbowy: kąt korby → kąt ramienia, a więc i dzwonu (przecięcie dwóch okręgów).
function linkage(phi) {
  const px = GX + PIN * Math.cos(phi), py = GY + PIN * Math.sin(phi) - AY, d = Math.hypot(px, py);
  const a = Math.atan2(py, px) + Math.acos((LEV * LEV + d * d - ROD * ROD) / (2 * LEV * d));
  return { swing: a, pin: [px, py + AY], end: [LEV * Math.cos(a), AY + LEV * Math.sin(a)] };
}
function bell(g, swing, clap) {
  const o = new THREE.Group(); o.position.set(0, AY, 0); o.rotation.z = swing; g.add(o);
  box(18, 8, 11, 0, -2, 0, M.iron, o);                                  // jarzmo
  mesh(new THREE.LatheGeometry(R.map(([y, q]) => new THREE.Vector2(q, y)).reverse(), 48), M.bell, o);
  const t = mesh(new THREE.TorusGeometry(22.6, 1.9, 8, 48), M.brass, o); t.rotation.x = Math.PI / 2; t.position.y = -38;
  // Medalion na płaszczu: mosiężna obręcz, czerwona emalia, gruby krzyż.
  const face = YAW + .02;
  const on = (u, y, e) => { const q = radius(y) + e, a = face + u / q; return [Math.sin(a) * q, y, Math.cos(a) * q]; };
  const patch = (fn, nu, nv, mat, e) => {
    const pos = [], idx = [];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) pos.push(...on(...fn(i / nu, j / nv), e));
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = j * (nu + 1) + i; idx.push(a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1); }
    const b = new THREE.BufferGeometry(); b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); b.computeVertexNormals();
    return mesh(b, mat, o);
  };
  const CY = -21.5, disc = (q0, q1) => (u, v) => { const a = u * Math.PI * 2, q = q0 + (q1 - q0) * v; return [Math.cos(a) * q, CY + Math.sin(a) * q]; };
  patch(disc(9.6, 11.8), 40, 2, M.brass, .9);
  patch(disc(0, 9.8), 40, 8, M.enamel, .6);
  const p = part + 1;
  for (const [x0, x1, y0, y1] of [[-1.6, 1.6, -7.6, 7.2], [-5.2, 5.2, .6, 3.8]]) { patch((u, v) => [x0 + (x1 - x0) * u, CY + y0 + (y1 - y0) * v], 6, 8, M.sigil, 1).userData.part = p; }
  const c = new THREE.Group(); c.position.y = -8; c.rotation.z = clap; o.add(c);   // serce dzwonu
  mov = { at: [0, AY - 8, 0], rot: swing + clap, clap: 1 };
  bar([0, 0, 0], [0, -36, 0], 2.2, M.steel, c); mesh(new THREE.SphereGeometry(6, 16, 12), M.steel, c).position.y = -36;
}

function banner(x, y, z, g, sway, ph) {
  const nx = 10, ny = 24, w = 15, h = 35, pos = [], idx = [];
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) {
    const u = i / nx, v = j / ny;
    const tail = h * (1 - .24 * (1 - Math.abs(2 * u - 1)));             // jeden duży wycięty ogon
    pos.push((u - .5) * w + sway * v * v, -v * tail, Math.sin(u * 5 + v * 3 - ph) * 1.6 * (.3 + v));
  }
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const a = j * (nx + 1) + i; idx.push(a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2);
  }
  const b = new THREE.BufferGeometry();
  b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); b.computeVertexNormals();
  mesh(b, M.cloth, g).position.set(x, y, z);
  const p = next();
  box(3, 15, .6, x + sway * .14, y - 13, z + 3, M.mark, g, p); box(9, 3, .6, x + sway * .1, y - 10.5, z + 3, M.mark, g, p);
}

function build(q) {
  part = 0;
  const g = new THREE.Group(), PX = 39, L = linkage(q.phi);
  // cokół: jedna płyta i jeden blok z dużymi ciosami, w środku palenisko
  box(98, 7, 44, 0, 3.5, 0, M.stone, g);
  box(88, 13, 32, 0, 13.5, 0, M.stone, g);
  box(92, 3, 36, 0, 21, 0, M.iron, g);
  const Z = 16;
  box(33, 14, 4, 0, 13.4, Z, M.steel, g); box(27, 9.5, 1, 0, 13, Z + 2, M.ember, g);
  for (const x of [-5, 5]) box(2.6, 10, 1.6, x, 13, Z + 3, M.dark, g);
  // manometr (lewa) i emaliowana tabliczka (prawa)
  const gx = -31, gy = 14, gz = Z + 2;
  cyl(8.4, 8.4, 4, gx, gy, gz, M.brass, g).rotation.x = Math.PI / 2;
  cyl(6.3, 6.3, 1, gx, gy, gz + 2.2, M.face, g).rotation.x = Math.PI / 2;
  moving({ at: [gx, gy, gz + 3], rot: 0 }, () => {
    const a = q.needle; bar([gx - Math.cos(a) * 1.6, gy - Math.sin(a) * 1.6, gz + 3.4], [gx + Math.cos(a) * 5.4, gy + Math.sin(a) * 5.4, gz + 3.4], 1.25, M.needle, g);
  });
  box(20, 11, 2, 31, 13.4, Z + 1, M.steel, g); box(16.5, 7.6, 1, 31, 13.4, Z + 2.2, M.enamel, g); box(10, 2.4, .6, 31, 13.4, Z + 3, M.mark, g);
  // dwa grube słupy, belka, daszek
  for (const x of [-PX, PX]) { box(9, 54, 11, x, 49, 0, M.iron, g); box(13, 5, 15, x, 25, 0, M.steel, g); }
  box(92, 9, 13, 0, AY, 0, M.iron, g);
  const roof = mesh(new THREE.CylinderGeometry(4, 35, 19, 4, 1).rotateY(Math.PI / 4), M.iron, g);
  roof.scale.set(1.78, 1, .34); roof.position.set(0, 94.5, -4);
  box(96, 3.6, 18, 0, 84, -4, M.steel, g);          // okap płytki, żeby ramię na osi miało gdzie iść w górę
  for (const x of [-45, 45]) cyl(3, .4, 11, x, 91, -4, M.steel, g);
  mesh(new THREE.SphereGeometry(4, 12, 10), M.brass, g).position.set(0, 106, -4);
  // rura wydechu za prawym słupem
  cyl(3.4, 3.4, 44, 47, 43, -9, M.iron, g); cyl(4.8, 4.8, 4, 47, 66, -9, M.brass, g);

  moving({ at: [0, AY, 0], rot: L.swing, bell: 1 }, () => bell(g, L.swing, q.clap));
  // napęd: koło z korbą → korbowód → ramię na osi dzwonu
  cyl(3, 3, 14, GX, GY, 5, M.steel, g).rotation.x = Math.PI / 2;
  moving({ at: [GX, GY, GZ], rot: q.phi }, () => gear(15, GX, GY, GZ, g, q.phi));
  moving({ at: [0, AY, GZ], rot: L.swing }, () => {
    bar([0, AY, GZ], [...L.end, GZ], 2.6, M.brass, g);
    cyl(5, 5, 8, 0, AY, GZ, M.brass, g).rotation.x = Math.PI / 2;
  });
  moving({ at: [GX, GY, GZ], rot: 0 }, () => {
    bar([...L.end, GZ + 5], [...L.pin, GZ + 5], 1.9, M.rod, g);
    for (const e of [L.end, L.pin]) cyl(3.3, 3.3, 5, ...e, GZ + 5.5, M.enamel, g).rotation.x = Math.PI / 2;
  });
  // proporzec na krótkim wysięgniku przy lewym słupie
  bar([-53, 74, 12], [-34, 74, 12], 1.7, M.steel, g);
  moving({ at: [-44, 74, 12], rot: 0 }, () => banner(-44.5, 73.5, 13, g, q.sway, q.wave));
  return g;
}

const idMat = (p, m) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'varying float z; void main(){ vec4 q = modelViewMatrix * vec4(position,1.); z = -q.z; gl_Position = projectionMatrix * q; }',
  fragmentShader: 'uniform float p; uniform float m; varying float z; void main(){ gl_FragColor = vec4(p, m, clamp((z - 230.) / 140., 0., 1.), 1.); }',
});
const TAU = Math.PI * 2;
// Pozy. Klatka 0 spoczynku = klatka 0 pracy (korba w prawo, serce w pionie). Praca = jeden obrót korby (45° na klatkę).
function pose(kind, k) {
  const w = k / (kind === 'idle' ? 6 : 8), s = Math.sin(w * TAU), at = (d) => Math.sin(w * TAU + d) - Math.sin(d);
  if (kind === 'idle') return { phi: .24 * at(Math.PI / 6), clap: -.06 * at(-.4), needle: 2.5 - .2 * at(Math.PI / 6), sway: 2 * at(-.3), wave: w * TAU };
  return { phi: -w * TAU, clap: [0, .24, .44, .2, -.06, -.2, -.26, -.12][k], needle: 2.5 - [0, .7, 2, 1.8, 1.4, 1, .6, .3][k], sway: 4 * s, wave: w * TAU };
}
function shoot(kind, k) {
  const g = build(pose(kind, k)), out = {}, all = [];
  const ghost = build(pose('idle', 0));                  // cienie części ruchomych na nieruchomych: zawsze z pozy 0
  const list = (o) => { const l = []; o.traverse((m) => { if (m.isMesh) l.push(m); }); return l; };
  all.push(...list(g));
  if (part > 250) throw new Error(`części ${part}`);
  const cell = (x, y, z) => { const v = new THREE.Vector3(x, y, z).project(cam); return [(v.x + 1) * N / 2, (1 - v.y) * N / 2]; };
  const meta = {};
  for (const o of all) if (o.userData.mov) { const { at, rot, dy = 0, clap = 0, bell: b = 0 } = o.userData.mov; meta[o.userData.part] = [...cell(...at), rot, dy, clap, b]; }
  const pass = (name, set, lights, frozen) => {
    const s = new THREE.Scene(); s.add(g); lights.forEach((l) => { s.add(l); if (l.target) s.add(l.target); });
    for (const o of all) { set(o); o.visible = !(frozen && o.userData.mov); }
    if (frozen) {
      for (const o of list(ghost)) { o.visible = !!o.userData.mov; o.material = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false, side: THREE.DoubleSide }); }
      s.add(ghost);
    }
    r.render(s, cam); out[name] = r.domElement.toDataURL('image/png');
  };
  pass('id', (o) => { o.material = idMat(o.userData.part, o.userData.mat); }, []);
  const key = new THREE.DirectionalLight(0xffffff, 2.1); key.position.set(-95, 190, 130); key.target.position.set(0, 50, 0);
  key.castShadow = true; key.shadow.mapSize.set(4096, 4096); key.shadow.normalBias = .6; key.shadow.bias = -.0005;
  Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 10, far: 500 });
  const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', (o) => { o.material = white; }, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .75)]);
  const still = kind === 'idle' && k === 0;
  if (still) pass('litstat', (o) => { o.material = white; }, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .75)], true);
  const pl = (x, y, z, k, d) => { const l = new THREE.PointLight(0xffffff, k, d, 1.6); l.position.set(x, y, z); return l; };
  const coals = () => [pl(0, 12, 34, 130, 36), pl(0, 27, 12, 60, 34)];
  pass('ember', (o) => { o.material = white; }, coals());
  if (still) pass('emberstat', (o) => { o.material = white; }, coals(), true);
  const w = linkage(pose(kind, k).phi).swing, cs = Math.cos(w), sn = Math.sin(w);   // prawa warga dzwonu – tu trafia serce
  const lip = [21 * cs + 40 * sn, AY + 21 * sn - 40 * cs, 6];
  return { png: out, meta: { parts: meta, lip: cell(...lip), pipe: cell(47, 69, -9) } };
}
window.shoot = shoot;
window.ready = true;
