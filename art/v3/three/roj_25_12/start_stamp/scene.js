// Przycisk „ZACZNIJ FALĘ": blat, druk zlecenia, stempel i puszka z tuszem.
// 1 jednostka = 1 komórka (kratka 160×100); blat na y = 0, z ku widzowi. Kolory, druk i odcisk rysuje pack.py.
import * as THREE from 'three';

const W = 160, H = 100, S = 6;
const M = { iron: 1, wood: 2, brass: 3, paper: 4, sheet: 5, lacquer: 6, rubber: 7, ink: 8, lock: 9 };
const PITCH = 0.84, TX = 29, PX = 61, Z = 3;            // pole na odcisk, puszka z tuszem, wspólna głębokość
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.setSize(W * S, H * S);
r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600);
const cy = 11 / Math.cos(PITCH);
cam.position.set(0, cy + Math.sin(PITCH) * 300, Math.cos(PITCH) * 300); cam.lookAt(0, cy, 0);

// stempel: x, wysokość nad podłożem, pochylenie, zgniot rękojeści
const POSES = {
  idle: { x: PX, y: 3 }, locked: { x: PX, y: 3, lock: 1 }, hover: { x: TX, y: 13 },
  press_0: { x: TX, y: 13 }, press_1: { x: TX, y: 21, tilt: -.1 }, press_2: { x: TX, y: 9 }, press_3: { x: TX, y: .6, sq: .86 },
  press_4: { x: TX, y: .6, sq: .95 }, press_5: { x: TX, y: 16, tilt: .08 }, press_6: { x: (TX + PX) / 2 + 4, y: 17, tilt: -.12 }, press_7: { x: PX, y: 3 },
};
window.STATES = Object.keys(POSES);

function build(p) {
  const g = new THREE.Group(); let part = 0;
  const add = (geo, mat, x = 0, y = 0, z = 0, parent = g) => {
    const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData = { mat: M[mat], part: ++part }; parent.add(m); return m; };
  const box = (x0, x1, y0, y1, z0, z1, mat = 'iron', q = g) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), mat, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, q);
  const cyl = (x, z, y0, y1, r0, r1 = r0, mat = 'iron', q = g) => add(new THREE.CylinderGeometry(r1, r0, y1 - y0, 40), mat, x, (y0 + y1) / 2, z, q);
  const lathe = (pts, mat, q) => add(new THREE.LatheGeometry(new THREE.SplineCurve(pts.map((a) => new THREE.Vector2(...a))).getPoints(30), 40), mat, 0, 0, 0, q);

  // blat: deski w żelaznej obejmie
  const zs = [-38, -19, 1, 20, 38];
  for (let i = 0; i < 4; i++) box(-76, 76, -7, -[0, .5, .2, .6][i], zs[i] + .15, zs[i + 1] - .15, 'wood');
  box(-78, 78, -10, .8, 37, 41); box(-78, 78, -10, .8, -41, -37); box(-78.5, -75, -10, .8, -40, 40); box(75, 78.5, -10, .8, -40, 40);
  for (const x of [-1, 1]) for (const z of [-1, 1]) { box(x * 72 - 7, x * 72 + 7, -10.5, 1.8, z * 37 - 5, z * 37 + 5); add(new THREE.SphereGeometry(1.7, 12, 8), 'brass', x * 74, 1.8, z * 38); }
  for (const x of [-50, -25, 0, 25, 50]) add(new THREE.SphereGeometry(1.2, 10, 8), 'brass', x, -4, 41);

  // druki: dwa arkusze pod spodem, zlecenie na wierzchu z podwiniętym rogiem
  const sheet = (x0, x1, z0, z1, y, rot, mat, curl) => {
    const w = x1 - x0, d = z1 - z0, ge = new THREE.PlaneGeometry(w, d, 60, 40); ge.rotateX(-Math.PI / 2); const a = ge.attributes.position;
    for (let i = 0; i < a.count; i++) { const u = a.getX(i) + w / 2, v = d / 2 - a.getZ(i), k = Math.max(0, 13 - (u + v)); a.setY(i, curl ? k * k * .05 : 0); if (curl) { a.setX(i, a.getX(i) + k * .35); a.setZ(i, a.getZ(i) - k * .35); } }
    ge.computeVertexNormals(); const m = add(ge, mat, (x0 + x1) / 2, y, (z0 + z1) / 2); m.rotation.y = rot; };
  sheet(-72, 42, -32, 34, .5, .03, 'sheet'); sheet(-73, 43, -33, 33, .9, -.018, 'sheet');
  sheet(-74, 44, -33, 33, 1.4, 0, 'paper', 1);

  // puszka z tuszem
  cyl(PX, Z, 0, 2.4, 14, 14, 'iron'); const rim = add(new THREE.TorusGeometry(13.6, .9, 10, 48), 'brass', PX, 2.4, Z); rim.rotation.x = Math.PI / 2;
  cyl(PX, Z, 2.4, 2.8, 12.4, 12.4, 'ink');

  // stempel
  const st = new THREE.Group(); st.position.set(p.x, p.y + (p.x === TX ? 1.4 : 0), Z); st.rotation.z = p.tilt || 0; g.add(st);
  cyl(0, 0, 0, 1.6, 11.4, 11.4, 'rubber', st); cyl(0, 0, 1.6, 5.4, 12.2, 12.2, 'iron', st);
  lathe([[11.6, 5.4], [10.6, 7.6], [7, 9.6], [5.2, 12.5], [4.8, 14]], 'iron', st);
  for (let i = 0; i < 8; i++) { const a = (i + .5) * Math.PI / 4; add(new THREE.SphereGeometry(1, 8, 6), 'brass', Math.sin(a) * 9.8, 7.4, Math.cos(a) * 9.8, st); }
  const top = new THREE.Group(); top.scale.y = p.sq || 1; top.position.y = 14 * (1 - (p.sq || 1)); st.add(top);
  cyl(0, 0, 13.5, 16.5, 6.2, 6.2, 'brass', top);
  lathe([[3.8, 16.5], [4.4, 20], [6, 25], [5.6, 30], [3.6, 33.5]], 'lacquer', top);
  cyl(0, 0, 33, 35, 5, 5, 'brass', top);
  add(new THREE.SphereGeometry(6.4, 24, 18), 'iron', 0, 40, 0, top);
  for (const s of [-1, 1]) {                                          // różki na gałce
    const c = new THREE.CatmullRomCurve3([[4.2, 42.5], [8.6, 44.5], [10.2, 49], [8.6, 54]].map(([x, y]) => new THREE.Vector3(s * x, y, 0)));
    const ge = new THREE.TubeGeometry(c, 20, 1, 10), a = ge.attributes.position;
    for (let i = 0; i < a.count; i++) { const t = Math.floor(i / 11) / 20, q = c.getPointAt(t), k = 2.3 * (1 - t * .85); a.setXYZ(i, q.x + (a.getX(i) - q.x) * k, q.y + (a.getY(i) - q.y) * k, a.getZ(i) * k); }
    ge.computeVertexNormals(); add(ge, 'iron', 0, 0, 0, top); }

  if (p.lock) {                                                       // łańcuch z kłódką wokół rękojeści
    const n = 13, c = new THREE.CatmullRomCurve3([[-15, 1, 10], [-9, 13, 9], [0, 17, 9], [9, 21, 7], [14, 9, 5], [16, 1, 4]].map((v) => new THREE.Vector3(...v)));
    for (let i = 0; i < n; i++) { const t = (i + .5) / n, l = add(new THREE.TorusGeometry(1.9, .75, 8, 16), 'lock', ...c.getPointAt(t).add(new THREE.Vector3(PX, 2, Z)).toArray());
      l.lookAt(l.position.clone().add(new THREE.Vector3(0, .6, 1))); const d = c.getTangentAt(t); l.rotateZ(Math.atan2(d.y, d.x)); l.scale.x = 1.5; if (i % 2) l.rotateX(1.2); }
    box(PX - 6, PX + 6, 5, 15, Z + 14, Z + 18, 'lock'); box(PX - 1, PX + 1, 7.5, 12, Z + 18, Z + 18.6, 'ink');
    add(new THREE.TorusGeometry(3.8, 1.2, 8, 20, Math.PI), 'lock', PX, 15, Z + 16);
  }
  return g;
}

