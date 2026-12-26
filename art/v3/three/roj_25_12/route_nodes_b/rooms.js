// Plan pietra na pergaminie: rzuty pokoi (dioramy bez dachu), korytarz, szpilka, pieczec, zwoje konca paska.
// 1 jednostka = 1 px w grze; render x8 (4x wzgledem PNG w skali x2). Przebiegi: id (R = material, G = czesc),
// nrm (normalna), lit (swiatlo z cieniem). Kolor, kontur i stany nadaje pack.py.
import * as THREE from 'three';
export const M = { WALL: 1, FLOOR: 2, STEEL: 3, BONE: 4, BLOOD: 5, IRON: 6, GOLD: 7, SACK: 8, GLOW: 9, WOOD: 10, PAPER: 11, DARK: 12, CARPET: 13, INK: 14, LEATHER: 15 };
const PITCH = 55 * Math.PI / 180, S = 8;
let part = 1;
const next = () => (part += 1);
const wrap = (geo, mat, p = next()) => { const m = new THREE.Mesh(geo); m.userData = { mat, part: p }; m.castShadow = m.receiveShadow = true; return m; };
const G = (...a) => { const g = new THREE.Group(); a.flat(9).forEach((m) => m && g.add(m)); return g; };
const pos = (m, x, y, z) => { m.position.set(x, y, z); return m; };
const rot = (m, x, y, z) => { m.rotation.set(x, y, z); return m; };
const box = (w, h, d, x, y, z, mat, p) => pos(wrap(new THREE.BoxGeometry(w, h, d), mat, p), x, y, z);
const ball = (r, x, y, z, mat, sx = 1, sy = 1, sz = 1, p) => { const m = pos(wrap(new THREE.SphereGeometry(r, 40, 28), mat, p), x, y, z); m.scale.set(sx, sy, sz); return m; };
const slab = (pts, d, bev, mat, x = 0, y = 0, z = 0, p, holes = []) => {
  const s = new THREE.Shape(pts.map(([a, b]) => new THREE.Vector2(a, b)));
  s.holes = holes.map((h) => new THREE.Path(h.map(([a, b]) => new THREE.Vector2(a, b))));
  return pos(wrap(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: bev > 0, bevelSize: bev, bevelOffset: -bev, bevelThickness: bev, bevelSegments: 3, curveSegments: 24 }), mat, p), x, y, z);
};
const horn = (pts, r0, r1, mat, p = next()) => {
  const c = new THREE.CatmullRomCurve3(pts.map(([x, y, z = 0]) => new THREE.Vector3(x, y, z)), false, 'centripetal');
  return G([...Array(41).keys()].map((i) => { const q = c.getPoint(i / 40); return ball(r0 + (r1 - r0) * i / 40, q.x, q.y, q.z, mat, 1, 1, 1, p); }));
};
const ring = (n, r, a0 = 0, sx = 1, sy = 1) => [...Array(n).keys()].map((i) => { const a = a0 + i / n * 2 * Math.PI; return [Math.cos(a) * r * sx, Math.sin(a) * r * sy]; });

// ---- pokoj ----
/** Sciany po obrysie wielokata (x, z); przerwa na drzwi po lewej i prawej przy z = 0. */
function walls(pts, h, t, door = 5.5) {
  const p = next(), out = [], n = pts.length;
  const seg = (a, b, hh) => {
    const dx = b[0] - a[0], dz = b[1] - a[1], L = Math.hypot(dx, dz); if (L < .5) return;
    const m = box(L + t * .82, hh, t, (a[0] + b[0]) / 2, hh / 2, (a[1] + b[1]) / 2, M.WALL, p); m.rotation.y = -Math.atan2(dz, dx); out.push(m);
  };
  for (let i = 0; i < n; i++) {
    const a = pts[i], b = pts[(i + 1) % n], front = a[1] > 8 && b[1] > 8, hh = front ? h * .55 : h;
    if (Math.sign(a[1]) !== Math.sign(b[1]) && Math.abs(a[0] - b[0]) < .1) {
      const s = Math.sign(a[1]); seg(a, [a[0], s * (door + t / 2)], h * .8); seg([a[0], -s * (door + t / 2)], b, h * .8);
      for (const k of [-1, 1]) out.push(box(t + 2.2, h * 1.05, 3.4, a[0], h * .52, k * (door + 1.4), M.WALL, next()));     // oscieza
    } else seg(a, b, hh);
  }
  return G(out);
}
function floor(pts, mat = M.FLOOR) {
  const p = next(), f = slab(pts.map(([x, z]) => [x, -z]), .6, 0, mat, 0, -.6, 0, p); f.rotation.x = -Math.PI / 2; return f;
}
const seams = (w, d, n, m) => { const p = next(), o = []; for (let i = 1; i < n; i++) o.push(box(.55, .1, d, -w / 2 + i * w / n, .04, 0, M.DARK, 2)); for (let i = 1; i < m; i++) o.push(box(w, .1, .55, 0, .04, -d / 2 + i * d / m, M.DARK, 2)); return G(o); };
const rect = (w, d) => [[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]];
const cham = (w, d, c) => [[-w / 2 + c, -d / 2], [w / 2 - c, -d / 2], [w / 2, -d / 2 + c], [w / 2, d / 2 - c], [w / 2 - c, d / 2], [-w / 2 + c, d / 2], [-w / 2, d / 2 - c], [-w / 2, -d / 2 + c]];
/** Rekwizyt stojacy, odchylony ku kamerze. */
const prop = (g, y = 1, z = 11, k = 1) => { const o = G(g); o.rotation.x = -(PITCH - .42); o.position.set(0, y, z); o.scale.setScalar(k); return o; };

