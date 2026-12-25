// Tarczownik: demon z drzwiami skarbca. Bryły + pozy klatek; przebiegi: id (materiał, część, głębia) i lit (światło). Kolory nadaje pack.py.
// 1 jednostka = 1 komórka sprite'a (2 px ekranu). Lokalnie demon patrzy w +x; YAW obraca go w prawo i ku kamerze.
import * as THREE from 'three';

const N = 80, S = 8, TILT = 11 * Math.PI / 180, YAW = 38 * Math.PI / 180, FLOOR = 6, UP = 1 / Math.cos(TILT);
// materiały: 1 skóra, 2 kość, 3 stal tarczy, 4 obręcz/rygle, 5 mosiądz, 6 żar, 7 płótno, 8 ektoplazma, 9 dym, 10 iskra, 11 ciemne żelazo
const light = new THREE.Vector3(-.48, .66, .58).normalize();
const VS = 'varying vec3 n; varying vec3 p; varying vec3 o; void main(){ n = transpose(inverse(mat3(modelMatrix))) * normal; o = position; vec4 q = modelMatrix * vec4(position,1.); p = q.xyz; gl_Position = projectionMatrix * viewMatrix * q; }';
const FS = `uniform float id; uniform float part; uniform int mode; uniform vec3 eye; uniform vec3 ld; uniform sampler2D sh; uniform mat4 lm; varying vec3 n; varying vec3 p; varying vec3 o;
vec2 pk(float v){ v = clamp(v, 0., .9999) * 255.; return vec2(floor(v) / 255., fract(v)); }
float un(vec4 c){ return c.r + c.g / 255.; }
float h3(vec3 q){ return fract(sin(dot(q, vec3(12.7, 78.2, 37.7))) * 4375.5); }
float ns(vec3 q){ vec3 i = floor(q), f = fract(q); f = f * f * (3. - 2. * f);
  return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void main(){
  vec3 s = normalize(n); if (dot(s, eye) < 0.) s = -s;
  if (mode == 0) { gl_FragColor = vec4(id / 255., part / 255., clamp(.5 - dot(p, eye) / 160., 0., 1.), 1.); return; }
  if (mode == 4) { gl_FragColor = vec4(pk(gl_FragCoord.z), 0., 1.); return; }
  vec4 l = lm * vec4(p + s * .7, 1.); vec3 c = l.xyz * .5 + .5; float a = 0.;
  for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) a += un(texture2D(sh, c.xy + vec2(i, j) / 900.)) < c.z - .004 ? 0. : 1.;
  float v = max(dot(s, ld), 0.) * .82 * mix(.3, 1., a / 9.) + .13 + .09 * s.y;
  float g = ns(o * .42 + part) * .65 + ns(o * .95) * .35;
  gl_FragColor = vec4(vec3(clamp(v * (.80 + .42 * g), 0., 1.)), 1.);
}`;
const U = { mode: { value: 0 }, eye: { value: new THREE.Vector3(0, Math.sin(TILT), Math.cos(TILT)) }, ld: { value: light }, sh: { value: null }, lm: { value: new THREE.Matrix4() } };
let part = 0;
const next = () => ++part;
const mat = (id) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: VS, fragmentShader: FS, uniforms: { ...U, id: { value: id }, part: { value: part } } });
const V = (a) => new THREE.Vector3(...a);
const M = (g, id, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(g, mat(id)); m.position.set(x, y, z); return m; };
const ball = (id, c, r) => { const m = M(new THREE.SphereGeometry(1, 20, 14), id, ...c); m.scale.set(...(Array.isArray(r) ? r : [r, r, r])); return m; };
function limb(id, a, b, r1, r2, seg = 12) {   // stożek a → b
  const A = V(a), B = V(b), m = M(new THREE.CylinderGeometry(r2, r1, A.distanceTo(B), seg), id);
  m.position.copy(A).lerp(B, .5); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), B.sub(A).normalize()); return m;
}
const G = () => new THREE.Group();
const box = (id, w, h, d, x, y, z) => M(new THREE.BoxGeometry(w, h, d), id, x, y, z);
function horn(id, pts, r) {                    // rura zwężana do szpica
  const c = new THREE.CatmullRomCurve3(pts.map(V)), g = G(), n = 9;
  for (let i = 0; i < n; i++) { const a = c.getPoint(i / n), b = c.getPoint((i + 1) / n); g.add(limb(id, a.toArray(), b.toArray(), r * (1 - i / n) + .35, r * (1 - (i + 1) / n) + .35, 9)); }
  return g;
}

