// Pompa Solna v2 – uproszczona pod 120 px (stany klatek: IDLE, WORK). 1 jednostka = 1 komórka (2 px grafiki), y w górę, posadzka y = 0. Przebiegi: id, nrm, z, lit.
import * as THREE from 'three';
const N = 120, S = 8, TILT = 0.2;
// Numery części: pack.py przypisuje im materiał (PARTS).
export const P = { stone: 1, stoneTop: 2, iron: 4, tank: 5, dome: 6, band: 7, cross: 8, pipe: 9, flange: 10, brass: 11, gear: 12, hub: 13,
  glow: 14, frame: 15, cloth: 16, enamel: 17, salt: 18, stream: 19, dial: 20, needle: 21, zone: 22, rod: 23, cap: 24, steam: 25, well: 26 };
let G;
const add = (g, id, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(g); m.userData.id = id; m.position.set(x, y, z); G.add(m); return m; };
const box = (x0, y0, x1, y1, z0, z1, id) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), id, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const cyl = (x, y0, y1, r0, r1, id, z = 0, n = 40) => add(new THREE.CylinderGeometry(r1, r0, y1 - y0, n), id, x, (y0 + y1) / 2, z);
const V = (a) => new THREE.Vector3(...a);
function beam(a, b, r, id, n = 14) {                       // walec między dwoma punktami
  const p = V(a), q = V(b), d = q.clone().sub(p);
  const m = add(new THREE.CylinderGeometry(r, r, d.length(), n), id);
  m.position.copy(p).add(q).multiplyScalar(.5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  return m;
}
/** Rura o kolankach zaokrąglonych promieniem k. */
function pipe(pts, r, k, id) {
  const path = new THREE.CurvePath(), v = pts.map(V);
  let from = v[0];
  for (let i = 1; i < v.length - 1; i++) {
    const a = v[i].clone().add(v[i - 1].clone().sub(v[i]).setLength(k)), b = v[i].clone().add(v[i + 1].clone().sub(v[i]).setLength(k));
    path.add(new THREE.LineCurve3(from, a)); path.add(new THREE.QuadraticBezierCurve3(a, v[i], b)); from = b;
  }
  path.add(new THREE.LineCurve3(from, v[v.length - 1]));
  add(new THREE.TubeGeometry(path, 160, r, 20), id);
}
/** Wycinek płaszcza zbiornika (naklejka na walcu). */
const shell = (x, z, r, y0, y1, a0, a1, id) => add(new THREE.CylinderGeometry(r, r, y1 - y0, 20, 1, true, a0, a1 - a0), id, x, (y0 + y1) / 2, z);
const rng = (s) => () => ((s = (s * 16807) % 2147483647) / 2147483647);

// Stan klatki: turn – obrót zębatki (stopnie), lift – uniesienie tłoka, gauge – wskazówka, ph/amp – proporzec,
// w – promień strumienia, jet – strumień pod ciśnieniem, pile/pr – kopczyk, t – czas odprysków, puff – wiek pary spod tłoka.
const REST = { turn: 0, lift: 6, gauge: .9, ph: 0, amp: 0, w: 2.6, wob: 0, jet: 0, pile: 11, pr: 14, t: -1, puff: -1 };
const TAU = Math.PI * 2;
const IDLE = [0, 1, 2, 3, 4, 5].map((k) => ({ ph: k / 6 * TAU, amp: 1.5, wob: k / 6 * TAU, gauge: .9 - [0, .06, .2, .3, .2, .06][k] }));
// Zębatka: 8 zębów (45°), 4 szprychy (90°) → pętla = 90°, każdy krok < pół zęba (22,5°), więc oko nie widzi cofania.
const WORK = [
  { },
  { turn: 5, lift: 8, gauge: .6, w: 2.3 },
  { turn: 13, lift: 10.5, gauge: .15, w: 1.9, pile: 10.5 },
  { turn: 27, lift: 4, gauge: -.45, w: 4.6, jet: 1, pile: 10 },
  { turn: 45, lift: -1.5, gauge: -1.2, w: 6, jet: 2, pile: 12, pr: 15.5, t: .55, puff: 0 },
  { turn: 62, lift: -1.5, gauge: -1, w: 5.4, jet: 2, pile: 15, pr: 16, t: 1.4, puff: 1 },
  { turn: 76, lift: 1.5, gauge: -.35, w: 4, jet: 1, pile: 15, pr: 15.5, t: 2.3, puff: 2 },
  { turn: 85, lift: 4.5, gauge: .4, w: 3, pile: 13, pr: 15 },
].map((q, k) => ({ ph: k / 8 * TAU, amp: 2.2, wob: k / 4 * TAU, ...q }));
const STATES = [...IDLE, ...WORK].map((q) => ({ ...REST, ...q }));

function gearShape(n, r0, r1, rh, hub) {                   // koło zębate o n tępych zębach i 4 oknach
  const pt = (a, r) => new THREE.Vector2(Math.cos(a) * r, Math.sin(a) * r), pts = [], st = TAU / n;
  for (let i = 0; i < n; i++) { const a = i * st; for (const [d, r] of [[-.29, r0], [-.22, r1], [.22, r1], [.29, r0], [.5, r0]]) pts.push(pt(a + d * st, r)); }
  const sh = new THREE.Shape(pts);
  for (let i = 0; i < 4; i++) {
    const a = i * TAU / 4, e = 2 / rh, f = 2 / hub, h = [];
    for (let k = 0; k <= 8; k++) h.push(pt(a + e + (TAU / 4 - 2 * e) * k / 8, rh));
    for (let k = 4; k >= 0; k--) h.push(pt(a + f + (TAU / 4 - 2 * f) * k / 4, hub));
    sh.holes.push(new THREE.Path(h));
  }
  return sh;
}

function build(p) {
  G = new THREE.Group();
  // Podest: wielkie bloki i jedna gruba płyta, z lewej jeden stopień
  box(-46, 0, 42, 14, -20, 13, P.stone); box(-49, 14, 44, 19, -22, 16, P.stoneTop); box(-54, 0, -45, 8, -14, 12, P.stoneTop);
  // Zbiornik
  const X = 8, R = 21, B = 19;
  cyl(X, B, B + 13, R - 2, R - 2, P.iron); cyl(X, 31, 75, R, R, P.tank);
  for (const [y, h] of [[31, 4.5], [70, 5.5]]) cyl(X, y, y + h, R + 2, R + 2, P.band);
  add(new THREE.LatheGeometry([[R + .5, 0], [R - 2, 5], [R - 6, 9], [R - 12, 12], [0, 13]].map(([r, y]) => new THREE.Vector2(r, y)), 40), P.dome, X, 75, 0);
  cyl(X, 85, 90, 8.5, 7.5, P.brass);
  // Tłok: główny ruchomy element, czerwony emaliowany łeb
  const cy = 90.5 + p.lift;
  cyl(X, 86, cy, 4.2, 4.2, P.rod); cyl(X, cy, cy + 5, 12.5, 12.5, P.cap); cyl(X, cy + 5, cy + 7, 5, 4.5, P.rod);
  if (p.puff >= 0) for (const s of [-1, 1]) for (let i = 0; i < 3; i++) {   // para spod tłoka: dwa obłoczki
    const u = p.puff, rr = [3.4, 4.2, 3.4, 2][u] * (1 - i * .16);
    add(new THREE.SphereGeometry(rr, 12, 8), P.steam, X + s * (12 + u * 3 + i * 3.6), 88 + u * 3.5 + (i % 2 ? 2 : 0), 6);
  }
  // Emaliowana tablica firmowa z krzyżem
  const c = -.12;
  for (let i = 0; i < 26; i++) {                           // tarcza herbowa: dół zwęża się w ostrze
    const y = 39 + i * 1.2, k = Math.min(1, Math.sqrt(Math.max(0, (i + .6) / 11))), hw = .62 * k;
    shell(X, 0, R + .5, y, y + 1.2, c - hw, c + hw, P.frame);
    if (i > 1 && i < 25 && hw > .1) shell(X, 0, R + 1, y, y + 1.2, c - hw + .085, c + hw - .085, P.enamel);
  }
  shell(X, 0, R + 1.5, 44.5, 66.5, c - .085, c + .085, P.cross); shell(X, 0, R + 1.5, 57, 60.7, c - .31, c + .31, P.cross);
  // Gruba rura wylotowa
  const px = -33, pz = 6;
  pipe([[X - R + 3, 66, pz], [px, 66, pz], [px, 50, pz]], 5.8, 10, P.pipe);
  beam([X - R - 4, 66, pz], [X - R + 2, 66, pz], 8.2, P.flange, 24);
  cyl(px, 46, 54, 8.6, 7, P.brass, pz); cyl(px, 45.6, 46, 6.8, 6.8, P.needle, pz);
  // Manometr
  const dx = -13, dy = 33, dz = 22, na = p.gauge;
  beam([dx, 17, 13], [dx, dy, 15], 2.4, P.pipe);
  beam([dx, dy, 14], [dx, dy, dz], 10.6, P.brass, 32); beam([dx, dy, dz - 1], [dx, dy, dz + .6], 8.4, P.dial, 32);
  const zr = add(new THREE.RingGeometry(5, 8.4, 16, 1, -.35, 1.25), P.zone, dx, dy, dz + .9); zr.rotation.z = 0;
  beam([dx + Math.sin(na) * 2, dy - Math.cos(na) * 2, dz + 2], [dx - Math.sin(na) * 7, dy + Math.cos(na) * 7, dz + 2], 1.05, P.needle, 6);
  // Okienko paleniska
  box(3, 19.5, 19, 33, 20, 25.5, P.frame); box(5.6, 21.6, 16.4, 30.6, 25, 26.2, P.glow);
  // Zębatka napędu (znak rodziny mechanicznej) na ciemnej tarczy
  const wx = 36, wy = 16.5, wz = 22;
  beam([wx, wy, 12], [wx, wy, wz - 3], 11.4, P.well, 32);
  const gm = add(new THREE.ExtrudeGeometry(gearShape(8, 12, 15.6, 8.6, 4.4), { depth: 3.5, bevelEnabled: false, curveSegments: 1 }), P.gear, wx, wy, wz);
  gm.rotation.z = -p.turn / 180 * Math.PI;
  beam([wx, wy, wz], [wx, wy, wz + 6], 3, P.hub, 20);
  // Maszt i proporzec
  cyl(35, 19, 86, 2.6, 2.6, P.iron, -10); beam([26, 85, -10], [54, 85, -10], 2.3, P.iron); add(new THREE.SphereGeometry(3.2, 10, 8), P.brass, 54, 85, -10);
  const sway = (x, y) => { const u = Math.max(0, (82 - y) / 38); return p.amp * u * (Math.sin(p.ph - u * 1.8) - Math.sin(-u * 1.8)); };
  const L = [], Rr = []; for (let y = 84; y >= 48; y -= 4) { L.push([38, y]); Rr.unshift([52, y]); }
  const sh = new THREE.Shape([...L, [38, 42], [45, 50], [52, 42], ...Rr].map(([x, y]) => new THREE.Vector2(x + sway(x, y), y)));
  add(new THREE.ExtrudeGeometry(sh, { depth: 1, bevelEnabled: false }), P.cloth, 0, 0, -7);
  // Sól: strumień i kopczyk
  const top = 46, ph = p.pile, pr = p.pr;
  const prof = []; for (let i = 0; i <= 14; i++) { const t = i / 14; prof.push(new THREE.Vector2(pr * t + .01, ph * Math.pow(1 - t, 1.25))); }
  const pg = new THREE.LatheGeometry(prof, 48), pa = pg.attributes.position;
  for (let i = 0; i < pa.count; i++) { const a = Math.atan2(pa.getZ(i), pa.getX(i)); const k = 1 + .06 * Math.sin(a * 5 + pa.getY(i)); pa.setX(i, pa.getX(i) * k); pa.setZ(i, pa.getZ(i) * k); }
  pg.computeVertexNormals(); add(pg, P.salt, px, B, pz);
  const w = p.w, end = B + ph - 3, st = [];
  for (let i = 0; i <= 12; i++) {
    const t = i / 12, q = p.jet ? w * (.86 + .42 * t * t) : w * (1 - .2 * Math.sin(t * Math.PI)) + .3 * Math.sin(i * 2.2 - p.wob) + t * .9;
    st.push(new THREE.Vector2(Math.max(.05, q), top - t * (top - end)));
  }
  add(new THREE.LatheGeometry(st, 24), P.stream, px, 0, pz);
  if (p.t >= 0) {                                          // odpryski: nieliczne, ale grube bryłki rzucone ukośnie
    const q = rng(411);
    for (let i = 0; i < 12; i++) {
      const side = i % 2 ? 1 : -1, vx = side * (2.5 + q() * 4.5), vy = 9 + q() * 9, s = i % 3 ? 2.2 : 3;
      const x = px + side * 6 + vx * p.t, y = 22 + vy * p.t - 4.6 * p.t * p.t;
      if (y > 20.5 && x > -56 && x < -14) add(new THREE.BoxGeometry(s, s, s), P.salt, x, y, pz + 9);
    }
    if (p.t < 1) for (const [u, h, r] of [[-1, 11, 3.6], [-.5, 19, 4], [.5, 18, 4], [1, 11, 3.6]]) {
      const a = V([px + u * 8, 20, pz + 8]), e = V([px + u * 17, 20 + h, pz + 8]);
      const m = add(new THREE.CylinderGeometry(.5, r, e.distanceTo(a), 8), P.salt);
      m.position.copy(a).add(e).multiplyScalar(.5); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), e.sub(a).normalize());
    }
  }
}

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 500);
const C = new THREE.Vector3(1, 55.5, 0);
cam.position.set(C.x, C.y + 200 * Math.sin(TILT), 200 * Math.cos(TILT)); cam.lookAt(C);
const flat = (fs, u = {}) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: u,
  vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
  fragmentShader: `varying vec3 n; varying float z; uniform float id; void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k; ${fs} }` });

window.api = { frames: STATES.length, render(f) {
  build(STATES[f]);
  const sc = new THREE.Scene(); sc.add(G);
  const key = new THREE.DirectionalLight(0xffffff, 2.5); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.002; key.shadow.normalBias = .5;
  Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 10, far: 400 });
  sc.add(key, key.target, new THREE.HemisphereLight(0xffffff, 0x222222, .75));
  const out = {}, all = G.children;
  const pass = (name, mk) => { for (const m of all) { m.material = mk(m.userData.id); m.castShadow = m.receiveShadow = true; } r.render(sc, cam); out[name] = r.domElement.toDataURL('image/png'); };
  pass('id', (id) => flat('gl_FragColor = vec4(id, clamp((z + 260.) / 120., 0., 1.), 0., 1.);', { id: { value: id / 255 } }));
  pass('nrm', () => flat('gl_FragColor = vec4(k * .5 + .5, 1.);'));
  const w = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', () => w);
  return out;
} };
