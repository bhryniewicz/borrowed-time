// Dzwon alarmowy „ZACZNIJ FALĘ”. 1 jednostka = 1 komórka (kadr 120×150 komórek, w grze ×2 = 240×300). y w górę.
// Przebiegi: id (R = część, G = materiał, B = głębokość), lit (światło z lewej-góry z cieniami), ember (łuna lampy).
import * as THREE from 'three';

const W = 120, H = 150, S = 8;
const M = { iron: 1, brass: 2, stone: 3, cloth: 4, ember: 5, sigil: 6, bell: 7, dark: 8, mark: 9, steel: 10, field: 11, grip: 12 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600);
const YAW = 0.16, PITCH = 0.1, AIM = new THREE.Vector3(0, 75, 0);
cam.position.set(Math.sin(YAW) * Math.cos(PITCH), Math.sin(PITCH), Math.cos(YAW) * Math.cos(PITCH)).multiplyScalar(300).add(AIM);
cam.lookAt(AIM);

let part = 0;
const next = () => (part += 1);
function mesh(g, mat, parent, p = next()) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat };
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
function chain(a, b, g, mat = M.steel, size = 1) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), d = B.clone().sub(A), n = Math.round(d.length() / (4.1 * size));
  for (let i = 0; i < n; i++) {
    const t = mesh(new THREE.TorusGeometry(1.9 * size, .78 * size, 6, 12), mat, g);
    t.scale.y = 1.45;
    t.position.copy(A).addScaledVector(d, (i + .5) / n);
    t.rotation.set(0, i % 2 ? 1.2 : -.1, Math.atan2(-d.x, d.y));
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

// Pozy: s – obrót dzwonu z ramieniem (ujemny = łańcuch w dół), c – serce względem dzwonu, w – odchył łańcucha
const POSE = {
  idle: { s: 0, c: 0, w: 0 }, hover: { s: -.05, c: .04, w: 2.5 }, locked: { s: 0, c: 0, w: 0, locked: true },
  press0: { s: -.17, c: .06, w: 0 }, press1: { s: -.36, c: .14, w: 0 }, press2: { s: -.41, c: .36, w: 0 },
  press3: { s: .2, c: -.36, w: 3 }, press4: { s: -.2, c: .3, w: -3 }, press5: { s: .12, c: -.18, w: 2 },
  press6: { s: -.06, c: .08, w: -1 }, press7: { s: 0, c: 0, w: 0 },
};
const BX = -15, BY = 111, K = 1.2, ARM = 58, REST = .12, ZB = 14;

function bell(g, q) {
  const o = new THREE.Group(); o.position.set(BX, BY, ZB); o.rotation.z = q.s; g.add(o);
  const b = new THREE.Group(); b.scale.setScalar(K); o.add(b);
  box(17, 8, 11, 0, 0, 0, M.iron, b);
  box(3, 10, 12.5, -5.5, -2, 0, M.steel, b); box(3, 10, 12.5, 5.5, -2, 0, M.steel, b);
  mesh(new THREE.LatheGeometry(R.map(([y, q]) => new THREE.Vector2(q, y)).reverse(), 48), M.bell, b);
  for (const [y, w] of [[-10.5, .9], [-33.4, 1.1], [-37.5, 1.5]]) {
    const t = mesh(new THREE.TorusGeometry(radius(y) + .1, w, 8, 48), M.brass, b); t.rotation.x = Math.PI / 2; t.position.y = y;
  }
  // odlany znak firmy: krzyż w kole (ten sam co na proporcach)
  const p = next();
  const on = (u, y) => { const q = radius(y) + .15, a = YAW + u / q; return new THREE.Vector3(Math.sin(a) * q, y, Math.cos(a) * q); };
  const line = (pts) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, .8, 6), M.sigil, b, p);
  const seg = (u0, y0, u1, y1) => line([0, .25, .5, .75, 1].map((t) => on(u0 + (u1 - u0) * t, y0 + (y1 - y0) * t)));
  seg(0, -16, 0, -29.5); seg(-4.5, -20.5, 4.5, -20.5);
  line([...Array(25).keys()].map((i) => { const a = i / 24 * Math.PI * 2; return on(Math.cos(a) * 9.4, -22.6 + Math.sin(a) * 9); }));
  const c = new THREE.Group(); c.position.y = -8; c.rotation.z = q.c; b.add(c);
  bar([0, 0, 0], [0, -38, 0], 1.7, M.steel, c); mesh(new THREE.SphereGeometry(5, 16, 12), M.brass, c).position.y = -39;
  // ramię łańcucha i przeciwwaga
  const a = new THREE.Group(); a.rotation.z = REST; a.position.z = 13; o.add(a);
  box(ARM + 2, 5, 4, ARM / 2 - 2, 0, 0, M.iron, a); box(ARM - 14, 1.4, 4.8, ARM / 2 + 2, 2.6, 0, M.steel, a);
  bar([0, 9, 0], [ARM - 22, 2, 0], 1.3, M.steel, a); box(5, 12, 5, 0, 4, 0, M.steel, a);
  box(15, 4, 4, -13, 0, 0, M.iron, a); box(8, 12, 9, -22, -1, 0, M.iron, a); box(9.4, 2.2, 10, -22, 2.5, 0, M.brass, a);
  const h = cyl(5, 5, 5.4, ARM, 0, 0, M.brass, a); h.rotation.x = Math.PI / 2;
  const k = cyl(2.2, 2.2, 7, ARM, 0, 0, M.steel, a); k.rotation.x = Math.PI / 2;
  const f = cyl(3.4, 3.4, 8, 0, 0, 2, M.steel, a); f.rotation.x = Math.PI / 2;
  gear(10.5, 12, BX, BY, ZB + 20, M.brass, g, q.s + .1, 3);
}
function handle(g, x, y, z, tilt = 0) {                  // drewniany uchwyt w mosiężnych okuciach, y = górne ucho
  const o = new THREE.Group(); o.position.set(x, y, z); o.rotation.z = tilt; g.add(o);
  const t = mesh(new THREE.TorusGeometry(3, 1.1, 8, 16), M.brass, o); t.position.y = -2.5;
  cyl(5, 3.2, 3.4, 0, -7, 0, M.brass, o);
  mesh(new THREE.LatheGeometry([[0, -28], [5.2, -27.5], [6.6, -24], [6.2, -19], [4.6, -13], [4.4, -8]].map((v) => new THREE.Vector2(...v)), 24), M.grip, o);
  cyl(4.6, 6.2, 3.2, 0, -28.6, 0, M.brass, o); mesh(new THREE.SphereGeometry(2.6, 12, 10), M.brass, o).position.y = -31.6;
}
function lamp(g, y) {
  cyl(7, 6, 4, BX, y, 4, M.iron, g); cyl(4.2, 4.2, 10, BX, y + 7, 4, M.ember, g); cyl(6.2, 1.6, 5, BX, y + 14, 4, M.iron, g);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + .9; bar([BX + Math.cos(a) * 5, y + 2, 4 + Math.sin(a) * 5], [BX + Math.cos(a) * 5, y + 12, 4 + Math.sin(a) * 5], .6, M.iron, g); }
  for (const s of [-1, 1]) {                             // różki na kapturku
    const c = new THREE.CatmullRomCurve3([[s * 4, 0, 0], [s * 9, 1, 0], [s * 11, 4, 0]].map((v) => new THREE.Vector3(BX + v[0], y + 13 + v[1], 4)));
    mesh(new THREE.TubeGeometry(c, 16, 1.2, 8), M.steel, g);
  }
}
function plate(g) {                                      // ostrołukowa blacha ścienna
  const arch = (w, y0, ys, yt) => { const s = new THREE.Shape(); s.moveTo(-w, y0); s.lineTo(w, y0); s.lineTo(w, ys); s.quadraticCurveTo(w, (ys + yt) / 2 + 6, 0, yt); s.quadraticCurveTo(-w, (ys + yt) / 2 + 6, -w, ys); return s; };
  const ext = (s, d, z, m) => { const q = mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 24 }), m, g); q.position.set(BX, 0, z); return q; };
  const rim = arch(38, 52, 100, 133); rim.holes.push(arch(33, 57, 98, 126)); ext(rim, 5, -20, M.iron);
  ext(arch(34, 55, 98, 128), 2, -21, M.stone);
  for (const s of [-1, 1]) for (const y of [56, 78, 98]) { const q = cyl(1.6, 1.6, 2, BX + s * 35.5, y, -14.5, M.steel, g); q.rotation.x = Math.PI / 2; }
  for (const y of [66, 82]) box(66, 1, .6, BX, y, -18.8, M.dark, g);
  const ax = cyl(3, 3, 40, BX, BY, 0, M.steel, g); ax.rotation.x = Math.PI / 2;
  // kołek na łańcuch przy prawej krawędzi blachy
  box(8, 10, 5, BX + 38, 84, -13, M.iron, g); bar([BX + 38, 84, -12], [BX + 38, 84, 18], 1.8, M.steel, g);
  bar([BX + 38, 84, 18], [BX + 38, 89, 20], 1.8, M.steel, g);
}
function sign(g) {                                       // tabliczka: rama, puste pole, dwa łańcuszki
  const x = BX, y = 24, w = 87, h = 38;
  for (const s of [-1, 1]) chain([x + s * 30, 55, -8], [x + s * 30, 42, -8], g, M.steel, .8);
  box(w, h, 4, x, y, -10, M.iron, g);
  for (const s of [-1, 1]) { box(w + 2, 3.6, 7, x, y + s * (h / 2 - 1), -9, M.iron, g); box(3.6, h - 4, 7, x + s * (w / 2 - 1), y, -9, M.iron, g); }
  box(w - 9, h - 9, 1, x, y, -6.6, M.field, g);
  for (const s of [-1, 1]) for (const t of [-1, 1]) { box(8, 7.4, 7.6, x + s * (w / 2 - 2.6), y + t * (h / 2 - 2.4), -8.6, M.brass, g); const q = cyl(1.4, 1.4, 1.4, x + s * (w / 2 - 2.6), y + t * (h / 2 - 2.4), -4.4, M.steel, g); q.rotation.x = Math.PI / 2; }
}
function build(kind) {
  part = 0;
  const q = POSE[kind], g = new THREE.Group();
  plate(g); lamp(g, 130); sign(g); bell(g, q);
  const ex = BX + Math.cos(REST + q.s) * ARM, ey = BY + Math.sin(REST + q.s) * ARM, z = ZB + 14;
  if (!q.locked) {
    const L = 56, bx = ex + q.w, by = ey - L;
    chain([ex, ey - 3, z], [bx, by, z], g, M.steel, 1.15);
    handle(g, bx, by + 1, z, q.w * .03);
  } else {
    const px = BX + 38, py = 84;
    chain([ex, ey - 3, z], [px + 1, py + 2, z], g, M.steel, 1.15);
    chain([px + 1, py, z], [px + 13, py - 20, z], g, M.steel, 1.1); 
    handle(g, px + 14, py - 19, z, 0);
    // kłódka na kołku
    const s = mesh(new THREE.TorusGeometry(4.4, 1.3, 8, 20), M.steel, g); s.position.set(px, py - 3, z + 4); s.scale.y = 1.3;
    box(15, 13, 6, px, py - 14, z + 5, M.brass, g); box(16, 2, 7, px, py - 9, z + 5, M.iron, g);
    box(1.8, 5, .8, px, py - 15, z + 8.4, M.dark, g);
  }
  return g;
}

