// Solny odrzut – trzy taśmy: cast (strumień z dyszy i pierścień przy posadzce), wave (fala przez salę, w poziomie
// kafelek), crust (nalot soli na posadzce, kafelek). 1 jednostka = 1 komórka (2 px pliku), posadzka y = 0,
// +z do widza. Wyjście: R jasność, G rodzaj (.2 masa soli, .6 ziarno, 1 strumień), B wysokość nad posadzką.
import * as THREE from 'three';
const SS = 6, TILT = 34 / 180 * Math.PI, SN = Math.sin(TILT), CS = Math.cos(TILT);
// floor: ile komórek nad dolną krawędzią klatki leży punkt (0,0,0)
const TAPES = [{ name: 'cast', w: 120, h: 80, n: 8, floor: 34 }, { name: 'wave', w: 192, h: 64, n: 10, floor: 24 },
  { name: 'crust', w: 192, h: 32, n: 8, floor: 16 }];
const LIST = TAPES.flatMap((t) => [...Array(t.n).keys()].map((f) => ({ t, f })));
let seed = 1;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647), rr = (a, b) => a + (b - a) * rnd();
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), sm = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const lerp = (a, b, t) => a + (b - a) * t;
const hash = (x, y, s) => { const v = Math.sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
/** Szum gładki; per > 0 = okres w x (w oczkach siatki). */
function noise(x, y, s, per = 0) {
  const X = Math.floor(x), Y = Math.floor(y), u = sm(0, 1, x - X), v = sm(0, 1, y - Y), m = (i) => per ? ((i % per) + per) % per : i;
  return lerp(lerp(hash(m(X), Y, s), hash(m(X + 1), Y, s), u), lerp(hash(m(X), Y + 1, s), hash(m(X + 1), Y + 1, s), u), v);
}
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const VS = `attribute float keep; varying float k; varying vec3 p; void main(){ k = keep;
  vec4 w = modelMatrix * vec4(position, 1.); p = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }`;
const FS = `uniform float kind; varying float k; varying vec3 p; void main(){ if (k < .5) discard;
  vec3 f = normalize(cross(dFdx(p), dFdy(p)));
  float l = clamp(dot(f, normalize(vec3(-.6, .62, .5))) * .62 + .34, 0., 1.);
  gl_FragColor = vec4(l, kind, clamp(p.y / 40., 0., 1.), 1.); }`;
const mat = (kind) => new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: FS, side: THREE.DoubleSide, uniforms: { kind: { value: kind } } });
const MASS = mat(.2), GRAIN = mat(.6), JET = mat(1);
const keepAll = (g) => { g.setAttribute('keep', new THREE.BufferAttribute(new Float32Array(g.attributes.position.count).fill(1), 1)); return g; };
const ROCK = [new THREE.OctahedronGeometry(.75, 0), new THREE.BoxGeometry(1, 1, 1), new THREE.TetrahedronGeometry(.95, 0)].map(keepAll);

