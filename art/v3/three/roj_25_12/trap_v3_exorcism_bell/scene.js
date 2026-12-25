// Dzwonnica Egzorcyzmów. 1 jednostka = 1 komórka sprite'a (120×120 komórek, w grze ×2). y w górę, posadzka y = 0.
// Przebiegi: id (R = część, G = materiał, B = głębokość), lit (światło z lewej-góry z cieniami), ember (łuna żaru).
import * as THREE from 'three';

const N = 120, S = 8, F = 62;                             // F – pół kadru w jednostkach (zapas na kontur)
const M = { iron: 1, brass: 2, stone: 3, cloth: 4, ember: 5, sigil: 6, bell: 7, dark: 8, mark: 9, steel: 10 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-F, F, F, -F, 1, 600);
const YAW = 0.27, PITCH = 0.2, AIM = new THREE.Vector3(-3.5, 56.3, 0);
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
function gear(rad, teeth, x, y, z, mat, g, spin, w = 4) {
  const s = new THREE.Shape(), tau = Math.PI * 2;
  for (let i = 0; i < teeth; i++) for (const [t, k] of [[-.27, -2.2], [-.17, 0], [.17, 0], [.27, -2.2]]) {
    const a = (i + t) / teeth * tau, q = rad + k;
    s[i || t !== -.27 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
  }
  if (rad > 8) for (let i = 0; i < 4; i++) {            // cztery okna między szprychami
    const a0 = i / 4 * tau + .28, a1 = (i + 1) / 4 * tau - .28, h = new THREE.Path();
    h.absarc(0, 0, rad - 4.6, a0, a1, false); h.absarc(0, 0, 3.6, a1 - .15, a0 + .15, true);
    s.holes.push(h);
  }
  const o = new THREE.Group(), p = next();
  const m = mesh(new THREE.ExtrudeGeometry(s, { depth: w, bevelEnabled: false, curveSegments: 10 }), mat, o, p);
  m.position.z = -w / 2;
  const hub = cyl(2.6, 2.6, w + 3, 0, 0, 0, M.steel, o); hub.rotation.x = Math.PI / 2;
  o.position.set(x, y, z); o.rotation.z = spin; g.add(o);
}
function chain(a, b, g, mat = M.steel, size = 1, off = 0) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), d = B.clone().sub(A), n = Math.round(d.length() / (4.1 * size));
  for (let i = -3; i < n + 3; i++) {                     // off – o ile ogniw przewinęła się pętla
    if (i + .5 + off < 0 || i + .5 + off >= n) continue;
    const t = mesh(new THREE.TorusGeometry(1.9 * size, .78 * size, 6, 12), mat, g);
    t.scale.y = 1.45;
    t.position.copy(A).addScaledVector(d, (i + .5 + off) / n);
    t.rotation.set(0, i & 1 ? 1.2 : -.1, Math.atan2(-d.x, d.y));
  }
}

