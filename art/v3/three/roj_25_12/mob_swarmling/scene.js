// Rój: trzy latające czorty w jednej klatce. 1 jednostka = 1 komórka (2 px grafiki), y w górę, dół klatki y = 0.
// Numer części w przebiegu id: część + 20 × numer czorta (pack.py: PARTS).
import * as THREE from 'three';
const N = 80, S = 8, TAU = Math.PI * 2;
export const P = { body: 1, head: 2, limb: 3, horn: 4, wing: 5, bone: 6, eye: 7, mouth: 8, teeth: 9, tail: 10, tip: 11, brass: 12, iron: 13, smoke: 14, belly: 15, ear: 16 };
let ROOT;
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const put = (g, geo, id, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(geo); m.userData.id = id; m.position.set(x, y, z); g.add(m); return m; };
const ball = (g, r, id, x, y, z, sx = 1, sy = 1, sz = 1) => { const m = put(g, new THREE.SphereGeometry(r, 20, 14), id, x, y, z); m.scale.set(sx, sy, sz); return m; };
function rod(g, a, b, r0, r1, id) {
  const d = b.clone().sub(a), m = put(g, new THREE.CylinderGeometry(r1, r0, d.length(), 10), id);
  m.position.copy(a).add(b).multiplyScalar(.5); m.quaternion.setFromUnitVectors(V(0, 1), d.normalize()); return m;
}
const curve = (g, pts, r0, r1, id, n = 12) => {            // zwężająca się krzywa z krótkich prętów
  const c = new THREE.CatmullRomCurve3(pts), q = c.getPoints(n);
  for (let i = 0; i < n; i++) { const a = r0 + (r1 - r0) * i / n, b = r0 + (r1 - r0) * (i + 1) / n; rod(g, q[i], q[i + 1], a, b, id); ball(g, b, id, q[i + 1].x, q[i + 1].y, q[i + 1].z); }
};

/** Skrzydło: błona z trzema palcami; flap – kąt uniesienia, side ±1. */
function wing(g, side, flap, o) {
  const w = new THREE.Group(); w.position.set(side * 3, 1.5, -2.6); g.add(w);
  w.rotation.set(0, side * .25, side * flap);
  const k = 1 + .12 * Math.cos(flap);
  const p = [[0, 1], [5, 6.5], [13.5 * k, 5], [11.2 * k, .6], [9.3, -4], [6.6, -1.6], [4, -4.6], [2.4, -2]].map(([x, y]) => new THREE.Vector2(side * x, y));
  put(w, new THREE.ExtrudeGeometry(new THREE.Shape(p), { depth: .5, bevelEnabled: false }), P.wing + o);
  const e = p[1];
  rod(w, V(0, 0, .4), V(e.x, e.y, .4), 1.1, .9, P.bone + o); rod(w, V(e.x, e.y, .4), V(p[2].x, p[2].y, .4), .9, .5, P.bone + o);
  rod(w, V(e.x, e.y, .4), V(p[4].x, p[4].y, .4), .6, .4, P.bone + o); rod(w, V(e.x, e.y, .4), V(p[6].x, p[6].y, .4), .6, .4, P.bone + o);
  ball(w, 1, P.horn + o, e.x, e.y + 1, .4, .7, 1.4, .7);
}