const idMat = (p, m) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'varying float z; void main(){ vec4 q = modelViewMatrix * vec4(position,1.); z = -q.z; gl_Position = projectionMatrix * q; }',
  fragmentShader: 'uniform float p; uniform float m; varying float z; void main(){ gl_FragColor = vec4(p, m, clamp((z - 230.) / 140., 0., 1.), 1.); }',
});
function shoot(kind) {
  const g = build(kind), out = {}, all = [];
  g.traverse((o) => { if (o.isMesh) all.push(o); });
  if (part > 250) throw new Error(`części ${part}`);
  const pass = (name, set, lights) => {
    const s = new THREE.Scene(); s.add(g); lights.forEach((l) => { s.add(l); if (l.target) s.add(l.target); });
    for (const o of all) set(o);
    r.render(s, cam); out[name] = r.domElement.toDataURL('image/png');
  };
  pass('id', (o) => { o.material = idMat(o.userData.part, o.userData.mat); }, []);
  const key = new THREE.DirectionalLight(0xffffff, 2.1); key.position.set(-95, 190, 130); key.target.position.set(0, 75, 0);
  key.castShadow = true; key.shadow.mapSize.set(4096, 4096); key.shadow.normalBias = .6; key.shadow.bias = -.0005;
  Object.assign(key.shadow.camera, { left: -110, right: 110, top: 110, bottom: -110, near: 10, far: 500 });
  const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', (o) => { o.material = white; }, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .75)]);
  const pl = (x, y, z, k, d) => { const l = new THREE.PointLight(0xffffff, k, d, 1.6); l.position.set(x, y, z); return l; };
  pass('ember', (o) => { o.material = white; }, [pl(BX, 139, 14, 60, 30), pl(BX - 14, 139, 6, 40, 26), pl(BX + 14, 139, 6, 40, 26)]);
  console.log(kind, 'części:', part);
  return out;
}
window.shoot = shoot;
window.kinds = Object.keys(POSE);
window.ready = true;
