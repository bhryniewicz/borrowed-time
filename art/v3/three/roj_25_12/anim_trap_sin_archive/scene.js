// Archiwum Grzechów – animacja (bryła z trap_sin_archive). Ruch: stan `p` z frames.json. Liczba i kolejność części jest stała
// (zbędne są ukryte), więc numer części znaczy to samo w każdej klatce. 1 jednostka = ok. 1 komórka (2 px gry). y w górę, +z do widza. Każda część ma numer i nazwę materiału.
import * as THREE from 'three';
const N = 120, S = 6;
let moving = [], parts = {}, next = 1, idMats = [], pairs = [];
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
function idMat(id) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id / 255 } },
    vertexShader: 'void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
    fragmentShader: 'uniform float id; void main(){ float d = gl_FragCoord.z * 255.; gl_FragColor = vec4(id, floor(d)/255., fract(d), 1.); }' });
}
function add(to, geo, mat, x = 0, y = 0, z = 0, id = 0) {
  if (!id) { id = next++; parts[id] = mat; }
  const m = new THREE.Mesh(geo, lit); m.castShadow = m.receiveShadow = true; m.position.set(x, y, z);
  pairs.push([m, idMat(id)]); to.add(m); m.pid = id; return m;
}
const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);
const cyl = (r, h, n = 24, r2 = r) => new THREE.CylinderGeometry(r2, r, h, n);
function rough(g, k, seed) {               // ociosany kamień: przesunięcie wierzchołków zależne od położenia
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const a = [p.getX(i), p.getY(i), p.getZ(i)].map((v) => Math.round(v * 10) / 10);
    const h = (n) => { const s = Math.sin(a[0] * 12.99 + a[1] * 78.2 + a[2] * 37.7 + n * 11.3 + seed) * 43758.5; return (s - Math.floor(s) - .5) * k; };
    p.setXYZ(i, a[0] + h(1), a[1] + h(2) * .6, a[2] + h(3));
  }
  g.computeVertexNormals(); return g;
}
function gear(r, teeth, d, hole, spokes) {
  const s = new THREE.Shape(), h = r * .17 + .8;
  for (let i = 0; i < teeth; i++) for (const [t, q] of [[0, r - h], [.18, r], [.5, r], [.68, r - h]]) {
    const a = (i + t) / teeth * Math.PI * 2; s[i || t ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
  }
  for (let i = 0; i < spokes; i++) {
    const a0 = (i + .16) / spokes * 6.2832, a1 = (i + .84) / spokes * 6.2832, p = new THREE.Path();
    p.absarc(0, 0, r - h - 2.4, a0, a1, false); p.absarc(0, 0, hole + 1.6, a1, a0, true); p.closePath(); s.holes.push(p);
  }
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 6 }).translate(0, 0, -d / 2);
}
function tube(to, pts, r, mat) {
  return add(to, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), false, 'centripetal'), 40, r, 10), mat);
}
function chain(to, x, y, z, n) {
  const id = next++; parts[id] = 'chain';
  for (let i = 0; i < n; i++) { const m = add(to, new THREE.TorusGeometry(2, .8, 6, 10).scale(i % 2 ? .45 : 1, 1.35, 1), 'chain', x, y - i * 4, z, id); }
}
const RAD = Math.PI / 180;
function build(p) {
  const g = new THREE.Group(), id = (m) => { const i = next++; parts[i] = m; return i; };
  // cokół z ciosów
  for (let i = 0; i < 7; i++) add(g, rough(box(15.4, 6, 48, 3, 1, 5), .9, i), 'stone_d', -48 + i * 16, 3, 0);
  for (let i = 0; i < 6; i++) add(g, rough(box(15.6, 5, 38, 3, 1, 4), .8, i + 9), 'stone_d', -40 + i * 16, 8.5, -2);
  // szafa: korpus z drewna w żelaznej klatce
  const X = -13, W = 52, F = 14;
  add(g, box(W, 78, 26), 'wood_d', X, 50, 0);
  for (const x of [-1, 1]) {
    add(g, box(6, 80, 7), 'iron', X + x * 26, 51, 11); add(g, box(6, 80, 7), 'iron', X + x * 26, 51, -11);
    add(g, box(8.4, 5, 9.4), 'iron_l', X + x * 26, 13.5, 11.5); add(g, box(8, 3.4, 9), 'iron_l', X + x * 26, 60.4, 11.4);
    add(g, box(3, 11, 3), 'iron_l', X + x * 27, 97, 9); add(g, cyl(2.6, 6, 6, .3), 'iron_l', X + x * 27, 105, 9);
  }
  add(g, box(W, 4, 5), 'iron', X, 13, 12.5);
  add(g, box(W + 10, 5, 34), 'iron', X, 90, 0); add(g, box(W + 14, 2.6, 37), 'iron_l', X, 93.6, 0);
  const rv = id('rivet');
  for (let i = 0; i < 6; i++) add(g, cyl(1.1, 1.4, 8).rotateX(Math.PI / 2), 'rivet', X - 25 + i * 10, 90, 17.4, rv);
  for (const x of [-26, 26]) for (const y of [23, 36, 49, 71, 81]) add(g, cyl(1, 1.4, 8).rotateX(Math.PI / 2), 'rivet', X + x, y, 14.8, rv);
  // szufladki 3 x 3: czoło, mosiężna ramka z karteczką, gałka
  const pl = id('brass'), pp = id('bone'), kn = id('brass');
  for (let r = 0; r < 3; r++) for (let c = 0; c < 3; c++) {
    const x = X - 15.4 + c * 15.4, y = 20.6 + r * 11.4, o = (r * 5 + c * 3) % 4 === 1 ? 2.4 : 0;
    add(g, box(14, 10, 3 + o), 'wood', x, y, F + o / 2);
    add(g, box(7.4, 4.4, 1), 'brass', x, y + 1.9, F + o + 1.8, pl); add(g, box(5.2, 2.2, 1), 'bone', x, y + 1.9, F + o + 2.2, pp);
    add(g, box(3, 2, 2.6), 'brass', x, y - 2.7, F + o + 2.4, kn);
  }
  for (let r = 0; r < 4; r++) add(g, box(46, 1.4, 4), 'iron', X, 14.9 + r * 11.4, F - .6);
  // szuflada kartoteki na całą szerokość – wysunięta, pełna kart
  const e = p.e, dr = new THREE.Group(); dr.position.set(X, 55, F + e); g.add(dr);
  add(dr, box(45, 11, 2.4), 'wood', 0, 0, 0); add(dr, box(46.4, 1.8, 3.2), 'iron_l', 0, 5.4, 0);
  for (const x of [-1, 1]) { add(dr, box(1.8, 10, e + 4), 'wood', x * 21.6, -.4, -e / 2); add(dr, box(5, 11.6, 3), 'iron_l', x * 20.4, 0, .2); }
  add(dr, box(42, 1, e + 2), 'wood_d', 0, -4.6, -e / 2);
  add(dr, box(15, 5.6, 1), 'brass', 0, .8, 1.6); add(dr, box(12, 3.2, 1), 'bone', 0, .8, 2);
  add(dr, box(9, 1.8, 3), 'brass', 0, -4, 2.6);
  const n = Math.min(8, 1 + Math.floor((e - 1) / 3.1)), tab = id('mark_r');
  for (let i = 0; i < 8; i++) for (let s = 0; s < 3; s++) {
    const z = -2.8 - i * 3.1, up = [0, 1.6, .6, 2.2, .9, 1.7, .3, 1.2][(i + s * 3) % 8] + ((i * 2 + s) % 5 === 2 ? p.bob : 0);
    const q = add(dr, box(12.2, 11, 1), i % 3 === 1 ? 'bone' : 'card', -13.2 + s * 13.2, 2.6 + up, z); q.rotation.x = -.12; q.visible = i < n;
    if ((i + s) % 3 === 0) { const t = add(dr, box(4, 2.6, 1.2), 'mark_r', -13.2 + s * 13.2 + (i % 2 ? 3 : -3), 9.2 + up, z - .6, tab); t.visible = i < n; }
  }
  // wnęka z księgami
  add(g, box(45, 23, 1), 'groove', X, 75.5, F - .6); add(g, box(48, 2.4, 8), 'iron_l', X, 63, F + 1);
  let bx = X - 21.6; const pg = id('bone'), bd = id('brass');
  [[5, 19, 'book_r'], [4, 16, 'book_b'], [6, 20, 'book_g'], [4, 17, 'book_r'], [3.6, 14, 'bone'], [5.4, 19, 'book_b'], [5, 16, 'book_r'], [4, 18, 'book_g']].forEach(([w, h, m], i) => {
    add(g, box(w - .3, h, 5), m, bx + w / 2, 64.2 + h / 2, F + 1.5);
    if (m !== 'bone') for (const k of [.2, .78]) add(g, box(w - .2, 1.2, 5.4), 'brass', bx + w / 2, 64.2 + h * k, F + 1.7, bd);
    bx += w;
  });
  const lean = add(g, box(4.4, 18, 5), 'book_r', bx + 4.2, 73, F + 1.5); lean.rotation.z = .24;
  // szczyt: gzymsik, pieczęć, lampa z czerwonym szkłem
  const gs = new THREE.Shape(); [[-21, 0], [21, 0], [12, 6], [8, 14], [-8, 14], [-12, 6]].forEach(([x, y], i) => gs[i ? 'lineTo' : 'moveTo'](x, y));
  add(g, new THREE.ExtrudeGeometry(gs, { depth: 9, bevelEnabled: false }), 'iron', X, 94.6, 4);
  add(g, cyl(6, 2.4, 24).rotateX(Math.PI / 2), 'iron_l', X, 101, 13.4);
  const sl = id('glow'); add(g, new THREE.TorusGeometry(4, .8, 6, 24), 'glow', X, 101, 15.2, sl); add(g, box(1.4, 7, .8), 'glow', X, 101, 15.2, sl); add(g, box(7, 1.4, .8), 'glow', X, 101, 15.2, sl);
  add(g, cyl(9.4, 3, 12), 'iron_l', X, 109.6, 6); add(g, cyl(6.6, 13, 14), 'glass', X, 117, 6);
  const cg = id('iron'); for (let i = 0; i < 4; i++) { const a = i * 1.5708 + .95; add(g, box(1.5, 13, 1.5), 'iron', X + Math.cos(a) * 7.6, 117, 6 + Math.sin(a) * 7.6, cg); }
  add(g, cyl(9.4, 4.4, 12, 3), 'iron_l', X, 125, 6); add(g, cyl(1.6, 5, 8, .3), 'iron_l', X, 128.6, 6);
  // ramię z proporcem i łańcuchem
  add(g, box(28, 3, 3), 'iron', -52, 83, 4); add(g, box(3.4, 5, 5), 'iron_l', -65, 83, 4);
  const sh = new THREE.Shape(), B = [[-5.4, 0], [5.4, 0], [5.4, -27], [3.6, -23], [2, -31], [.2, -26], [-1.6, -33], [-3.2, -26], [-5.4, -29]];
  B.forEach(([x, y], i) => sh[i ? 'lineTo' : 'moveTo'](x, y));
  add(g, new THREE.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false }), 'cloth', -57, 81.6, 5);
  add(g, box(1.6, 12, .6), 'cross', -57, 69, 6.6); add(g, box(6.4, 1.6, .6), 'cross', -57, 71.6, 6.6); add(g, box(12.6, 2, 3.4), 'iron_l', -57, 81, 6);
  chain(g, -47, 80, 6, 4);
  // sorter: stojak, bęben z kartami (oś do widza), pierścień, piasta
  const cx = 38, cy = 65, ph = p.wh * RAD;
  for (const z of [-6, 14]) { for (const s of [-1, 1]) { const q = add(g, box(4.4, 44, 4), 'iron', cx + s * 8, 32, z); q.rotation.z = s * .3; } }
  add(g, box(34, 5, 30), 'iron', cx, 13, 5); add(g, box(35, 1.8, 31), 'iron_l', cx, 16, 5);
  add(g, box(10, 5, 26), 'iron_l', cx, 54, 4);
  const dm = new THREE.Group(); dm.position.set(cx, cy, 5); g.add(dm);
  add(dm, cyl(8, 15, 20).rotateX(Math.PI / 2), 'iron', 0, 0, 0);
  for (let i = 0; i < 16; i++) {
    const a = i / 16 * 6.2832 + ph, w = new THREE.Group(); w.rotation.z = a; dm.add(w);
    const cd = add(w, box(12, 1.5, 13), i % 4 === 1 ? 'bone' : 'card', 14.4 + (i === 2 ? p.slot || 0 : 0), 0, 0); if (i === 2 && p.slot === null) cd.visible = false;
    if (i % 4 === 0) add(w, box(2.6, 1.9, 5), 'mark_r', 20.8, 0, 3);
  }
  const rg = add(dm, new THREE.RingGeometry(9, 12.4, 28), 'brass', 0, 0, 8.6);
  add(dm, new THREE.TorusGeometry(11, 1.5, 6, 28), 'brass', 0, 0, 8.4, rg.pid);
  for (let i = 0; i < 4; i++) { const q = add(dm, box(20, 2.2, 1.6), 'iron_l', 0, 0, 9); q.rotation.z = i * Math.PI / 4 + ph; }
  add(dm, cyl(4.2, 5, 12).rotateX(Math.PI / 2), 'brass', 0, 0, 11);
  // przekładnia i korba
  const g1 = add(g, gear(12.4, 12, 3.4, 3, 4), 'brass', cx - 3, 37, 19); g1.rotation.z = p.g * RAD;
  const g2 = add(g, gear(8, 8, 3.4, 2, 0), 'iron_l', cx + 14.6, 28.4, 19); g2.rotation.z = -p.g * 1.5 * RAD + .3;
  add(g, cyl(3.2, 5, 10).rotateX(Math.PI / 2), 'iron_l', cx - 3, 37, 21);
  const ck = new THREE.Group(); ck.position.set(cx + 14.6, 28.4, 23); ck.rotation.z = p.ck; g.add(ck);
  add(ck, box(3.4, 17, 2.4), 'iron_l', 0, 7, 0); add(ck, cyl(2.1, 10, 10).rotateX(Math.PI / 2), 'wood', 0, 14.6, 5); add(ck, cyl(2.8, 3, 10).rotateX(Math.PI / 2), 'brass', 0, 0, 1);
  // zsuwnia z bębna do szafy, tacka z kartami, palenisko
  const ch = add(g, box(15, 1.8, 13), 'iron_l', 17, 75, 8); ch.rotation.z = .42; const c2 = add(g, box(15, 4, 1.6), 'iron', 17, 76, 14.6); c2.rotation.z = .42;
  add(g, box(12, 11, 7), 'iron', cx - 12, 21, 22); add(g, box(13.6, 2, 8.6), 'iron_l', cx - 12, 27, 22); add(g, box(7, 6.4, .8), 'ember', cx - 12, 20.6, 26);
  for (const x of [-1.6, 1.6]) add(g, box(.9, 6.4, 1), 'iron', cx - 12 + x, 20.6, 26.8);
  // karta grzechu w locie: z koła nad zsuwnią do szuflady
  const [x, y, z, a, b] = p.card || [0, 0, 0, 0, 0], fl = new THREE.Group(); fl.position.set(x, y, z); fl.rotation.set(-.15, b, a); fl.visible = !!p.card; g.add(fl);
  add(fl, box(15, 11, 1), 'bone_l'); add(fl, box(8, 1.8, 1.4), 'mark_r', 0, 1.6, .6); add(fl, box(1.8, 6, 1.4), 'mark_r', 0, 0, .6);
  moving = []; for (const m of [dr, dm, fl, ck, g1, g2]) m.traverse((q) => q.pid && moving.push(q.pid));   // do kontroli drgań w pack.py
  return g;
}
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.setClearColor(0, 0); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-69, 69, 69, -69, 1, 500);
const el = .36, yaw = .16, c = new THREE.Vector3(-3, 59.5, 0);
cam.position.set(c.x + Math.sin(yaw) * Math.cos(el) * 250, c.y + Math.sin(el) * 250, c.z + Math.cos(yaw) * Math.cos(el) * 250); cam.lookAt(c);
window.api = { get parts() { return parts; }, get moving() { return moving; }, render(f) {
  parts = {}; next = 1; pairs = [];
  const sc = new THREE.Scene(), g = build(f), o = {}; sc.add(g);
  const snap = (k) => { r.render(sc, cam); o[k] = r.domElement.toDataURL('image/png'); };
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0); key.castShadow = true;
  Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 }); key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .6;
  const hemi = new THREE.HemisphereLight(0xffffff, 0x303030, .75); sc.add(key, key.target, hemi); snap('lit');
  sc.remove(key, hemi);
  const pts = [[-13, 114, 22, 260], [-13, 101, 22, 60], [26, 20, 33, 170]].map(([x, y, z, k]) => { const p = new THREE.PointLight(0xffffff, k, 0, 2); p.position.set(x, y, z); return p; });
  sc.add(...pts); snap('red'); sc.remove(...pts);
  for (const x of [-26, -13, 0]) { const q = new THREE.PointLight(0xffffff, 150, 0, 1.9); q.position.set(x, 71, 33); sc.add(q); } snap('burst');   // błysk w szufladzie
  for (const [m, q] of pairs) m.material = q; snap('id');
  return o;
} };
window.ready = true;
