// Kwit wypłaty v2: listwa podajnika (szczelina z wałkiem) i pieczątka kasowa. 1 jednostka = 1 px w grze.
// Tylko bryły i światło; barwy, papier, druk, odcisk i skład klatek robi pack.py.
import * as THREE from 'three';

const S = 6;
const M = { iron: 1, wood: 2, brass: 3, slit: 5, rubber: 7, glass: 8 };
const GRID = { rail: { w: 212, h: 14, p: .22, cy: 0, sun: [-.55, .75, .6] }, stamp: { w: 84, h: 100, p: .84, cy: 30, sun: [-.62, .85, .4] } };
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;

const STAMP = [{ y: 40, tilt: -.09 }, { y: 0, sq: .86 }, { y: 20, tilt: .06 }, { y: 43, tilt: .12 }];
window.STATES = [...[0, 1, 2, 3, 4, 5].map((i) => `rail_${i}`), ...STAMP.map((_, i) => `stamp_${i}`)];

function kit() {
  const g = new THREE.Group(); let part = 0;
  const add = (geo, mat, x = 0, y = 0, z = 0, q = g) => { const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData = { mat: M[mat], part: ++part }; q.add(m); return m; };
  const box = (x0, x1, y0, y1, z0, z1, mat = 'iron', q = g) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), mat, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, q);
  const ball = (x, y, z, rad, mat = 'brass', q = g) => add(new THREE.SphereGeometry(rad, 16, 12), mat, x, y, z, q);
  const lathe = (pts, mat, q = g) => add(new THREE.LatheGeometry(new THREE.SplineCurve(pts.map((a) => new THREE.Vector2(...a))).getPoints(36), 64), mat, 0, 0, 0, q);
  const gear = (x, y, z, rad, n, a, mat) => {
    const s = new THREE.Shape(), st = 2 * Math.PI / n;
    for (let i = 0; i < n; i++) for (const [f, k] of [[0, .74], [.2, 1], [.52, 1], [.72, .74]]) { const t = a + (i + f) * st; s[i || f ? 'lineTo' : 'moveTo'](Math.cos(t) * rad * k, Math.sin(t) * rad * k); }
    return add(new THREE.ExtrudeGeometry(s, { depth: 3, bevelEnabled: false }), mat, x, y, z); };
  return { g, add, box, ball, lathe, gear };
}

const build = {
  rail(f) {
    const { g, box, ball, gear } = kit(), q = Math.min(f, 4);
    box(-100, 100, -3.4, 4.6, -8, 0); box(-101, 101, 3.2, 5.2, -8, 2);                        // korpus i gzyms
    box(-96, 96, -1, 1.4, 0, 3, 'brass'); box(-95, 95, -5.2, -1, -4, 1.5, 'slit');             // warga i szczelina
    for (let x = -84; x <= 84; x += 24) ball(x, .3, 3, .8, 'iron');
    for (const s of [-1, 1]) { box(s * 99 - 5, s * 99 + 5, -5.6, 5.6, -8, 4); }
    gear(-99, 0, 4, 5, 8, q * Math.PI / 16, 'brass'); ball(-99, 0, 7, 1.3, 'iron');            // ćwierć zęba na klatkę
    ball(99, 0, 4, 2.9, 'glass');
    return g;
  },
  stamp(f) {
    const p = STAMP[f], { g, box, lathe, ball } = kit(), st = new THREE.Group(); st.position.y = p.y; st.rotation.z = p.tilt || 0; g.add(st);
    box(-31, 31, 0, 2.4, -20, 20, 'rubber', st); box(-32.5, 32.5, 2.4, 9, -21.5, 21.5, 'iron', st);
    box(-27, 27, 9, 11, -16.5, 16.5, 'iron', st);
    const top = new THREE.Group(), q = p.sq || 1; top.scale.y = q; top.position.y = 11 * (1 - q); st.add(top);
    lathe([[13, 11], [12.6, 14.5], [10, 15.5]], 'iron', top);
    lathe([[9.6, 15.5], [6.4, 20], [5.6, 27], [7.4, 35], [9.4, 42], [8.4, 48], [4.6, 51.5], [.1, 52.5]], 'wood', top);
    return g;
  },
};

window.shoot = (name) => {
  const [kind, i] = name.split('_'), G = GRID[kind], W = G.w, H = G.h, w = W * S, h = H * S;
  r.setSize(w, h);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 700), cy = G.cy / Math.cos(G.p);
  cam.position.set(0, cy + Math.sin(G.p) * 300, Math.cos(G.p) * 300); cam.lookAt(0, cy, 0);
  const scene = new THREE.Scene(), g = build[kind](+i), out = {}; scene.add(g);
  const each = (f) => g.traverse((m) => { if (m.isMesh) f(m); });
  const snap = (k) => { r.render(scene, cam); out[k] = r.domElement.toDataURL('image/png'); };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(m.userData.mat / 255, m.userData.part / 255, 0), side: 2 }); }); snap('id');
  const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
  each((m) => { m.material = lam; m.castShadow = m.receiveShadow = true; });
  const gl = r.getContext(), buf = new Uint8Array(w * h * 4), acc = new Float32Array(w * h);
  const sun = new THREE.DirectionalLight(0xffffff, 1); scene.add(sun, sun.target); sun.castShadow = true;
  sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  Object.assign(sun.shadow.camera, { left: -115, right: 115, top: 115, bottom: -115, near: 1, far: 400 });
  const shot = (d, k) => { sun.position.copy(d.normalize().multiplyScalar(180)); sun.intensity = Math.PI * .9; r.render(scene, cam); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, buf); for (let j = 0; j < w * h; j++) acc[j] += buf[j * 4] / 255 * k; };
  for (let j = 0; j < 5; j++) shot(new THREE.Vector3(G.sun[0] + .05 * Math.cos(j * 1.257), G.sun[1] + .05 * Math.sin(j * 1.257), G.sun[2]), .66 / 5);
  const K = 24, ax = new THREE.Vector3(1, 0, 0), up = kind === 'stamp' ? 0 : .8;
  for (let j = 0; j < K; j++) { const y = 1 - (j + .5) / K, a = j * 2.39996, q = Math.sqrt(1 - y * y); shot(new THREE.Vector3(Math.cos(a) * q, y, Math.sin(a) * q).applyAxisAngle(ax, up), .85 / K); }
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const cx = cv.getContext('2d'), im = cx.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = Math.min(255, acc[(h - 1 - y) * w + x] * 255), o = (y * w + x) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = v; im.data[o + 3] = 255; }
  cx.putImageData(im, 0, 0); out.key = cv.toDataURL('image/png');
  each((m) => m.geometry.dispose());
  return out;
};
