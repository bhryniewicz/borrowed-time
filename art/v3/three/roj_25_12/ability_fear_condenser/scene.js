// WYŁADOWANIE TŁUMU – efekt Kondensatora Strachu. 1 jednostka = 1 komórka (w pliku 2×2 px). Przebiegi: id (R część, G materiał), lit.
// cast – z belki pułapki wysuwa się cewka, uzwojenia zapalają się od dołu, z toroidu strzela prąd; arc – łuk między dwoma stworami
// (pętla); hit – prąd oplata ciało stwora i gaśnie. Pioruny są bryłami 3D (rurki po łamanej), więc cewka i ciało je zasłaniają.
import * as THREE from 'three';

const S = 6, TAU = Math.PI * 2;
const M = { iron: 1, steel: 2, wind: 3, hotwind: 4, top: 5, hottop: 6, main: 10, thin: 11, dim: 12, ghost: 20 };
window.TAPES = { cast: 10, arc: 8, hit: 8 };
const VIEW = { cast: [112, 100, 0, .2, 22], arc: [70, 32, 0, 0, 0], hit: [64, 72, 0, .12, 0] };   // komórki, obrót, pochylenie, środek y
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;

let part = 0;
const next = () => (part += 1);
function mesh(g, mat, parent, p = next()) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat }; m.castShadow = m.receiveShadow = mat < 10;
  parent.add(m); return m;
}
const cyl = (g, mat, y0, y1, a, b, n = 24) => { const m = mesh(new THREE.CylinderGeometry(b, a, y1 - y0, n), mat, g); m.position.y = (y0 + y1) / 2; return m; };
const tor = (g, mat, R, t, x, y, z, p) => { const m = mesh(new THREE.TorusGeometry(R, t, 10, 40), mat, g, p); m.rotation.x = Math.PI / 2; m.position.set(x, y, z); return m; };
const rng = (s) => () => { s = (s * 16807 + 11) % 2147483647; return s / 2147483647; };
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);

// Łamana a→b: `amp` wychylenie w bok (część długości), `bow` wygięcie w górę; końce przypięte.
function path(R, a, b, amp, bow = 0, step = 5) {
  const L = a.distanceTo(b), n = Math.max(3, Math.round(L / step)), d = b.clone().sub(a).normalize(), s = V(-d.y, d.x), pts = [];
  for (let i = 0; i <= n; i++) {
    const t = i / n, w = Math.min(1, 4 * t * (1 - t) + .25) * (i && i < n ? 1 : 0), side = (i % 2 ? 1 : -1) * (.35 + .65 * R());
    pts.push(a.clone().lerp(b, i && i < n ? t + (R() - .5) * .55 / n : t).addScaledVector(s, side * amp * L * w + bow * 4 * t * (1 - t)).add(V(0, 0, (R() - .5) * 4 * w)));
  }
  return pts;
}
function tube(g, pts, mat, r0, r1 = r0) {
  const p = next();
  for (let i = 1; i < pts.length; i++) {
    const a = pts[i - 1], b = pts[i], q = (t) => r0 + (r1 - r0) * t / (pts.length - 1);
    const m = mesh(new THREE.CylinderGeometry(q(i), q(i - 1), a.distanceTo(b), 6), mat, g, p);
    m.position.copy(a).add(b).multiplyScalar(.5); m.quaternion.setFromUnitVectors(V(0, 1), b.clone().sub(a).normalize());
    mesh(new THREE.SphereGeometry(q(i) * .95, 6, 5), mat, g, p).position.copy(b);
  }
}
function bolt(g, R, a, b, { amp = .1, bow = 0, mat = M.main, w = .8, end = w, branches = 2, blen = .3, step = 5 } = {}) {
  const pts = path(R, a, b, amp, bow, step), L = a.distanceTo(b);
  tube(g, pts, mat, w, end);
  for (let i = 0; i < branches; i++) {
    const k = 1 + Math.floor(R() * (pts.length - 2)), d = pts[k].clone().sub(pts[k - 1]).normalize(), t = (R() < .5 ? -1 : 1) * (.5 + R() * .5);
    d.applyAxisAngle(V(0, 0, 1), t);
    tube(g, path(R, pts[k], pts[k].clone().addScaledVector(d, L * blen * (.6 + .6 * R())), .14, 0, 3.5), mat === M.main ? M.thin : M.dim, .6, .4);
  }
}
const sparks = (g, R, n, mat, at) => { const p = next(); for (let i = 0; i < n; i++) mesh(new THREE.BoxGeometry(1, 1, 1), mat, g, p).position.copy(at(i, R)); };