/** Czort k w stanie q: x, y, z – miejsce, yaw, lean – pochylenie w stronę lotu, flap, tail, legs, hurt. */
function imp(k, q) {
  const o = 20 * k, g = new THREE.Group(), sz = q.size;
  g.position.set(q.x - N / 2, q.y, q.z); g.rotation.set(0, q.yaw, -q.lean, 'ZYX'); g.scale.set(sz * q.sx, sz * q.sy, sz); ROOT.add(g);
  wing(g, -1, q.flap, o); wing(g, 1, q.flap, o);
  ball(g, 4, P.body + o, 0, -2.5, 0, .95, 1.2, .9); ball(g, 3, P.belly + o, 0, -3.2, 1.7, .9, 1.1, .8);
  ball(g, 6, P.head + o, 0, 5, 2, 1.08, .92, .95);
  for (const s of [-1, 1]) {
    curve(g, k === 1 ? [V(s * 3, 9, 2), V(s * 5.5, 12, 2), V(s * 4, 15.5, 2.5)] : k === 2 ? [V(s * 2, 9.5, 2), V(s * 2.6, 12.5, 3), V(s * 2, 14.5, 4.5)]
      : [V(s * 3.4, 8.6, 2), V(s * 7, 11, 1), V(s * 7.4, 15, 1.5)], 1.7, .45, P.horn + o, 8);
    const ear = put(g, new THREE.ConeGeometry(1.9, 6, 10), P.ear + o, s * 7.8, 5.6, .6); ear.rotation.z = -s * 1.25; ear.scale.z = .5;
    const er = q.hurt ? 1.9 : 1.65;
    ball(g, er, P.eye + o, s * 2.7, 5.4, 7, 1, q.hurt ? 1.15 : .95, .6);
    // rączki wyciągnięte ku ofierze, nóżki podkurczone
    const hx = s * (4.6 + (q.hurt ? 2.5 : 0)), hy = q.hurt ? 1.5 : -1.8 + (s * Math.sin(q.legs)) * .8, hz = q.hurt ? 2 : 5;
    rod(g, V(s * 3, -.6, .6), V(hx, hy, hz), 1.2, 1, P.limb + o); ball(g, 1.4, P.limb + o, hx, hy, hz);
    const lz = -1.5 - q.drag * 3 + s * Math.sin(q.legs) * 1.2, ly = -9.4 + q.drag * 1.4;
    rod(g, V(s * 1.9, -5.4, 0), V(s * 2.5, ly, lz), 1.5, 1, P.limb + o); ball(g, 1.4, P.horn + o, s * 2.5, ly - .4, lz + .7, .9, .7, 1.4);
  }
  // pysk
  if (q.hurt) ball(g, 1.7, P.mouth + o, 0, 1.7, 7, 1, 1.1, .5);
  else { ball(g, 3.3, P.mouth + o, 0, 2.3, 5.5, 1.05, .55, .75); for (const x of [-2.1, 0, 2.1]) { const t = put(g, new THREE.ConeGeometry(.85, 2, 6), P.teeth + o, x, 2.8, 8 - Math.abs(x) * .3); t.rotation.x = Math.PI; } }
  // ogon z grotem
  const a = q.tail, e = V(-5 + Math.sin(a) * 1.5, -9 + Math.cos(a) * 1.8, -9);
  curve(g, [V(0, -5, -2), V(-1, -9.5, -5), V(-3.5 + Math.sin(a + 1), -11, -7.5), e], 1, .6, P.tail + o, 10);
  const t = put(g, new THREE.ConeGeometry(1.9, 3.6, 4), P.tip + o, e.x - .6, e.y + 1.6, e.z); t.rotation.z = .4 + Math.sin(a) * .3;
  // rekwizyty: mosiężny klucz z biura, zerwana obręcz z łańcuchem, obroża z dzwonkiem
  if (k === 0) { rod(g, V(5.4, -7.5, 5.6), V(5.4, -.5, 6.4), .8, .8, P.brass); const r = put(g, new THREE.TorusGeometry(1.9, .8, 8, 16), P.brass, 5.4, -9, 5.4); r.rotation.y = -.5; put(g, new THREE.BoxGeometry(2.6, 1, 1), P.brass, 6.9, -.8, 6.4); put(g, new THREE.BoxGeometry(2, 1, 1), P.brass, 6.7, -2.8, 6.2); }
  if (k === 1) { const y = -8 + q.drag; const r = put(g, new THREE.TorusGeometry(1.8, .8, 8, 16), P.iron + o, -2.4, y, -.8 - q.drag * 2); r.rotation.x = 1.5; for (let i = 0; i < 3; i++) ball(g, .95, P.iron + o, -2.8 - i * .9 - Math.sin(a) * i * .5, y - 2 - i * 1.9, -1 - q.drag * (2 + i)); }
  if (k === 2) { const r = put(g, new THREE.TorusGeometry(3, .9, 8, 20), P.brass + o, 0, -.2, .8); r.rotation.x = 1.45; ball(g, 1.6, P.brass + o, 0, -1.6, 4.4); }
}
/** Obłok po czorcie: t 0..1. */
function puff(k, x, y, z, t) {
  let s = 91 + k * 37; const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647); for (let i = 0; i < 4; i++) rnd();
  for (let i = 0; i < 16; i++) {
    const a = i / 16 * TAU + rnd() * .5, d = (3 + rnd() * 5) * (.5 + t * 1.25), up = t * (6 + rnd() * 12), r = (1.8 + rnd() * 3) * (t < .35 ? .7 + t * 1.3 : Math.max(.18, 1.35 - t * 1.05));
    const m = put(ROOT, new THREE.SphereGeometry(r, 16, 12), P.smoke + 20 * k, x - N / 2 + Math.cos(a) * d, y + Math.sin(a) * d * .8 + up, z + 6 + rnd() * 4); m.scale.set(1 + rnd() * .3, 1 + t * .9, 1);
  }
}

