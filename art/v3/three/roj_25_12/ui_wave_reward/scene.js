// Zapłata za falę: papier kwitu, mosiężna szczelina z wałkami, sakiewka z monetami, stempel kasowy.
// 1 jednostka = 1 komórka = 2 px w grze. Tu tylko bryły i światło; barwy, druk, odcisk i skład klatek robi pack.py.
import * as THREE from 'three';

const S = 6;
const M = { iron: 1, wood: 2, brass: 3, paper: 4, slit: 5, lacquer: 6, rubber: 7, glass: 8, leather: 9, gold: 10, rope: 11 };
// kratka, pochylenie kamery, środek kadru, kierunek światła
const GRID = {
  paper: { w: 180, h: 100, p: 0, cy: 0, sun: [-.62, .62, .8] }, slot: { w: 204, h: 48, p: .3, cy: 0, sun: [-.55, .75, .6] },
  coin: { w: 80, h: 80, p: .42, cy: 33, sun: [-.65, .8, .5] }, stamp: { w: 96, h: 100, p: .84, cy: 28, sun: [-.62, .85, .4] },
};
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setPixelRatio(1); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;

const STAMP = [{ y: 46, tilt: -.1 }, { y: 0, sq: .84 }, { y: 24, tilt: .07 }, { y: 50, tilt: .14 }];
window.STATES = ['paper_0', ...[0, 1, 2, 3, 4, 5].map((i) => `slot_${i}`), ...[...Array(8).keys()].map((i) => `coin_${i}`), ...STAMP.map((_, i) => `stamp_${i}`)];

function kit() {
  const g = new THREE.Group(); let part = 0;
  const add = (geo, mat, x = 0, y = 0, z = 0, q = g) => { const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData = { mat: M[mat], part: ++part }; q.add(m); return m; };
  const box = (x0, x1, y0, y1, z0, z1, mat = 'iron', q = g) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), mat, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, q);
  const cyl = (x, z, y0, y1, r0, r1 = r0, mat = 'iron', q = g) => add(new THREE.CylinderGeometry(r1, r0, y1 - y0, 40), mat, x, (y0 + y1) / 2, z, q);
  const rod = (x, y, z0, z1, rad, mat = 'iron', q = g, n = 40) => { const m = add(new THREE.CylinderGeometry(rad, rad, z1 - z0, n), mat, x, y, (z0 + z1) / 2, q); m.rotation.x = Math.PI / 2; return m; };
  const ball = (x, y, z, rad, mat = 'brass', q = g) => add(new THREE.SphereGeometry(rad, 16, 12), mat, x, y, z, q);
  const lathe = (pts, mat, q = g) => add(new THREE.LatheGeometry(new THREE.SplineCurve(pts.map((a) => new THREE.Vector2(...a))).getPoints(36), 88), mat, 0, 0, 0, q);
  const horn = (s, pts, k0, mat, q = g, z = 0) => {
    const c = new THREE.CatmullRomCurve3(pts.map(([x, y]) => new THREE.Vector3(s * x, y, z))), ge = new THREE.TubeGeometry(c, 20, 1, 10), a = ge.attributes.position;
    for (let i = 0; i < a.count; i++) { const t = Math.floor(i / 11) / 20, o = c.getPointAt(t), k = k0 * (1 - t * .85); a.setXYZ(i, o.x + (a.getX(i) - o.x) * k, o.y + (a.getY(i) - o.y) * k, z + (a.getZ(i) - z) * k); }
    ge.computeVertexNormals(); return add(ge, mat, 0, 0, 0, q); };
  const gear = (x, y, z, rad, n, a, mat, q = g) => {
    const s = new THREE.Shape(), st = 2 * Math.PI / n;
    for (let i = 0; i < n; i++) for (const [f, k] of [[0, .82], [.22, 1], [.5, 1], [.72, .82]]) { const t = a + (i + f) * st, R = rad * k; s[i || f ? 'lineTo' : 'moveTo'](Math.cos(t) * R, Math.sin(t) * R); }
    for (let i = 0; i < 4; i++) { const h = new THREE.Path(), t = a + (i + .5) * Math.PI / 2; h.absarc(Math.cos(t) * rad * .46, Math.sin(t) * rad * .46, rad * .17, 0, 7); s.holes.push(h); }
    return add(new THREE.ExtrudeGeometry(s, { depth: 3, bevelEnabled: false, curveSegments: 12 }), mat, x, y, z, q); };
  return { g, add, box, cyl, rod, ball, lathe, horn, gear };
}

