// ZATRZYMANA GODZINA – efekt Zegara Pokuty. 1 jednostka = 1 komórka (w pliku 2×2 px). Przebiegi: id (R część, G materiał, B głębokość), lit.
// cast – tarcza wychodzi z zegara, wskazówki pędzą i stają (kl. 4); dial – 12 odcinków czerwonego łuku gaśnie; wave – tarcza zegara rozchodzi się po posadzce.
import * as THREE from 'three';

const S = 6, TAU = Math.PI * 2;
const M = { steel: 1, face: 2, ink: 3, hand: 4, seg: 5, wave: 6, mark: 7, chip: 8, volt: 9, ghost: 10, crack: 11, band: 20 };
window.TAPES = { cast: 8, dial: 12, wave: 8 };
const VIEW = { cast: [80, 80, .16, .12], dial: [80, 80, .16, .12], wave: [256, 128, 0, Math.PI / 6] };   // komórki, obrót, pochylenie kamery
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;

let part = 0;
const next = () => (part += 1);
function mesh(g, mat, parent, p = next()) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat }; m.castShadow = [1, 3, 4].includes(mat); m.receiveShadow = mat < 6;
  parent.add(m); return m;
}
const box = (w, h, d, x, y, z, mat, g, p) => { const m = mesh(new THREE.BoxGeometry(w, h, d), mat, g, p); m.position.set(x, y, z); return m; };
const hash = (n) => { const x = Math.sin(n * 127.1 + 11.7) * 43758.5453; return x - Math.floor(x); };
const stick = (a, b, t, mat, g, p) => {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), m = mesh(new THREE.BoxGeometry(t, A.distanceTo(B) + t * .5, t), mat, g, p);
  m.position.copy(A).add(B).multiplyScalar(.5); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), B.sub(A).normalize()); return m;
};
// Wycinek pierścienia w płaszczyźnie xy (kąt od godziny 12, zgodnie z ruchem wskazówek), wyciągnięty na d.
function sector(R0, R1, a0, a1, d, mat, g, p) {
  const s = new THREE.Shape(), c = (a) => Math.PI / 2 - a;
  s.absarc(0, 0, R1, c(a0), c(a1), true); s.absarc(0, 0, R0, c(a1), c(a0), false);
  return mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 48 }), mat, g, p);
}

const STOP = { ink: -1.05, red: .62 };                                    // poza wskazówek jak w spoczynku pułapki
function hands(o, red, ink, mat = null, z = 0, p) {
  for (const [len, w, a, m, dz] of [[9.5, 2.1, ink, M.ink, 3.2], [13.6, 2, red, M.hand, 4.4]]) {
    if (mat && m === M.ink) continue;
    const g = new THREE.Group(); g.rotation.z = -a; g.position.z = dz + z; o.add(g);
    const q = p ?? next();
    box(w, len, .8, 0, len / 2 - 2, 0, mat || m, g, q);
    mesh(new THREE.CylinderGeometry(0, w * 1.1, 3.4, 4), mat || m, g, q).position.y = len - 1;
  }
}
function clock(g, k, red, ink, rot = 0) {
  const o = new THREE.Group(); o.scale.setScalar(k * .88); o.rotation.z = rot; g.add(o);
  mesh(new THREE.TorusGeometry(19.6, 1.9, 10, 64), M.steel, o);
  mesh(new THREE.CylinderGeometry(19.4, 19.4, 2, 64), M.steel, o).rotation.x = Math.PI / 2;
  mesh(new THREE.TorusGeometry(14.1, .9, 8, 64), M.steel, o).position.z = 1.4;
  const f = mesh(new THREE.CylinderGeometry(13.8, 13.8, 1, 64), M.face, o); f.rotation.x = Math.PI / 2; f.position.z = 1.2;
  for (let i = 0; i < 12; i++) {
    const a = i * TAU / 12, big = i % 3 === 0, L = big ? 3.4 : 1.7;
    box(big ? 1.9 : 1.1, L, .6, Math.sin(a) * (12.4 - L / 2), Math.cos(a) * (12.4 - L / 2), 2, M.ink, o, 60).rotation.z = -a;
    sector(15.2, 18, a + .035, a + TAU / 12 - .035, 1, M.seg, o, 100 + i).position.z = 1;
  }
  for (let i = 0; i < 4; i++) {                                          // uszy obręczy
    const a = i * TAU / 4; box(4.6, 3.4, 4, Math.sin(a) * 21, Math.cos(a) * 21, 0, M.steel, o).rotation.z = -a;
  }
  hands(o, red, ink);
  mesh(new THREE.CylinderGeometry(1.9, 1.9, 2, 16), M.steel, o).rotation.x = Math.PI / 2;
  o.children.at(-1).position.z = 5.4;
  return o;
}
// Odłamki wylatują w kl. 4 i od kl. 6 WISZĄ nieruchomo (tak samo przez całą taśmę dial).
function motes(g, u) {
  for (let i = 0; i < 20; i++) {
    const a = i / 20 * TAU + hash(i) * .24, R = 23 + u * (4 + 9 * hash(i + 30)), s = 1.2 + 1.3 * hash(i + 9);
    box(s, s, s, Math.cos(a) * R, Math.sin(a) * R, 6, M.chip, g, 180).rotation.z = i;
  }
}
const CAST = { k: [.58, .8, 1.04, 1, 1.07, 1, 1, 1], red: [-9, -7.1, -5, -2.7], ink: [-2.6, -2.2, -1.8, -1.4], fly: { 4: .15, 5: .72, 6: 1, 7: 1 } };
function cast(g, f) {
  const stop = f >= 4, red = stop ? STOP.red : CAST.red[f], ink = stop ? STOP.ink : CAST.ink[f];
  const o = clock(g, CAST.k[f], red, ink, 0);
  if (!stop) for (let i = 1; i <= (f ? 3 : 1); i++) hands(o, red - i * .46, 0, M.ghost, -.3 - i * .12, 200 + i);   // powidoki pędzącej wskazówki
  if (stop) motes(g, CAST.fly[f]);
  if (f === 4 || f === 5) {                                             // przepięcie: łuki prądu wokół obręczy
    for (let j = 0; j < (f === 4 ? 6 : 3); j++) {
      const a0 = j * TAU / (f === 4 ? 6 : 3) + (f - 4) * .5 + .2; let q = null;
      for (let n = 0; n < 6; n++) {
        const a = a0 + n * .13, R = (f === 4 ? 25 : 26) + (n % 2 ? 3.2 : 0) + hash(j * 9 + n + f) * 2, v = [Math.cos(a) * R, Math.sin(a) * R, 7];
        if (q) stick(q, v, 1.15, M.volt, g, 210 + j); q = v;
      }
    }
  }
  if (f === 4) for (let i = 0; i < 6; i++) {                             // krótkie promienie wstrząsu w przerwach między łukami
    const a = i * TAU / 6 + .02, R0 = 26, R1 = i % 3 ? 32 : 35;
    stick([Math.cos(a) * R0, Math.sin(a) * R0, 7], [Math.cos(a) * R1, Math.sin(a) * R1, 7], 1.3, M.crack, g, 230);
  }
}
function dial(g) { clock(g, 1, STOP.red, STOP.ink); motes(g, 1); }

