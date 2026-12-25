// Destylator Ektoplazmy v2 – uproszczony pod 120 px. 1 jednostka = 1 px kratki 120×120.
// Ruszają się tylko: koło zaworu, wskazówka, proporzec, pęcherze (bez rzucania cienia). Płyn, bąble, mgłę i znak maluje pack.py.
import * as THREE from 'three';
const G = 120, S = 8;
const M = { stone: 1, stone2: 2, iron: 3, iron2: 4, pot: 5, brass: 6, liquid: 7, dial: 10, needle: 11, cloth: 12, ecto: 13, ember: 14, cross: 16, pipe: 17, pot2: 18, enamel: 19, zone: 20 };
const HOT = new Set([7, 13, 14, 11, 12, 16, 20]);
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const NEEDLE = [150, 128, 88, 40, 8, 22, 70, 122];     // praca, stopnie; klatka 0 = spoczynek

function build(work, f, n) {
  const g = new THREE.Group(), TH = f / n * Math.PI * 2;
  const add = (geo, id, x = 0, y = 0, z = 0) => {
    const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData.id = id;
    m.castShadow = !HOT.has(id); m.receiveShadow = !HOT.has(id); g.add(m); return m;
  };
  const box = (x0, y0, x1, y1, z0, z1, id) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), id, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
  const cyl = (x, z, y0, y1, r, id, r2 = r, n = 40) => add(new THREE.CylinderGeometry(r2, r, y1 - y0, n), id, x, (y0 + y1) / 2, z);
  const lathe = (x, z, prof, id) => add(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r, y)), 56), id, x, 0, z);
  const ball = (x, y, z, r, id) => add(new THREE.SphereGeometry(r, 20, 14), id, x, y, z);
  const tube = (p, r, id) => { const c = new THREE.CurvePath(); for (let i = 1; i < p.length; i++) c.add(new THREE.LineCurve3(p[i - 1], p[i])); return add(new THREE.TubeGeometry(c, p.length * 10, r, 18), id); };
  const bend = (cx, cy, z, R, a0, a1, r, id) => tube([...Array(13)].map((_, i) => { const a = a0 + (a1 - a0) * i / 12; return V(cx + Math.cos(a) * R, cy + Math.sin(a) * R, z); }), r, id);
  const disc = (x, y, z, r, h, id) => { const m = add(new THREE.CylinderGeometry(r, r, h, 48), id, x, y, z); m.rotation.x = Math.PI / 2; return m; };

  // cokół: cztery duże bloki i jedna gruba płyta, bez nitów
  [[-52, -27], [-27, 2], [2, 28], [28, 51]].forEach(([a, b], i) => box(a + .4, -1, b - .4, 6.5, -14, 18 - (i % 2), i % 2 ? M.stone : M.stone2));
  box(-49, 6.5, 48, 10.5, -14, 15.5, M.iron);

  // kocioł: duży, jedna gruba obręcz, szeroki kołnierz
  const C = -24, cz = 2;
  lathe(C, cz, [[0, 16], [10, 16.4], [17, 19.5], [22, 25], [24, 32], [23.6, 38], [21, 44], [18.5, 47]], M.pot);
  lathe(C, cz, [[18.2, 46], [18, 49], [22.5, 50], [22.5, 55], [18.6, 55], [17, 51]], M.pot2);
  cyl(C, cz, 51.4, 52.4, 18, M.ecto);
  for (const s of [-1, 1]) { tube([V(C + s * 15, 24, 12), V(C + s * 19, 16, 13), V(C + s * 20, 10, 14)], 3.1, M.iron2); }
  for (let i = 0; i < 9; i++) ball(C - 12 + i * 3, 11.8 + (i % 3) * 1.1, cz + 10 + (i % 2) * 3, 3, M.ember);
  // emaliowana tarcza ze znakiem rodziny
  disc(C, 33, 26, 11.6, 3, M.brass); disc(C, 33, 27.4, 9.7, 2, M.enamel);

  // kolba: jedna, gruba, dwa pręty
  const F = 27;
  cyl(F, 0, 10.5, 16, 14, M.iron, 13); cyl(F, 0, 16, 19, 12.4, M.brass);
  cyl(F, 0, 19, 59, 10, M.liquid);
  for (const s of [-1, 1]) cyl(F + s * 11.4, 3, 16, 60, 1.8, M.iron2, 1.8, 12);
  cyl(F, 0, 59, 62, 12.4, M.brass); cyl(F, 0, 62, 66.5, 14, M.iron, 14);
  lathe(F, 0, [[12, 66.5], [10.5, 70], [7, 73], [5, 74], [0, 74]], M.pot2);

  // rura: gruba, jeden łuk, wylot-dzwon nad kotłem
  const P = M.pipe, r = 4.8, X = -10, top = 91;
  tube([V(F, 72, 0), V(F, top - 9, 0)], r, P); bend(F - 9, top - 9, 0, 9, 0, Math.PI / 2, r, P);
  tube([V(F - 9, top, 0), V(X + 9, top, 0)], r, P); bend(X + 9, top - 9, 0, 9, Math.PI / 2, Math.PI, r, P);
  cyl(F, 0, 74, 78, 7, M.brass); cyl(X, 0, 79.5, 83, 6.6, M.brass); lathe(X, 0, [[5, 79.5], [5.6, 78], [8.4, 75], [8.4, 73], [6.8, 73]], M.iron2);

  // koło zaworu: czerwona emalia, 4 szprychy. Praca: 180° na 8 klatek = 22,5° (1/4 podziałki), pętla domyka się i nie cofa
  const wx = 9, wy = top + 1, wz = 9;
  add(new THREE.TorusGeometry(8.6, 1.9, 12, 40), M.enamel, wx, wy, wz);
  const wa = Math.PI / 4 - (work ? f * Math.PI / 8 : 0);
  for (const a of [wa, wa + Math.PI / 2]) { const c = Math.cos(a) * 8, q = Math.sin(a) * 8, sp = tube([V(wx - c, wy - q, wz), V(wx + c, wy + q, wz)], 1.35, M.enamel); sp.castShadow = false; }
  const hub = ball(wx, wy, wz + 1.5, 2.9, M.brass); hub.castShadow = false;

  // proporzec: krótki drąg, szeroka tkanina, gruby krzyż
  tube([V(F + 4, 76, -2), V(52, 76, -2)], 1.9, M.iron2); ball(52.4, 76, -2, 2.5, M.brass);
  const sh = new THREE.Shape([[40, 75], [52, 75], [52, 42], [46, 49], [40, 42]].map(([x, y]) => new THREE.Vector2(x, y)));
  const cl = [add(new THREE.ExtrudeGeometry(sh, { depth: .6, bevelEnabled: false, steps: 1 }), M.cloth), box(45, 55, 47, 71, .7, 1.2, M.cross), box(42, 64, 50, 66, .7, 1.2, M.cross)];
  const sway = Math.sin(TH) * (work ? 2.4 : 1.6);
  cl.forEach((m, k) => { const p = m.geometry.attributes.position; for (let i = 0; i < p.count; i++) p.setX(i, p.getX(i) + (k ? Math.round(sway * .45) : sway * Math.pow(Math.max(0, 75 - p.getY(i)) / 33, 1.4))); });    // krzyż jedzie w całości

  // manometr: duży, z czerwoną strefą i grubą wskazówką
  const gx = 7, gy = 25, gz = 24;
  box(gx - 4, 10, gx + 4, 16, 10, gz - 2, M.iron);
  disc(gx, gy, gz - 2, 11.4, 4, M.brass); disc(gx, gy, gz, 9.3, 1.2, M.dial);
  add(new THREE.RingGeometry(5.6, 9, 24, 1, -.25, 1.25), M.zone, gx, gy, gz + .8);
  const na = (work ? NEEDLE[f] : 150 + Math.sin(TH) * 7) * Math.PI / 180;
  const nd = add(new THREE.BoxGeometry(8.6, 2.1, .5), M.needle, gx + Math.cos(na) * 2.7, gy + Math.sin(na) * 2.7, gz + 1.2); nd.rotation.z = na; disc(gx, gy, gz + 1.2, 2, .6, M.needle);

  // pęcherze na powierzchni: klatka 0 taka sama w obu taśmach
  [[-33, 3.6, 9, 1], [-22, 4.4, 9, -1], [-14, 3, 4, 1]].forEach(([x, q, z, s]) => ball(x, 52.5, z, q * (1 + Math.sin(TH * s) * (work ? .6 : .3)), M.ecto));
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
  const red = [P(-24, 13, 24, 60, 40), P(-38, 14, 18, 26, 28), P(-10, 14, 18, 26, 28), P(28, 34, 18, 60, 32)];
  scene.add(...red); shot('red'); scene.remove(...red);
  const grn = [P(-24, 62, 8, 150, 50), P(-16, 78, 9, 50, 36)]; scene.add(...grn); shot('grn');
  g.traverse((m) => m.isMesh && m.geometry.dispose()); key.shadow.dispose();
  return out;
}
window.api = { render }; window.ready = true;
