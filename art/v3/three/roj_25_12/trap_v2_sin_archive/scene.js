// Archiwum Grzechów v2 – bryła pod 120 px: mało części, wszystkie grube. Stan `p` z frames.json. 1 jednostka = ok. 0,87 komórki;
// y w górę, +z do widza. Części ruchome nie rzucają cienia (nic nieruchomego nie zmienia tonu). Tarczę, znak pieczęci i błysk domalowuje pack.py.
import * as THREE from 'three';
const N = 120, S = 6, yaw = .1, RAD = Math.PI / 180;
let moving = [], parts = {}, next = 1, pairs = [], marks = {};
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
const idMat = (id) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id / 255 } },
  vertexShader: 'void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
  fragmentShader: 'uniform float id; void main(){ float d = gl_FragCoord.z * 255.; gl_FragColor = vec4(id, floor(d)/255., fract(d), 1.); }' });
function add(to, geo, mat, x = 0, y = 0, z = 0, id = 0) {
  if (!id) { id = next++; parts[id] = mat; }
  const m = new THREE.Mesh(geo, lit); m.castShadow = m.receiveShadow = true; m.position.set(x, y, z);
  pairs.push([m, idMat(id)]); to.add(m); m.pid = id; return m;
}
const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);
const cyl = (r, h, n = 24, r2 = r) => new THREE.CylinderGeometry(r2, r, h, n);
// tabliczki stoją równolegle do obiektywu – ich krawędzie są na siatce poziome, bez schodka
const flat = (...a) => { const m = add(...a); m.rotation.y = yaw; return m; };
const disc = (r, h, n = 32) => cyl(r, h, n).rotateX(Math.PI / 2);
function shape(pts, d) {
  const s = new THREE.Shape(); pts.forEach(([x, y], i) => s[i ? 'lineTo' : 'moveTo'](x, y));
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false });
}
function gear(r, teeth, d) {
  const q = []; for (let i = 0; i < teeth; i++) for (const [t, k] of [[0, .76], [.16, 1], [.5, 1], [.66, .76]]) { const a = (i + t) / teeth * 2 * Math.PI; q.push([Math.cos(a) * r * k, Math.sin(a) * r * k]); }
  return shape(q, d);
}
function build(p) {
  const g = new THREE.Group(), id = (m) => { const i = next++; parts[i] = m; return i; };
  // cokół: jeden gruby stopień z trzech ciosów + płyta
  [[-40, 33], [-4, 38], [35, 39]].forEach(([x, w]) => add(g, box(w, 7, 46), 'stone_d', x, 3.5, 0));
  add(g, box(104, 4, 38), 'iron_l', -2, 9, -2);
  // szafa
  const X = -15, W = 52, F = 13;
  add(g, box(W, 70, 24), 'wood_d', X, 46, 0);
  for (const s of [-1, 1]) add(g, box(7.5, 72, 9), 'iron', X + s * 25, 47, 9.5);
  add(g, box(W, 5, 7), 'iron', X, 13.5, 11);
  // cztery duże szufladki: jasna karteczka w mosiądzu
  for (let r = 0; r < 2; r++) for (let c = 0; c < 2; c++) {
    const x = X - 10.7 + c * 21.4, y = 22.5 + r * 14.4;
    add(g, box(20, 13, 4), 'wood', x, y, F + 1); flat(g, box(13.4, 7.6, 1.2), 'brass', x, y, F + 4.4); flat(g, box(9.8, 4.6, 1.2), 'paper', x, y, F + 5.4);
  }
  // wnęka: ciepły mrok i pięć grubych ksiąg
  add(g, box(44, 24, 1), 'ember', X, 68, F - .7);
  let bx = X - 21;
  [[8, 18, 'book_r'], [7, 15, 'book_b'], [8.6, 19, 'book_g'], [7, 16, 'book_r'], [8, 18, 'book_b']].forEach(([w, h, m]) => { add(g, box(w - .8, h, 6), m, bx + w / 2, 57 + h / 2, F + 2); bx += w + .6; });
  // szuflada kartoteki: czerwone emaliowane czoło w mosiądzu, grube karty
  const e = p.e, dr = new THREE.Group(); dr.position.set(X, 53, F + e); g.add(dr);
  add(dr, box(46, 13, 3), 'wood', 0, 0, 0); add(dr, box(48, 2.6, 4), 'iron_l', 0, 6.4, 0);
  for (const x of [-1, 1]) add(dr, box(2.4, 11, 30), 'wood', x * 21.8, -.4, -15);
  add(dr, box(42, 1, 30), 'wood_d', 0, -5, -15);
  flat(dr, box(33, 9.4, 1.4), 'brass', 0, -.6, 3.6); flat(dr, box(29.4, 6.2, 1.4), 'enamel', 0, -.6, 4.6); flat(dr, box(15, 2.3, 1.4), 'paper', 0, -.6, 5.6);
  for (let i = 0; i < 3; i++) for (let s = 0; s < 3; s++) {
    const z = -4 - i * 7, on = -z < e + 1, c = add(dr, box(12.6, 12, 2.4), 'paper', -13.6 + s * 13.6, 3.6 + [0, 1.8, .8][(i + s) % 3] + ((i + s * 2) % 3 === 1 ? p.bob : 0), z); c.rotation.x = -.1; c.visible = on;
  }
  // dach i wielka lakowa pieczęć – znak rodziny
  add(g, box(W + 13, 6, 34), 'iron', X, 83, 0); add(g, box(W + 9, 2.6, 30), 'iron_l', X, 87, 0);
  add(g, shape([[-25, 0], [25, 0], [16, 8], [13, 19], [6, 26], [-6, 26], [-13, 19], [-16, 8]], 10), 'iron', X, 87, 0);
  for (const s of [-1, 1]) { add(g, box(6, 9, 6), 'iron_l', X + s * 28, 90, 8); add(g, cyl(4.4, 6, 4, .4).rotateY(Math.PI / 4), 'brass', X + s * 28, 97.5, 8); }
  add(g, disc(13, 3), 'brass', X, 99.5, 11);
  const sl = id('wax'); add(g, disc(10.8, 3), 'wax', X, 99.5, 13, sl); marks.seal = [X, 99.5, 14.6];
  // ramię z proporcem
  add(g, box(24, 4, 4), 'iron_l', -52, 80, 5); add(g, new THREE.SphereGeometry(3, 10, 8), 'brass', -64.5, 80, 5);
  add(g, shape([[-7, 0], [7, 0], [7, -36], [0, -28], [-7, -36]], .8), 'cloth', -55, 78, 7).castShadow = false; id('cross');   // krzyż rysuje pack.py
  // sorter: słup, stopa z manometrem, koło 8 kart (oś do widza)
  const cx = 35, cy = 63;
  add(g, box(14, 48, 12), 'iron', cx, 34, -3); add(g, box(26, 24, 18), 'iron', cx, 23, 6); add(g, box(29, 4, 21), 'iron_l', cx, 36, 6);
  add(g, disc(11, 3), 'brass', cx, 23.5, 16.5); add(g, disc(9, 1.6), 'dial', cx, 23.5, 18.4); marks.dial = [cx, 23.5, 19.2]; marks.wheel = [cx, cy, 6];
  const wh = new THREE.Group(); wh.position.set(cx, cy, 6); g.add(wh);
  for (let i = 0; i < 8; i++) {
    const w = new THREE.Group(); w.rotation.z = i * Math.PI / 4 + p.wh * RAD; wh.add(w);
    const gone = i === 2 && p.slot === null, o = i === 2 ? p.slot || 0 : 0;
    const c = add(w, box(14, 9, 2.4), 'paper_w', 17.2 + o, 0, 0), t = add(w, box(4, 9.2, 2.8), 'enamel', 22.6 + o, 0, 0); c.visible = t.visible = !gone;
  }
  const g1 = add(wh, gear(13, 8, 4), 'brass', 0, 0, 2); g1.rotation.z = p.wh * RAD;
  add(wh, disc(7.6, 3), 'iron', 0, 0, 7); add(wh, disc(4.6, 4), 'enamel', 0, 0, 8.4);
  // karta grzechu w locie (czerwona pieczątka)
  const [x, y, z, a, b] = p.card || [0, 0, 0, 0, 0], fl = new THREE.Group(); fl.position.set(x, y, z); fl.rotation.set(-.1, b, a); fl.visible = !!p.card; g.add(fl);
  add(fl, box(19, 14, 1.4), 'paper_l'); add(fl, disc(4.4, 1.6), 'mark_r', 0, 0, .6);
  moving = []; for (const m of [dr, wh, fl]) m.traverse((q) => { if (q.pid) { moving.push(q.pid); q.castShadow = false; } });
  return g;
}
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.setClearColor(0, 0); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-69, 69, 69, -69, 1, 500);
const el = .33, c = new THREE.Vector3(-3, 61.8, 0);
cam.position.set(c.x + Math.sin(yaw) * Math.cos(el) * 250, c.y + Math.sin(el) * 250, c.z + Math.cos(yaw) * Math.cos(el) * 250); cam.lookAt(c);
window.api = {
  get parts() { return parts; }, get moving() { return moving; },
  get marks() { return Object.fromEntries(Object.entries(marks).map(([k, v]) => { const q = new THREE.Vector3(...v).project(cam); return [k, [(q.x + 1) * N / 2, (1 - q.y) * N / 2]]; })); },
  render(f) {
    parts = {}; next = 1; pairs = [];
    const sc = new THREE.Scene(), g = build(f), o = {}; sc.add(g);
    const snap = (k) => { r.render(sc, cam); o[k] = r.domElement.toDataURL('image/png'); };
    const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0); key.castShadow = true;
    Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 }); key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .6;
    const hemi = new THREE.HemisphereLight(0xffffff, 0x303030, .8); sc.add(key, key.target, hemi); snap('lit'); sc.remove(key, hemi);
    const lights = (l) => l.map(([x, y, z, k]) => { const p = new THREE.PointLight(0xffffff, k, 0, 2); p.position.set(x, y, z); sc.add(p); return p; });
    const a = lights([[-15, 99, 30, 150]]); snap('red'); sc.remove(...a);
    lights([[-28, 70, 38, 170], [-15, 70, 38, 170], [-2, 70, 38, 170]]); snap('burst');
    for (const [m, q] of pairs) m.material = q; snap('id');
    return o;
  } };
window.ready = true;
