// Destylator Ektoplazmy: bryła 3D, 1 jednostka = 1 px kratki 120×120. Przebiegi: id, normalna, światło główne, czerwień, zieleń.
import * as THREE from 'three';
const G = 120, S = 8;
const M = { stone: 1, stone2: 2, iron: 3, iron2: 4, pot: 5, brass: 6, liquid: 7, glass: 8, bubble: 9, dial: 10, needle: 11,
  cloth: 12, ecto: 13, ember: 14, chain: 15, cross: 16, pipe: 17, pot2: 18 };
const HOT = new Set([7, 8, 9, 13, 14]);            // nie rzucają cienia, świecą same
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);

// f – klatka, n – liczba klatek pętli; klatka 0 spoczynku = sprite trap_ecto_still.png
function build(work, f, n) {
  const TH = f / n * Math.PI * 2, W1 = (v) => ((v % 1) + 1) % 1;
  const g = new THREE.Group();
  const add = (geo, id, x = 0, y = 0, z = 0) => {
    const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData.id = id;
    m.castShadow = !HOT.has(id); m.receiveShadow = !HOT.has(id); g.add(m); return m;
  };
  const box = (x0, y0, x1, y1, z0, z1, id) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), id, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
  const cyl = (x, z, y0, y1, r, id, r2 = r, n = 40) => add(new THREE.CylinderGeometry(r2, r, y1 - y0, n), id, x, (y0 + y1) / 2, z);
  const lathe = (x, z, prof, id) => add(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r, y)), 56), id, x, 0, z);
  const ball = (x, y, z, r, id) => add(new THREE.SphereGeometry(r, 20, 14), id, x, y, z);
  const tube = (p, r, id) => { const c = new THREE.CurvePath(); for (let i = 1; i < p.length; i++) c.add(new THREE.LineCurve3(p[i - 1], p[i])); return add(new THREE.TubeGeometry(c, p.length * 10, r, 18), id); };
  const collar = (x, y, z, r, h, axis, id) => { const m = add(new THREE.CylinderGeometry(r, r, h, 8), id, x, y, z); if (axis === 'x') m.rotation.z = Math.PI / 2; m.rotation.y += Math.PI / 8 * (axis === 'y'); return m; };
  const bend = (cx, cy, z, R, a0, a1, r, id) => tube([...Array(13)].map((_, i) => { const a = a0 + (a1 - a0) * i / 12; return V(cx + Math.cos(a) * R, cy + Math.sin(a) * R, z); }), r, id);

  // cokół: bloki w dwóch warstwach
  let k = 0;
  for (const [x0, x1] of [[-58, -39], [-39, -17], [-17, 6], [6, 28], [28, 45], [45, 58]]) { box(x0 + .3, -1, x1 - .3, 6 - (k % 3 === 1 ? .6 : 0), -14, 18 - (k % 2) * .9, k++ % 2 ? M.stone : M.stone2); }
  box(-55, 6, 54, 9.5, -14, 15.5, M.iron);
  for (const x of [-52, -39, -26, -13, 0, 13, 26, 39, 51]) ball(x, 7.8, 15.6, 1.1, M.iron2);

  // kocioł
  const C = -12, cz = 2;
  lathe(C, cz, [[0, 14], [8, 14.4], [14, 17], [19, 22], [21.5, 29], [21.5, 34], [19.5, 40], [16.5, 44]], M.pot);
  lathe(C, cz, [[21.6, 34], [22.9, 34.4], [22.9, 37], [20.6, 38.6]], M.iron2);
  lathe(C, cz, [[16.2, 43], [16, 47], [19, 48], [19, 51.5], [16.4, 51.5], [15, 48.5]], M.pot2);
  cyl(C, cz, 48, 49, 15.6, M.ecto);
  for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2 + .2; ball(C + Math.cos(a) * 22.6, 35.6, cz + Math.sin(a) * 22.6, 1.1, M.iron2); }
  for (const a of [.55, 1.57 + 1.02]) { const x = C + Math.cos(a) * 15, z = cz + Math.sin(a) * 13; tube([V(x, 22, z), V(x + Math.cos(a) * 4, 15, z + 2), V(x + Math.cos(a) * 5, 9.5, z + 3)], 2.3, M.iron2); ball(x + Math.cos(a) * 5, 10.5, z + 3, 2.8, M.iron2); }
  for (const s of [-1, 1]) { const m = add(new THREE.TorusGeometry(4, 1.2, 10, 24), M.iron2, C + s * 17, 28, cz + 15); m.rotation.y = s * .8; ball(C + s * 17, 32, cz + 15.4, 1.8, M.iron2); }
  // żar pod kotłem
  for (let i = 0; i < 9; i++) ball(C - 10 + i * 2.5, 10.4 + (i % 3) * .7, cz + 9 + (i % 2) * 3, 2.1, M.ember);

  // kolba: podstawa, szkło, płyn, pręty, głowica
  const flask = (x, z, r, y0, y1, lvl) => {
    cyl(x, z, 9.5, y0 - 3, r + 4, M.iron, r + 3.4); cyl(x, z, y0 - 3, y0, r + 2.4, M.brass);
    cyl(x, z, y0, lvl, r, M.liquid); cyl(x, z, lvl, y1, r, M.glass);
    for (const a of [.28, .72, 1.28, 1.72]) { const px = x + Math.cos(a * Math.PI) * (r + 2), pz = z + Math.sin(a * Math.PI) * (r + 2); cyl(px, pz, y0 - 3, y1 + 1, 1.15, M.iron2, 1.15, 12); }
    cyl(x, z, y1, y1 + 2, r + 2.4, M.brass); cyl(x, z, y1 + 2, y1 + 6, r + 4.2, M.iron, r + 4.2, 12);
    lathe(x, z, [[r + 2.6, y1 + 6], [r + 1.6, y1 + 9], [r - 2, y1 + 11.5], [3, y1 + 13], [0, y1 + 13]], M.pot2);
    for (let i = 0; i < 12; i++) { const a = (i + .5) / 12 * Math.PI * 2; ball(x + Math.cos(a) * (r + 4.2), y1 + 4, z + Math.sin(a) * (r + 4.2), .95, M.iron2); }
  };
  flask(-45, 2, 6.2, 17, 51, work ? 40 : 37);
  tube([V(-45, 62, 2), V(-45, 80, 2)], 1.7, M.pipe); collar(-45, 66, 2, 3.2, 2.4, 'y', M.brass); collar(-45, 80, 2, 3.8, 4, 'y', M.iron2); lathe(-45, 2, [[3, 82], [2, 85], [.4, 90]], M.iron);
  flask(33, 0, 9.4, 18, 64, work ? 51 : 46);

  // rura: z głowicy w górę, łukiem w lewo, wylot nad kotłem
  const P = M.pipe, r = 3.7;
  tube([V(33, 76, 0), V(33, 93, 0)], r, P); bend(26, 93, 0, 7, 0, Math.PI / 2, r, P);
  tube([V(26, 100, 0), V(14, 100, 0)], r, P); bend(14, 93, 0, 7, Math.PI / 2, Math.PI, r, P); tube([V(7, 93, 0), V(7, 85, 0)], r, P);
  collar(33, 80, 0, 6, 3.4, 'y', M.iron2); collar(33, 90.5, 0, 5.2, 2.4, 'y', M.brass); collar(20, 100, 0, 5.8, 3.6, 'x', M.iron2); collar(7, 92, 0, 5, 2, 'y', M.brass);
  cyl(7, 0, 84.5, 87.5, 6.4, M.iron2, 6.4, 12); cyl(7, 0, 80.5, 84.5, 4.4, M.pipe); cyl(7, 0, 78.4, 80.5, 5.6, M.brass);
  for (let i = 0; i < 8; i++) { const a = (i + .5) / 8 * Math.PI * 2; ball(7 + Math.cos(a) * 6.2, 86, Math.sin(a) * 6.2, .9, M.iron2); }
  // koło zaworu na łuku
  const w = add(new THREE.TorusGeometry(4, .9, 8, 24), M.brass, 20, 100, 8); collar(20, 100, 6, 1.3, 1.3, 'x', M.brass);
  // obrót: praca 270° na pętlę (krok 33,75°, więc kierunek jest czytelny); szprychy bez cienia, żeby łuk rury stał w miejscu
  const wa = work ? -f / n * Math.PI * 1.5 : 0;
  for (const a of [wa, wa + Math.PI / 2]) { const c = Math.cos(a) * 4, q = Math.sin(a) * 4; const sp = tube([V(20 - c, 100 - q, 8), V(20 + c, 100 + q, 8)], .7, M.brass); if (work) sp.castShadow = false; }

  // drąg z proporcem
  tube([V(34, 88, -2), V(56, 90.8, -2)], 1.6, M.iron2); ball(56, 90.8, -2, 2.4, M.iron2); collar(47, 89.6, -2, 2.5, 1.6, 'x', M.brass);
  const sh = new THREE.Shape([[48, 89], [57, 90], [57, 62], [55.4, 58], [54.4, 61], [52.6, 50], [50.8, 60], [49.6, 56], [48, 62]].map(([x, y]) => new THREE.Vector2(x, y)));
  const cg = new THREE.ExtrudeGeometry(sh, { depth: .6, bevelEnabled: false, steps: 1 }); add(cg, M.cloth, 0, 0, 0);
  const cr = [box(52, 68, 53.2, 83, .7, 1.2, M.cross), box(50, 77, 55.2, 78.2, .7, 1.2, M.cross)];
  const sway = Math.sin(TH) * (work ? 2.2 : 1.5);
  for (const m of [g.children[g.children.length - 3], ...cr]) { const p = m.geometry.attributes.position; for (let i = 0; i < p.count; i++) p.setX(i, p.getX(i) + sway * Math.pow(Math.max(0, 89 - p.getY(i) - m.position.y) / 39, 1.4)); }

  // zegar na słupku
  const gx = 14.5, gy = 31, gz = 16;
  box(gx - 3.6, 9.5, gx + 3.6, 20, gz - 6, gz + 0, M.iron); cyl(gx, gz - 3, 20, 26, 1.8, M.brass);
  const rim = add(new THREE.CylinderGeometry(7.4, 7.4, 4, 40), M.iron2, gx, gy, gz - 2); rim.rotation.x = Math.PI / 2;
  const br = add(new THREE.TorusGeometry(6.2, .9, 10, 40), M.brass, gx, gy, gz + .3);
  const dl = add(new THREE.CylinderGeometry(5.6, 5.6, .6, 40), M.dial, gx, gy, gz); dl.rotation.x = Math.PI / 2;
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; const t = add(new THREE.BoxGeometry(1, 1, .4), M.needle, gx + Math.cos(a) * 4.5, gy + Math.sin(a) * 4.5, gz + .6); }
  const na = work ? .7 + Math.sin(TH) * .55 : 2.2, nd = add(new THREE.BoxGeometry(4.6, 1.25, .5), M.needle, gx + Math.cos(na) * 1.6, gy + Math.sin(na) * 1.6, gz + 1); nd.rotation.z = na;
  // cienka rura za zegarem i kolanka po bokach
  tube([V(14, 9, 0), V(14, 58, 0)], 1.8, P); bend(11.5, 58, 0, 2.5, 0, Math.PI, 1.8, P); collar(14, 48, 0, 3, 2, 'y', M.brass);
  tube([V(46, 26, 4), V(51, 26, 4)], 2, P); bend(51, 23, 4, 3, Math.PI / 2, 0, 2, P); tube([V(54, 23, 4), V(54, 9, 4)], 2, P); collar(54, 12, 4, 3.4, 3, 'y', M.iron2);
  tube([V(-54, 24, 4), V(-54, 9, 4)], 1.8, P); tube([V(-54, 24, 4), V(-49, 24, 4)], 1.8, P); ball(-54, 24, 4, 2.4, M.iron2); collar(-54, 12, 4, 3, 2.4, 'y', M.iron2);

  // bąble: wznoszą się od dna do lustra płynu; [x, y w klatce 0, promień, okrążenia na pętlę]
  const bub = work ? [[32, 42, 3.4, 1], [36.5, 33, 2.4, 1], [29.5, 25, 2, 1], [35, 23, 1.7, 2], [-45.5, 31, 2.2, 1], [-43.5, 22, 1.6, 1]] : [[35, 35, 1.7, 1], [30.5, 27, 1.2, 1], [-44.5, 27, 1.2, 1]];
  for (const [x, y, q, k] of bub) {
    const lo = 21, hi = (x > 0 ? (work ? 51 : 46) : (work ? 40 : 37)) - q * .6, t = W1((y - lo) / (hi - lo) + k * f / n);
    ball(x + (f ? Math.sin(t * 9 + x) - Math.sin((y - lo) / (hi - lo) * 9 + x) : 0) * .6, lo + (hi - lo) * t, x > 0 ? 9 : 8, work ? q * (.6 + .4 * t) : q, M.bubble);
  }
  // pęcherze na powierzchni: praca – rosną i pękają, spoczynek – oddychają
  const eb = work ? [[-19, 3.8, 9, 0], [-8, 4.4, 6, .4], [-13, 3.2, 13, .7], [-23, 2.8, 5, .2]] : [[-15, 2.6, 9, 0], [-6, 2, 8, 0]];
  eb.forEach(([x, q, z, p], i) => ball(x, 49.5, z, work ? q * (.35 + .65 * W1(p + f / n)) : q * (1 + Math.sin(TH * (i ? -1 : 1)) * .35), M.ecto));
  return g;
}

