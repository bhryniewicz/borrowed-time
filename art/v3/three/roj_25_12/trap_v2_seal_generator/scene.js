// Generator Pieczęci: prasa z kamienną matrycą. 1 jednostka = 1 komórka sprite'a (120×120), y w górę, 0 = posadzka.
// Wersja 2: mniej części, większe – pod 120 px. Przebiegi: id (materiał + numer części + grupa ruchu), dep (głębokość), key (światło z lewej-góry + zaciemnienie zagłębień),
// red / burst (blask żaru z piecykiem, błysku pieczęci). Kolory, kontur, płomień i błysk pieczęci nadaje pack.py.
import * as THREE from 'three';

const N = 120, S = 8;
// materiały (muszą się zgadzać z pack.py)
const M = { iron: 1, stone: 2, brass: 3, glass: 4, fire: 5, cloth: 6, dial: 7, dark: 8, seal: 9, flash: 10, die: 11, ring: 12, wax: 13, mark: 14, enamel: 15 };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.setSize(N * S, N * S);
r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 600);
const pitch = 0.3;
cam.position.set(-1.25, 51.5 + Math.sin(pitch) * 300, Math.cos(pitch) * 300); cam.lookAt(-1.25, 51.5, 0);

// f: { n – przesunięcie suwaka w komórkach (+ góra), wind – faza proporca, flash – błysk }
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

  // cokół: dwa grube stopnie z dużych bloków, na czole czerwona tabliczka emaliowana
  const row = (x0, x1, y0, y1, z, cuts) => { let a = x0, i = 0; for (const c of [...cuts, x1]) { const j = [0, .8, .3][i++ % 3]; box(a, c, y0, y1 - j * .5, z - 14, z - j, 'stone'); a = c; } box(x0 + 1, x1 - 1, y0, y1 - .4, -22, z - 13, 'stone'); };
  row(-50, 50, 0, 6, 26, [-25, 25]); row(-46, 48, 6, 12, 23, [-33, 0, 33]);
  box(-17, 17, 1.2, 10.2, 25, 27.2, 'enamel');
  // stół z płytą pieczęci
  oct(0, 0, 12, 17, 23); oct(0, 0, 17, 20, 25.5); cyl(0, 0, 20, 20.6, 20.5, 20.5, 'seal', 60);
  // kolumny: grube, tylko stopa i głowica
  for (const z of [-15, 13]) for (const x of [-31, 31]) { box(x - 7, x + 7, 12, 17, z - 7, z + 7); cyl(x, z, 17, 69, 5); cyl(x, z, 65, 70, 6.8); }
  // głowica: jedna gruba belka ośmiokątna z okapem
  oct(0, 0, 69, 71, 37); oct(0, 0, 71, 80, 34.5); oct(0, 0, 80, 83, 37);
  // siłownik: jeden stopień, mosiężny kołnierz, krótki wydmuch
  oct(0, 0, 83, 88, 20); cyl(0, 0, 88, 90.5, 13, 13, 'brass', 30); cyl(0, 0, 90.5, 94, 8, 7, 'iron', 24);
  // znak rodziny: lakowa pieczęć z krzyżem na czole głowicy
  { const sh = new THREE.Shape(), K = 72; for (let i = 0; i <= K; i++) { const a = i / K * Math.PI * 2, q = 9 + .55 * Math.sin(a * 7 + .6) + .5 * Math.sin(a * 2 + 2.4); sh[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
    add(new THREE.ExtrudeGeometry(sh, { depth: 1.5, bevelEnabled: true, bevelSize: 1, bevelThickness: 1.2, bevelSegments: 3 }), 'wax', 0, 78, 36.5);
    const pr = cyl(0, 0, -.4, .4, 6.6, 6.6, 'wax', 40); pr.rotation.x = Math.PI / 2; pr.position.set(0, 78, 39.4);
    box(-1.5, 1.5, 72.6, 83.6, 39.5, 41, 'mark'); box(-4.2, 4.2, 78.6, 81.4, 39.5, 41, 'mark'); }
  // suwak: tłoczysko, żarowy cylinder, kamienna matryca
  const ram = new THREE.Group(); ram.position.y = f.n / Math.cos(pitch); ram.userData.mv = 1; g.add(ram);
  cyl(0, 0, 73, 80, 8, 8, 'brass', 40, ram); cyl(0, 0, 69, 73, 16, 16, 'iron', 40, ram);
  cyl(0, 0, 47, 69.5, 13.5, 13.5, 'glass', 40, ram);
  cyl(0, 0, 45, 49, 18, 18, 'iron', 40, ram);
  oct(0, 0, 37, 45, 20.5, 21.5, 'die', ram);
  // piecyk z prawej, gruba rura do głowicy, duży manometr
  box(37, 54, 12, 30, -2, 18); box(35.5, 55.5, 29, 33, -4, 20); box(41, 50, 15.5, 25.5, 17, 18.8, 'fire');
  pipe([[46, 32, 7], [46, 75, 7], [30, 75, 7]], 4);
  { const b = cyl(0, 0, -2, 2, 10, 10, 'brass', 40); b.rotation.x = Math.PI / 2; b.position.set(46, 54, 13);
    const d = cyl(0, 0, -.4, .4, 7.8, 7.8, 'dial', 40); d.rotation.x = Math.PI / 2; d.position.set(46, 54, 15.4); }
  // wysięgnik i duży proporzec z krzyżem
  box(-57, -27, 74, 79, 1, 7); box(-58.5, -55, 72.5, 80.5, 0, 8);
  { const sh = new THREE.PlaneGeometry(15, 40, 60, 80), p = sh.attributes.position, X0 = -54;
    const len = (u) => 39 - 8 * (1 - Math.abs(u - .5) * 2);                       // wycięcie w jaskółczy ogon
    for (let i = 0; i < p.count; i++) { const u = p.getX(i) / 15 + .5, v = .5 - p.getY(i) / 40;
      p.setXYZ(i, X0 + u * 15 + 2.2 * v * (Math.sin(f.wind - v * 1.6) + Math.sin(v * 1.6)), 75 - v * len(u), 8 + Math.sin(u * 7 + v * 2 - f.wind) * 1.5 * (.3 + v)); }
    sh.computeVertexNormals(); add(sh, 'cloth').userData.mv = 2; }
  // na końcu, żeby numery części nieruchomych były takie same w każdej klatce
  if (f.flash) { cyl(0, 0, 20.6, 21, 25, 25, 'flash', 60); const q = add(new THREE.RingGeometry(26.5, 29, 60), 'ring', 0, 20.2, 0); q.rotation.x = -Math.PI / 2; }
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
  pt(0, 57 + o, 23, 120); pt(-20, 56 + o, 3, 60); pt(20, 56 + o, 3, 60); pt(46, 20, 25, 25); snap('red'); off();     // żar cylindra i piecyk
  for (let i = 0; i < 9; i++) { const a = (i / 8 - .5) * Math.PI * 1.15; pt(Math.sin(a) * 36, 24, Math.cos(a) * 36, 26); } snap('burst'); off();   // błysk pieczęci
  return out;
};