// ---- rekwizyty (x w prawo, y w gore, z do gracza) ----
function sword(s) {
  const L = 31, b = next();
  const g = G(slab([[-3, 0], [3, 0], [3, L - 6], [0, L], [-3, L - 6]], 1.2, 1, M.STEEL, 0, 0, -.6, b), slab([[-.5, 1], [.5, 1], [.5, L - 8], [-.5, L - 8]], .3, 0, M.INK, 0, 0, 1.75),
    slab([[-8, -1], [-7, -3.6], [7, -3.6], [8, -1], [6, 0], [-6, 0]], 3, .8, M.IRON, 0, .4, -1.5), box(3.4, 7, 3, 0, -6.4, 0, M.BLOOD), ball(2.9, 0, -11, 0, M.IRON));
  g.rotation.z = s * .72; g.position.set(s * 11.2, 9.5, s > 0 ? 3.2 : 0); return g;
}
const swords = () => G(sword(1), sword(-1));
/** Leb demona: twarz, rogi, slepia; king = szkielet w koronie. */
function demon(king) {
  const F = king ? M.BONE : M.BLOOD, w = king ? 11.5 : 10.5, o = [];
  o.push(slab([[-w * .62, 12], [w * .62, 12], [w, 6], [w * .92, 0], [w * .5, -5], [w * .42, -11], [-w * .42, -11], [-w * .5, -5], [-w * .92, 0], [-w, 6]], 5, 2.6, F, 0, 14, -2));
  for (const s of [-1, 1]) {
    const e = [[s * 2, 1], [s * 8.2, 4.6], [s * 8, .2], [s * 4, -2.4]];
    o.push(slab(e.map(([a, b]) => [a * 1.1, b * 1.1 + .1]), .6, 0, M.INK, 0, 15.6, 5.1), slab(e.map(([a, b]) => [a * .78 + s * 1, b * .78]), .6, 0, M.GLOW, 0, 15.6, 5.8));
    if (king) o.push(horn([[s * 9, 19, 0], [s * 17, 20, 1], [s * 22, 27, 1], [s * 20, 35, 0]], 4, .7, M.IRON));
    else o.push(horn([[s * 7, 22, 0], [s * 14, 24, 1], [s * 17, 31, 1], [s * 13, 38, 0]], 3.7, .6, M.BONE), slab([[s * 9, 17], [s * 17, 20], [s * 11, 11]], 1.4, .5, M.BLOOD, 0, 0, -3));
  }
  if (king) {
    o.push(slab([[-1.6, -1], [0, 2.2], [1.6, -1]], .5, 0, M.INK, 0, 9.6, 5.1));
    for (const x of [-3.2, 0, 3.2]) o.push(box(.9, 5, .5, x, 5.4, 5.5, M.INK));
    o.push(slab([[-10, 0], [10, 0], [12, 11], [6, 6], [0, 13], [-6, 6], [-12, 11]], 4, .9, M.IRON, 0, 25.2, -1), box(19, 2.6, 6, 0, 26, 1, M.IRON));
    for (const [x, y] of [[-6, 29], [0, 30.5], [6, 29]]) o.push(ball(1.9, x, y, 4, M.GLOW));
  } else {
    o.push(slab([[-6, 1.4], [6, 1.4], [4, -2.4], [-4, -2.4]], .5, 0, M.INK, 0, 6.8, 5.1));
    for (const x of [-3.6, 3.6]) o.push(slab([[-1.3, 1.6], [1.3, 1.6], [0, -2.8]], .6, 0, M.BONE, x, 7, 5.8));
  }
  return G(o);
}
function sack() {
  const p = next(), prof = [[0, 0], [10, .4], [13, 5], [12.6, 11], [9, 17], [4.6, 21.5], [4.2, 23.5]].map(([r, y]) => new THREE.Vector2(r, y));
  const body = wrap(new THREE.LatheGeometry(new THREE.SplineCurve(prof).getPoints(40), 56), M.SACK, p); body.scale.z = .7;
  const n = next(), neck = wrap(new THREE.LatheGeometry([[4.2, 23.5], [6.2, 27], [8, 31], [6.5, 31.5], [3, 29]].map(([r, y]) => new THREE.Vector2(r, y)), 14), M.SACK, n); neck.scale.z = .7;
  const cord = wrap(new THREE.TorusGeometry(4.5, 1.3, 12, 40), M.BLOOD); cord.rotation.x = Math.PI / 2; cord.position.y = 23.4; cord.scale.y = .8;
  const c = next(), coin = (x, y, z, r) => { const m = pos(wrap(new THREE.CylinderGeometry(r - .7, r, 2.6, 40), M.GOLD), x, y, z); m.rotation.x = Math.PI / 2 - .1; const i = pos(wrap(new THREE.TorusGeometry(r - 2.3, .5, 8, 40), M.INK, c), x, y + .1, z + 1.4); return G(m, i); };
  return G(pos(G(body, neck, cord), -4, 0, 0), coin(10.5, 7, 9, 7.4));
}
/** Aktowka oferty obcej firmy z dwiema pieczeciami. */
function brief() {
  const seal = (x, mat, s) => G(slab(ring(11, 6, .2), 1.4, .7, mat, x, 9, 5), slab(ring(4, 2.8), .4, 0, s, x, 9, 7));
  return G(rot(slab([[-11, 0], [11, 0], [11, 14], [-11, 14]], .6, .2, M.PAPER, -1, 15, 0), 0, 0, .1), rot(slab([[-9, 0], [9, 0], [9, 13], [-9, 13]], .6, .2, M.BONE, 3, 14, -1.5), 0, 0, -.12), slab([[-14.5, 0], [14.5, 0], [15.5, 20], [-15.5, 20]], 5, 1.2, M.LEATHER, 0, 0, -2),
    slab([[-15.5, 20], [15.5, 20], [15, 11], [4, 7.5], [-4, 7.5], [-15, 11]], 1.6, .5, M.LEATHER, 0, 0, 3), horn([[-5, 24, 0], [-4, 29, 0], [4, 29, 0], [5, 24, 0]], 1.4, 1.4, M.LEATHER), slab([[-3.4, 0], [-1, 0], [-.4, -8], [-2.2, -6.6], [-4.4, -8]], .8, .2, M.CARPET, 5.6, 6, 4.8), slab([[1, 0], [3.4, 0], [4.8, -7], [2.6, -6], [.8, -7.4]], .8, .2, M.CARPET, 5.6, 6, 4.8), seal(5.6, M.BONE, M.CARPET), box(5, 3.4, 1.4, -8, 9.4, 5, M.IRON));
}
const awning = (w, z) => G([...Array(6).keys()].map((i) => { const m = box(w / 6, .9, 8.5, -w / 2 + (i + .5) * w / 6, 11.5, z, i % 2 ? M.BONE : M.BLOOD); m.rotation.x = .5; return m; }));
const tower = (x, z, h = 13, r = 4.6) => G(pos(wrap(new THREE.CylinderGeometry(r, r + .5, h, 8), M.WALL), x, h / 2, z), pos(wrap(new THREE.CylinderGeometry(r + 1, r + 1, 2.2, 8), M.WALL), x, h, z));