// Miejsca czortów (komórki): 0 – przodem, najbliżej; 1 – z tyłu nisko; 2 – górą.
const HOME = [{ x: 53, y: 20, z: 30, size: 1.12, yaw: .52 }, { x: 25, y: 33, z: 0, size: 1.04, yaw: .6 }, { x: 48, y: 53, z: -30, size: .96, yaw: .46 }];
const each = (f) => HOME.map((h, k) => ({ ...h, sx: 1, sy: 1, lean: .08, flap: .35, tail: 0, legs: 0, drag: 0, hurt: 0, gone: 0, puff: -1, flash: 0, ...f(h, k) }));
const IDLE = [...Array(6).keys()].map((i) => each((h, k) => { const a = (i + k * 2) / 6 * TAU; return { flap: .35 + .55 * Math.cos(a), y: h.y - 1.3 * Math.sin(a - .4), tail: a, legs: a }; }));
// lot: dwa machnięcia na pętlę, każdy krąży po małej elipsie w roju
const WALK = [...Array(8).keys()].map((i) => each((h, k) => { const a = i / 8 * TAU + k * TAU / 3, b = (i + k) / 4 * TAU; return { flap: .3 + .75 * Math.cos(b), x: h.x + 3 * Math.cos(a) + 1, y: h.y + 3 * Math.sin(a) - 1.1 * Math.sin(b), lean: .34 + .08 * Math.sin(a), tail: a * 1, legs: a, drag: 1, yaw: h.yaw + .15 }; }));
const away = [[-3, -1], [-4, 1], [-2, 4]];
const HIT = [[.55, 1, 1], [1, .7, 1], [.6, 0, 0], [.2, 0, 0]].map(([m, fl, hurt], i) => each((h, k) => ({ x: h.x + away[k][0] * 1.2 * m, y: h.y + away[k][1] * m, lean: .08 - .5 * m, flap: [1.1, .9, -.1, .55][i] - k * .08, hurt, flash: i ? 0 : 1, sx: i ? 1 : 1.1, sy: i ? 1 : .9, tail: 1 + i, drag: -.4 * m })));
// rozpad: czorty pękają po kolei (2, 1, 0) co klatkę
const DIE = [...Array(8).keys()].map((i) => each((h, k) => { const t0 = 1 + (2 - k), t = i - t0, m = Math.min(1, .55 + i * .15);
  return { x: h.x + away[k][0] * 1.2 * m, y: h.y + away[k][1] * m - Math.max(0, t) * .5, lean: .08 - .5 * m, flap: [1.1, .9, 1.15, .8, 1.1][Math.min(i, 4)], hurt: 1, flash: i ? 0 : 1, tail: 1 + i,
    gone: t < 0 ? 0 : [.42, .8, 1][Math.min(t, 2)], puff: t < 0 ? -1 : Math.min(1, .08 + t * (k === 0 ? .22 : k === 1 ? .24 : .22)) }; }));
const STATES = [...IDLE, ...WALK, ...HIT, ...DIE];
const R0 = 0;

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.shadowMap.enabled = false; r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 500);
cam.position.set(R0, N / 2, 200); cam.lookAt(R0, N / 2, 0);
const flat = (fs, u = {}) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: u,
  vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
  fragmentShader: `varying vec3 n; varying float z; uniform float id; void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k; ${fs} }` });
window.api = { frames: STATES.length, data: () => STATES, render(f) {
  ROOT = new THREE.Group();
  STATES[f].forEach((q, k) => { if (q.gone < 1) imp(k, q); if (q.puff >= 0 && q.puff < 1) puff(k, q.x, q.y, q.z, q.puff); });
  const sc = new THREE.Scene(); sc.add(ROOT);
  const out = {}, all = []; ROOT.traverse((m) => m.isMesh && all.push(m));
  const pass = (name, mk) => { for (const m of all) m.material = mk(m.userData.id); r.render(sc, cam); out[name] = r.domElement.toDataURL('image/png'); };
  pass('id', (id) => flat('gl_FragColor = vec4(id, clamp((z + 260.) / 120., 0., 1.), 0., 1.);', { id: { value: id / 255 } }));
  pass('nrm', () => flat('gl_FragColor = vec4(k * .5 + .5, 1.);'));
  return out;
} };
