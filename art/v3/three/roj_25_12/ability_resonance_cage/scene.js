// CELA DUCHÓW (Klatka Rezonansu). 1 jednostka = 1 komórka (2 px pliku), y w górę, rzut równoległy z pochyleniem pułapki (.2).
// Jeden przebieg: R = materiał/255, G = światło z lewej-góry, B = głębokość do kamery.
import * as THREE from 'three';

const S = 6, PITCH = 0.2, L = new THREE.Vector3(-.55, .66, .51).normalize();
export const M = { steel: 10, dark: 20, roof: 90, inner: 30, ghost: 40, eye: 50, smoke: 60, spark: 70, lock: 80 };
const mats = {};
const mat = (k) => mats[k] ??= new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { id: { value: M[k] / 255 }, l: { value: L } },
  vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position, 1.); z = p.z + 200.; gl_Position = projectionMatrix * p; }',
  fragmentShader: `uniform float id; uniform vec3 l; varying vec3 n; varying float z;
    void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k; gl_FragColor = vec4(id, clamp(dot(k, l) * .5 + .5, 0., 1.), z / 160. + .5, 1.); }`,
});
const mesh = (g, k) => new THREE.Mesh(g, mat(k));
const at = (m, x, y, z = 0) => { m.position.set(x, y, z); return m; };
const box = (x, y, z, w, h, d, k) => at(mesh(new THREE.BoxGeometry(w, h, d), k), x, y, z);
const ball = (x, y, z, r, k) => at(mesh(new THREE.SphereGeometry(r, 18, 12), k), x, y, z);
const lathe = (prof, k, seg = 12) => mesh(new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, y)), seg), k);
const tube = (pts, r, k) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p))), 20, r, 8), k);
const rnd = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
const lerp = (a, b, t) => a + (b - a) * t;

// --- cela: środek w (0,0,0), promień R, pręty od -H do H ---------------------------------------------------------
const R = 14, H = 14;
/** door: kąt otwarcia skrzydeł (rad), bulge: [strona, siła] – pręty wygięte uderzeniem, lock: 1 = kłódka wisi */
function cage({ door = 0, bulge = [0, 0], lock = 1 }) {
  const g = new THREE.Group();
  g.add(lathe([[H + .6, 0], [H + .6, R + 1.6], [H + 2.6, R + 1.6], [H + 2.6, 0]], 'steel', 40));
  g.add(lathe([[H + 2.4, R + .4], [H + 5, R - 3], [H + 7.6, 6], [H + 8.6, 2.6], [H + 10.4, 2.6], [H + 11, 0]], 'roof', 40));
  for (let k = 0; k < 8; k++) { const a = (k + .5) * Math.PI / 4, q = (r) => [Math.sin(a) * r, Math.cos(a) * r]; g.add(tube([[R + .8, H + 2.6], [R - 2.6, H + 5.2], [6.4, H + 7.8], [2.8, H + 8.8]].map(([r, y]) => [q(r)[0], y, q(r)[1]]), .8, 'dark')); }
  g.add(lathe([[-H - .6, 0], [-H - .6, R + 1.6], [-H - 2.8, R + 1.6], [-H - 2.8, R - 1], [-H - 5, 7], [-H - 6, 0]], 'steel', 40));
  g.add(at(mesh(new THREE.TorusGeometry(1.8, .7, 8, 20), 'steel'), 0, H + 12, 0));
  // tył: ciemnozielone wnętrze zasłania latarnię pułapki
  g.add(mesh(new THREE.CylinderGeometry(R - 1, R - 1, 2 * H + 2, 40, 1, true, Math.PI / 2, Math.PI), 'inner'));
  for (const s of [-1, 1]) {
    const wing = new THREE.Group(); wing.position.x = s * R; wing.rotation.y = s * door;
    const P = (a) => [s * R * Math.cos(a) - s * R, R * Math.sin(a)];
    for (let k = 0; k < 3; k++) {
      const a = [0, .68, 1.2][k], [x, z] = P(a), b = s === bulge[0] ? bulge[1] * [1, .7, .15][k] : 0;
      wing.add(tube([[x, -H - 1, z], [x + s * b * .7, -H * .45, z], [x + s * b, 0, z], [x + s * b * .7, H * .45, z], [x, H + 1, z]], k ? .8 : 1, k ? 'steel' : 'dark'));
    }
    for (const y of [-H + .4, H - .4]) wing.add(tube([0, .3, .6, .9, 1.2, 1.5].map((a) => { const [x, z] = P(a); return [x, y, z]; }), .8, 'steel'));
    g.add(wing);
  }
  if (lock) { g.add(box(0, -H - .6, R + 3, 4.6, 4.2, 2, 'lock')); g.add(at(mesh(new THREE.TorusGeometry(1.5, .6, 8, 16, Math.PI), 'dark'), 0, 1.6 - H, R + 3)); g.add(box(0, -H - .8, R + 4.4, 1.1, 1.6, .4, 'eye')); }
  return g;
}