const R = [[-6, 0], [-6, 6], [-7.5, 9], [-11, 10.6], [-17, 11.6], [-24, 13], [-30, 15.4], [-34, 18.4], [-37, 20], [-39, 20], [-39, 17.5]];
function radius(y) {
  for (let i = 1; i < R.length; i++) if (y >= R[i][0] && R[i][0] !== R[i - 1][0]) {
    const [y0, r0] = R[i - 1], [y1, r1] = R[i];
    return r0 + (r1 - r0) * (y - y0) / (y1 - y0);
  }
  return 20;
}
function bell(g, swing, clap) {
  const o = new THREE.Group(); o.position.set(0, 87, 0); o.rotation.z = swing; g.add(o);
  box(16, 7, 11, 0, 0, 0, M.iron, o);                                   // jarzmo
  box(3, 9, 12, -5, -2, 0, M.steel, o); box(3, 9, 12, 5, -2, 0, M.steel, o);
  mesh(new THREE.LatheGeometry(R.map(([y, q]) => new THREE.Vector2(q, y)).reverse(), 48), M.bell, o);
  for (const [y, w] of [[-10.5, .9], [-33.4, 1.1], [-37.5, 1.5]]) {       // obręcze odlewu
    const t = mesh(new THREE.TorusGeometry(radius(y) + .1, w, 8, 48), M.brass, o); t.rotation.x = Math.PI / 2; t.position.y = y;
  }
  // Znak wyryty: krzyż w kole z kreskami – linie na płaszczu, zwrócone do widza.
  const p = next(), face = YAW + .02;
  const on = (u, y) => { const q = radius(y) + .15, a = face + u / q; return new THREE.Vector3(Math.sin(a) * q, y, Math.cos(a) * q); };
  const line = (pts) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, .95, 6), M.sigil, o, p);
  const seg = (u0, y0, u1, y1) => line([0, .25, .5, .75, 1].map((t) => on(u0 + (u1 - u0) * t, y0 + (y1 - y0) * t)));
  seg(0, -14, 0, -31); seg(-5, -19.6, 5, -19.6);
  line([...Array(25).keys()].map((i) => { const a = i / 24 * Math.PI * 2; return on(Math.cos(a) * 9, -22.4 + Math.sin(a) * 8.6); }));
  const c = new THREE.Group(); c.position.y = -8; c.rotation.z = clap; o.add(c);   // serce dzwonu
  mov = { at: [0, 79, 0], rot: swing + clap, clap: 1 };
  bar([0, 0, 0], [0, -38, 0], 1.7, M.steel, c); mesh(new THREE.SphereGeometry(5, 16, 12), M.steel, c).position.y = -37;
}

function banner(x, y, z, g, sway, ph) {
  const nx = 10, ny = 24, w = 11, h = 30, pos = [], idx = [];
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) {
    const u = i / nx, v = j / ny;
    const tail = h * (1 - .28 * Math.abs(Math.sin(u * Math.PI * 2.5 + .3)));
    pos.push((u - .5) * w * (1 - v * .08) + sway * v * v, -v * tail, Math.sin(u * 7 + v * 2.5 - ph) * 1.3 * (.3 + v));
  }
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const a = j * (nx + 1) + i; idx.push(a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2);
  }
  const b = new THREE.BufferGeometry();
  b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); b.computeVertexNormals();
  mesh(b, M.cloth, g).position.set(x, y, z);
  const p = next();
  box(1.5, 12, .6, x + sway * .12, y - 11, z + 1.7, M.mark, g, p); box(5.6, 1.5, .6, x + sway * .1, y - 8.6, z + 1.7, M.mark, g, p);
}

