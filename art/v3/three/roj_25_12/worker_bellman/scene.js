// Dzwonnik (worker_bellman). 1 jednostka = 1 komórka (80×80 komórek, w grze ×2). y w górę, posadzka y = 0.
// Postać modelowana przodem do +z i obrócona o YAW w LEWO (horda idzie od schodów w prawo). Bliższy bok = +x.
// Przebiegi: id (R = część, G = materiał, B = głębokość), lit (światło z lewej-góry z cieniami).
import * as THREE from 'three';

const N = 80, S = 8, YAW = -.95, PITCH = .12;
const M = { cloak: 1, cape: 2, stole: 3, brass: 4, iron: 5, dark: 6, glow: 7, glove: 8, horn: 9, wood: 10, lining: 11, mark: 12, wave: 13, wave2: 14 };
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-40, 40, 40, -40, 1, 400);
const AIM = V(0, 37, 0);
cam.position.set(0, Math.sin(PITCH), Math.cos(PITCH)).multiplyScalar(200).add(AIM);
cam.lookAt(AIM); cam.updateMatrixWorld();

let part = 0, root;
const next = () => (part += 1);
function mesh(g, mat, p = next(), parent = root) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat }; m.castShadow = m.receiveShadow = true;
  parent.add(m); return m;
}
const UP = V(0, 1, 0);
function bone(a, b, r0, r1, mat, p, parent) {            // stożkowa kość z kulami na końcach
  p = p || next(); const d = b.clone().sub(a);
  const m = mesh(new THREE.CylinderGeometry(r1, r0, d.length(), 12), mat, p, parent);
  m.position.copy(a).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(UP, d.normalize());
  ball(a, r0, mat, p, parent); ball(b, r1, mat, p, parent); return p;
}
function ball(c, rad, mat, p, parent, sc) {
  const m = mesh(new THREE.SphereGeometry(rad, 14, 10), mat, p, parent); m.position.copy(c);
  if (sc) m.scale.set(...sc); return m;
}
function tube(pts, r0, r1, mat, p, parent) {             // rura zwężana (rogi, wąż)
  p = p || next(); const c = new THREE.CatmullRomCurve3(pts), n = 14; let a = c.getPoint(0);
  for (let i = 1; i <= n; i++) {
    const b = c.getPoint(i / n), q = r0 + (r1 - r0) * i / n;
    bone(a, b, q + (r0 - r1) / n, q, mat, p, parent); a = b;
  }
}
function ik(a, b, l0, l1, pole) {                        // staw łokcia/kolana w stronę `pole`
  const d = b.clone().sub(a), L = Math.min(d.length(), l0 + l1 - .05); d.normalize();
  const e = a.clone().addScaledVector(d, L), x = (l0 * l0 - l1 * l1 + L * L) / (2 * L), h = Math.sqrt(Math.max(l0 * l0 - x * x, 0));
  const n = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  return [a.clone().addScaledVector(d, x).addScaledVector(n, h), e];
}
// Płaszcz: pierścienie [y, cx, cz, rx, rz]; `hem(a)` – ile brakuje do dołu (strzępy), `ph` – faza fałd.
function robe(rings, mat, folds, hem, ph, arc = [0, Math.PI * 2]) {
  const na = 72, nv = 22, pos = [], idx = [], c = (k, t) => {
    const f = t * (rings.length - 1), i = Math.min(Math.floor(f), rings.length - 2), u = f - i, s = u * u * (3 - 2 * u);
    return rings[i][k] * (1 - s) + rings[i + 1][k] * s;
  };
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= na; i++) {
    const a = arc[0] + (arc[1] - arc[0]) * i / na, t = j / nv * (1 - hem(a));
    const w = 1 + Math.sin(a * folds + ph + t * 1.4) * .19 * t;
    pos.push(c(1, t) + Math.cos(a) * c(3, t) * w, Math.max(c(0, t), .5), c(2, t) + Math.sin(a) * c(4, t) * w);
  }
  for (let j = 0; j < nv; j++) for (let i = 0; i < na; i++) { const a = j * (na + 1) + i; idx.push(a, a + 1, a + na + 1, a + 1, a + na + 2, a + na + 1); }
  const b = new THREE.BufferGeometry();
  b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); b.computeVertexNormals();
  return mesh(b, mat);
}
const tooth = (a, n, s) => { const u = ((a * n / 6.283 + s) % 1 + 1) % 1; return Math.abs(u - .5) * 2; };


