// GŁUCHY DZWON – efekt Dzwonnicy Egzorcyzmów. 1 jednostka = 1 komórka (w pliku 2×2 px). Przebiegi: id (R część, G materiał, B głębokość), lit.
// cast – żelazny dzwon wyrasta z pułapki, bije raz i zamiera; wave – kręgi dźwięku po posadzce; hit – łuki ściskające głowę stwora.
import * as THREE from 'three';

const S = 6, TAU = Math.PI * 2;
const M = { iron: 1, bell: 2, steel: 3, sigil: 4, wave: 5, chip: 6, spark: 7 };
window.TAPES = { cast: 10, wave: 8, hit: 8 };
const VIEW = { cast: [96, 88, .16, .16], wave: [240, 120, 0, Math.PI / 6], hit: [56, 48, 0, .1] };   // komórki, obrót, pochylenie kamery
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;

let part = 0;
const next = () => (part += 1);
function mesh(g, mat, parent, p = next()) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat }; m.castShadow = m.receiveShadow = mat < 5;
  parent.add(m); return m;
}
const box = (w, h, d, x, y, z, mat, g, p) => { const m = mesh(new THREE.BoxGeometry(w, h, d), mat, g, p); m.position.set(x, y, z); return m; };
const hash = (n) => { const x = Math.sin(n * 127.1 + 11.7) * 43758.5453; return x - Math.floor(x); };

// Łuk o przekroju owalnym; wob(a) – odchylenie promienia; keep(i) – czy odcinek został (rozrywanie fali).
function arc(g, mat, { R, tube, a0 = 0, a1 = TAU, n = 96, wob = () => 0, keep = () => true, flat = 1, plane = 'xz', p = next() }) {
  const pos = [], idx = [], K = 10;
  const pt = (a, t, k) => {
    const q = R + wob(a) + Math.cos(t) * tube * k, h = Math.sin(t) * tube * k * flat;
    return plane === 'xz' ? [Math.cos(a) * q, h, Math.sin(a) * q] : [Math.cos(a) * q, Math.sin(a) * q, h];
  };
  for (let i = 0; i < n; i++) {
    if (!keep(i)) continue;
    const full = a1 - a0 > TAU - .01, end = (j) => (full ? 1 : Math.min(1, .25 + 2.6 * Math.min(j, n - j) / n));   // końce łuku się zwężają
    for (let j = 0; j < K; j++) {
      const [A, B] = [i, i + 1].map((s) => a0 + (a1 - a0) * s / n), [T, U] = [j, j + 1].map((s) => s / K * TAU), b = pos.length / 3;
      pos.push(...pt(A, T, end(i)), ...pt(B, T, end(i + 1)), ...pt(B, U, end(i + 1)), ...pt(A, U, end(i)));
      idx.push(b, b + 1, b + 2, b, b + 2, b + 3);
    }
  }
  if (!pos.length) return null;
  const q = new THREE.BufferGeometry();
  q.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); q.setIndex(idx); q.computeVertexNormals();
  return mesh(q, mat, g, p);
}