function build(q) {
  part = 0;
  const g = new THREE.Group(), PX = 27, PZ = 17;
  // cokół z ciosów
  for (const [w, h, d, y, n, off] of [[92, 7, 60, 3.5, 7, 0], [80, 7, 50, 10.5, 6, .5]]) {
    box(w - 1, h, d - 1, 0, y, 0, M.stone, g);
    for (let i = 0; i < n; i++) box(w / n - 1.1, h - .6, 2.6, -w / 2 + (i + .5) * w / n, y, d / 2 - .3, M.stone, g);
    for (let i = 0; i < 4; i++) box(2, h - .5, d / 4 - .5, w / 2 - .3, y, -d / 2 + (i + .5) * d / 4, M.stone, g);
  }
  box(72, 2.4, 44, 0, 15, 0, M.iron, g);
  // cztery słupy z kołnierzami
  for (const x of [-PX, PX]) for (const z of [-PZ, PZ]) {
    box(6.5, 70, 6.5, x, 50, z, M.iron, g);
    box(11, 6, 11, x, 19, z, M.iron, g); box(9, 3, 9, x, 24, z, M.steel, g);
    box(9, 3, 9, x, 52, z, M.steel, g); box(9.5, 4, 9.5, x, 78, z, M.steel, g);
    for (const dy of [30, 40, 62, 71]) cyl(.9, .9, 1.4, x, dy, z + 3.6, M.steel, g).rotation.x = Math.PI / 2;
  }
  // belki wieńca, boczne zastrzały
  for (const z of [-PZ, PZ]) { box(70, 7, 6, 0, 87, z, M.iron, g); box(74, 2.2, 8, 0, 91.4, z, M.steel, g); }
  for (const x of [-PX, PX]) { box(6, 6, 34, x, 87, 0, M.iron, g); box(4, 4, 34, x, 30, 0, M.iron, g); }
  for (const s of [-1, 1]) bar([s * 25, 66, PZ], [s * 13, 84, PZ], 1.7, M.iron, g);
  const ax = cyl(2.2, 2.2, 46, 0, 87, 1, M.steel, g); ax.rotation.x = Math.PI / 2;
  // ostry daszek z iglicą
  const roof = mesh(new THREE.CylinderGeometry(3, 30, 15, 4, 1), M.iron, g);
  roof.rotation.y = Math.PI / 4; roof.scale.set(1.25, 1, .82); roof.position.set(0, 99.5, 0);
  box(8, 3, 7, 0, 107, 0, M.steel, g);
  cyl(2.4, 1.6, 4, 0, 110, 0, M.iron, g); mesh(new THREE.SphereGeometry(2.5, 12, 10), M.brass, g).position.set(0, 112.5, 0);
  cyl(1.4, .2, 5, 0, 116, 0, M.steel, g);
  for (const x of [-34, 34]) { cyl(1.9, .3, 9, x, 97, PZ, M.steel, g); cyl(1.9, .3, 9, x, 97, -PZ, M.steel, g); }

  moving({ at: [0, 87, 0], rot: q.swing }, () => bell(g, q.swing, q.clap));
  // przekładnia przed belką: duże koło na osi dzwonu, zębnik, łańcuch do koła napędowego
  const GZ = PZ + 7, DX = 33, DY = 32;
  moving({ at: [0, 88, GZ], rot: q.swing }, () => gear(12, 14, 0, 88, GZ, M.brass, g, q.swing + .1));
  moving({ at: [18.6, 88, GZ], rot: q.mid }, () => gear(8, 9, 18.6, 88, GZ + .5, M.steel, g, q.mid + .2, 4));
  moving({ at: [31.5, 87, GZ], rot: q.drive }, () => gear(6.5, 8, 31.5, 87, GZ + .5, M.brass, g, q.drive + .3, 4));
  for (const s of [-1, 1]) moving({ at: [DX, DY, GZ], rot: 0, dy: s * q.links * 4.1 }, () => chain([31.5 + s * 4.6, 85, GZ + 4], [DX + s * 5.4, DY + 6, GZ + 4], g, M.steel, 1, -s * q.links));
  moving({ at: [DX, DY, GZ], rot: q.drive }, () => gear(11, 12, DX, DY, GZ + 1, M.brass, g, q.drive + .3, 4));
  // skrzynia napędu z żarem i rurą
  box(20, 15, 12, DX, 21.5, GZ - 2, M.iron, g); box(22, 2.4, 14, DX, 29, GZ - 2, M.steel, g);
  box(10, 9, 1.6, DX - 2, 21, GZ + 4.4, M.steel, g); box(6.4, 5.8, 1.6, DX - 2, 21, GZ + 5, M.ember, g);
  box(1.1, 6, 1, DX - 2, 21, GZ + 6.2, M.dark, g);
  const pipe = new THREE.CatmullRomCurve3([[40, 24, 14], [46, 25, 13], [47.5, 31, 12], [47.5, 50, 10], [46, 56, 8], [38, 57.5, 4], [29, 57.5, 2]].map((q) => new THREE.Vector3(...q)), false, 'centripetal');
  mesh(new THREE.TubeGeometry(pipe, 60, 2.3, 10), M.iron, g);
  for (const y of [33, 47]) cyl(3.4, 3.4, 2.4, 47.5, y, 11.5, M.brass, g);
  // latarnia żaru po lewej
  cyl(5, 4.4, 5, -39, 16.5, 15, M.iron, g); cyl(3, 3, 9, -39, 23, 15, M.ember, g); cyl(4.6, 1.4, 5, -39, 30, 15, M.iron, g);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + .5; bar([-39 + Math.cos(a) * 3.7, 18, 15 + Math.sin(a) * 3.7], [-39 + Math.cos(a) * 3.7, 28, 15 + Math.sin(a) * 3.7], .6, M.iron, g); }
  cyl(.9, .2, 5, -39, 34.5, 15, M.steel, g);
  // wysięgnik z proporcem i luźnym łańcuchem
  bar([-26, 78, PZ], [-55, 84, PZ + 2], 1.8, M.iron, g); bar([-29, 66, PZ], [-41, 80, PZ + 1], 1.2, M.iron, g);
  mesh(new THREE.SphereGeometry(2.6, 10, 8), M.steel, g).position.set(-55.5, 84, PZ + 2);
  bar([-54, 79, PZ + 3], [-40, 79, PZ + 3], 1, M.steel, g);
  for (const x of [-52, -42]) bar([x, 79, PZ + 3], [x, 83.5 - (x + 52) * .2, PZ + 2], .7, M.steel, g);
  moving({ at: [-47, 78, PZ], rot: 0 }, () => banner(-47, 78.5, PZ + 3.5, g, q.sway, q.wave));
  moving({ at: [-34.5, 78, PZ], rot: q.loose / 24 }, () => chain([-34.5, 78, PZ + 2], [-34.5 + q.loose, 54, PZ + 2], g, M.steel, .95));
  return g;
}