/* Poza: hip, lean, feet [[z, y] bliższa, dalsza], sway (dół płaszcza w z), head (skłon), hand [x, y, z] (dłoń z dzwonem),
   tilt (0 = kielich w dół, -PI/2 = w przód, -PI = w górę), clap (wychył serca), off (druga dłoń), ph (fałdy), lamp (wychył latarni) */
function build(q) {
  part = 0;
  const w = new THREE.Group(); root = w; w.rotation.y = YAW; w.position.x = 9;
  const hip = V(0, q.hip, 0), up = V(0, Math.cos(q.lean), Math.sin(q.lean)), chest = hip.clone().addScaledVector(up, 17), cz = chest.z, cy = chest.y;
  q.feet.forEach(([z, y], i) => {                        // ciężkie buty z blachą
    const s = i ? -1 : 1, p = next();
    bone(V(s * 4.6, 12, z * .5), V(s * 5, y + 3, z), 3, 2.8, M.iron, p);
    ball(V(s * 5, y + 1.9, z + 2.4), 3, M.iron, p, root, [1, .75, 1.6]);
    ball(V(s * 5, y + 2, z + 5.6), 2, M.brass, next(), root, [1.1, .8, 1]);
  });
  const sw = q.sway;                                     // płaszcz do kostek, rozchylony z przodu
  robe([[cy + 4, 0, cz, 5.5, 4.6], [cy - 2, 0, cz - .3, 10, 7.6], [q.hip + 2, 0, cz * .35, 9.6, 8], [q.hip * .5, 0, sw * .5 - 1, 11.4, 10], [4, 0, sw - 1.6, 13, 12]],
    M.cloak, 8, (a) => { const f = Math.max(0, Math.sin(a)) ** 6; return f * .16 + tooth(a, 9, .3) * .06; }, q.ph);
  // pas i stuła firmowa ze znakiem
  const belt = mesh(new THREE.TorusGeometry(9, 1.2, 8, 32), M.iron); belt.position.set(0, q.hip + 3, cz * .4); belt.rotation.x = Math.PI / 2 - .05; belt.scale.set(1.08, .95, 1);
  const st = next(), zf = cz * .4 + 8.8;
  for (const [y0, z0, y1, z1] of [[cy + 1, cz + 7.6, q.hip + 3, zf + 1], [q.hip + 3, zf + 1, 11, 10.6 + sw * .7]]) {
    const a = V(1.5, y0, z0), b = V(1.5, y1, z1), d = b.clone().sub(a), m = mesh(new THREE.BoxGeometry(6.6, d.length() + .6, 1), M.stole, st);
    m.position.copy(a).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(UP, d.normalize().negate());
  }
  const g = next(), my = 18, mz = 11.1 + sw * .45;
  bone(V(1.5, my + 3.4, mz - .5), V(1.5, my - 3.6, mz + .5), .75, .75, M.mark, g); bone(V(-.7, my + 1, mz), V(3.7, my + 1, mz), .75, .75, M.mark, g);
  // butla rezonansowa na plecach: mosiądz, okienko z ektoplazmą, manometr
  const B = new THREE.Group(); B.position.set(1.5, cy - 4, cz - 11.5); B.rotation.x = q.lean * .8; w.add(B);
  const tk = next();
  const cyl = mesh(new THREE.CylinderGeometry(5.2, 5.2, 14, 20), M.brass, tk, B); cyl.position.y = 0;
  ball(V(0, 7, 0), 5.2, M.brass, tk, B, [1, .7, 1]); ball(V(0, -7, 0), 5.2, M.brass, tk, B, [1, .6, 1]);
  for (const y of [-5.4, 5.4]) { const o = mesh(new THREE.CylinderGeometry(5.8, 5.8, 1.8, 20), M.iron, next(), B); o.position.y = y; }
  ball(V(4.2, 0, -.6), 3, M.glow, next(), B, [.6, 1.25, .8]);
  bone(V(0, 9, 0), V(0, 13, 0), 1.3, 1.3, M.iron, next(), B);
  const vl = mesh(new THREE.TorusGeometry(2.3, .7, 6, 16), M.stole, next(), B); vl.position.y = 13.4; vl.rotation.x = Math.PI / 2 - .5;
  // latarnia przy pasie
  const L = new THREE.Group(); L.position.set(9.6, q.hip + 2, cz * .4 - .5); L.rotation.x = q.lamp; w.add(L);
  bone(V(0, 0, 0), V(0, -3, 0), .6, .6, M.brass, next(), L);
  const lt = mesh(new THREE.CylinderGeometry(1, 2.6, 2, 8), M.brass, next(), L); lt.position.y = -3.8;
  const lg = mesh(new THREE.CylinderGeometry(2.1, 2.1, 5, 8), M.glow, next(), L); lg.position.y = -7;
  const lb = mesh(new THREE.CylinderGeometry(2.6, 2.6, 1.5, 8), M.brass, next(), L); lb.position.y = -10;
  // ręka dalsza: na pasku od butli
  const arm = (s, hv, l0, l1, pole) => {
    const sh = V(s * 8, cy + .4, cz), [e, h] = ik(sh, hv, l0, l1, pole), p = next();
    bone(sh, e, 3.8, 3.7, M.cloak, p); bone(e, e.clone().lerp(h, .62), 3.7, 4.5, M.cloak, p);
    const cu = e.clone().lerp(h, .62), d = h.clone().sub(e).normalize();
    const c = mesh(new THREE.CylinderGeometry(4.7, 4.7, 1.3, 16), M.stole); c.position.copy(cu).addScaledVector(d, 1.8); c.quaternion.setFromUnitVectors(UP, d);
    bone(cu, h, 2.4, 2.1, M.glove, next()); ball(h, 2.8, M.glove, next()); return h;
  };
  arm(-1, V(...q.off), 10.5, 10.5, V(-.6, -1, -.2));
  // głowa: głęboki kaptur, w środku tylko ciemność; dwa spiłowane rogi w mosiężnych okuciach
  const H = new THREE.Group(); H.position.copy(chest).add(V(0, 9.4, 3)); H.rotation.x = q.head; w.add(H);
  const hd = next();
  ball(V(0, .6, -.8), 7.3, M.cloak, hd, H, [.94, 1.06, 1.02]);
  const nv = 10; for (let i = 0; i < nv; i++) {          // szpic opadający w tył
    const t = i / (nv - 1); ball(V(0, 5 + 4.2 * t - 5 * t * t, -3 - 8.5 * t), 4.6 * (1 - t) + .9, M.cloak, hd, H);
  }
  const rim = mesh(new THREE.TorusGeometry(5.7, 1.35, 10, 28), M.cape, next(), H); rim.position.set(0, -.2, 4.9); rim.scale.set(.92, 1.16, 1.2); rim.rotation.x = .12;
  const dk = next(); ball(V(0, -.2, 4.4), 5.4, M.dark, dk, H, [.92, 1.14, .42]);
  for (const s of [-1, 1]) {
    const p = next(); bone(V(s * 4, 5.4, .8), V(s * 6.4, 11, 2), 2, 1.6, M.horn, p, H);
    const cp = mesh(new THREE.CylinderGeometry(1.9, 1.9, 1.7, 10), M.brass, next(), H); cp.position.set(s * 6.8, 11.9, 2.2); cp.rotation.z = -s * .46;
  }
  // pelerynka na barkach z klamrą
  robe([[cy + 5.6, 0, cz + .6, 5.4, 5], [cy + 2.6, 0, cz, 10.4, 8.2], [cy - 4, 0, cz - .4, 13, 10]], M.cape, 9, (a) => tooth(a, 8, .1) * .2, q.ph * .6);
  ball(V(0, cy + 2.4, cz + 8.6), 2, M.brass, next(), root, [1, 1, .6]);
  // ręka z dzwonem
  const h = arm(1, V(...q.hand), 11, 11.5, V(.5, -.8, -.5));
  const D = new THREE.Group(); D.position.copy(h); D.rotation.x = q.tilt; w.add(D);
  bone(V(0, 4, 0), V(0, -4, 0), 1.3, 1.3, M.wood, next(), D); ball(V(0, 4.8, 0), 1.9, M.brass, next(), D);
  const bp = next(), pr = [[0, -4], [2.6, -4.2], [4, -5.4], [4.6, -8], [5.2, -11.6], [6.6, -14.6], [8.4, -16.2], [8.4, -17.2], [7, -17.2], [5, -14.6], [3.6, -9]];
  mesh(new THREE.LatheGeometry(pr.map(([x, y]) => new THREE.Vector2(x, y)), 32), M.brass, bp, D);
  const bd = mesh(new THREE.TorusGeometry(5.1, .75, 8, 28), M.iron, next(), D); bd.position.y = -10.4; bd.rotation.x = Math.PI / 2;
  const C = new THREE.Group(); C.position.y = -8; C.rotation.x = q.clap; D.add(C);
  bone(V(0, 0, 0), V(0, -8.4, 0), .8, .8, M.iron, next(), C); ball(V(0, -9.6, 0), 2.3, M.iron, part, C);
  w.updateMatrixWorld(true);
  // wąż z butli do rękojeści
  const a = B.localToWorld(V(0, 9, 3)), e = D.localToWorld(V(0, 5, 0)); w.worldToLocal(a); w.worldToLocal(e);
  tube([a, V(6, cy + 9, cz - 8), V(12.5, cy + 3, cz - 3), a.clone().lerp(e, .72).add(V(3, -6, 0)), e], 1.05, .85, M.iron);
  w.updateMatrixWorld(true);
  return { w, mouth: D.localToWorld(V(0, -17, 0)), lamp: L.localToWorld(V(0, -7, 0)) };
}