// --- więzień: rogata sylwetka z dymu ------------------------------------------------------------------------------
function ghost({ x, y, tilt = 0, k = 1, arms = 0, wag = 0, z = 0 }) {
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.z = tilt; g.scale.setScalar(k);
  g.add(at(mesh(new THREE.SphereGeometry(4.1, 18, 12), 'ghost'), 0, 4.6));
  const t = mesh(new THREE.SphereGeometry(4, 18, 12), 'ghost'); t.scale.set(1, 1.25, .8); g.add(at(t, 0, -1.6));
  g.add(tube([[0, -5, 0], [wag * .5, -8, 0], [wag, -11, 0]], 1.5, 'ghost'));
  for (const s of [-1, 1]) {
    g.add(tube([[s * 2.8, 7, 0], [s * 5, 8.2, 0], [s * 5.2, 11.4, 0]], 1.05, 'ghost'));
    const f = s * arms > 0 ? 1 : 0;                                        // ręka od strony uderzenia sięga prętów
    g.add(tube([[s * 3, 1, 1], [s * (f ? 5.6 : 5.4), f ? 2.2 : -1.5, 2], [s * (f ? 7.8 : 4.6), f ? 4 : -4.6, 3]], 1.15, 'ghost'));
    g.add(box(s * 1.8, 4.7, 4.4, 1.5, 2, .6, 'eye'));
  }
  g.add(box(0, 1.9, 4.4, 2, 1.2, .6, 'eye'));
  return g;
}

/** kłąb: n bryłek; f(i, r1, r2, r3) → [x, y, z, promień] */
function smoke(n, f) { const g = new THREE.Group(); for (let i = 0; i < n; i++) { const [x, y, z, r] = f(i, rnd(i), rnd(i + 50), rnd(i + 90)); if (r > .55) g.add(ball(x, y, z, r, 'smoke')); } return g; }
/** duszek-kula z oczami (koniec wciągania, smuga) */
function wisp(k, t, face = 1) {
  const g = new THREE.Group();
  g.add(ball(0, 0, 0, 6 * k, 'smoke'));
  for (let i = 0; i < 7; i++) { const a = i * .9 + t * 2 * Math.PI, d = (5.4 + 1.6 * Math.sin(t * 2 * Math.PI + i * 2.1)) * k; g.add(ball(Math.cos(a) * d, Math.sin(a) * d * .9, 1, (2 + rnd(i) * 1.4) * k, 'smoke')); }
  if (face) for (const s of [-1, 1]) g.add(box(s * 2.4 * k, .8 * k, 9, 1.9 * k, 2.8 * k, .5, 'eye'));
  return g;
}
const sparks = (x, y, n, d, seed) => { const g = new THREE.Group(); for (let i = 0; i < n; i++) { const a = (i / n) * 2 * Math.PI + rnd(seed + i), q = d * (.6 + .6 * rnd(seed + i + 9)); g.add(box(x + Math.cos(a) * q, y + Math.sin(a) * q, 26, 1.3, 1.3, 1, 'spark')); } return g; };

