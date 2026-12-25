// Generator Pieczęci: prasa z kamienną matrycą. 1 jednostka = 1 komórka sprite'a (120×120), y w górę, 0 = posadzka.
// Kopia sceny anim_trap_seal_generator (bryła bez zmian; mosiądz → jasna stal). Przebiegi: id (materiał + numer części + grupa ruchu), dep (głębokość), key (światło z lewej-góry + zaciemnienie zagłębień),
// red / burst (blask żaru z piecykiem, błysku pieczęci). Kolory, kontur, płomień i błysk pieczęci nadaje pack.py.
import * as THREE from 'three';

const N = 120, S = 8;
// materiały (muszą się zgadzać z pack.py)
const M = { iron: 1, stone: 2, steel: 3, glass: 4, fire: 5, cloth: 6, dial: 7, dark: 8, seal: 9, flash: 10, die: 11, ring: 12, hand: 13, mark: 14 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.setSize(N * S, N * S);
r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 600);
const pitch = 0.25;
cam.position.set(-1.25, 52.5 + Math.sin(pitch) * 300, Math.cos(pitch) * 300); cam.lookAt(-1.25, 52.5, 0);

// f: { n – przesunięcie suwaka w komórkach (+ góra), hand – kąt wskazówki, wind – faza proporca, flash – błysk }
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
  row(-54, 54, 0, 4.5, 26.5, [-37, -16, 4, 22, 41]); row(-53, 53, 4.5, 9, 25, [-45, -27, -7, 14, 31]);
  row(-38, 37, 9, 18, 21, [-21, 20]);
  box(-39, 38, 17, 19.5, -22, 22.5);                       // żelazna rama stołu
  for (const x of [-34, -23, 23, 33]) add(new THREE.SphereGeometry(1.1, 10, 8), 'iron', x, 18.3, 22.6);
  box(-9, 9, 10, 16.5, 20.6, 21.4, 'dark');                 // wylot z kratą
  for (const x of [-6, -2, 2, 6]) box(x - .6, x + .6, 10, 16.5, 21, 22);
  // stół z płytą pieczęci
  oct(0, 0, 19.5, 24, 22, 21); oct(0, 0, 24, 26, 23.5);
  cyl(0, 0, 26, 26.5, 17, 17, 'seal');
  // kolumny
  for (const z of [-15, 14]) for (const x of [-29, 29]) {
    box(x - 6.5, x + 6.5, 19.5, 23.5, z - 6, z + 6); cyl(x, z, 23.5, 27, 5.6);
    cyl(x, z, 27, 68, 3.9); cyl(x, z, 45, 48, 5); cyl(x, z, 66, 73, 5.6);
  }
  // głowica
  oct(0, 0, 71.5, 74, 36.5); oct(0, 0, 74, 85, 34); oct(0, 0, 85, 88, 37);
  for (const a of [-1.5, -.5, .5, 1.5]) { const t = a * Math.PI / 4, q = 36.2, m = box(-1.7, 1.7, 71, 88.6, -1.4, 1.4); m.position.x = Math.sin(t) * q * 1.06; m.position.z = Math.cos(t) * q * 1.06; m.rotation.y = t; }
  for (const a of [-1, 0, 1]) for (const s of [-1, 1]) { const t = a * Math.PI / 4, m = add(new THREE.SphereGeometry(1.2, 10, 8), 'iron', Math.sin(t) * 34.5 + Math.cos(t) * s * 10, 76.5, Math.cos(t) * 34.5 - Math.sin(t) * s * 11.5); m.scale.z = .7; }
  // znak pieczęci na czole głowicy: pierścień z pionową szczeliną żaru
  const pl = cyl(0, 34.5, -1.5, 1.5, 6.6, 6.6, 'iron', 30); pl.rotation.x = Math.PI / 2; pl.position.set(0, 80, 35);
  const pr = add(new THREE.TorusGeometry(4.6, .75, 10, 30), 'mark', 0, 80, 36.7);
  box(-.8, .8, 76.6, 83.4, 36.4, 37.4, 'mark'); box(-2.6, 2.6, 80.6, 82, 36.4, 37.4, 'mark');
  // siłownik na górze
  oct(0, 0, 88, 94, 17); for (const x of [-12, 0, 12]) box(x - 1.3, x + 1.3, 88, 94, 15.6, 18);
  oct(0, 0, 94, 98, 20.5); oct(0, 0, 98, 99.5, 16); cyl(0, 0, 99.5, 101, 9.5, 9.5, 'steel', 24); cyl(0, 0, 101, 104.5, 8, 7, 'iron', 24);
  // suwak: tłoczysko, żarowy cylinder, kamienna matryca
  const ram = new THREE.Group(); ram.position.y = f.n / Math.cos(pitch); ram.userData.mv = 1; g.add(ram);
  cyl(0, 0, 72, 90, 7, 7, 'steel', 40, ram);
  cyl(0, 0, 69, 72.5, 14.5, 14.5, 'iron', 40, ram); cyl(0, 0, 67, 69, 12.5, 12.5, 'iron', 40, ram);
  cyl(0, 0, 47, 67.5, 10.5, 10.5, 'glass', 40, ram);
  for (const a of [-1.15, 1.15, 2.4, -2.4]) cyl(Math.sin(a) * 12, Math.cos(a) * 12, 46, 67.5, 1.3, 1.3, 'iron', 12, ram);
  cyl(0, 0, 44.5, 47.5, 14.5, 14.5, 'iron', 40, ram);
  oct(0, 0, 38, 44.5, 17, 18, 'die', ram); oct(0, 0, 36.6, 38, 15, 16, 'die', ram);
  // piecyk z prawej, komin do głowicy, manometr
  box(37, 56, 9, 12, -4, 19); box(39, 54, 12, 27, -2, 17); box(37.5, 55.5, 27, 30, -4, 19);
  box(41, 52, 14, 25, 16.8, 18.6); box(43, 50, 16, 23, 18, 19.2, 'fire');
  box(41.5, 51.5, 30, 34, 1, 13); cyl(46.5, 7, 34, 37, 5.2, 4.2);
  pipe([[46.5, 36, 7], [46.5, 80, 7], [30, 80, 7]], 3.1);
  cyl(46.5, 7, 42, 45, 4.6); cyl(46.5, 7, 68, 71, 4.6); { const k = cyl(39, 7, -1.5, 1.5, 4.6); k.rotation.z = Math.PI / 2; k.position.set(38.5, 80, 7); }
  { const b = cyl(0, 0, -1.6, 1.6, 6, 6, 'steel', 30); b.rotation.x = Math.PI / 2; b.position.set(46.5, 55, 12);
    const d = cyl(0, 0, -.4, .4, 4.4, 4.4, 'dial', 30); d.rotation.x = Math.PI / 2; d.position.set(46.5, 55, 14);
    const h = box(-.55, .55, 0, 3.6, 14.4, 15, 'hand'); h.position.set(46.5, 55, 14.8); h.geometry.translate(0, 1.6, 0); h.rotation.z = f.hand; h.userData.mv = 3; }
  // zbiornik z lewej: zawór i rurka
  cyl(-46, 6, 9, 12, 7.5); cyl(-46, 6, 12, 26, 6); cyl(-46, 6, 25, 28, 7.2); cyl(-46, 6, 28, 32, 5, 2.4); cyl(-46, 6, 31, 36, 1.4);
  { const w = add(new THREE.TorusGeometry(4, 1, 10, 24), 'steel', -46, 36.5, 6); w.rotation.x = Math.PI / 2 - .35; }
  pipe([[-46, 19, 8], [-46, 19, 16], [-34, 19, 16]], 1.8); cyl(-46, 6, 18, 20, 6.7);
  // wysięgnik, proporzec, łańcuch
  { const L = new THREE.Vector3(-57, 97, 4), R = new THREE.Vector3(-26, 84, 4), d = R.clone().sub(L);
    const b = add(new THREE.BoxGeometry(d.length(), 4, 4.4), 'iron', ...L.clone().add(R).multiplyScalar(.5).toArray()); b.rotation.z = Math.atan2(d.y, d.x);
    for (const t of [.04, .4, .72]) { const p = L.clone().add(d.clone().multiplyScalar(t)); const c = box(-1.6, 1.6, -3.2, 3.2, -3.2, 3.2); c.position.copy(p); c.rotation.z = b.rotation.z; } }
  box(-33, -26, 84, 92, 0, 8); box(-34, -25, 91.5, 94, -1, 9);
  { const sh = new THREE.PlaneGeometry(12, 40, 48, 80), p = sh.attributes.position;
    const len = (u) => 29 + 9 * Math.abs(Math.sin(u * 7.3 + .5)) + (u > .55 && u < .8 ? 5 : 0) - (u < .12 ? 4 : 0);
    for (let i = 0; i < p.count; i++) { const u = p.getX(i) / 12 + .5, v = .5 - p.getY(i) / 40; const y = 93.5 - u * 5 - v * (len(u) - u * 3);
      p.setXYZ(i, -56 + u * 12 + 1.7 * v * (Math.sin(f.wind - v * 1.6) + Math.sin(v * 1.6)), y, 5 + Math.sin(u * 9 + v * 2.2 - f.wind) * 1.5 * (.3 + v)); }
    sh.computeVertexNormals(); add(sh, 'cloth').userData.mv = 2; }
  for (let i = 0; i < 9; i++) { const l = add(new THREE.TorusGeometry(1.5, .62, 8, 16), 'iron', -37.5, 83 - i * 3.3, 5); l.scale.y = 1.45; l.rotation.y = i % 2 ? 1.35 : .25; }
  { const h = add(new THREE.TorusGeometry(2.4, .9, 8, 20, 4.4), 'iron', -37.5, 51.5, 5); h.rotation.z = 2.6; }
  // na końcu, żeby numery części nieruchomych były takie same w każdej klatce
  if (f.flash) { cyl(0, 0, 26.5, 27, 23, 23, 'flash'); const q = add(new THREE.RingGeometry(25, 26.6, 60), 'ring', 0, 26.2, 0); q.rotation.x = -Math.PI / 2; }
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
  const o = f.n / Math.cos(pitch), off = () => { L.forEach((l) => scene.remove(l)); L = []; };
  pt(0, 55 + o, 19, 110); pt(-17, 54 + o, 3, 60); pt(17, 54 + o, 3, 60); pt(47, 19, 25, 25); snap('red'); off();     // żar cylindra i piecyk
  for (let i = 0; i < 9; i++) { const a = (i / 8 - .5) * Math.PI * 1.15; pt(Math.sin(a) * 34, 29, Math.cos(a) * 34, 26); } snap('burst'); off();   // błysk pieczęci
  return out;
};