const T = Math.PI * 2;
const base = () => ({ hip: 23, lean: .2, feet: [[5, 0], [-4.5, 0]], sway: 0, head: .16, hand: [10, 35, 17], tilt: -.22, clap: .1, off: [-5, 33, 11], ph: 0, lamp: 0 });
function pose(name, i) {
  const q = base();
  if (name === 'idle') {                                 // oddech 1 px, dzwon i latarnia leniwie się kołyszą
    const b = [0, -.5, -1, -1, -.5, 0][i], s = Math.sin(i / 6 * T);
    q.hip += b; q.sway = s * .8; q.ph = s * .4; q.head += -.04 * b; q.hand[1] += b * .8; q.tilt += s * .1; q.clap = .1 - s * .22; q.lamp = -s * .14; q.off[1] += b;
  } else {
    const K = [                                          // hand, tilt, clap, lean, head, hip, sway, lamp, krok
      [[10, 35, 17], -.22, .1, .2, .16, 0, 0, 0, 0],
      [[10, 43, 16], -1.25, .3, .08, .04, .4, .6, .1, 0],
      [[11, 53, 7], -2.75, .3, -.14, -.1, .8, 1.6, .22, 0],
      [[10, 51, 15], -2.2, -.3, .1, .05, 0, .6, .1, 1.5],
      [[9, 40, 21], -1.4, .5, .42, .24, -2.4, -2.6, -.35, 3.5],
      [[9, 38, 20], -1.55, -.45, .38, .24, -2.2, -2, .2, 3.5],
      [[9.5, 36, 19], -.95, .4, .3, .2, -1.2, -.8, .14, 2],
      [[10, 35, 17.5], -.42, -.15, .23, .17, -.3, 0, -.08, .5],
    ][i];
    [q.hand, q.tilt, q.clap, q.lean, q.head] = K; q.hip += K[5]; q.sway = K[6]; q.ph = K[6] * .35; q.lamp = K[7]; q.feet[0][0] += K[8]; q.off = [-5, 33 + K[5], 11 + (q.lean - .2) * 14];
  }
  return q;
}
// Strzał: trzy pierścienie dźwięku lecące w lewo od środka prawej krawędzi, rosną i pękają na końcu.
function shot(i) {
  part = 0; const w = new THREE.Group(); root = w;
  for (let k = 0; k < 3; k++) {
    const t = (i + 1 - k * 1.15) / 5; if (t <= 0) continue;
    const R = 5 + 27 * t ** .85, x = 36 - 60 * t, gap = Math.max(0, t - .72) * 2.6, p = next(), seg = 9;
    for (let j = 0; j < seg; j++) {                      // odcinki obręczy; przy końcu lotu rozchodzą się
      const m = mesh(new THREE.TorusGeometry(R, Math.max(1.9 - k * .25 - t * .35, .8), 8, 14, T / seg * (1 - gap)), k === 1 ? M.wave2 : M.wave, p);
      m.rotation.set(0, 0, j / seg * T + k * .4); const g = new THREE.Group(); g.position.set(x, 37, 0); g.rotation.y = 1.16; w.add(g); g.add(m);
    }
  }
  w.updateMatrixWorld(true); return { w, mouth: V(36, 37, 0), lamp: V(0, 0, 0) };
}