const idMat = (p, m) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'varying float z; void main(){ vec4 q = modelViewMatrix * vec4(position,1.); z = -q.z; gl_Position = projectionMatrix * q; }',
  fragmentShader: 'uniform float p; uniform float m; varying float z; void main(){ gl_FragColor = vec4(p, m, clamp((z - 230.) / 140., 0., 1.), 1.); }',
});
const TAU = Math.PI * 2;
// Pozy. Spoczynek: lekkie kołysanie, każda część z własnym opóźnieniem d, w klatce 0 wszystko w pozycji sprite'a.
// Praca: napęd kręci się stale (90° = 3 zęby koła = 2 ogniwa łańcucha na pętlę), dzwon robi pełne wahnięcie.
function pose(kind, k) {
  if (kind === 'idle') {
    const s = (d) => Math.sin(k / 6 * TAU - d) + Math.sin(d);
    return { swing: .05 * s(.3), clap: -.05 * s(1), mid: -.1 * s(.5), drive: .1 * s(.5), links: .16 * s(.5), sway: 1.5 * s(.6), wave: k / 6 * TAU, loose: .8 * s(.9) };
  }
  const w = k / 8, a = Math.sin(w * TAU);
  return { swing: -.42 * a, clap: [.06, .26, .52, .24, -.04, -.2, -.3, -.16][k], mid: w * TAU * 2 / 9, drive: -w * TAU / 4, links: -w * 2,
    sway: 1 + 3 * Math.sin(w * TAU - .6), wave: w * TAU * 2, loose: 2.2 * Math.sin(w * TAU - 1) };
}
function shoot(kind, k) {
  const g = build(pose(kind, k)), out = {}, all = [];
  const ghost = build(pose('idle', 0));                  // cienie części ruchomych na nieruchomych: zawsze z pozy 0
  const list = (o) => { const l = []; o.traverse((m) => { if (m.isMesh) l.push(m); }); return l; };
  all.push(...list(g));
  if (part > 250) throw new Error(`części ${part}`);
  const cell = (x, y, z) => { const v = new THREE.Vector3(x, y, z).project(cam); return [(v.x + 1) * N / 2, (1 - v.y) * N / 2]; };
  const meta = {};
  for (const o of all) if (o.userData.mov) { const { at, rot, dy = 0, clap = 0 } = o.userData.mov; meta[o.userData.part] = [...cell(...at), rot, dy, clap]; }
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
  const coals = () => [pl(31, 17, 44, 90, 34), pl(-39, 24, 24, 90, 32)];
  pass('ember', (o) => { o.material = white; }, coals());
  if (still) pass('emberstat', (o) => { o.material = white; }, coals(), true);
  const w = pose(kind, k).swing, cs = Math.cos(w), sn = Math.sin(w);   // prawa warga dzwonu – tu trafia serce
  const lip = [18 * cs + 39 * sn, 87 + 20 * sn - 39 * cs, 6];
  return { png: out, meta: { parts: meta, lip: cell(...lip) } };
}
window.shoot = shoot;
window.ready = true;