const NUM = { 0: ['X', 'I', 'I'], 3: ['I', 'I', 'I'], 6: ['V', 'I'], 9: ['I', 'X'] };
function wave(g, f) {
  const front = [16, 42, 68, 89, 104, 113, 117, 118][f], h = Math.min(1, front / 72);
  const ring = (R, t, mat) => { if (R > 5) { const m = mesh(new THREE.TorusGeometry(R, t, 8, 160), mat, g); m.rotation.x = Math.PI / 2; m.scale.z = 1.5; } };
  ring(front, 1.7 - f * .09, M.wave); ring(front - 4.5 - 23 * h, .75, M.wave);
  const flat = new THREE.Group(); flat.rotation.x = -Math.PI / 2; g.add(flat);
  for (let i = 0; i < 12; i++) {                                         // cyfry i kreski godzin leżą na posadzce
    const a = i * TAU / 12, o = new THREE.Group(), R = front - 4 - 11 * h; if (R < 9) continue;
    o.position.set(Math.sin(a) * R, Math.cos(a) * R, 1); o.rotation.z = NUM[i] ? 0 : -a; flat.add(o);   // cyfry stoją przodem do gracza i są wydłużone w głąb (kamera kładzie je o połowę)
    o.scale.set(h * (NUM[i] ? .95 : 1), h * (NUM[i] ? (i % 6 ? 1.5 : 1.15) : 1), h);
    const L = 16, W = 2.8, p = next();
    if (NUM[i]) {
      const w = NUM[i].map((c) => (c === 'I' ? 6.2 : 12.5)); let x = -w.reduce((s, v) => s + v) / 2;
      NUM[i].forEach((c, n) => {
        const m = x + w[n] / 2; x += w[n];
        if (c === 'I') box(W, L, 2, m, 0, 0, M.mark, o, p);
        if (c === 'X') for (const s of [-1, 1]) stick([m - s * 4.2, -L / 2, 0], [m + s * 4.2, L / 2, 0], W * .9, M.mark, o, p);
        if (c === 'V') for (const s of [-1, 1]) stick([m, -L / 2, 0], [m + s * 4.4, L / 2, 0], W * .9, M.mark, o, p);
      });
    } else box(2.8, 9, 2, 0, 3, 0, M.mark, o, p);
  }
  for (let i = 0; i < 9; i++) {                                          // popielaty ślad za czołem, coraz rzadszy
    const w = 5.5, R1 = front - i * w, R0 = Math.max(0, R1 - w); if (R1 <= 1) break;
    const m = mesh(new THREE.RingGeometry(R0, R1, 128), M.band + i, flat, 240); m.position.z = -1.5;
  }
}

const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'varying float z; void main(){ vec4 q = modelViewMatrix * vec4(position,1.); z = -q.z; gl_Position = projectionMatrix * q; }',
  fragmentShader: 'uniform float p; uniform float m; varying float z; void main(){ gl_FragColor = vec4(p, m, clamp((z - 172.5) / 255., 0., 1.), 1.); }' });
window.shoot = (kind, f) => {
  part = 0;
  const g = new THREE.Group(); ({ cast, dial, wave })[kind](g, f);
  const [w, h, yaw, pitch] = VIEW[kind], all = [], png = {};
  g.traverse((m) => { if (m.isMesh) all.push(m); });
  const cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 700);
  cam.position.set(Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)).multiplyScalar(300); cam.lookAt(0, 0, 0);
  r.setSize(w * S, h * S);
  const pass = (name, mat, lights) => {
    const s = new THREE.Scene(); s.add(g, ...lights); for (const o of all) o.material = mat(o);
    r.render(s, cam); png[name] = r.domElement.toDataURL('image/png');
  };
  pass('id', (o) => idMat(o.userData.part, o.userData.mat), []);
  const key = new THREE.DirectionalLight(0xffffff, 2.2); key.position.set(-110, 190, 150); key.castShadow = kind !== 'wave';
  key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .3;
  Object.assign(key.shadow.camera, { left: -50, right: 50, top: 50, bottom: -50, near: 10, far: 500 });
  const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', () => white, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .75)]);
  return { png };
};
window.ready = true;