const scenes = {
  battle: () => { const r = rect(53, 50); return G(floor(r), seams(53, 50, 4, 4), walls(r, 9, 4), prop(swords(), 1, 18, 1.24)); },
  mini_boss: () => { const r = cham(56, 53, 14); return G(floor(r), seams(54, 26, 4, 1), walls(r, 9, 4.4), [[-21, -20], [21, -20]].map(([x, z]) => tower(x, z, 11, 3.6)), prop(demon(false), 1, 18, 1.2)); },
  boss: () => { const r = rect(53, 51); return G(floor(r), box(56, .4, 9, 0, .1, 0, M.CARPET), walls(r, 11, 4.6), [[-25.5, -24.5], [25.5, -24.5], [-25.5, 24.5], [25.5, 24.5]].map(([x, z]) => tower(x, z, z > 0 ? 9 : 15)), prop(demon(true), 1, 20, 1.2)); },
  shop: () => { const r = rect(53, 48); return G(floor(r, M.WOOD), seams(53, 48, 6, 1), walls(r, 9, 3.8), awning(51, -21), prop(sack(), 1, 17, 1.22)); },
  event: () => { const r = rect(53, 48); return G(floor(r), seams(53, 48, 4, 4), walls(r, 9, 3.8), prop(brief(), 1, 17, 1.18)); },
  link: () => G(box(200, .6, 11, 0, -.3, 0, M.FLOOR), [...Array(24).keys()].map((i) => box(.55, .1, 11, (i - 12) * 8 + 4, .04, 0, M.DARK, 2)), box(200, 5, 2.6, 0, 2.5, -6.8, M.WALL), box(200, 3, 2.6, 0, 1.5, 6.8, M.WALL)),
  here: () => { const g = G(horn([[0, 0, 0], [0, 17, 0]], .7, 1.5, M.STEEL), pos(wrap(new THREE.CylinderGeometry(4.2, 3, 2.6, 36), M.GLOW), 0, 17.5, 0), pos(wrap(new THREE.CylinderGeometry(2.8, 3.6, 5, 36), M.GLOW), 0, 21, 0), ball(6.6, 0, 27, 0, M.GLOW)); g.scale.setScalar(1.08); g.rotation.set(-.6, 0, -.3); g.position.set(-6, -10, 20); return G(g); },
  seal: () => { const n = 40, pts = [...Array(n).keys()].map((i) => { const a = i / n * 6.283, r = 11.4 + .9 * Math.sin(a * 5 + 1) + .5 * Math.sin(a * 8); return [r * Math.cos(a), r * Math.sin(a)]; });
    const g = G(slab(pts, 2, 1.8, M.BLOOD, 0, 0, 0), wrap(new THREE.TorusGeometry(8.2, .8, 12, 48), M.BLOOD), slab([[-5.4, .4], [-3.4, 2.4], [-1.2, .2], [4, 5.6], [5.9, 3.6], [-1.2, -3.8]], 1, .3, M.BONE, 0, -.6, 3.6)); g.children[1].position.z = 3.8; g.rotation.x = -PITCH; return g; },
  cap: () => { const mk = (r, h, y, m) => pos(wrap(new THREE.CylinderGeometry(r, r, h, 40), m), 0, y, 0);
    const g = G(mk(8, 80, 0, M.PAPER), mk(3.4, 86, 0, M.WOOD), [-1, 1].map((s) => [mk(6, 2.6, s * 41, M.IRON), ball(4.4, 0, s * 44.4, 0, M.IRON)]), slab([[-9, -5], [9, -5], [9, 5], [-9, 5]], 1, .4, M.CARPET, 0, 0, 8)); g.rotation.x = -PITCH; return g; },
};
const size = { link: [72, 72], here: [40, 56], seal: [28, 28], cap: [28, 104] };
export const names = Object.keys(scenes);
export async function render(name) {
  part = 2;
  const [w, h] = size[name] || [72, 72], sc = new THREE.Scene(); sc.add(scenes[name]());
  const cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 600);
  cam.position.set(0, Math.sin(PITCH) * 250, Math.cos(PITCH) * 250); cam.lookAt(0, 0, 0);
  if (!size[name]) { cam.top += 5; cam.bottom += 5; }                       // os korytarza (podloga z = 0) na y = 41 z 72
  cam.updateProjectionMatrix();
  const r = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
  r.setSize(w * S, h * S, false); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setClearColor(0, 0);
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  const key = new THREE.DirectionalLight(0xffffff, 1.95), v = new THREE.Vector3(-70, 110, 62); key.position.copy(v); key.castShadow = true;
  Object.assign(key.shadow.camera, { left: -70, right: 70, top: 70, bottom: -70, near: 1, far: 320 }); key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.002; key.shadow.normalBias = .35;
  sc.add(key, new THREE.HemisphereLight(0xffffff, 0x555555, .62));
  const mesh = []; sc.traverse((m) => m.isMesh && mesh.push(m));
  const out = {}, raw = (fs, un = () => ({})) => (m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: un(m), vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }', fragmentShader: fs });
  const pass = { lit: () => new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide }),
    id: raw('uniform vec2 id; void main(){ gl_FragColor = vec4(id, 0., 1.); }', (m) => ({ id: { value: new THREE.Vector2(m.userData.mat / 255, m.userData.part / 255) } })),
    nrm: raw('varying vec3 n; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = vec4(k * .5 + .5, 1.); }') };
  for (const [k, f] of Object.entries(pass)) { mesh.forEach((m) => { m.material = f(m); }); r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); }
  r.dispose(); r.forceContextLoss(); return out;
}
