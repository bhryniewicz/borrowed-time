// Rozdzielacz Klątw: tablica rozdzielcza z dźwigniami i zaworami, rury do trzech słojów. 1 jednostka = 1 komórka sprite'a (120×120), y w górę, 0 = posadzka.
// Kopia sceny trap_curse_splitter z parametrami klatki (frames.json). Przebiegi: id (materiał + numer części + grupa ruchu), dep (głębokość), key (światło z lewej-góry + zaciemnienie zagłębień),
// red / jar / seal / arc (blask słojów w spoczynku, dodatkowy blask pełnych słojów, blask pieczęci i gałęzi klątwy). Kolory, kontur, płyn i klątwę nadaje pack.py.
import * as THREE from 'three';

const N = 120, S = 8;
// materiały (muszą się zgadzać z pack.py)
const M = { iron: 1, stone: 2, brass: 3, glass: 4, knob: 5, cloth: 6, dial: 7, dark: 8, plate: 9, steel: 10, hand: 13, mark: 14 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.setSize(N * S, N * S);
r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 600);
const pitch = 0.25;
cam.position.set(-1.25, 52.5 + Math.sin(pitch) * 300, Math.cos(pitch) * 300); cam.lookAt(-1.25, 52.5, 0);

// f: { swing – postęp 0..1 (wskazówki), lev – przestawienie sześciu dźwigni 0..1, valve – kąt zaworów, wind – faza proporca }
function build(f) {
  const g = new THREE.Group(); let part = 0;
  const add = (geo, mat, x = 0, y = 0, z = 0, parent = g) => {
    const m = new THREE.Mesh(geo); m.position.set(x, y, z);
    m.userData = { mat: M[mat], part: ++part }; parent.add(m); return m;
  };
  const box = (x0, x1, y0, y1, z0, z1, mat = 'iron', p = g) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), mat, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, p);
  const cyl = (x, z, y0, y1, r0, r1 = r0, mat = 'iron', seg = 40, p = g) => add(new THREE.CylinderGeometry(r1, r0, y1 - y0, seg), mat, x, (y0 + y1) / 2, z, p);
  const oct = (x, z, y0, y1, r0, r1 = r0, mat = 'iron', p = g) => { const m = cyl(x, z, y0, y1, r0 / Math.cos(Math.PI / 8), r1 / Math.cos(Math.PI / 8), mat, 8, p); m.rotation.y = Math.PI / 8; return m; };
  const pipe = (pts, rad, mat = 'iron') => { const c = new THREE.CurvePath(); const v = pts.map((q) => new THREE.Vector3(...q)); let a = v[0];
    for (let i = 1; i < v.length; i++) { if (i === v.length - 1) { c.add(new THREE.LineCurve3(a, v[i])); break; }
      const k = 5, b = v[i].clone().add(a.clone().sub(v[i]).setLength(k)), d = v[i].clone().add(v[i + 1].clone().sub(v[i]).setLength(k));
      c.add(new THREE.LineCurve3(a, b)); c.add(new THREE.QuadraticBezierCurve3(b, v[i], d)); a = d; }
    return add(new THREE.TubeGeometry(c, 90, rad, 18), mat); };

  // cokół: kamienne bloki w dwóch stopniach
  const row = (x0, x1, y0, y1, z, cuts) => { let a = x0, i = 0; for (const c of [...cuts, x1]) { const j = [0, .9, .3, 1.1, .5][i++ % 5]; box(a + .1, c - .1, y0, y1 - j * .6, z - 14, z - j, 'stone'); a = c; } box(x0 + 1, x1 - 1, y0, y1 - .4, -24, z - 13, 'stone'); };
  row(-55, 54, 0, 4.5, 28.5, [-39, -20, 1, 19, 38]); row(-52, 51, 4.5, 9.5, 26, [-41, -25, -8, 12, 30]);
  // nogi tablicy i ciemna wnęka między nimi
  box(-28, 28, 9.5, 46, -8, -5, 'dark');
  for (const x of [-27, 27]) { box(x - 5, x + 5, 9.5, 14, -9, 5); box(x - 3.5, x + 3.5, 14, 44, -7, 3); }
  box(-26, 26, 27, 30, -5, -2);
  // tablica: płyta w nitowanej ramie
  box(-33, 33, 43, 95, -8, 3, 'plate');
  box(-35, 35, 41, 45.5, -9, 6.5); box(-34, 34, 92, 96, -9, 6); box(-35.5, -31, 43, 95, -9, 6); box(31, 35.5, 43, 95, -9, 6);
  box(-32, 32, 59.4, 61.2, 2, 4.6); box(-32, 32, 77.6, 79.4, 2, 4.6);
  for (const s of [-1, 1]) for (const y of [48, 60, 72, 84]) add(new THREE.SphereGeometry(1.1, 10, 8), 'iron', s * 33.2, y, 6);
  // gzyms i szczyt z pieczęcią
  box(-38, 38, 95.5, 99, -11, 8.5);
  for (const x of [-34, 34]) { box(x - 2.6, x + 2.6, 99, 102, -2, 4); cyl(x, 1, 102, 107, 2.2, .3, 'iron', 8); }
  box(-15, 15, 98.5, 102, -5, 5);
  { const pl = cyl(0, 0, -3, 3, 8.6, 8.6, 'iron', 40); pl.rotation.x = Math.PI / 2; pl.position.set(0, 103.4, 5);
    add(new THREE.TorusGeometry(4.9, .8, 10, 40), 'mark', 0, 103.8, 8.8); box(-.8, .8, 100, 107.6, 8.4, 9.4, 'mark'); box(-3.4, 3.4, 104.2, 105.6, 8.4, 9.4, 'mark'); }
  // manometry
  [-20, 0, 20].forEach((x, i) => {
    const b = cyl(0, 0, -1.6, 1.6, 7, 7, 'brass', 40); b.rotation.x = Math.PI / 2; b.position.set(x, 85.7, 4.4);
    const d = cyl(0, 0, -.4, .4, 5.5, 5.5, 'dial', 40); d.rotation.x = Math.PI / 2; d.position.set(x, 85.7, 6.2);
    const h = box(-.6, .6, -.8, 4.6, 6.8, 7.2, 'hand'); h.geometry.translate(0, 1.9, 0); h.position.set(x, 85.2, 7);
    h.rotation.z = [1.2, .7, 1.5][i] * (1 - f.swing) + [-1.15, -1.45, -.8][i] * f.swing + (f.jit || 0) * [1, -1, .6][i]; h.userData.mv = 3; });
  // rząd sześciu dźwigni w szczelinach
  [-26, -15.6, -5.2, 5.2, 15.6, 26].forEach((x, i) => {
    box(x - 1.7, x + 1.7, 63.2, 76, 3, 3.5, 'dark');
    for (const s of [-1, 1]) box(x + s * 2.6 - .8, x + s * 2.6 + .8, 62.4, 76.8, 3, 4.6);
    const up = [1, 0, 1, 1, 0, 0][i] ? 1 - f.lev[i] : f.lev[i], a = 2.2 - 1.9 * up, l = new THREE.Group(); l.userData.mv = 1; l.position.set(x, 70 - 1.8 * up, 3.4); l.rotation.x = a; g.add(l);
    cyl(0, 0, 0, 7.6, 1.05, 1.05, 'steel', 12, l); add(new THREE.SphereGeometry(2.1, 16, 12), 'knob', 0, 8.4, 0, l); });
  // trzy słoje, zawory i rury z dołu tablicy
  [[-36, -20], [0, 0], [36, 20]].forEach(([x, px], i) => {
    const Z = 15;
    { const w = new THREE.Group(); w.position.set(px, 52.8, 8.5); w.rotation.z = f.valve + i * .3; w.userData.mv = 4; g.add(w);
      add(new THREE.TorusGeometry(5, 1.05, 10, 32), 'brass', 0, 0, 0, w);
      for (let k = 0; k < 2; k++) { const s = box(-5, 5, -.7, .7, -.6, .6, 'brass', w); s.rotation.z = k * Math.PI / 2; }
      const n = cyl(0, 0, -6, 1.6, 1.7, 1.7, 'iron', 16, w); n.rotation.x = Math.PI / 2; n.position.set(0, 0, -1); }
    cyl(px, 6, 39, 42.5, 4.4); 
    if (px === x) { cyl(0, 10, 33, 43, 2.4); cyl(0, 10, 37.5, 39.5, 3.4); }
    else pipe([[px, 42, 7], [px, 37.2, 9], [x, 37.2, Z], [x, 31, Z]], 2.3);
    oct(x, Z, 9.5, 13, 10.5, 10.5); cyl(x, Z, 13, 14.5, 9);
    cyl(x, Z, 14.5, 29, 7.8, 7.8, 'glass', 48);
    cyl(x, Z, 29, 31.6, 9); cyl(x, Z, 31.6, 34, 7, 4.5); cyl(x, Z, 33.5, 35.4, 3.6, 3.6, 'brass');
    for (const s of [-.62, .62]) cyl(x + Math.sin(s * 2.1) * 9, Z + Math.cos(s * 2.1) * 9, 13, 30, .95, .95, 'iron', 10);
  });
  // rura główna z lewej: z cokołu w bok tablicy
  cyl(-49, -4, 9.5, 14, 5.4); pipe([[-49, 10, -4], [-49, 76, -4], [-33, 76, -4]], 3.2);
  cyl(-49, -4, 40, 43, 4.6); cyl(-49, -4, 62, 65, 4.6); { const f = cyl(0, 0, -1.6, 1.6, 4.8); f.rotation.z = Math.PI / 2; f.position.set(-38, 76, -4); }
  // wysięgnik z proporcem po prawej, łańcuch
  box(34, 55, 87.5, 90.5, -2, 1.5); box(35, 39, 84.5, 93.5, -4, 3.5); box(53, 56.5, 86, 92, -3, 2.5);
  { const sh = new THREE.PlaneGeometry(12, 40, 48, 80), p = sh.attributes.position;
    const len = (u) => 23 + 7 * Math.abs(Math.sin(u * 6.6 + .9)) + (u > .4 && u < .62 ? 4 : 0);
    for (let i = 0; i < p.count; i++) { const u = p.getX(i) / 12 + .5, v = .5 - p.getY(i) / 40;
      p.setXYZ(i, 41.5 + u * 11 + 1.7 * v * (Math.sin(f.wind - v * 1.6) + Math.sin(v * 1.6)), 88.4 - v * len(u), 3 + Math.sin(u * 9 + v * 2.2 - f.wind) * 1.4 * (.3 + v)); }
    sh.computeVertexNormals(); add(sh, 'cloth').userData.mv = 2; }
  return g;
}