function shield(P) {                           // lokalnie: lico w +x, środek w 0
  const R = 16.4, g = G();
  const cyl = (id, r0, r1, h, x, seg = 40) => { const m = M(new THREE.CylinderGeometry(r1, r0, h, seg), id, x, 0, 0); m.rotation.z = -Math.PI / 2; return m; };
  next(); g.add(cyl(4, R, R, 4.4, 0)); { const t = M(new THREE.TorusGeometry(R - 1.3, 1.7, 8, 44), 4, 2.2, 0, 0); t.rotation.y = Math.PI / 2; g.add(t); }
  next(); g.add(cyl(3, R - 2.6, R - 3.6, 2, 2.6));
  next(); { const t = M(new THREE.TorusGeometry(10, .75, 6, 36), 11, 3.7, 0, 0); t.rotation.y = Math.PI / 2; g.add(t); }
  next(); for (let i = 0; i < 8; i++) { const a = (i + .5) / 8 * Math.PI * 2; g.add(ball(2, [4, Math.cos(a) * 11.9, Math.sin(a) * 11.9], 1.05)); }
  next(); for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; g.add(limb(4, [0, Math.cos(a) * (R - 1), Math.sin(a) * (R - 1)], [0, Math.cos(a) * (R + 2.1), Math.sin(a) * (R + 2.1)], 1.7, 1.7, 8)); }
  next(); const w = new THREE.Group(); w.position.x = 5.6; w.rotation.x = P.wheel;                          // koło zamka
  { const t = M(new THREE.TorusGeometry(7, 1.05, 8, 28), 5); t.rotation.y = Math.PI / 2; w.add(t); }
  for (let i = 0; i < 5; i++) { const a = i / 5 * Math.PI * 2; w.add(limb(5, [0, 0, 0], [0, Math.cos(a) * 8.8, Math.sin(a) * 8.8], .85, .85, 6)); }
  g.add(w); next(); g.add(cyl(5, 3.5, 3.1, 2.4, 6.2, 14)); next(); g.add(cyl(6, 1.9, 1.9, .6, 7.5, 12));
  next(); g.add(box(4, 3.4, 4, 3.4, 0, 8.5, -R + .6), box(4, 3.4, 4, 3.4, 0, -8.5, -R + .6));               // wyrwane zawiasy
  return g;
}

function leg(z, f, body) {
  const g = G(), H = V([-6 + body.x, 21 + body.y, z * .8]), A = V([f.x - 5, 4.2 + f.y, z]), a = 11.5, b = 10.5;
  const d = A.clone().sub(H), L = Math.min(d.length(), a + b - .3), u = d.clone().normalize(), t = (a * a - b * b + L * L) / (2 * L);
  const side = new THREE.Vector3(1, 0, z * .02).addScaledVector(u, -new THREE.Vector3(1, 0, z * .02).dot(u)).normalize();
  const K = H.clone().addScaledVector(u, t).addScaledVector(side, Math.sqrt(Math.max(a * a - t * t, 0)));
  const k = K.toArray(), an = A.toArray();
  next(); g.add(limb(1, H.toArray(), k, 6.2, 4.4), ball(1, k, 4.4), limb(1, k, an, 4.2, 3), ball(1, an, 3.2));
  next(); g.add(limb(11, K.clone().lerp(A, .72).toArray(), K.clone().lerp(A, .97).toArray(), 4, 4.1));       // okowa
  next(); const c = new THREE.Group(); c.position.copy(A); c.rotation.z = f.r || 0;
  c.add(ball(1, [2.6, -1.9, 0], [5.4, 2.6, 4]));
  next(); for (const q of [-2.5, 0, 2.5]) c.add(limb(2, [6, -2.4, q], [9.2, -3.4, q * 1.3], 1.25, .3, 7));
  g.add(c); return g;
}