window.shoot = (kind) => {
  const scene = new THREE.Scene(), g = build(POSES[kind]), out = {}; scene.add(g);
  const each = (f) => g.traverse((m) => { if (m.isMesh) f(m); });
  const snap = (k) => { r.render(scene, cam); out[k] = r.domElement.toDataURL('image/png'); };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(m.userData.mat / 255, m.userData.part / 255, 0), side: 2 }); }); snap('id');
  const dep = new THREE.ShaderMaterial({ side: 2, vertexShader: 'varying float z; void main(){ vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'varying float z; void main(){ gl_FragColor = vec4(vec3((z + 380.) / 160.), 1.); }' });
  each((m) => { m.material = dep; }); snap('dep');
  const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
  each((m) => { m.material = lam; m.castShadow = m.receiveShadow = true; });
  const gl = r.getContext(), w = W * S, h = H * S, buf = new Uint8Array(w * h * 4), acc = new Float32Array(w * h);
  const sun = new THREE.DirectionalLight(0xffffff, 1); scene.add(sun, sun.target); sun.castShadow = true;
  sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  Object.assign(sun.shadow.camera, { left: -100, right: 100, top: 100, bottom: -100, near: 1, far: 400 });
  const shot = (d, k) => { sun.position.copy(d.normalize().multiplyScalar(180)); sun.intensity = Math.PI * .9; r.render(scene, cam); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, buf); for (let i = 0; i < w * h; i++) acc[i] += buf[i * 4] / 255 * k; };
  for (let i = 0; i < 5; i++) shot(new THREE.Vector3(-.62 + .05 * Math.cos(i * 1.257), .85 + .05 * Math.sin(i * 1.257), .4), .66 / 5);
  const K = 36; for (let i = 0; i < K; i++) { const y = 1 - (i + .5) / K, a = i * 2.39996, q = Math.sqrt(1 - y * y); shot(new THREE.Vector3(Math.cos(a) * q, y, Math.sin(a) * q), .85 / K); }
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const cx = cv.getContext('2d'), im = cx.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = Math.min(255, acc[(h - 1 - y) * w + x] * 255), o = (y * w + x) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = v; im.data[o + 3] = 255; }
  cx.putImageData(im, 0, 0); out.key = cv.toDataURL('image/png');
  return out;
};