const PROF = [[-6, 0], [-6, 6], [-7.5, 9], [-11, 10.6], [-17, 11.6], [-24, 13], [-30, 15.4], [-34, 18.4], [-37, 20], [-39, 20], [-39, 17.5]];
const radius = (y) => {
  for (let i = 1; i < PROF.length; i++) if (y >= PROF[i][0] && PROF[i][0] !== PROF[i - 1][0]) {
    const [y0, r0] = PROF[i - 1], [y1, r1] = PROF[i]; return r0 + (r1 - r0) * (y - y0) / (y1 - y0);
  }
  return 20;
};
// Rozmach w lewo, przerzut, uderzenie w kl. 4, potem poza stoi (zamarł): drżą tylko łuki dźwięku.
const CAST = { k: [.5, .78, 1, 1, 1, 1, 1, 1, 1, 1], rot: [0, -.3, -.5, .08, .46, .46, .46, .46, .46, .46], clap: [0, .12, .1, -.5, .42, .3, .16, .1, .1, .1] };
function cast(g, f) {
  const o = new THREE.Group(); o.position.y = 22; o.scale.setScalar(CAST.k[f]); o.rotation.z = CAST.rot[f];
  if (f < 2) o.position.y -= [12, 5][f];
  g.add(o);
  box(18, 7, 11, 0, 0, 0, M.iron, o); box(3, 10, 12, -6, -2, 0, M.steel, o); box(3, 10, 12, 6, -2, 0, M.steel, o);
  mesh(new THREE.LatheGeometry(PROF.map(([y, q]) => new THREE.Vector2(q, y)).reverse(), 48), M.bell, o);
  for (const [y, w] of [[-10.5, .9], [-33.4, 1.1], [-37.5, 1.5]]) {
    const t = mesh(new THREE.TorusGeometry(radius(y) + .1, w, 8, 48), M.steel, o); t.rotation.x = Math.PI / 2; t.position.y = y;
  }
  const p = next(), on = (u, y) => { const q = radius(y) + .15, a = .17 + u / q; return new THREE.Vector3(Math.sin(a) * q, y, Math.cos(a) * q); };
  const line = (pts) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, .95, 6), M.sigil, o, p);
  const seg = (u0, y0, u1, y1) => line([0, .25, .5, .75, 1].map((t) => on(u0 + (u1 - u0) * t, y0 + (y1 - y0) * t)));
  seg(0, -14, 0, -31); seg(-5, -19.6, 5, -19.6);
  line([...Array(25).keys()].map((i) => { const a = i / 24 * TAU; return on(Math.cos(a) * 9, -22.4 + Math.sin(a) * 8.6); }));
  const c = new THREE.Group(); c.position.y = -8; c.rotation.z = CAST.clap[f]; o.add(c);
  const rod = mesh(new THREE.CylinderGeometry(1.7, 1.7, 36, 10), M.steel, c); rod.position.y = -18;
  mesh(new THREE.SphereGeometry(5, 16, 12), M.steel, c).position.y = -37;
  // łuki dźwięku po obu stronach kielicha
  const w = new THREE.Group(); w.position.set(9, -4, 22); g.add(w);
  const ringR = { 4: [27], 5: [26, 34], 6: [31, 38], 7: [37] }[f] || [];
  ringR.forEach((R, i) => { for (const s of [0, Math.PI]) {
    const h = (f === 4 ? .75 : .62) - i * .1;
    arc(w, M.wave, { R: s ? R + 2 : R + 1, tube: f === 7 ? .9 : 1.5 - i * .3, a0: s - h, a1: s + h, n: 28, plane: 'xy', keep: (j) => f < 7 || hash(j + 50 * s) > .35 });
  } });
  if (f === 4 || f === 5) for (let i = 0; i < 9; i++) {                 // iskry z miejsca uderzenia
    const a = -1.2 + i * .33, d = (f === 4 ? 5 : 12) + hash(i) * 5;
    box(1.2, 1.2, 1.2, 26 + Math.cos(a) * d * .8, -6 + Math.sin(a) * d - (f - 4) * 3, 24, M.spark, g, 200);
  }
}

