// Tła sceny panelu pułapki: warsztat firmy ze stołem montażowym, cztery rodziny. 1 jednostka = 1 komórka 4×4 px (387×270).
// Początek układu = punkt podstawy pułapki (piksel 546,764 obrazu 1548×1080), blat na y = 0. Przebiegi: id (R część,
// G materiał, B głębokość), lamp (lampa nad stołem z cieniami), key (słabe światło z lewej-góry), glow (barwa rodziny).
import * as THREE from 'three';

const S = 4, L = -136.5, R = 250.5, T = 191, B = -79, W = 387, H = 270;
const M = { wall: 1, iron: 2, steel: 3, brass: 4, wood: 5, floor: 6, glow: 7, bulb: 8, cloth: 9, paper: 10, glass: 11, dark: 12, copper: 13, wax: 14 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFShadowMap;
const P = 0.25;
const cam = new THREE.OrthographicCamera(L, R, T, B, 1, 900);
cam.position.set(0, Math.sin(P) * 450, Math.cos(P) * 450);
cam.lookAt(0, 0, 0);

let part = 0, G = null;
const next = () => (part = part % 250 + 1);
function mesh(g, mat, to = G, p = next()) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat };
  m.castShadow = ![M.glow, M.bulb, M.glass].includes(mat); m.receiveShadow = true;
  to.add(m);
  return m;
}
const box = (w, h, d, x, y, z, mat, to, p) => { const m = mesh(new THREE.BoxGeometry(w, h, d), mat, to, p); m.position.set(x, y, z); return m; };
const cyl = (r0, r1, h, x, y, z, mat, to, seg = 24) => { const m = mesh(new THREE.CylinderGeometry(r1, r0, h, seg), mat, to); m.position.set(x, y, z); return m; };
const ball = (q, x, y, z, mat, to) => { const m = mesh(new THREE.SphereGeometry(q, 20, 14), mat, to); m.position.set(x, y, z); return m; };
const face = (q, h, x, y, z, mat, to) => { const m = cyl(q, q, h, x, y, z, mat, to, 32); m.rotation.x = Math.PI / 2; return m; };
const ring = (q, w, x, y, z, mat, to) => { const m = mesh(new THREE.TorusGeometry(q, w, 8, 40), mat, to); m.position.set(x, y, z); return m; };
function bar(a, b, rad, mat, to, p) {
  const A = new THREE.Vector3(...a), Q = new THREE.Vector3(...b), d = Q.clone().sub(A);
  const m = mesh(new THREE.CylinderGeometry(rad, rad, d.length(), 14), mat, to, p);
  m.position.copy(A).addScaledVector(d, .5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  return m;
}
function pipe(pts, rad, mat = M.iron) {                   // rura z kolanami i kołnierzami
  for (let i = 1; i < pts.length; i++) {
    bar(pts[i - 1], pts[i], rad, mat);
    if (i < pts.length - 1) ball(rad * 1.35, ...pts[i], mat);
    const A = new THREE.Vector3(...pts[i - 1]), Q = new THREE.Vector3(...pts[i]), d = Q.clone().sub(A), n = Math.max(1, Math.round(d.length() / 55));
    for (let k = 0; k < n; k++) {
      const c = A.clone().addScaledVector(d, (k + .5) / n), u = d.clone().normalize().multiplyScalar(2);
      bar(c.clone().sub(u).toArray(), c.clone().add(u).toArray(), rad * 1.5, M.steel);
    }
  }
}
const cable = (pts, rad, mat) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((v) => new THREE.Vector3(...v))), 48, rad, 6), mat);
function chain(x, y0, y1, z, k = 1) {
  for (let y = y0, i = 0; y > y1; y -= 4.4 * k, i++) {
    const t = ring(2 * k, .8 * k, x, y, z, M.steel); t.scale.y = 1.4; t.rotation.y = i % 2 ? 1.25 : 0;
  }
}
function gear(rad, teeth, x, y, z, mat, spin = 0, w = 7) {
  const s = new THREE.Shape(), tau = Math.PI * 2, h = rad * .16;
  for (let i = 0; i < teeth; i++) for (const [t, k] of [[-.28, -h], [-.17, 0], [.17, 0], [.28, -h]]) {
    const a = (i + t) / teeth * tau, q = rad + k;
    s[i || t !== -.28 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
  }
  if (rad > 9) for (let i = 0; i < 5; i++) {
    const a0 = i / 5 * tau + .2, a1 = (i + 1) / 5 * tau - .2, o = new THREE.Path();
    o.absarc(0, 0, rad * .68, a0, a1, false); o.absarc(0, 0, rad * .3, a1 - .14, a0 + .14, true); s.holes.push(o);
  }
  const m = mesh(new THREE.ExtrudeGeometry(s, { depth: w, bevelEnabled: false, curveSegments: 14 }), mat);
  m.position.set(x, y, z); m.rotation.z = spin;
  face(rad * .17, w + 4, x, y, z + w / 2, M.steel);
}
function gauge(x, y, z, q = 7) { face(q, 4, x, y, z, M.brass); face(q - 1.6, 5, x, y, z, M.paper); const n = box(1.2, q - 2, .6, x + 1, y + 1.4, z + 3, M.dark); n.rotation.z = -.7; }
function wheel(x, y, z, q) { ring(q, 1.1, x, y, z, M.brass); for (let i = 0; i < 3; i++) { const b = box(q * 2, 1.3, 1.3, x, y, z, M.brass); b.rotation.z = i * Math.PI / 3; } }

const FLOOR = -62, WALL = -190;
function room() {
  box(620, 330, 6, 60, 80, WALL - 8, M.dark);                                              // fugi za kamieniami
  for (let j = 0, y = FLOOR + 9; y < 250; j++, y += 18) for (let i = -8; i < 13; i++) {
    const q = Math.sin(i * 12.9 + j * 78.2) * 43758.5, f = q - Math.floor(q), x = i * 32 + (j % 2) * 16;
    box(30.6, 16.6, 8 + f * 2, x, y, WALL - 4, M.wall);
  }
  for (let j = 0; j < 9; j++) for (let i = -8; i < 13; i++) {                              // płyty posadzki
    const q = Math.sin(i * 5.3 + j * 31.7) * 9631.7, f = q - Math.floor(q);
    box(35, 4 + f, 29, i * 36 + (j % 2) * 18, FLOOR - 2, WALL + 12 + j * 30, M.floor);
  }
  for (const x of [-108, 108, 226]) {                                                      // filary z ostrymi łukami między nimi
    box(17, 260, 20, x, 60, WALL + 4, M.wall); box(24, 14, 28, x, FLOOR + 7, WALL + 6, M.wall); box(23, 6, 26, x, 96, WALL + 5, M.wall);
  }
  for (const s of [-1, 1]) {                                                               // żebra łuku nad stołem
    const pts = [...Array(9).keys()].map((i) => { const t = i / 8; return [s * 100 * (1 - t * t), 99 + 92 * Math.sin(t * Math.PI / 2), WALL + 8]; });
    for (let i = 1; i < 9; i++) bar(pts[i - 1], pts[i], 5.2, M.wall);
  }
  // rury pod stropem i piony przy filarach
  pipe([[-170, 158, -160], [-72, 158, -160], [-72, 172, -160], [72, 172, -160], [72, 158, -160], [280, 158, -160]], 5);
  pipe([[-170, 141, -164], [-91, 141, -164], [-91, -60, -164]], 3.4); pipe([[91, 172, -164], [91, -60, -164]], 3.4);
}
function lamp() {
  const y = 136;
  chain(0, 215, y + 24, 0, 1.1);
  cyl(4, 3, 8, 0, y + 20, 0, M.brass); cyl(27, 5, 14, 0, y + 9, 0, M.iron); cyl(28, 28, 2.4, 0, y + 1, 0, M.steel);
  ball(7, 0, y - 5, 0, M.bulb);
  for (const s of [-1, 1]) bar([s * 10, y + 1, 0], [s * 8, y - 13, 0], .8, M.steel);
  ring(8, .8, 0, y - 13, 0, M.steel).rotation.x = Math.PI / 2;
}
function table() {                                                                         // blat z desek w żelaznej ramie, kozły, półka
  const w = 172, d = 92;
  for (let i = 0; i < 6; i++) box(w - 6, 6, d / 6 - .9, 0, -3.2, -d / 2 + (i + .5) * d / 6, M.wood);
  for (const z of [-d / 2, d / 2]) box(w, 9, 4, 0, -4.4, z, M.iron);
  for (const x of [-w / 2, w / 2]) box(4, 9, d + 4, x, -4.4, 0, M.iron);
  for (let i = -5; i <= 5; i++) ball(1.2, i * 15.4, -4.2, d / 2 + 2, M.steel);
  for (const x of [-1, 1]) {
    box(10, 10.4, 5, x * (w / 2 - 3), -4.4, d / 2 + .6, M.brass);
    for (const z of [-1, 1]) { box(8, 54, 8, x * (w / 2 - 9), -35, z * (d / 2 - 7), M.iron); box(12, 4, 12, x * (w / 2 - 9), -60, z * (d / 2 - 7), M.steel); }
    bar([x * (w / 2 - 13), -14, d / 2 - 6], [x * (w / 2 - 34), -46, d / 2 - 6], 1.6, M.steel);
  }
  box(w - 20, 4, d - 14, 0, -47, 0, M.wood);
}
const SCENE = {
  mech() {
    gear(35, 16, -76, 50, -156, M.steel, .1, 8); gear(22, 11, -72, 107, -154, M.copper, .25);
    gear(27, 13, 80, 92, -156, M.steel, 0, 8); gear(18, 9, 76, 48, -154, M.copper, .2);
    chain(66, 200, 142, -60, 1.3); box(12, 10, 8, 66, 138, -60, M.iron); ring(5, 1.6, 66, 127, -60, M.steel);
    // imadło i klucz na blacie, koła i skrzynia na półce
    box(14, 4, 12, -73, 2, 20, M.iron); box(5, 11, 12, -77, 8, 20, M.iron); box(5, 11, 12, -68, 8, 20, M.steel); bar([-68, 8, 20], [-56, 8, 20], 1.4, M.steel);
    bar([62, 1.6, 26], [78, 1.6, 18], 1.7, M.steel); ring(3, 1.3, 80, 2, 17, M.steel).rotation.x = Math.PI / 2;
    gear(13, 10, -40, -31, 24, M.copper, .1, 5); gear(9, 8, -16, -36, 28, M.iron, .3, 5);
    box(34, 19, 26, 36, -35, 12, M.wood); box(35, 3, 27, 36, -28, 12, M.iron); gauge(91, 22, -152, 8); wheel(-91, 134, -150, 8);
    return [[-80, 0, -120, 900], [84, 4, -120, 700], [0, -40, -80, 260]];
  },
  tesla() {
    for (const [x, k] of [[-76, 1], [77, .86]]) {                                          // cewki na izolatorach
      const z = -140; box(36 * k, 16, 26, x, FLOOR + 8, z, M.iron); box(28 * k, 30, 20, x, FLOOR + 30, z, M.iron);
      cyl(10 * k, 10 * k, 62 * k, x, -18 + 31 * k, z, M.dark);
      for (let i = 0; i < 13; i++) ring(11 * k, 2 * k, x, -14 + i * 4.7 * k, z, M.copper).rotation.x = Math.PI / 2;
      const t = -18 + 62 * k; cyl(5 * k, 4 * k, 14, x, t + 6, z, M.steel);
      ring(16 * k, 5.4 * k, x, t + 15, z, M.steel).rotation.x = Math.PI / 2; ball(7 * k, x, t + 23, z, M.brass);
      for (const s of [-1, 1]) for (let i = 0; i < 3; i++) cyl(4.6, 3.4, 3, x + s * 12 * k, FLOOR + 17 + i * 3.6, z + 14, M.paper);
    }
    cable([[-140, 128, -150], [-108, 116, -150], [-76, 76, -140]], 1.5, M.copper); cable([[77, 66, -140], [100, 108, -150], [150, 122, -150]], 1.5, M.copper);
    cable([[-66, 178, -120], [-30, 152, -120], [30, 152, -120], [66, 178, -120]], 1.5, M.dark);
    for (const [q, w] of [[[[-76, 74], [-69, 84], [-73, 90], [-62, 101], [-66, 106], [-58, 118]], .9], [[[77, 66], [70, 76], [75, 82], [66, 94], [69, 99], [63, 110]], .9]])
      for (let i = 1; i < q.length; i++) bar([...q[i - 1], -128], [...q[i], -128], w, M.glow);
    for (const x of [-72, 72]) { for (let i = 0; i < 3; i++) cyl(5.5 - i * .6, 4.4 - i * .6, 3.4, x, 2 + i * 4, 18, M.paper); cyl(1.5, 1.5, 5, x, 14, 18, M.brass); }
    for (const x of [-46, -26]) { for (let i = 0; i < 5; i++) ring(8, 2, x, -43 + i * 3.6, 18, M.copper).rotation.x = Math.PI / 2; cyl(4, 4, 24, x, -35, 18, M.iron); }
    box(40, 21, 26, 32, -34, 12, M.iron); gauge(23, -33, 26, 6); gauge(40, -33, 26, 6);
    return [[-70, 96, -112, 700], [72, 88, -112, 600], [-76, 20, -100, 260], [77, 10, -100, 220]];
  },
  ecto() {
    for (const [x, h] of [[-77, 84], [78, 66]]) {                                          // zbiorniki z ektoplazmą
      const z = -142; cyl(21, 19, 20, x, FLOOR + 10, z, M.iron); cyl(14.5, 14.5, h, x, FLOOR + 20 + h / 2, z, M.glow);
      for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2 + .3; bar([x + Math.cos(a) * 16.5, FLOOR + 18, z + Math.sin(a) * 16.5], [x + Math.cos(a) * 16.5, FLOOR + 22 + h, z + Math.sin(a) * 16.5], 1.5, M.iron); }
      for (const t of [0, .5, 1]) ring(17, 2, x, FLOOR + 20 + h * t, z, t === .5 ? M.brass : M.steel).rotation.x = Math.PI / 2;
      const t = FLOOR + 20 + h; mesh(new THREE.SphereGeometry(18, 24, 10, 0, 7, 0, Math.PI / 2), M.iron).position.set(x, t, z);
      pipe([[x, t + 14, z], [x, t + 34, z], [x + (x < 0 ? 26 : -26), t + 34, z], [x + (x < 0 ? 26 : -26), 172, z]], 3.6, M.copper);
    }
    const flask = (x, y, z, k) => { ball(7 * k, x, y + 7 * k, z, M.glow); cyl(2.6 * k, 2.2 * k, 8 * k, x, y + 16 * k, z, M.glass); cyl(3 * k, 3 * k, 2.4 * k, x, y + 21 * k, z, M.brass); ring(7.2 * k, .8, x, y + 7 * k, z, M.iron); };
    flask(-73, 0, 16, .8); flask(74, 0, 20, .65); flask(-48, -45, 20, .95); flask(-28, -45, 24, .75); flask(-10, -45, 18, .9);
    box(36, 20, 26, 38, -35, 12, M.wood); box(37, 3, 27, 38, -30, 12, M.iron); gauge(-91, 76, -156, 8); wheel(91, 68, -156, 8);
    return [[-77, 20, -108, 900], [78, 4, -108, 800], [-28, -34, 46, 90], [-70, 8, 34, 40]];
  },
  seal() {
    for (const [x, y, k] of [[-76, 82, 1], [79, 92, .8]]) {                               // wielkie pieczęcie na ścianie
      face(27 * k, 7, x, y, -152, M.iron); face(22.5 * k, 8.4, x, y, -152, M.wax); ring(25 * k, 1.8, x, y, -148, M.brass); ring(16.5 * k, 1.5 * k, x, y, -147.4, M.glow);
      const c = [[-13, 8], [13, 8], [0, -15]].map(([u, v]) => [x + u * k, y + v * k, -146]);
      for (let i = 0; i < 3; i++) bar(c[i], c[(i + 1) % 3], 1.3 * k, M.glow);
      ring(3.6 * k, 1.2 * k, x, y + 2 * k, -146, M.glow);
      for (const s of [-1, 1]) { const b = box(8 * k, 30 * k, 2, x + s * 9 * k, y - 34 * k, -156, M.cloth); b.rotation.z = s * .18; }
    }
    for (const [x, w] of [[-78, 44], [80, 40]]) {                                          // regały ze zwojami i matrycami
      for (const y of [-58, -30, -2]) box(w, 3, 24, x, y, -150, M.wood);
      for (const s of [-1, 1]) box(3, 62, 25, x + s * w / 2, -30, -150, M.iron);
      for (let i = 0; i < 5; i++) { const q = face(3.6, 22, x - w / 2 + 7 + i * 7.6, -52.6, -149, M.paper); q.position.y += (i % 2) * .8; }
      for (let i = 0; i < 4; i++) box(3.4 + i % 2, 17 + (i * 7) % 5, 18, x - w / 2 + 6 + i * 5.4, -19.4, -148, i % 2 ? M.cloth : M.iron);
      for (const k of [0, 1]) { cyl(5, 4, 5, x + 6 + k * 11, -26, -146, M.brass); cyl(2, 2.6, 9, x + 6 + k * 11, -19, -146, M.wood); }
    }
    cyl(6, 5, 6, -72, 3, 18, M.brass); cyl(2.2, 3, 11, -72, 11, 18, M.wood); ball(3.2, -72, 17, 18, M.wood);
    box(17, 2, 12, 72, 1, 20, M.paper); face(4.2, 1.6, 74, 3, 20, M.wax).rotation.x = 0;
    for (let i = 0; i < 3; i++) { cyl(8, 7.4, 5, -44 + i * 18, -42.4, 18, M.brass); cyl(3, 3.6, 13, -44 + i * 18, -33.6, 18, M.wood); }
    box(32, 20, 26, 40, -35, 12, M.iron); face(6, 3, 40, -34, 26, M.wax);
    return [[-76, 82, -112, 700], [79, 92, -112, 520], [-78, -10, -110, 160], [80, -10, -110, 160], [-40, -30, 50, 40]];
  },
};