function build(P) {
  part = 0;
  const root = new THREE.Group(); root.rotation.y = -YAW; root.position.x = -3;
  const B = { x: P.x, y: P.y * UP };
  if (P.body) {
    root.add(leg(-8.5, P.far, B), leg(8.5, P.near, B));
    const t = new THREE.Group(); t.position.set(-6 + B.x, 21 + B.y, 0); t.rotation.z = P.lean; root.add(t);   // tułów, oś w biodrach
    next(); t.add(ball(1, [0, 1, 0], [8, 7.5, 9.5]), ball(1, [1, 11, 0], [10.5, 11.5, 11.5]));
    next(); t.add(ball(1, [0, 20.5, 0], [12.5, 10, 14]));                                                    // garb i barki
    next(); for (const [x, y, z, l] of [[-11, 21, 4, 6.5], [-7.5, 27.5, 5, 7.5], [-10.5, 13.5, 5, 5], [-1, 29.5, 6, 6]]) t.add(limb(2, [x, y, z], [x - l * .85, y + l * .65, z + .5], 2, .25, 8));
    next(); { const e = [[.9, .95], [.35, .72], [.5, .45], [.02, .3], [.12, -.05]].map(([y, q]) => { const c = Math.sqrt(Math.max(1 - y * y, 0)), a = 2.05 + (.95 - q) * .5; return [Math.cos(a) * c * 12.7, 20.5 + y * 10.2, Math.sin(a) * c * 14.2]; });
      for (let i = 0; i < 4; i++) t.add(limb(8, e[i], e[i + 1], .8, .65, 6)); }                                // pęknięcie z ektoplazmą na garbie = słaby punkt
    next(); t.add(M(new THREE.TorusGeometry(9.3, 1.4, 6, 24), 11, .4, 3, 0)); t.children.at(-1).rotation.x = Math.PI / 2;
    next(); { const s = new THREE.Shape([[-5.5, 0], [5.5, 0], [6, -9], [3.4, -8], [1.5, -13], [-1, -9], [-3.4, -12], [-6, -7]].map(([x, y]) => new THREE.Vector2(x, y))), m = M(new THREE.ShapeGeometry(s), 7, 2, 3, 10.4); m.rotation.set(-.12 - P.cloth * .5, -.25, P.cloth); t.add(m); }
    // ogon
    next(); const w = P.tail; t.add(horn(1, [[-6, 0, 0], [-14, -6, 1], [-20, -8 + w, 2], [-25, -2 + w * 2, 3], [-26, 5 + w * 2.6, 3]], 2.9));
    next(); { const m = M(new THREE.ConeGeometry(2.8, 6, 4), 2, -26, 8 + w * 2.6, 3); m.scale.z = .5; t.add(m); }
    // głowa
    const h = new THREE.Group(); h.position.set(10 + P.hx, 26.5 + P.hy * UP, 1); h.rotation.z = P.hr; t.add(h);
    next(); t.add(limb(1, [4, 21, 0], [9 + P.hx, 25 + P.hy, 1], 7, 5.2));
    next(); h.add(ball(1, [0, 1, 0], [6.4, 5.8, 6.2]), limb(1, [3, -.6, 0], [10.2, -2.6, 0], 4.6, 3.1));
    next(); h.add(limb(1, [1, -4, 0], [8.8, -6.2 - P.jaw, 0], 3.3, 2.2));
    next(); for (const z of [-2.5, 2.5]) h.add(limb(2, [8.2, -6 - P.jaw, z], [9.6, -1.6 - P.jaw, z * 1.25], 1.1, .3, 7));
    next(); h.add(box(1, 3.4, 1.8, 10.6, 4.6, 3.2, 0)); 
    next(); for (const z of [-3.3, 3.3]) h.add(ball(6, [5.7, 1.2, z], [1.5, 1.25, 1.7]));
    for (const z of [-1, 1]) { next(); h.add(horn(2, [[0, 4, z * 4.6], [-1.5, 7, z * 9.5], [-1, 12.5, z * 12.6], [2.5, 18, z * 11.6]], 2.5)); }
    // ramiona trzymają obręcz tarczy
    for (const z of [-1, 1]) {
      t.updateMatrix(); const sh = V([1, 21.5, z * 12.5]).applyMatrix4(t.matrix);
      const hand = P.free ? V([10 + B.x + P.free * 3, 30 + B.y - P.free * 6 + z * 3, z * 17]) : V([P.sx + 16, 26 + P.sy * UP + (z > 0 ? 4 : 9), z > 0 ? 16 : -14.6]);
      const el = sh.clone().lerp(hand, .48).add(V([-5, -5.5, z * 4.5]));
      next(); root.add(ball(1, sh.toArray(), 6.3), limb(1, sh.toArray(), el.toArray(), 5.2, 3.9), ball(1, el.toArray(), 4));
      next(); root.add(limb(1, el.toArray(), hand.toArray(), 4.1, 3.2));
      next(); root.add(limb(11, el.clone().lerp(hand, .5).toArray(), el.clone().lerp(hand, .8).toArray(), 4.3, 4));
      next(); root.add(ball(1, hand.toArray(), [3.6, 3.4, 3.2]));
      for (const q of [-2.3, 0, 2.3]) root.add(limb(1, [hand.x + 1, hand.y + q, hand.z], [hand.x + 5.2, hand.y + q, hand.z - z * 1.4], 1.35, 1, 7), limb(2, [hand.x + 5.2, hand.y + q, hand.z - z * 1.4], [hand.x + 5.4, hand.y + q - .4, hand.z - z * 4], 1, .3, 6));
    }
  }
  part = 100;
  if (P.shield) {
    const s = shield(P); s.position.set(18 + P.sx, 23.5 + P.sy * UP, P.sz); s.rotation.order = 'YZX'; s.rotation.set(P.roll, -.24, .16 + P.st); root.add(s);
    if (P.spark) { next(); const k = new THREE.Group(); k.position.set(26 + P.sx, 30, 3);
      for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283 + .3, r = P.spark * (i % 2 ? .6 : 1); k.add(limb(10, [2, Math.cos(a) * r * .35, Math.sin(a) * r * .35], [2 + (i % 3), Math.cos(a) * r, Math.sin(a) * r], .95, .3, 5)); }
      if (P.spark < 9) k.add(ball(10, [2, 0, 0], 2.4)); root.add(k); }
  }
  part = 140;
  const world = new THREE.Group(); world.add(root);
  for (const [x, y, z, r] of P.smoke) { next(); world.add(ball(9, [x, y, z], [r, r * .92, r])); }
  return world;
}