const build = {
  paper() {                                                    // arkusz po dwóch zgięciach, lekko sfalowany
    const k = kit(), ge = new THREE.PlaneGeometry(180, 100, 180, 100), a = ge.attributes.position;
    for (let i = 0; i < a.count; i++) {
      const x = a.getX(i), y = a.getY(i);
      a.setZ(i, 1.5 * Math.sin(x * .045 + y * .03 + 1) + .7 * Math.sin(y * .11 - x * .02) - 1.6 * Math.exp(-Math.abs(x + 1) / 4) + 1.1 * Math.exp(-Math.abs(y - 26) / 3)); }
    ge.computeVertexNormals(); k.add(ge, 'paper'); return k.g;
  },
  slot(f) {
    const { g, box, rod, ball, gear, horn, add } = kit(), q = Math.min(f, 4);
    box(-90, 90, -14, 15, -14, 0); box(-96, 96, 12, 17, -16, 3); box(-94, 94, -19, -13, -16, 3);        // skrzynka, gzyms, podstawa
    for (const s of [-1, 1]) { box(s * 91 - 6, s * 91 + 6, -20, 18, -16, 5); for (const y of [-15, 13]) ball(s * 91, y, 5, 1.7); }
    box(-86, 86, -4, 1.5, 0, 7, 'brass'); box(-86, 86, -14.5, -9, 0, 7, 'brass');                        // wargi szczeliny
    box(-86, 86, -9.2, -3.8, 0, 1, 'slit');
    for (let x = -80; x <= 80; x += 20) for (const y of [-1.2, -11.8]) ball(x, y, 7, 1.05, 'iron');
    for (const s of [-1, 1]) box(s * 85 - 3, s * 85 + 3, -16, 3, 0, 9);
    // tarcza z rogami pośrodku
    rod(0, 7, 0, 5, 12, 'brass'); rod(0, 7, 5, 6, 10.4, 'slit');
    for (const s of [-1, 1]) horn(s, [[10, 11], [15, 11.5], [18.5, 14.5], [18, 19]], 2.6, 'brass', g, 4);
    // zębatki napędu wałka: ćwierć zęba na klatkę
    const st = 2 * Math.PI / 10 / 4;
    gear(58, 8.5, 1, 8.5, 10, q * st, 'brass'); rod(58, 8.5, 1, 6, 2.2);
    gear(73.4, 7.6, 1, 8.5, 10, .1 + Math.PI / 10 - q * st, 'brass'); rod(73.4, 7.6, 1, 6, 2.2);
    // lampka pracy w koszu
    rod(-66, 8, 0, 3, 7, 'brass'); ball(-66, 8, 3, 5.2, 'glass');
    for (const a of [0, 1]) { const t = add(new THREE.TorusGeometry(5.8, .55, 6, 24), 'iron', -66, 8, 3); t.rotation.y = Math.PI / 2 * a + .001; if (!a) t.scale.setScalar(1.02); }
    for (const y of [5, 8, 11]) box(-52, -26, y - .7, y + .7, 0, 1.6, 'slit');                              // żaluzja
    for (const y of [5, 8, 11]) box(26, 44, y - .7, y + .7, 0, 1.6, 'slit');
    return g;
  },
  coin(f) {
    const { g, add, lathe, cyl } = kit(), hit = f % 4 === 3, bag = new THREE.Group(); g.add(bag);
    if (hit) bag.scale.set(1.035, .955, 1.035);
    const fold = (m, k0) => { const a = m.geometry.attributes.position; for (let i = 0; i < a.count; i++) { const x = a.getX(i), y = a.getY(i), z = a.getZ(i), t = Math.atan2(z, x), w = k0(y), k = 1 + w * (Math.sin(t * 11) + .5 * Math.sin(t * 5 + 1)); a.setX(i, x * k); a.setZ(i, z * k); } m.geometry.computeVertexNormals(); };
    fold(lathe([[.1, .2], [13, 0], [21.5, 5], [23, 14], [19, 25], [12, 33], [9.6, 36]], 'leather', bag), (y) => .008 + .05 * Math.max(0, (y - 10) / 26));
    fold(lathe([[9.6, 36], [11, 39], [15, 43.5], [16.4, 45]], 'leather', bag), () => .065);
    fold(lathe([[16.2, 45], [13, 42.5], [9, 40]], 'leather', bag), () => .06);
    for (const y of [35.4, 37.2]) { const t = add(new THREE.TorusGeometry(10.8, 1.25, 8, 40), 'rope', 0, y, 0, bag); t.rotation.x = Math.PI / 2; }
    for (const [x, l, a] of [[4, 11, .25], [8, 8, .5]]) { const c = add(new THREE.CylinderGeometry(1, 1, l, 8), 'rope', x + 1.5, 35 - l / 2, 11.5, bag); c.rotation.set(-.35, 0, a); add(new THREE.SphereGeometry(1.8, 10, 8), 'brass', x + 1.5 + Math.sin(a) * l / 2, 34 - l, 13.4, bag); }
    cyl(0, 0, 40.5, 41.5, 12, 12, 'slit', bag);
    const coin = (x, y, z, rx, rz, rad = 5.4) => { const p = new THREE.Group(); p.position.set(x, y, z); p.rotation.set(rx, 0, rz); g.add(p);
      add(new THREE.CylinderGeometry(rad, rad, 1.9, 32), 'gold', 0, 0, 0, p); add(new THREE.CylinderGeometry(rad * .68, rad * .68, 2.3, 32), 'gold', 0, 0, 0, p); };
    const d = hit ? -1.6 : f % 4 === 0 ? .6 : 0;                                                        // kopiec w otworze siada przy trafieniu
    coin(-6, 43 + d, -1, .25, .3); coin(5.5, 43.4 + d, -2, .1, -.35); coin(-.5, 44.4 + d, 3, .55, .05); coin(0, 46 + d, -3, -.2, .15);
    // spadające: 4 monety, co 2 klatki następna; lot 4 klatki, przyspieszenie, ostatnia faza już w otworze
    const X = [-13, 9, -4, 15];
    for (let i = 0; i < 4; i++) { const t = (f - i * 2 + 9) % 8; if (t > 3) continue;
      const y = [70.5, 66, 58, 47][t], k = [1, .82, .5, .12][t]; coin(X[i] * k, y, 2 * k, .35 + t * 1.15 + i, (i % 2 ? -1 : 1) * (.5 - t * .12)); }
    return g;
  },
  stamp(f) {
    const p = STAMP[f], { g, add, box, cyl, lathe, ball, horn } = kit(), st = new THREE.Group(); st.position.y = p.y; st.rotation.z = p.tilt || 0; g.add(st);
    box(-37, 37, 0, 2, -21, 21, 'rubber', st); box(-39, 39, 2, 7, -22.5, 22.5, 'iron', st); box(-33, 33, 7, 8.6, -17.5, 17.5, 'brass', st); box(-30, 30, 8.6, 9.6, -14, 14, 'iron', st);
    for (const x of [-1, 1]) box(x * 22 - 3, x * 22 + 3, 9.6, 10.6, -8, 8, 'brass', st);
    for (const x of [-1, 1]) for (const z of [-1, 1]) ball(x * 35.5, 7.4, z * 19.6, 1.6, 'brass', st);
    lathe([[14, 9], [12, 12], [7, 15], [6, 19]], 'iron', st);
    const top = new THREE.Group(), q = p.sq || 1; top.scale.y = q; top.position.y = 18 * (1 - q); st.add(top);
    cyl(0, 0, 18, 21, 7.6, 7.6, 'brass', top); lathe([[4.8, 21], [6, 25], [7.4, 31], [6.6, 36], [4.6, 40]], 'lacquer', top);
    cyl(0, 0, 39.5, 42, 6.2, 6.2, 'brass', top); ball(0, 48, 0, 7.6, 'iron', top);
    for (const s of [-1, 1]) horn(s, [[5, 51], [10.5, 53], [13, 58], [11, 64]], 2.8, 'brass', top);
    return g;
  },
};

