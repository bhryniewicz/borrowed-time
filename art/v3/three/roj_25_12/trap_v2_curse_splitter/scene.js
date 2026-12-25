// Rozdzielacz Klątw v2 pod 120 px: czerwona tablica z trzema dźwigniami, lakowa pieczęć, duży manometr, trzy słoje z żarem. 1 jednostka = 1 komórka (120×120), y w górę, 0 = posadzka.
// Parametry klatki: frames.json. Przebiegi: id (materiał + część + grupa ruchu), dep (głębokość), key (światło z lewej-góry + zaciemnienie),
// red / jar / seal / arc (blask słojów w spoczynku, dodatkowy blask pełnych słojów, blask pieczęci i gałęzi klątwy). Kolory, kontur, płyn i klątwę nadaje pack.py.
import * as THREE from 'three';

const N = 120, S = 8;
// materiały (muszą się zgadzać z pack.py)
const M = { iron: 1, stone: 2, brass: 3, glass: 4, knob: 5, cloth: 6, dial: 7, dark: 8, steel: 10, enamel: 11, bone: 12, hand: 13, wax: 14 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.setSize(N * S, N * S);
r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 600);
const pitch = 0.25;
cam.position.set(-1.25, 52.5 + Math.sin(pitch) * 300, Math.cos(pitch) * 300); cam.lookAt(-1.25, 52.5, 0);

// f: { swing – wskazówka 0..1, jit – jej drżenie, lev – trzy dźwignie 0 (góra) .. 1 (dół), wind – faza proporca }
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

  // cokół: dwie gładkie płyty, bez fug
  box(-46, 46, 0, 5, -20, 28.5, 'stone'); box(-43, 43, 5, 10, -20, 26, 'stone');
  // nogi i ciemna wnęka pod tablicą
  box(-26, 26, 10, 44, -8, -5, 'dark');
  for (const x of [-24, 24]) box(x - 5, x + 5, 10, 44, -7, 1);
  // tablica: czerwona emalia w grubej ramie
  box(-27, 27, 42, 74, -8, 3, 'enamel');
  box(-31, 31, 39, 44, -9, 7); box(-31, -26.5, 40, 75, -9, 6.5); box(26.5, 31, 40, 75, -9, 6.5);
  box(-34, 34, 74, 79, -10, 8.5);
  // zawory bezpieczeństwa (z nich idzie para)
  for (const x of [-27, 27]) { cyl(x, 0, 79, 84, 3.4); cyl(x, 0, 84, 86, 4.6, 4.6, 'brass'); }
  // szczyt: lakowa pieczęć w mosiężnej obręczy – znak rodziny
  box(-13, 13, 78, 83, -5, 5);
  { const pl = cyl(0, 0, -3, 3, 12.6, 12.6, 'brass', 48); pl.rotation.x = Math.PI / 2; pl.position.set(0, 89, 5);
    const w = cyl(0, 0, -1, 1, 10.2, 9.2, 'wax', 48); w.rotation.x = Math.PI / 2; w.position.set(0, 89, 8.6);
    box(-1.5, 1.5, 82.4, 95.6, 9.4, 10.4, 'bone'); box(-5, 5, 88.8, 91.9, 9.4, 10.4, 'bone'); }
  // trzy duże dźwignie w szczelinach
  [-16, 0, 16].forEach((x, i) => {
    box(x - 2.6, x + 2.6, 47, 71, 3, 3.6, 'dark');
    const l = new THREE.Group(); l.userData.mv = 1; l.position.set(x, 59, 3.6); l.rotation.x = .3 + 2.45 * f.lev[i]; g.add(l);
    cyl(0, 0, 0, 9, 1.6, 1.6, 'steel', 14, l); add(new THREE.SphereGeometry(3.7, 24, 18), 'knob', 0, 9.6, 0, l); });
  // trzy słoje z żarem i grube rury z tablicy
  [[-30, -16], [0, 0], [30, 16]].forEach(([x, px]) => {
    const Z = 15;
    if (px === x) cyl(0, 11, 34, 43, 3.4); else pipe([[px, 42, 4], [px, 39, 8], [x, 39, Z], [x, 32, Z]], 3.3);
    cyl(x, Z, 10, 13.5, 11.2);
    cyl(x, Z, 13.5, 31, 9.8, 9.8, 'glass', 48);
    cyl(x, Z, 31, 34.5, 10.8, 10.8); cyl(x, Z, 34.5, 37, 5, 5, 'brass');
  });
  // duży manometr na rurze z lewej
  cyl(-39, -6, 10, 62, 3.4); box(-34, -28, 62, 67, -5, 1);
  { const b = cyl(0, 0, -2.2, 2.2, 10.4, 10.4, 'brass', 48); b.rotation.x = Math.PI / 2; b.position.set(-41, 65, 3);
    const d = cyl(0, 0, -.4, .4, 8.4, 8.4, 'dial', 48); d.rotation.x = Math.PI / 2; d.position.set(-41, 65, 5.6);
    const h = box(-1.05, 1.05, -1.5, 7, 6.6, 7.2, 'hand'); h.geometry.translate(0, 2.75, 0); h.position.set(-41, 64.6, 7);
    h.rotation.z = 1.5 * (1 - f.swing) - 1.5 * f.swing + (f.jit || 0); h.userData.mv = 3; }
  // wysięgnik z proporcem po prawej
  box(31, 51, 71.5, 75, -2, 2);
  { const sh = new THREE.PlaneGeometry(14, 40, 56, 80), p = sh.attributes.position;
    const len = (u) => 32 - 7 * (1 - Math.abs(2 * u - 1));                       // jaskółczy ogon
    for (let i = 0; i < p.count; i++) { const u = p.getX(i) / 14 + .5, v = .5 - p.getY(i) / 40;
      p.setXYZ(i, 35 + u * 14 + 1.6 * v * (Math.sin(f.wind - v * 1.6) + Math.sin(v * 1.6)), 73.5 - v * len(u), 4 + Math.sin(u * 6 + v * 2.2 - f.wind) * 1.3 * (.3 + v)); }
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
  for (const [k, y, q] of [['red', 18, 42], ['jar', 24, 50]]) {
    for (const x of [-30, 0, 30]) { pt(x, y, 32, q); pt(x - 13, y, 15, q / 3); pt(x + 13, y, 15, q / 3); } snap(k); off(); }
  pt(0, 88, 18, 60); snap('seal'); off();                                                             // pieczęć
  pt(0, 74, 18, 40); for (const x of [-22, 0, 22]) pt(x, 54, 19, 26); snap('arc'); off();              // węzeł i gałęzie
  return out;
};