const base = () => ({ x: 0, y: 0, lean: -.1, hx: 0, hy: 0, hr: -.12, jaw: 0, tail: 0, cloth: 0, sx: 0, sy: 0, sz: 0, st: 0, roll: 0, wheel: .2, near: { x: -5, y: 0 }, far: { x: 5, y: 0 }, body: true, shield: true, spark: 0, free: 0, smoke: [] });
const TAU = Math.PI * 2;
function pose(s, i) {
  const P = base();
  if (s === 'idle') {
    P.y = [0, 0, -1, -1, -1, 0][i]; P.hy = [0, 0, 0, -1, 0, 0][i]; P.jaw = [0, 0, .6, 1.2, .6, 0][i];
    P.tail = 2 * Math.sin(TAU * i / 6); P.cloth = .05 * Math.sin(TAU * i / 6); P.lean = -.1;
  } else if (s === 'walk') {
    const foot = (t) => { t %= 1; if (t < .5) return { x: 7.5 - 30 * t, y: 0, r: 0 }; const u = (t - .5) * 2; return { x: -7.5 + 15 * u, y: 5.5 * Math.sin(Math.PI * u), r: -.45 * Math.cos(Math.PI * u) * (u < .5 ? 1 : .6) }; };
    P.near = foot(i / 8); P.far = foot(i / 8 + .5);
    P.y = [-1, 0, 1, 0][i % 4]; P.sy = [0, -1, 0, 1][i % 4]; P.hy = [0, -1, 0, 0][i % 4];
    P.lean = -.16 + .03 * Math.sin(TAU * i / 8); P.roll = .07 * Math.sin(TAU * i / 8); P.sx = [0, 1, 1, 0][i % 4];
    P.tail = 2.4 * Math.sin(TAU * i / 8); P.cloth = .14 * Math.sin(TAU * i / 8 + 1);
  } else if (s === 'hit') {
    const k = [.75, 1, .5, .15][i];
    P.x = -4 * k; P.sx = -6 * k; P.sy = [1, 1, 0, 0][i]; P.st = .16 * k; P.lean = -.1 + .2 * k; P.hx = -2 * k; P.hr = -.12 + .3 * k; P.jaw = 2.6 * k;
    P.near = { x: -5 - 3 * k, y: 0 }; P.far = { x: 5 - 2 * k, y: 0 }; P.tail = -3 * k; P.cloth = -.2 * k; P.roll = [.05, .1, .04, 0][i]; P.wheel = .2 + .5 * k; P.spark = [7.5, 11, 0, 0][i];
  } else {
    P.body = i < 5; P.shield = i < 7;
    P.x = [-4, -5, -5, -5, -5, -5, 0, 0][i]; P.y = [0, -3, -8, -10, -11, -11, 0, 0][i]; P.lean = [.16, .06, -.12, -.2, -.24, -.26, 0, 0][i]; P.hr = [.35, .4, .1, -.1, -.2, -.2, 0, 0][i]; P.jaw = 3;
    P.near = { x: -8, y: 0 }; P.far = { x: 3, y: 0 }; P.free = [.6, 1, 1.6, 2, 2.2, 2.3, 0, 0][i]; P.tail = [-3, -2, 0, 1, 1, 1, 0, 0][i];
    P.st = [.1, .42, 1.0, 1.22, 1.22, 1.22, 1.22, 0][i]; P.sx = [0, 2, 3, 3, 3, 3, 3, 0][i]; P.sy = [0, -2, -11, -17, -17, -17, -17, 0][i]; P.sz = [0, 0, -2, -4, -4, -4, -4, 0][i]; P.roll = [0, .1, .16, .2, .2, .2, .2, 0][i];
    // kłęby: [start klatki, x, y, z, promień, wznoszenie, życie]
    for (const [a, x, y, z, r, v, L] of [[1, -12, 34, 8, 6, 4, 5], [1, 2, 44, 4, 5, 4, 4], [2, -4, 26, 13, 8, 5, 5], [2, -16, 14, 8, 6, 4, 5], [2, 9, 34, 6, 6, 5, 5], [3, -9, 38, 8, 8, 4, 5], [3, 5, 16, 14, 7, 5, 5], [4, -14, 22, 10, 7, 5, 4], [4, 0, 30, 12, 7, 5, 4], [5, 14, 7, 18, 6, 4, 3], [5, -3, 12, 14, 7, 5, 3], [5, 24, 6, 18, 5, 4, 3]]) {
      const k = i - a; if (k < 0 || k >= L) continue; const q = r * [.7, 1, .85, .6, .32][Math.round(k * 4 / (L - 1))];
      P.smoke.push([x + 1.6 * Math.sin(a * 3 + k), y + v * k, z, q], [x + q * .8, y + v * k - q * .5, z - 1, q * .66], [x - q * .75, y + v * k + q * .45, z - 1, q * .55]);
    }
  }
  return P;
}