const TAPES = {
  // klatka 0 = więzień kulący się na środku; uderza w prawo (2), odbija się, uderza w lewo (7)
  cell: { w: 56, h: 72, c: [0, 1], n: 10, draw: (i) => {
    const p = [[0, -1, 0, 0, 0], [3, 0, -.18, 1, 1], [5.6, 1, -.34, 1, 1], [3.4, .4, -.1, 0, 0], [1, -.6, .06, 0, 0],
      [-1, -1, 0, 0, 0], [-3, 0, .18, -1, 0], [-5.6, 1, .34, -1, 0], [-3.4, .4, .1, 0, 0], [-1, -.6, -.06, 0, 0]][i];
    const hit = i === 2 ? 1 : i === 7 ? -1 : 0, g = new THREE.Group();
    g.add(cage({ bulge: hit ? [hit, 2.4] : i === 3 ? [1, 1] : i === 8 ? [-1, 1] : [0, 0] }));
    g.add(ghost({ k: 1.12, x: p[0], y: p[1], tilt: p[2], arms: p[3], wag: -p[0] * .7 }));
    if (hit) g.add(sparks(hit * 18.5, 3, 5, 3, 3));
    return g; } },
  // 0 zamknięta · 1 kłódka pęka · 2 drzwi odskakują · 3–4 stwór wypada w dymie · 5 dym kryje celę · 6–9 dym się rozwiewa
  open: { w: 96, h: 88, c: [0, 1 + 3 / Math.cos(PITCH)], n: 10, draw: (i) => {
    const g = new THREE.Group();
    if (i < 6) g.add(cage({ door: [0, .25, 1.5, 2.1, 1.9, 2][i], lock: i < 1 }));
    if (i < 4) g.add(ghost({ x: 0, y: [-1, -1, 0, 3][i], k: [1.12, 1.16, 1.3, 1.5][i], z: [0, 0, 8, 16][i], arms: 0 }));
    if (i === 1) g.add(sparks(0, -11, 8, 5, 5)); if (i === 2) g.add(sparks(0, -11, 9, 10, 5)); if (i === 3) g.add(sparks(0, -11, 9, 17, 5));
    const grow = [0, 0, .34, .62, .86, 1, 1.12, 1.2, 1.28, 1.34][i], rr = [0, 0, .5, .85, 1.1, 1.2, 1.2, 1.15, 1.1, 1.05][i], up = Math.max(0, i - 4) * 2.2;
    if (i > 1) g.add(smoke(44, (k, a, b, c) => {
      const an = k * 2.399, d = Math.sqrt((k + .5) / 44) * 27 * grow, front = i < 4 ? -1 : 1;
      let y = Math.sin(an) * d * .85 + up * (.5 + a); if (i < 4) y -= 9 * (1 - grow);
      return [Math.cos(an) * d * 1.15, y, front * 24 + c * 8 - (front < 0 ? 0 : d * .4), (4.5 + 4 * a) * rr]; }));
    return g; } },
  // przy stworze (stopy = y 0): dym wspina się (0–2), kryje (3), zwija się w kulę z oczami na piersi (4–7). Wstecz = powrót.
  grab: { w: 84, h: 88, c: [0, 32], n: 9, draw: (i) => {
    const g = new THREE.Group();
    const top = [14, 34, 54, 62, 62, 60, 0, 0, 0][i], rr = [.62, .85, 1, 1.12, .95, .8, 0, 0, 0][i], pull = [0, 0, 0, 0, .34, .66, 1, 1, 1][i];
    if (pull < 1) g.add(smoke(90, (k, a, b, c) => {
      const u = (k + .5) / 90, y0 = 5 + u * 58; if (y0 > top) return [0, 0, 0, 0];
      const an = k * 2.399 + i * .5, w = (22 + 4 * Math.sin(u * 7 + i * .6)) * (u > .55 ? 1 - (u - .55) * 1.25 : 1) * Math.sqrt(a);
      return [lerp(Math.cos(an) * w, 0, pull), lerp(y0, 34, pull), Math.sin(an) * w * .6 + 6, (5 + 4 * b) * rr]; }));
    if (i >= 5) { const w = wisp([0, 0, 0, 0, 0, 1.75, 1.7, 1.25, .9][i], i / 9, i < 8); w.position.set(0, 34, 18); g.add(w); }
    if (i >= 6) g.add(sparks(0, 34, 8, [0, 0, 0, 0, 0, 0, 21, 15, 9][i], 7));
    return g; } },
  // kula lecąca do celi; maleje w pętli, więc kopie puszczone co ~0,04 s dają zwężającą się smugę
  wisp: { w: 32, h: 32, c: [0, 0], n: 8, draw: (i) => wisp(1.45 - i * .1, i / 8, 0) },
};

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
window.tapes = Object.fromEntries(Object.entries(TAPES).map(([k, t]) => [k, t.n]));
window.shoot = (name, i) => {
  const t = TAPES[name], sc = new THREE.Scene(), cam = new THREE.OrthographicCamera(-t.w / 2, t.w / 2, t.h / 2, -t.h / 2, 1, 400);
  r.setSize(t.w * S, t.h * S); sc.add(t.draw(i));
  const c = new THREE.Vector3(t.c[0], t.c[1], 0);
  cam.position.set(c.x, c.y + 200 * Math.sin(PITCH), 200 * Math.cos(PITCH)); cam.lookAt(c);
  r.render(sc, cam); return r.domElement.toDataURL('image/png');
};
window.ready = true;