const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
r.setSize(G * S, G * S); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
const cam = new THREE.OrthographicCamera(-60, 60, 60, -60, 1, 600);
const T = .24, ty = 50.5; cam.position.set(0, ty + Math.sin(T) * 250, Math.cos(T) * 250); cam.lookAt(0, ty, 0);

function render(work, f, n) {
  const g = build(work, f, n), out = {}, first = g.children[0].id;
  const scene = new THREE.Scene(); scene.add(g);
  const shot = (n) => { r.render(scene, cam); out[n] = r.domElement.toDataURL('image/png'); };
  g.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(m.userData.id / 255, ((m.id - first) % 250 + 1) / 255, 0, THREE.LinearSRGBColorSpace), side: THREE.DoubleSide }); }); shot('id');
  const nm = new THREE.MeshNormalMaterial({ side: THREE.DoubleSide }); g.traverse((m) => { if (m.isMesh) m.material = nm; }); shot('nrm');
  const zm = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: 'varying float d; void main(){ vec4 p = modelViewMatrix*vec4(position,1.); d = p.z; gl_Position = projectionMatrix*p; }', fragmentShader: 'varying float d; void main(){ gl_FragColor = vec4(clamp((d+300.)/100.,0.,1.),0.,0.,1.); }' });
  g.traverse((m) => { if (m.isMesh) m.material = zm; }); shot('z');
  const lm = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: .55, metalness: .1, side: THREE.DoubleSide }); g.traverse((m) => { if (m.isMesh) m.material = lm; });
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -95, right: 95, top: 95, bottom: -95, near: 1, far: 420 }); key.shadow.normalBias = .6;
  const amb = new THREE.HemisphereLight(0xffffff, 0x444444, .75), key2 = [key, key.target, amb];
  scene.add(...key2); shot('key'); scene.remove(...key2);
  const P = (x, y, z, i, d) => { const l = new THREE.PointLight(0xffffff, i, d, 1.4); l.position.set(x, y, z); return l; };
  const red = [P(-12, 12, 21, 42, 36), P(-25, 14, 17, 18, 26), P(1, 14, 17, 18, 26), P(33, 34, 17, 60, 32), P(-45, 27, 14, 40, 24), P(22, 30, 9, 40, 24)];
  scene.add(...red); shot('red'); scene.remove(...red);
  const grn = [P(-12, 60, 6, 130, 46), P(-10, 78, 8, 60, 40)]; scene.add(...grn); shot('grn');
  g.traverse((m) => m.isMesh && m.geometry.dispose()); key.shadow.dispose();
  return out;
}
window.api = { render }; window.ready = true;