window.shoot = (name) => {
  const [kind, i] = name.split('_'), G = GRID[kind], W = G.w, H = G.h, w = W * S, h = H * S;
  r.setSize(w, h);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 700), cy = G.cy / (kind === 'stamp' ? Math.cos(G.p) : 1);
  cam.position.set(0, cy + Math.sin(G.p) * 300, Math.cos(G.p) * 300); cam.lookAt(0, cy, 0);
  const scene = new THREE.Scene(), g = build[kind](+i), out = {}; scene.add(g);
  const each = (f) => g.traverse((m) => { if (m.isMesh) f(m); });
  const snap = (k) => { r.render(scene, cam); out[k] = r.domElement.toDataURL('image/png'); };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(m.userData.mat / 255, m.userData.part / 255, 0), side: 2 }); }); snap('id');
  const dep = new THREE.ShaderMaterial({ side: 2, vertexShader: 'varying float z; void main(){ vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'varying float z; void main(){ gl_FragColor = vec4(vec3((z + 380.) / 160.), 1.); }' });
  each((m) => { m.material = dep; }); snap('dep');
  const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: 2 });
  each((m) => { m.material = lam; m.castShadow = m.receiveShadow = true; });
  const gl = r.getContext(), buf = new Uint8Array(w * h * 4), acc = new Float32Array(w * h);
  const sun = new THREE.DirectionalLight(0xffffff, 1); scene.add(sun, sun.target); sun.castShadow = true;
  sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  Object.assign(sun.shadow.camera, { left: -110, right: 110, top: 110, bottom: -110, near: 1, far: 400 });
  const shot = (d, k) => { sun.position.copy(d.normalize().multiplyScalar(180)); sun.intensity = Math.PI * .9; r.render(scene, cam); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, buf); for (let j = 0; j < w * h; j++) acc[j] += buf[j * 4] / 255 * k; };
  for (let j = 0; j < 5; j++) shot(new THREE.Vector3(G.sun[0] + .05 * Math.cos(j * 1.257), G.sun[1] + .05 * Math.sin(j * 1.257), G.sun[2]), .66 / 5);
  // rozproszone: półkula obrócona ku kamerze
  const K = 30, ax = new THREE.Vector3(1, 0, 0), up = kind === 'stamp' ? 0 : .8;
  for (let j = 0; j < K; j++) { const y = 1 - (j + .5) / K, a = j * 2.39996, q = Math.sqrt(1 - y * y); shot(new THREE.Vector3(Math.cos(a) * q, y, Math.sin(a) * q).applyAxisAngle(ax, up), .85 / K); }
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const cx = cv.getContext('2d'), im = cx.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = Math.min(255, acc[(h - 1 - y) * w + x] * 255), o = (y * w + x) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = v; im.data[o + 3] = 255; }
  cx.putImageData(im, 0, 0); out.key = cv.toDataURL('image/png');
  each((m) => m.geometry.dispose());
  return out;
};
