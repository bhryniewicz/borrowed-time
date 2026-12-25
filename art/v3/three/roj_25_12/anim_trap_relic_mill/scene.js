// Młyn Relikwii: 1 jednostka = 1 komórka (2 px gry). y w górę, +z do widza. Każda część ma numer i nazwę materiału.
import * as THREE from 'three';
const N = 120, S = 6;
let parts = {}, next = 1, pairs = [];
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
// Poza klatki: spoczynek (6) = kołysanie korby i proporca wokół pozy 0; praca (8) = pełny obrót, 45° na klatkę.
const HIT = 5, OCT = Math.PI / 4;
export function pose(tape, k) {
  if (tape === 'idle') {
    const s = (1 - Math.cos(k / 6 * 2 * Math.PI)) / 2;            // 0 → 1 → 0, klatka 0 = dzisiejszy sprite
    return { work: false, run: 0, lift: 0, big: .05 - s * .2, crank: -.75 - s * .2, pin: .1 + s * .3, needle: .5 - s * .35, drop: 0,
      sway: Math.sin(k / 6 * 2 * Math.PI) };
  }
  const near = [0, 0, .3, .7, 1, 0, .2, 0][k];                     // kamień podjeżdża na bryle i siada w klatce HIT
  return { work: true, run: .27 + k * OCT, lift: .7 + near * 1.1, big: .26 - k * OCT, crank: -2.35 - k * OCT, pin: .5 + k * OCT * 3 / 8,
    needle: -.8 - near * .5, drop: [0, 0, 0, 0, .6, -1.2, -.6, 0][k], sway: 1.3 * Math.sin(k / 8 * 2 * Math.PI) };
}
const MOVE = { idle: ['big', 'pin', 'crank', 'cloth', 'needle'], work: ['run', 'big', 'pin', 'crank', 'cloth', 'needle', 'load'] };
function build(P) {
  const work = P.work, g = new THREE.Group(), mv = (n, ...ms) => ms.forEach((m) => m.traverse((q) => { q.mv = n; }));
  const bend = (m, x0) => {                                        // proporzec: góra stoi, dół się wychyla
    m.updateMatrix(); const p = m.geometry.attributes.position;
    for (let i = 0; i < p.count; i++) { const h = Math.max(0, (80 - (p.getY(i) + m.position.y)) / 34); p.setX(i, p.getX(i) + P.sway * 2.6 * h * Math.sqrt(h)); p.setY(i, p.getY(i) + Math.abs(P.sway) * .7 * h); }
    mv('cloth', m);
  };
  // podest: dwa stopnie z ciosów, żelazna opaska, okienko z żarem
  for (let i = 0; i < 6; i++) add(g, rough(box(16.4, 6, 48, 3, 1, 5), .9, i), 'stone_d', -42 + i * 16.8, 3, 0);
  for (let i = 0; i < 5; i++) add(g, rough(box(16, 5, 38, 3, 1, 4), .8, i + 9), 'stone_d', -34 + i * 17, 8.5, -2);
  // stół: cztery nogi, blat
  for (const x of [-25, 25]) for (const z of [-14, 13]) { add(g, box(6, 24, 6), 'iron', x, 22, z); add(g, box(8.4, 3, 8.4), 'iron_l', x, 12.6, z); }
  add(g, box(62, 5, 40), 'iron', 0, 34, 0);
  add(g, box(64, 1.8, 42), 'iron_l', 0, 36.8, 0);
  for (let i = 0; i < 7; i++) add(g, cyl(1.1, 1.2, 8).rotateX(Math.PI / 2), 'rivet', -27 + i * 9, 34, 20.6);
  // palenisko pod stołem (lewa noga) – wzorem okienek z arkuszy
  add(g, box(13, 17, 10), 'iron', -36, 19, 13); add(g, box(15, 2.4, 12), 'iron_l', -36, 28, 13);
  add(g, box(7.4, 9, .8), 'ember', -36, 19, 18.4);
  for (const x of [-37.6, -34.4]) add(g, box(1, 9, 1), 'iron', x, 19, 19.2);
  // kamień dolny, szczelina z żarem, kamień górny
  const bed = add(g, rough(cyl(31, 9, 40), .9, 2), 'stone', 0, 42.2, 0); bed.rotation.y = .1;
  add(g, cyl(27.5, 3, 40), 'glow', 0, 48, 0);
  const run = new THREE.Group(); run.position.y = 49.4 + P.lift; run.rotation.y = P.run; g.add(run);
  add(run, rough(cyl(30, 12, 40), .9, 5), 'stone_l', 0, 6, 0);
  const gr = next++, sg = next++; parts[gr] = 'groove'; parts[sg] = 'groove';
  for (let i = 0; i < 12; i++) {
    const a = i / 12 * 6.2832, b = add(run, box(15, .5, 1.3), 'groove', Math.cos(a) * 20.6, 12.25, Math.sin(a) * 20.6, gr); b.rotation.y = -a + .35;
    const c = add(run, box(.8, 8, 1.6), 'groove', Math.cos(a + .1) * 30, 6, Math.sin(a + .1) * 30, sg); c.rotation.y = -a - .1; c.rotation.x = .3;
  }
  // klamra spinająca pęknięcie: w spoczynku z tyłu (niewidoczna), w pracy pokazuje pełny obrót
  if (work) for (const [w, h, d, y, m] of [[1.4, 9.4, 11, 6, 'brass'], [1.8, 2, 3, 8.6, 'rivet'], [1.8, 2, 3, 3.4, 'rivet']]) {
    const a = -Math.PI / 2 - .16, q = add(run, box(w, h, d), m, Math.cos(a) * (30.6 + (m === 'rivet' ? .8 : 0)), y, Math.sin(a) * (30.6 + (m === 'rivet' ? .8 : 0))); q.rotation.y = -a;
  }
  // żelazna obręcz z klamrami i wieniec zębaty (mosiądz)
  add(run, new THREE.CylinderGeometry(30.8, 30.8, 2.6, 40, 1, true), 'iron_l', 0, 2.8, 0);
  add(run, gear(14, 18, 3.4, 5, 0).rotateX(Math.PI / 2), 'brass', 0, 14, 0);
  add(run, cyl(8, 5, 16), 'iron', 0, 16, 0); mv('run', run);
  // rynna i strużka proszku do skrzynki
  const sp = add(g, box(9, 2, 13), 'iron_l', 2, 37.6, 25); sp.rotation.x = .5;
  for (const x of [-2.6, 6.6]) { const q = add(g, box(1.4, 4.4, 13), 'iron', x, 38.8, 25); q.rotation.x = .5; }
  add(g, box(work ? 4 : 2.2, 17, 1.6), 'powder', 2, 25.5, 30.5);
  // skrzynka z amunicją
  const cr = new THREE.Group(); cr.position.set(3, 6, 28); g.add(cr);
  add(cr, box(32, 11, 1.6), 'wood', 0, 5.5, 9); add(cr, box(32, 11, 1.6), 'wood', 0, 5.5, -9);
  add(cr, box(1.6, 11, 18), 'wood', -16, 5.5, 0); add(cr, box(1.6, 11, 18), 'wood', 16, 5.5, 0);
  for (const x of [-12, 12]) add(cr, box(3, 11.6, 2.4), 'brass', x, 5.6, 9.2);
  add(cr, box(32, .7, 1.9), 'groove', 0, 5.6, 9.1);
  add(cr, box(4.4, 1.2, 2.6), 'mark', 0, 6.6, 9.4); add(cr, box(1.4, 6, 2.6), 'mark', 0, 5.6, 9.4);
  const heap = new THREE.SphereGeometry(1, 20, 10, 0, 6.2832, 0, Math.PI / 2); heap.scale(15.4, work ? 9.5 : 8, 8.4);
  add(cr, rough(heap, .9, 3), 'powder', 0, 8, 0);
  // rama: słupy, głowice, podwójna belka
  for (const x of [-38, 38]) {
    add(g, box(7, 82, 8), 'iron', x, 51, -3); add(g, box(9.6, 4, 10.6), 'iron_l', x, 62, -3);
    add(g, box(10, 5, 11), 'iron_l', x, 92, -3); add(g, cyl(3, 7, 8, .6), 'iron_l', x, 98, -3);
    const st = add(g, box(3, 18, 3), 'iron', x * .82, 80, -3); st.rotation.z = x > 0 ? -.8 : .8;
  }
  for (const z of [-15, 10]) { add(g, box(80, 5, 4), 'iron', 0, 87, z); }
  for (const x of [-20, 20]) add(g, box(4, 3, 30), 'iron_l', x, 90.4, -3);
  // lej (ostrosłup ścięty) z szyjką do oka żarna
  const hop = new THREE.Group(); hop.position.set(0, 0, -2); g.add(hop);
  add(hop, cyl(4, 17, 10, 5.4), 'brass', 0, 73, 0); add(hop, cyl(6.4, 2.4, 10), 'iron_l', 0, 78, 0);
  add(hop, new THREE.CylinderGeometry(24, 7, 22, 4, 1, true).rotateY(Math.PI / 4).scale(1, 1, .86), 'hopper', 0, 90.5, 0);
  for (const [w, d, x, z] of [[36.5, 2.2, 0, 14.8], [36.5, 2.2, 0, -14.8], [2.2, 31, 17.2, 0], [2.2, 31, -17.2, 0]]) add(hop, box(w, 3, d), 'iron_l', x, 101.6, z);
  const y0 = (work ? 99.5 : 101) + P.drop, n0 = hop.children.length;
  const pile = (r, h, m, x, z, sd) => { const q = new THREE.SphereGeometry(1, 12, 7, 0, 6.2832, 0, Math.PI / 2); q.scale(r, h, r * .9); add(hop, rough(q, 1.4, sd), m, x, y0, z); };
  // sól w bryłkach, srebrne sztabki, pęk ziół
  for (const [x, z, q, h] of [[-9, 4, 6, 4.5], [-3, 7, 6, 3.6], [-6, -4, 7, 6.5], [1, -2, 6, 5], [-12, -3, 4.5, 5]]) pile(q, h, 'salt', x, z, x);
  for (const [x, z, a, h] of [[7, 8, .4, 2], [11, 6, -.5, 2.4], [8.6, 6, .1, 4.6]]) { const q = add(hop, box(7.5, 2.6, 3.4), 'silver', x, y0 + h, z); q.rotation.set(.2, a, a * .4); }
  for (let i = 0; i < 9; i++) { const q = add(hop, new THREE.ConeGeometry(1.9, 9 + i % 3 * 2, 4), 'herb', 5 + i * 1.25, y0 + 5.5 + (i % 2) * 1.6, -7 + (i % 3) * 2); q.rotation.z = .5 - i * .16; }
  const bone = add(hop, cyl(1.3, 15, 8), 'bone', -8, y0 + 8, -1); bone.rotation.z = .55;
  for (const s of [-1.3, 1.3]) add(hop, new THREE.SphereGeometry(1.9, 10, 8), 'bone', -12 + s, y0 + 14.4 + s * .5, -1, bone.pid);
  mv('load', ...hop.children.slice(n0));
  // napęd z prawej: duże koło, zębnik, korba
  const ax = add(g, cyl(2, 26, 10).rotateX(Math.PI / 2), 'iron_l', 44, 58, 6); ax.castShadow = true;
  const big = add(g, gear(17, 14, 3.6, 3.6, 5), 'brass', 44, 58, 13); big.rotation.z = P.big; mv('big', big);
  const pin = add(g, gear(7, 8, 4.6, 2.4, 0), 'iron_l', 38, 36.6, 14); pin.rotation.z = P.pin; mv('pin', pin);
  add(g, cyl(1.8, 7, 8).rotateX(Math.PI / 2), 'brass', 38, 36.6, 16);
  add(g, cyl(4.4, 5, 12).rotateX(Math.PI / 2), 'iron_l', 44, 58, 17);
  const ck = new THREE.Group(); ck.position.set(44, 58, 21); ck.rotation.z = P.crank; g.add(ck);
  add(ck, box(3.4, 21, 2.4), 'iron_l', 0, 9.5, 0); add(ck, cyl(2, 10, 10).rotateX(Math.PI / 2), 'wood', 0, 18.5, 5); add(ck, cyl(2.5, 2, 10).rotateX(Math.PI / 2), 'brass', 0, 18.5, 10.5); mv('crank', ck);
  // lewa strona: ramię, proporzec, łańcuch, rura i manometr
  add(g, box(27, 3, 3), 'iron', -51, 84, -2); add(g, box(3.4, 5, 5), 'iron_l', -63, 84, -2);
  const sh = new THREE.Shape(), B = [[-6, 0], [6, 0], [6, -29], [4, -25], [2.4, -33], [.4, -28], [-1.6, -36], [-3.4, -28], [-6, -31]];
  B.forEach(([x, y], i) => sh[i ? 'lineTo' : 'moveTo'](x, y));
  const bn = add(g, new THREE.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false }), 'cloth', -55, 82.6, 0); bn.rotation.y = -.12; bend(bn);
  bend(add(g, box(1.8, 13, .6), 'cross', -55, 70, 2)); bend(add(g, box(7, 1.8, .6), 'cross', -55, 72.6, 2));
  add(g, box(13.6, 2, 3.4), 'iron_l', -55, 82, 1);
  tube(g, [[-38, 30, 12], [-46, 34, 10], [-47, 44, 8], [-47, 52, 6], [-40, 57, 3]], 2.2, 'iron_l');
  add(g, cyl(3.2, 2.4, 12), 'brass', -47, 45, 8);
  add(g, cyl(6, 3, 20).rotateX(Math.PI / 2), 'brass', -38, 70, 4); add(g, cyl(4.6, 1, 20).rotateX(Math.PI / 2), 'dial', -38, 70, 6);
  const nd = add(g, box(1.5, 5.6, .8), 'groove', -38 + (work ? 1.2 : -.8), 71.4, 7.4); nd.rotation.z = P.needle; mv('needle', nd);
  chain(g, 25, 83, 13, 4);
  return g;
}
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.setClearColor(0, 0); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-66, 66, 66, -66, 1, 500);
const el = .36, yaw = .16, c = new THREE.Vector3(-1.5, 53, 0);
cam.position.set(c.x + Math.sin(yaw) * Math.cos(el) * 250, c.y + Math.sin(el) * 250, c.z + Math.cos(yaw) * Math.cos(el) * 250); cam.lookAt(c);
// położenie z pozy bazowej (klatka 0 taśmy) – po nim pack.py próbkuje szum, więc plamy obracają się razem z częścią
function restMat(rest) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { rm: { value: rest } },
    vertexShader: 'attribute vec3 rest; uniform mat4 rm; varying vec2 v; void main(){ vec4 q = rm * vec4(rest,1.); v = q.xy * .5 + .5; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
    fragmentShader: 'varying vec2 v; void main(){ gl_FragColor = vec4(clamp(v,0.,1.), 0., 1.); }' });
}
const ghost = new THREE.MeshLambertMaterial({ colorWrite: false, depthWrite: false, side: THREE.DoubleSide });
function make(P) { parts = {}; next = 1; pairs = []; const g = build(P); g.updateMatrixWorld(true); return [g, pairs]; }
// bare = poza bazowa bez części ruchomych (ale z ich cieniem): źródło komórek nieruchomych odsłanianych w ruchu
window.api = { get parts() { return parts; }, render(tape, k, bare) {
  const [, base] = make(pose(tape, 0)), [g, cur] = make(pose(tape, bare ? 0 : k)), sc = new THREE.Scene(), o = {}; sc.add(g);
  const vp = new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse.copy(cam.matrixWorld).invert());
  const moving = cur.filter(([m]) => MOVE[tape].includes(m.mv)), f = tape === 'work';
  const snap = (n) => { r.render(sc, cam); o[n] = r.domElement.toDataURL('image/png'); };
  if (bare) moving.forEach(([m]) => { m.material = ghost; });
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0); key.castShadow = true;
  Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 }); key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .6;
  const hemi = new THREE.HemisphereLight(0xffffff, 0x303030, .75); sc.add(key, key.target, hemi); snap('lit');
  sc.remove(key, hemi); if (bare) moving.forEach(([m]) => { m.visible = false; });
  const pts = [[0, 48.6, 34, 110], [-15, 48.6, 31, 90], [15, 48.6, 31, 90], [-26, 48.6, 23, 60], [26, 48.6, 23, 60], [-36, 17, 25, 170]].map(([x, y, z, q]) => { const p = new THREE.PointLight(0xffffff, q * (f ? 1.5 : 1), 0, 2); p.position.set(x, y, z); return p; });
  sc.add(...pts); snap('red');
  for (const [m, q] of cur) m.material = q; snap('id');
  if (!bare) { cur.forEach(([m], i) => { const b = base[i][0]; m.geometry.setAttribute('rest', b.geometry.attributes.position); m.material = restMat(new THREE.Matrix4().multiplyMatrices(vp, b.matrixWorld)); }); snap('rest'); }
  const info = { parts, moving: [...new Set(moving.map(([m]) => m.pid))], group: Object.fromEntries(cur.map(([m]) => [m.pid, m.mv || ''])) };
  cur.forEach(([m]) => m.geometry.dispose()); return [o, info];
} };
window.ready = true;