// --- cast. Środek kadru w poziomie = środek pułapki; y = 0 środek pułapki; belka y ≈ 17, boczne cewki x ≈ ±22, y −4…−16.
const UP = [.45, .8, 1, 1, 1, 1, 1, 1, .7, .3];                       // wysunięcie cewki
const LIT = [2, 5, 8, 8, 8, 8, 6, 3, 1, 0];                           // ile uzwojeń świeci (od dołu)
const SIDE = [2, 4, 4, 4, 4, 3, 2, 1, 0, 0];
function cast(g, f) {
  const o = new THREE.Group(); o.position.y = 17 - (1 - UP[f]) * 27; g.add(o);
  cyl(o, M.iron, -6, 1.5, 7, 7, 8); cyl(o, M.steel, 1.5, 3, 8, 7.4, 8);
  cyl(o, M.iron, 3, 22, 3.4, 3.4);
  for (let i = 0; i < 8; i++) tor(o, i < LIT[f] ? M.hotwind : M.wind, 4.2, 1, 0, 4.3 + i * 2.15, 0);
  cyl(o, M.steel, 20.6, 22, 5.4, 5.4); cyl(o, M.iron, 22, 24, 2.6, 3.4);
  const hot = f >= 2 && f <= 4;
  tor(o, hot ? M.hottop : M.top, 9.4, 3.4, 0, 26.4, 0);
  cyl(o, M.steel, 25, 27.4, 7, 7); mesh(new THREE.SphereGeometry(4, 20, 14), hot ? M.hottop : M.top, o).position.y = 28.4;
  for (const s of [-1, 1]) for (let i = 0; i < SIDE[f]; i++) tor(g, M.hotwind, 2.9, .7, s * 22, -14.6 + i * 2.6, 6);   // zapalone cewki pułapki
  const R = rng(1000 + f * 77), top = V(0, 43.5, 6);
  if (f <= 5) {                                                       // ładunek płynie z bocznych cewek do toroidu
    const w = [M.dim, M.thin, M.main, M.main, M.thin, M.dim][f];
    for (const s of [-1, 1]) if (f) bolt(g, R, V(s * 22, -4, 8), V(s * 11.5, 17 + 26 * UP[f] - 1, 8), { amp: .07, bow: -s * 5, mat: w, w: .7, branches: f > 1 ? 1 : 0, blen: .2 });
    for (const s of [-1, 1]) bolt(g, R, V(s * 6, 11, 10), V(s * 5, -7, 10), { amp: .1, mat: f && f < 4 ? M.main : M.thin, w: .6, branches: 0, step: 3.5 });   // po krysztale w dół
  }
  if (f === 2) sparks(g, R, 12, M.main, (i) => { const a = i / 12 * TAU, d = 17 + 4 * R(); return V(Math.cos(a) * d, 44 + Math.sin(a) * d * .7, 8); });
  const E = [[-46, 41], [-40, 59], [-16, 66], [15, 67], [39, 60], [46, 43]];
  const N = { 3: [0, 1, 2, 3, 4, 5], 4: [0, 1, 2, 3, 4, 5], 5: [1, 2, 4, 5], 6: [1, 4] }[f] || [];
  for (const i of N) {                                                // wyładowanie: ku stworom (w górę i na boki)
    const [x, y] = E[i], k = [0, 0, 0, 1, .97, .8, .55][f], a = Math.atan2(y - 43, x);
    bolt(g, R, V(Math.cos(a) * 11, 43.5 + Math.sin(a) * 4, 7), V(x * k, 43 + (y - 43) * k, 10),
      { amp: .1, mat: f < 5 ? M.main : f === 5 ? M.thin : M.dim, w: f === 3 ? 1 : .75, end: .5, branches: f < 5 ? 2 : 1, blen: .28 });
  }
  if (f === 6 || f === 7) for (const s of [-1, 1]) bolt(g, R, V(s * 11, 42, 8), V(s * (17 - f), 47 + R() * 4, 8), { amp: .2, mat: f === 6 ? M.thin : M.dim, w: .6, branches: 0, step: 2.5 });
  if (f >= 4 && f <= 8) sparks(g, rng(5), 14 - f, f < 6 ? M.main : M.thin, (i, q) => { const a = q() * TAU, u = (f - 3) / 5, d = 12 + 28 * Math.sqrt(u) * (.5 + .5 * q()); return V(Math.cos(a) * d, 44 + Math.sin(a) * d * .55 - 26 * u * u, 8); });
}