window.shoot = (f) => {
  const scene = new THREE.Scene(), g = build(f), out = {};
  scene.add(g);
  const each = (f) => g.traverse((m) => { if (m.isMesh) f(m); });
  const snap = (k) => { r.render(scene, cam); out[k] = r.domElement.toDataURL('image/png'); };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(m.userData.mat / 255, m.userData.part / 255, (m.userData.mv || m.parent.userData.mv || 0) / 255), side: 2 }); }); snap('id');
  const dep = new THREE.ShaderMaterial({ side: 2, vertexShader: 'varying float z; void main(){ vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'varying float z; void main(){ gl_FragColor = vec4(vec3((z + 380.) / 160.), 1.); }' });
  each((m) => { m.material = dep; }); snap('dep');
  const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
  each((m) => { m.material = lam; m.castShadow = m.receiveShadow = true; });
  const gl = r.getContext(), W = N * S, buf = new Uint8Array(W * W * 4), acc = new Float32Array(W * W);
  const sun = new THREE.DirectionalLight(0xffffff, 1); scene.add(sun, sun.target); sun.target.position.set(0, 50, 0);
  sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  Object.assign(sun.shadow.camera, { left: -80, right: 80, top: 80, bottom: -80, near: 1, far: 400 });
  const shot = (d, w) => { sun.position.set(0, 50, 0).addScaledVector(d.normalize(), 180); sun.intensity = Math.PI * .9; r.render(scene, cam); gl.readPixels(0, 0, W, W, gl.RGBA, gl.UNSIGNED_BYTE, buf); for (let i = 0; i < W * W; i++) acc[i] += buf[i * 4] / 255 * w; };
  for (let i = 0; i < 5; i++) shot(new THREE.Vector3(-.62 + .05 * Math.cos(i * 1.257), .8 + .05 * Math.sin(i * 1.257), .62), .62 / 5);   // klucz
  const K = 40; for (let i = 0; i < K; i++) { const y = 1 - (i + .5) / K * 1.05, a = i * 2.39996, q = Math.sqrt(Math.max(0, 1 - y * y)); shot(new THREE.Vector3(Math.cos(a) * q, y, Math.abs(Math.sin(a)) * q), .95 / K); }  // kopuła
  const cv = document.createElement('canvas'); cv.width = cv.height = W; const cx = cv.getContext('2d'), im = cx.createImageData(W, W);
  for (let y = 0; y < W; y++) for (let x = 0; x < W; x++) { const v = Math.min(255, acc[(W - 1 - y) * W + x] * 255), o = (y * W + x) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = v; im.data[o + 3] = 255; }
  cx.putImageData(im, 0, 0); out.key = cv.toDataURL('image/png');
  scene.remove(sun);
  let L = []; const pt = (x, y, z, i) => { const l = new THREE.PointLight(0xffffff, i, 0, 1.6); l.position.set(x, y, z); scene.add(l); L.push(l); };
  const off = () => { L.forEach((l) => scene.remove(l)); L = []; };
  for (const x of [-36, 0, 36]) { pt(x, 17, 30, 40); pt(x - 11, 17, 15, 12); pt(x + 11, 17, 15, 12); }
  snap('red'); off();
  for (const x of [-36, 0, 36]) { pt(x, 22, 31, 45); pt(x - 11, 22, 16, 16); pt(x + 11, 22, 16, 16); } snap('jar'); off();     // pełne słoje
  pt(0, 102.5, 15, 45); snap('seal'); off();                                       // pieczęć na szczycie
  pt(0, 79, 16, 40); pt(-19, 58, 17, 24); pt(0, 56, 17, 24); pt(19, 58, 17, 24); snap('arc'); off();   // węzeł i gałęzie
  return out;
};
