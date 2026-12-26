// Odznaka ukończenia „brama i kłódka sali”: 1 jednostka = 1 px ikony 48×52 (środek kadru = 0,0; y w górę).
// Dwa przebiegi: `col` (barwa z alfą) i `id` (numer części – do kresek między częściami w pack.py).
import * as THREE from 'three';
const W = 48, H = 52, S = 32;   // 1536×1664
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);

// ---------- faktura odlewu (szum -> bump) ----------
function noiseTex(n, seed, oct) {
  let s = seed; const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  const f = new Float32Array(n * n);
  for (const [cell, amp] of oct) {
    const m = n / cell, g = Array.from({ length: m * m }, rnd);
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
      const u = x / cell, v = y / cell, i = Math.floor(u), j = Math.floor(v), a = u - i, b = v - j;
      const q = (p) => p * p * (3 - 2 * p), G = (k, l) => g[((l + m) % m) * m + ((k + m) % m)];
      f[y * n + x] += amp * ((G(i, j) * (1 - q(a)) + G(i + 1, j) * q(a)) * (1 - q(b)) + (G(i, j + 1) * (1 - q(a)) + G(i + 1, j + 1) * q(a)) * q(b));
    }
  }
  const d = new Uint8Array(n * n * 4); f.forEach((v, i) => { d[i * 4] = d[i * 4 + 1] = d[i * 4 + 2] = Math.min(255, v * 255); d[i * 4 + 3] = 255; });
  const t = new THREE.DataTexture(d, n, n); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(.05, .05);
  t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; return t;
}
const cast = noiseTex(256, 77, [[64, .3], [32, .3], [16, .25], [8, .15]]);

// ---------- otoczenie i światła ----------
const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0);
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
function envMap() {
  const s = new THREE.Scene(); s.background = new THREE.Color(0x08080c);
  const p = (x, y, z, w, h, c, k) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: 2 })); m.position.set(x, y, z); m.lookAt(0, 0, 0); s.add(m); };
  p(-6, 7, 6, 6, 4, 0xfff0e8, 9); p(8, 1, 3, 1.4, 9, 0xa9b0d8, 4); p(-8, -2, 2, 1, 7, 0xc7c0dc, 2.5); p(0, -8, 4, 9, 2, 0x6a5570, 1.5); p(2, 9, -4, 8, 2, 0xd8d8ff, 5);
  return new THREE.PMREMGenerator(r).fromScene(s, .03).texture;
}
const env = envMap();

// ---------- materiały ----------
let ID = 0; const flats = [];
const M = (o) => new THREE.MeshPhysicalMaterial({ envMap: env, ...o });
const mats = {
  iron: M({ color: 0x3a3944, metalness: .8, roughness: .52, bumpMap: cast, bumpScale: 5, envMapIntensity: .9 }),
  ironHi: M({ color: 0x6a6978, metalness: .9, roughness: .42, bumpMap: cast, bumpScale: 2.5, envMapIntensity: .95 }),
  lock: M({ color: 0x565563, metalness: .8, roughness: .5, bumpMap: cast, bumpScale: 5, envMapIntensity: 1 }),
  bars: M({ color: 0x2b2a33, metalness: .8, roughness: .55, bumpMap: cast, bumpScale: 2, envMapIntensity: .65 }),
  hole: new THREE.MeshBasicMaterial({ color: 0x060508 }),
  steel: M({ color: 0xa9b0c2, metalness: 1, roughness: .42, bumpMap: cast, bumpScale: 1.2, envMapIntensity: 1, side: 2 }),
  cloth: M({ color: 0x9a0f18, metalness: 0, roughness: .9, sheen: .35, sheenColor: new THREE.Color(0xff3a30), sheenRoughness: .6, side: 2, envMapIntensity: .8 }),
  clothDark: M({ color: 0x2a0a12, metalness: 0, roughness: .9, side: 2, envMapIntensity: .3 }),
};
function add(g, geo, mat, id) { const m = new THREE.Mesh(geo, mat); m.castShadow = m.receiveShadow = true; m.userData.id = id; g.add(m); return m; }
const ext = (shape, depth, bevel, seg = 5) => { const g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: true, bevelSize: bevel, bevelThickness: bevel, bevelOffset: -bevel, bevelSegments: seg, curveSegments: 48 }); return g; };