// --- arc. Co dwie klatki nowy przebieg łuku; druga klatka pary = ten sam łuk przygaszony, z bez cienkiego echa.
function arc(g, f) {
  const k = f >> 1, a = V(-35, 0), b = V(35, 0), bow = [4, -3, 5, -4];
  const shape = (j) => rng(410 + j * 331);
  bolt(g, shape(k), a, b, { amp: .055, bow: bow[k], mat: M.main, w: f % 2 ? .55 : .72, branches: f % 2 ? 0 : 2, blen: .13, step: 5 + 2.5 * (k % 2) });
  const e = (k + 3) % 4;
  if (f % 2 === 0) bolt(g, shape(e + 9), a, b, { amp: .06, bow: -bow[k] * 1.2, mat: M.dim, w: .5, branches: 0, step: 8 });
}

// --- hit. Niewidoczna bryła stwora (walec) zasłania tylną część pętli prądu – łuki naprawdę go oplatają.
function hit(g, f) {
  const body = mesh(new THREE.CapsuleGeometry(15.5, 24, 8, 24), M.ghost, g, 250); body.scale.z = .7;
  const N = [1, 4, 4, 3, 3, 2, 1, 0][f], R = rng(90 + f * 131), mat = [M.thin, M.main, M.main, M.main, M.thin, M.thin, M.dim, M.dim][f];
  for (let i = 0; i < N; i++) {
    const y0 = [12, -3, -17, 22][i] + (R() - .5) * 4, tilt = (i % 2 ? -1 : 1) * (2 + R() * 5), a0 = .3 + R() * .5, pts = [], n = f > 4 ? 6 : 11;
    for (let j = 0; j <= n; j++) {
      const a = a0 + j / n * (f > 4 ? 1.1 : 2.1), y = y0 + Math.sin(a) * 2 + Math.cos(a) * tilt + (j % 2 ? 1 : -1) * (.6 + R() * 2.2);
      const cap = Math.sqrt(Math.max(.1, 1 - (Math.max(0, Math.abs(y) - 12) / 16) ** 2)), q = 17.5 * cap + R() * 1.5;
      pts.push(V(Math.cos(a) * q, y, Math.sin(a) * q * .75));
    }
    tube(g, pts, mat, f < 3 ? .8 : .62, .5);
  }
  if (f >= 1 && f <= 4) for (let i = 0; i < [0, 7, 6, 4, 3][f]; i++) {  // kolce prądu strzelają z sylwetki
    const a = (i + R() * .6) / [1, 7, 6, 4, 3][f] * TAU, c = Math.cos(a), s = Math.sin(a), l = [0, 8, 7, 6, 5][f];
    bolt(g, R, V(c * 16, s * 24, 6), V(c * (17 + l), s * (24 + l * .9), 6), { amp: .16, mat: f < 3 ? M.main : M.thin, w: .75, end: .45, branches: 0, step: 3 });
  }
  if (f >= 2) sparks(g, rng(31), 18 - f * 2, f < 5 ? M.main : M.thin, (i, q) => { const a = q() * TAU, u = (f - 1) / 6, k = .8 + .5 * q(); return V(Math.cos(a) * (12 + 9 * Math.sqrt(u)) * k, Math.sin(a) * 19 * k + 6 - 14 * u * u, 14); });
}

const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
  fragmentShader: 'uniform float p; uniform float m; void main(){ gl_FragColor = vec4(p, m, 0., 1.); }' });
window.shoot = (kind, f) => {
  part = 0;
  const g = new THREE.Group(); ({ cast, arc, hit })[kind](g, f);
  const [w, h, yaw, pitch, cy] = VIEW[kind], all = [], png = {};
  g.traverse((m) => { if (m.isMesh) all.push(m); });
  const cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 700);
  cam.position.set(0, cy + Math.sin(pitch) * 300, Math.cos(pitch) * 300); cam.lookAt(0, cy, 0);
  r.setSize(w * S, h * S);
  const pass = (name, mat, lights) => {
    const s = new THREE.Scene(); s.add(g, ...lights); for (const o of all) o.material = mat(o);
    r.render(s, cam); png[name] = r.domElement.toDataURL('image/png');
  };
  pass('id', (o) => idMat(o.userData.part, o.userData.mat), []);
  const key = new THREE.DirectionalLight(0xffffff, 2.2); key.position.set(-110, 190, 120); key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .4;
  Object.assign(key.shadow.camera, { left: -70, right: 70, top: 70, bottom: -70, near: 10, far: 500 });
  const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', () => white, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .75)]);
  return { png };
};
window.ready = true;