/** Pole wysokości nad prostokątem x0..x1 × z0..z1; fn(x, z) → wysokość albo ujemna = brak soli. */
function field(sc, x0, x1, z0, z1, step, fn) {
  const nx = Math.round((x1 - x0) / step), nz = Math.round((z1 - z0) / step), pos = [], keep = [], idx = [];
  for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) {
    const x = x0 + i * step, z = z0 + j * step, h = fn(x, z);
    pos.push(x, Math.max(h, 0), z); keep.push(h > 0 ? 1 : 0);
    if (i < nx && j < nz) { const a = j * (nx + 1) + i; idx.push(a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('keep', new THREE.Float32BufferAttribute(keep, 1));
  g.setIndex(idx); sc.add(new THREE.Mesh(g, MASS));
}
/** Ziarno; wrap = okres kafelka w x. */
function grain(sc, i, x, y, z, s, a, wrap = 0, sy = 1) {
  const n = wrap ? [0, -wrap, wrap] : [0];
  for (const o of n) { const m = new THREE.Mesh(ROCK[i % 3], GRAIN); m.position.set((wrap ? ((x + wrap / 2) % wrap + wrap) % wrap - wrap / 2 : x) + o, y, z);
    m.rotation.set(a, a * 1.7, a * .6); m.scale.set(s, s * sy, s); sc.add(m); }
}
/** Przekrój fali: d = odległość ZA czołem (ujemna = przed), H wysokość, L długość ogona. */
const roll = (d, H, L) => d < 0 ? H * (1 - sm(0, 3.5, -d)) : H * Math.exp(-d / L);

// --- cast: chwila klatki, promień pierścienia, wysokość wału, grubość ogona, promień strumienia, dno strumienia
const CAST = [
  { r: 6, H: 7, L: 8, jet: 4, bot: 0 }, { r: 19, H: 12, L: 12, jet: 5.4, bot: 0 }, { r: 32, H: 12, L: 14, jet: 5.8, bot: 0 }, { r: 43, H: 10, L: 13, jet: 5, bot: 0 },
  { r: 50, H: 7.5, L: 10, jet: 3, bot: 0 }, { r: 54, H: 5, L: 8, jet: 0 }, { r: 56, H: 3.4, L: 7, jet: 0 }, { r: 57, H: 2.4, L: 6, jet: 0 }];
function cast(sc, f) {
  const q = CAST[f], T = f / 14;
  if (q.H) field(sc, -60, 60, -56, 56, .5, (x, z) => {
    const r = Math.hypot(x, z), a = Math.atan2(z, x), k = a / Math.PI / 2 + .5;       // k 0..1 wokół
    const edge = q.r + (noise(k * 26, 3, 5, 26) - .5) * 9 + (noise(k * 60, 8, 6, 60) - .5) * 4;
    const d = edge - r, ray = noise(k * 44, r * .05, 11, 44), back = sm(-.35, .3, z / Math.max(r, 1));                      // tył pierścienia niższy (stoi tam bryła)
    let h = roll(d, q.H * (.55 + .9 * noise(k * 34, 1, 9, 34)) * lerp(.35, 1, back), q.L * (.6 + .8 * noise(k * 40, 5, 3, 40)));
    h += (noise(x * .45, z * .45, 2) - .5) * Math.min(h, 4) * .9;
    h += (noise(x * 1.1, z * 1.1, 12) - .5) * 1.3;
    return h - .7 - sm(0, q.L * 1.1, d) * 3.2 * ray - Math.max(0, f - 2) * .75 * noise(x * .3, z * .3, 13);
  });
  if (q.jet) {                                                                        // strumień z dyszy (y = 26)
    const p = []; for (let i = 0; i <= 16; i++) { const t = i / 16; p.push(new THREE.Vector2(q.jet * (.62 + .5 * t * t) * (.88 + .24 * hash(i, f, 1)), lerp(26, q.bot, t))); }
    const m = new THREE.Mesh(keepAll(new THREE.LatheGeometry(p, 18)), JET); m.position.z = 5; sc.add(m);
  }
  seed = 4711;
  for (let i = 0; i < 150; i++) {                                                     // ziarna wyrzucone znad pierścienia
    const a = rr(0, 6.283), born = rr(.03, .2), v = rr(120, 235), vy = rr(26, 92) * (Math.sin(a) < -.2 ? .6 : 1), s = i % 7 ? rr(1, 1.7) : rr(2.1, 3), spin = rr(-9, 9);
    const u = T - born; if (u <= 0) continue;
    const e = (1 - Math.exp(-5 * u)) / 5, y = 3 + vy * u - 260 * u * u;
    if (y < .4 && (u > .3 || i % 3)) continue;
    grain(sc, i, Math.cos(a) * (4 + v * e), Math.max(y, .5), Math.sin(a) * (4 + v * e), s * (T > .42 ? .8 : 1), i + (y > .5 ? spin * u : 0), 0, y > .5 && u < .09 ? 1.7 : 1);
  }
}
// --- wave: z czoła (stopy stworów z = 0), wysokość, ogon, dziury
const WAVE = [{ z: 36, H: 6, L: 6, c: .2 }, { z: 24, H: 10, L: 9, c: .4 }, { z: 11, H: 13.5, L: 12, c: .6 }, { z: 0, H: 16, L: 13, c: .8 },
  { z: -6, H: 13, L: 13, c: 1.8 }, { z: -10, H: 9.5, L: 12, c: 2.4 }, { z: -12, H: 6.8, L: 11, c: 2.6 }, { z: -13, H: 4.8, L: 10, c: 2.5 }, { z: -13, H: 3.4, L: 9, c: 2.2 }, { z: -13, H: 2.5, L: 8, c: 2 }];
function wave(sc, f) {
  const q = WAVE[f], W = 192, T = f / 14;
  const front = (x) => (noise(x / 24, 1, 21, 8) - .5) * 20 + (noise(x / 8, 2, 22, 24) - .5) * 6 + (noise(x / 3, 4, 23, 64) - .5) * 2.5;
  field(sc, -W / 2 - 1, W / 2 + 1, -34, 44, .5, (x, z) => {
    const d = z - q.z - front(x);
    const hi = .3 + 1.05 * noise(x / 16, 7, 24, 12) + .3 * noise(x / 4, 9, 25, 48);
    let h = roll(d, q.H * hi, q.L * (.6 + .8 * noise(x / 6, 3, 26, 32)));
    const u = x + d * .35;                                                            // bruzdy lekko skośne: sól ciągnie się za falą
    h += (noise(u / 6, d * .12, 27, 32) - .5) * Math.min(h, 5) * .7 + (noise(x / 1.5, z / 1.5, 30, 128) - .5) * 1.5;
    return h - .6 - q.c * (.3 + 1.4 * noise(x / 6, z * .2, 28, 32)) - sm(1, q.L * 1.3, d) * 5.2 * noise(u / 4, d * .09, 29, 48);
  });
  seed = 9001;
  for (let i = 0; i < 280; i++) {                                                     // bryzg z grzbietu; najwięcej przy uderzeniu
    const x = rr(-96, 96), born = i % 3 ? rr(.17, .27) : rr(.03, .2), vx = rr(-34, 34), vy = rr(30, 118), vz = rr(-60, -8), s = i % 8 ? rr(1, 1.8) : rr(2.2, 3.2), spin = rr(-9, 9), life = rr(.26, .5);
    const u = T - born; if (u <= 0 || u > life + (i % 5 ? 0 : .12)) continue;
    const z0 = lerp(34, 0, clamp(born / .2)) + front(x), y0 = lerp(4, 11, clamp(born / .2));
    const y = y0 + vy * u - 230 * u * u, on = y > .5;
    grain(sc, i, x + vx * u, Math.max(y, .5), z0 + 1 + vz * Math.min(u, .2), s, i + (on ? spin * u : spin), W, on && u < .08 ? 1.8 : 1);
  }
}
// --- crust: próg rośnie = nalot kruszeje od cienkich miejsc; kształt stały, więc nic nie migocze
const CUT = [.62, .52, .47, .47, .52, .59, .66, .74];
function crust(sc, f) {
  const W = 192, up = [16, 7, 0, 0, 0, 0, 0, 0][f];
  const lay = (x, z) => {
    const e = 1 - sm(.5, 1, Math.abs(z + (noise(x / 16, 3, 31, 12) - .5) * 14) / 25);
    const patch = noise(x / 16, z / 11, 32, 12) * .62 + noise(x / 6, z / 6, 33, 32) * .3 + noise(x / 1.5, z / 3, 34, 128) * .2;   // ostatni: smugi po pazurach
    return patch * (.35 + .75 * e) * (e > .02 ? 1 : 0);
  };
  field(sc, -W / 2 - 1, W / 2 + 1, -28, 28, .5, (x, z) => { const v = lay(x, z) - CUT[f] - (z < up - 28 ? 1 : 0); return v > 0 ? .3 + 3 * (lay(x, z) - .47) + 1.1 * noise(x / 1.5, z / 1.5, 35, 128) : -1; });
  seed = 77;
  for (let i = 0; i < 150; i++) { const x = rr(-96, 96), z = rr(-22, 22), s = i % 5 ? rr(1, 1.5) : rr(1.8, 2.5); if (lay(x, z) > CUT[f] - .03 + (i % 4) * .02) grain(sc, i, x, 1.2, z, s, i, W); }
}
const BUILD = { cast, wave, crust };
window.api = { frames: LIST.length, tapes: TAPES, render(i) {
  const { t, f } = LIST[i], sc = new THREE.Scene();
  R.setSize(t.w * SS, t.h * SS, false);
  const cam = new THREE.OrthographicCamera(-t.w / 2, t.w / 2, t.h - t.floor, -t.floor, 1, 900);
  cam.position.set(0, 400 * SN, 400 * CS); cam.lookAt(0, 0, 0); cam.updateMatrixWorld();
  BUILD[t.name](sc, f); R.render(sc, cam);
  const url = R.domElement.toDataURL('image/png'); sc.traverse((m) => { if (m.geometry && !ROCK.includes(m.geometry)) m.geometry.dispose(); });
  return url;
} };
window.ready = true;