// ---------- kształty ----------
/** Ostrołuk: połowa szerokości w, dół y0, nasada y1, szczyt y2. */
function arch(P, w, y0, y1, y2) {
  const k = (y2 - y1);
  P.moveTo(-w, y0); P.lineTo(w, y0); P.lineTo(w, y1);
  P.bezierCurveTo(w, y1 + k * .5, w * .55, y1 + k * .84, 0, y2);
  P.bezierCurveTo(-w * .55, y1 + k * .84, -w, y1 + k * .5, -w, y1); P.closePath(); return P;
}
function rrect(x, y, w, h, c) { // prostokąt o ściętych rogach
  const s = new THREE.Shape(); s.moveTo(x + c, y); s.lineTo(x + w - c, y); s.lineTo(x + w, y + c); s.lineTo(x + w, y + h - c); s.lineTo(x + w - c, y + h); s.lineTo(x + c, y + h); s.lineTo(x, y + h - c); s.lineTo(x, y + c); s.closePath(); return s;
}
const circle = (R, inner) => { const s = new THREE.Shape(); s.absarc(0, 0, R, 0, Math.PI * 2, false); if (inner) { const h = new THREE.Path(); h.absarc(0, 0, inner, 0, Math.PI * 2, true); s.holes.push(h); } return s; };
const rivet = (g, x, y, z, R, id, mat = mats.ironHi) => { const m = add(g, new THREE.SphereGeometry(R, 24, 12, 0, 7, 0, Math.PI / 2), mat, id); m.rotation.x = Math.PI / 2; m.position.set(x, y, z); m.scale.y = .7; };