const idMat = (p, m) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'varying float z; void main(){ vec4 q = modelViewMatrix * vec4(position,1.); z = -q.z; gl_Position = projectionMatrix * q; }',
  fragmentShader: 'uniform float p; uniform float m; varying float z; void main(){ gl_FragColor = vec4(p, m, clamp((z - 370.) / 320., 0., 1.), 1.); }',
});
const shadow = (l, n = 2048) => { l.castShadow = true; l.shadow.mapSize.set(n, n); l.shadow.normalBias = .8; l.shadow.bias = -.0006; return l; };
function shoot(kind) {
  part = 0; G = new THREE.Group(); const out = {}, all = [];
  room(); table(); lamp(); const lights = SCENE[kind]();
  G.traverse((o) => { if (o.isMesh) all.push(o); });
  const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  const pass = (name, set, ls) => {
    const s = new THREE.Scene(); s.add(G); ls.forEach((l) => { s.add(l); if (l.target) s.add(l.target); });
    for (const o of all) set(o);
    r.render(s, cam); out[name] = r.domElement.toDataURL('image/png');
  };
  pass('id', (o) => { o.material = idMat(o.userData.part, o.userData.mat); }, []);
  const spot = shadow(new THREE.SpotLight(0xffffff, 5200, 0, 1.12, .7, 1.75)); spot.position.set(0, 122, 0); spot.target.position.set(0, 0, 0);
  spot.shadow.camera.near = 12; spot.shadow.camera.far = 500;
  const wash = new THREE.PointLight(0xffffff, 1500, 0, 1.7); wash.position.set(0, 120, -90);
  pass('lamp', (o) => { o.material = white; }, [spot, wash]);
  const key = shadow(new THREE.DirectionalLight(0xffffff, 1.7), 4096); key.position.set(-190, 260, 210); key.target.position.set(40, 40, -80);
  Object.assign(key.shadow.camera, { left: -330, right: 330, top: 330, bottom: -330, near: 10, far: 900 });
  pass('key', (o) => { o.material = white; }, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .6)]);
  pass('glow', (o) => { o.material = white; }, lights.map(([x, y, z, k]) => { const l = new THREE.PointLight(0xffffff, k * 1.5, 150, 1.6); l.position.set(x, y, z); return l; }));
  return out;
}
window.shoot = shoot;
window.kinds = Object.keys(SCENE);
window.ready = true;