let r;
export function render(s, i) {
  if (!r) { r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true }); r.outputColorSpace = THREE.LinearSRGBColorSpace; }
  const sc = new THREE.Scene(); sc.add(build(pose(s, i)));
  const lc = new THREE.OrthographicCamera(-60, 60, 60, -60, 1, 220); lc.position.copy(light).multiplyScalar(110).add(new THREE.Vector3(0, 30, 0)); lc.lookAt(0, 30, 0); lc.updateMatrixWorld(); lc.updateProjectionMatrix();
  U.lm.value.multiplyMatrices(lc.projectionMatrix, lc.matrixWorldInverse);
  const rt = new THREE.WebGLRenderTarget(900, 900, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
  r.setClearColor(0xffffff, 1); r.setRenderTarget(rt); U.sh.value = null; U.mode.value = 4; r.render(sc, lc); r.setRenderTarget(null); r.setClearColor(0, 0);
  U.sh.value = rt.texture; r.setSize(N * S, N * S, false);
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N - FLOOR, -FLOOR, 1, 400);   // y = 0 leży FLOOR komórek nad dołem kadru
  cam.position.copy(U.eye.value).multiplyScalar(200); cam.lookAt(0, 0, 0);
  const out = {};
  ['id', 'lit'].forEach((k, m) => { U.mode.value = m; r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); });
  rt.dispose(); return out;
}