const tri = (x) => Math.abs((x - Math.floor(x)) * 4 - 2) - 1;
// Dwie pary kręgów; czoło niesie zapis drgań (pakiety zębów na promieniu), z czasem się rwie.
function wave(g, f) {
  const front = [12, 32, 52, 69, 83, 95, 104, 111][f], age = f / 7;
  [[0, 1.25, 1], [9, .8, .75], [24, .95, .6], [31, .6, .35]].forEach(([lag, tube, amp], k) => {
    const R = front - lag; if (R < 7) return;
    const n = 288, tear = Math.max(0, age - .3 + k * .1) * 1.05;
    arc(g, M.wave, { R, tube: tube * (1 - age * .25), n, flat: 1.7,
      wob: (a) => amp * tri(a * 48 / TAU) * 4.2 * Math.max(0, Math.sin(a * 6 + k)) ** 2 * Math.min(1, R / 45),
      keep: (i) => hash(Math.floor(i / 12) + k * 71) * .75 + hash(Math.floor(i / 4) + k * 31 + 7) * .25 > tear });
  });
  for (let i = 0; i < 34; i++) {                                         // okruchy posadzki podbite przez czoło
    const life = age * 1.25 - hash(i + 300) * .55; if (life < .02 || life > .5) continue;
    const a = i / 34 * TAU + hash(i) * .2, R = 18 + front * (.62 + .2 * hash(i + 40)), u = life / .5, s = 1.5 + hash(i + 9);
    const b = box(s, s, s, Math.cos(a) * R, 11 * 4 * u * (1 - u) * (.5 + hash(i + 80)), Math.sin(a) * R, M.chip, g, 180);
    b.rotation.set(u * 5, i, u * 3);
  }
}

// Łuki nadlatują z boków, zwierają się przy głowie (kl. 2), dygoczą i pękają. Środek pusty – widać stwora.
function hit(g, f) {
  const x = [22, 18, 14, 16, 15, 16, 17, 18][f], jig = [0, 0, 0, 2, -2, 1, -1, 0][f], tear = [0, 0, 0, 0, .1, .3, .55, .82][f];
  for (const s of [-1, 1]) for (let k = 0; k < (f < 1 ? 1 : 2); k++) {
    const o = new THREE.Group(); o.position.set(s * (x - 13 + k * (f === 2 ? 4.5 : 6)), jig * s * (k ? -1 : 1) + 1, 0); g.add(o);
    const h = .74 - k * .16, c = s > 0 ? 0 : Math.PI;
    arc(o, M.wave, { R: 14, tube: (f === 2 ? 2 : 1.6) - k * .4 - tear * .5, a0: c - h, a1: c + h, n: 24, plane: 'xy', keep: (i) => hash(Math.floor(i / 3) + k * 13 + s * 29) >= tear });
  }
  if (f >= 2) for (let i = 0; i < 12; i++) {                             // pył strząśnięty ze stwora
    const u = (f - 2) / 5, a = i / 12 * TAU + hash(i) * .5, d = 7 + 13 * Math.sqrt(u + .05) * (.7 + .5 * hash(i + 5)), s = 2.1 - u * 1.1;
    if (u > .55 + hash(i + 60) * .5) continue;
    box(s, s, s, Math.cos(a) * d, Math.sin(a) * d * .8 - 11 * u * u + 1, 4, f === 2 ? M.spark : M.chip, g, 180).rotation.z = i + u * 3;
  }
}

const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { p: { value: p / 255 }, m: { value: m / 255 } },
  vertexShader: 'varying float z; void main(){ vec4 q = modelViewMatrix * vec4(position,1.); z = -q.z; gl_Position = projectionMatrix * q; }',
  fragmentShader: 'uniform float p; uniform float m; varying float z; void main(){ gl_FragColor = vec4(p, m, clamp((z - 172.5) / 255., 0., 1.), 1.); }' });
window.shoot = (kind, f) => {
  part = 0;
  const g = new THREE.Group(); ({ cast, wave, hit })[kind](g, f);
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
  const key = new THREE.DirectionalLight(0xffffff, 2.2); key.position.set(-110, 190, 120); key.castShadow = kind === 'cast';
  key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .6;
  Object.assign(key.shadow.camera, { left: -70, right: 70, top: 70, bottom: -70, near: 10, far: 500 });
  const white = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', () => white, [key, new THREE.HemisphereLight(0xffffff, 0x222222, .75)]);
  return { png };
};
window.ready = true;