function gate(g) {
  // rama ostrołukowa w dwóch schodkach + rowek
  const a = arch(new THREE.Shape(), 16, -22, 3, 19.5); a.holes.push(arch(new THREE.Path(), 12.2, -17.6, 3, 15.4)); add(g, ext(a, 2.4, .8), mats.iron, 1);
  const b = arch(new THREE.Shape(), 15, -21, 3, 18.4); b.holes.push(arch(new THREE.Path(), 13.8, -19.4, 3, 17)); const bm = add(g, ext(b, .5, .35), mats.ironHi, 1); bm.position.z = 2.9;
  // próg z cokołami
  const sill = add(g, ext(rrect(-17.6, -23.6, 35.2, 5.6, 1.4), 4, .8), mats.iron, 2);
  for (const x of [-14.8, -5, 5, 14.8]) rivet(g, x, -20.8, 4.7, 1.05, 2);
  for (const [x, y] of [[-13.8, -11], [-13.8, -2], [13.8, -11], [13.8, -2]]) rivet(g, x, y, 3.4, 1.15, 1);
  // krata
  for (const x of [-8.6, 0, 8.6]) { const L = x ? 32 : 14, m = add(g, new THREE.CylinderGeometry(1.05, 1.05, L, 6), mats.bars, 3); m.position.set(x, -20 + L / 2, .6); m.rotation.y = .5; }
  for (const y of [-14.6]) { const m = add(g, new THREE.BoxGeometry(25, 1.9, 1.3), mats.bars, 3); m.position.set(0, y, 1.6); for (const x of [-8.6, 0, 8.6]) rivet(g, x, y, 2.2, .85, 3); }
  // zwornik: ucho klucza (trójliść)
  const t = (x, y) => { const m = add(g, new THREE.TorusGeometry(1.75, .82, 14, 40), mats.ironHi, 4); m.position.set(x, y, 2.2); };
  t(-2.3, 20); t(2.3, 20); t(0, 22.8);
  const col = add(g, ext(rrect(-2.6, 15.8, 5.2, 3.4, .8), 3.6, .5), mats.iron, 4); col.position.z = .3;
}
function lock(g, lvl, o) {
  const z = 3.4;
  // pałąk
  const c = new THREE.CurvePath(); c.add(new THREE.LineCurve3(V(-6, 3), V(-6, 8)));
  const half = new THREE.CatmullRomCurve3([V(-6, 3), V(-6, 5.5), V(-6, 8), V(-5.2, 11), V(-3, 13.2), V(0, 14), V(3, 13.2), V(5.2, 11), V(6, 8), V(6, 5.5), V(6, 3)], false, 'centripetal');
  add(g, new THREE.TubeGeometry(half, 90, 1.6, 20), mats.ironHi, 5).position.z = z + 1.6;
  for (const x of [-6, 6]) { const m = add(g, new THREE.CylinderGeometry(2.15, 2.3, 1.5, 28), mats.iron, 6); m.position.set(x, 5.9, z + 1.6); }
  // korpus: dół zaokrąglony jak tarcza
  const s = new THREE.Shape(); s.moveTo(-10.4, 5.4); s.lineTo(10.4, 5.4); s.lineTo(10.4, -4.4); s.bezierCurveTo(10.4, -9.6, 5.6, -11.6, 0, -12.4); s.bezierCurveTo(-5.6, -11.6, -10.4, -9.6, -10.4, -4.4); s.closePath();
  add(g, ext(s, 3.6, 1.1, 6), mats.lock, 7).position.z = z;
  for (const [x, y] of [[-7.9, 3.4], [7.9, 3.4], [-7.6, -7], [7.6, -7]].slice(0, lvl === 1 ? 4 : 2)) rivet(g, x, y, z + 4.6, .95, 7);
  const f = z + 4.7, cy = -2.9;
  if (lvl === 1) {
    const e = add(g, ext(circle(6.6, 5.2), 1.3, .5), mats.ironHi, 8); e.position.set(0, cy, f - .2);
    const d = add(g, new THREE.CylinderGeometry(5.2, 5.2, .4, 48), mats.ironHi, 24); d.rotation.x = Math.PI / 2; d.position.set(0, cy, f - .1);
    const k = new THREE.Shape(); k.absarc(0, 1.3, 2.75, -Math.PI * .3, Math.PI * 1.3, false); k.lineTo(-2.6, -4); k.lineTo(2.6, -4); k.closePath();
    const m = add(g, new THREE.ShapeGeometry(k, 32), mats.hole, 9); m.position.set(0, cy, f + .35);
  } else {
    const R = 6.9;
    const e = add(g, new THREE.TorusGeometry(R, 1.0, 18, 64), mats.steel, 8); e.position.set(0, cy, f);
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + .52; rivet(g, Math.cos(a) * R, cy + Math.sin(a) * R, f + .85, .62, 8, mats.steel); }
    const back = add(g, new THREE.CircleGeometry(R, 48), new THREE.ShaderMaterial({ uniforms: { k: { value: o.ghost } },
      vertexShader: 'varying vec2 p; void main(){ p = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
      fragmentShader: 'varying vec2 p; uniform float k; void main(){ float d = length(p - vec2(0.,-.6)) / 6.9; vec3 c = mix(vec3(.17,.42,.2), vec3(.025,.06,.045), smoothstep(.1,.95,d)); gl_FragColor = vec4(c * (.35 + .65 * k), 1.); }' }), 9);
    back.position.set(0, cy, f - .1);
    ghost(g, 0, cy, f + .2, o);
  }
}
function ghost(g, x, y, z, o) {
  if (o.ghost <= 0) return;
  // duszek: kapturek z ogonkiem-płomykiem, falbana na dole
  const s = new THREE.Shape(); s.moveTo(-3.3, -3.6);
  s.bezierCurveTo(-3.7, -1, -3.5, 2.2, -1.5, 3.4); s.bezierCurveTo(-.7, 3.9, .2, 4.2, 1.3, 5.1); s.bezierCurveTo(1.3, 4.2, 1.7, 3.7, 2.2, 3.1); s.bezierCurveTo(3.7, 1.6, 3.6, -1.4, 3.3, -3.6);
  s.quadraticCurveTo(2.7, -4.6, 2.1, -3.4); s.quadraticCurveTo(1.1, -4.9, 0, -3.5); s.quadraticCurveTo(-1.1, -4.9, -2.1, -3.4); s.quadraticCurveTo(-2.7, -4.6, -3.3, -3.6);
  const k = o.ghost, m = add(g, ext(s, .5, .55, 6), new THREE.ShaderMaterial({ uniforms: { k: { value: o.hot } },
    vertexShader: 'varying vec3 p; varying vec3 n; void main(){ p = position; n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
    fragmentShader: 'varying vec3 p; varying vec3 n; uniform float k; void main(){ vec3 q = normalize(n); float l = .5 + .5 * dot(q, normalize(vec3(-.6,.7,.5))); vec3 c = mix(vec3(.12,.40,.17), vec3(.66,.98,.60), smoothstep(-4.4,3.2,p.y) * .8 + l * .5 - .3); c = mix(c, vec3(.93,1.,.88), k); gl_FragColor = vec4(c, 1.); }' }), 10);
  m.castShadow = false; m.position.set(x, y - .2, z); m.scale.setScalar((.35 + .65 * k) * 1.16);
  if (k > .5) for (const sx of [-1, 1]) {
    const e = add(g, new THREE.CircleGeometry(1.25, 28), mats.hole, 11); e.scale.set(k * .95, 1.35 * k, 1); e.rotation.z = -sx * .42; e.position.set(x + sx * 1.75 * k, y + 1 * k, z + 1.3);
    const arm = add(g, new THREE.CapsuleGeometry(.62 * k, 1.1 * k, 6, 14), m.material, 10); arm.castShadow = false; arm.rotation.z = -sx * .9; arm.position.set(x + sx * 4.3 * k, y - 1.1 * k, z + .3);
  }
  if (k < .5) return;
  const jaw = add(g, new THREE.CircleGeometry(.75, 28), mats.hole, 11); jaw.scale.set(.8 * k, 1.25 * k, 1); jaw.position.set(x, y - 2.1 * k, z + 1.3);
}
function leaf(len, w) {
  // liść: dwa gładkie stoki, ostry nerw pośrodku (osobne wierzchołki po obu stronach)
  const n = 24, p = [], ix = [];
  for (const sd of [-1, 1]) for (let i = 0; i <= n; i++) { const t = i / n, hw = w * Math.pow(Math.max(0, Math.sin(Math.PI * Math.pow(t, .75))), .8) + (i === n ? 0 : .06), bend = Math.sin(t * 2.4) * 1.1;
    for (let j = 0; j <= 4; j++) { const u = j / 4; p.push(sd * hw * u, t * len + u * u * .5, bend + .75 - 1.3 * u + .25 * Math.sin(u * 3.1)); } }
  for (let k = 0; k < 2; k++) for (let i = 0; i < n; i++) for (let j = 0; j < 4; j++) { const a = k * (n + 1) * 5 + i * 5 + j, t = [a, a + 1, a + 6, a, a + 6, a + 5]; ix.push(...(k ? t : t.reverse())); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setIndex(ix); g.computeVertexNormals(); return g;
}
function wreath(g, grow) {
  if (grow <= 0) return;
  const cy = -3.5, rx = 17.8, ry = 18.6, N = 7, a0 = -1.36, a1 = .5;
  for (const sx of [-1, 1]) {
    const at = (t) => { const a = a0 + (a1 - a0) * t; return V(sx * Math.cos(a) * rx, cy + Math.sin(a) * ry, 5.4); };
    const pts = []; for (let i = 0; i <= 24; i++) pts.push(at(i / 24 * grow));
    add(g, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 60, .55, 10), mats.steel, 12);
    for (let i = 0; i < N; i++) {
      const t = (i + .15) / N, k = Math.min(1, Math.max(0, (grow - t) * 7)); if (k <= 0) continue;
      const p = at(t), q = at(t + .02), dir = Math.atan2(q.y - p.y, q.x - p.x) - Math.PI / 2;
      for (const s of [1, -1]) {
        const m = add(g, leaf(s === sx ? 6.6 : 7.6, s === sx ? 1.75 : 2), mats.steel, 13 + (i % 3) + (s > 0 ? 3 : 0));
        m.position.copy(p); m.position.z += (s === sx ? .2 : .6) + i * .04; m.rotation.z = dir + s * (s === sx ? .62 : .5); m.scale.setScalar(k * (1 - i * .035));
      }
    }
    const p = at(grow), q = at(grow - .02); const m = add(g, leaf(6.4, 1.7), mats.steel, 19); m.position.copy(p); m.rotation.z = Math.atan2(p.y - q.y, p.x - q.x) - Math.PI / 2;
  }
}
function pennant(g, u) {
  if (u <= 0) return;
  const top = -12.6, L = 12.6 * u, w = 5.4, nx = 60, ny = 40, z0 = 9.2, p = [], uv = [], ix = [];
  const zz = (x, v) => z0 + Math.sin(x * 1.05 + v * 2.2 + .5) * 1.25 * (.3 + v) - v * .4;
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) { const x = (i / nx * 2 - 1) * w, v = j / ny; const cut = Math.max(0, 1 - Math.abs(x) / w) * 3.6 * u + (Math.sin(x * 4.1) * .35 + Math.sin(x * 9.7) * .2) * u; // jaskółczy ogon
    p.push(x * (1 - .04 * v), top - v * (L - cut), zz(x, v)); uv.push(i / nx, v); }
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i; ix.push(a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2); }
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); geo.setIndex(ix); geo.computeVertexNormals();
  add(g, geo, mats.cloth, 20);
  const rod = add(g, new THREE.CylinderGeometry(.75, .75, 13, 16), mats.steel, 21); rod.rotation.z = Math.PI / 2; rod.position.set(0, top, z0);
  for (const x of [-6.8, 6.8]) { const b = add(g, new THREE.SphereGeometry(1.25, 24, 16), mats.steel, 21); b.position.set(x, top, z0); }
  if (u > .7) { // godło: dziurka od klucza
    const y = top - 2.4, z = z0 + 2, e = (geo, x, yy) => { const m = add(g, geo, mats.clothDark, 22); m.position.set(x, yy, z); m.castShadow = false; };
    e(new THREE.CircleGeometry(1.75, 28), 0, y - .6); const t = new THREE.Shape(); t.moveTo(-.7, 0); t.lineTo(.7, 0); t.lineTo(1.5, -4.2); t.lineTo(-1.5, -4.2); e(new THREE.ShapeGeometry(t), 0, y - 1.2);
  }
}
function gem(g, k) { if (k <= 0) return; const m = add(g, new THREE.SphereGeometry(1.5 * k, 28, 18), M({ color: 0xb3172a, roughness: .15, metalness: .1, clearcoat: 1, emissive: 0x7a0a18, emissiveIntensity: .8 }), 23); m.position.set(0, 20.9, 3.4); m.scale.z = .6; }

