// Łapacz duchów (worker_catcher). 1 jednostka = 1 komórka (80×80, w grze ×2). y w górę, posadzka y = 0.
// Model przodem do +z, obrócony o YAW w LEWO (naprzeciw hordy). Przebiegi: id (R część, G materiał, B głębokość) i lit.
import * as THREE from 'three';

const N = 80, S = 8, YAW = -1.02, PITCH = .12;
const M = { cloak: 1, trim: 2, hood: 3, dark: 4, eye: 5, brass: 6, leather: 7, fold: 8, wood: 9, ecto: 10, glass: 11, shine: 12, inner: 13, glove: 14, boot: 15, horn: 16, dial: 17, iron: 18, lining: 19, e1: 20, e2: 21, e3: 22, wisp: 23, hole: 24 };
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
function tube(pts, r0, r1, mat, p, parent) {             // rura zwężana (rogi, pióro)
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


// Deska miecha: łezka w płaszczyźnie xz, zawias z przodu (z = 0), szeroki koniec z = -L
const L = 17, HW = 6.6;
const outline = (k = 1) => { const p = []; for (let i = 0; i <= 28; i++) { const a = -Math.PI * .5 + i / 28 * Math.PI * 2, s = (1 - Math.sin(a)) / 2;
  p.push([Math.cos(a) * HW * (.26 + .74 * Math.min(1, s * 1.5)) * k, -L / 2 + Math.sin(a) * L / 2 * k]); } return p; };
function slab(th, mat, parent) {
  const sh = new THREE.Shape(outline().map(([x, z]) => new THREE.Vector2(x, z)));
  const g = new THREE.ExtrudeGeometry(sh, { depth: th, bevelEnabled: false }); g.rotateX(Math.PI / 2); g.translate(0, th / 2, 0);
  return mesh(g, mat, next(), parent);
}
function pleats(gap, parent) {                           // skóra miecha: harmonijka między deskami, kąt `gap`
  const n = 5, pt = (lv) => { const a = gap * lv / (n * 2); return outline(lv % 2 ? .8 : .99).map(([x, z]) => V(x, -z * Math.sin(a), z * Math.cos(a))); };
  const bands = [next(), next()];
  for (let l = 0; l < n * 2; l++) {
    const A = pt(l), B = pt(l + 1), pos = [];
    for (let i = 0; i < A.length - 1; i++) for (const v of [A[i], A[i + 1], B[i], A[i + 1], B[i + 1], B[i]]) pos.push(v.x, v.y, v.z);
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.computeVertexNormals();
    mesh(g, l % 2 ? M.fold : M.leather, bands[l % 2], parent);
  }
}
const lathe = (pts, mat, p, parent) => mesh(new THREE.LatheGeometry(pts.map(([x, y]) => new THREE.Vector2(x, y)), 28), mat, p, parent);

/* Poza: hip, lean (pochylenie), dev [x, y, z] (zawias miecha), tilt (lufa: + w górę), gap (rozwarcie miecha), fill (poziom butli),
   swing (kołysanie butli), sway (dół płaszcza), head, ph (faza fałd), tail (koniec szarfy) */
function build(q) {
  part = 0;
  const w = new THREE.Group(); root = w; w.rotation.y = YAW; w.position.x = 18;
  const hip = V(0, q.hip, 0), chest = V(0, q.hip + 19 * Math.cos(q.lean), 19 * Math.sin(q.lean)), cz = chest.z;
  q.feet.forEach((z, i) => { const s = i ? 1 : -1, p = next();
    bone(V(s * 3, 10, z - 1), V(s * 3.4, 3, z - 1), 3, 2.6, M.boot, p);
    ball(V(s * 3.5, 2, z + 1), 2.9, M.boot, p, root, [1, .75, 1.7]); });
  // płaszcz
  robe([[chest.y + 3, 0, cz, 5, 4], [chest.y - 3, 0, cz, 8.2, 6.6], [q.hip + 2, 0, cz * .35, 7.4, 6.4], [q.hip * .5, 0, q.sway * .4 - .6, 9.4, 9], [5, 0, q.sway - 1.5, 11, 11.5]],
    M.cloak, 7, (a) => .02 + tooth(a, 9, .2) * .08 + Math.max(0, Math.sin(a)) ** 4 * .08, q.ph);
  // pas z dwiema pustymi fiolkami
  const belt = mesh(new THREE.TorusGeometry(7.6, 1.2, 8, 28), M.glove); belt.position.set(0, q.hip + 2, cz * .35); belt.rotation.x = Math.PI / 2; belt.scale.y = .9;
  for (const [x, z] of [[7.6, -1.5], [6.4, -5.6]]) { const p = next(); ball(V(x, q.hip - 2.4, z), 1.9, M.glass, p, root, [1, 1.5, 1]); ball(V(x, q.hip + .9, z), 1.2, M.brass, next()); }
  // kaptur: czapa, spiczasty tył, krwista lamówka, cień zamiast twarzy, kikuty rogów
  const H = new THREE.Group(); H.position.copy(chest).add(V(0, 9, 2.4)); H.rotation.x = q.head; H.rotation.y = .18; w.add(H);
  const hd = next();
  ball(V(0, 0, 0), 7.4, M.hood, hd, H, [.96, 1.08, 1]);
  tube([V(0, 3.4, -3), V(0, 4.6, -7.5), V(0, 2, -11.5)], 5, .8, M.hood, hd, H);
  bone(V(0, -4, -1), V(0, -8, -2), 6, 6.6, M.hood, hd, H);
  ball(V(0, -.6, 3), 5.5, M.dark, next(), H, [.95, 1.12, 1]);
  const rim = mesh(new THREE.TorusGeometry(5.7, 1.35, 8, 28), M.trim, next(), H); rim.position.set(0, -.4, 4.6); rim.scale.y = 1.16; rim.rotation.x = .16;
  for (const s of [-1, 1]) {
    ball(V(s * 2.1, .2, 8), .95, M.eye, next(), H);
    tube([V(s * 4, 6, 1), V(s * 6, 9, 1.4), V(s * 5.6, 12, 3)], 1.7, .5, M.horn, next(), H);
  }
  // pelerynka i szarfa
  robe([[chest.y + 5, 0, cz + .4, 6, 5], [chest.y + 1.6, 0, cz, 9.6, 7.6], [chest.y - 6.5, 0, cz - .4, 11.4, 9]], M.hood, 5, (a) => tooth(a, 11, .1) * .26, q.ph * .6);
  const cl = mesh(new THREE.TorusGeometry(6.4, 1.3, 8, 28), M.trim); cl.position.set(0, chest.y + 4.6, cz + .6); cl.rotation.x = Math.PI / 2 - .2;
  tube([V(2, chest.y + 4, cz - 6), V(3, chest.y - 2, cz - 11), V(3, chest.y - 9, cz - 12 + q.tail * .5), V(3, chest.y - 15, cz - 14 + q.tail)], 1.5, 1, M.trim, next());

  // MIECH: zawias w q.dev, lufa ku +z
  const D = new THREE.Group(); D.position.set(...q.dev); D.rotation.x = -q.tilt; w.add(D);
  const lo = new THREE.Group(), up = new THREE.Group(); lo.rotation.x = 0; up.rotation.x = q.gap; D.add(lo, up);
  slab(1.3, M.wood, lo); slab(1.3, M.wood, up); pleats(q.gap, D);
  const lh = V(0, 0, -L - 3.6), uh = V(0, .6, -L - 3.6);
  bone(V(0, 0, -L + 1), lh, 1, 1, M.brass, 0, lo); bone(V(0, .6, -L + 1), uh, 1, 1, M.brass, 0, up);
  const boss = mesh(new THREE.CylinderGeometry(2.4, 2.8, 1.4, 14), M.brass, next(), up); boss.position.set(0, 1.4, -L * .58);
  // szyja, manometr, tuba
  bone(V(0, 0, -2), V(0, 0, 6), 2.9, 2.5, M.brass, 0, D);
  const g = mesh(new THREE.CylinderGeometry(3.3, 3.3, 1.2, 20), M.brass, next(), D); g.position.set(1.6, 4.4, 1.5); g.rotation.z = Math.PI / 2;
  const d = mesh(new THREE.CylinderGeometry(2.3, 2.3, 1.4, 16), M.dial, next(), D); d.position.set(1.9, 4.4, 1.5); d.rotation.z = Math.PI / 2;
  bone(V(2.8, 4.4, 1.5), V(2.8, 4.4 + Math.cos(q.fill * 5 - 2.5) * 1.8, 1.5 + Math.sin(q.fill * 5 - 2.5) * 1.8), .45, .45, M.trim, 0, D);
  const T = new THREE.Group(); T.rotation.x = Math.PI / 2; T.position.z = 5; D.add(T);
  lathe([[2, 0], [2.3, 4], [3.2, 8], [5, 11.5], [8.4, 14.5]], M.brass, next(), T);
  const lip = mesh(new THREE.TorusGeometry(8.3, .85, 8, 32), M.brass, next(), T); lip.position.y = 14.4; lip.rotation.x = Math.PI / 2;
  const ring = mesh(new THREE.TorusGeometry(2.7, .9, 8, 20), M.iron, next(), T); ring.position.y = 4.4; ring.rotation.x = Math.PI / 2;
  // butla: wisi pod szyją, pion trzyma ciężar
  const F = new THREE.Group(); F.position.copy(V(0, -1.5, 3)); F.rotation.x = q.tilt + q.swing; D.add(F);
  bone(V(0, 0, 0), V(0, -4, 0), 1.7, 2.6, M.brass, 0, F);
  const R = 7.4, th = Math.acos(2 * q.fill - 1), fy = -11.4;
  const s1 = mesh(new THREE.SphereGeometry(R, 28, 12, 0, Math.PI * 2, 0, th), M.glass, next(), F), fp = part;
  const s2 = mesh(new THREE.SphereGeometry(R, 28, 12, 0, Math.PI * 2, th, Math.PI - th), M.ecto, fp, F); s1.position.y = s2.position.y = fy;
  const eq = mesh(new THREE.TorusGeometry(R + .1, .6, 6, 32), M.iron, next(), F); eq.position.y = fy; eq.rotation.y = .5;
  bone(V(0, fy - R + .2, 0), V(0, fy - R - 1.4, 0), 2.4, 1.4, M.brass, 0, F);
  // ręce: bliższa na górnej rączce, dalsza na dolnej
  w.updateMatrixWorld(true);
  for (const [s, h, o] of [[1, uh, up], [-1, lh, lo]]) {
    const t = w.worldToLocal(o.localToWorld(h.clone())), sh = V(s * 7.4, chest.y + .5, cz), [e, hh] = ik(sh, t, 11.5, 11.5, V(s * .7, -.35, -1)), p = next();
    bone(sh, e, 3.4, 3, M.cloak, p); bone(e, e.clone().lerp(hh, .68), 3, 2.9, M.cloak, p); const gl = next(); bone(e.clone().lerp(hh, .7), hh, 2.2, 3, M.glove, gl);
  }
  w.updateMatrixWorld(true);
  return { w, pts: { mouth: T.localToWorld(V(0, 14.4, 0)), flask: F.localToWorld(V(0, fy, 0)), valve: D.localToWorld(V(0, 6, 1)) } };
}

// Strzał: stożkowy wir ektoplazmy od celu (lewy brzeg) do tuby (prawy brzeg) i wciągany duszek
function shot(i) {
  part = 0; const w = new THREE.Group(); root = w; w.position.y = 37;
  const [a, b, g] = [[.66, 1, -1], [.12, 1, .2], [0, 1, .36], [.06, 1, .54], [.4, 1, .8], [.74, 1, -1]][i];
  const X = (u) => -37 + u * 74, Rr = (u) => 3.2 + 10.5 * (1 - u) ** 1.25;
  [M.e1, M.e2, M.e3].forEach((mat, k) => { const p = next(), n = 90;
    for (let j = 0; j < n; j++) { const u = a + (b - a) * j / n, an = u * 13 + k * 2.09 - i * 1.25, f = Math.min(1, (u - a) * 6 + .1, (b - u) * 12 + .5);
      ball(V(X(u), Math.cos(an) * Rr(u), Math.sin(an) * Rr(u)), (.75 + 1.1 * (1 - u)) * f, mat, p); } });
  if (g > 0) { const r0 = 7.2 * (1 - g) + 2, p = next(), st = 1 + g * .9, c = V(X(g), 0, 14);
    ball(c, r0, M.wisp, p, root, [st, 1, 1]);
    for (let t = 1; t < 9; t++) ball(c.clone().add(V(-t * r0 * .27 * st, Math.sin(t * .9 + i * 1.6) * t * .28, 0)), r0 * (1 - t / 9.5), M.wisp, p);
    for (const s of [-1, 1]) ball(c.clone().add(V(-.1 * r0 + s * r0 * .42 * st, r0 * .15, r0)), Math.max(.8, r0 * .24), M.hole, next());
    ball(c.clone().add(V(-.1 * r0, -r0 * .45, r0)), Math.max(.7, r0 * .22), M.hole, next(), root, [1, 1.4, 1]); }
  w.updateMatrixWorld(true); return { w, pts: {} };
}

const TAU = Math.PI * 2;
const base = () => ({ hip: 24, lean: .16, feet: [6.5, -5], sway: 0, head: .1, dev: [6, 30.5, 31], tilt: .04, gap: .5, fill: .5, swing: 0, ph: 0, tail: 0 });
function pose(name, i) {
  const q = base();
  if (name === 'idle') {
    const b = [0, -.5, -1, -1, -.5, 0][i], c = Math.sin(i / 6 * TAU);
    q.hip += b; q.dev[1] += b; q.gap += -.09 * b; q.swing = c * .05; q.sway = c * .9; q.ph = c * .4; q.tail = c * 2.2; q.fill += c * .02;
  } else {
    //        spokój, ściśnięcie, ściśnięty, SZARPNIĘCIE, ssie,  ssie,  domyka, spokój
    q.gap = [.5, .24, .1, .98, 1.02, .94, .74, .58][i];
    q.lean += [0, .1, .16, -.16, -.2, -.17, -.06, 0][i]; q.hip += [0, -1, -2, -.5, 0, 0, -.5, 0][i];
    q.dev[2] += [0, 1.5, 2.5, -1, -1.5, -1, 0, 0][i]; q.dev[1] += [0, -1, -2, .5, 1, 1, 0, 0][i];
    q.tilt += [0, -.04, -.08, .1, .12, .1, .05, .02][i]; q.fill = [.5, .46, .42, .5, .68, .84, .9, .66][i];
    q.swing = [0, .1, .16, -.24, -.1, .12, .06, -.03][i]; q.sway = [0, -1, -1.6, 2.6, 2, 1, .4, 0][i]; q.ph = [0, .2, .4, -.6, -.3, .2, .1, 0][i];
    q.tail = [0, -1, -2, 5, 6, 3, -1, 0][i]; q.head += [0, .06, .1, -.06, -.04, 0, .06, .02][i];
  }
  return q;
}
const FLIP = false;
const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Vector2(p / 255, m / 255) } },
  vertexShader: 'varying float d; void main(){ vec4 v = modelViewMatrix * vec4(position,1.); d = clamp((-v.z - 140.) / 120., 0., 1.); gl_Position = projectionMatrix * v; }',
  fragmentShader: `uniform vec2 c; varying float d; void main(){ float g = c.y; ${m === M.cloak || m === M.hood ? `if (!gl_FrontFacing) g = ${(M.lining / 255).toFixed(6)};` : m === M.brass ? `if (gl_FrontFacing == ${FLIP}) g = ${(M.inner / 255).toFixed(6)};` : ''} gl_FragColor = vec4(c.x, g, d, 1.); }` });
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
window.shoot = (name, i) => {
  const s = new THREE.Scene(), { w, pts } = name === 'shot' ? shot(i) : build(pose(name, i)); s.add(w);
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
  return { png, meta: Object.fromEntries(Object.entries(pts).map(([k, v]) => [k, px(v)])) };
};
window.ready = true;