const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Vector2(p / 255, m / 255) } },
  vertexShader: 'varying float d; void main(){ vec4 v = modelViewMatrix * vec4(position,1.); d = clamp((-v.z - 140.) / 120., 0., 1.); gl_Position = projectionMatrix * v; }',
  fragmentShader: `uniform vec2 c; varying float d; void main(){ float g = c.y; ${m === M.cloak || m === M.cape ? `if (!gl_FrontFacing) g = ${(M.lining / 255).toFixed(6)};` : ''} gl_FragColor = vec4(c.x, g, d, 1.); }` });
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
window.shoot = (name, i) => {
  const s = new THREE.Scene(), { w, mouth, lamp } = name === 'shot' ? shot(i) : build(pose(name, i)); s.add(w);
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-60, 110, 85); key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, near: 1, far: 300 }); key.shadow.bias = -.002; key.shadow.normalBias = .4;
  const fill = new THREE.DirectionalLight(0xffffff, .5); fill.position.set(90, 30, 60);
  s.add(key, key.target, fill, new THREE.HemisphereLight(0xffffff, 0x222222, .6)); key.target.position.set(0, 35, 0);
  const png = {}, all = []; w.traverse((o) => o.isMesh && all.push(o));
  for (const k of ['id', 'lit']) {
    for (const o of all) o.material = k === 'id' ? idMat(o.userData.part, o.userData.mat) : lit;
    r.setClearColor(0, 0); r.render(s, cam); png[k] = r.domElement.toDataURL('image/png');
  }
  const px = (v) => { v.project(cam); return [(v.x + 1) * N / 2, (1 - v.y) * N / 2]; };
  for (const o of all) o.geometry.dispose();
  return { png, meta: { mouth: px(mouth), lamp: px(lamp), parts: part } };
};
window.ready = true;