const STATES = {
  l1: { lvl: 1 }, l2: { lvl: 2, wreath: 1, pen: 1, ghost: 1, hot: 0, gem: 1 },
  g0: { lvl: 1 }, g1: { lvl: 2, wreath: 0, pen: 0, ghost: .3, hot: 1, gem: 0 }, g2: { lvl: 2, wreath: .42, pen: .15, ghost: .75, hot: .9, gem: .5 },
  g3: { lvl: 2, wreath: .8, pen: .55, ghost: 1.08, hot: .6, gem: 1 }, g4: { lvl: 2, wreath: 1, pen: 1, ghost: 1.04, hot: .25, gem: 1 },
};
window.api = { render(name) {
  const o = STATES[name], g = new THREE.Group(), sc = new THREE.Scene();
  gate(g); lock(g, o.lvl, o); if (o.lvl > 1) { wreath(g, o.wreath); pennant(g, o.pen); gem(g, o.gem); }
  g.scale.setScalar(.955); g.position.y = -.35; sc.add(g);
  const key = new THREE.DirectionalLight(0xfff1ea, 3.1); key.position.set(-26, 34, 44); key.castShadow = true;
  Object.assign(key.shadow.camera, { left: -32, right: 32, top: 32, bottom: -32, near: 5, far: 120 }); key.shadow.mapSize.set(2048, 2048); key.shadow.radius = 5; key.shadow.bias = -.0008; key.shadow.normalBias = .12;
  const fill = new THREE.DirectionalLight(0x8f8fc0, .8); fill.position.set(30, -6, 40);
  const rim = new THREE.DirectionalLight(0xc9d2ff, 2.4); rim.position.set(24, 22, -10);
  sc.add(key, fill, rim, new THREE.AmbientLight(0x9a90b0, .35));
  if (o.ghost) { const l = new THREE.PointLight(0x7dff7a, 150 * o.ghost, 26, 1.8); l.position.set(0, -2.6, 12); sc.add(l); }
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 200); cam.position.set(0, 0, 100);
  r.toneMapping = THREE.NoToneMapping; r.render(sc, cam); const col = r.domElement.toDataURL('image/png');
  g.traverse((m) => { if (m.isMesh) m.material = new THREE.ShaderMaterial({ side: 2, uniforms: { i: { value: m.userData.id / 32 } }, vertexShader: 'void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }', fragmentShader: 'uniform float i; void main(){ gl_FragColor = vec4(vec3(i),1.); }' }); });
  r.shadowMap.enabled = false; r.render(sc, cam); r.shadowMap.enabled = true;
  return { col, id: r.domElement.toDataURL('image/png') };
} };
